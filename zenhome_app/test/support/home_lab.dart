import 'dart:async';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart'
    as auth;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/repositories/mqtt_repository.dart';
import 'package:zenhome_app/core/services/local_network_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_scroll_edges.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/notifications/logic/notification_provider.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

class _Auth extends auth.FirebaseAuthPlatform {
  @override
  auth.FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;
  @override
  auth.FirebaseAuthPlatform setInitialValues({
    dynamic currentUser,
    String? languageCode,
  }) => this;
  @override
  auth.UserPlatform? get currentUser => null;
}

void prepareHomeTests() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  setUpAll(() async {
    await Firebase.initializeApp();
    auth.FirebaseAuthPlatform.instance = _Auth();
  });
}

class SampleHome extends HomeConfigNotifier {
  @override
  final activeConfig = SmartConfig(
    userId: 'guest',
    macAddress: 'sample',
    homeName: 'Nhà mẫu',
    mqttServer: 'example.invalid',
    devices: [
      DeviceConfig(
        id: 'light',
        room: 'room_1',
        name: 'Đèn bàn',
        pin: 2,
        icon: 'light',
      ),
      DeviceConfig(
        id: 'fan',
        room: 'room_2',
        name: 'Quạt trần',
        pin: 4,
        icon: 'fan',
      ),
    ],
  );
  @override
  List<SmartConfig> get availableHomes => [activeConfig];
}

class SampleNetwork implements LocalNetworkService {
  final bool connected;
  final commands = <(String, String)>[];
  final confirm = Completer<bool>();
  @override
  Future<bool> sendLocalControl({required String devId, required String cmd}) {
    commands.add((devId, cmd));
    return confirm.future;
  }

  SampleNetwork(this.connected);
  @override
  Future<void> checkConnectivity() async {}
  @override
  bool get isLocalAvailable => connected;
  @override
  bool get isLanAvailable => connected;
  @override
  String? get cachedHubIp => connected ? '192.0.2.8' : null;
  @override
  Stream<bool> get lanAvailableStream => Stream.value(connected);
  @override
  Stream<bool> get localAvailableStream => Stream.value(connected);
  @override
  Stream<String?> get hubIpStream => Stream.value(cachedHubIp);
  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #startMonitoring || i.memberName == #stopMonitoring)
      return;
    return super.noSuchMethod(i);
  }
}

class SampleMqtt extends MqttRepository {
  final alarms = StreamController<Map<String, dynamic>>.broadcast();
  Completer<bool>? pending;
  final published = <(String, String)>[];
  @override
  Stream<Map<String, dynamic>> get anomalyStream => alarms.stream;
  @override
  Future<bool> publishCmd(String topic, String payload) async {
    published.add((topic, payload));
    return pending == null ? true : await pending!.future;
  }
}

class SampleNews extends NotificationNotifier {
  void replace(List<Map<String, dynamic>> rows) => state = rows;
  @override
  Future<void> loadNotifications() async {}
  @override
  Future<void> markAllAsRead() async {}
}

class HomeLab {
  final news = SampleNews();
  final SampleHome home = SampleHome();
  final SampleMqtt mqtt = SampleMqtt();
  late final SampleNetwork network;
  late final ProviderContainer container;
  HomeLab({bool online = true, Map<String, Object> preferences = const {}}) {
    SharedPreferences.setMockInitialValues(preferences);
    network = SampleNetwork(online);
    container = ProviderContainer(
      overrides: [
        homeConfigProvider.overrideWith((_) => home),
        localNetworkServiceProvider.overrideWithValue(network),
        mqttRepositoryProvider.overrideWithValue(mqtt),
        localSyncBridgeProvider.overrideWith((_) {}),
        notificationProvider.overrideWith((_) => news),
      ],
    );
    addTearDown(() {
      container.dispose();
      mqtt.alarms.close();
      mqtt.dispose();
    });
  }
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    double scale = 1,
    Size size = const Size(390, 844),
    bool dark = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          scrollBehavior: const ZenScrollBehavior(),
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(
              disableAnimations: true,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: Scaffold(body: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void setState(String id, bool on) =>
      container.read(globalDeviceStatesProvider.notifier).updateState(id, on);
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  }
}
