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
import '../../../core/widgets/zen_ui/zen_ui.dart';
import 'components/home_connection_status.dart';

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
      homeConfigProvider.select(
        (s) => (
          s.activeConfig.isHubLinked,
          s.activeConfig.isDisabled,
          s.activeConfig.role == 'owner',
        ),
      ),
    );
    final kind = watchHomeConnection(ref);
    final readOnly = !kind.available || disabled;
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: RefreshIndicator(
          color: c.accentPrimary,
          onRefresh: () => _checkConnection(refreshData: true),
          child: ListView(
            key: PageStorageKey('utilities-scroll-$_selectedTab'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            children: [
              Semantics(
                header: true,
                child: Text(context.tr('tab_scene'), style: text.headlineSmall),
              ),
              const SizedBox(height: 4),
              Text(l.uiAutomationSummary, style: text.bodySmall),
              const SizedBox(height: 16),
              if (readOnly) ...[
                OfflineBanner(
                  key: const ValueKey('utilities-connection'),
                  title: disabled
                      ? context.tr('status_disabled')
                      : linked
                      ? l.uiViewingOffline
                      : context.tr('hub_unlinked_short'),
                  message: disabled
                      ? context.tr('member_disabled_msg')
                      : linked
                      ? l.uiOfflineUtilities
                      : l.uiUnlinkedBody,
                  unlinked: !linked,
                  label: linked ? l.uiReconnect : context.tr('btn_setup_hub'),
                  onPressed: _checking || disabled || (!owner && !linked)
                      ? null
                      : () {
                          if (linked) {
                            _checkConnection(refreshData: !owner);
                          } else {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const WifiSetupScreen(),
                              ),
                            );
                          }
                        },
                ),
                const SizedBox(height: 12),
              ],
              ZenGlassSegmentedBar<int>(
                height: 48,
                borderRadius: 18,
                margin: const EdgeInsets.only(bottom: 12),
                selectedValue: _selectedTab,
                slideDuration: ZenMotion.of(context),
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
              if (_selectedTab == 0)
                SceneSection(readOnly: readOnly)
              else ...[
                TimerSection(readOnly: readOnly),
                const SizedBox(height: 16),
                ScheduleSection(readOnly: readOnly),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
