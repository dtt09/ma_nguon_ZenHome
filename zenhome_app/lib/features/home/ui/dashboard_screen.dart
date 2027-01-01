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
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'components/home_connection_status.dart';
import 'home_connection_sheet.dart';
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

enum _DeviceOrder { original, name, room, active }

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

class _DashboardScreenState extends ConsumerState<DashboardScreen>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;

  String _selectedRoomCode = '';
  _DeviceOrder _order = _DeviceOrder.original;
  final List<StreamSubscription> _subscriptions = [];
  final List<Timer> _timers = [];
  final Set<String> _pendingMemberCommands = {};
  bool _readingMemberStates = false;

  Future<void> _refreshMemberStates() async {
    final home = ref.read(homeConfigProvider).activeConfig;
    if (_readingMemberStates || home.userId == 'guest' || home.isDisabled)
      return;
    _readingMemberStates = true;
    try {
      final states = await MemberDeviceService.confirmedStates(home.userId);
      if (!mounted ||
          ref.read(homeConfigProvider).activeConfig.userId != home.userId)
        return;
      ref.read(homeServerReachable(home.userId).notifier).state = true;
      ref.read(globalDeviceStatesProvider.notifier).updateStates(states);
    } catch (_) {
      // Keep the last values visible. The server cannot currently confirm them.
      if (mounted &&
          ref.read(homeConfigProvider).activeConfig.userId == home.userId) {
        ref.read(homeServerReachable(home.userId).notifier).state = false;
      }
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
    _timers.add(
      Timer.periodic(
        const Duration(seconds: 10),
        (_) => _refreshMemberStates(),
      ),
    );
    _refreshMemberStates();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    List<String> availableRooms = activeConfig.devices
        .map((e) => e.room)
        .toSet()
        .toList();
    if (availableRooms.isNotEmpty) {
      _selectedRoomCode = availableRooms.first;
    }
    // Khởi chạy giám sát mạng cục bộ (Local LAN) và kích hoạt cầu nối đồng bộ kèm phân quyền
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _subscribeToAnomalyAlerts();
      ref.read(localSyncBridgeProvider);
      ref
          .read(localNetworkServiceProvider)
          .startMonitoring(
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
    final sub = ref
        .read(mqttRepositoryProvider)
        .anomalyStream
        .listen(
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
    final int? pin = (rawPin is num)
        ? rawPin.toInt()
        : int.tryParse(rawPin?.toString() ?? '');
    final action = event['action']?.toString() ?? 'LOCKED_OFF';
    debugPrint(
      '[ANOMALY] Nhận cảnh báo phần cứng pin: $pin, action: $action, type: $type',
    );

    if (pin == null) return;

    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    DeviceConfig? matchedDevice;
    try {
      matchedDevice = activeConfig.devices.firstWhere((d) => d.pin == pin);
    } catch (_) {}

    // 1. Ngắt trạng thái thiết bị trên UI ngay lập tức
    if (matchedDevice != null) {
      ref
          .read(globalDeviceStatesProvider.notifier)
          .updateState(matchedDevice.id, false);
      ref
          .read(pendingDeviceOperationsProvider.notifier)
          .setPending(matchedDevice.id, false);
    }

    final devDisplayName = matchedDevice?.name ?? 'GPIO $pin';
    final lockedUntil = DateTime.now().add(const Duration(seconds: 30));
    final alert = AnomalyAlert(
      pin: pin,
      deviceName: devDisplayName,
      message: context.l10n.uiSafetyMessage(devDisplayName),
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
          context.tr('anomaly_unlocked_title'),
          context.l10n.anomaly_unlocked_desc('$pin', devDisplayName),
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
    final displayName = user?.displayName?.trim();
    return displayName != null && displayName.isNotEmpty
        ? displayName
        : (user?.email?.split('@').first ?? context.tr('member_role'));
  }

  Future<void> _onRefresh() async {
    // SEC-FIX [Phase P3]: Bọc toàn bộ luồng refresh trong try-catch chống sập luồng mạng UI
    try {
      // 1. Đồng bộ trực tiếp 100% dữ liệu tài khoản, thiết bị từ Cloud Firestore
      await ref.read(homeConfigProvider).syncFromFirestore();

      if (!mounted) return;
      final activeConfig = ref.read(homeConfigProvider).activeConfig;
      ref.read(mqttRepositoryProvider).disconnect();
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      ref
          .read(mqttRepositoryProvider)
          .connect(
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

  Future<void> _requestDeviceChange(DeviceConfig device, bool? current) async {
    final config = ref.read(homeConfigProvider).activeConfig;
    if (ref.read(pendingDeviceOperationsProvider).contains(device.id)) return;
    if (_activeAnomalies.containsKey(device.pin) ||
        !config.canControlDevice(device.id)) {
      // The original handler owns the member and hardware warning messages.
      await _toggleDevice(device.id, device.room, current ?? false);
      return;
    }
    if (!watchHomeConnection(ref, listen: false).available) {
      showHomeConnectionSheet(context, config);
      return;
    }
    if (current != null) {
      if (ref.read(globalDeviceStatesProvider)[device.id] != current) return;
      await _toggleDevice(device.id, device.room, current);
      return;
    }
    final homeId = config.userId;
    final mac = config.macAddress;
    final pin = device.pin;
    final target = await showDialog<bool>(
      context: context,
      builder: (_) => DeviceIntentDialog(name: device.name),
    );
    if (!mounted || target == null) return;
    final fresh = ref.read(homeConfigProvider).activeConfig;
    if (fresh.userId != homeId ||
        fresh.macAddress != mac ||
        !fresh.devices.any(
          (d) => d.id == device.id && d.pin == pin && d.room == device.room,
        ) ||
        !fresh.canControlDevice(device.id) ||
        _activeAnomalies.containsKey(pin) ||
        ref.read(pendingDeviceOperationsProvider).contains(device.id) ||
        ref.read(globalDeviceStatesProvider)[device.id] != null ||
        !watchHomeConnection(ref, listen: false).available) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiStatusChanged,
        isError: true,
      );
      return;
    }
    // The existing command handler takes the pre-toggle state, not the target.
    await _toggleDevice(device.id, device.room, !target);
  }

  Future<void> _toggleDevice(
    String devId,
    String roomId,
    bool currentState,
  ) async {
    if (ref.read(pendingDeviceOperationsProvider).contains(devId)) return;

    final activeConfig = ref.read(homeConfigProvider).activeConfig;

    // SEC-FIX [Phase P3]: Kiểm tra nếu thiết bị đang bị khóa khẩn cấp do Anomaly (Chattering / Chập tải)
    final matchedDevice = activeConfig.devices.firstWhere(
      (d) => d.id == devId,
      orElse: () =>
          DeviceConfig(id: '', pin: -999, room: '', name: '', icon: ''),
    );
    if (_activeAnomalies.containsKey(matchedDevice.pin)) {
      final alert = _activeAnomalies[matchedDevice.pin]!;
      HapticFeedback.vibrate();
      showFloatingToast(
        context,
        context.tr('anomaly_relay_locked_title'),
        context.l10n.uiLockedDescription(
          matchedDevice.name,
          '${alert.remainingSeconds}',
        ),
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

    if (activeConfig.role != 'owner' ||
        !ref.read(localNetworkServiceProvider).isLocalAvailable) {
      final home = activeConfig.userId;
      final operation = '$home/$devId';
      if (!_pendingMemberCommands.add(operation)) return;
      try {
        final confirmed = await MemberDeviceService.control(
          home,
          devId,
          !currentState,
        );
        if (!mounted ||
            ref.read(homeConfigProvider).activeConfig.userId != home)
          return;
        if (!confirmed) throw StateError('No confirmed device state');
        ref
            .read(globalDeviceStatesProvider.notifier)
            .updateState(devId, !currentState);
      } catch (_) {
        if (mounted)
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('toast_mqtt_timeout'),
            isError: true,
          );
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
    String actionText = !currentState
        ? context.tr('status_on')
        : context.tr('status_off');

    // Phản hồi xúc giác chạm nhẹ
    HapticFeedback.selectionClick();

    // 1. Quản lý trạng thái chờ phản hồi qua Global Pending Provider (Bất tử qua mọi lần chuyển Tab)
    ref
        .read(pendingDeviceOperationsProvider.notifier)
        .setPending(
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
      ref
          .read(pendingDeviceOperationsProvider.notifier)
          .setPending(devId, false);

      // Cập nhật công tắc trên app CHỈ KHI nhận được phản hồi thực tế từ ESP32
      ref
          .read(globalDeviceStatesProvider.notifier)
          .updateState(devId, newState);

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
        final senderUser =
            FirebaseAuth.instance.currentUser?.email?.split('@')[0] ??
            (activeConfig.role == 'owner' ? activeConfig.userId : 'member');
        // SEC-FIX [ZH-HIGH-17]: Monotonic Sequence Version (ver) chống xung đột Race Condition
        // SEC-FIX [ZH-MED-05]: Bổ sung Unix timestamp giây (ts) và Nonce ngẫu nhiên 8-byte chống Replay Attack
        final ver = DateTime.now().millisecondsSinceEpoch;
        final ts = ver ~/ 1000;
        final nonce = base64Url.encode(
          List<int>.generate(8, (_) => Random.secure().nextInt(256)),
        );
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
      localService
          .sendLocalControl(devId: devId, cmd: cmd)
          .then((success) {
            if (success) {
              onHardwareConfirmed(!currentState);
            } else {
              // Dự phòng tuần tự: Nếu LAN không nhận lệnh, chuyển sang Cloud MQTT
              sendCloudMqtt();
            }
          })
          .catchError((e) {
            debugPrint(
              '[LAN] ⚠️ Lỗi ngoại lệ sendLocalControl: $e -> Fallback Cloud MQTT',
            );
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
          await ref
              .read(firestoreRepositoryProvider)
              .logDeviceHistory(activeConfig.userId, devName, actionText);
        }
      }
    } catch (e) {
      debugPrint("Lỗi lưu lịch sử: $e");
    }
  }

  Widget _buildAnomalyEmergencyBanner(BuildContext context) {
    final alert = _activeAnomalies.values.first;
    final extra = _activeAnomalies.length - 1;
    final message = context.l10n.uiSafetyMessage(alert.deviceName);
    return AdminWarningBanner(
      title: context.tr('anomaly_relay_locked_title'),
      message: extra == 0
          ? message
          : '$message\n${context.l10n.anomaly_more_locked('$extra')}',
      danger: true,
      trailing: LockCountdown(until: alert.lockedUntil),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final activeConfig = ref.watch(homeConfigProvider).activeConfig;
    // Keep the configured room order and the initially selected room together.
    final rooms = activeConfig.devices.map((d) => d.room).toSet().toList();
    final all = rooms.length > 1 && _selectedRoomCode == 'room_all';
    final selected = all || rooms.contains(_selectedRoomCode)
        ? _selectedRoomCode
        : (rooms.firstOrNull ?? '');
    final devices = activeConfig.devices
        .where((d) => all || d.room == selected)
        .toList();
    int byName(DeviceConfig a, DeviceConfig b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    switch (_order) {
      case _DeviceOrder.original:
        break;
      case _DeviceOrder.name:
        devices.sort(byName);
      case _DeviceOrder.room:
        devices.sort((a, b) {
          final compare = context.tr(a.room).compareTo(context.tr(b.room));
          return compare == 0 ? byName(a, b) : compare;
        });
      case _DeviceOrder.active:
        final states = ref.watch(globalDeviceStatesProvider);
        devices.sort((a, b) {
          final aOn = states[a.id] == true, bOn = states[b.id] == true;
          return aOn == bOn
              ? byName(a, b)
              : aOn
              ? -1
              : 1;
        });
    }
    final connection = watchHomeConnection(ref);
    final connected = connection.available && !activeConfig.isDisabled;
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final compact = size.height <= 880;
    final smallPhone = size.height <= 620 && size.width < size.height;
    return RefreshIndicator(
      onRefresh: _onRefresh,
      color: c.accentPrimary,
      child: CustomScrollView(
        key: PageStorageKey('dashboard-${activeConfig.userId}'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, compact ? 6 : 10),
            sliver: SliverToBoxAdapter(
              child: RepaintBoundary(
                child: DashboardOverview(
                  greeting: AdaptiveHomeHeader(
                    heading: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_getGreetingPrefix(), style: text.bodySmall),
                        const SizedBox(height: 2),
                        Text(
                          _getUserName(),
                          style:
                              (smallPhone
                                      ? text.titleMedium!
                                      : text.titleLarge!)
                                  .copyWith(fontWeight: FontWeight.w700),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NotificationBadge(
                          unreadCount: ref.watch(
                            notificationProvider.select(
                              (list) => list
                                  .where((n) => n['isRead'] == false)
                                  .length,
                            ),
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NotificationHistoryScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        UserAvatar(
                          radius: 20,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ProfileScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  notices: [
                    if (_activeAnomalies.isNotEmpty) ...[
                      _buildAnomalyEmergencyBanner(context),
                    ],
                    if (!connected) ...[
                      OfflineBanner(
                        unlinked: !activeConfig.isHubLinked,
                        title: activeConfig.isHubLinked
                            ? context.tr('hub_offline_title')
                            : context.tr('hub_unlinked_short'),
                        message: activeConfig.isHubLinked
                            ? l.uiOfflineBody
                            : l.uiUnlinkedBody,
                        label: l.uiSeeConnection,
                        onPressed: () =>
                            showHomeConnectionSheet(context, activeConfig),
                      ),
                    ],
                  ],
                  weather: const WeatherCard(),
                  rooms: rooms.length > 1
                      ? RoomChipBar(
                          rooms: rooms,
                          selected: selected,
                          onSelected: (value) =>
                              setState(() => _selectedRoomCode = value),
                        )
                      : null,
                  section: devices.isNotEmpty
                      ? Consumer(
                          builder: (context, ref, _) {
                            final on = ref.watch(
                              globalDeviceStatesProvider.select(
                                (states) => devices
                                    .where((d) => states[d.id] == true)
                                    .length,
                              ),
                            );
                            return SectionHeader(
                              title: smallPhone && rooms.length > 1
                                  ? l.uiDevices
                                  : all
                                  ? l.uiAllDevices
                                  : l.uiDevicesInRoom(context.tr(selected)),
                              iconOnlyAction: smallPhone,
                              count: connected
                                  ? l.uiOnCount('$on', '${devices.length}')
                                  : l.device_count_label('${devices.length}'),
                              action: PopupMenuButton<_DeviceOrder>(
                                clipBehavior: Clip.antiAlias,
                                tooltip: l.uiSort,
                                initialValue: _order,
                                onSelected: (value) =>
                                    setState(() => _order = value),
                                itemBuilder: (_) => [
                                  for (final pair in [
                                    (_DeviceOrder.original, l.uiDefaultOrder),
                                    (_DeviceOrder.name, l.uiByName),
                                    if (all) (_DeviceOrder.room, l.uiByRoom),
                                    (_DeviceOrder.active, l.uiOnFirst),
                                  ])
                                    CheckedPopupMenuItem(
                                      value: pair.$1,
                                      checked: _order == pair.$1,
                                      child: Text(pair.$2),
                                    ),
                                ],
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                    minWidth: 48,
                                  ),
                                  child: smallPhone
                                      ? Icon(
                                          LucideIcons.arrowUpDown,
                                          size: 20,
                                          color: c.accentPrimary,
                                        )
                                      : Row(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Icon(
                                              LucideIcons.arrowUpDown,
                                              size: 15,
                                              color: c.accentPrimary,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                l.uiSort,
                                                style: text.labelMedium!
                                                    .copyWith(
                                                      color: c.accentPrimary,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            );
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, compact ? 12 : 16),
            sliver: devices.isEmpty
                ? SliverToBoxAdapter(
                    child: EmptyState(
                      title: context.tr('no_device'),
                      icon: LucideIcons.boxes,
                    ),
                  )
                : SliverDeviceGrid(
                    itemCount: devices.length,
                    itemBuilder: (context, index) {
                      final dev = devices[index];
                      final alert = _activeAnomalies[dev.pin];
                      return _DeviceTile(
                        key: ValueKey('dev_${dev.id}_$selected'),
                        device: dev,
                        offline: !connected,
                        showRoom: all,
                        lockedUntil: alert?.lockedUntil,
                        restricted: !activeConfig.canControlDevice(dev.id),
                        onTap: (state) => _requestDeviceChange(dev, state),
                        onHold: (state) =>
                            _showQuickAutomationModal(dev, state),
                      );
                    },
                  ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            sliver: SliverToBoxAdapter(
              child: RepaintBoundary(
                child: SceneSection(
                  compactWhenEmpty: true,
                  quick: true,
                  readOnly: !connected,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickAutomationModal(DeviceConfig dev, bool currentIsOn) {
    HapticFeedback.heavyImpact();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final deviceTopic = '${activeConfig.mqttPrefix}/${dev.room}/${dev.id}';
    final targetAction = currentIsOn ? 'delay_off' : 'delay_on';
    final targetActionText = currentIsOn
        ? context.tr('action_turn_off')
        : context.tr('action_turn_on');
    final l = context.l10n;
    final copy = Theme.of(context).textTheme;
    AppSheet.show<void>(
      context,
      (ctx) => AppSheet(
        title: dev.name,
        icon: deviceIcon(dev.icon),
        subtitle:
            '${context.tr(dev.room)} · ${currentIsOn ? l.scene_action_turn_on : l.scene_action_turn_off}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${context.tr('timer_quick_title')} $targetActionText ${context.tr('timer_quick_after')}',
              style: copy.titleMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in [15, 30, 60, 120])
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _applyQuickTimer(
                        dev,
                        deviceTopic,
                        targetAction,
                        targetActionText,
                        minutes,
                      );
                    },
                    child: Text(
                      minutes < 60
                          ? l.uiDurationMinutes(minutes)
                          : l.uiDurationHours(minutes ~/ 60),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: context.tr('quick_timer_custom_title'),
              icon: LucideIcons.timer,
              onPressed: () {
                Navigator.pop(ctx);
                _showCustomQuickTimerDialog(
                  dev,
                  deviceTopic,
                  targetAction,
                  targetActionText,
                );
              },
            ),
            const SizedBox(height: 12),
            ZenSurface(
              onTap: () {
                Navigator.pop(ctx);
                final tabs = DefaultTabController.maybeOf(context);
                if (tabs == null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ScenesScreen()),
                  );
                } else {
                  tabs.animateTo(
                    1,
                    duration: ZenMotion.of(context, ZenMotion.normal),
                  );
                }
              },
              child: Row(
                children: [
                  Icon(
                    LucideIcons.calendarDays,
                    color: context.zenTokens.accentPrimary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('periodic_schedule'),
                          style: copy.titleSmall,
                        ),
                        Text(
                          context.tr('periodic_schedule_desc'),
                          style: copy.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.chevronRight, size: 18),
                ],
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
    if (!watchHomeConnection(ref, listen: false).available ||
        _activeAnomalies.containsKey(dev.pin) ||
        !activeConfig.canControlDevice(dev.id) ||
        !activeConfig.devices.any(
          (d) => d.id == dev.id && d.pin == dev.pin && d.room == dev.room,
        ) ||
        deviceTopic != '${activeConfig.mqttPrefix}/${dev.room}/${dev.id}') {
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiStatusChanged,
        isError: true,
      );
      return;
    }
    String targetId = activeConfig.userId;
    String cmdTopic = targetAction == 'delay_off'
        ? '$deviceTopic/timer_off'
        : '$deviceTopic/timer_on';

    if (!await ref
        .read(mqttRepositoryProvider)
        .publishCmd(cmdTopic, mins.toString())) {
      if (mounted)
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('toast_mqtt_timeout'),
          isError: true,
        );
      return;
    }
    if (!mounted) return;

    int targetTime = DateTime.now().millisecondsSinceEpoch + (mins * 60000);
    String timerId = DateTime.now().millisecondsSinceEpoch.toString();
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final currentName =
        FirebaseAuth.instance.currentUser?.displayName ??
        FirebaseAuth.instance.currentUser?.email ??
        'Thành viên';

    Map<String, dynamic> newTimer = {
      'id': timerId,
      'topic': deviceTopic,
      'action': targetAction == 'delay_off'
          ? context.tr('timer_action_off')
          : context.tr('timer_action_on'),
      'minutes': mins,
      'timeStr':
          '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}',
      'status': 'active',
      'targetTime': targetTime,
      'isShared': true,
      'authorUid': currentUid,
      'authorName': currentName,
    };

    if (targetId.isNotEmpty && targetId != 'guest') {
      try {
        FirebaseFirestore.instance
            .collection('users')
            .doc(targetId)
            .collection('timers')
            .doc(timerId)
            .set(newTimer);
      } catch (_) {}
    }

    showFloatingToast(
      context,
      context.tr('toast_success'),
      context.l10n.uiQuickTimerConfirmed(targetActionText, dev.name, '$mins'),
    );
  }

  void _showCustomQuickTimerDialog(
    DeviceConfig dev,
    String deviceTopic,
    String targetAction,
    String targetActionText,
  ) {
    var minutes = '45';
    String? error;
    showZenGlassDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          void submit() {
            final mins = int.tryParse(minutes.trim());
            if (mins == null || mins <= 0 || mins > 1440) {
              update(() => error = context.tr('quick_timer_invalid_minutes'));
              return;
            }
            Navigator.pop(ctx);
            _applyQuickTimer(
              dev,
              deviceTopic,
              targetAction,
              targetActionText,
              mins,
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${context.tr('timer')} $targetActionText · ${dev.name}',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: minutes,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (value) => minutes = value,
                onFieldSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: context.tr('quick_timer_enter_minutes'),
                  suffixText: context.tr('minutes'),
                  errorText: error,
                  errorMaxLines: 4,
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: context.tr('btn_confirm'),
                onPressed: submit,
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.tr('btn_cancel')),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Restrict state updates to one tile, including while a remote command is
/// awaiting confirmation. The repository and provider remain authoritative.
class _DeviceTile extends ConsumerStatefulWidget {
  const _DeviceTile({
    super.key,
    required this.device,
    required this.offline,
    required this.showRoom,
    required this.lockedUntil,
    required this.restricted,
    required this.onTap,
    required this.onHold,
  });
  final DeviceConfig device;
  final bool offline, showRoom, restricted;
  final DateTime? lockedUntil;
  final Future<void> Function(bool?) onTap;
  final ValueChanged<bool> onHold;
  @override
  ConsumerState<_DeviceTile> createState() => _DeviceTileState();
}

class _DeviceTileState extends ConsumerState<_DeviceTile> {
  bool _submitting = false;
  Future<void> _request(bool? current) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.onTap(current);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final state = ref.watch(
      globalDeviceStatesProvider.select((states) => states[d.id]),
    );
    final pending = ref.watch(
      pendingDeviceOperationsProvider.select((ids) => ids.contains(d.id)),
    );
    return DeviceCard(
      deviceName: d.name,
      roomName: context.tr(d.room),
      icon: deviceIcon(d.icon),
      isOn: state == true,
      stateKnown: state != null,
      showRoomName: widget.showRoom,
      isCooldown: pending || _submitting,
      isRestricted: widget.restricted,
      offline: widget.offline,
      lockedUntil: widget.lockedUntil,
      onTap: () => _request(state),
      onLongPress: state == null ? null : () => widget.onHold(state),
    );
  }
}
