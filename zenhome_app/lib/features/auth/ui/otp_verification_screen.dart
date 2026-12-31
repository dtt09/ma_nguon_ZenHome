import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'pin_entry.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/services/session_manager.dart';
import 'package:zenhome_app/features/home/ui/main_layout.dart';
import 'package:zenhome_app/features/auth/ui/register_screen.dart';
import 'package:zenhome_app/features/auth/ui/reset_password_screen.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  final String verificationId;
  final String phoneNumber;
  final bool isRegistration;
  final bool isForgotPassword;
  const OtpVerificationScreen({
    super.key,
    required this.verificationId,
    required this.phoneNumber,
    this.isRegistration = false,
    this.isForgotPassword = false,
  });

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _pinController = TextEditingController();
  final _pinFocusNode = FocusNode();
  late String _currentVerificationId;
  Timer? _timer;
  final _remaining = ValueNotifier<int>(300);
  bool _isVerifying = false;
  String? _pinError;
  bool get _canResend => _remaining.value == 0;
  @override
  void initState() {
    super.initState();
    _currentVerificationId = widget.verificationId;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _remaining.value = 300;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _remaining.value <= 0) {
        timer.cancel();
        return;
      }
      _remaining.value--;
      if (_remaining.value == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _remaining.dispose();
    _pinFocusNode.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _verifyOtp() async {
    if (_pinController.text.length != 6 ||
        _isVerifying ||
        _remaining.value <= 0)
      return;

    setState(() => _isVerifying = true);
    LoadingOverlay.show(context);
    try {
      // 1. Tạo credential từ OTP
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _currentVerificationId,
        smsCode: _pinController.text.trim(),
      );

      final userCred = await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
      final uid = userCred.user!.uid;

      LoadingOverlay.hide();

      if (widget.isRegistration) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => RegisterScreen(
                isPhone: true,
                phoneNumber: widget.phoneNumber,
                uid: uid,
              ),
            ),
          );
        }
      } else if (widget.isForgotPassword) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ResetPasswordScreen(
                phoneNumber: widget.phoneNumber,
                uid: uid,
              ),
            ),
          );
        }
      } else {
        await SessionManager.recordSession();
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const MainLayout()),
            (r) => false,
          );
        }
      }
    } catch (e) {
      LoadingOverlay.hide();
      if (mounted) {
        setState(() {
          _isVerifying = false;
          _pinError = context.tr('err_invalid_otp');
        });
      }
    }
  }

  void _resendOtp() async {
    if (!_canResend) return;
    LoadingOverlay.show(context);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: widget.phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) {},
        verificationFailed: (FirebaseAuthException e) {
          LoadingOverlay.hide();
          if (mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              e.message ?? context.tr('err_send_otp'),
              isError: true,
            );
          }
        },
        codeSent: (String newVerificationId, int? resendToken) {
          LoadingOverlay.hide();
          if (mounted) {
            _currentVerificationId = newVerificationId;
            _pinController.clear();
            setState(() => _pinError = null);
            showFloatingToast(
              context,
              context.tr('toast_success'),
              context.tr('msg_otp_resent'),
            );
            _startTimer();
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (_) {
      LoadingOverlay.hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return ZenFormPage(
      title: l.verify_otp,
      subtitle: '${l.otp_sent_to} ${widget.phoneNumber}',
      icon: LucideIcons.messageSquareText,
      body: ZenSurface(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.enter_6_digit_otp, style: type.bodyMedium),
            const SizedBox(height: 18),
            PinEntry(
              controller: _pinController,
              focusNode: _pinFocusNode,
              readOnly: _isVerifying,
              onChanged: (_) {
                if (_pinError != null) setState(() => _pinError = null);
              },
              onCompleted: (_) => _verifyOtp(),
            ),
            if (_pinError != null) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  _pinError!,
                  style: type.bodySmall!.copyWith(color: c.danger.ink),
                ),
              ),
            ],
            const SizedBox(height: 18),
            ValueListenableBuilder<int>(
              valueListenable: _remaining,
              builder: (context, seconds, _) {
                final clock =
                    '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      seconds > 0 ? l.resend_otp_in(clock) : l.uiOtpExpired,
                      textAlign: TextAlign.center,
                      style: type.bodyMedium!.tabular.copyWith(
                        color: seconds > 0 ? c.textSecondary : c.danger.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(l.did_not_receive_otp),
                        TextButton(
                          onPressed: _canResend && !_isVerifying
                              ? () {
                                  HapticFeedback.lightImpact();
                                  _resendOtp();
                                }
                              : null,
                          child: Text(l.resend),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _pinController,
                      builder: (_, value, _) => PrimaryButton(
                        icon: LucideIcons.badgeCheck,
                        label: l.btn_verify_otp,
                        isLoading: _isVerifying,
                        onPressed:
                            value.text.length == 6 &&
                                seconds > 0 &&
                                !_isVerifying
                            ? () {
                                HapticFeedback.lightImpact();
                                _verifyOtp();
                              }
                            : null,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
