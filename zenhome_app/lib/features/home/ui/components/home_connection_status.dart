import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/local_network_provider.dart';
import '../../../../core/providers/mqtt_provider.dart';
import '../../../../core/utils/localization_extension.dart';
import '../../../../core/widgets/zen_ui/zen_ui.dart';
import '../../logic/home_config_provider.dart';

/// Members do not receive the owner's broker credentials. Observe whether the
/// existing authenticated state request succeeded, separately from hub presence.
final homeServerReachable = StateProvider.autoDispose.family<bool, String>(
  (ref, id) => false,
);

/// Use only the same live signals that the hub sheet subscribes to. A paired
/// MAC is not proof of reachability, and BLE proximity alone is not a command.
ConnectionKind watchHomeConnection(WidgetRef ref, {bool listen = true}) {
  final observe = listen ? ref.watch : ref.read;
  final (linked, homeId, apiOnly) = observe(
    homeConfigProvider.select(
      (s) => (
        s.activeConfig.isHubLinked,
        s.activeConfig.userId,
        s.activeConfig.role != 'owner' ||
            (s.activeConfig.mqttUser?.isEmpty ?? true),
      ),
    ),
  );
  final api = apiOnly && observe(homeServerReachable(homeId));
  final service = observe(localNetworkServiceProvider);
  final lan = observe(isLanAvailableProvider).value ?? service.isLanAvailable;
  final local =
      observe(isLocalNetworkAvailableProvider).value ??
      service.isLocalAvailable;
  final remote =
      observe(mqttConnectionStateProvider.select((s) => s == 2)) &&
      observe(espOnlineStateProvider);
  return resolveHomeConnection(
    linked: linked,
    lan: lan,
    local: local,
    cloud: remote || api,
  );
}

ConnectionKind resolveHomeConnection({
  required bool linked,
  required bool lan,
  required bool local,
  required bool cloud,
}) {
  if (!linked) return ConnectionKind.unlinked;
  if (lan) return ConnectionKind.lan;
  if (local) return ConnectionKind.ble;
  if (cloud) return ConnectionKind.cloud;
  return ConnectionKind.offline;
}

extension HomeConnectionLabel on ConnectionKind {
  bool get available =>
      this != ConnectionKind.unlinked && this != ConnectionKind.offline;
  String label(BuildContext context, {bool viaServer = false}) =>
      switch (this) {
        ConnectionKind.lan => context.l10n.uiLanOnline,
        ConnectionKind.ble => context.l10n.uiBleBackup,
        ConnectionKind.cloud =>
          viaServer ? context.l10n.uiViaServer : context.l10n.uiCloudOnline,
        ConnectionKind.unlinked => context.tr('status_unlinked'),
        ConnectionKind.offline => context.tr('offline'),
      };
}
