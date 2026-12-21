import 'package:zenhome_app/core/services/home_access_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/settings/logic/member_directory.dart';

class MemberOperationResult {
  final bool success;
  final String? message;
  final String? errorMessage;

  const MemberOperationResult({
    required this.success,
    this.message,
    this.errorMessage,
  });
}

/// Controller quản lý toàn bộ nghiệp vụ Mời thành viên, Phân quyền và Rời nhà
class MemberController extends StateNotifier<bool> {
  final Ref _ref;

  MemberController(this._ref) : super(false); // state = isLoading

  Future<MemberOperationResult> _membership(
    String homeId,
    String action, {
    String? username,
  }) async {
    state = true;
    try {
      await HomeAccessService.membership(homeId, action, username: username);
      if (mounted) _ref.invalidate(memberDirectoryProvider);
      return const MemberOperationResult(success: true);
    } catch (e) {
      return MemberOperationResult(success: false, errorMessage: e.toString());
    } finally {
      if (mounted) state = false;
    }
  }

  Future<MemberOperationResult> sendInvite(String targetUsername) {
    final home = _ref.read(homeConfigProvider).activeConfig;
    if (!home.isHubLinked || home.role != 'owner') {
      return Future.value(
        const MemberOperationResult(
          success: false,
          errorMessage: 'err_esp_required_for_invite',
        ),
      );
    }
    return _membership(home.userId, 'invite', username: targetUsername.trim());
  }

  Future<MemberOperationResult> cancelSentInvite(String targetUsername) =>
      _membership(
        _ref.read(homeConfigProvider).activeConfig.userId,
        'cancel',
        username: targetUsername,
      );

  Future<MemberOperationResult> removeMember(String memberUsername) =>
      _membership(
        _ref.read(homeConfigProvider).activeConfig.userId,
        'remove',
        username: memberUsername,
      );

  Future<MemberOperationResult> rejectInvite(String homeId) =>
      _membership(homeId, 'reject');

  Future<MemberOperationResult> acceptInvite(String homeId) async {
    final provider = _ref.read(homeConfigProvider);
    final previousHome = provider.activeConfig.userId;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final result = await _membership(homeId, 'accept');
    if (!result.success) return result;
    try {
      final shared = await HomeAccessService.sharedConfig(homeId);
      if (shared == null || FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Quyền truy cập nhà đã thay đổi.');
      }
      await provider.saveConfigToStorage(shared);
    } catch (_) {
      return const MemberOperationResult(
        success: false,
        errorMessage: 'Đã nhận lời mời. Hãy làm mới danh sách nhà.',
      );
    }
    try {
      for (final suffix in ['', '_vi', '_en']) {
        await FirebaseMessaging.instance.unsubscribeFromTopic(
          'home_$previousHome$suffix',
        );
      }
      final prefs = await SharedPreferences.getInstance();
      final lang = prefs.getString('app_lang') ?? 'en';
      await FirebaseMessaging.instance.subscribeToTopic('home_${homeId}_$lang');
    } catch (e) {
      debugPrint('Lỗi cập nhật thông báo nhà: $e');
    }
    return result;
  }

  Future<MemberOperationResult> _updateMember(
    String name,
    Map<Object, Object?> Function(String uid) changes,
    String message,
  ) async {
    final home = _ref.read(homeConfigProvider).activeConfig;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (home.role != 'owner' || uid == null) {
      return const MemberOperationResult(
        success: false,
        errorMessage: 'Chỉ chủ nhà có thể phân quyền.',
      );
    }
    try {
      final db = FirebaseFirestore.instance;
      final doc = db.collection('users').doc(home.userId);
      await db.runTransaction((txn) async {
        final data = (await txn.get(doc)).data();
        final members = data?['memberUids'];
        final memberUid = members is Map ? members[name] : null;
        if (data?['uid'] != uid ||
            memberUid is! String ||
            data?['sharedWith'] is! List ||
            !(data!['sharedWith'] as List).contains(name)) {
          throw StateError('Thành viên hoặc quyền chủ nhà đã thay đổi.');
        }
        txn.update(doc, changes(memberUid));
      });
      if (mounted) _ref.invalidate(memberDirectoryProvider);
      return MemberOperationResult(success: true, message: message);
    } catch (e) {
      return MemberOperationResult(success: false, errorMessage: e.toString());
    }
  }

  Future<MemberOperationResult> updateDevicePermissions(
    String name,
    List<String>? devices,
  ) => _updateMember(
    name,
    (uid) => {
      FieldPath(['memberDevicePermissions', name]):
          devices ?? FieldValue.delete(),
      if (uid != name)
        FieldPath(['memberDevicePermissions', uid]): FieldValue.delete(),
    },
    'Đã cập nhật quyền thiết bị cho $name',
  );

  Future<MemberOperationResult> toggleDisableMember(
    String name,
    bool disabled,
  ) => _updateMember(
    name,
    (uid) => {
      'disabledMembers': disabled
          ? FieldValue.arrayUnion([name])
          : FieldValue.arrayRemove([name]),
      'disabledUids': disabled
          ? FieldValue.arrayUnion([uid])
          : FieldValue.arrayRemove([uid]),
    },
    disabled ? 'Đã vô hiệu hóa $name' : 'Đã mở khóa $name',
  );

  Future<MemberOperationResult> toggleAutomationEditor(
    String name,
    bool canEdit,
  ) => _updateMember(
    name,
    (uid) => {
      'automationEditors': canEdit
          ? FieldValue.arrayUnion([name])
          : FieldValue.arrayRemove([name, uid]),
    },
    'Đã cập nhật quyền tự động hóa cho $name',
  );

  Future<MemberOperationResult> changeRole(String name, String role) async {
    if (role != 'member' && role != 'co_owner') {
      return const MemberOperationResult(
        success: false,
        errorMessage: 'Vai trò không hợp lệ.',
      );
    }
    return _updateMember(
      name,
      (uid) => {
        FieldPath(['memberRoles', name]): role,
        if (name != uid) FieldPath(['memberRoles', uid]): FieldValue.delete(),
      },
      'Đã cập nhật vai trò cho $name',
    );
  }
}

final memberControllerProvider =
    StateNotifierProvider.autoDispose<MemberController, bool>((ref) {
      return MemberController(ref);
    });
