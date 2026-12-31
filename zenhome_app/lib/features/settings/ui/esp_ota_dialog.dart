import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/services/backend_http.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/masking_helper.dart';
import 'package:zenhome_app/core/utils/reauth_helper.dart';
import 'package:zenhome_app/core/widgets/admin_password_dialog.dart';
import 'package:zenhome_app/core/widgets/loading_overlay.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/widgets/zenhome_luxury_dialog.dart';

/// Hộp thoại thực thi Nâng cấp Firmware ESP32 qua OTA với quy trình xác thực đa lớp (Multi-layer Authenticated OTA)
class EspOtaDialog {
  /// Bắt đầu quy trình kiểm tra và nâng cấp Firmware ESP32
  static Future<void> startOtaProcess(
    BuildContext context,
    WidgetRef ref,
    SmartConfig activeConfig,
  ) async {
    final l = context.l10n;

    // -------------------------------------------------------------
    // BƯỚC 1: KIỂM TRA PHÂN QUYỀN (Role RBAC)
    // -------------------------------------------------------------
    if (activeConfig.role != 'owner') {
      showZenHomeWarningDialog(
        context,
        title: l.ota_denied_title,
        message: l.ota_owner_only_desc,
      );
      return;
    }

    // -------------------------------------------------------------
    // BƯỚC 2: KIỂM TRA LIÊN KẾT VÀ TRẠNG THÁI TRỰC TUYẾN CỦA HUB
    // -------------------------------------------------------------
    final isLinked =
        activeConfig.macAddress.isNotEmpty &&
        activeConfig.macAddress != 'unknown_mac' &&
        activeConfig.macAddress != 'unknown';

    if (!isLinked) {
      showZenHomeWarningDialog(
        context,
        title: l.hub_unlinked_short,
        message: l.uiWelcomeHub,
      );
      return;
    }

    final mqttRepo = ref.read(mqttRepositoryProvider);
    final isEspOnline = mqttRepo.isEspOnline;
    if (!isEspOnline) {
      showZenHomeErrorDialog(
        context,
        title: l.hub_reconfig_offline,
        message: l.ota_offline_desc,
        details: {
          l.detail_mac_label: MaskingHelper.maskMac(activeConfig.macAddress),
          l.uiHubState: l.offline,
          l.uiRequiredStep: l.ota_require_online,
        },
      );
      return;
    }

    // -------------------------------------------------------------
    // BƯỚC 3: XÁC THỰC DANH TÍNH CHỦ NHÀ (Biometric / Password Gate)
    // -------------------------------------------------------------
    final authenticated = await ReauthHelper.reauthenticate(
      context,
      reason: l.reason_ota_hub,
    );
    if (!authenticated) {
      if (context.mounted) {
        showZenHomeWarningDialog(
          context,
          title: l.uiOtaStopped,
          message: l.uiOtaVerify,
        );
      }
      return;
    }

    // -------------------------------------------------------------
    // BƯỚC 4: XÁC THỰC MẬT KHẨU QUẢN TRỊ HUB (Admin Password Gate)
    // -------------------------------------------------------------
    if (!context.mounted) return;
    final isAdminPassValid = await showAdminPasswordDialog(
      context,
      currentAdminPassword: activeConfig.adminPass,
      title: l.admin_pass_hub_title,
      description: l.admin_pass_ota_desc,
    );
    if (!isAdminPassValid) {
      if (context.mounted) {
        showZenHomeWarningDialog(
          context,
          title: l.uiOtaStopped,
          message: l.uiOtaPassword,
        );
      }
      return;
    }

    // -------------------------------------------------------------
    // BƯỚC 5: TRUY VẤN THÔNG TIN FIRMWARE MỚI TỪ CLOUD HOẶC MÁY CHỦ
    // -------------------------------------------------------------
    if (!context.mounted) return;
    LoadingOverlay.show(context);

    String? serverBaseUrl = await AppUpdateService.getLiveServerBaseUrl();
    serverBaseUrl ??= AppUpdateService.fallbackServerUrl;

    Map<String, dynamic>? firmwareInfo;
    // 1. Ưu tiên kiểm tra trực tiếp từ Firestore (system_config/esp32_firmware)
    try {
      final doc = await FirebaseFirestore.instance
          .collection('system_config')
          .doc('esp32_firmware')
          .get()
          .timeout(const Duration(seconds: 4));
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        if (data['exists'] == true ||
            (data['directUrl'] != null &&
                data['directUrl'].toString().isNotEmpty)) {
          firmwareInfo = data;
          debugPrint(
            '[OTA] ☁️ Đã tải cấu hình firmware từ Firestore: v${data['version']}',
          );
        }
      }
    } catch (e) {
      debugPrint('[OTA] Lỗi tải firmware từ Firestore: $e');
    }

