import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_windowmanager_plus/flutter_windowmanager_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:wifi_scan/wifi_scan.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/settings/ui/wifi_picker_bottom_sheet.dart';
import 'package:zenhome_app/core/widgets/dns_error_screen.dart';
import 'package:zenhome_app/features/setup/logic/wifi_provisioning_service.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/features/admin/ui/device_mapping_screen.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/setup/logic/wifi_setup_wizard_controller.dart';
import 'package:zenhome_app/core/utils/masking_helper.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/utils/home_helper.dart';

class WifiSetupScreen extends ConsumerStatefulWidget {
  final SmartConfig? targetHome;
  const WifiSetupScreen({super.key, this.targetHome});

  @override
  ConsumerState<WifiSetupScreen> createState() => _WifiSetupScreenState();
}

class _WifiSetupScreenState extends ConsumerState<WifiSetupScreen> {
  int _currentStep =
      0; // 0: Chuẩn bị, 1: Nhập WiFi, 2: Đang ghép nối, 3: Hoàn tất

  final TextEditingController _ssidController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final TextEditingController _adminPassController = TextEditingController();
  final TextEditingController _confirmAdminPassController =
      TextEditingController();

  final TextEditingController _mqttServerController = TextEditingController();
  final TextEditingController _mqttUserController = TextEditingController();
  final TextEditingController _mqttPassController = TextEditingController();

  bool _obscureWifiPass = true;
  bool _obscureAdminPass = true;
  bool _obscureConfirmPass = true;
  bool _showAdvancedMqtt = false;

  bool _isCheckingEsp = false;
  String? _detectedEspMac;

  // Trạng thái quét sóng ESP32 và kết nối trực tiếp trong ứng dụng
  bool _isScanningEsp = false;
  bool _hasScannedEsp = false;
  List<WiFiAccessPoint> _scannedEspDevices = [];

  bool _isConnectingInApp = false;
  String? _connectingSsid;
  bool _preparing = false;
  bool _leaving = false;
  bool _routed = false;
  final _ssidFocus = FocusNode();
  final _adminFocus = FocusNode();
  final _confirmFocus = FocusNode();
  String? _ssidError, _adminError, _confirmError;
  String? _scanError;

  bool _isScanningHomeWifi = false;

