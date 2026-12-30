import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/helpers.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/home/ui/scene_section.dart';
import 'package:zenhome_app/features/home/ui/schedule_section.dart';
import 'package:zenhome_app/features/home/ui/timer_section.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';

class ScenesScreen extends ConsumerStatefulWidget {
  const ScenesScreen({super.key});

  @override
  ConsumerState<ScenesScreen> createState() => _ScenesScreenState();
}

class _ScenesScreenState extends ConsumerState<ScenesScreen>
    with AutomaticKeepAliveClientMixin {
  int _selectedTab = 0;
  bool _checking = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> _checkConnection({bool refreshData = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      if (refreshData) {
        await ref.read(homeConfigProvider).syncFromFirestore();
      }
      if (!mounted) return;
      final config = ref.read(homeConfigProvider).activeConfig;
      if (config.role != 'owner' || !config.isHubLinked || config.isDisabled) {
        return;
      }
      final local = ref.read(localNetworkServiceProvider);
      final mqtt = ref.read(mqttRepositoryProvider);
      mqtt.disconnect();
      await Future.wait<void>([
        refreshData
            ? local.checkConnectivity()
            : local.discoverHub(force: true).then<void>((_) {}),
        mqtt.connect(
          userId: config.userId,
          mqttServer: config.mqttServer,
          mqttPrefix: config.mqttPrefix,
          dynamicTopics: getDynamicDeviceTopicsList(config),
          mqttUser: config.mqttUser,
          mqttPass: config.mqttPass,
        ),
      ]);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final (linked, disabled, owner) = ref.watch(
      homeConfigProvider.select((s) {
        final config = s.activeConfig;
        return (config.isHubLinked, config.isDisabled, config.role == 'owner');
      }),
    );
    final local =
        ref.watch(isLocalNetworkAvailableProvider).value ??
        ref.read(localNetworkServiceProvider).isLocalAvailable;
    final cloud =
        ref.watch(mqttConnectionStateProvider) == 2 &&
        ref.watch(espOnlineStateProvider);
    final canControl = linked && !disabled && (!owner || local || cloud);
    final zen = context.zenColors;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          color: zen.primary,
          onRefresh: () => _checkConnection(refreshData: true),
          child: ListView(
            key: PageStorageKey('utilities-scroll-$_selectedTab'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              if (MediaQuery.textScalerOf(context).scale(14) > 19)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final index in [0, 1])
                        Semantics(
                          selected: _selectedTab == index,
                          child: TextButton.icon(
                            onPressed: () => setState(() => _selectedTab = index),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: _selectedTab == index
                                  ? zen.primary.withValues(alpha: .14) : null,
                            ),
                            icon: Icon(index == 0 ? LucideIcons.sparkles : LucideIcons.alarmClockCheck),
                            label: Text(context.tr(index == 0 ? 'tab_scenes' : 'tab_automation')),
                          ),
                        ),
                    ],
                  ),
                )
              else
                ZenGlassSegmentedBar<int>(
                  height: 48,
                  borderRadius: 22,
                  margin: const EdgeInsets.only(bottom: 12),
                  surfaceMode: ZenGlassSurfaceMode.tintedGlass,
                  selectedValue: _selectedTab,
                  slideDuration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  onValueChanged: (index) => setState(() => _selectedTab = index),
                  items: [
                    ZenGlassSegmentedItem(
                      value: 0,
                      label: context.tr('tab_scenes'),
                      icon: LucideIcons.sparkles,
                    ),
                    ZenGlassSegmentedItem(
                      value: 1,
                      label: context.tr('tab_automation'),
                      icon: LucideIcons.alarmClockCheck,
                    ),
                  ],
                ),
              if (!canControl)
                ZenGlassContainer.lightweight(
                  key: const ValueKey('utilities-connection'),
                  borderRadius: 18,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    overflowAlignment: OverflowBarAlignment.start,
                    spacing: 8,
                    children: [
                      Text(
                        context.tr(
                          linked
                              ? 'device_offline_title'
                              : 'device_not_linked_title',
                        ),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      TextButton.icon(
                        icon: Icon(
                          linked ? LucideIcons.refreshCw : LucideIcons.router,
                          size: 18,
                        ),
                        label: Text(
                          context.tr(
                            linked ? 'btn_reconnect' : 'btn_setup_hub',
                          ),
                        ),
                        onPressed: _checking
                            ? null
                            : () {
                                if (linked) {
                                  _checkConnection();
                                } else {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const WifiSetupScreen(),
                                    ),
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                ),
              // The outer list keeps its scroll and accessibility actions offline.
              // Controls inside these sections require a connected Hub.
              ExcludeFocus(
                excluding: !canControl,
                child: IgnorePointer(
                  ignoring: !canControl,
                  child: _selectedTab == 0
                      ? const SceneSection()
                      : const Column(
                          children: [
                            TimerSection(),
                            SizedBox(height: 16),
                            ScheduleSection(),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
