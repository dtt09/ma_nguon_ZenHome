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
import '../../../core/widgets/zen_liquid_glass.dart';

void showHomeConnectionSheet(BuildContext context, SmartConfig activeConfig) {
  showZenGlassBottomSheet(
    context: context,
    builder: (_) => Consumer(
      builder: (ctx, ref, child) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final zen = ctx.zenColors;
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
        final isLanConnected =
            isLanAvailable && localIp != null && localIp.isNotEmpty;
        final isUnlinked = !activeConfig.isHubLinked;

        // Xác định Kênh kết nối ưu tiên đang hoạt động
        String activeTitle = context.tr('hub_mode_offline');
        String activeDesc = context.tr('hub_desc_offline');
        String activeLatency = 'N/A';
        Color statusColor = zen.danger;
        IconData activeIcon = LucideIcons.cloudOff;

        if (isUnlinked) {
          activeTitle = context.tr('hub_status_unlinked');
          activeDesc = context.tr('hub_status_unlinked_desc');
          statusColor = zen.warning;
          activeIcon = LucideIcons.unlink;
        } else if (isLanConnected) {
          activeTitle = context.tr('hub_mode_lan');
          activeDesc = context.tr('hub_desc_lan');
          activeLatency = '~5ms';
          statusColor = zen.success;
          activeIcon = LucideIcons.zap;
        } else if (isBleConnected || isBleNearby) {
          final isBleAuth = BleLocalService().isAuthenticated;
          activeTitle = isBleConnected
              ? (isBleAuth
                    ? '${context.tr('hub_mode_ble')} 🔐'
                    : context.tr('hub_mode_ble'))
              : '${context.tr('hub_mode_ble')} ⚡';
          activeDesc = isBleConnected
              ? (isBleAuth
                    ? '${context.tr('hub_desc_ble')} (Đã xác thực Key an toàn)'
                    : context.tr('hub_desc_ble'))
              : 'Sẵn sàng nhận lệnh (Hàng đợi Connect-on-Demand & Tự ngắt nhường sóng)';
          activeLatency = '~20ms';
          statusColor = zen.info;
          activeIcon = isBleConnected
              ? (isBleAuth
                    ? LucideIcons.lockKeyholeOpen
                    : LucideIcons.bluetoothConnected)
              : LucideIcons.bluetoothSearching;
        } else if (isEspOnline) {
          activeTitle = context.tr('hub_mode_cloud');
          activeDesc = context.tr('hub_desc_cloud');
          activeLatency = '~200ms';
          statusColor = zen.info;
          activeIcon = LucideIcons.cloud;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(activeIcon, color: statusColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('hub_status_title'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr('hub_status_subtitle'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Thẻ kênh ưu tiên hiện tại dạng Kính Lỏng phát quang
              ZenLiquidGlass(
                borderRadius: 20,
                blurSigma: 0,
                surfaceColor: statusColor.withValues(
                  alpha: isDark ? 0.14 : 0.09,
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeTitle,
                      style: Theme.of(ctx).textTheme.titleSmall,
                    ),
                    if (activeLatency != 'N/A')
                      Text(
                        '≈ $activeLatency'.replaceFirst('~', ''),
                        style: Theme.of(ctx).textTheme.labelMedium,
                      ),
                    const SizedBox(height: 8),
                    Text(
                      activeDesc,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Bảng thông số 3 tầng kết nối: Local LAN, Bluetooth LE ngầm, Cloud MQTT
              ZenLiquidGlass(
                borderRadius: 20,
                blurSigma: 0,
                surfaceColor: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.white.withValues(alpha: 0.65),
                child: Column(
                  children: [
                    // Kênh 1: Local LAN Wi-Fi
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.wifi,
                            size: 20,
                            color: isLanConnected
                                ? const Color(0xFF10B981)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('hub_channel_lan_title'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  localIp != null
                                      ? 'IP Hub: $localIp (Port 80)'
                                      : 'Chưa phát hiện IP Hub',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ZenGlassPill(
                            blurSigma: 0,
                            borderRadius: 9,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            isSelected: isLanConnected,
                            glowColor: const Color(0xFF10B981),
                            child: Text(
                              isLanConnected
                                  ? context.tr('hub_ready_lan')
                                  : context.tr('hub_channel_unavailable'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isLanConnected
                                    ? const Color(0xFF10B981)
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? Colors.white10
                          : Colors.black.withValues(alpha: 0.06),
                    ),

                    // Kênh 2: Bluetooth LE ngầm Zero-Touch
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.bluetooth,
                            size: 20,
                            color: isBleConnected
                                ? const Color(0xFF6366F1)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('hub_channel_ble_title'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isBleConnected
                                      ? (BleLocalService().isAuthenticated
                                            ? context.tr('hub_ble_gatt_secured')
                                            : context.tr(
                                                'hub_ble_gatt_verifying',
                                              ))
                                      : (isBleNearby
                                            ? 'Sẵn sàng nhận lệnh (Hàng đợi Connect-on-Demand)'
                                            : 'Dự phòng ngầm khi router Wi-Fi mất nguồn'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ZenGlassPill(
                            blurSigma: 0,
                            borderRadius: 9,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            isSelected: isBleConnected || isBleNearby,
                            glowColor: const Color(0xFF6366F1),
                            child: Text(
                              isBleConnected
                                  ? (BleLocalService().isAuthenticated
                                        ? context.tr('hub_ble_key_ready')
                                        : context.tr('hub_ble_key_waiting'))
                                  : (isBleNearby
                                        ? 'Sẵn sàng ⚡'
                                        : context.tr(
                                            'hub_channel_unavailable',
                                          )),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: (isBleConnected || isBleNearby)
                                    ? const Color(0xFF6366F1)
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? Colors.white10
                          : Colors.black.withValues(alpha: 0.06),
                    ),

                    // Kênh 3: Đám mây Cloud MQTT TLS
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.cloud,
                            size: 20,
                            color: isEspOnline
                                ? const Color(0xFF0EA5E9)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('hub_channel_cloud_title'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  activeConfig.mqttServer.isNotEmpty
                                      ? activeConfig.mqttServer
                                      : 'Chưa cấu hình broker',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.black54,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          ZenGlassPill(
                            blurSigma: 0,
                            borderRadius: 9,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            isSelected: isEspOnline,
                            glowColor: const Color(0xFF0EA5E9),
                            child: Text(
                              isEspOnline
                                  ? context.tr('hub_ready_cloud')
                                  : context.tr('hub_channel_unavailable'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isEspOnline
                                    ? const Color(0xFF0EA5E9)
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Nút Chẩn đoán & Quét lại kết nối dạng Kính Lỏng
              SizedBox(
                width: double.infinity,
                child: ZenGlassButton(
                  icon: LucideIcons.radar,
                  label: context.tr('hub_btn_diagnose'),
                  accentColor: const Color(0xFF10B981),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    showFloatingToast(
                      context,
                      context.tr('hub_status_title'),
                      context.tr('hub_diagnosing'),
                    );
                    // Quét đồng thời cả mạng LAN Wi-Fi và BLE ngầm
                    await localService.discoverHub(force: true);
                    BleLocalService().start(
                      targetMac: activeConfig.macAddress,
                      adminPass: activeConfig.adminPass,
                      userId: activeConfig.userId,
                      role: activeConfig.role,
                      allowedDevices: activeConfig.allowedDevices,
                    );

                    if (context.mounted) {
                      if (localService.isLocalAvailable) {
                        showFloatingToast(
                          context,
                          context.tr('toast_success'),
                          context
                              .tr('hub_toast_lan_found')
                              .replaceAll(
                                '{ip}',
                                localService.cachedHubIp ?? '',
                              ),
                        );
                      } else if (BleLocalService().isAuthenticated) {
                        showFloatingToast(
                          context,
                          context.tr('toast_success'),
                          context.tr('hub_toast_ble_connected'),
                        );
                      } else {
                        showFloatingToast(
                          context,
                          context.tr('hub_status_title'),
                          context.tr('hub_toast_cloud_fallback'),
                          isError: true,
                        );
                      }
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
