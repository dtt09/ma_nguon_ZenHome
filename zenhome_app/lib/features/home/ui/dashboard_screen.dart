import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/member_device_service.dart';
import 'package:zenhome_app/features/notifications/logic/notification_provider.dart';
import 'dart:async';
import 'dart:convert'; 
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/features/auth/logic/auth_provider.dart';
import 'package:zenhome_app/core/utils/helpers.dart'; 
import 'package:zenhome_app/features/home/ui/device_card.dart';
import 'package:zenhome_app/features/home/ui/components/adaptive_home_header.dart';
import 'package:zenhome_app/features/home/ui/weather_card.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/notifications/ui/notification_history_screen.dart';
import 'package:zenhome_app/features/auth/ui/profile_screen.dart';
import 'package:zenhome_app/core/widgets/user_avatar.dart';
import 'package:zenhome_app/features/home/ui/room_tab.dart';
import 'package:zenhome_app/features/notifications/ui/notification_badge.dart';
import 'package:zenhome_app/features/home/ui/scene_section.dart';
import 'package:zenhome_app/features/home/ui/scenes_screen.dart';
import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

/// SEC-FIX [Phase P3]: Model lưu trữ thông tin cảnh báo dị thường phần cứng ESP32
class AnomalyAlert {
  final int pin;
  final String deviceName;
  final String message;
  final DateTime lockedUntil;
  final String type;

  const AnomalyAlert({
    required this.pin,
    required this.deviceName,
    required this.message,
    required this.lockedUntil,
    required this.type,
  });

  int get remainingSeconds {
    final diff = lockedUntil.difference(DateTime.now()).inSeconds;
    return diff > 0 ? diff : 0;
  }
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;

  String _selectedRoomCode = '';
  final List<StreamSubscription> _subscriptions = [];
  final List<Timer> _timers = [];
  final Set<String> _pendingMemberCommands = {};
  bool _readingMemberStates = false;

  Future<void> _refreshMemberStates() async {
    final home = ref.read(homeConfigProvider).activeConfig;
    if (_readingMemberStates || home.userId == 'guest' || home.isDisabled) return;
    _readingMemberStates = true;
    try {
      final states = await MemberDeviceService.confirmedStates(home.userId);
      if (!mounted || ref.read(homeConfigProvider).activeConfig.userId != home.userId) return;
      ref.read(globalDeviceStatesProvider.notifier).updateStates(states);
    } catch (_) {
      // Keep last confirmed states while the API is unavailable.
    } finally {
      _readingMemberStates = false;
    }
  }

