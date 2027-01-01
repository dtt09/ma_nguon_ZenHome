import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/animations/telegram_theme_transition.dart';
import 'package:zenhome_app/features/home/ui/weather_card.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

class _HotRoom extends MqttIndoorTemp {
  @override
  String build() => '52.5';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Measure the labels using the same glyph widths as the bundled app.
    final font = FontLoader('Be Vietnam Pro');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/BeVietnamPro-$weight.ttf'));
    }
    await font.load();
  });

  testWidgets('Short screens keep readings adjacent, scalable and tappable', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 568);
    addTearDown(t.view.reset);
    var taps = 0;
    Widget compact(double scale) => ProviderScope(
      overrides: [mqttIndoorTempProvider.overrideWith(_HotRoom.new)],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: WeatherSummaryStrip(
              city: 'Thành phố Hồ Chí Minh',
              temperature: '27.5',
              loading: false,
              onRefresh: () => taps++,
            ),
          ),
        ),
      ),
    );
    await t.pumpWidget(compact(1.3));
    await t.pumpAndSettle();
    final house = find.byIcon(LucideIcons.house),
        cloud = find.byIcon(LucideIcons.cloud);
    expect(t.getTopLeft(cloud).dy, closeTo(t.getTopLeft(house).dy, 5));
    expect(t.getSize(find.byType(WeatherSummaryStrip)).height, lessThan(126));
    expect(find.byIcon(LucideIcons.triangleAlert), findsOneWidget);
    await t.tap(cloud);
    await t.pumpAndSettle();
    expect(taps, 1);
    await t.pumpWidget(compact(2));
    await t.pumpAndSettle();
    expect(t.getTopLeft(cloud).dy, greaterThan(t.getTopLeft(house).dy));
    expect(t.takeException(), isNull);
  });

  for (final compact in [false, true]) {
    testWidgets('Weather readings reflow and settle (compact: $compact)', (
      tester,
    ) async {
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
