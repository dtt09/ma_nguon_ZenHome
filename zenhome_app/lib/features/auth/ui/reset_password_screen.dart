import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:zenhome_app/core/widgets/password_strength_card.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String phoneNumber;
  final String uid;

  const ResetPasswordScreen({
    super.key,
    required this.phoneNumber,
    required this.uid,
  });

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _passwordError, _confirmError;
  void _clearErrors() {
    if (_passwordError != null || _confirmError != null)
      setState(() {
        _passwordError = null;
        _confirmError = null;
      });
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _handleResetPassword() async {
    final String password = _passwordController.text;
    final String confirmPassword = _confirmPasswordController.text;
    final l = context.l10n;
    if (password.isEmpty || confirmPassword.isEmpty) {
      setState(() {
        _passwordError = password.isEmpty ? l.err_empty_field : null;
        _confirmError = confirmPassword.isEmpty ? l.err_empty_field : null;
      });
      (password.isEmpty ? _passwordFocus : _confirmPasswordFocus)
          .requestFocus();
      return;
    }
    if (password != confirmPassword) {
      setState(() => _confirmError = l.err_pass_mismatch);
      _confirmPasswordFocus.requestFocus();
      return;
    }
    if (!PasswordStrengthCard.isPasswordValid(password)) {
      setState(() => _passwordError = l.err_firebase_weak_password);
      _passwordFocus.requestFocus();
      return;
    }
    LoadingOverlay.show(context);
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && currentUser.uid == widget.uid) {
        // Người dùng đã đăng nhập bằng Phone Provider qua OTP
        await currentUser.updatePassword(password);

        // Liên kết với Email Provider (nếu chưa có)
        final String dummyEmail =
            '${widget.phoneNumber.replaceAll('+', '')}@zenhome.local';
        try {
          final cred = EmailAuthProvider.credential(
            email: dummyEmail,
            password: password,
          );
          await currentUser.linkWithCredential(cred);
        } catch (_) {
          // Bỏ qua nếu đã liên kết từ trước
        }
      }

      LoadingOverlay.hide();
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.tr('password_updated_success'),
        );
        FirebaseAuth.instance.signOut();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (r) => false,
        );
      }
    } catch (e) {
      LoadingOverlay.hide();
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          '${context.tr('err_generic')}: $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ZenFormPage(
      title: l.reset_password_title,
      subtitle: l.reset_password_desc,
      icon: LucideIcons.lockKeyhole,
      back: Navigator.canPop(context),
      body: ZenSurface(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ZenField(
                label: l.new_password,
                controller: _passwordController,
                focusNode: _passwordFocus,
                icon: LucideIcons.lockKeyhole,
                error: _passwordError,
                autofillHints: const [AutofillHints.newPassword],
                obscure: _obscurePassword,
                onChanged: (_) => _clearErrors(),
                onToggle: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              const SizedBox(height: 12),
              LivePasswordRules(controller: _passwordController),
              const SizedBox(height: 16),
              ZenField(
                label: l.confirm_new_password,
                controller: _confirmPasswordController,
                focusNode: _confirmPasswordFocus,
                icon: LucideIcons.lockKeyhole,
                error: _confirmError,
                onChanged: (_) => _clearErrors(),
                obscure: _obscureConfirmPassword,
                onToggle: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                action: TextInputAction.done,
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: l.update_password,
                icon: LucideIcons.check,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _handleResetPassword();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
