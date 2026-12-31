import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/phone_verification.dart';
import 'package:zenhome_app/core/widgets/dns_error_screen.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'pin_entry.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/utils/reauth_helper.dart';

class UpdateEmailPhoneScreen extends StatefulWidget {
  final bool isPhone;
  const UpdateEmailPhoneScreen({super.key, required this.isPhone});

  @override
  State<UpdateEmailPhoneScreen> createState() => _UpdateEmailPhoneScreenState();
}

class _UpdateEmailPhoneScreenState extends State<UpdateEmailPhoneScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _isLoading = false;
  bool _codeSent = false;
  String _verificationId = '';

  @override
  void dispose() {
    _inputController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String? _inputError;
  bool _verifying = false;
  void _sendOtp() async {
    if (_isLoading) return;
    if (_inputController.text.isEmpty) {
      setState(
        () => _inputError = context.tr(
          widget.isPhone ? 'err_empty_phone' : 'err_empty_email',
        ),
      );
      return;
    }

    // Yêu cầu xác thực lại
    bool isReauthed = await ReauthHelper.reauthenticate(
      context,
      reason: context.tr('reason_update_contact'),
    );
    if (!isReauthed) return;

    if (widget.isPhone) {
      String phoneNumber = _inputController.text.trim();
      if (phoneNumber.startsWith('0')) {
        phoneNumber = '+84${phoneNumber.substring(1)}';
      } else if (!phoneNumber.startsWith('+')) {
        phoneNumber = '+$phoneNumber';
      }

      if (!mounted) return;
      setState(() => _isLoading = true);

      await startPhoneVerification(
        phoneNumber: phoneNumber,
        verificationCompleted: (_) {},
        verificationFailed: (e) async {
          if (!mounted) return;
          setState(() => _isLoading = false);
          if (await DnsErrorScreen.handle(context, e) || !mounted) return;
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_send_otp'),
            isError: true,
          );
        },
        codeSent: (verId, forceResendingToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verId;
            _codeSent = true;
            _isLoading = false;
          });
        },
      );
    } else {
      // Đổi Email
      if (!mounted) return;
      LoadingOverlay.show(context);
      try {
        await user!
            .verifyBeforeUpdateEmail(_inputController.text.trim())
            .timeout(DnsErrorScreen.authTimeout);
        LoadingOverlay.hide();
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('toast_success'),
            context.tr('msg_verify_email_sent'),
            isError: false,
          );
          Navigator.pop(context);
        }
      } on FirebaseAuthException catch (e) {
        LoadingOverlay.hide();
        if (!mounted || await DnsErrorScreen.handle(context, e) || !mounted)
          return;
        if (e.code == 'email-already-in-use') {
          if (mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              context.tr('err_email_already_linked'),
              isError: true,
            );
          }
        } else {
          if (mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              e.message ?? context.tr('err_update_email'),
              isError: true,
            );
          }
        }
      } catch (e) {
        LoadingOverlay.hide();
        if (!mounted || await DnsErrorScreen.handle(context, e) || !mounted)
          return;
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_update_email'),
            isError: true,
          );
        }
      }
    }
  }

  Future<void> _verifyOtpAndSave() async {
    if (_otpController.text.length != 6 || _verifying) return;
    setState(() => _verifying = true);
    try {
      await _verifyContact();
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _verifyContact() async {
    LoadingOverlay.show(context);
    try {
      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: _otpController.text.trim(),
      );

      try {
        await user!
            .linkWithCredential(credential)
            .timeout(DnsErrorScreen.authTimeout);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'credential-already-in-use') {
          LoadingOverlay.hide();
          if (mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              context.tr('err_phone_already_linked'),
              isError: true,
            );
          }
          return;
        } else if (e.code == 'provider-already-linked') {
          await user!
              .updatePhoneNumber(credential)
              .timeout(DnsErrorScreen.authTimeout);
        } else {
          rethrow;
        }
      }

      String? username;
      Map<String, dynamic>? userDocData;
      final primary = await HomeAccessService.findPrimary(user!.uid);
      if (primary != null) {
        username = primary.id;
        userDocData = primary.data();
      }

      if (username != null) {
        String phoneNumber = _inputController.text.trim();
        if (phoneNumber.startsWith('0')) {
          phoneNumber = '+84${phoneNumber.substring(1)}';
        } else if (!phoneNumber.startsWith('+')) {
          phoneNumber = '+$phoneNumber';
        }

        // Xóa SĐT cũ khỏi bảng tra cứu phone_lookup nếu đã đổi sang số khác
        final oldPhone = userDocData?['phoneNumber'] as String?;
        if (oldPhone != null &&
            oldPhone.isNotEmpty &&
            oldPhone != phoneNumber) {
          try {
            await FirebaseFirestore.instance
                .collection('phone_lookup')
                .doc(oldPhone)
                .delete();
          } catch (_) {}
        }

        await FirebaseFirestore.instance
            .collection('users')
            .doc(username)
            .update({'phoneNumber': phoneNumber});

        // Xác định email đăng nhập thật để ánh xạ vào phone_lookup
        String emailForLookup = '';
        if (user!.email != null &&
            !user!.email!.endsWith('@zenhome.local') &&
            user!.email!.isNotEmpty) {
          emailForLookup = user!.email!;
        } else if (userDocData != null &&
            userDocData.containsKey('email') &&
            userDocData['email'].toString().isNotEmpty) {
          emailForLookup = userDocData['email'];
        } else {
          emailForLookup = '${phoneNumber.replaceAll('+', '')}@zenhome.local';
        }

        await FirebaseFirestore.instance
            .collection('phone_lookup')
            .doc(phoneNumber)
            .set({
              'email': emailForLookup,
              'username': username,
              'uid': user!.uid,
              'updatedAt': FieldValue.serverTimestamp(),
            });
      }

      LoadingOverlay.hide();
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.tr('msg_update_phone_success'),
        );
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      LoadingOverlay.hide();
      if (!mounted || await DnsErrorScreen.handle(context, e) || !mounted)
        return;
      if (e.code == 'invalid-verification-code') {
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_invalid_otp'),
            isError: true,
          );
        }
      } else if (e.code == 'credential-already-in-use') {
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_phone_already_linked'),
            isError: true,
          );
        }
      } else {
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('error'),
            e.message ?? 'Lỗi xác thực',
            isError: true,
          );
        }
      }
    } catch (e) {
      LoadingOverlay.hide();
      if (!mounted || await DnsErrorScreen.handle(context, e) || !mounted)
        return;
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_invalid_otp'),
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phone = widget.isPhone;
    return ZenFormPage(
      title: phone ? l.update_phone_title : l.update_email_title,
      icon: phone ? LucideIcons.smartphone : LucideIcons.mail,
      subtitle: phone ? l.enter_new_phone_desc : l.enter_new_email_desc,
      body: ZenSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ZenField(
              label: phone ? l.phone_number : l.email_address,
              icon: phone ? LucideIcons.phone : LucideIcons.mail,
              controller: _inputController,
              keyboard: phone
                  ? TextInputType.phone
                  : TextInputType.emailAddress,
              enabled: !_codeSent && !_isLoading,
              action: TextInputAction.done,
              error: _inputError,
              onChanged: (_) {
                if (_inputError != null) setState(() => _inputError = null);
              },
            ),
            const SizedBox(height: 18),
            if (_codeSent && phone) ...[
              Text(l.enter_6_digit_otp),
              const SizedBox(height: 12),
              PinEntry(
                controller: _otpController,
                readOnly: _verifying,
                onCompleted: (_) => _verifyOtpAndSave(),
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _otpController,
                builder: (_, value, _) => PrimaryButton(
                  label: l.btn_confirm_update,
                  icon: LucideIcons.badgeCheck,
                  isLoading: _verifying,
                  onPressed: value.text.length == 6 ? _verifyOtpAndSave : null,
                ),
              ),
            ] else
              PrimaryButton(
                label: phone ? l.send_otp : l.send_verify_email,
                icon: phone ? LucideIcons.messageSquare : LucideIcons.mailOpen,
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _sendOtp,
              ),
          ],
        ),
      ),
    );
  }
}
