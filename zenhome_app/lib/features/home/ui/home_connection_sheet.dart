import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/smart_config.dart';
import '../../../core/providers/local_network_provider.dart';
import '../../../core/providers/mqtt_provider.dart';
import '../../../core/services/ble_local_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/localization_extension.dart';
import '../../../core/utils/toast_helper.dart';
import '../../../core/widgets/zen_ui/zen_ui.dart';
import 'components/home_connection_status.dart';
import '../../setup/ui/wifi_setup_screen.dart';

void showHomeConnectionSheet(BuildContext context, SmartConfig activeConfig) {
  AppSheet.show<void>(
    context,
    (_) => Consumer(
      builder: (ctx, ref, _) {
        final c = ctx.zenTokens;
        final l = ctx.l10n;
        final text = Theme.of(ctx).textTheme;
        final kind = watchHomeConnection(ref);
        final localService = ref.read(localNetworkServiceProvider);
        final isLanAvailable =
            ref.watch(isLanAvailableProvider).value ??
            localService.isLanAvailable;
        final localIp =
            ref.watch(localHubIpProvider).value ??
            (isLanAvailable ? localService.cachedHubIp : null);
        final isEspOnline =
            ref.watch(
              mqttConnectionStateProvider.select((state) => state == 2),
            ) &&
            ref.watch(espOnlineStateProvider);
        final isBleConnected = BleLocalService().isConnected;
        final isBleNearby = BleLocalService().isHubNearby;
        final linked = activeConfig.isHubLinked;
        final ble = BleLocalService();
        final server = ref.watch(homeServerReachable(activeConfig.userId));
        final viaServer = !isEspOnline && kind == ConnectionKind.cloud;
        final title = kind.label(ctx, viaServer: viaServer);
        final unavailable = ctx.tr('hub_channel_unavailable');
        final label = ctx.tr('online');
        Widget channel(
          IconData icon,
          String name,
          String hint,
          ZenTone tone,
          String state,
          bool enabled,
        ) {
          final visual = enabled ? tone : c.offline;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: visual.fill,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 21, color: visual.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(name, style: text.titleSmall),
                          StatusBadge(label: state, tone: visual, dot: true),
                        ],
                      ),
                      if (hint.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(hint, style: text.bodySmall),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return AppSheet(
          title: l.uiHubStatus,
          subtitle: activeConfig.homeName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusBadge(
                  label: title,
                  tone: kind.tone(c),
                  icon: kind.icon,
                  large: true,
                ),
              ),
              const SizedBox(height: 12),
              if (!linked) ...[
                EmptyState(
                  icon: LucideIcons.unlink,
                  title: ctx.tr('hub_unlinked_short'),
                  message: l.uiUnlinkedBody,
                  action:
                      activeConfig.role == 'owner' && !activeConfig.isDisabled
                      ? PrimaryButton(
                          label: ctx.tr('btn_setup_esp_now'),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    WifiSetupScreen(targetHome: activeConfig),
                              ),
                            );
                          },
                        )
                      : null,
                ),
              ] else ...[
                if (!kind.available)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      ctx.tr('hub_offline_troubleshoot'),
                      style: text.bodyMedium,
                    ),
                  ),
                ZenSurface(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    children: [
                      channel(
                        LucideIcons.wifi,
                        l.uiHubWifi,
                        isLanAvailable
                            ? (localIp ?? '')
                            : ctx.tr('hub_lan_no_ip'),
                        c.lan,
                        isLanAvailable ? label : unavailable,
                        isLanAvailable,
                      ),
                      const Divider(height: 1),
                      channel(
                        LucideIcons.bluetooth,
                        l.uiHubBle,
                        isBleConnected && !ble.isAuthenticated
                            ? ctx.tr('hub_ble_key_waiting')
                            : ctx.tr('hub_ble_backup_desc'),
                        c.ble,
                        isBleConnected && ble.isAuthenticated
                            ? label
                            : isBleNearby
                            ? l.uiBleNearby
                            : unavailable,
                        isBleConnected || isBleNearby,
                      ),
                      const Divider(height: 1),
                      channel(
                        LucideIcons.cloud,
                        l.uiHubCloud,
                        viaServer ? l.uiHubApi : activeConfig.mqttServer,
                        c.cloud,
                        isEspOnline
                            ? label
                            : viaServer && server
                            ? l.uiViaServer
                            : unavailable,
                        isEspOnline || viaServer,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  icon: LucideIcons.radar,
                  label: ctx.tr('hub_btn_diagnose'),
                  onPressed: activeConfig.isDisabled
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          showFloatingToast(
                            context,
                            l.uiHubStatus,
                            context.tr('hub_diagnosing'),
                          );
                          try {
                            await localService.discoverHub(force: true);
                            BleLocalService().start(
                              targetMac: activeConfig.macAddress,
                              adminPass: activeConfig.adminPass,
                              userId: activeConfig.userId,
                              role: activeConfig.role,
                              allowedDevices: activeConfig.allowedDevices,
                            );
                            if (!context.mounted) return;
                            final ip = localService.cachedHubIp;
                            if (localService.isLanAvailable &&
                                ip != null &&
                                ip.isNotEmpty) {
                              showFloatingToast(
                                context,
                                context.tr('toast_success'),
                                context.l10n.hub_toast_lan_found(ip),
                              );
                            } else if (ble.isAuthenticated) {
                              showFloatingToast(
                                context,
                                context.tr('toast_success'),
                                context.tr('hub_toast_ble_connected'),
                              );
                            } else if (isEspOnline || viaServer) {
                              showFloatingToast(
                                context,
                                l.uiHubStatus,
                                viaServer ? l.uiViaServer : l.uiCloudOnline,
                              );
                            } else {
                              showFloatingToast(
                                context,
                                l.uiHubStatus,
                                context.tr('hub_offline_troubleshoot'),
                                isError: true,
                              );
                            }
                          } catch (_) {
                            if (context.mounted)
                              showFloatingToast(
                                context,
                                l.uiHubStatus,
                                context.tr('hub_offline_troubleshoot'),
                                isError: true,
                              );
                          }
                        },
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
