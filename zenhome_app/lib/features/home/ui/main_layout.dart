import 'dart:async';
import 'package:zenhome_app/features/home/ui/home_navigation_dock.dart';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/services/session_manager.dart';
import 'package:zenhome_app/core/utils/helpers.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/features/home/logic/auth_sync_mixin.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/home/logic/home_sync_mixin.dart';
import 'package:zenhome_app/features/home/ui/components/disabled_view.dart';
import 'package:zenhome_app/features/home/ui/dashboard_screen.dart';
import 'package:zenhome_app/features/home/ui/home_information_bar.dart';
import 'package:zenhome_app/features/home/ui/scenes_screen.dart';
import 'package:zenhome_app/features/notifications/logic/notification_provider.dart';
import 'package:zenhome_app/features/settings/ui/settings_screen.dart';

class MainLayout extends ConsumerStatefulWidget {
  const MainLayout({super.key});

  @override
  ConsumerState<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends ConsumerState<MainLayout>
    with AuthSyncMixin, HomeSyncMixin {
  StreamSubscription<String>? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    SessionManager.updateLastAccess();
    SessionManager.listenToCurrentSession();

    initAuthSync();
    initHomeSync();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final activeConfig = ref.read(homeConfigProvider).activeConfig;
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

      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          AppUpdateService.checkAndPromptUpdate(context, isManualCheck: false);
        }
      });
    });

    _notificationSubscription = ref
        .read(mqttRepositoryProvider)
        .notificationStream
        .listen((val) {
          if (val.isNotEmpty && mounted) {
            final msg = val.split('|')[0];
            final title = context.tr('toast_sys_report');
            showFloatingToast(context, title, msg);
            ref
                .read(notificationProvider.notifier)
                .addNotification(title, msg, 'other');
          }
        });
  }

  @override
  void dispose() {
    SessionManager.stopListeningSession();
    _notificationSubscription?.cancel();
    disposeAuthSync();
    disposeHomeSync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeConfigProvider.select((p) => (p.activeConfig.userId, p.activeConfig.role)), (previous, next) {
        disposeHomeSync();
        initHomeSync();

        ref.read(globalDeviceStatesProvider.notifier).clearStates();
        ref.read(pendingDeviceOperationsProvider.notifier).clearAll();
        ref.read(localNetworkServiceProvider).stopMonitoring();

        final activeConfig = ref.read(homeConfigProvider).activeConfig;

        ref.read(mqttRepositoryProvider).disconnect();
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

        if (activeConfig.role == 'owner' && activeConfig.macAddress.isNotEmpty &&
            activeConfig.macAddress != 'unknown_mac' &&
            activeConfig.macAddress != 'unknown') {
          ref
              .read(localNetworkServiceProvider)
              .startMonitoring(
                targetMac: activeConfig.macAddress,
                adminPass: activeConfig.adminPass,
                userId: activeConfig.userId,
                role: activeConfig.role,
                isDisabled: activeConfig.isDisabled,
                allowedDevices: activeConfig.allowedDevices,
              );
        }
    });

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final (homeId, isDisabled) = ref.watch(homeConfigProvider.select(
      (config) => (config.activeConfig.userId, config.activeConfig.isDisabled),
    ));

    final List<Widget> screens = const [
      DashboardScreen(key: ValueKey<int>(0)),
      ScenesScreen(key: ValueKey<int>(1)),
      SettingsScreen(key: ValueKey<int>(2)),
    ];

    return Stack(
      fit: StackFit.expand,
      children: [
        // Lớp Nền Cực Quang Khúc Xạ Đa Tầng cho toàn bộ 3 Tab chính
        const ZenAmbientMeshBackground(intensity: 1.05),

        HomeTabScaffold(
          key: ValueKey(homeId),
          pages: screens,
          information: const HomeInformationBar(),
          disabledBody: isDisabled ? DisabledView(isDark: isDark) : null,
        ),
      ],
    );
  }
}
