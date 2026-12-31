import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/haptic_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/masking_helper.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/animations/zen_page_route.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/utils/secure_window_helper.dart';
import 'package:zenhome_app/core/widgets/zenhome_luxury_dialog.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/settings/logic/hub_reconfig_controller.dart';
import 'package:zenhome_app/features/settings/ui/wifi_picker_bottom_sheet.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';

/// Màn hình Cấu hình lại Wi-Fi kết nối và MQTT Broker cho Hub ESP32
class HubReconfigScreen extends ConsumerStatefulWidget {
  const HubReconfigScreen({super.key});

  @override
  ConsumerState<HubReconfigScreen> createState() => _HubReconfigScreenState();
}

class _HubReconfigScreenState extends ConsumerState<HubReconfigScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _ssidController;
  late TextEditingController _wifiPassController;
  late TextEditingController _mqttServerController;
  late TextEditingController _mqttUserController;
  late TextEditingController _mqttPassController;
  late TextEditingController _adminPassController;

  bool _obscureWifiPass = true;
  bool _obscureMqttPass = true;
  bool _obscureAdminPass = true;

  @override
  void initState() {
    super.initState();
    SecureWindowHelper.acquire();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;

    _ssidController = TextEditingController();
    _wifiPassController = TextEditingController();
    _mqttServerController = TextEditingController(
      text: activeConfig.mqttServer,
    );
    _mqttUserController = TextEditingController(
      text: activeConfig.mqttUser ?? '',
    );
    _mqttPassController = TextEditingController(
      text: activeConfig.mqttPass ?? '',
    );
    _adminPassController = TextEditingController(
      text: activeConfig.adminPass.isNotEmpty
          ? activeConfig.adminPass
          : 'admin',
    );
  }

  @override
  void dispose() {
    SecureWindowHelper.release();
    _ssidController.dispose();
    _wifiPassController.dispose();
    _mqttServerController.dispose();
    _mqttUserController.dispose();
    _mqttPassController.dispose();
    _adminPassController.dispose();
    super.dispose();
  }

  Future<void> _openWifiPicker() async {
    HapticHelper.light();
    final list = await ref.read(hubReconfigProvider.notifier).scanWifi();
    if (!mounted) return;

    if (list.isEmpty) {
      showFloatingToast(
        context,
        context.tr('info'),
        context.tr('hub_no_wifi_found'),
      );
      return;
    }

    WifiPickerBottomSheet.show(
      context,
      wifiList: list,
      onWifiSelected: (ssid) => _ssidController.text = ssid,
    );
  }

  Map<String, String>? _localizeDetails(
    BuildContext context,
    Map<String, String>? raw,
  ) {
    if (raw == null) return null;
    final localized = <String, String>{};
    for (final entry in raw.entries) {
      String key = entry.key;
      if (key == 'Tên Wi-Fi mới') {
        key = context.tr('detail_new_wifi');
      } else if (key == 'Mã MAC') {
        key = context.tr('detail_mac_label');
      } else if (key == 'Phương thức') {
        key = context.tr('detail_method');
      } else if (key == 'Thời gian') {
        key = context.tr('detail_time_label');
      }

      String val = entry.value;
      if (val == 'Đã lưu trên Cloud (Hub Offline)') {
        val = context.tr('hub_reconfig_method_cloud');
      } else if (val == 'Bắn lệnh Cloud OTA (Thành công)') {
        val = context.tr('hub_reconfig_method_ota');
      } else if (val == 'Gửi trực tiếp qua LAN/BLE Zero-Touch (Thành công)') {
        val = context.tr('hub_reconfig_method_local');
      }
      localized[key] = val;
    }
    return localized;
  }

  Future<void> _handleApplyConfig() async {
    if (!_formKey.currentState!.validate()) {
      HapticHelper.warning();
      return;
    }

    final newSsid = _ssidController.text.trim();
    if (newSsid.isEmpty) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('hub_err_empty_ssid'),
        isError: true,
      );
      return;
    }

    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final isEspOnline = ref.read(mqttRepositoryProvider).isEspOnline;
    HapticHelper.medium();

    final confirm = await showCautionConfirmDialog(
      context,
      title: context.tr('hub_reconfig_confirm_title'),
      warningText: context.tr('hub_reconfig_confirm_desc'),
      cautionDetails: context.l10n.hub_reconfig_summary(
        newSsid,
        _mqttServerController.text.trim(),
        MaskingHelper.maskMac(activeConfig.macAddress),
      ),
      confirmText: isEspOnline
          ? context.tr('hub_btn_push_ota_now')
          : context.tr('hub_btn_save_cloud'),
      cancelText: context.tr('btn_review'),
      isDanger: false,
    );
    if (!confirm || !mounted) return;

    LoadingOverlay.show(context);

    final result = await ref
        .read(hubReconfigProvider.notifier)
        .applyConfig(
          newSsid: newSsid,
          newWifiPass: _wifiPassController.text.trim(),
          newServer: _mqttServerController.text.trim(),
          newUser: _mqttUserController.text.trim(),
          newPass: _mqttPassController.text.trim(),
          newAdminPass: _adminPassController.text.trim(),
        );

    LoadingOverlay.hide();
    if (!mounted) return;

    if (result.success) {
      await showZaloPaySuccessDialog(
        context,
        title: context.tr('hub_reconfig_success_title'),
        message: result.isEspOnline
            ? context.tr('hub_reconfig_ota_success_desc')
            : context.tr('hub_reconfig_cloud_success_desc'),
        details: _localizeDetails(context, result.details),
        buttonText: context.tr('btn_done'),
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } else {
      showZaloPayWarningDialog(
        context,
        title: context.tr('hub_reconfig_err_title'),
        message: result.errorMessage ?? context.tr('hub_reconfig_err_desc'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    final activeConfig = ref.watch(
      homeConfigProvider.select((s) => s.activeConfig),
    );
    ref.watch(espOnlineStateProvider);
    final online = ref.watch(mqttRepositoryProvider).isEspOnline;
    final scanning = ref.watch(
      hubReconfigProvider.select((s) => s.isScanningWifi),
    );
    final details = online
        ? l.hub_reconfig_online_desc
        : l.hub_reconfig_offline_desc;
    final status = online ? c.lan : c.offline;
    const servers = [
      ('HiveMQ TLS', 'e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud'),
      ('EMQX Public', 'broker.emqx.io'),
    ];
    Widget password(
      TextEditingController controller,
      String title,
      bool secure,
      VoidCallback toggle, {
      String? requiredMessage,
    }) {
      return TextFormField(
        controller: controller,
        obscureText: secure,
        autocorrect: false,
        enableSuggestions: false,
        validator: requiredMessage == null
            ? null
            : (v) => (v?.trim().isEmpty ?? true) ? requiredMessage : null,
        decoration: InputDecoration(
          labelText: title,
          errorMaxLines: 4,
          prefixIcon: const Icon(LucideIcons.lockKeyhole, size: 19),
          suffixIcon: IconButton(
            tooltip: context.tr(secure ? 'show_password' : 'hide_password'),
            onPressed: toggle,
            icon: Icon(secure ? LucideIcons.eyeOff : LucideIcons.eye, size: 19),
          ),
        ),
      );
    }

    Widget group(String title, List<Widget> fields) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        SectionHeader(title: title),
        const SizedBox(height: 6),
        ZenSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: fields,
          ),
        ),
      ],
    );
    return Scaffold(
      backgroundColor: c.canvas,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BackButton(),
                ),
                Semantics(
                  header: true,
                  child: Text(l.hub_reconfig_title, style: type.headlineSmall),
                ),
                const SizedBox(height: 6),
                Text(
                  '${activeConfig.homeName} · ${MaskingHelper.maskMac(activeConfig.macAddress)}',
                  style: type.bodySmall!.tabular,
                ),
                const SizedBox(height: 16),
                ZenSurface(
                  color: status.fill,
                  radius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(
                        label: online
                            ? l.hub_reconfig_online
                            : l.hub_reconfig_offline,
                        icon: online ? LucideIcons.cloud : LucideIcons.cloudOff,
                        tone: status,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        details,
                        style: type.bodySmall!.copyWith(color: status.ink),
                      ),
                    ],
                  ),
                ),
                group(l.hub_wifi_section, [
                  TextFormField(
                    controller: _ssidController,
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? l.hub_err_empty_ssid
                        : null,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l.hub_wifi_ssid_label,
                      hintText: l.hub_wifi_ssid_hint,
                      errorMaxLines: 4,
                      prefixIcon: const Icon(LucideIcons.wifi, size: 19),
                      suffixIcon: scanning
                          ? const Padding(
                              padding: EdgeInsets.all(14),
                              child: SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              tooltip: l.hub_scan_wifi_tooltip,
                              onPressed: _openWifiPicker,
                              icon: const Icon(LucideIcons.scanLine, size: 20),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  password(
                    _wifiPassController,
                    l.wifi_pass,
                    _obscureWifiPass,
                    () => setState(() => _obscureWifiPass = !_obscureWifiPass),
                  ),
                ]),
                group(l.hub_mqtt_section, [
                  TextFormField(
                    controller: _mqttServerController,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: l.hub_mqtt_host_label,
                      hintText: l.mqtt_server_hint,
                      errorMaxLines: 4,
                      prefixIcon: const Icon(LucideIcons.server, size: 18),
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? l.hub_err_empty_mqtt
                        : null,
                  ),
                  const SizedBox(height: 10),
                  ValueListenableBuilder(
                    valueListenable: _mqttServerController,
                    builder: (context, value, _) => Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final server in servers)
                          ChoiceChip(
                            label: Text(server.$1),
                            selected: server.$2 == value.text.trim(),
                            onSelected: (_) {
                              HapticHelper.light();
                              _mqttServerController.text = server.$2;
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _mqttUserController,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: l.mqtt_user,
                      hintText: l.mqtt_user_hint,
                      prefixIcon: const Icon(LucideIcons.userRound, size: 19),
                    ),
                  ),
                  const SizedBox(height: 16),
                  password(
                    _mqttPassController,
                    l.mqtt_pass,
                    _obscureMqttPass,
                    () => setState(() => _obscureMqttPass = !_obscureMqttPass),
                  ),
                  const SizedBox(height: 14),
                  Text(l.hub_comm_channel_title, style: type.labelLarge),
                  const SizedBox(height: 4),
                  Text(l.hub_comm_channel_desc, style: type.bodySmall),
                ]),
                group(l.hub_admin_security_section, [
                  AdminWarningBanner(
                    title: l.admin_pass_hub_title,
                    message: l.hub_admin_pass_desc,
                  ),
                  const SizedBox(height: 16),
                  password(
                    _adminPassController,
                    l.admin_pass_hub_title,
                    _obscureAdminPass,
                    () =>
                        setState(() => _obscureAdminPass = !_obscureAdminPass),
                    requiredMessage: l.hub_err_empty_admin_pass,
                  ),
                ]),
                const SizedBox(height: 20),
                PrimaryButton(
                  label: online ? l.hub_btn_apply_ota : l.hub_btn_save_cloud,
                  icon: online ? LucideIcons.upload : LucideIcons.cloud,
                  onPressed: _handleApplyConfig,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(LucideIcons.radioTower, size: 18),
                  label: Text(l.hub_btn_softap, textAlign: TextAlign.center),
                  onPressed: () {
                    Navigator.push(
                      context,
                      ZenPageRoute(
                        builder: (context) => const WifiSetupScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
