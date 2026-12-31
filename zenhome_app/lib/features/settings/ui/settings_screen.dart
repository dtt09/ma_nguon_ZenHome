import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'dart:convert';
import 'package:zenhome_app/core/services/backend_http.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/providers/theme_provider.dart';
import 'package:zenhome_app/core/widgets/animations/telegram_theme_transition.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter/material.dart';
import 'appearance_preferences.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:zenhome_app/core/services/session_manager.dart';
import 'package:zenhome_app/core/utils/helpers.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/home/ui/main_layout.dart';
import 'package:zenhome_app/features/admin/ui/admin_login_screen.dart';
import 'package:zenhome_app/features/admin/ui/device_mapping_screen.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';
import 'package:zenhome_app/features/auth/ui/profile_screen.dart';
import 'package:zenhome_app/features/settings/ui/member_screen.dart';
import 'package:zenhome_app/features/settings/ui/hub_reconfig_screen.dart';
import 'package:zenhome_app/features/settings/ui/esp_ota_dialog.dart';
import 'package:zenhome_app/features/settings/ui/version_changelog_screen.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/premium_dialog.dart';
import 'package:zenhome_app/core/widgets/zalopay_status_dialog.dart';
import 'package:zenhome_app/core/utils/reauth_helper.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/admin_password_dialog.dart';
import 'package:zenhome_app/core/widgets/user_avatar.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/services/crash_sync_service.dart';
import 'package:zenhome_app/features/feedback/ui/bug_report_dialog.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/services/ble_local_service.dart';
import 'package:zenhome_app/core/utils/masking_helper.dart';
import 'package:zenhome_app/features/home/ui/home_switcher_sheet.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  // Remain lazy until the first visit, then preserve the user's scroll and
  // already loaded appearance controls across tab switches.
  @override
  bool get wantKeepAlive => true;

  void _handleLogout(BuildContext context, WidgetRef ref) async {
    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context.tr('logout_confirm_desc'),
      confirmText: context.tr('btn_logout'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.logOutDir,
      onConfirm: () async {
        final localNet = ref.read(localNetworkServiceProvider);
        final homeConfig = ref.read(homeConfigProvider);

        // FCM Tokens are now managed by SessionManager in Firestore.
        // We do not need to unsubscribe from topics here.
        await SessionManager.clearSession();

        // Ngắt kết nối và giải phóng toàn bộ dịch vụ cục bộ & Bluetooth LE
        localNet.stopMonitoring();
        BleLocalService().stop();

        // Xóa sạch toàn bộ khóa bảo mật Zero-Knowledge khỏi Secure Storage
        try {
          await const FlutterSecureStorage().deleteAll();
        } catch (_) {}

        await FirebaseAuth.instance.signOut();

        await homeConfig.clearAllHomes();

        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('notification_history');

        if (context.mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (Route<dynamic> route) => false,
          );
        }
      },
    );
  }

  // Hàm xử lý rời khỏi nhà
  void _handleLeaveHome(BuildContext context, WidgetRef ref, String ownerId) {
    if (ownerId.isEmpty) return;

    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context.tr('msg_confirm_leave_home'),
      confirmText: context.tr('btn_leave_home'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.logOutDir,
      onConfirm: () async {
        try {
          final currentUser = FirebaseAuth.instance.currentUser;
          if (currentUser == null) return;

          await HomeAccessService.membership(ownerId, 'leave');

          // Hủy đăng ký FCM Topic
          try {
            await FirebaseMessaging.instance.unsubscribeFromTopic(
              'home_$ownerId',
            );
            await FirebaseMessaging.instance.unsubscribeFromTopic(
              'home_${ownerId}_vi',
            );
            await FirebaseMessaging.instance.unsubscribeFromTopic(
              'home_${ownerId}_en',
            );
          } catch (e) {
            debugPrint('Error unsubscribing FCM: $e');
          }

          // Ngắt kết nối và giải phóng mạng cục bộ & Bluetooth Low Energy
          ref.read(localNetworkServiceProvider).stopMonitoring();
          BleLocalService().stop();
          // Xóa nhà này khỏi danh sách và quay về MainLayout
          final provider = ref.read(homeConfigProvider);
          final remainingHomes = provider.availableHomes
              .where((h) => h.userId != ownerId)
              .toList();
          await provider.setAvailableHomes(remainingHomes);

          if (context.mounted) {
            showFloatingToast(
              context,
              context.tr('toast_success'),
              context.tr('msg_leave_home_success'),
            );
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const MainLayout()),
              (Route<dynamic> route) => false,
            );
          }
        } catch (e) {
          if (context.mounted) {
            showFloatingToast(
              context,
              context.tr('error'),
              '${context.tr('error')}: $e',
              isError: true,
            );
          }
        }
      },
    );
  }

  // Hàm xử lý xóa ngôi nhà phụ hiện tại
  void _handleDeleteCurrentSubHome(
    BuildContext context,
    WidgetRef ref,
    SmartConfig activeConfig,
  ) async {
    final confirmed = await showCautionConfirmDialog(
      context,
      title: context.tr('delete_home_confirm_title'),
      warningText: (context.tr(
        'delete_home_confirm_desc',
      )).replaceAll('{name}', activeConfig.homeName),
      cautionDetails:
          'Hành động này không thể hoàn tác. Ứng dụng sẽ tự động chuyển về Nhà chính mặc định của bạn.',
      confirmText: context.tr('btn_delete'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
    );

    if (confirmed == true) {
      LoadingOverlay.show(context);
      final success = await ref
          .read(homeConfigProvider)
          .deleteHome(activeConfig.userId);
      LoadingOverlay.hide();
      if (context.mounted) {
        if (success) {
          showFloatingToast(
            context,
            context.tr('toast_success'),
            context.tr('msg_delete_home_success'),
          );
        } else {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_delete_home'),
            isError: true,
          );
        }
      }
    }
  }

  // Hàm lưu Theme vào ổ cứng
  Future<void> _setTheme(ThemeMode mode, WidgetRef ref) async {
    ref.read(themeModeNotifierProvider.notifier).setThemeMode(mode);
    final prefs = await SharedPreferences.getInstance();
    if (mode == ThemeMode.light) {
      await prefs.setString('app_theme', 'light');
    } else if (mode == ThemeMode.dark) {
      await prefs.setString('app_theme', 'dark');
    } else {
      await prefs.setString('app_theme', 'system');
    }
  }

  void _changeThemeWithTelegramTransition(
    BuildContext context,
    ThemeMode mode,
    ThemeMode currentMode,
    WidgetRef ref,
    Offset tapPosition,
  ) {
    if (mode == currentMode) return;
    HapticFeedback.mediumImpact();
    final transitionState = TelegramThemeTransition.of(context);
    if (transitionState != null && !MediaQuery.disableAnimationsOf(context)) {
      transitionState.startThemeTransition(
        center: tapPosition,
        performThemeChange: () async {
          await _setTheme(mode, ref);
        },
      );
    } else {
      _setTheme(mode, ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final currentThemeMode = ref.watch(themeModeNotifierProvider);
    final currentLang = ref.watch(localeNotifierProvider).languageCode;
    final preset = ref.watch(themePresetNotifierProvider);
    final activeConfig = ref.watch(
      homeConfigProvider.select((s) => s.activeConfig),
    );
    final owner = activeConfig.role == 'owner';
    final rooms = activeConfig.devices.map((d) => d.room).toSet().length;
    final me = FirebaseAuth.instance.currentUser;
    final name = me?.displayName?.trim() ?? '';
    final account = getDisplayEmailOrPhone(me);
    final type = Theme.of(context).textTheme;
    final c = context.zenTokens;
    final l = context.l10n;
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: c.accentPrimary,
          onRefresh: () async {
            await ref.read(homeConfigProvider).syncFromFirestore();
            if (!context.mounted) return;
            final activeConfig = ref.read(homeConfigProvider).activeConfig;
            ref.read(mqttRepositoryProvider).disconnect();
            await Future.delayed(const Duration(milliseconds: 300));
            if (!context.mounted) return;
            ref
                .read(mqttRepositoryProvider)
                .connect(
                  userId: activeConfig.userId,
                  mqttServer: activeConfig.mqttServer,
                  mqttPrefix: activeConfig.mqttPrefix,
                  dynamicTopics: getDynamicDeviceTopicsList(activeConfig),
                  mqttUser: activeConfig.mqttUser,
                  mqttPass: activeConfig.mqttPass,
                );
            await Future.delayed(const Duration(milliseconds: 500));
          },
          child: ListView(
            key: const PageStorageKey('settings-scroll'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.tr('setting_title'),
                  style: type.headlineSmall,
                ),
              ),
              const SizedBox(height: 12),
              ZenSurface(
                padding: const EdgeInsets.all(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfileScreen(),
                    ),
                  ).then((_) {
                    if (context.mounted) {
                      (context as Element).markNeedsBuild();
                    }
                  });
                },
                child: Row(
                  children: [
                    const UserAvatar(radius: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? context.tr('profile_title') : name,
                            style: type.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            account.isEmpty ? l.uiViewAccount : account,
                            style: type.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: c.textMuted,
                    ),
                  ],
                ),
              ),
              _SettingsGroup(
                title: l.uiAccessSettings,
                children: [
                  _SettingRow(
                    title: context.tr('manage_homes'),
                    caption: rooms > 0
                        ? l.uiHouseSummary(activeConfig.homeName, '$rooms')
                        : activeConfig.homeName,
                    icon: LucideIcons.house,
                    tone: c.plug,
                    onTap: () => showHomeSwitcherBottomSheet(context, ref),
                  ),
                  if (owner)
                    _SettingRow(
                      title: context.tr('family_members'),
                      caption: l.uiFamilyCaption,
                      icon: LucideIcons.users,
                      tone: c.cloud,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const MemberScreen(),
                        ),
                      ),
                    ),
                  if (!owner &&
                      activeConfig.userId.isNotEmpty &&
                      activeConfig.userId != 'guest')
                    _SettingRow(
                      title: context.tr('btn_leave_home'),
                      icon: LucideIcons.doorOpen,
                      tone: c.danger,
                      danger: true,
                      onTap: () =>
                          _handleLeaveHome(context, ref, activeConfig.userId),
                    ),
                  if (activeConfig.isSubHome && owner)
                    _SettingRow(
                      title: context.tr('delete_this_sub_home'),
                      icon: LucideIcons.trash2,
                      tone: c.danger,
                      danger: true,
                      onTap: () => _handleDeleteCurrentSubHome(
                        context,
                        ref,
                        activeConfig,
                      ),
                    ),
                ],
              ),
              _SettingsGroup(
                title: l.uiAppearanceGroup,
                children: [
                  AppearancePreferences(
                    mode: currentThemeMode,
                    language: currentLang,
                    onThemeChanged: (mode, center) =>
                        _changeThemeWithTelegramTransition(
                          context,
                          mode,
                          currentThemeMode,
                          ref,
                          center,
                        ),
                    onLanguageChanged: (language) {
                      if (currentLang == language) return;
                      HapticFeedback.selectionClick();
                      ref
                          .read(localeNotifierProvider.notifier)
                          .setLocale(language);
                    },
                    preset: preset,
                    onPresetChanged: (p) {
                      if (p == preset) return;
                      HapticFeedback.selectionClick();
                      ref
                          .read(themePresetNotifierProvider.notifier)
                          .setThemePreset(p);
                    },
                  ),
                ],
              ),
              if (owner)
                _SettingsGroup(
                  title: l.uiDevicesGroup,
                  children: [
                    _SettingRow(
                      title: l.uiWifiSettings,
                      icon: LucideIcons.wifi,
                      tone: c.warning,
                      caption: activeConfig.isHubLinked
                          ? l.uiHubNetwork
                          : l.uiWelcomeHub,
                      onTap: () => _chooseHubAction(context, ref, activeConfig),
                    ),
                    _SettingRow(
                      title: l.uiConfigureRelays,
                      caption: context.tr('tech_area'),
                      icon: LucideIcons.circuitBoard,
                      tone: c.danger,
                      onTap: () {
                        if (activeConfig.macAddress == 'unknown_mac' ||
                            activeConfig.macAddress.isEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const DeviceMappingScreen(),
                            ),
                          );
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AdminLoginScreen(),
                            ),
                          );
                        }
                      },
                    ),
                    _SettingRow(
                      title: context.tr('hub_ota_title'),
                      caption: context.tr('hub_ota_desc'),
                      icon: LucideIcons.cpu,
                      tone: c.cloud,
                      onTap: () => EspOtaDialog.startOtaProcess(
                        context,
                        ref,
                        activeConfig,
                      ),
                    ),
                    _SettingRow(
                      title: context.tr('restart_hub_title'),
                      caption: context.tr('restart_hub_desc'),
                      icon: LucideIcons.rotateCw,
                      tone: c.warning,
                      onTap: () => _restartHub(context, ref, activeConfig),
                    ),
                  ],
                ),
              _SettingsGroup(
                title: l.uiSupportGroup,
                children: [
                  _SettingRow(
                    title: l.uiReportSettings,
                    caption: context.tr('report_bug_desc'),
                    icon: LucideIcons.messageSquare,
                    tone: c.cloud,
                    onTap: () => BugReportDialog.show(context),
                  ),
                  const _VersionRow(),
                  _SettingRow(
                    title: context.tr('version_changelog_title'),
                    caption: context.tr('version_changelog_desc'),
                    icon: LucideIcons.history,
                    tone: c.sleep,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const VersionChangelogScreen(),
                      ),
                    ),
                  ),
                  _SettingRow(
                    title: l.uiCrashTest,
                    caption: l.uiCrashCaption,
                    icon: LucideIcons.bug,
                    tone: c.danger,
                    onTap: () async {
                      final success = await CrashSyncService.sendTestCrash();
                      if (context.mounted)
                        showFloatingToast(
                          context,
                          success ? l.uiCrashTest : context.tr('error'),
                          success ? l.uiCrashOK : l.uiCrashFail,
                          isError: !success,
                        );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 22),
              DestructiveButton(
                label: context.tr('btn_logout'),
                tonal: true,
                icon: LucideIcons.logOut,
                onPressed: () => _handleLogout(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseHubAction(
    BuildContext context,
    WidgetRef ref,
    SmartConfig activeConfig,
  ) async {
    final isLinked =
        activeConfig.macAddress.isNotEmpty &&
        activeConfig.macAddress != 'unknown_mac';
    if (isLinked) {
      final action = await AppSheet.show<String>(
        context,
        (ctx) => AppSheet(
          title: ctx.l10n.uiWifiSettings,
          icon: LucideIcons.wifi,
          subtitle:
              '${activeConfig.homeName} · ${MaskingHelper.maskMac(activeConfig.macAddress)}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ctx.l10n.uiHubActions,
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: ctx.tr('reconfig_wifi_mqtt'),
                icon: LucideIcons.settings2,
                onPressed: () => Navigator.pop(ctx, 'setup'),
              ),
              const SizedBox(height: 10),
              DestructiveButton(
                label: ctx.tr('unlink_hub_menu_title'),
                tonal: true,
                icon: LucideIcons.unlink,
                onPressed: () => Navigator.pop(ctx, 'unlink'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'cancel'),
                child: Text(ctx.tr('btn_cancel')),
              ),
            ],
          ),
        ),
      );
      if (!context.mounted) return;
      if (action == 'unlink') {
        // 1. Kiểm tra trạng thái online của ESP32
        final isEspOnline = ref.read(mqttRepositoryProvider).isEspOnline;
        if (!isEspOnline) {
          final forceUnlink = await showCautionConfirmDialog(
            context,
            title: 'Hub ESP32 ngoại tuyến!',
            warningText: context.tr('unlink_hub_offline_warning'),
            cautionDetails:
                'Nếu thiết bị đã hỏng hoặc mất, việc hủy sẽ xóa liên kết trên tài khoản ứng dụng nhưng trên mạch ESP32 vẫn giữ cấu hình cũ cho đến khi bạn reset thủ công.',
            confirmText: 'Vẫn hủy liên kết (Hub offline)',
            cancelText: 'Kiểm tra lại',
            isDanger: true,
          );
          if (!forceUnlink) return;
        }

        // 2. Xác thực Mật khẩu Quản trị của Hub ESP32 (Admin Password)
        if (!context.mounted) return;
        final isAdminPassValid = await showAdminPasswordDialog(
          context,
          currentAdminPassword: activeConfig.adminPass,
          title: 'Mật khẩu quản trị Hub',
          description:
              'Vui lòng nhập mật khẩu quản trị của Hub ESP32 để ủy quyền hủy liên kết và xóa sạch cấu hình từ xa.',
        );
        if (!isAdminPassValid) {
          if (context.mounted) {
            showZaloPayWarningDialog(
              context,
              title: 'Hủy thao tác bảo mật',
              message:
                  'Chưa xác thực mật khẩu quản trị. Hub ESP32 vẫn được bảo vệ an toàn.',
            );
          }
          return;
        }

        // 3. Xác thực danh tính người dùng (Password/Google/Phone OTP như khi xóa tài khoản)
        if (!context.mounted) return;
        final authenticated = await ReauthHelper.reauthenticate(
          context,
          reason: 'xác nhận hủy liên kết và xóa sạch cấu hình Hub ESP32 từ xa',
        );
        if (!authenticated) {
          if (context.mounted) {
            showZaloPayWarningDialog(
              context,
              title: 'Hủy thao tác bảo mật',
              message:
                  'Chưa hoàn thành xác thực danh tính. Hub ESP32 vẫn được bảo vệ nguyên vẹn.',
            );
          }
          return;
        }

        // 3. Bảng thông báo thận trọng cuối cùng
        if (!context.mounted) return;
        final confirmed = await showCautionConfirmDialog(
          context,
          title: context.tr('unlink_hub_confirm_title'),
          warningText: context.tr('unlink_hub_confirm_desc'),
          cautionDetails:
              'MAC Hub: ${MaskingHelper.maskMac(activeConfig.macAddress)} • ESP32 sẽ lập tức xóa /config.json, ngắt mọi rơ-le và tự động khởi động lại vào AP Setup.',
          confirmText: 'Bắn tín hiệu Reset & Hủy',
          cancelText: 'Giữ lại liên kết',
          isDanger: true,
        );
        if (!confirmed) return;

        final previousMac = activeConfig.macAddress;
        LoadingOverlay.show(context);
        try {
          final base = await AppUpdateService.getLiveServerBaseUrl();
          final token = await FirebaseAuth.instance.currentUser?.getIdToken();
          if (!AppUpdateService.isSecureUrl(base) || token == null) {
            throw StateError('Không thể xác thực kết nối tới máy chủ.');
          }
          final headers = {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          };
          final body = jsonEncode({
            'userId': activeConfig.userId,
            'macAddress': previousMac,
          });
          if (isEspOnline) {
            final reset = await backendHttp
                .post(
                  Uri.parse('$base/api/v1/hub/reset'),
                  headers: headers,
                  body: body,
                )
                .timeout(const Duration(seconds: 10));
            if (reset.statusCode != 202)
              throw StateError('Máy chủ chưa gửi được lệnh reset cho Hub.');
          }
          final unlink = await backendHttp
              .post(
                Uri.parse('$base/api/v1/hub/unlink'),
                headers: headers,
                body: body,
              )
              .timeout(const Duration(seconds: 10));
          if (unlink.statusCode != 200)
            throw StateError('Máy chủ chưa xác nhận hủy liên kết Hub.');
          activeConfig.macAddress = '';
          await ref.read(homeConfigProvider).saveConfigToStorage(activeConfig);
        } catch (e) {
          if (context.mounted) {
            LoadingOverlay.hide();
            await showZaloPayWarningDialog(
              context,
              title: 'Hủy liên kết chưa hoàn tất',
              message: e.toString(),
            );
          }
          return;
        }
        LoadingOverlay.hide();

        // 6. Hiển thị thông báo hoàn tất ZaloPay
        if (context.mounted) {
          await showZaloPaySuccessDialog(
            context,
            title: context.tr('unlink_hub_success_title'),
            message: isEspOnline
                ? context.tr('unlink_hub_success_desc')
                : 'Đã hủy liên kết Hub ESP32 khỏi tài khoản trên hệ thống Cloud thành công.',
            details: {
              'Thao tác': 'Factory Reset & Hủy Hub',
              'Mã MAC': previousMac,
              'Tín hiệu ESP32': isEspOnline
                  ? 'Đã gửi lệnh Reset bảo mật'
                  : 'Hub Offline (Đã gỡ trên Cloud)',
              'Thời gian': DateTime.now().toLocal().toString().substring(0, 19),
            },
            buttonText: 'Hoàn tất',
          );
        }
      } else if (action == 'setup') {
        if (!context.mounted) return;
        final isAdminPassValid = await showAdminPasswordDialog(
          context,
          currentAdminPassword: activeConfig.adminPass,
          title: 'Mật khẩu quản trị Hub',
          description:
              'Vui lòng nhập mật khẩu quản trị của Hub ESP32 để truy cập tính năng thay đổi Wi-Fi và MQTT.',
        );
        if (!isAdminPassValid) {
          if (context.mounted) {
            showZaloPayWarningDialog(
              context,
              title: 'Hủy thao tác bảo mật',
              message:
                  'Chưa xác thực mật khẩu quản trị. Cấu hình Hub ESP32 được giữ an toàn.',
            );
          }
          return;
        }

        if (context.mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const HubReconfigScreen()),
          );
        }
      }
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const WifiSetupScreen()),
      );
    }
  }

  Future<void> _restartHub(
    BuildContext context,
    WidgetRef ref,
    SmartConfig activeConfig,
  ) async {
    final isLinked =
        activeConfig.macAddress.isNotEmpty &&
        activeConfig.macAddress != 'unknown_mac';
    if (!isLinked) {
      showZaloPayWarningDialog(
        context,
        title: 'Chưa liên kết Hub',
        message:
            'Tài khoản chưa được kết nối với Hub ESP32 nào. Vui lòng thiết lập Wi-Fi cho Hub trước.',
      );
      return;
    }

    final isEspOnline = ref.read(mqttRepositoryProvider).isEspOnline;
    if (!isEspOnline) {
      showZaloPayErrorDialog(
        context,
        title: 'Hub ESP32 ngoại tuyến',
        message: context.tr('restart_hub_offline_err'),
        details: {
          'Mã Hub': MaskingHelper.maskMac(activeConfig.macAddress),
          'Trạng thái': 'Ngoại tuyến (Offline)',
          'Khắc phục': 'Vui lòng kiểm tra nguồn điện và Wi-Fi của thiết bị.',
        },
      );
      return;
    }

    final confirmed = await showCautionConfirmDialog(
      context,
      title: context.tr('restart_hub_confirm_title'),
      warningText: context.tr('restart_hub_confirm_desc'),
      cautionDetails:
          'MAC: ${MaskingHelper.maskMac(activeConfig.macAddress)} • Lệnh gửi qua giao thức bảo mật MQTT TLS.',
      confirmText: 'Khởi động lại ngay',
      cancelText: 'Hủy bỏ',
      isDanger: false,
    );

    if (confirmed && context.mounted) {
      try {
        ref
            .read(mqttRepositoryProvider)
            .publishCmd('${activeConfig.mqttPrefix}/system/reboot', '1');
        await showZaloPaySuccessDialog(
          context,
          title: context.tr('restart_hub_success_title'),
          message: context.tr('restart_hub_success_desc'),
          details: {
            'Hành động': 'Khởi động lại Hub từ xa',
            'MAC Thiết bị': MaskingHelper.maskMac(activeConfig.macAddress),
            'Kênh điều khiển': 'Kênh mã hóa bảo mật (TLS)',
            'Thời gian': DateTime.now().toLocal().toString().substring(0, 19),
          },
          buttonText: 'Đã hiểu',
        );
      } catch (e) {
        if (context.mounted) {
          showZaloPayErrorDialog(
            context,
            title: 'Lỗi gửi lệnh',
            message: 'Không thể truyền lệnh khởi động lại: $e',
          );
        }
      }
    }
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: title, muted: true),
        ZenSurface(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final entry in children.indexed) ...[
                if (entry.$1 != 0)
                  Divider(
                    height: 1,
                    indent: 62,
                    endIndent: 16,
                    color: context.zenTokens.borderSubtle,
                  ),
                entry.$2,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.icon,
    required this.tone,
    required this.onTap,
    this.caption,
    this.danger = false,
    this.badge,
  });
  final String title;
  final String? caption;
  final IconData icon;
  final ZenTone tone;
  final VoidCallback onTap;
  final bool danger;
  final Widget? badge;
  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final c = context.zenTokens;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tone.fill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SizedBox.square(
                    dimension: 36,
                    child: Icon(icon, size: 19, color: tone.ink),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: type.titleSmall!.copyWith(
                          color: danger ? c.danger.ink : c.textPrimary,
                        ),
                      ),
                      if (caption?.isNotEmpty ?? false) ...[
                        const SizedBox(height: 3),
                        Text(caption!, style: type.bodySmall),
                      ],
                      if (badge != null) ...[const SizedBox(height: 4), badge!],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(LucideIcons.chevronRight, size: 18, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VersionRow extends StatefulWidget {
  const _VersionRow();
  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  late final _package = AppUpdateService.getPackageInfo();
  late final _pending = AppUpdateService.getPendingUpdateInfo();
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _package,
    builder: (context, info) {
      final version = info.data;
      return _SettingRow(
        title: context.tr('check_for_updates'),
        icon: LucideIcons.download,
        tone: context.zenTokens.plug,
        caption: version == null
            ? 'ZenHome'
            : 'ZenHome v${version.version} · ${version.buildNumber}',
        badge: FutureBuilder(
          future: _pending,
          builder: (context, snap) => snap.hasData
              ? StatusBadge(
                  label: context.tr('has_new_version_badge'),
                  tone: context.zenTokens.lan,
                )
              : const SizedBox.shrink(),
        ),
        onTap: () =>
            AppUpdateService.checkAndPromptUpdate(context, isManualCheck: true),
      );
    },
  );
}
