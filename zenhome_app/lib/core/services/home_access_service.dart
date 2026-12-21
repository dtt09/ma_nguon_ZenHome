import 'package:flutter/material.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zenhome_app/core/services/backend_http.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';

class MemberDirectoryAccessException implements Exception {
  const MemberDirectoryAccessException();
}

typedef SessionHomes = ({String username, Map<String, dynamic> profile, List<SmartConfig> homes});

class HomeAccessService {
  static QueryDocumentSnapshot<Map<String, dynamic>>? primaryProfile(
    Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final primary = docs.where((doc) => doc.data()['isSubHome'] != true);
    return primary.length == 1 ? primary.single : null;
  }

  static Future<QueryDocumentSnapshot<Map<String, dynamic>>?> findPrimary(
    String uid, {
    GetOptions? options,
  }) async {
    final result = await FirebaseFirestore.instance
        .collection('users')
        .where('uid', isEqualTo: uid)
        .get(options);
    return primaryProfile(result.docs);
  }

  static Future<({Uri uri, Map<String, String> headers})> _endpoint(
    String homeId,
    String operation,
  ) => _apiEndpoint('users/${Uri.encodeComponent(homeId)}/$operation');

  static Future<({Uri uri, Map<String, String> headers})> _apiEndpoint(String path) async {
    final base = await AppUpdateService.getLiveServerBaseUrl();
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null || !AppUpdateService.isSecureUrl(base)) {
      throw StateError('Chưa kết nối được máy chủ xác thực.');
    }
    return (
      uri: Uri.parse('$base/api/v1/$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
  }

  static Future<SessionHomes?> sessionHomes(String uid) async {
    final endpoint = await _apiEndpoint('auth/session-homes').timeout(const Duration(seconds: 7));
    final response = await backendHttp.get(endpoint.uri, headers: endpoint.headers).timeout(const Duration(seconds: 8));
    if (response.statusCode == 404) return null;
    if (response.statusCode == 401 || response.statusCode == 403) throw const MemberDirectoryAccessException();
    if (response.statusCode != 200) throw StateError('HTTP ${response.statusCode}');
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final name = body['username'];
    if (body['uid'] != uid || name is! String || name.isEmpty || FirebaseAuth.instance.currentUser?.uid != uid) {
      throw const MemberDirectoryAccessException();
    }
    final homes = (body['homes'] as List).cast<Map<String, dynamic>>().map((data) {
      if (data['role'] == 'owner' && data['ownerEmail'] == name) return SmartConfig.fromJson(data);
      return SmartConfig.shared(data['userId'] as String, data);
    }).toList();
    if (!homes.any((home) => home.role == 'owner' && home.userId == name && !home.isSubHome)) {
      throw const MemberDirectoryAccessException();
    }
    return (username: name, profile: body['profile'] as Map<String, dynamic>, homes: homes);
  }

  static Future<SmartConfig?> sharedConfig(String homeId) async {
    final endpoint = await _endpoint(homeId, 'shared-config');
    final response = await backendHttp
        .get(endpoint.uri, headers: endpoint.headers)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 403 || response.statusCode == 404) return null;
    if (response.statusCode != 200)
      throw StateError(
        'Không thể tải quyền nhà (HTTP ${response.statusCode}).',
      );
    final data =
        jsonDecode(utf8.decode(response.bodyBytes))['data']
            as Map<String, dynamic>;
    return SmartConfig.shared(homeId, data);
  }

  static Future<Map<String, dynamic>> memberDirectory(String homeId) async {
    final endpoint = await _endpoint(
      homeId,
      'membership',
    ).timeout(const Duration(seconds: 7));
    final response = await backendHttp
        .get(endpoint.uri, headers: endpoint.headers)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 401 ||
        response.statusCode == 403 ||
        (response.statusCode == 404 &&
            response.headers['content-type']?.contains('application/json') ==
                true)) {
      throw const MemberDirectoryAccessException();
    }
    if (response.statusCode != 200) {
      throw StateError('HTTP ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  static Future<void> post(
    String homeId,
    String operation,
    Map<String, dynamic> data,
  ) async {
    final endpoint = await _endpoint(homeId, operation);
    final response = await backendHttp
        .post(endpoint.uri, headers: endpoint.headers, body: jsonEncode(data))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode ~/ 100 == 2) return;
    final body =
        response.headers['content-type']?.contains('application/json') == true
        ? jsonDecode(utf8.decode(response.bodyBytes))
        : null;
    throw StateError(
      body is Map && body['error'] is String
          ? body['error']
          : 'Không thể cập nhật nhà (HTTP ${response.statusCode}).',
    );
  }

  static Future<bool> saveAutomation(
    BuildContext context,
    SmartConfig home,
    String section,
    String id,
    String operation, [
    Map<String, dynamic>? data,
  ]) async {
    try {
      // Countdown commands already use this authenticated server. Store their
      // history through the same connection when direct Firestore is offline.
      if (home.role != 'owner' || section == 'timers') {
        await post(home.userId, 'automation-record', {
          'section': section,
          'id': id,
          'operation': operation,
          if (data != null) 'data': data,
        });
      } else {
        final doc = FirebaseFirestore.instance
            .collection('users')
            .doc(home.userId)
            .collection(section)
            .doc(id);
        switch (operation) {
          case 'set':
            await doc.set(data!);
          case 'update':
            await doc.update(data!);
          case 'delete':
            await doc.delete();
          default:
            throw ArgumentError.value(operation);
        }
      }
      return true;
    } catch (error) {
      if (context.mounted)
        showFloatingToast(
          context,
          context.tr('error'),
          error.toString(),
          isError: true,
        );
      return false;
    }
  }

  static Future<void> membership(
    String homeId,
    String action, {
    String? username,
  }) => post(homeId, 'membership', {
    'action': action,
    if (username != null) 'username': username,
  });
}