    // 2. Dự phòng: Kiểm tra qua REST API Web Server
    if (firmwareInfo == null) {
      try {
        final infoUrl = Uri.parse('$serverBaseUrl/api/v1/hub/ota/info');
        final res = await backendHttp
            .get(infoUrl)
            .timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body);
          if (body['success'] == true && body['data'] != null) {
            firmwareInfo = body['data'] as Map<String, dynamic>;
          }
        }
      } catch (e) {
        debugPrint('[OTA] Lỗi tải thông tin firmware từ Web Server: $e');
      }
    }

    // 3. Dự phòng toàn cầu: Fallback GitHub Releases CDN nếu server local offline
    if (firmwareInfo == null) {
      firmwareInfo = {
        'version': '2.5.5',
        'buildNumber': 199,
        'directUrl':
            'https://github.com/dtt09/ma_nguon_ZenHome/releases/latest/download/firmware.bin',
        'exists': true,
        'fileSizeBytes': 1373757,
        'sha256': '',
      };
    }
    LoadingOverlay.hide();

    if (!context.mounted) return;

    if (firmwareInfo['exists'] != true) {
      showZenHomeWarningDialog(
        context,
        title: l.ota_no_update_title,
        message: l.ota_no_update_desc,
        details: {
          l.ota_server_label: serverBaseUrl,
          l.uiHubState: l.ota_binary_not_found,
        },
      );
      return;
    }

    final version = firmwareInfo['version']?.toString() ?? '2.5.7';
    final targetBuild = (firmwareInfo['buildNumber'] as num?)?.toInt() ?? 201;

    // -------------------------------------------------------------
    // BƯỚC 5.5: KIỂM TRA PHIÊN BẢN HIỆN TẠI CỦA HUB ESP32
    // -------------------------------------------------------------
    String? currentVersion = mqttRepo.currentFirmwareVersion;
    int? currentBuild = mqttRepo.currentFirmwareBuild;

    if (currentVersion == null || currentVersion.isEmpty) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(activeConfig.userId)
            .get()
            .timeout(const Duration(seconds: 3));
        if (userDoc.exists && userDoc.data() != null) {
          currentVersion = userDoc.data()!['firmwareVersion']?.toString();
          currentBuild = (userDoc.data()!['firmwareBuild'] as num?)?.toInt();
        }
      } catch (_) {}
    }

    // So sánh xem Hub ESP32 đã ở phiên bản mới nhất hay chưa
    bool isAlreadyLatest = false;
    if (currentVersion != null && currentVersion.isNotEmpty) {
      final hasNewer = _isNewerVersion(
        version,
        targetBuild,
        currentVersion,
        currentBuild ?? 0,
      );
      isAlreadyLatest = !hasNewer;
    }

    if (!context.mounted) return;
    if (isAlreadyLatest) {
      final shouldForceReinstall = await AppSheet.show<bool>(
        context,
        (ctx) => AppSheet(
          title: l.ota_up_to_date_title,
          icon: LucideIcons.circleCheck,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.ota_up_to_date_desc),
              const SizedBox(height: 14),
              _meta(
                ctx,
                l.ota_hub_version_label,
                'v$currentVersion${currentBuild != null && currentBuild > 0 ? " · ${l.uiBuildValue('$currentBuild')}" : ""}',
              ),
              _meta(
                ctx,
                l.ota_latest_server_label,
                'v$version · ${l.uiBuildValue('$targetBuild')}',
              ),
              const SizedBox(height: 12),
              AdminWarningBanner(
                title: l.ota_btn_reflash,
                message: l.ota_reflash_hint,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: l.btn_done,
                onPressed: () => Navigator.pop(ctx, false),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(LucideIcons.refreshCw, size: 18),
                label: Text(l.ota_btn_reflash, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      );
      if (shouldForceReinstall != true || !context.mounted) return;
    }
    final fileSizeBytes = firmwareInfo['fileSizeBytes'] is int
        ? firmwareInfo['fileSizeBytes'] as int
        : 0;
    final fileSizeMb = (fileSizeBytes / (1024 * 1024)).toStringAsFixed(2);
    final sha256 = firmwareInfo['sha256']?.toString() ?? '';
    final signature = firmwareInfo['sig']?.toString() ?? '';
    final confirm = await AppSheet.show<bool>(
      context,
      (ctx) => AppSheet(
        title: l.hub_ota_title,
        icon: LucideIcons.cpu,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _meta(
              ctx,
              l.ota_new_version_label,
              'v$version · ${l.uiBuildValue('$targetBuild')}',
            ),
            if (fileSizeBytes > 0)
              _meta(ctx, l.ota_size_label, '$fileSizeMb MB'),
            _meta(
              ctx,
              l.ota_target_label,
              MaskingHelper.maskMac(activeConfig.macAddress),
            ),
            _meta(
              ctx,
              l.uiOtaSignature,
              signature.isEmpty ? l.uiOtaNoSignature : l.uiOtaHasSignature,
            ),
            const SizedBox(height: 14),
            AdminWarningBanner(title: l.warning, message: l.ota_flash_caution),
            const SizedBox(height: 16),
            PrimaryButton(
              label: isAlreadyLatest ? l.ota_btn_reflash : l.btn_start_upgrade,
              icon: LucideIcons.download,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.btn_cancel),
            ),
          ],
        ),
      ),
    );
    if (confirm != true || !context.mounted) return;

    // -------------------------------------------------------------
    // BƯỚC 7: KÍCH HOẠT VÀ LẮNG NGHE TIẾN TRÌNH NẠP FLASH THỜI GIAN THỰC
    // -------------------------------------------------------------
    final directFwUrl = firmwareInfo['directUrl']?.toString().isNotEmpty == true
        ? firmwareInfo['directUrl'].toString()
        : '$serverBaseUrl/public/firmware/esp32/firmware.bin';

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: l.hub_ota_updating,
      barrierColor: context.zenTokens.scrim,
      transitionDuration: ZenMotion.of(context, ZenMotion.normal),
      pageBuilder: (ctx, anim1, anim2) {
        return SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Material(
                color: Colors.transparent,
                child: _EspOtaProgressDialog(
                  activeConfig: activeConfig,
                  serverBaseUrl: serverBaseUrl!,
                  version: version,
                  expectedSha256: sha256,
                  signature: signature,
                  directUrl: directFwUrl,
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  static bool _isNewerVersion(
    String targetVer,
    int targetBuild,
    String currentVer,
    int currentBuild,
  ) {
    if (targetBuild > 0 && currentBuild > 0) {
      return targetBuild > currentBuild;
    }
    List<int> parseParts(String v) {
      final clean = v.replaceAll(RegExp(r'[^0-9.]'), '');
      return clean.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    }

    final tParts = parseParts(targetVer);
    final cParts = parseParts(currentVer);
    for (int i = 0; i < tParts.length && i < cParts.length; i++) {
      if (tParts[i] > cParts[i]) return true;
      if (tParts[i] < cParts[i]) return false;
    }
    return tParts.length > cParts.length;
  }

  static Widget _meta(BuildContext context, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Wrap(
          spacing: 12,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(value, style: Theme.of(context).textTheme.titleSmall!.tabular),
          ],
        ),
      );
}

class _EspOtaProgressDialog extends ConsumerStatefulWidget {
  final SmartConfig activeConfig;
  final String serverBaseUrl;
  final String version;
  final String expectedSha256;
  final String signature;
  final String directUrl;

  const _EspOtaProgressDialog({
    required this.activeConfig,
    required this.serverBaseUrl,
    required this.version,
    required this.expectedSha256,
    this.signature = '',
    required this.directUrl,
  });

  @override
  ConsumerState<_EspOtaProgressDialog> createState() =>
      _EspOtaProgressDialogState();
}

class _EspOtaProgressDialogState extends ConsumerState<_EspOtaProgressDialog> {
  int _progress = 0;
  // Internal fallback timing also gates retries. Only paint progress reported by the Hub.
  int? _reported;
  bool _backOnline = false;
  bool _serverAccepted = false;
  bool _timedOut = false;
  bool _isFinished = false;
  bool _isSuccess = false;
  String? _errorMessage;
  final DateTime _startTime = DateTime.now();

  StreamSubscription? _progressSub;
  StreamSubscription? _resultSub;
  StreamSubscription? _onlineSub;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    _startOtaExecution();
  }

  void _startOtaExecution() async {
    final mqttRepo = ref.read(mqttRepositoryProvider);

    // Lắng nghe tiến trình phần trăm nạp Flash từ ESP32
    _progressSub = mqttRepo.otaProgressStream.listen((data) {
      if (!mounted || _isFinished) return;
      if (data.containsKey('progress')) {
        final p = (data['progress'] as num).toInt();
        setState(() {
          _progress = p.clamp(0, 100);
          _reported = _progress;
        });
      }
    });

    // Lắng nghe kết quả kết thúc
    _resultSub = mqttRepo.otaResultStream.listen((data) {
      if (!mounted || _isFinished) return;
      final status = data['status']?.toString().toLowerCase();
      final msg = data['message']?.toString() ?? '';

      _timeoutTimer?.cancel();
      setState(() {
        if (status == 'success') {
          _isFinished = true;
          _isSuccess = true;
          _progress = 100;
          _reported = 100;
          mqttRepo.currentFirmwareVersion = widget.version;
          mqttRepo.currentFirmwareBuild = 201;
          try {
            FirebaseFirestore.instance
                .collection('users')
                .doc(widget.activeConfig.userId)
                .set({
                  'firmwareVersion': widget.version,
                  'firmwareBuild': 201,
                  'lastFirmwareUpdate': DateTime.now().toIso8601String(),
                }, SetOptions(merge: true));
          } catch (_) {}
        } else {
          // Bảo vệ chống lỗi giả từ lệnh gửi kép (nếu thiết bị đang nạp thực tế >= 10% thì bỏ qua lỗi phân bổ flash trùng)
          if (_progress >= 10 &&
              (msg.contains('phân bổ') || msg.contains('Flash'))) {
            debugPrint(
              '[OTA] ⚠️ Bỏ qua phản hồi lỗi trùng từ broker do tiến trình nạp chính vẫn đang chạy.',
            );
            return;
          }
          _isFinished = true;
          _isSuccess = false;
          _errorMessage = msg.isNotEmpty ? msg : null;
        }
      });
    });

    // Keep the original timeout and fallback thresholds without repainting estimated values.
    Timer.periodic(const Duration(milliseconds: 700), (timer) {
      if (!mounted || _isFinished) {
        timer.cancel();
        return;
      }
      if (_progress < 85) _progress = (_progress + 3).clamp(0, 85);
    });

    // Dual-detection: Nếu ESP32 khởi động lại và online trở lại sau quá trình nạp
    _onlineSub = mqttRepo.espOnlineStream.listen((isOnline) {
      if (!mounted || _isFinished) return;
      final elapsedSec = DateTime.now().difference(_startTime).inSeconds;
      if (isOnline && (_progress >= 60 || elapsedSec >= 12)) {
        _timeoutTimer?.cancel();
        setState(() {
          _isFinished = true;
          _isSuccess = true;
          _progress = 100;
          _backOnline = true;
          mqttRepo.currentFirmwareVersion = widget.version;
          mqttRepo.currentFirmwareBuild = 201;
          try {
            FirebaseFirestore.instance
                .collection('users')
                .doc(widget.activeConfig.userId)
                .set({
                  'firmwareVersion': widget.version,
                  'firmwareBuild': 201,
                  'lastFirmwareUpdate': DateTime.now().toIso8601String(),
                }, SetOptions(merge: true));
          } catch (_) {}
        });
      }
    });

    // Thiết lập timeout 90s phòng trường hợp Hub mất nguồn giữa chừng
    _timeoutTimer = Timer(const Duration(seconds: 90), () {
      if (mounted && !_isFinished) {
        setState(() {
          _isFinished = true;
          _isSuccess = false;
          _timedOut = true;
        });
      }
    });

    // -----------------------------------------------------------------
    // PHÁT LỆNH OTA CHUẨN XÁC TỚI HUB ESP32
    // -----------------------------------------------------------------
    final cleanMac = widget.activeConfig.macAddress
        .replaceAll(':', '')
        .replaceAll('-', '')
        .toUpperCase();
    final formattedMac = widget.activeConfig.macAddress;
    final otaPayload = jsonEncode({
      'action': 'ota_update',
      'url': widget.directUrl,
      'version': widget.version,
      'sha256': widget.expectedSha256,
      if (widget.signature.isNotEmpty) 'sig': widget.signature,
      'server_authorized': true,
      'timestamp': DateTime.now().toIso8601String(),
    });

    // 1. Phóng lệnh OTA chuẩn xác qua MQTT tới Hub ESP32
    try {
      final mqttPrefix = widget.activeConfig.mqttPrefix.isNotEmpty
          ? widget.activeConfig.mqttPrefix
          : '${widget.activeConfig.userId}/$formattedMac';

      mqttRepo.publishCmd('$mqttPrefix/system/ota_update', otaPayload);
      final cleanPrefix = '${widget.activeConfig.userId}/$cleanMac';
      if (cleanPrefix != mqttPrefix) {
        mqttRepo.publishCmd('$cleanPrefix/system/ota_update', otaPayload);
      }
      debugPrint(
        '[OTA] 📡 Đã phát lệnh OTA trực tiếp tới Hub qua MQTT topic: $mqttPrefix/system/ota_update',
      );
    } catch (e) {
      debugPrint('[OTA] ⚠️ Không thể phát lệnh qua MQTT App: $e');
    }

    // 2. Dự phòng qua Web Server Backend API nếu sau 3 giây Hub chưa phản hồi tiến trình nạp
    Timer(const Duration(seconds: 3), () async {
      if (!mounted || _isFinished || _progress > 0) return;
      try {
        final user = FirebaseAuth.instance.currentUser;
        final token = await user?.getIdToken();

        if (!AppUpdateService.isSecureUrl(widget.serverBaseUrl) ||
            token == null)
          return;
        final triggerUrl = Uri.parse(
          '${widget.serverBaseUrl}/api/v1/hub/ota/trigger',
        );
        final res = await backendHttp
            .post(
              triggerUrl,
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({
                'userId': widget.activeConfig.userId,
                'macAddress': widget.activeConfig.macAddress,
                'version': widget.version,
              }),
            )
            .timeout(const Duration(seconds: 10));

        if (res.statusCode == 200) {
          if (mounted && !_isFinished && _progress == 0) {
            setState(() {
              _serverAccepted = true;
            });
          }
        }
      } catch (e) {
        debugPrint('[OTA] Server HTTP trigger error: $e');
      }
    });
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    _resultSub?.cancel();
    _onlineSub?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    final tone = !_isFinished
        ? c.cloud
        : _isSuccess
        ? c.lan
        : c.danger;
    final title = !_isFinished
        ? l.ota_status_flashing_title
        : !_isSuccess
        ? l.ota_status_failed_title
        : _backOnline
        ? l.uiHubBackOnline
        : l.ota_status_success_title;
    final reported = _reported;
    final note = _isFinished
        ? (_isSuccess
              ? (_backOnline ? l.ota_flash_back_online : l.ota_flash_rebooting)
              : (_timedOut
                    ? l.ota_timeout_90s
                    : _errorMessage ?? l.ota_flash_error))
        : (reported == null
              ? (_serverAccepted ? l.ota_server_accepted : l.ota_sending_cmd)
              : l.ota_flashing_progress('$reported'));
    return PopScope(
      canPop: _isFinished,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: SingleChildScrollView(
          child: ZenSurface(
            color: c.elevated,
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusBadge(
                    tone: tone,
                    label: 'Hub · v${widget.version}',
                    icon: LucideIcons.cpu,
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(title, style: type.titleLarge),
                ),
                const SizedBox(height: 10),
                Text(note, style: type.bodyMedium!.tabular),
                if (!_isFinished) ...[
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    borderRadius: BorderRadius.circular(8),
                    minHeight: 7,
                    backgroundColor: c.subtle,
                    color: c.accentPrimary,
                    value: reported == null ? null : reported / 100,
                  ),
                  const SizedBox(height: 16),
                  AdminWarningBanner(
                    title: l.warning,
                    message: l.ota_keep_power_wifi,
                  ),
                ] else ...[
                  const SizedBox(height: 18),
                  PrimaryButton(
                    label: l.btn_close,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
