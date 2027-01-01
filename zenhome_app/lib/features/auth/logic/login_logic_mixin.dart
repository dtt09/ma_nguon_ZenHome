import 'package:http/http.dart' as http;
import 'package:zenhome_app/core/widgets/dns_error_screen.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'dart:convert';
import 'package:zenhome_app/core/services/backend_http.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';

import 'package:zenhome_app/features/auth/ui/forgot_password_screen.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';
import 'package:zenhome_app/features/auth/logic/auth_helper_mixin.dart';

Uri? loginOrigin(String? active, String builtIn) {
  const publicOrigin = 'https://zenhome.id.vn';
  final uri = Uri.tryParse(active ?? '');
  if (uri == null || !uri.isScheme('https') || uri.host.isEmpty ||
      uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/')) {
    return null;
  }
  if (builtIn.isEmpty) return uri.origin == publicOrigin ? uri : null;
  final pinned = Uri.tryParse(builtIn);
  if (pinned == null || !pinned.isScheme('https') || pinned.host.isEmpty ||
      pinned.userInfo.isNotEmpty || pinned.hasQuery || pinned.hasFragment ||
      (pinned.path.isNotEmpty && pinned.path != '/')) return null;
  return uri.origin == pinned.origin ? uri : null;
}

mixin LoginLogicMixin on ConsumerState<LoginScreen>, AuthHelperMixin<LoginScreen> {
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final FocusNode phoneFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();
  
  bool isGoogleLoading = false;
  bool isLoading = false;
  bool obscurePassword = true;
  String? phoneError;
  String? passwordError;

  void initLoginLogic() {
    phoneFocus.addListener(() { if (mounted) setState(() {}); });
    passwordFocus.addListener(() { if (mounted) setState(() {}); });
  }

  void disposeLoginLogic() {
    phoneController.dispose();
    passwordController.dispose();
    phoneFocus.dispose();
    passwordFocus.dispose();
  }

  @override
  Future<void> onVerifiedProfile(User user, Map<String, dynamic> data, String username) async {
    final providers = user.providerData.map((p) => p.providerId).toList();
    bool hasGoogle = providers.contains('google.com');
    
    String currentAuthEmail = user.email ?? '';
    String phoneInDb = data['phoneNumber'] ?? '';
    
    if (currentAuthEmail.isNotEmpty) {
      if (!currentAuthEmail.endsWith('@zenhome.local')) {
        // Nếu có Google và là @gmail.com thì đồng bộ vào Firestore
        if (hasGoogle && currentAuthEmail.toLowerCase().endsWith('@gmail.com')) {
          if (data['email'] != currentAuthEmail) {
            try {
              await FirebaseFirestore.instance.collection('users').doc(username).update({
                'email': currentAuthEmail
              });
            } catch (_) {}
          }
        } else {
          // Trục xuất email nếu không còn liên kết Google hoặc không phải @gmail.com
          String fallbackEmail = phoneInDb.isNotEmpty
              ? '${phoneInDb.replaceAll('+', '')}@zenhome.local'
              : 'ghost_${user.uid.substring(0, 5)}@zenhome.local';
          try {
            await FirebaseFirestore.instance.collection('unlink_requests').doc(user.uid).set({
              'uid': user.uid,
              'type': 'cleanup',
              'fallbackEmail': fallbackEmail
            });
            if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
            await FirebaseFirestore.instance.collection('users').doc(username).update({
              'email': FieldValue.delete()
            });
          } catch (e) {
            debugPrint('Could not request email eviction: $e');
          }
        }
      } else {
        // Chuẩn hóa email ảo nếu SĐT bị thay đổi
        if (phoneInDb.isNotEmpty && FirebaseAuth.instance.currentUser?.uid == user.uid) {
          String expectedDummy = '${phoneInDb.replaceAll('+', '')}@zenhome.local';
          if (currentAuthEmail != expectedDummy) {
            try {
              await FirebaseFirestore.instance.collection('unlink_requests').doc(user.uid).set({
                'uid': user.uid,
                'type': 'sync',
                'fallbackEmail': expectedDummy
              });
            } catch (e) {
              debugPrint('Could not request dummy email update: $e');
            }
          }
        }
      }
    }

    // Đồng bộ vào bảng phone_lookup để đảm bảo luôn tra cứu được khi đăng nhập bằng SĐT
    if (phoneInDb.isNotEmpty && FirebaseAuth.instance.currentUser?.uid == user.uid) {
      String expectedPhone = phoneInDb;
      if (expectedPhone.startsWith('0')) expectedPhone = '+84${expectedPhone.substring(1)}';
      else if (!expectedPhone.startsWith('+')) expectedPhone = '+$expectedPhone';

      String targetEmail = currentAuthEmail.isNotEmpty
          ? currentAuthEmail
          : (data['email'] ?? '${expectedPhone.replaceAll('+', '')}@zenhome.local');

      try {
        await FirebaseFirestore.instance.collection('phone_lookup').doc(expectedPhone).set({
          'email': targetEmail,
          'username': username,
          'uid': user.uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Could not sync phone_lookup in _verifyAndCleanEmail: $e');
      }
    }
  }

  void handlePhoneLogin() async {
    final String rawInput = phoneController.text.trim();
    final String input = RegExp(r'^[+0-9 ()-]+$').hasMatch(rawInput)
        ? rawInput.replaceAll(RegExp(r'[ ()-]'), '') : rawInput;
    final String password = passwordController.text;
    
    setState(() {
      phoneError = input.isEmpty ? context.tr('err_empty_field') : null;
      passwordError = password.isEmpty ? context.tr('err_empty_field') : null;
    });

    if (input.isEmpty || password.isEmpty) {
      return;
    }

    LoadingOverlay.show(context);
    String emailToLogin = input;
    var loginHosts = DnsErrorScreen.authHosts;
    try {
      if (!input.contains('@')) {
        final phone = RegExp(r'^\+?\d{9,15}$').hasMatch(input);
        final identifier = !phone ? input : input.startsWith('0') ? '+84${input.substring(1)}'
            : input.startsWith('+') ? input : '+$input';
        const builtIn = AppUpdateService.fallbackServerUrl;
        // A discovered URL alone must never decide where a password goes.
        // Only enable the production alias resolver once the deployment has
        // published the same HTTPS origin as this signed app.
        final active = builtIn.isNotEmpty
            ? builtIn
            : await AppUpdateService.getLiveServerBaseUrl();
        final base = loginOrigin(active, builtIn);
        if (base == null) {
          throw FirebaseAuthException(code: 'service-unavailable');
        }
        loginHosts = [base.host];
        final request = http.Request('POST', base.resolve('/api/v1/auth/resolve-login'))
          ..followRedirects = false
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode({'identifier': identifier, 'password': password});
        final response = await backendHttp.send(request).then(http.Response.fromStream)
            .timeout(const Duration(seconds: 12));
        if (response.statusCode != 200) {
          throw FirebaseAuthException(code: response.statusCode == 429 ? 'too-many-requests'
              : response.statusCode == 503 ? 'service-unavailable' : 'invalid-credential');
        }
        emailToLogin = jsonDecode(response.body)['email'] as String;
      }
      loginHosts = DnsErrorScreen.authHosts;
      final userCred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: emailToLogin, password: password).timeout(DnsErrorScreen.authTimeout);
      loginHosts = ['firestore.googleapis.com'];

      if (await enterServerHome(userCred.user!)) return;
      final query = await FirebaseFirestore.instance.collection('users').where('uid', isEqualTo: userCred.user!.uid).get().timeout(DnsErrorScreen.authTimeout);
      
      final primary = HomeAccessService.primaryProfile(query.docs);
      if (query.docs.isNotEmpty && primary == null) {
        throw StateError('Không xác định được tài khoản chính.');
      }
      if (primary != null) {
          await enterVerifiedHome(userCred.user!, query, primary);
      } else {
          await FirebaseAuth.instance.signOut();
          await LoadingOverlay.hideError();
          showFloatingToast(context, context.tr('error'), context.tr('err_user_not_found'), isError: true);
      }
    } on FirebaseAuthException catch (e) {
      await LoadingOverlay.hideError();
      if (!mounted || await DnsErrorScreen.handle(context, e, hosts: loginHosts) || !mounted) return;
      if (e.code == 'service-unavailable' && !input.contains('@')) {
        final vi = Localizations.localeOf(context).languageCode == 'vi';
        showFloatingToast(
          context, context.tr('error'),
          vi ? 'Chưa thể tra cứu tài khoản. Hãy dùng email đã đăng ký hoặc đăng nhập bằng Google.'
             : 'Account lookup is unavailable. Use your registered email or sign in with Google.',
          isError: true,
        );
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
          final isGoogleCandidate = emailToLogin.toLowerCase().endsWith('@gmail.com');
          final errorMsg = isGoogleCandidate
              ? 'Sai mật khẩu! Nếu tài khoản này đăng ký qua Google, vui lòng chọn "Đăng nhập bằng Google".'
              : context.tr('err_invalid_login');
          showFloatingToast(context, context.tr('error'), errorMsg, isError: true);
      } else if (e.code == 'too-many-requests') {
          showFloatingToast(context, context.tr('error'), context.tr('err_too_many_requests'), isError: true);
      } else if (e.code == 'user-not-found' || e.code == 'invalid-email') {
          showFloatingToast(context, context.tr('error'), context.tr('err_phone_not_registered'), isError: true);
      } else {
          showFloatingToast(context, context.tr('error'), '${context.tr('error')}: ${e.message}', isError: true);
      }
    } catch (e) {
      await LoadingOverlay.hideError();
      if (!mounted || await DnsErrorScreen.handle(context, e, hosts: loginHosts) || !mounted) return;
      showFloatingToast(context, context.tr('error'), '${context.tr('err_generic')} $e', isError: true);
    }
  }
  
  void handleForgotPassword() {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()));
  }

  Future<void> handleGoogleLogin() async {
    if (isGoogleLoading) return;
    setState(() => isGoogleLoading = true);
    try {
      await handleGoogleAuth();
    } finally {
      if (mounted) setState(() => isGoogleLoading = false);
    }
  }
}
