import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/providers/theme_provider.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/widgets/password_strength_card.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/services/session_manager.dart';
import 'package:zenhome_app/features/home/ui/main_layout.dart';
import 'package:zenhome_app/features/auth/ui/otp_verification_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  final bool isPhone;
  final String? phoneNumber;
  final String? uid;
  final int initialTab;

  const RegisterScreen({
    super.key,
    this.isPhone = false,
    this.phoneNumber,
    this.uid,
    this.initialTab = 0,
  });

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  late int _selectedTab;
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneInputController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneInputFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _usernameError;
  final _errors = <String, String>{};
  void _clear(String key) {
    if (_errors.containsKey(key)) setState(() => _errors.remove(key));
  }

  void _error(String key, String msg, FocusNode focus) {
    setState(() => _errors[key] = msg);
    focus.requestFocus();
  }

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.isPhone ? 1 : widget.initialTab;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneInputController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _usernameFocus.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneInputFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  void _checkUsernameValidity(String value) {
    final username = value.trim();
    _errors.remove('username');
    setState(() {
      _usernameError =
          username.isNotEmpty &&
              !RegExp(r'^[a-zA-Z0-9_-]{1,96}$').hasMatch(username)
          ? context.tr('err_invalid_username')
          : null;
    });
  }

  void _handleSendPhoneOtp() async {
    final String input = _phoneInputController.text.trim();
    if (input.isEmpty) {
      _error('phone', context.tr('err_empty_field'), _phoneInputFocus);
      return;
    }
    LoadingOverlay.show(context);
    try {
      String phoneNumber = input;
      if (phoneNumber.startsWith('0')) {
        phoneNumber = '+84${phoneNumber.substring(1)}';
      } else if (!phoneNumber.startsWith('+')) {
        phoneNumber = '+$phoneNumber';
      }

      bool isRegistered = false;
      try {
        final phoneDoc = await FirebaseFirestore.instance
            .collection('phone_lookup')
            .doc(phoneNumber)
            .get();
        if (phoneDoc.exists) {
          isRegistered = true;
        }
      } catch (_) {}

      if (!isRegistered) {
        try {
          final query = await FirebaseFirestore.instance
              .collection('users')
              .where('phoneNumber', isEqualTo: phoneNumber)
              .get();
          if (query.docs.isNotEmpty) {
            isRegistered = true;
          }
        } catch (_) {}
      }

      if (isRegistered) {
        LoadingOverlay.hide();
        if (!mounted) return;
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_phone_already_registered'),
          isError: true,
        );
        return;
      }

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
                  builder: (context) => RegisterScreen(
                    isPhone: true,
                    phoneNumber: phoneNumber,
                    uid: uid,
                  ),
                ),
              );
            }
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
        },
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
        codeSent: (String verificationId, int? resendToken) {
          LoadingOverlay.hide();
          if (mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OtpVerificationScreen(
                  verificationId: verificationId,
                  phoneNumber: phoneNumber,
                  isRegistration: true,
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
          '${context.tr('err_generic')}: $e',
          isError: true,
        );
      }
    }
  }

  void _showConfirmationDialog() async {
    final String username = _usernameController.text.trim();
    final String displayName = _nameController.text.trim();
    final String password = _passwordController.text;
    final String confirmPassword = _confirmPasswordController.text;
    final String email = _emailController.text.trim();

    final l = context.l10n;
    _errors.clear();
    if (username.isEmpty || _usernameError != null) {
      _error('username', _usernameError ?? l.err_empty_field, _usernameFocus);
      return;
    }
    if (displayName.isEmpty) {
      _error('name', l.err_empty_field, _nameFocus);
      return;
    }
    if (password.isEmpty) {
      _error('password', l.err_empty_field, _passwordFocus);
      return;
    }
    if (confirmPassword.isEmpty) {
      _error('confirm', l.err_empty_field, _confirmPasswordFocus);
      return;
    }
    if (_selectedTab == 0 &&
        widget.phoneNumber == null &&
        FirebaseAuth.instance.currentUser == null &&
        (email.isEmpty || !email.toLowerCase().endsWith('@gmail.com'))) {
      _error('email', l.err_only_gmail_supported, _emailFocus);
      return;
    }
    if (password != confirmPassword) {
      _error('confirm', l.err_pass_mismatch, _confirmPasswordFocus);
      return;
    }
    if (!PasswordStrengthCard.isPasswordValid(password)) {
      _error('password', l.err_firebase_weak_password, _passwordFocus);
      return;
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,96}$').hasMatch(username)) {
      _error('username', l.err_invalid_username, _usernameFocus);
      return;
    }
    try {
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      await AppSheet.show<void>(context, (ctx) {
        final type = Theme.of(ctx).textTheme;
        Widget summary(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Icon(icon, size: 19, color: ctx.zenTokens.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: type.bodySmall),
                    Text(value, style: type.titleSmall),
                  ],
                ),
              ),
            ],
          ),
        );
        return AppSheet(
          title: l.confirm_title,
          subtitle: l.register_review_info,
          icon: LucideIcons.userRoundCheck,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ZenSurface(
                child: Column(
                  children: [
                    summary(
                      LucideIcons.badgeInfo,
                      l.full_name_label,
                      displayName,
                    ),
                    summary(
                      LucideIcons.atSign,
                      l.username_label_full,
                      username,
                    ),
                    if (_selectedTab == 0 && email.isNotEmpty)
                      summary(LucideIcons.mail, l.email, email)
                    else if (widget.isPhone && widget.phoneNumber != null)
                      summary(
                        LucideIcons.smartphone,
                        l.phone_label,
                        widget.phoneNumber!,
                      )
                    else
                      summary(
                        LucideIcons.badgeCheck,
                        'Google',
                        l.google_linked,
                      ),
                    summary(
                      LucideIcons.lockKeyhole,
                      l.password_label,
                      '••••••••',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: l.btn_create_account,
                icon: LucideIcons.check,
                onPressed: () {
                  Navigator.pop(ctx);
                  _executeRegistration(username, displayName, password, email);
                },
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l.btn_edit_info),
              ),
            ],
          ),
        );
      });
    } catch (e) {
      await LoadingOverlay.hideError();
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

  void _executeRegistration(
    String username,
    String displayName,
    String password,
    String email,
  ) async {
    LoadingOverlay.show(context);
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;

      // Trường hợp 1: Đăng ký trực tiếp bằng Email & Mật khẩu
      if (_selectedTab == 0 &&
          widget.phoneNumber == null &&
          currentUser == null) {
        final userCred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        currentUser = userCred.user;
      }
      // Trường hợp 2: Đăng ký bằng Số điện thoại (sau khi đã xác thực OTP)
      else if (widget.isPhone && widget.phoneNumber != null) {
        final String dummyEmail =
            '${widget.phoneNumber!.replaceAll('+', '')}@zenhome.local';

        if (currentUser != null) {
          try {
            final cred = EmailAuthProvider.credential(
              email: dummyEmail,
              password: password,
            );
            await currentUser.linkWithCredential(cred);
          } on FirebaseAuthException catch (e) {
            if (e.code == 'credential-already-in-use' ||
                e.code == 'email-already-in-use') {
              try {
                await currentUser.updatePassword(password);
              } catch (_) {
                await LoadingOverlay.hideError();
                if (!mounted) return;
                showFloatingToast(
                  context,
                  context.tr('error'),
                  context.tr('err_phone_pass_conflict'),
                  isError: true,
                );
                return;
              }
            } else {
              await LoadingOverlay.hideError();
              if (!mounted) return;
              showFloatingToast(
                context,
                context.tr('error'),
                e.message ?? 'Lỗi liên kết tài khoản',
                isError: true,
              );
              return;
            }
          }
        }
      }
      // Trường hợp 3: Đăng ký Google bổ sung mật khẩu
      else if (currentUser != null && currentUser.email != null) {
        try {
          final cred = EmailAuthProvider.credential(
            email: currentUser.email!,
            password: password,
          );
          await currentUser.linkWithCredential(cred);
        } catch (e) {
          await currentUser.updatePassword(password);
        }
      }

      final updatedUser = FirebaseAuth.instance.currentUser ?? currentUser;
      if (updatedUser != null) {
        await updatedUser.updateDisplayName(displayName);
      }

      // 3. Lưu thông tin user vào Firestore
      String emailToSave = '';
      if (updatedUser?.email != null &&
          !updatedUser!.email!.endsWith('@zenhome.local') &&
          updatedUser.email!.toLowerCase().endsWith('@gmail.com')) {
        emailToSave = updatedUser.email!;
      } else if (email.isNotEmpty &&
          email.toLowerCase().endsWith('@gmail.com')) {
        emailToSave = email;
      }

      final Map<String, dynamic> userDataToSave = {
        'uid': updatedUser?.uid ?? widget.uid,
        'phoneNumber': widget.phoneNumber ?? '',
        'displayName': displayName,
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (emailToSave.isNotEmpty) {
        userDataToSave['email'] = emailToSave;
      }

      try {
        final db = FirebaseFirestore.instance;
        final batch = db.batch();
        batch.set(db.collection('users').doc(username), userDataToSave);
        batch.set(
          db
              .collection('membership_identities')
              .doc(userDataToSave['uid'] as String),
          {'username': username},
        );
        await batch.commit();
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          await LoadingOverlay.hideError();
          if (!mounted) return;
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_username_in_use'),
            isError: true,
          );
          return;
        }
        rethrow;
      }

      // Ánh xạ SĐT vào bảng tra cứu phone_lookup nếu đăng ký bằng SĐT
      if (widget.phoneNumber != null && widget.phoneNumber!.isNotEmpty) {
        String phoneToSave = widget.phoneNumber!;
        if (phoneToSave.startsWith('0')) {
          phoneToSave = '+84${phoneToSave.substring(1)}';
        } else if (!phoneToSave.startsWith('+')) {
          phoneToSave = '+$phoneToSave';
        }

        final String lookupEmail = emailToSave.isNotEmpty
            ? emailToSave
            : '${phoneToSave.replaceAll('+', '')}@zenhome.local';

        try {
          await FirebaseFirestore.instance
              .collection('phone_lookup')
              .doc(phoneToSave)
              .set({
                'email': lookupEmail,
                'username': username,
                'uid': updatedUser?.uid ?? widget.uid,
                'updatedAt': FieldValue.serverTimestamp(),
              });
        } catch (e) {
          debugPrint('Error saving phone_lookup in registration: $e');
        }
      }

      if (!mounted) return;

      // 4. Tạo cấu trúc config mẫu
      final List<SmartConfig> myHomes = [
        SmartConfig(
          userId: username,
          macAddress: '',
          mqttServer: 'e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud',
          devices: [],
          role: 'owner',
          homeName: context.tr('my_home_default'),
          ownerEmail: username,
        ),
      ];
      await ref.read(homeConfigProvider).setAvailableHomes(myHomes);

      await LoadingOverlay.hideSuccess();
      await SessionManager.recordSession();

      if (mounted) {
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.tr('msg_profile_updated'),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainLayout()),
          (r) => false,
        );
      }
    } catch (e) {
      await LoadingOverlay.hideError();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    final bool isGoogleFlow =
        !widget.isPhone &&
        (widget.uid != null || FirebaseAuth.instance.currentUser != null);
    final canSelect =
        widget.phoneNumber == null && FirebaseAuth.instance.currentUser == null;
    final promptPhone = _selectedTab == 1 && widget.phoneNumber == null;
    return ZenFormPage(
      title: l.register_title,
      subtitle: isGoogleFlow ? l.google_register_hint : l.complete_info,
      actions: [
        IconButton(
          tooltip: context.tr(isDark ? 'theme_light' : 'theme_dark'),
          icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon, size: 21),
          onPressed: () => ref
              .read(themeModeNotifierProvider.notifier)
              .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canSelect)
            ZenGlassSegmentedBar<int>(
              margin: const EdgeInsets.only(bottom: 16),
              height: 48,
              selectedValue: _selectedTab,
              onValueChanged: (value) {
                FocusScope.of(context).unfocus();
                setState(() => _selectedTab = value);
              },
              items: [
                ZenGlassSegmentedItem(
                  value: 0,
                  label: l.email,
                  icon: LucideIcons.mail,
                ),
                ZenGlassSegmentedItem(
                  value: 1,
                  label: l.phone_label,
                  icon: LucideIcons.smartphone,
                ),
              ],
            ),
          ZenSurface(
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (promptPhone) ...[
                    ZenField(
                      label: l.phone_label,
                      icon: LucideIcons.smartphone,
                      controller: _phoneInputController,
                      focusNode: _phoneInputFocus,
                      keyboard: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      action: TextInputAction.done,
                      error: _errors['phone'],
                      onChanged: (_) => _clear('phone'),
                      onSubmitted: (_) => _handleSendPhoneOtp(),
                    ),
                    const SizedBox(height: 12),
                    Text(l.register_sms_otp_hint, style: type.bodySmall),
                    const SizedBox(height: 18),
                    PrimaryButton(
                      label: l.register_btn_get_otp,
                      icon: LucideIcons.messageSquare,
                      onPressed: _handleSendPhoneOtp,
                    ),
                  ] else ...[
                    if (widget.phoneNumber != null) ...[
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: StatusBadge(
                          label: l.register_verified_phone(widget.phoneNumber!),
                          tone: c.lan,
                          icon: LucideIcons.circleCheck,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    ZenField(
                      controller: _usernameController,
                      focusNode: _usernameFocus,
                      icon: LucideIcons.atSign,
                      label: l.username_label,
                      error: _usernameError ?? _errors['username'],
                      onChanged: _checkUsernameValidity,
                      autofillHints: const [AutofillHints.newUsername],
                    ),
                    const SizedBox(height: 16),
                    ZenField(
                      controller: _nameController,
                      focusNode: _nameFocus,
                      icon: LucideIcons.userRound,
                      label: l.display_name,
                      error: _errors['name'],
                      onChanged: (_) => _clear('name'),
                      autofillHints: const [AutofillHints.name],
                      capitalization: TextCapitalization.words,
                    ),
                    if (_selectedTab == 0 && canSelect) ...[
                      const SizedBox(height: 16),
                      ZenField(
                        controller: _emailController,
                        focusNode: _emailFocus,
                        icon: LucideIcons.mail,
                        label: l.email,
                        hint: '@gmail.com',
                        keyboard: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        error: _errors['email'],
                        onChanged: (_) => _clear('email'),
                      ),
                    ],
                    const SizedBox(height: 16),
                    ZenField(
                      controller: _passwordController,
                      focusNode: _passwordFocus,
                      icon: LucideIcons.lockKeyhole,
                      label: l.password_label,
                      obscure: _obscurePassword,
                      onToggle: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      autofillHints: const [AutofillHints.newPassword],
                      error: _errors['password'],
                      onChanged: (_) => _clear('password'),
                    ),
                    const SizedBox(height: 12),
                    LivePasswordRules(controller: _passwordController),
                    const SizedBox(height: 16),
                    ZenField(
                      controller: _confirmPasswordController,
                      focusNode: _confirmPasswordFocus,
                      icon: LucideIcons.lockKeyhole,
                      label: l.confirm_password,
                      obscure: _obscureConfirmPassword,
                      onToggle: () => setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                      action: TextInputAction.done,
                      onSubmitted: (_) => _showConfirmationDialog(),
                      error: _errors['confirm'],
                      onChanged: (_) => _clear('confirm'),
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: l.btn_continue,
                      icon: LucideIcons.arrowRight,
                      onPressed: _showConfirmationDialog,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l.already_have_account),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.btn_login),
          ),
        ],
      ),
    );
  }
}