  // Giám sát trạng thái mạng Wi-Fi hiện tại của máy
  Timer? _wifiMonitorTimer;
  String? _currentConnectedSsid;
  bool _isCheckingCurrentWifi = false;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      FlutterWindowManagerPlus.addFlags(FlutterWindowManagerPlus.FLAG_SECURE);
    }
    // Đảm bảo đồng bộ với ngôi nhà mục tiêu được truyền vào nếu có
    if (widget.targetHome != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(homeConfigProvider)
            .switchActiveHome(widget.targetHome!.userId);
      });
    }
    final activeConfig =
        widget.targetHome ?? ref.read(homeConfigProvider).activeConfig;
    final defaultServer = 'e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud';

    _mqttServerController.text =
        (activeConfig.mqttServer.isNotEmpty &&
            activeConfig.mqttServer != 'broker.emqx.io')
        ? activeConfig.mqttServer
        : defaultServer;
    _mqttUserController.text =
        (activeConfig.mqttUser != null &&
            activeConfig.mqttUser!.isNotEmpty &&
            activeConfig.role == 'owner')
        ? activeConfig.mqttUser!
        : '';
    _mqttPassController.text =
        (activeConfig.mqttPass != null && activeConfig.mqttPass!.isNotEmpty)
        ? activeConfig.mqttPass!
        : '';

    _startWifiMonitoring();
  }

  void _startWifiMonitoring() {
    _checkCurrentWifiStatus();
    _wifiMonitorTimer?.cancel();
    _wifiMonitorTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentStep == 0 && !_isConnectingInApp) {
        _checkCurrentWifiStatus();
      }
    });
  }

  Future<void> _checkCurrentWifiStatus() async {
    if (_isCheckingCurrentWifi) return;
    _isCheckingCurrentWifi = true;
    try {
      final ssid = await WifiProvisioningService.getCurrentSsid();
      if (!mounted) return;
      if (ssid != _currentConnectedSsid) {
        setState(() {
          _currentConnectedSsid = ssid;
        });

        // Nếu điện thoại đang kết nối vào mạng ESP32, tự động bắt tay thử
        if (ssid != null &&
            (ssid.startsWith('ZenHome_Setup_') || ssid.startsWith('ESP32_'))) {
          _autoPingEsp(ssid);
        }
      }
    } catch (_) {
    } finally {
      _isCheckingCurrentWifi = false;
    }
  }

  Future<void> _autoPingEsp(String ssid) async {
    try {
      final mac = await WifiProvisioningService.pingEspQuick();
      if (!mounted) return;
      if (mac != null && mac.isNotEmpty && _detectedEspMac == null) {
        setState(() {
          _detectedEspMac = mac;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _wifiMonitorTimer?.cancel();
    WifiProvisioningService.releaseWifiUsage();
    if (Platform.isAndroid) {
      FlutterWindowManagerPlus.clearFlags(FlutterWindowManagerPlus.FLAG_SECURE);
    }
    _ssidFocus.dispose();
    _adminFocus.dispose();
    _confirmFocus.dispose();
    _ssidController.dispose();
    _passController.dispose();
    _adminPassController.dispose();
    _confirmAdminPassController.dispose();
    _mqttServerController.dispose();
    _mqttUserController.dispose();
    _mqttPassController.dispose();
    super.dispose();
  }

  Future<void> _scanForEspDevices() async {
    setState(() {
      _scanError = null;
      _isScanningEsp = true;
      _hasScannedEsp = true;
    });

    try {
      final cap = await WifiProvisioningService.checkScanCapability();
      if (!mounted) return;

      if (cap == ScanCapability.locationDisabled) {
        setState(() => _isScanningEsp = false);
        _showGpsDisabledDialog();
        return;
      } else if (cap == ScanCapability.wifiDisabled) {
        setState(() => _isScanningEsp = false);
        _showWifiDisabledDialog();
        return;
      }

      final results = await WifiProvisioningService.scanNearbyWifi(
        espOnly: true,
      );
      if (mounted) {
        setState(() {
          _scannedEspDevices = results;
          if (results.isEmpty && cap != ScanCapability.ready) {
            _scanError = cap == ScanCapability.permissionDenied
                ? context.l10n.uiScanPermission
                : context.l10n.uiScanUnavailable;
          }
          _isScanningEsp = false;
        });

        if (results.isNotEmpty) {
          showFloatingToast(
            context,
            context.tr('toast_success'),
            context
                .tr('wifi_detected_esp_title')
                .replaceAll('{count}', results.length.toString()),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isScanningEsp = false;
          _scanError = context.l10n.uiScanUnavailable;
        });
      }
    }
  }

  Future<void> _networkHelp({
    required String title,
    required String message,
    required String action,
    required IconData icon,
    required VoidCallback onPressed,
  }) async {
    final ok = await AppSheet.show<bool>(
      context,
      (ctx) => AppSheet(
        title: title,
        icon: icon,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message),
            const SizedBox(height: 18),
            PrimaryButton(
              label: action,
              icon: LucideIcons.settings2,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('btn_cancel')),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) onPressed();
  }

  void _showGpsDisabledDialog() => _networkHelp(
    title: context.tr('wifi_btn_turn_on_gps'),
    message: context.tr('wifi_gps_disabled_warning'),
    action: context.tr('wifi_open_settings_shortcut'),
    icon: LucideIcons.mapPin,
    onPressed: WifiProvisioningService.openSystemWifiSettings,
  );
  void _showWifiDisabledDialog() => _networkHelp(
    title: context.tr('wifi_btn_turn_on_wifi'),
    message: context.tr('wifi_adapter_disabled_warning'),
    action: context.tr('wifi_btn_turn_on_wifi'),
    icon: LucideIcons.wifiOff,
    onPressed: WifiProvisioningService.enableWifi,
  );

  Future<void> _showConnectToEspModal(WiFiAccessPoint ap) async {
    if (_preparing || _isConnectingInApp) return;
    setState(() => _preparing = true);
    final homeId =
        (widget.targetHome ?? ref.read(homeConfigProvider).activeConfig).userId;
    try {
      if (!await ref
          .read(wifiSetupWizardProvider.notifier)
          .prepareEnrollment(homeId)) {
        throw StateError('Không thể lấy mã ghép');
      }
    } catch (error) {
      if (!mounted) return;
      final ssid = _currentConnectedSsid ?? '';
      if (error is EnrollmentNetworkError &&
          ssid != ap.ssid &&
          !ssid.startsWith('ZenHome_Setup_') &&
          !ssid.startsWith('ESP32_')) {
        final host = error.backendHost;
        final shown = await DnsErrorScreen.handle(
          context,
          error.cause,
          hosts: host == null ? DnsErrorScreen.authHosts : [host],
        );
        if (shown || !mounted) return;
      }
      if (mounted)
        showFloatingToast(
          context,
          context.tr('error'),
          context.l10n.uiEnrollOwner,
          isError: true,
        );
      return;
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
    if (!mounted) return;
    final password = await AppSheet.show<String>(
      context,
      (_) => _PairingCodeSheet(ap: ap),
    );
    if (!mounted || password == null || password.isEmpty) return;
    await _showConnectingProgressModal(ap, password);
  }

  Future<void> _showConnectingProgressModal(
    WiFiAccessPoint ap,
    String password,
  ) async {
    setState(() {
      _isConnectingInApp = true;
      _connectingSsid = ap.ssid;
    });
    try {
      final mac = await showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: false,
        enableDrag: false,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        backgroundColor: Colors.transparent,
        barrierColor: context.zenTokens.scrim,
        builder: (ctx) => _ConnectionSteps(ap: ap, password: password),
      );
      if (!mounted || mac == null || mac.isEmpty) return;
      _detectedEspMac = mac;
      _currentConnectedSsid = ap.ssid;
      ref.read(wifiSetupWizardProvider.notifier).setStep(1);
      setState(() => _currentStep = 1);
    } finally {
      if (mounted)
        setState(() {
          _isConnectingInApp = false;
          _connectingSsid = null;
        });
    }
  }

  Future<void> _openHomeWifiPicker() async {
    setState(() => _isScanningHomeWifi = true);

    try {
      final uniqueList = await ref
          .read(wifiSetupWizardProvider.notifier)
          .scanNearbyHomeWifi();
      if (!mounted) return;
      setState(() => _isScanningHomeWifi = false);
      await WifiPickerBottomSheet.show(
        context,
        wifiList: uniqueList,
        onWifiSelected: (ssid) {
          if (mounted)
            setState(() {
              _ssidController.text = ssid;
              _ssidError = null;
            });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isScanningHomeWifi = false);
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiScanUnavailable,
        isError: true,
      );
    }
  }

  Future<void> _checkEspConnection() async {
    setState(() {
      _isCheckingEsp = true;
    });

    try {
      final espMac = await WifiProvisioningService.pingEspQuick();
      if (!mounted) return;
      setState(() => _isCheckingEsp = false);

      if (espMac != null && espMac.isNotEmpty) {
        setState(() {
          _detectedEspMac = espMac;
        });
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.l10n.uiVerifiedHub(MaskingHelper.maskMac(espMac)),
        );
      } else {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('wifi_handshake_failed'),
          isError: true,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCheckingEsp = false);
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('wifi_handshake_failed'),
          isError: true,
        );
      }
    }
  }

  /// Bắt buộc xác thực kết nối tới Hub ESP32 trước khi cho phép chuyển sang Step 1 (Setup WiFi)
  Future<void> _proceedToStep1WithVerification() async {
    // 1. Nếu đã xác thực được kết nối với ESP32 từ trước
    if (_detectedEspMac != null && _detectedEspMac!.isNotEmpty) {
      if (mounted) {
        ref.read(wifiSetupWizardProvider.notifier).setStep(1);
        setState(() => _currentStep = 1);
      }
      return;
    }

    // 2. Nếu chưa có, chủ động thực hiện ping bắt tay với ESP32 tại 192.168.4.1
    setState(() => _isCheckingEsp = true);
    try {
      final espMac = await WifiProvisioningService.pingEspQuick();
      if (!mounted) return;
      setState(() => _isCheckingEsp = false);

      if (espMac != null && espMac.isNotEmpty) {
        ref.read(wifiSetupWizardProvider.notifier).setStep(1);
        setState(() {
          _detectedEspMac = espMac;
          _currentStep = 1;
        });
        showFloatingToast(
          context,
          context.tr('toast_success'),
          context.l10n.uiVerifiedHub(MaskingHelper.maskMac(espMac)),
        );
      } else {
        _showEspNotConnectedDialog();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isCheckingEsp = false);
        _showEspNotConnectedDialog();
      }
    }
  }

  Future<void> _showEspNotConnectedDialog() async {
    final retry = await AppSheet.show<bool>(
      context,
      (ctx) => AppSheet(
        title: context.l10n.wifi_hub_not_connected_title,
        icon: LucideIcons.wifiOff,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.wifi_hub_not_connected_desc),
            const SizedBox(height: 14),
            ZenSurface(child: Text(context.l10n.uiSetupTroubleshoot)),
            const SizedBox(height: 18),
            PrimaryButton(
              label: context.tr('btn_retry_connection'),
              icon: LucideIcons.refreshCw,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('btn_understood')),
            ),
          ],
        ),
      ),
    );
    if (mounted && retry == true) await _checkEspConnection();
  }

  void _validateAndStartPairing() {
    if (_ssidController.text.trim().isEmpty) {
      setState(() => _ssidError = context.tr('err_wifi_empty'));
      _ssidFocus.requestFocus();
      return;
    }
    if (_adminPassController.text.isEmpty) {
      setState(() => _adminError = context.tr('err_empty_admin_pass'));
      _adminFocus.requestFocus();
      return;
    }
    if (_adminPassController.text != _confirmAdminPassController.text) {
      setState(() => _confirmError = context.tr('err_pass_mismatch'));
      _confirmFocus.requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    _executePairingWorkflow();
  }

  Future<void> _executePairingWorkflow() async {
    final activeConfig =
        widget.targetHome ?? ref.read(homeConfigProvider).activeConfig;
    final defaultServer = 'e164fa85145b4a4c8e56a723ef3187e1.s1.eu.hivemq.cloud';

    await ref
        .read(wifiSetupWizardProvider.notifier)
        .executePairingWorkflow(
          wifiSsid: _ssidController.text.trim(),
          wifiPass: _passController.text.trim(),
          adminPass: _adminPassController.text,
          mqttServer: _mqttServerController.text.trim(),
          mqttUser: _mqttUserController.text.trim(),
          mqttPass: _mqttPassController.text.trim(),
          defaultServer: defaultServer,
          targetHomeId: activeConfig.userId,
        );
  }

  Widget _header(SmartConfig home) {
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    final steps = [
      l.wifi_step_prep,
      l.wifi_step_config,
      l.wifi_step_pair,
      l.wifi_step_done,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              HomeHelper.getIconData(home.homeIcon),
              size: 22,
              color: c.accentPrimary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(home.homeName, style: type.titleMedium),
                  Text(
                    l.uiSetupTarget(
                      HomeHelper.getHomeTypeLabel(home.homeType, context),
                    ),
                    style: type.bodySmall!.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(LucideIcons.lockKeyhole, size: 17, color: c.textMuted),
          ],
        ),
        const SizedBox(height: 20),
        Semantics(
          liveRegion: true,
          header: true,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(steps[_currentStep], style: type.titleLarge),
              Text(
                l.uiSetupStep('${_currentStep + 1}'),
                style: type.labelLarge!.tabular.copyWith(
                  color: c.accentPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (int i = 0; i < steps.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: i <= _currentStep ? c.accentPrimary : c.borderSubtle,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _currentNetwork() {
    final c = context.zenTokens;
    final l = context.l10n;
    final ssid = _currentConnectedSsid;
    final verified = _detectedEspMac != null && _detectedEspMac!.isNotEmpty;
    final isHub =
        ssid != null &&
        (ssid.startsWith('ZenHome_Setup_') ||
            ssid.startsWith('ESP32_') ||
            ssid.toLowerCase().contains('setup'));
    final tone = verified
        ? c.lan
        : (ssid == null || ssid.isEmpty
              ? c.warning
              : ZenTone(c.accentOnSoft, c.accentSoft));
    final label = verified
        ? l.uiVerifiedHub(MaskingHelper.maskMac(_detectedEspMac))
        : isHub
        ? l.wifi_current_esp_connected
        : l.wifi_current_status_title;
    return ZenSurface(
      color: tone.fill,
      borderColor: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SetupDetail(
            icon: verified
                ? LucideIcons.circleCheck
                : isHub
                ? LucideIcons.radioTower
                : (ssid == null || ssid.isEmpty)
                ? LucideIcons.wifiOff
                : LucideIcons.wifi,
            title: label,
            description: ssid == null || ssid.isEmpty
                ? l.wifi_current_disconnected
                : ssid,
            tone: tone,
          ),
          if (isHub && !verified) ...[
            const SizedBox(height: 8),
            Text(
              l.wifi_current_esp_desc,
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: tone.ink),
            ),
          ],
        ],
      ),
    );
  }

  Widget _prepare() {
    final c = context.zenTokens;
    final l = context.l10n;
    final busy =
        _isConnectingInApp || _preparing || _isCheckingEsp || _isScanningEsp;
    final found = _detectedEspMac != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _currentNetwork(),
        if (!found) ...[
          const SizedBox(height: 14),
          ZenSurface(
            child: Column(
              children: [
                _SetupDetail(
                  icon: LucideIcons.plug,
                  title: l.wifi_step1_title,
                  description: l.wifi_step1_desc,
                ),
                const Divider(height: 24),
                _SetupDetail(
                  icon: LucideIcons.radioTower,
                  title: l.wifi_step2_title,
                  description: l.wifi_step2_desc,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (!found)
          PrimaryButton(
            key: const ValueKey('setup-scan'),
            label: _isScanningEsp
                ? l.wifi_scanning_signal
                : l.wifi_scan_esp_btn,
            icon: LucideIcons.radar,
            isLoading: _isScanningEsp,
            onPressed: busy ? null : _scanForEspDevices,
          )
        else
          OutlinedButton.icon(
            icon: const Icon(LucideIcons.radar, size: 18),
            label: Text(l.wifi_scan_esp_btn, textAlign: TextAlign.center),
            onPressed: busy ? null : _scanForEspDevices,
          ),
        if (_isScanningEsp) ...[
          const SizedBox(height: 12),
          SkeletonLoader(label: l.wifi_scanning_signal, rows: 2),
        ] else if (_scannedEspDevices.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionHeader(
            title: l.uiNearbyHubs,
            count: _scannedEspDevices.length.toString(),
          ),
          for (final ap in _scannedEspDevices)
            ZenSurface(
              margin: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SetupDetail(
                    icon: LucideIcons.router,
                    title: ap.ssid,
                    description: _signal(context, ap),
                    tone: ap.level >= -60 ? c.lan : c.cloud,
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: _connectingSsid == ap.ssid
                        ? l.wifi_step_pair
                        : l.btn_connect,
                    isLoading: _connectingSsid == ap.ssid,
                    icon: LucideIcons.link,
                    onPressed: busy ? null : () => _showConnectToEspModal(ap),
                  ),
                ],
              ),
            ),
        ] else if (_hasScannedEsp) ...[
          const SizedBox(height: 12),
          EmptyState(
            title: l.uiNoNearbyHub,
            icon: LucideIcons.radioTower,
            message: _scanError ?? l.wifi_no_esp_found,
          ),
        ],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: busy
              ? null
              : WifiProvisioningService.openSystemWifiSettings,
          icon: const Icon(LucideIcons.settings2, size: 18),
          label: Text(
            l.wifi_open_settings_shortcut,
            textAlign: TextAlign.center,
          ),
        ),
        const Divider(height: 24),
        if (!found)
          Text(
            l.uiManualSetup,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: c.textSecondary),
          ),
        const SizedBox(height: 8),
        if (found)
          PrimaryButton(
            key: const ValueKey('verify-hub'),
            label: l.btn_continue,
            icon: LucideIcons.arrowRight,
            isLoading: _isCheckingEsp,
            onPressed: busy ? null : _proceedToStep1WithVerification,
          )
        else
          OutlinedButton.icon(
            key: const ValueKey('verify-hub'),
            onPressed: busy ? null : _proceedToStep1WithVerification,
            icon: const Icon(LucideIcons.arrowRight, size: 18),
            label: Text(
              _isCheckingEsp ? l.wifi_checking_esp : l.wifi_check_hub_continue,
              textAlign: TextAlign.center,
            ),
          ),
        TextButton(
          onPressed: busy ? null : _checkEspConnection,
          child: Text(l.wifi_check_esp_btn, textAlign: TextAlign.center),
        ),
      ],
    );
  }

  Widget _configure() {
    final l = context.l10n;
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.wifi_home_info_section),
        const SizedBox(height: 8),
        ZenField(
          label: l.wifi_ssid,
          icon: LucideIcons.wifi,
          controller: _ssidController,
          hint: l.wifi_ssid_hint,
          focusNode: _ssidFocus,
          error: _ssidError,
          onChanged: (_) {
            if (_ssidError != null) setState(() => _ssidError = null);
          },
          suffix: _isScanningHomeWifi
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  onPressed: _openHomeWifiPicker,
                  tooltip: l.wifi_scan_nearby_home_btn,
                  icon: const Icon(LucideIcons.radar, size: 21),
                ),
        ),
        const SizedBox(height: 14),
        ZenField(
          label: l.wifi_pass,
          icon: LucideIcons.lockKeyhole,
          controller: _passController,
          hint: l.wifi_pass_hint,
          obscure: _obscureWifiPass,
          onToggle: () => setState(() => _obscureWifiPass = !_obscureWifiPass),
        ),
        const SizedBox(height: 20),
        SectionHeader(title: l.wifi_admin_pass_section),
        Text(
          l.uiSetupPasswordNote,
          style: type.bodySmall!.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: 12),
        ZenField(
          label: l.uiSetupAdminPassword,
          icon: LucideIcons.shieldCheck,
          controller: _adminPassController,
          focusNode: _adminFocus,
          error: _adminError,
          obscure: _obscureAdminPass,
          onToggle: () =>
              setState(() => _obscureAdminPass = !_obscureAdminPass),
          onChanged: (_) {
            if (_adminError != null || _confirmError != null)
              setState(() {
                _adminError = null;
                _confirmError = null;
              });
          },
        ),
        const SizedBox(height: 14),
        ZenField(
          label: l.confirm_admin_pass,
          icon: LucideIcons.shieldCheck,
          controller: _confirmAdminPassController,
          focusNode: _confirmFocus,
          error: _confirmError,
          action: TextInputAction.done,
          obscure: _obscureConfirmPass,
          onToggle: () =>
              setState(() => _obscureConfirmPass = !_obscureConfirmPass),
          onChanged: (_) {
            if (_confirmError != null) setState(() => _confirmError = null);
          },
        ),
        const SizedBox(height: 18),
        ZenSurface(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                expanded: _showAdvancedMqtt,
                button: true,
                child: InkWell(
                  onTap: () =>
                      setState(() => _showAdvancedMqtt = !_showAdvancedMqtt),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.server,
                          color: c.accentPrimary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l.wifi_mqtt_adv_title,
                            style: type.titleSmall,
                          ),
                        ),
                        Icon(
                          _showAdvancedMqtt
                              ? LucideIcons.chevronUp
                              : LucideIcons.chevronDown,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_showAdvancedMqtt)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                  child: Column(
                    children: [
                      ZenField(
                        label: l.mqtt_server_address,
                        icon: LucideIcons.server,
                        controller: _mqttServerController,
                        hint: l.mqtt_server_hint,
                      ),
                      const SizedBox(height: 14),
                      ZenField(
                        label: l.mqtt_user,
                        icon: LucideIcons.user,
                        controller: _mqttUserController,
                        hint: l.mqtt_user_hint,
                      ),
                      const SizedBox(height: 14),
                      ZenField(
                        label: l.mqtt_pass,
                        icon: LucideIcons.lockKeyhole,
                        controller: _mqttPassController,
                        hint: l.mqtt_pass_hint,
                        obscure: true,
                        action: TextInputAction.done,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          key: const ValueKey('start-pairing'),
          label: l.wifi_btn_start_pairing,
          icon: LucideIcons.link,
          onPressed: _validateAndStartPairing,
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () {
            FocusScope.of(context).unfocus();
            ref.read(wifiSetupWizardProvider.notifier).setStep(0);
            setState(() => _currentStep = 0);
          },
          child: Text(l.wifi_btn_back),
        ),
      ],
    );
  }

  void _openMapping() {
    if (_routed ||
        !mounted ||
        _currentStep != 3 ||
        ModalRoute.of(context)?.isCurrent != true)
      return;
    _routed = true;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const DeviceMappingScreen()),
    );
  }

  Widget _complete() {
    final l = context.l10n;
    final c = context.zenTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmptyState(
          title: l.wifi_pairing_success_title,
          message: l.wifi_pairing_success_desc,
          icon: LucideIcons.circleCheck,
          tone: c.lan,
        ),
        const SizedBox(height: 12),
        if (_detectedEspMac != null)
          Text(
            l.uiVerifiedHub(MaskingHelper.maskMac(_detectedEspMac)),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: l.wifi_btn_device_mapping,
          icon: LucideIcons.layoutGrid,
          onPressed: _openMapping,
        ),
        TextButton(
          onPressed: () {
            _routed = true;
            Navigator.pop(context);
          },
          child: Text(l.wifi_btn_return_home),
        ),
      ],
    );
  }

  Future<void> _confirmExit() async {
    if (_leaving || _currentStep != 2) return;
    _leaving = true;
    try {
      final l = context.l10n;
      final cancel = await AppSheet.show<bool>(
        context,
        (ctx) => AppSheet(
          title: l.wifi_cancel_pairing_title,
          icon: LucideIcons.triangleAlert,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.wifi_cancel_pairing_desc),
              const SizedBox(height: 16),
              DestructiveButton(
                label: l.uiCancelPairing,
                onPressed: () => Navigator.pop(ctx, true),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.uiContinuePairing),
              ),
            ],
          ),
        ),
      );
      if (!mounted) return;
      if (_currentStep == 3) {
        _openMapping();
        return;
      }
      if (cancel == true) {
        await ref.read(wifiSetupWizardProvider.notifier).cancelSetupWorkflow();
        if (mounted) Navigator.pop(context);
      }
    } finally {
      _leaving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<WifiSetupWizardState>(wifiSetupWizardProvider, (previous, next) {
      if (!mounted) return;
      if (next.currentStep != previous?.currentStep ||
          next.detectedEspMac != previous?.detectedEspMac) {
        setState(() {
          _currentStep = next.currentStep;
          if (next.detectedEspMac != null)
            _detectedEspMac = next.detectedEspMac;
        });
      }
      if (next.currentStep == 3 && previous?.currentStep != 3) {
        Future<void>.delayed(const Duration(milliseconds: 1200), _openMapping);
      }
    });
    final home =
        widget.targetHome ?? ref.watch(homeConfigProvider).activeConfig;
    return PopScope(
      canPop: _currentStep != 2,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: context.zenTokens.canvas,
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(context.l10n.wifi_setup_title),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            key: ValueKey('setup-step-$_currentStep'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(home),
                    switch (_currentStep) {
                      1 => _configure(),
                      2 => _PairingStatus(
                        onRetry: _validateAndStartPairing,
                        onEdit: _isCheckingEsp
                            ? null
                            : _proceedToStep1WithVerification,
                      ),
                      3 => _complete(),
                      _ => _prepare(),
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Only this subtree needs the controller's once-per-second countdown.
class _PairingStatus extends ConsumerWidget {
  const _PairingStatus({required this.onRetry, required this.onEdit});
  final VoidCallback onRetry;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(wifiSetupWizardProvider);
    final l = context.l10n;
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final p = status.pairingProgress;
    if (status.pairingFailed) {
      final error = status.pairingErrorMessage;
      final reason = error.contains('192.168.4.1')
          ? l.wifi_wizard_not_found
          : error.contains('từ chối')
          ? l.wifi_wizard_rejected
          : error.contains('3 phút')
          ? l.wifi_pairing_timeout_3min
          : l.uiPairFailed;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorState(
            title: l.wifi_pairing_failed_title,
            message: reason,
            retryLabel: l.wifi_btn_retry,
            onRetry: onRetry,
          ),
          TextButton(
            onPressed: onEdit,
            child: Text(
              l.wifi_btn_change_wifi_pass,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      );
    }
    final labels = [
      l.wifi_wizard_checking,
      l.wifi_wizard_handshaking,
      l.wifi_wizard_sending_cfg,
      l.wifi_wizard_waiting_cloud,
      l.wifi_wizard_signal_ack,
    ];
    final stage = p >= .9
        ? 4
        : p >= .65
        ? 3
        : p >= .5
        ? 2
        : p >= .25
        ? 1
        : 0;
    final seconds = status.remainingTimeoutSeconds.clamp(0, 180);
    final clock =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return ZenSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(labels[stage], style: type.titleMedium),
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: p.clamp(0, 1),
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: c.accentSoft,
          ),
          const SizedBox(height: 18),
          for (int i = 0; i < labels.length; i++)
            _ProgressRow(label: labels[i], done: i < stage, active: i == stage),
          if (p >= .65) ...[
            const Divider(height: 26),
            Text(
              l.uiTimeRemaining(clock),
              style: type.bodyMedium!.tabular.copyWith(color: c.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.label,
    required this.done,
    required this.active,
    this.failed = false,
  });
  final String label;
  final bool done, active, failed;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final color = failed
        ? c.danger.ink
        : done
        ? c.lan.ink
        : active
        ? c.accentPrimary
        : c.textMuted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            failed
                ? LucideIcons.circleAlert
                : done
                ? LucideIcons.circleCheck
                : active
                ? LucideIcons.circleDot
                : LucideIcons.circle,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                color: color,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupDetail extends StatelessWidget {
  const _SetupDetail({
    required this.icon,
    required this.title,
    required this.description,
    this.tone,
  });
  final IconData icon;
  final String title, description;
  final ZenTone? tone;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: tone?.ink ?? c.accentPrimary, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: type.titleSmall!.copyWith(
                  color: tone?.ink ?? c.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: type.bodySmall!.copyWith(
                  color: tone?.ink ?? c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String _signal(BuildContext context, WiFiAccessPoint ap) {
  final l = context.l10n;
  final quality = ap.level >= -60
      ? l.uiSignalStrong
      : ap.level >= -75
      ? l.uiSignalGood
      : l.uiSignalWeak;
  return '$quality · ${ap.level} dBm';
}

class _PairingCodeSheet extends StatefulWidget {
  const _PairingCodeSheet({required this.ap});
  final WiFiAccessPoint ap;
  @override
  State<_PairingCodeSheet> createState() => _PairingCodeSheetState();
}

class _PairingCodeSheetState extends State<_PairingCodeSheet> {
  final code = TextEditingController();
  bool obscure = true;
  String? error;
  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  void _submit() {
    final password = code.text.trim();
    if (password.isEmpty) {
      setState(() => error = context.l10n.err_empty_field);
      return;
    }
    Navigator.pop(context, password);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppSheet(
      title: widget.ap.ssid,
      icon: LucideIcons.radioTower,
      subtitle: _signal(context, widget.ap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.wifi_connect_esp_subtitle),
          const SizedBox(height: 14),
          ZenField(
            label: l.wifi_esp_pass_label,
            controller: code,
            icon: LucideIcons.lockKeyhole,
            obscure: obscure,
            error: error,
            action: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
            onToggle: () => setState(() => obscure = !obscure),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: l.wifi_btn_connect_now,
            icon: LucideIcons.link,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _ConnectionSteps extends StatefulWidget {
  const _ConnectionSteps({required this.ap, required this.password});
  final WiFiAccessPoint ap;
  final String password;
  @override
  State<_ConnectionSteps> createState() => _ConnectionStepsState();
}

class _ConnectionStepsState extends State<_ConnectionSteps> {
  EspConnectStep step = EspConnectStep.requestingWifi;
  int attempt = 1, limit = 6;
  String? detected;
  bool working = false;
  int lastStage = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _connect();
    });
  }

  Future<void> _connect() async {
    if (working) return;
    working = true;
    setState(() {
      step = EspConnectStep.requestingWifi;
      attempt = 1;
      detected = null;
    });
    try {
      await WifiProvisioningService.connectToEspWithProgress(
        ssid: widget.ap.ssid,
        bssid: widget.ap.bssid,
        password: widget.password,
        onProgress: (next, {attempt, maxAttempts, mac, error}) {
          if (!mounted) return;
          setState(() {
            if (next != EspConnectStep.failed) lastStage = next.index;
            step = next;
            if (attempt != null) this.attempt = attempt;
            if (maxAttempts != null) limit = maxAttempts;
            if (mac != null) detected = mac;
          });
          if (next == EspConnectStep.success) {
            final id =
                mac ?? widget.ap.ssid.replaceFirst('ZenHome_Setup_', 'ESP_');
            Future<void>.delayed(const Duration(milliseconds: 1400), () {
              if (mounted && Navigator.canPop(context))
                Navigator.pop(context, id);
            });
          }
        },
      );
    } finally {
      working = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final failed = step == EspConnectStep.failed;
    final success = step == EspConnectStep.success;
    final labels = [
      l.uiRequestWifi(widget.ap.ssid),
      l.wifi_progress_step2_route,
      l.uiHandshakeRetry('$attempt', '$limit'),
    ];
    final stage = switch (step) {
      EspConnectStep.requestingWifi => 0,
      EspConnectStep.routingInterface => 1,
      EspConnectStep.handshaking => 2,
      EspConnectStep.success => 3,
      EspConnectStep.failed => lastStage,
    };
    return PopScope(
      canPop: failed,
      child: AppSheet(
        title: l.wifi_progress_modal_title,
        subtitle: _signal(context, widget.ap),
        icon: LucideIcons.router,
        showCloseButton: failed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < labels.length; i++)
              _ProgressRow(
                label: labels[i],
                active: !failed && i == stage,
                done: i < stage,
                failed: failed && i == stage,
              ),
            const SizedBox(height: 16),
            if (success)
              EmptyState(
                title: l.wifi_progress_step4_success,
                icon: LucideIcons.circleCheck,
                tone: context.zenTokens.lan,
                message: detected == null
                    ? null
                    : l.uiVerifiedHub(MaskingHelper.maskMac(detected)),
              )
            else if (failed) ...[
              ErrorState(
                title: l.wifi_progress_step4_failed,
                message: l.wifi_progress_failed_reason,
                retryLabel: l.wifi_btn_retry_connect,
                onRetry: _connect,
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  WifiProvisioningService.openSystemWifiSettings();
                },
                child: Text(
                  l.wifi_open_settings_shortcut,
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.btn_cancel),
              ),
            ] else
              LinearProgressIndicator(
                value: MediaQuery.disableAnimationsOf(context)
                    ? (stage + 1) / 4
                    : null,
                borderRadius: BorderRadius.circular(5),
              ),
          ],
        ),
      ),
    );
  }
}