  // SEC-FIX [Phase P3]: Quản lý danh sách các chân rơ-le đang bị khóa an toàn (30s)
  final Map<int, AnomalyAlert> _activeAnomalies = {};
  final Map<int, Timer> _anomalyTimers = {};

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (var sub in _subscriptions) {
      sub.cancel();
    }
    for (var timer in _timers) {
      timer.cancel();
    }
    for (var timer in _anomalyTimers.values) {
      timer.cancel();
    }
    _anomalyTimers.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // SEC-FIX [ZH-MED-18]: Khi app từ background quay lại foreground, chủ động kiểm tra socket MQTT và refresh nếu đứt ngầm
      final mqttState = ref.read(mqttConnectionStateProvider);
      if (mqttState != 2) {
        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        final mqttRepo = ref.read(mqttRepositoryProvider);
        mqttRepo.disconnect();
        mqttRepo.connect(
          userId: activeConfig.userId,
          mqttServer: activeConfig.mqttServer,
          mqttPrefix: activeConfig.mqttPrefix,
          dynamicTopics: getDynamicDeviceTopicsList(activeConfig),
          mqttUser: activeConfig.mqttUser,
          mqttPass: activeConfig.mqttPass,
        );
      }
      ref.read(localNetworkServiceProvider).checkConnectivity();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timers.add(Timer.periodic(const Duration(seconds: 10), (_) => _refreshMemberStates()));
    _refreshMemberStates();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    List<String> availableRooms = activeConfig.devices.map((e) => e.room).toSet().toList();
    if (availableRooms.isNotEmpty) {
      _selectedRoomCode = availableRooms.first; 
    }
    // Khởi chạy giám sát mạng cục bộ (Local LAN) và kích hoạt cầu nối đồng bộ kèm phân quyền
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _subscribeToAnomalyAlerts();
      ref.read(localSyncBridgeProvider);
      ref.read(localNetworkServiceProvider).startMonitoring(
        targetMac: activeConfig.macAddress,
        adminPass: activeConfig.adminPass,
        userId: activeConfig.userId,
        role: activeConfig.role,
        isDisabled: activeConfig.isDisabled,
        allowedDevices: activeConfig.allowedDevices,
      );
    });
  }

  /// SEC-FIX [Phase P3]: Đăng ký lắng nghe cảnh báo dị thường phần cứng từ ESP32 qua topic system/anomaly
  void _subscribeToAnomalyAlerts() {
    final sub = ref.read(mqttRepositoryProvider).anomalyStream.listen(
      (event) {
        if (!mounted) return;
        try {
          _handleHardwareAnomaly(event);
        } catch (e, st) {
          debugPrint('[ANOMALY] ⚠️ Lỗi xử lý cảnh báo dị thường: $e\n$st');
        }
      },
      onError: (err) {
        debugPrint('[ANOMALY] ⚠️ Lỗi luồng anomaly stream: $err');
      },
    );
    _subscriptions.add(sub);
  }

  /// SEC-FIX [Phase P3]: Xử lý sự kiện Anomaly (RELAY_CHATTERING_ANOMALY / Overcurrent)
  void _handleHardwareAnomaly(Map<String, dynamic> event) {
    final type = event['type']?.toString() ?? 'RELAY_CHATTERING_ANOMALY';
    final rawPin = event['pin'];
    final int? pin = (rawPin is num) ? rawPin.toInt() : int.tryParse(rawPin?.toString() ?? '');
    final action = event['action']?.toString() ?? 'LOCKED_OFF';
    debugPrint('[ANOMALY] Nhận cảnh báo phần cứng pin: $pin, action: $action, type: $type');

    if (pin == null) return;

    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    DeviceConfig? matchedDevice;
    try {
      matchedDevice = activeConfig.devices.firstWhere((d) => d.pin == pin);
    } catch (_) {}

    // 1. Ngắt trạng thái thiết bị trên UI ngay lập tức
    if (matchedDevice != null) {
      ref.read(globalDeviceStatesProvider.notifier).updateState(matchedDevice.id, false);
      ref.read(pendingDeviceOperationsProvider.notifier).setPending(matchedDevice.id, false);
    }

    final devDisplayName = matchedDevice?.name ?? 'GPIO $pin';
    final lockedUntil = DateTime.now().add(const Duration(seconds: 30));
    final alert = AnomalyAlert(
      pin: pin,
      deviceName: devDisplayName,
      message: '⚠️ Cảnh báo an toàn: Rơ-le số $pin ($devDisplayName) bị ngắt khẩn cấp do phát hiện đóng/ngắt bất thường (Chattering/Chập tải). Đã khóa an toàn trong 30 giây.',
      lockedUntil: lockedUntil,
      type: type,
    );

    // Phản hồi xúc giác cảnh báo rung mạnh
    HapticFeedback.heavyImpact();

    // Hủy timer cũ nếu có
    _anomalyTimers[pin]?.cancel();

    setState(() {
      _activeAnomalies[pin] = alert;
    });

    // 2. Thiết lập bộ đếm 30s tự động mở khóa bảo vệ an toàn
    final timer = Timer(const Duration(seconds: 30), () {
      if (mounted) {
        setState(() {
          _activeAnomalies.remove(pin);
          _anomalyTimers.remove(pin);
        });
        showFloatingToast(
          context,
          'Mở Khóa An Toàn',
          'Rơ-le số $pin ($devDisplayName) đã hết thời gian khóa 30s và sẵn sàng hoạt động.',
        );
      }
    });
    _anomalyTimers[pin] = timer;
    _timers.add(timer);
  }

  String _getGreetingPrefix() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return context.tr('greeting_morning');
    } else if (hour >= 12 && hour < 18) {
      return context.tr('greeting_afternoon');
    } else {
      return context.tr('greeting_evening');
    }
  }

  String _getUserName() {
    final user = FirebaseAuth.instance.currentUser;
    return user?.displayName ?? (user?.email?.split('@')[0] ?? 'User');
  }

  Future<void> _onRefresh() async {
    // SEC-FIX [Phase P3]: Bọc toàn bộ luồng refresh trong try-catch chống sập luồng mạng UI
    try {
      // 1. Đồng bộ trực tiếp 100% dữ liệu tài khoản, thiết bị từ Cloud Firestore
      await ref.read(homeConfigProvider).syncFromFirestore();

      // 2. Tái kết nối MQTT với danh sách topic thiết bị mới nhất
      final activeConfig = ref.read(homeConfigProvider).activeConfig;
      ref.read(mqttRepositoryProvider).disconnect();
      await Future.delayed(const Duration(milliseconds: 300));
      ref.read(mqttRepositoryProvider).connect(
        userId: activeConfig.userId,
        mqttServer: activeConfig.mqttServer,
        mqttPrefix: activeConfig.mqttPrefix,
        dynamicTopics: getDynamicDeviceTopicsList(activeConfig),
        mqttUser: activeConfig.mqttUser,
        mqttPass: activeConfig.mqttPass,
      );

      // 3. Kiểm tra lại kết nối mạng cục bộ LAN
      ref.read(localNetworkServiceProvider).checkConnectivity();
      await Future.delayed(const Duration(milliseconds: 500));
    } catch (e, st) {
      debugPrint('[REFRESH] ⚠️ Lỗi trong quá trình refresh dữ liệu: $e\n$st');
    }
  }

  Future<void> _toggleDevice(String devId, String roomId, bool currentState) async {
    if (ref.read(pendingDeviceOperationsProvider).contains(devId)) return; 

    final activeConfig = ref.read(homeConfigProvider).activeConfig;

    // SEC-FIX [Phase P3]: Kiểm tra nếu thiết bị đang bị khóa khẩn cấp do Anomaly (Chattering / Chập tải)
    final matchedDevice = activeConfig.devices.firstWhere(
      (d) => d.id == devId,
      orElse: () => DeviceConfig(id: '', pin: -999, room: '', name: '', icon: ''),
    );
    if (_activeAnomalies.containsKey(matchedDevice.pin)) {
      final alert = _activeAnomalies[matchedDevice.pin]!;
      HapticFeedback.vibrate();
      showFloatingToast(
        context,
        '⚠️ Rơ-le đang khóa an toàn',
        'Rơ-le số ${matchedDevice.pin} (${matchedDevice.name}) đang trong thời gian bảo vệ chống chập tải (còn ${alert.remainingSeconds}s). Vui lòng chờ!',
        isError: true,
      );
      return;
    }

    // Kiểm tra nếu tài khoản đang bị Chủ nhà tạm khóa quyền điều khiển
    if (activeConfig.isDisabled) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('member_disabled_msg'),
        isError: true,
      );
      return;
    }

    // Kiểm tra quyền điều khiển thiết bị của thành viên
    if (!activeConfig.canControlDevice(devId)) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('no_permission_device'),
        isError: true,
      );
      return;
    }

    if (activeConfig.role != 'owner' || !ref.read(localNetworkServiceProvider).isLocalAvailable) {
      final home = activeConfig.userId;
      final operation = '$home/$devId';
      if (!_pendingMemberCommands.add(operation)) return;
      try {
        final confirmed = await MemberDeviceService.control(home, devId, !currentState);
        if (!mounted || ref.read(homeConfigProvider).activeConfig.userId != home) return;
        if (!confirmed) throw StateError('No confirmed device state');
        ref.read(globalDeviceStatesProvider.notifier).updateState(devId, !currentState);
      } catch (_) {
        if (mounted) showFloatingToast(context, context.tr('error'), context.tr('toast_mqtt_timeout'), isError: true);
      } finally {
        _pendingMemberCommands.remove(operation);
      }
      return;
    }

    final localService = ref.read(localNetworkServiceProvider);
    final bool isLocalAvailable = localService.isLocalAvailable;
    final mqttState = ref.read(mqttConnectionStateProvider);
    final isOnline = ref.read(espOnlineStateProvider);

    // Nếu không có mạng LAN VÀ không có kết nối MQTT Cloud
    if (!isLocalAvailable && (mqttState != 2 || !isOnline)) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('toast_mqtt_wait'),
        isError: true,
      );
      return;
    }

    String cmd = !currentState ? '1' : '0';
    String actionText = !currentState ? context.tr('status_on') : context.tr('status_off');

    // Phản hồi xúc giác chạm nhẹ
    HapticFeedback.selectionClick();

    // 1. Quản lý trạng thái chờ phản hồi qua Global Pending Provider (Bất tử qua mọi lần chuyển Tab)
    ref.read(pendingDeviceOperationsProvider.notifier).setPending(
      devId,
      true,
      onTimeout: () {
        HapticFeedback.vibrate();
        if (mounted) {
          showFloatingToast(
            context,
            context.tr('toast_error'),
            context.tr('toast_mqtt_timeout'),
            isError: true,
          );
        }
      },
    );

    // 2. KÍCH HOẠT LỆNH ĐIỀU KHIỂN (ƯU TIÊN LOCAL LAN TỨC THÌ, DỰ PHÒNG TUẦN TỰ CLOUD MQTT)
    bool confirmed = false;

    void onHardwareConfirmed(bool newState) {
      if (confirmed) return;
      confirmed = true;

      // Xóa cờ pending trên toàn cục
      ref.read(pendingDeviceOperationsProvider.notifier).setPending(devId, false);

      // Cập nhật công tắc trên app CHỈ KHI nhận được phản hồi thực tế từ ESP32
      ref.read(globalDeviceStatesProvider.notifier).updateState(devId, newState);

      // Rung phản hồi thành công khi rơ-le thực tế đã đóng/ngắt
      if (newState) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }

      _logHistoryToFirebase(devId, actionText);
    }

    void sendCloudMqtt() {
      try {
        final mqttPrefix = activeConfig.mqttPrefix;
        final topicCmd1 = '$mqttPrefix/$roomId/$devId/cmd';
        final senderUser = FirebaseAuth.instance.currentUser?.email?.split('@')[0] ?? (activeConfig.role == 'owner' ? activeConfig.userId : 'member');
        // SEC-FIX [ZH-HIGH-17]: Monotonic Sequence Version (ver) chống xung đột Race Condition
        // SEC-FIX [ZH-MED-05]: Bổ sung Unix timestamp giây (ts) và Nonce ngẫu nhiên 8-byte chống Replay Attack
        final ver = DateTime.now().millisecondsSinceEpoch;
        final ts = ver ~/ 1000;
        final nonce = base64Url.encode(List<int>.generate(8, (_) => Random.secure().nextInt(256)));
        final payload = jsonEncode({
          'action': cmd,
          'user': senderUser,
          'ver': ver,
          'ts': ts,
          'nonce': nonce,
        });
        ref.read(mqttRepositoryProvider).publishCmd(topicCmd1, payload);

      } catch (e) {
        debugPrint('[MQTT] Lỗi publish lệnh relay: $e');
      }
    }

    // Kênh 1: Ưu tiên gửi qua mạng nội bộ LAN HTTP (Tốc độ < 15ms) hoặc BLE
    if (isLocalAvailable) {
      localService.sendLocalControl(devId: devId, cmd: cmd).then((success) {
        if (success) {
          onHardwareConfirmed(!currentState);
        } else {
          // Dự phòng tuần tự: Nếu LAN không nhận lệnh, chuyển sang Cloud MQTT
          sendCloudMqtt();
        }
      }).catchError((e) {
        debugPrint('[LAN] ⚠️ Lỗi ngoại lệ sendLocalControl: $e -> Fallback Cloud MQTT');
        sendCloudMqtt();
      });
    } else {
      // Kênh 2: Phát qua MQTT Cloud khi ở ngoài nhà
      sendCloudMqtt();
    }
  }

  void _logHistoryToFirebase(String devId, String actionText) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && user.email != null) {
        String devName = '${context.tr('default_device_name')} $devId';
        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        try {
          devName = activeConfig.devices.firstWhere((d) => d.id == devId).name;
        } catch (e) {
          debugPrint('Error getting Device Name: $e');
        }
        if (activeConfig.userId != 'guest' && activeConfig.userId.isNotEmpty) {
          await ref.read(firestoreRepositoryProvider).logDeviceHistory(activeConfig.userId, devName, actionText);
        }
      }
    } catch (e) {
      print("Lỗi lưu lịch sử: $e");
    }
  }

  IconData _getIconData(String iconStr) {
    switch (iconStr) {
      case 'lightbulb_rounded': return LucideIcons.lightbulb;
      case 'mode_fan_off': return LucideIcons.fan;
      case 'bedtime_rounded': return LucideIcons.moon;
      case 'water_drop': return LucideIcons.droplet;
      default: return LucideIcons.boxes;
    }
  }


  /// SEC-FIX [Phase P3]: Banner cảnh báo khẩn cấp khi phát hiện rơ-le bị chattering / chập tải
  Widget _buildAnomalyEmergencyBanner(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alerts = _activeAnomalies.values.toList();
    if (alerts.isEmpty) return const SizedBox.shrink();

    final firstAlert = alerts.first;
    final remaining = firstAlert.remainingSeconds;

    return ZenLiquidGlass(
      borderRadius: 20,
      blurSigma: 0,
      glowColor: const Color(0xFFEF4444),
      customBorder: Border.all(
        color: const Color(0xFFEF4444).withOpacity(isDark ? 0.65 : 0.5),
        width: 1.2,
      ),
      surfaceColor: isDark
          ? const Color(0xFF7F1D1D).withOpacity(0.35)
          : const Color(0xFFFEE2E2).withOpacity(0.92),
      customGradient: LinearGradient(
        colors: [
          const Color(0xFFEF4444).withOpacity(isDark ? 0.35 : 0.22),
          const Color(0xFFF97316).withOpacity(isDark ? 0.30 : 0.18),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.triangleAlert,
                  color: Color(0xFFEF4444),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          'CẢNH BÁO AN TOÀN PHẦN CỨNG',
                          style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        ZenGlassPill(
                          blurSigma: 0,
                          borderRadius: 8,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          isSelected: true,
                          glowColor: const Color(0xFFEF4444),
                          child: Text(
                            'Khóa ${remaining}s',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      firstAlert.message,
                      style: TextStyle(
                        color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (alerts.length > 1) ...[
            const SizedBox(height: 8),
            Text(
              '+ ${alerts.length - 1} rơ-le khác cũng đang được khóa an toàn',
              style: TextStyle(
                color: isDark ? Colors.white60 : Colors.black54,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    ).animate().shake(duration: 400.ms, hz: 4).fade(duration: 250.ms);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final activeConfig = ref.watch(homeConfigProvider).activeConfig;
    final roomTabs = activeConfig.devices.map((device) => device.room).toSet().toList()
      ..sort((a, b) => context.tr(a).compareTo(context.tr(b)));
    if (!roomTabs.contains(_selectedRoomCode) && roomTabs.isNotEmpty) {
      _selectedRoomCode = roomTabs.first;
    }
    final roomDevices = activeConfig.devices.where((device) => device.room == _selectedRoomCode).toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    final localService = ref.watch(localNetworkServiceProvider);
    final isLocalAvailable = ref.watch(isLocalNetworkAvailableProvider).value ?? localService.isLocalAvailable;
    final mqttState = ref.watch(mqttConnectionStateProvider);
    final isOnline = ref.watch(espOnlineStateProvider);
    final isConnected = (activeConfig.isHubLinked && !activeConfig.isDisabled) ||
        isLocalAvailable || (mqttState == 2 && isOnline);
    final transition = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final theme = Theme.of(context);
    final (roleName, roleColor) = switch (activeConfig.role) {
      'owner' => (context.tr('owner_role'), const Color(0xFF8B5CF6)),
      'co_owner' => (context.tr('co_owner'), const Color(0xFF3B82F6)),
      _ => (context.tr('member_role'), const Color(0xFF10B981)),
    };

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _onRefresh,
        color: context.zenColors.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AdaptiveHomeHeader(
                      heading: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(
                              'public/zenhome_logo_padded.png',
                              width: 34,
                              height: 34,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(_getGreetingPrefix(), style: theme.textTheme.bodySmall),
                                    ZenGlassPill(
                                      blurSigma: 0,
                                      borderRadius: 8,
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      glowColor: roleColor,
                                      child: Text(roleName, style: theme.textTheme.labelSmall),
                                    ),
                                  ],
                                ),
                                Text(
                                  _getUserName(),
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          NotificationBadge(
                            unreadCount: ref.watch(notificationProvider).where((n) => n['isRead'] == false).length,
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const NotificationHistoryScreen()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          UserAvatar(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ProfileScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_activeAnomalies.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildAnomalyEmergencyBanner(context),
                    ],
                    if (roomTabs.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final roomCode in roomTabs)
                              RoomTabWidget(
                                key: ValueKey('room_$roomCode'),
                                roomCode: roomCode,
                                isSelected: _selectedRoomCode == roomCode,
                                onTap: () => setState(() => _selectedRoomCode = roomCode),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              sliver: roomDevices.isEmpty
                  ? SliverToBoxAdapter(
                      child: ZenGlassCard.lightweight(
                        borderRadius: 18,
                        child: Row(
                          children: [
                            Icon(LucideIcons.boxes, size: 22, color: context.zenColors.primary),
                            const SizedBox(width: 10),
                            Expanded(child: Text(context.tr('no_device'), style: theme.textTheme.bodyMedium)),
                          ],
                        ),
                      ),
                    )
                  : SliverAnimatedOpacity(
                      opacity: isConnected ? 1 : 0.5,
                      duration: transition,
                      sliver: SliverDeviceGrid(
                        itemCount: roomDevices.length,
                        itemBuilder: (context, index) {
                          final dev = roomDevices[index];
                          final isAnomalyLocked = _activeAnomalies.containsKey(dev.pin);
                          final isRestricted = !activeConfig.canControlDevice(dev.id) || isAnomalyLocked;
                          return Consumer(
                            key: ValueKey('dev_${dev.id}_$_selectedRoomCode'),
                            builder: (context, tileRef, _) {
                              final isOn = tileRef.watch(globalDeviceStatesProvider.select((states) => states[dev.id] ?? false));
                              final isPending = tileRef.watch(pendingDeviceOperationsProvider.select((pending) => pending.contains(dev.id)));
                              return DeviceCard(
                                deviceName: dev.name,
                                roomName: context.tr(dev.room),
                                icon: _getIconData(dev.icon),
                                isOn: isOn,
                                isCooldown: isPending || isAnomalyLocked,
                                isRestricted: isRestricted,
                                onTap: () => _toggleDevice(dev.id, dev.room, isOn),
                                onLongPress: isRestricted ? null : () => _showQuickAutomationModal(dev, isOn),
                              );
                            },
                          );
                        },
                      ),
                    ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeFocus(
                      excluding: !isConnected,
                      child: AbsorbPointer(
                        absorbing: !isConnected,
                        child: const SceneSection(compactWhenEmpty: true),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedOpacity(
                      opacity: isConnected ? 1 : 0.5,
                      duration: transition,
                      child: const WeatherCard(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  // ==========================================
  // TIỆN ÍCH NHANH: TỰ ĐỘNG HÓA KHI NHẤN GIỮ Ô CÔNG TẮC
  // ==========================================
  void _showQuickAutomationModal(DeviceConfig dev, bool currentIsOn) {
    HapticFeedback.heavyImpact();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final deviceTopic = '${activeConfig.mqttPrefix}/${dev.room}/${dev.id}';
    final targetAction = currentIsOn ? 'delay_off' : 'delay_on';
    final targetActionText = currentIsOn ? context.tr('action_turn_off') : context.tr('action_turn_on');
    final targetColor = currentIsOn ? context.zenColors.danger : context.zenColors.primary;

    showZenGlassBottomSheet(
      context: context,
      accentColor: targetColor,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Device Info & Status
                Row(
                  children: [
                    ZenLiquidGlass(
                      blurSigma: 0,
                      borderRadius: 18,
                      padding: const EdgeInsets.all(12),
                      glowColor: currentIsOn ? Colors.amber : null,
                      surfaceColor: (currentIsOn ? Colors.amber : Colors.blueGrey).withOpacity(0.16),
                      child: Icon(
                        _getIconData(dev.icon),
                        color: currentIsOn ? Colors.amber : (isDark ? Colors.white70 : Colors.black87),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dev.name,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${context.tr(dev.room)} • ${currentIsOn ? context.tr('status_on') : context.tr('status_off')}',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white60 : Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ZenGlassPill(
                      blurSigma: 0,
                      borderRadius: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      isSelected: true,
                      glowColor: targetColor,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.zap, size: 14, color: targetColor),
                          const SizedBox(width: 4),
                          Text(
                            'Tự động hóa',
                            style: TextStyle(
                              color: targetColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),
                const SizedBox(height: 18),

                // Section 1: Hẹn giờ nhanh
                Row(
                  children: [
                    Icon(LucideIcons.timer, size: 18, color: targetColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${context.tr('timer_quick_title')} $targetActionText ${context.tr('timer_quick_after')}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Preset buttons
                Row(
                  children: [
                    _buildQuickTimerPresetBtn(ctx, dev, deviceTopic, targetAction, targetActionText, 15, '15p', isDark),
                    const SizedBox(width: 8),
                    _buildQuickTimerPresetBtn(ctx, dev, deviceTopic, targetAction, targetActionText, 30, '30p', isDark),
                    const SizedBox(width: 8),
                    _buildQuickTimerPresetBtn(ctx, dev, deviceTopic, targetAction, targetActionText, 60, '1 giờ', isDark),
                    const SizedBox(width: 8),
                    _buildQuickTimerPresetBtn(ctx, dev, deviceTopic, targetAction, targetActionText, 120, '2 giờ', isDark),
                  ],
                ),

                const SizedBox(height: 12),

                // Custom time button
                SizedBox(
                  width: double.infinity,
                  child: ZenGlassButton(
                    isPrimary: false,
                    icon: LucideIcons.calendarCog,
                    label: context.tr('quick_timer_custom_title'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showCustomQuickTimerDialog(dev, deviceTopic, targetAction, targetActionText);
                    },
                  ),
                ),

                const SizedBox(height: 18),
                Divider(color: isDark ? Colors.white10 : Colors.black12, height: 1),
                const SizedBox(height: 14),

                // Section 2: Tạo lịch trình định kỳ dạng Kính Lỏng
                ZenGlassCard(
                  blurSigma: 0,
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const ScenesScreen()),
                    );
                  },
                  child: Row(
                    children: [
                      ZenLiquidGlass(
                        blurSigma: 0,
                        borderRadius: 12,
                        padding: const EdgeInsets.all(10),
                        glowColor: AppColors.purpleGlow,
                        surfaceColor: AppColors.purpleGlow.withOpacity(0.14),
                        child: const Icon(LucideIcons.calendarDays, color: AppColors.purpleGlow, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('periodic_schedule'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.tr('periodic_schedule_desc'),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        LucideIcons.chevronRightDir,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickTimerPresetBtn(
    BuildContext ctx,
    DeviceConfig dev,
    String deviceTopic,
    String targetAction,
    String targetActionText,
    int minutes,
    String label,
    bool isDark,
  ) {
    return Expanded(
      child: ZenGlassCard(
        blurSigma: 0,
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(vertical: 12),
        onTap: () {
          Navigator.pop(ctx);
          _applyQuickTimer(dev, deviceTopic, targetAction, targetActionText, minutes);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              minutes < 60 ? '$minutes' : '${minutes ~/ 60}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppColors.lightText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              minutes < 60 ? context.tr('minutes') : context.tr('hours'),
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _applyQuickTimer(
    DeviceConfig dev,
    String deviceTopic,
    String targetAction,
    String targetActionText,
    int mins,
  ) async {
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    String cmdTopic = targetAction == 'delay_off' ? '$deviceTopic/timer_off' : '$deviceTopic/timer_on';

    if (!await ref.read(mqttRepositoryProvider).publishCmd(cmdTopic, mins.toString())) {
          if (mounted) showFloatingToast(context, context.tr('error'), context.tr('toast_mqtt_timeout'), isError: true);
          return;
        }
        if (!mounted) return;

    int targetTime = DateTime.now().millisecondsSinceEpoch + (mins * 60000);
    String timerId = DateTime.now().millisecondsSinceEpoch.toString();
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final currentName = FirebaseAuth.instance.currentUser?.displayName ?? 
                        FirebaseAuth.instance.currentUser?.email ?? 'Thành viên';

    Map<String, dynamic> newTimer = {
      'id': timerId,
      'topic': deviceTopic,
      'action': targetAction == 'delay_off' ? context.tr('timer_action_off') : context.tr('timer_action_on'),
      'minutes': mins,
      'timeStr': '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
      'status': 'active', 
      'targetTime': targetTime,
      'isShared': true,
      'authorUid': currentUid,
      'authorName': currentName,
    };

    if (targetId.isNotEmpty && targetId != 'guest') {
      try {
        FirebaseFirestore.instance.collection('users').doc(targetId).collection('timers').doc(timerId).set(newTimer);
      } catch (_) {}
    }

    showFloatingToast(
      context,
      context.tr('toast_success'),
      'Đã hẹn giờ $targetActionText ${dev.name} sau $mins phút',
    );
  }

  void _showCustomQuickTimerDialog(
    DeviceConfig dev,
    String deviceTopic,
    String targetAction,
    String targetActionText,
  ) {
    final TextEditingController minutesCtrl = TextEditingController(text: '45');
    final accent = targetAction == 'delay_off' ? context.zenColors.danger : context.zenColors.primary;

    showZenGlassDialog(
      context: context,
      accentColor: accent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ZenLiquidGlass(
                  blurSigma: 0,
                  borderRadius: 12,
                  padding: const EdgeInsets.all(9),
                  glowColor: accent,
                  surfaceColor: accent.withOpacity(0.16),
                  child: Icon(LucideIcons.timer, color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${context.tr('timer')} $targetActionText: ${dev.name}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('quick_timer_enter_minutes'),
              style: TextStyle(
                fontSize: 13.5,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: minutesCtrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : AppColors.lightText,
              ),
              decoration: zenGlassInputDecoration(
                ctx,
                borderRadius: 16,
                accentColor: accent,
              ).copyWith(
                suffixText: context.tr('minutes'),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: ZenGlassButton(
                    isPrimary: false,
                    label: context.tr('btn_cancel'),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ZenGlassButton(
                    label: context.tr('btn_confirm'),
                    accentColor: accent,
                    onPressed: () {
                      final int? mins = int.tryParse(minutesCtrl.text.trim());
                      if (mins != null && mins > 0 && mins <= 1440) {
                        Navigator.pop(ctx);
                        _applyQuickTimer(dev, deviceTopic, targetAction, targetActionText, mins);
                      } else {
                        showFloatingToast(context, context.tr('error'), context.tr('quick_timer_invalid_minutes'), isError: true);
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

}
