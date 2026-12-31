import 'package:zenhome_app/core/widgets/dns_error_screen.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:zenhome_app/core/services/google_sign_in_client.dart';

import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/services/session_manager.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/user_avatar.dart';
import 'package:zenhome_app/features/auth/ui/change_password_screen.dart';
import 'package:zenhome_app/features/auth/ui/logged_devices_screen.dart';
import 'package:zenhome_app/features/auth/ui/update_email_phone_screen.dart';
import 'package:zenhome_app/core/utils/reauth_helper.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/features/auth/logic/profile_controller.dart';
import 'package:zenhome_app/core/utils/masking_helper.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _birthdayController = TextEditingController();

  bool _maskSensitiveDetails = true;

  bool _hasChanges = false;
  String _initialName = '';
  String _initialBirthday = '';

  @override
  void initState() {
    super.initState();
    _initialName = user?.displayName ?? '';
    _nameController.text = _initialName;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(profileControllerProvider.notifier).fetchUserData();
      if (!mounted || _hasChanges) return;
      final pState = ref.read(profileControllerProvider);
      if (mounted) {
        if (pState.displayName.isNotEmpty) {
          _nameController.text = pState.displayName;
          _initialName = pState.displayName;
        }
        if (pState.birthday.isNotEmpty) {
          _birthdayController.text = pState.birthday;
          _initialBirthday = pState.birthday;
        }
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthdayController.dispose();
    super.dispose();
  }

  void _checkForChanges() {
    final changed =
        _nameController.text.trim() != _initialName.trim() ||
        _birthdayController.text.trim() != _initialBirthday.trim();
    if (changed != _hasChanges) {
      setState(() => _hasChanges = changed);
    }
  }

  Future<void> _saveProfileChanges() async {
    if (!_hasChanges || ref.read(profileControllerProvider).isLoading) return;
    HapticFeedback.lightImpact();

    final result = await ref
        .read(profileControllerProvider.notifier)
        .saveProfileChanges(
          newName: _nameController.text,
          newBirthday: _birthdayController.text,
        );

    if (!mounted) return;
    if (result.success) {
      _initialName = _nameController.text.trim();
      _initialBirthday = _birthdayController.text.trim();
      setState(() => _hasChanges = false);
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.tr('msg_profile_updated'),
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  Future<void> _selectBirthday() async {
    DateTime initial = DateTime.now().subtract(const Duration(days: 365 * 20));
    if (_birthdayController.text.isNotEmpty) {
      final parts = _birthdayController.text.split('/');
      if (parts.length == 3) {
        final d = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final y = int.tryParse(parts[2]);
        if (d != null && m != null && y != null) {
          initial = DateTime(y, m, d);
        }
      }
    }
    final first = DateTime(1920);
    final last = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first)
          ? first
          : (initial.isAfter(last) ? last : initial),
      firstDate: first,
      lastDate: last,
    );

    if (picked != null && mounted) {
      final formatted =
          "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      setState(() {
        _birthdayController.text = formatted;
      });
      _checkForChanges();
    }
  }

  Future<void> _updateAvatar() async {
    var input = '';
    final newUrl = await AppSheet.show<String>(
      context,
      (ctx) => AppSheet(
        title: context.tr('update_avatar'),
        icon: LucideIcons.image,
        child: StatefulBuilder(
          builder: (ctx, change) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                keyboardType: TextInputType.url,
                autocorrect: false,
                onChanged: (value) => change(() => input = value.trim()),
                decoration: InputDecoration(
                  hintText: context.tr('enter_image_url'),
                  hintMaxLines: 3,
                  prefixIcon: const Icon(LucideIcons.link),
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: context.tr('btn_save_image'),
                icon: LucideIcons.check,
                onPressed: input.isEmpty
                    ? null
                    : () => Navigator.pop(ctx, input),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('btn_cancel')),
              ),
            ],
          ),
        ),
      ),
    );
    if (newUrl == null || newUrl.isEmpty || !mounted) return;
    final result = await ref
        .read(profileControllerProvider.notifier)
        .updateAvatar(newUrl);
    if (!mounted) return;
    if (result.success) {
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.tr('msg_avatar_updated'),
      );
    } else {
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  Future<void> _handleGoogleLinkToggle() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final profileState = ref.read(profileControllerProvider);

    bool isTrusted = await SessionManager.isCurrentDeviceTrusted();
    if (!isTrusted) {
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_require_trusted_device'),
          isError: true,
        );
      }
      return;
    }

    if (profileState.isGoogleLinked) {
      if (!profileState.isPhoneLinked) {
        if (!mounted) return;
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_cannot_unlink_last'),
          isError: true,
        );
        return;
      }

      bool hasPassword = user.providerData.any(
        (p) => p.providerId == 'password',
      );
      if (!hasPassword) {
        if (!mounted) return;
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_create_pass_before_unlink_google'),
          isError: true,
        );
        return;
      }

      if (!mounted) return;
      bool? confirm = await _showConfirmDialog(
        context.tr('confirm_unlink_google'),
        context.tr('confirm_unlink_google_desc'),
      );
      if (confirm != true) return;

      if (!mounted) return;
      bool isReauthed = await ReauthHelper.reauthWithGoogleExplicit(
        context,
        reason: context.tr('confirm_unlink_google'),
      );
      if (!isReauthed) return;

      if (!mounted) return;
      LoadingOverlay.show(context);
      final result = await ref
          .read(profileControllerProvider.notifier)
          .unlinkGoogle();
      LoadingOverlay.hide();
      if (!mounted) return;

      if (result.success) {
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.tr('msg_google_unlinked'),
        );
      } else {
        showFloatingToast(
          context,
          context.tr('error'),
          result.errorMessage ?? context.tr('error'),
          isError: true,
        );
      }
    } else {
      if (!mounted) return;
      LoadingOverlay.show(context);
      var onlineHosts = DnsErrorScreen.googleHosts;
      try {
        final googleSignIn = zenGoogleSignIn;
        await googleSignIn.signOut().timeout(DnsErrorScreen.authTimeout);

        final GoogleSignInAccount? googleUser = await googleSignIn
            .signIn()
            .timeout(const Duration(minutes: 2), onTimeout: () => null);
        if (googleUser == null) {
          LoadingOverlay.hide();
          return;
        }

        if (!googleUser.email.toLowerCase().endsWith('@gmail.com')) {
          await googleSignIn.signOut().timeout(DnsErrorScreen.authTimeout);
          LoadingOverlay.hide();
          if (mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              context.tr('err_only_gmail_supported'),
              isError: true,
            );
          }
          return;
        }

        final GoogleSignInAuthentication googleAuth = await googleUser
            .authentication
            .timeout(DnsErrorScreen.authTimeout);
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        onlineHosts = DnsErrorScreen.authHosts;
        final result = await ref
            .read(profileControllerProvider.notifier)
            .linkGoogle(credential, googleUser.email)
            .timeout(DnsErrorScreen.authTimeout);
        LoadingOverlay.hide();
        if (!mounted) return;

        if (result.success) {
          showFloatingToast(
            context,
            context.tr('toast_success'),
            context.tr('msg_google_linked'),
          );
        } else {
          if (result.errorCode != null &&
              await DnsErrorScreen.handle(
                context,
                FirebaseAuthException(code: result.errorCode!),
                hosts: onlineHosts,
              ))
            return;
          if (!mounted) return;
          String errorMsg = result.errorMessage ?? context.tr('error');
          if (result.errorCode == 'credential-already-in-use') {
            errorMsg = context.tr('err_credential_in_use');
          }
          showFloatingToast(
            context,
            context.tr('error'),
            errorMsg,
            isError: true,
          );
        }
      } catch (e) {
        LoadingOverlay.hide();
        if (!mounted ||
            await DnsErrorScreen.handle(context, e, hosts: onlineHosts) ||
            !mounted)
          return;
        showFloatingToast(
          context,
          context.tr('error'),
          e.toString(),
          isError: true,
        );
      }
    }
  }

  Future<void> _handlePhoneLinkToggle() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final profileState = ref.read(profileControllerProvider);

    if (profileState.isPhoneLinked) {
      if (!profileState.isGoogleLinked) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_cannot_unlink_last'),
          isError: true,
        );
        return;
      }

      bool hasPassword = user.providerData.any(
        (p) => p.providerId == 'password',
      );
      if (!hasPassword) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_create_pass_before_unlink_phone'),
          isError: true,
        );
        return;
      }

      bool? confirm = await _showConfirmDialog(
        context.tr('confirm_unlink_phone'),
        context.tr('confirm_unlink_phone_desc'),
      );
      if (confirm != true) return;

      if (!mounted) return;
      bool isReauthed = await ReauthHelper.reauthenticate(
        context,
        reason: context.tr('confirm_unlink_phone'),
      );
      if (!isReauthed) return;

      if (!mounted) return;
      LoadingOverlay.show(context);
      final result = await ref
          .read(profileControllerProvider.notifier)
          .unlinkPhone();
      LoadingOverlay.hide();
      if (!mounted) return;

      if (result.success) {
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.tr('msg_phone_unlinked'),
        );
      } else {
        showFloatingToast(
          context,
          context.tr('error'),
          result.errorMessage ?? context.tr('error'),
          isError: true,
        );
      }
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const UpdateEmailPhoneScreen(isPhone: true),
        ),
      );
      if (mounted)
        await ref.read(profileControllerProvider.notifier).fetchUserData();
    }
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanges) return true;

    if (ref.read(profileControllerProvider).isLoading) return false;
    final result = await AppSheet.show<String>(
      context,
      (ctx) => AppSheet(
        title: context.tr('confirm_exit'),
        subtitle: context.tr('msg_unsaved_changes'),
        icon: LucideIcons.filePenLine,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrimaryButton(
              label: context.tr('btn_save'),
              icon: LucideIcons.check,
              onPressed: () => Navigator.pop(ctx, 'save'),
            ),
            const SizedBox(height: 8),
            DestructiveButton(
              tonal: true,
              label: context.tr('btn_leave'),
              onPressed: () => Navigator.pop(ctx, 'discard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('btn_stay')),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return false;
    if (result == 'discard') return true;
    if (result == 'save') {
      await _saveProfileChanges();
      return mounted && !_hasChanges;
    }
    return false;
  }

  Future<bool?> _showConfirmDialog(
    String title,
    String content, {
    String? confirm,
  }) => AppSheet.show<bool>(
    context,
    (ctx) => AppSheet(
      title: title,
      icon: LucideIcons.shieldAlert,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(content),
          const SizedBox(height: 20),
          DestructiveButton(
            label: confirm ?? context.tr('btn_confirm'),
            onPressed: () => Navigator.pop(ctx, true),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('btn_cancel')),
          ),
        ],
      ),
    ),
  );

  Future<void> _deleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    bool isTrusted = await SessionManager.isCurrentDeviceTrusted();
    if (!isTrusted) {
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_trusted_device_only_delete'),
          isError: true,
        );
      }
      return;
    }

    if (!mounted) return;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    if (activeConfig.role == 'owner' &&
        activeConfig.macAddress.isNotEmpty &&
        activeConfig.macAddress != 'unknown_mac' &&
        activeConfig.macAddress != 'unknown') {
      final isEspOnline = ref.read(espOnlineStateProvider);
      if (!isEspOnline) {
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_hub_offline_delete'),
            isError: true,
          );
        }
        return;
      }
    }

    if (!mounted) return;
    bool isPasswordVerified = await ReauthHelper.verifyPasswordOnly(
      context,
      reason: context.tr('reason_delete_account'),
    );
    if (!isPasswordVerified) return;

    if (!mounted) return;
    bool isNativeVerified = await ReauthHelper.verifyNativeMethodOnly(context);
    if (!isNativeVerified) return;

    if (!mounted) return;
    final confirm1 = await _showConfirmDialog(
      context.tr('menu_delete_account'),
      context.tr('msg_confirm_delete_account'),
      confirm: context.tr('btn_yes'),
    );
    if (confirm1 != true) return;

    if (!mounted) return;
    String currentUsername = ref.read(profileControllerProvider).username;
    if (currentUsername.isEmpty) {
      currentUsername = user.email?.split('@')[0] ?? 'user';
    }
    final confirm2 = await AppSheet.show<bool>(
      context,
      (_) => AccountDeletionConfirmation(username: currentUsername),
    );
    if (confirm2 != true) return;

    if (!mounted) return;
    LoadingOverlay.show(context);
    final result = await ref
        .read(profileControllerProvider.notifier)
        .executeAccountDeletion(currentUsername);
    if (!mounted) return;

    if (result.success) {
      await LoadingOverlay.hideSuccess();
    } else {
      LoadingOverlay.hide();
      showFloatingToast(
        context,
        context.tr('error'),
        result.errorMessage ?? context.tr('error'),
        isError: true,
      );
    }
  }

  Future<void> _changePassword() async {
    bool isTrusted = await SessionManager.isCurrentDeviceTrusted();
    if (!isTrusted) {
      if (mounted) {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_require_trusted_device'),
          isError: true,
        );
      }
      return;
    }
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
      );
    }
  }

  Future<void> _editPhone() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const UpdateEmailPhoneScreen(isPhone: true),
      ),
    );
    if (!mounted) return;
    await user?.reload();
    if (mounted)
      await ref.read(profileControllerProvider.notifier).fetchUserData();
  }

  Widget _linked({
    required String label,
    required IconData icon,
    required String value,
    required bool linked,
    required VoidCallback onToggle,
    VoidCallback? onEdit,
  }) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: c.textSecondary),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: type.titleSmall)),
          ],
        ),
        if (value.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              value,
              style: type.bodyMedium!.copyWith(color: c.textSecondary),
            ),
          ),
        const SizedBox(height: 4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(
              label: context.tr(linked ? 'linked' : 'unlinked'),
              tone: linked ? c.lan : c.offline,
              dot: true,
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onEdit != null)
                  IconButton(
                    tooltip: context.tr('tooltip_change_phone'),
                    onPressed: onEdit,
                    icon: const Icon(LucideIcons.pencil, size: 18),
                  ),
                TextButton(
                  onPressed: onToggle,
                  style: linked
                      ? TextButton.styleFrom(foregroundColor: c.danger.ink)
                      : null,
                  child: Text(context.tr(linked ? 'unlink' : 'link')),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final owner = ref.watch(
      homeConfigProvider.select((h) => h.activeConfig.role == 'owner'),
    );
    final profile = ref.watch(profileControllerProvider);
    final name = profile.displayName.isNotEmpty
        ? profile.displayName
        : user?.displayName ?? '';
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !_hasChanges) return;
        if (await _onWillPop() && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar: AppBar(
          title: Text(context.tr('profile_title')),
          actions: [
            if (_hasChanges)
              IconButton(
                tooltip: context.tr('btn_save'),
                onPressed: profile.isLoading ? null : _saveProfileChanges,
                icon: Icon(LucideIcons.check, color: c.accentPrimary),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await user?.reload();
              if (mounted)
                await ref
                    .read(profileControllerProvider.notifier)
                    .fetchUserData();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ZenSurface(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Tooltip(
                              message: context.tr('update_avatar'),
                              child: InkWell(
                                onTap: _updateAvatar,
                                borderRadius: BorderRadius.circular(34),
                                child: Stack(
                                  children: [
                                    const UserAvatar(radius: 32),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: c.card,
                                          border: Border.all(
                                            color: c.borderStrong,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(5),
                                          child: Icon(
                                            LucideIcons.camera,
                                            size: 14,
                                            color: c.accentPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name.isEmpty
                                        ? (profile.username.isEmpty
                                              ? 'ZenHome'
                                              : profile.username)
                                        : name,
                                    style: type.titleLarge,
                                  ),
                                  if (profile.username.isNotEmpty &&
                                      name.isNotEmpty)
                                    Text(
                                      '@${profile.username}',
                                      style: type.bodySmall!.copyWith(
                                        color: c.textSecondary,
                                      ),
                                    ),
                                  const SizedBox(height: 8),
                                  StatusBadge(
                                    label: context.tr(
                                      owner ? 'owner_role' : 'member_role',
                                    ),
                                    tone: ZenTone(c.accentOnSoft, c.accentSoft),
                                    icon: owner
                                        ? LucideIcons.keyRound
                                        : LucideIcons.user,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SectionHeader(title: context.tr('menu_account_info')),
                      const SizedBox(height: 6),
                      ZenField(
                        label: context.tr('full_name'),
                        icon: LucideIcons.userRound,
                        controller: _nameController,
                        onChanged: (_) => _checkForChanges(),
                        enabled: !profile.isLoading,
                        capitalization: TextCapitalization.words,
                        action: TextInputAction.done,
                      ),
                      const SizedBox(height: 14),
                      ZenField(
                        label: context.tr('birthday'),
                        icon: LucideIcons.calendarDays,
                        controller: _birthdayController,
                        readOnly: true,
                        enabled: !profile.isLoading,
                        onTap: _selectBirthday,
                        hint: context.l10n.uiDateHint,
                      ),
                      if (_hasChanges) ...[
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: context.tr('btn_save'),
                          icon: LucideIcons.check,
                          isLoading: profile.isLoading,
                          onPressed: profile.isLoading
                              ? null
                              : _saveProfileChanges,
                        ),
                      ],
                      const SizedBox(height: 16),
                      SectionHeader(
                        title: context.tr('sec_linked_info'),
                        action: IconButton(
                          tooltip: context.tr(
                            _maskSensitiveDetails
                                ? 'show_sensitive_info'
                                : 'hide_sensitive_info',
                          ),
                          icon: Icon(
                            _maskSensitiveDetails
                                ? LucideIcons.eye
                                : LucideIcons.eyeOff,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () =>
                                _maskSensitiveDetails = !_maskSensitiveDetails,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      ZenSurface(
                        child: Column(
                          children: [
                            _linked(
                              label: 'Google',
                              icon: LucideIcons.mail,
                              value:
                                  _maskSensitiveDetails &&
                                      profile.email.isNotEmpty
                                  ? MaskingHelper.maskEmail(profile.email)
                                  : profile.email,
                              linked: profile.isGoogleLinked,
                              onToggle: _handleGoogleLinkToggle,
                            ),
                            const Divider(height: 24),
                            _linked(
                              label: context.tr('phone_number'),
                              icon: LucideIcons.smartphone,
                              value:
                                  _maskSensitiveDetails &&
                                      profile.phone.isNotEmpty
                                  ? MaskingHelper.maskPhone(profile.phone)
                                  : profile.phone,
                              linked: profile.isPhoneLinked,
                              onToggle: _handlePhoneLinkToggle,
                              onEdit: profile.isPhoneLinked ? _editPhone : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SectionHeader(title: context.tr('security_and_devices')),
                      const SizedBox(height: 4),
                      ZenSurface(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _ProfileAction(
                              icon: LucideIcons.keyRound,
                              title: context.tr('menu_change_password'),
                              onTap: _changePassword,
                            ),
                            const Divider(height: 1, indent: 16, endIndent: 16),
                            _ProfileAction(
                              icon: LucideIcons.smartphone,
                              title: context.tr('menu_logged_devices'),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const LoggedDevicesScreen(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      DestructiveButton(
                        tonal: true,
                        icon: LucideIcons.trash2,
                        label: context.tr('menu_delete_account'),
                        onPressed: _deleteAccount,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.zenTokens.accentPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
          const SizedBox(width: 8),
          Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: context.zenTokens.textMuted,
          ),
        ],
      ),
    ),
  );
}

/// Final confirmation is separate from the trust and reauthentication gates.
class AccountDeletionConfirmation extends StatefulWidget {
  const AccountDeletionConfirmation({super.key, required this.username});
  final String username;
  @override
  State<AccountDeletionConfirmation> createState() =>
      _AccountDeletionConfirmationState();
}

class _AccountDeletionConfirmationState
    extends State<AccountDeletionConfirmation> {
  String input = '';
  @override
  Widget build(BuildContext context) {
    final match = widget.username.isNotEmpty && input.trim() == widget.username;
    return AppSheet(
      title: context.tr('final_warning'),
      icon: LucideIcons.shieldAlert,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminWarningBanner(
            danger: true,
            title: context.tr('menu_delete_account'),
            message: context.tr('delete_account_warning'),
          ),
          const SizedBox(height: 14),
          Text(widget.username, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (value) => setState(() => input = value),
            decoration: InputDecoration(
              hintText: '${context.tr('enter')} ${widget.username}',
              hintMaxLines: 3,
              prefixIcon: const Icon(LucideIcons.shieldCheck),
            ),
          ),
          const SizedBox(height: 20),
          DestructiveButton(
            key: const ValueKey('account-delete-confirm'),
            label: context.tr('btn_still_delete'),
            icon: LucideIcons.trash2,
            onPressed: match ? () => Navigator.pop(context, true) : null,
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('btn_cancel')),
          ),
        ],
      ),
    );
  }
}
