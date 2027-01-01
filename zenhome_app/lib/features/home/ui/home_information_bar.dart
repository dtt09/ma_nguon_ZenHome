import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/zen_ui/zen_ui.dart';
import '../../../core/theme/app_theme.dart';
import 'components/home_connection_status.dart';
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
    final name = ref
        .watch(homeConfigProvider.select((s) => s.activeConfig.homeName))
        .trim();
    final homeName = name.isEmpty ? context.tr('my_home_default') : name;
    final kind = watchHomeConnection(ref);
    final direct =
        ref.watch(mqttConnectionStateProvider.select((s) => s == 2)) &&
        ref.watch(espOnlineStateProvider);
    final status = kind.label(context, viaServer: !direct);
    final c = context.zenTokens;
    final needsReconnect = ref.watch(
      mqttConnectionStateProvider.select((state) => state == -2),
    );
    final size = MediaQuery.sizeOf(context);
    final shortLabel = switch (kind) {
      ConnectionKind.lan => 'LAN',
      ConnectionKind.ble => 'BLE',
      ConnectionKind.cloud when direct => context.tr('online'),
      _ => null,
    };
    final concise =
        shortLabel != null &&
        !needsReconnect &&
        size.height <= 620 &&
        size.width < size.height &&
        MediaQuery.textScalerOf(context).scale(16) <= 22.4;
    final select = Tooltip(
      message: '${context.tr('manage_homes')} · $homeName',
      child: TextButton(
        key: const ValueKey('current_home_button'),
        style: TextButton.styleFrom(
          splashFactory: NoSplash.splashFactory,
          foregroundColor: c.textPrimary,
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: const Size(48, 48),
        ),
        onPressed: () => showHomeSwitcherBottomSheet(context, ref),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                homeName,
                style: Theme.of(context).textTheme.titleMedium!.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 5),
            Icon(LucideIcons.chevronDown, size: 17, color: c.textMuted),
          ],
        ),
      ),
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Tooltip(
            message: '${context.tr('hub_status_title')} · $status',
            child: ConnectionStatusPill(
              key: const ValueKey('hub_connection_button'),
              kind: kind,
              label: concise ? shortLabel : status,
              onTap: () => showHomeConnectionSheet(
                context,
                ref.read(homeConfigProvider).activeConfig,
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
    );
    return Padding(
      key: const ValueKey('home_information_bar'),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 20, 0),
      child: LayoutBuilder(
        builder: (context, box) {
          final stack =
              !concise &&
              box.maxWidth <
                  MediaQuery.textScalerOf(context).scale(265) +
                      (needsReconnect ? 48 : 0);
          return stack
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    select,
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: actions,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: select),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: box.maxWidth * (needsReconnect ? .61 : .52),
                      ),
                      child: actions,
                    ),
                  ],
                );
        },
      ),
    );
  }
}
