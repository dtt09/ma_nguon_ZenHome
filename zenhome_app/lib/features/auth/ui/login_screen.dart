import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/providers/theme_provider.dart';
import 'package:zenhome_app/features/auth/ui/phone_registration_screen.dart';
import 'package:zenhome_app/features/auth/ui/register_screen.dart';
import 'package:zenhome_app/features/auth/logic/login_logic_mixin.dart';
import 'package:zenhome_app/features/auth/logic/auth_helper_mixin.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with AuthHelperMixin<LoginScreen>, LoginLogicMixin {
  @override
  void initState() {
    super.initState();
    initLoginLogic();
  }

  @override
  void dispose() {
    disposeLoginLogic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final language = ref.watch(localeNotifierProvider).languageCode;
    final busy = isLoading || isGoogleLoading;
    void submit() {
      if (isLoading || isGoogleLoading) return;
      HapticFeedback.lightImpact();
      handlePhoneLogin();
    }

    final google = OutlinedButton.icon(
      icon: isGoogleLoading
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Image.asset('public/google_logo.png', width: 18, height: 18),
      label: const Text('Google'),
      onPressed: busy
          ? null
          : () {
              HapticFeedback.lightImpact();
              handleGoogleLogin();
            },
    );
    final phone = OutlinedButton.icon(
      icon: const Icon(LucideIcons.smartphone, size: 18),
      label: Text(l.phone_label, textAlign: TextAlign.center),
      onPressed: busy
          ? null
          : () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const PhoneRegistrationScreen(),
                ),
              );
            },
    );
    return ZenFormPage(
      back: false,
      title: 'ZenHome',
      subtitle: l.login_subtitle,
      actions: [
        IconButton.filledTonal(
          tooltip: context.tr(isDark ? 'theme_light' : 'theme_dark'),
          style: IconButton.styleFrom(
            minimumSize: const Size.square(48),
            backgroundColor: c.card,
            foregroundColor: c.textPrimary,
            side: BorderSide(color: c.borderSubtle),
          ),
          icon: Icon(isDark ? LucideIcons.sun : LucideIcons.moon, size: 19),
          onPressed: () => ref
              .read(themeModeNotifierProvider.notifier)
              .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            shape: const StadiumBorder(),
            backgroundColor: c.card,
          ),
          icon: const Icon(LucideIcons.globe, size: 17),
          label: Text(language.toUpperCase()),
          onPressed: () => ref
              .read(localeNotifierProvider.notifier)
              .setLocale(language == 'vi' ? 'en' : 'vi'),
        ),
      ],
      leading: const ZenBrandMark(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZenSurface(
            padding: const EdgeInsets.all(18),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ZenField(
                    label: l.phone_or_email,
                    controller: phoneController,
                    focusNode: phoneFocus,
                    icon: LucideIcons.mail,
                    keyboard: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.username],
                    error: phoneError,
                    onChanged: (_) {
                      if (phoneError != null) setState(() => phoneError = null);
                    },
                  ),
                  const SizedBox(height: 6),
                  ZenField(
                    label: l.password_label,
                    controller: passwordController,
                    focusNode: passwordFocus,
                    icon: LucideIcons.lockKeyhole,
                    obscure: obscurePassword,
                    onToggle: () =>
                        setState(() => obscurePassword = !obscurePassword),
                    action: TextInputAction.done,
                    onSubmitted: (_) => submit(),
                    autofillHints: const [AutofillHints.password],
                    error: passwordError,
                    trailing: TextButton(
                      onPressed: busy ? null : handleForgotPassword,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: Text(l.forgot_password),
                    ),
                    onChanged: (value) {
                      if (passwordError != null && value.isNotEmpty)
                        setState(() => passwordError = null);
                    },
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    key: const ValueKey('login-submit'),
                    label: l.btn_login,
                    isLoading: isLoading,
                    onPressed: busy ? null : submit,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(child: Divider()),
              const SizedBox(width: 12),
              Flexible(
                flex: 3,
                child: Text(
                  l.or_login_with,
                  style: type.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < MediaQuery.textScalerOf(context).scale(308)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [google, const SizedBox(height: 10), phone],
                );
              }
              return Row(
                children: [
                  Expanded(child: google),
                  const SizedBox(width: 12),
                  Expanded(child: phone),
                ],
              );
            },
          ),
        ],
      ),
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l.no_account, style: type.bodyMedium),
          TextButton(
            onPressed: busy
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const RegisterScreen(),
                    ),
                  ),
            child: Text(l.register_now),
          ),
        ],
      ),
    );
  }
}
