import 'dart:async';
import 'package:zenhome_app/core/widgets/dns_error_screen.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:zenhome_app/core/services/google_sign_in_client.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/services/session_manager.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';

import 'package:zenhome_app/features/home/ui/main_layout.dart';
import 'package:zenhome_app/features/auth/ui/google_confirm_screen.dart';
import 'package:zenhome_app/features/auth/ui/register_screen.dart';

mixin AuthHelperMixin<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  
  Future<void> onVerifiedProfile(User user, Map<String, dynamic> data, String name) async {}

  Future<void> enterVerifiedHome(
    User user,
    QuerySnapshot<Map<String, dynamic>> owned,
    QueryDocumentSnapshot<Map<String, dynamic>> profile,
  ) async {
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid ||
        profile.data()['uid'] != user.uid) throw StateError('Phiên đăng nhập đã thay đổi.');
    // Email/phone maintenance may wait for a remote acknowledgement while offline.
    unawaited(onVerifiedProfile(user, profile.data(), profile.id).catchError((Object error) {
      debugPrint('Account metadata sync deferred: ${error.runtimeType}');
    }));
    final synced = await ref.read(homeConfigProvider)
        .syncFromFirestore(targetUsername: profile.id, ownedDocuments: owned)
        .timeout(DnsErrorScreen.authTimeout);
    if (!synced || FirebaseAuth.instance.currentUser?.uid != user.uid) {
      throw StateError('Chưa tải được nhà. Vui lòng thử lại.');
    }
    await _openRestoredHome(user);
  }

  Future<bool> enterServerHome(User user) async {
    SessionHomes? session;
    try {
      session = await HomeAccessService.sessionHomes(user.uid);
    } on MemberDirectoryAccessException {
      rethrow;
    } catch (_) {
      return false;
    }
    if (session == null) return false;
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) throw StateError('Phiên đăng nhập đã thay đổi.');
    final synced = await ref.read(homeConfigProvider).restoreSessionHomes(user, session).timeout(DnsErrorScreen.authTimeout);
    if (!synced) throw StateError('Chưa tải được nhà. Vui lòng thử lại.');
    unawaited(onVerifiedProfile(user, session.profile, session.username).catchError((Object error) {
      debugPrint('Account metadata sync deferred: ${error.runtimeType}');
    }));
    await _openRestoredHome(user);
    return true;
  }

  Future<void> _openRestoredHome(User user) async {
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
    unawaited(SessionManager.recordSession().catchError((Object error) {
      debugPrint('Session record deferred: ${error.runtimeType}');
    }));
    await LoadingOverlay.hideSuccess(delayMs: 600);
    if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
    showFloatingToast(context, context.tr('toast_success'), context.tr('msg_sync_success'));
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainLayout()));
  }

  Future<void> finishGoogleSignIn(UserCredential result, String email, GoogleSignIn google) async {
    final user = result.user!;
    final profiles = FirebaseFirestore.instance.collection('users').where('uid', isEqualTo: user.uid);
    LoadingOverlay.show(context);
    try {
      if (await enterServerHome(user)) return;
      final owned = await profiles.get().timeout(DnsErrorScreen.authTimeout);
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      final profile = HomeAccessService.primaryProfile(owned.docs);
      if (profile != null) {
        await enterVerifiedHome(user, owned, profile);
        return;
      }
      if (owned.docs.isNotEmpty || owned.metadata.isFromCache || result.additionalUserInfo?.isNewUser != true) {
        throw StateError('Chưa xác nhận được hồ sơ tài khoản. Hãy kiểm tra kết nối và thử lại.');
      }

      LoadingOverlay.hide();
      final register = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => GoogleConfirmScreen(email: email)));
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      if (register == true) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => RegisterScreen(isPhone: false, uid: user.uid)));
      }
      if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
      final confirmed = await profiles.get(const GetOptions(source: Source.server)).timeout(DnsErrorScreen.authTimeout);
      if (confirmed.docs.isEmpty && !confirmed.metadata.isFromCache && FirebaseAuth.instance.currentUser?.uid == user.uid) {
        // This credential was freshly created and has no server profile after registration closed.
        await user.delete().timeout(DnsErrorScreen.authTimeout);
        await google.signOut().timeout(DnsErrorScreen.authTimeout);
      }
    } catch (error) {
      await LoadingOverlay.hideError();
      if (!mounted || await DnsErrorScreen.handle(context, error, hosts: ['firestore.googleapis.com']) || !mounted) return;
      showFloatingToast(context, context.tr('error'), error.toString(), isError: true);
    } finally {
      LoadingOverlay.hide();
    }
  }

  Future<void> handleGoogleAuth({String? loginHint}) async {
    var onlineHosts = DnsErrorScreen.googleHosts;
    try {
      if (!googleLoginConfigured) {
        showFloatingToast(context, context.tr('error'), context.tr('err_missing_google_id'), isError: true);
        return;
      }
      final googleSignIn = zenGoogleSignIn;
      await googleSignIn.signOut().timeout(DnsErrorScreen.authTimeout); // Ép buộc hiển thị lại bảng chọn tài khoản
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn().timeout(const Duration(minutes: 2), onTimeout: () => null);
      if (googleUser == null) {
        return;
      }
      if (!googleUser.email.toLowerCase().endsWith('@gmail.com')) {
        await googleSignIn.signOut().timeout(DnsErrorScreen.authTimeout);
        showFloatingToast(context, context.tr('error'), context.tr('err_only_gmail_supported'), isError: true);
        return;
      }
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication.timeout(DnsErrorScreen.authTimeout);
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      onlineHosts = DnsErrorScreen.authHosts;
      final UserCredential userCred = await FirebaseAuth.instance.signInWithCredential(credential).timeout(DnsErrorScreen.authTimeout);

      if (mounted) await finishGoogleSignIn(userCred, googleUser.email, googleSignIn);
    } catch (e) {
      if (!mounted || await DnsErrorScreen.handle(context, e, hosts: onlineHosts) || !mounted) return;
      showFloatingToast(context, context.tr('error'), '${context.tr('error')}: $e', isError: true);
    }
  }
}
