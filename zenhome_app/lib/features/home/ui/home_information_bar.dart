import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/local_network_provider.dart';
import '../../../core/providers/mqtt_provider.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/utils/localization_extension.dart';
import '../logic/home_config_provider.dart';
import 'home_connection_sheet.dart';
import 'home_switcher_sheet.dart';

/// Information and actions shared by the three pages of the active home.
class HomeInformationBar extends ConsumerWidget {
  const HomeInformationBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (name, linked) = ref.watch(
      homeConfigProvider.select(
        (state) =>
            (state.activeConfig.homeName, state.activeConfig.isHubLinked),
      ),
    );
    final local =
        ref.watch(isLocalNetworkAvailableProvider).value ??
        ref.read(localNetworkServiceProvider).isLocalAvailable;
    final cloud =
        ref.watch(mqttConnectionStateProvider.select((state) => state == 2)) &&
        ref.watch(espOnlineStateProvider);
    final status = context.tr(
      !linked
          ? 'status_unlinked'
          : local || cloud
          ? 'online'
          : 'offline',
    );
    final homeName = name.trim().isEmpty ? context.tr('my_home_default') : name;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (statusIcon, statusColor) = switch ((linked, local || cloud)) {
      (false, _) => (
        LucideIcons.unlink,
        dark ? const Color(0xFFFFCB7D) : const Color(0xFF805000),
      ),
      (true, true) => (
        LucideIcons.network,
        dark ? const Color(0xFF86DFC1) : const Color(0xFF14664F),
      ),
      (true, false) => (
        LucideIcons.cloudOff,
        dark ? const Color(0xFFFFAAA5) : const Color(0xFF9D3536),
      ),
    };
    final needsReconnect = ref.watch(
      mqttConnectionStateProvider.select((state) => state == -2),
    );

    return Padding(
      key: const ValueKey('home_information_bar'),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Tooltip(
              message: '${context.tr('manage_homes')} · $homeName',
              child: TextButton(
                key: const ValueKey('current_home_button'),
                onPressed: () => showHomeSwitcherBottomSheet(context, ref),
                style: TextButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        homeName,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(LucideIcons.chevronDown, size: 18),
                  ],
                ),
              ),
            ),
          ),
          Flexible(
            flex: 5,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Tooltip(
                message: '${context.tr('hub_status_title')} · $status',
                child: TextButton(
                  key: const ValueKey('hub_connection_button'),
                  onPressed: () => showHomeConnectionSheet(
                    context,
                    ref.read(homeConfigProvider).activeConfig,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: statusColor,
                    backgroundColor: statusColor.withValues(
                      alpha: dark ? 0.13 : 0.08,
                    ),
                    side: BorderSide(
                      color: statusColor.withValues(alpha: 0.28),
                    ),
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 16),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Hub · $status',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (needsReconnect)
            IconButton(
              tooltip:
                  '${context.tr('hard_disconnect_title')} · ${context.tr('btn_retry')}',
              icon: const Icon(LucideIcons.refreshCw, size: 18),
              onPressed: () {
                final config = ref.read(homeConfigProvider).activeConfig;
                final mqtt = ref.read(mqttRepositoryProvider);
                mqtt.disconnect();
                mqtt.connect(
                  userId: config.userId,
                  mqttServer: config.mqttServer,
                  mqttPrefix: config.mqttPrefix,
                  dynamicTopics: getDynamicDeviceTopicsList(config),
                  mqttUser: config.mqttUser,
                  mqttPass: config.mqttPass,
                );
              },
            ),
        ],
      ),
    );
  }
}
