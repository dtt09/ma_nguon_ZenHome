import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wifi_scan/wifi_scan.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

/// Select one of the networks returned by the existing scan.
class WifiPickerBottomSheet extends StatelessWidget {
  final List<WiFiAccessPoint> wifiList;
  final ValueChanged<String> onWifiSelected;

  const WifiPickerBottomSheet({
    super.key,
    required this.wifiList,
    required this.onWifiSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required List<WiFiAccessPoint> wifiList,
    required ValueChanged<String> onWifiSelected,
  }) {
    return AppSheet.show<void>(
      context,
      (_) => WifiPickerBottomSheet(
        wifiList: wifiList,
        onWifiSelected: onWifiSelected,
      ),
    );
  }

  IconData _signalIcon(int rssi) {
    if (rssi >= -60) return LucideIcons.wifi;
    if (rssi >= -72) return LucideIcons.wifiHigh;
    return LucideIcons.wifiLow;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    return AppSheet(
      title: l.wifi_select_home_wifi_title,
      icon: LucideIcons.wifi,
      subtitle: l.wifi_band_24_available(wifiList.length.toString()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wifiList.isEmpty)
            EmptyState(title: l.hub_no_wifi_found, icon: LucideIcons.wifiOff),
          for (final ap in wifiList)
            Builder(
              builder: (context) {
                final tone = ap.level >= -60
                    ? c.lan
                    : ap.level >= -72
                    ? c.cloud
                    : c.warning;
                final quality = ap.level >= -60
                    ? l.uiSignalStrong
                    : ap.level >= -75
                    ? l.uiSignalGood
                    : l.uiSignalWeak;
                return ZenSurface(
                  radius: 16,
                  margin: const EdgeInsets.only(bottom: 8),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onWifiSelected(ap.ssid);
                    Navigator.pop(context);
                  },
                  child: Row(
                    children: [
                      Icon(_signalIcon(ap.level), color: tone.ink, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ap.ssid, style: type.titleSmall),
                            const SizedBox(height: 4),
                            Text(
                              '$quality · ${ap.level} dBm',
                              style: type.bodySmall!.tabular,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.chevronRight,
                        color: c.textMuted,
                        size: 18,
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
