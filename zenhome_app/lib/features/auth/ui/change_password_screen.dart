import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:io';
import 'package:flutter_windowmanager_plus/flutter_windowmanager_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zenhome_app/core/widgets/password_strength_card.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/auth/ui/forgot_password_screen.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _oldPassController = TextEditingController();
  final TextEditingController _newPassController = TextEditingController();
  final TextEditingController _confirmPassController = TextEditingController();

  bool _isLoading = false;
  bool _obscureOldPass = true;
  bool _obscureNewPass = true;
  bool _obscureConfirmPass = true;
  String? _passwordError, _confirmError;
  void _clearErrors() {
    if (_passwordError != null || _confirmError != null)
      setState(() {
        _passwordError = null;
        _confirmError = null;
      });
  }

  String? _oldError;
  bool _hasPasswordProvider = false;

  @override
  void initState() {
    super.initState();
    _hasPasswordProvider =
        user?.providerData.any((p) => p.providerId == 'password') ?? false;
    if (Platform.isAndroid) {
      FlutterWindowManagerPlus.addFlags(FlutterWindowManagerPlus.FLAG_SECURE);
    }
  }

  @override
  void dispose() {
    if (Platform.isAndroid) {
      FlutterWindowManagerPlus.clearFlags(FlutterWindowManagerPlus.FLAG_SECURE);
    }
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (_isLoading) return;
    final l = context.l10n;
    if (_hasPasswordProvider && _oldPassController.text.isEmpty) {
      setState(() => _oldError = l.err_empty_old_pass);
      return;
    }
    if (!PasswordStrengthCard.isPasswordValid(_newPassController.text)) {
      setState(() => _passwordError = l.err_firebase_weak_password);
      return;
    }
    if (_newPassController.text != _confirmPassController.text) {
      setState(() => _confirmError = l.err_pass_mismatch);
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_hasPasswordProvider) {
        AuthCredential credential = EmailAuthProvider.credential(
          email: user!.email!,
          password: _oldPassController.text.trim(),
        );
        await user!.reauthenticateWithCredential(credential);
      }

      await user!.updatePassword(_newPassController.text.trim());
      await user!.reload();

      if (!mounted) return;
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.tr('password_updated_success'),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        setState(() => _oldError = l.err_wrong_old_pass);
      } else {
        showFloatingToast(
          context,
          context.tr('error'),
          e.message ?? context.tr('error'),
          isError: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('error'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ZenFormPage(
      title: l.change_password,
      subtitle: l.reset_password_desc,
      icon: LucideIcons.lockKeyhole,

      body: ZenSurface(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_hasPasswordProvider) ...[
                ZenField(
                  label: l.old_password,
                  controller: _oldPassController,
                  icon: LucideIcons.keyRound,
                  error: _oldError,
                  autofillHints: const [AutofillHints.password],
                  obscure: _obscureOldPass,
                  onToggle: () =>
                      setState(() => _obscureOldPass = !_obscureOldPass),
                  onChanged: (_) {
                    if (_oldError != null) setState(() => _oldError = null);
                  },
                  trailing: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    ),
                    child: Text(l.forgot_password),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              ZenField(
                label: l.new_password,
                controller: _newPassController,
                icon: LucideIcons.lockKeyhole,
                error: _passwordError,
                autofillHints: const [AutofillHints.newPassword],
                obscure: _obscureNewPass,
                onChanged: (_) => _clearErrors(),
                onToggle: () =>
                    setState(() => _obscureNewPass = !_obscureNewPass),
              ),
              const SizedBox(height: 12),
              LivePasswordRules(controller: _newPassController),
              const SizedBox(height: 16),
              ZenField(
                label: l.confirm_new_password,
                controller: _confirmPassController,
                icon: LucideIcons.lockKeyhole,
                error: _confirmError,
                onChanged: (_) => _clearErrors(),
                obscure: _obscureConfirmPass,
                onToggle: () =>
                    setState(() => _obscureConfirmPass = !_obscureConfirmPass),
                action: TextInputAction.done,
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: l.update_password,
                icon: LucideIcons.check,
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _updatePassword,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
