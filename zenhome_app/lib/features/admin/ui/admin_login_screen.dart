import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/secure_window_helper.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/animations/zen_page_route.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/admin/logic/admin_login_logic.dart';
import 'package:zenhome_app/features/admin/ui/device_mapping_screen.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';

class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final TextEditingController _passController = TextEditingController();
  bool _obscurePass = true;

  @override
  void initState() {
    super.initState();
    SecureWindowHelper.acquire();
  }

  @override
  void dispose() {
    SecureWindowHelper.release();
    _passController.dispose();
    super.dispose();
  }

  void _login() {
    final activeConfig = ref.read(homeConfigProvider).activeConfig;

    if (activeConfig.macAddress == 'unknown_mac' ||
        activeConfig.macAddress.isEmpty) {
      showFloatingToast(
        context,
        context.tr('warning'),
        context.tr('err_not_linked_esp32'),
        isError: true,
      );
      return;
    }

    final isSuccess = ref
        .read(adminLoginProvider.notifier)
        .verifyPassword(ref, _passController.text);
    if (isSuccess) {
      Navigator.pushReplacement(
        context,
        ZenPageRoute(builder: (context) => const DeviceMappingScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(adminLoginProvider);
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    final home = ref.watch(
      homeConfigProvider.select((v) => v.activeConfig.homeName),
    );
    return Scaffold(
      backgroundColor: c.canvas,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: ListView(
          key: const PageStorageKey('admin-login'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BackButton(),
            ),
            const SizedBox(height: 8),
            Semantics(
              header: true,
              child: Text(
                context.tr('admin_login_title'),
                style: type.headlineSmall,
              ),
            ),
            const SizedBox(height: 6),
            Text(home, style: type.bodyMedium),
            const SizedBox(height: 22),
            AdminWarningBanner(
              title: l.uiPrivateAdmin,
              message: l.uiPrivateAdminDesc,
            ),
            const SizedBox(height: 20),
            ZenSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.tr('admin_login_desc'), style: type.titleMedium),
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('admin-password'),
                    controller: _passController,
                    obscureText: _obscurePass,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      labelText: context.tr('password'),
                      prefixIcon: const Icon(LucideIcons.keyRound, size: 20),
                      errorText: loginState.isError
                          ? context.tr('admin_pass_incorrect')
                          : null,
                      errorMaxLines: 4,
                      suffixIcon: IconButton(
                        tooltip: context.tr(
                          _obscurePass ? 'show_password' : 'hide_password',
                        ),
                        icon: Icon(
                          _obscurePass ? LucideIcons.eyeOff : LucideIcons.eye,
                          size: 20,
                        ),
                        onPressed: () =>
                            setState(() => _obscurePass = !_obscurePass),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: context.tr('btn_confirm'),
                    icon: LucideIcons.shieldCheck,
                    onPressed: _login,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
