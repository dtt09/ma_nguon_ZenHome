import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/animations/telegram_theme_transition.dart';
import 'package:zenhome_app/features/home/ui/weather_card.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

class _HotRoom extends MqttIndoorTemp {
  @override
  String build() => '52.5';
}

class _LocationStub extends GeolocatorPlatform {
  bool enabled = true;
  Completer<bool>? service;
  int requests = 0;
  Future<LocationPermission> Function() check = () async =>
      LocationPermission.denied;
  Future<LocationPermission> Function() request = () async =>
      LocationPermission.deniedForever;

  @override
  Future<bool> isLocationServiceEnabled() =>
      service?.future ?? Future.value(enabled);

  @override
  Future<LocationPermission> checkPermission() => check();

  @override
  Future<LocationPermission> requestPermission() {
    requests++;
    return request();
  }
}

_LocationStub _stubLocation() {
  final original = GeolocatorPlatform.instance;
  final location = _LocationStub();
  GeolocatorPlatform.instance = location;
  addTearDown(() => GeolocatorPlatform.instance = original);
  return location;
}

Future<_LocationStub> _showWeather(
  WidgetTester tester, {
  Completer<bool>? service,
}) async {
  final location = _stubLocation()..service = service;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [mqttIndoorTempProvider.overrideWith(_HotRoom.new)],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: WeatherCard()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return location;
}

void main() {
  testWidgets(
    'A missing GPS service response never leaves the first screen busy',
    (tester) async {
      final service = Completer<bool>();
      final location = await _showWeather(tester, service: service);
      expect(find.text('Đang định vị...'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Không rõ vị trí'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
      service.complete(false);
      await tester.pumpAndSettle();
      expect(location.requests, 0);
      expect(find.text('Không rõ vị trí'), findsOneWidget);
    },
  );

  testWidgets('Only refresh may ask for location and denial allows retry', (
    tester,
  ) async {
    final location = await _showWeather(tester);
    final refresh = find.byIcon(LucideIcons.refreshCw);
    expect(location.requests, 0);
    expect(find.text('Chưa cấp quyền vị trí'), findsOneWidget);
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(location.requests, 1);
    expect(find.text('Chưa cấp quyền vị trí'), findsOneWidget);
    location.enabled = false;
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(find.text('GPS đang tắt'), findsOneWidget);
    expect(location.requests, 1);
  });

  testWidgets(
    'An unanswered permission check unlocks refresh and ignores late replies',
    (tester) async {
      final location = await _showWeather(tester);
      final check = Completer<LocationPermission>();
      location.check = () => check.future;
      await tester.tap(find.byIcon(LucideIcons.refreshCw));
      await tester.pump();
      expect(find.text('Đang định vị...'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Không rõ vị trí'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
      check.complete(LocationPermission.denied);
      await tester.pumpAndSettle();
      expect(location.requests, 0);
      expect(find.text('Không rõ vị trí'), findsOneWidget);
    },
  );

  testWidgets(
    'An unanswered system prompt expires without opening another prompt',
    (tester) async {
      final location = await _showWeather(tester);
      final request = Completer<LocationPermission>();
      location.request = () => request.future;
      final refresh = find.byIcon(LucideIcons.refreshCw);
      await tester.tap(refresh);
      await tester.pump();
      await tester.tap(refresh);
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(location.requests, 1);
      expect(find.text('Chưa cấp quyền vị trí'), findsOneWidget);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
      request.complete(LocationPermission.whileInUse);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Leaving the dashboard cancels follow-up permission work', (
    tester,
  ) async {
    final location = await _showWeather(tester);
    final check = Completer<LocationPermission>();
    location.check = () => check.future;
    await tester.tap(find.byIcon(LucideIcons.refreshCw));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    check.complete(LocationPermission.denied);
    await tester.pumpAndSettle();
    expect(location.requests, 0);
    expect(tester.takeException(), isNull);
  });

  for (final compact in [false, true]) {
    testWidgets('Weather readings reflow and settle (compact: $compact)', (
      tester,
    ) async {
      _stubLocation();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(compact ? 320 : 430, 840);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [mqttIndoorTempProvider.overrideWith(_HotRoom.new)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(compact ? 2 : 1)),
              child: child!,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(child: WeatherCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final inside = tester.getTopLeft(find.byIcon(LucideIcons.house));
      final outside = tester.getTopLeft(find.byIcon(LucideIcons.cloud));
      expect(outside.dy, compact ? greaterThan(inside.dy) : equals(inside.dy));
      expect(find.text('52.5'), findsOneWidget);
      expect(find.byIcon(LucideIcons.triangleAlert), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });
  }

  testWidgets('Theme choices apply in order even after a failed change', (
    tester,
  ) async {
    final key = GlobalKey<TelegramThemeTransitionState>();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: TelegramThemeTransition(
            key: key,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    final firstWrite = Completer<void>();
    final calls = <String>[];
    final first = key.currentState!.startThemeTransition(
      center: Offset.zero,
      performThemeChange: () async {
        calls.add('light');
        await firstWrite.future;
        throw StateError('fixture');
      },
    );
    final failed = expectLater(first, throwsStateError);
    final next = key.currentState!.startThemeTransition(
      center: Offset.zero,
      performThemeChange: () async {
        calls.add('dark');
      },
    );
    await tester.pump();
    expect(calls, ['light']);
    firstWrite.complete();
    await tester.pump();
    await failed;
    await next;
    expect(calls, ['light', 'dark']);
    expect(tester.takeException(), isNull);
  });
}
