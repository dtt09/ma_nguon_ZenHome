import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/auth/ui/otp_verification_screen.dart';
import 'package:zenhome_app/features/auth/ui/reset_password_screen.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();
  String? _error;
  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _handleSendOtp() async {
    final String input = _phoneController.text.trim();
    if (input.isEmpty) {
      setState(() => _error = context.tr('err_empty_phone_forgot'));
      _phoneFocus.requestFocus();
      return;
    }

    if (input.contains('@')) {
      _sendResetEmail(input);
      return;
    }
    final digits = input.replaceAll(RegExp(r'[ ()-]'), '');
    final phone = digits.startsWith('0')
        ? '+84${digits.substring(1)}'
        : digits.startsWith('+')
        ? digits
        : '+$digits';
    if (RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      _sendOtpToPhone(phone);
    } else {
      setState(() => _error = context.l10n.uiValidLogin);
      _phoneFocus.requestFocus();
    }
  }

  Future<void> _sendResetEmail(String email) async {
    LoadingOverlay.show(context);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') {
        LoadingOverlay.hide();
        if (mounted)
          showFloatingToast(
            context,
            context.tr('error'),
            error.message ?? error.code,
            isError: true,
          );
        return;
      }
    }
    LoadingOverlay.hide();
    if (mounted) {
      final vi = Localizations.localeOf(context).languageCode == 'vi';
      showFloatingToast(
        context,
        context.tr('success'),
        vi
            ? 'Nếu email đã đăng ký, hãy kiểm tra hộp thư để đặt lại mật khẩu.'
            : 'If this email is registered, check your inbox for the password reset link.',
      );
    }
  }

  void _sendOtpToPhone(String phoneNumber) async {
    LoadingOverlay.show(context);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          try {
            final userCred = await FirebaseAuth.instance.signInWithCredential(
              credential,
            );
            final uid = userCred.user!.uid;
            LoadingOverlay.hide();
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ResetPasswordScreen(phoneNumber: phoneNumber, uid: uid),
                ),
              );
            }
          } catch (e) {
            LoadingOverlay.hide();
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          LoadingOverlay.hide();
          if (mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              e.message ?? 'Lỗi gửi OTP',
              isError: true,
            );
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          LoadingOverlay.hide();
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OtpVerificationScreen(
                  verificationId: verificationId,
                  phoneNumber: phoneNumber,
                  isForgotPassword: true,
                ),
              ),
            );
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      LoadingOverlay.hide();
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          e.toString(),
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ZenFormPage(
      title: l.forgot_password,
      subtitle: l.forgot_password_desc,
      icon: LucideIcons.keyRound,
      body: ZenSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ZenField(
              label: l.phone_or_email,
              controller: _phoneController,
              focusNode: _phoneFocus,
              icon: LucideIcons.userRound,
              keyboard: TextInputType.emailAddress,
              action: TextInputAction.done,
              autofillHints: const [AutofillHints.username],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _handleSendOtp(),
              error: _error,
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: l.uiRecoverAccess,
              icon: LucideIcons.arrowRight,
              onPressed: _handleSendOtp,
            ),
          ],
        ),
      ),
    );
  }
}
