import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/theme/zen_system_bars.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_scroll_edges.dart';
import 'package:zenhome_app/features/home/ui/home_navigation_dock.dart';

void _checkStyle(SystemUiOverlayStyle? style, Brightness theme) {
  final foreground = theme == Brightness.dark
      ? Brightness.light
      : Brightness.dark;
  expect(style, isNotNull);
  expect(style!.systemNavigationBarColor, Colors.transparent);
  expect(style.systemNavigationBarDividerColor, Colors.transparent);
  expect(style.systemNavigationBarIconBrightness, foreground);
  expect(style.systemNavigationBarContrastEnforced, isFalse);
  expect(style.statusBarColor, Colors.transparent);
  expect(style.statusBarIconBrightness, foreground);
  expect(style.systemStatusBarContrastEnforced, isFalse);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('app bars use the same transparent system style across all presets', () {
    for (final preset in AppThemePreset.values) {
      for (final theme in [
        AppTheme.getLightTheme(preset),
        AppTheme.getDarkTheme(preset),
      ]) {
        _checkStyle(theme.appBarTheme.systemOverlayStyle, theme.brightness);
      }
    }
  });

  testWidgets(
    'startup requests edge-to-edge without hiding system navigation',
    (t) async {
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      ZenSystemBars.initialize();
      await t.pump();
      expect(
        calls
            .where((c) => c.method == 'SystemChrome.setEnabledSystemUIMode')
            .map((c) => c.arguments)
            .toList(),
        ['SystemUiMode.edgeToEdge'],
      );
      expect(
        calls.any((c) => c.method == 'SystemChrome.setEnabledSystemUIOverlays'),
        isFalse,
      );
    },
  );

  for (final scenario in [
    (
      'gesture',
      const Size(360, 760),
      const EdgeInsets.only(top: 24, bottom: 24),
    ),
    (
      'buttons',
      const Size(360, 760),
      const EdgeInsets.only(top: 24, bottom: 48),
    ),
    (
      'right navigation',
      const Size(760, 360),
      const EdgeInsets.only(left: 30, right: 48, top: 24),
    ),
    (
      'left navigation',
      const Size(760, 360),
      const EdgeInsets.only(left: 48, right: 30, top: 24),
    ),
  ]) {
    testWidgets(
      '${scenario.$1} keeps the dock inside safe bounds and paints to both edges',
      (t) async {
        final size = scenario.$2;
        final insets = scenario.$3;
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = size;
        addTearDown(t.view.reset);
        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await t.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              themeAnimationDuration: Duration.zero,
              builder: (context, child) => ZenSystemBars(
                child: MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(padding: insets, viewPadding: insets),
                  child: child!,
                ),
              ),
              home: const HomeTabScaffold(
                information: SizedBox(height: 42),
                pages: [Text('A'), Text('B'), Text('C')],
              ),
            ),
          );
          await t.pumpAndSettle();
          final dock = t.getRect(
            find.byKey(const ValueKey('home_bottom_tabs')),
          );
          expect(dock.left, insets.left);
          expect(dock.right, size.width - insets.right);
          expect(dock.bottom, size.height - insets.bottom);
          final layer = t.binding.renderViews.first.debugLayer!;
          for (final probe in [
            Offset(size.width / 2, 1),
            Offset(size.width / 2, size.height - 1),
            Offset(1, size.height / 2),
            Offset(size.width - 1, size.height / 2),
          ]) {
            _checkStyle(
              layer.find<SystemUiOverlayStyle>(probe),
              mode == ThemeMode.light ? Brightness.light : Brightness.dark,
            );
          }
          expect(t.takeException(), isNull);
        }
      },
    );
  }
  testWidgets(
    'switching navigation insets keeps the scrolled list and moves the dock',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 760);
      addTearDown(t.view.reset);
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          scrollBehavior: const ZenScrollBehavior(),
          builder: (context, child) => ZenSystemBars(child: child!),
          home: HomeTabScaffold(
            information: const SizedBox(height: 48),
            pages: [
              ListView.builder(
                controller: controller,
                itemCount: 50,
                itemExtent: 64,
                itemBuilder: (_, i) => Text('Device $i'),
              ),
              const SizedBox(),
              const SizedBox(),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      final position = controller.position;
      controller.jumpTo(320);
      await t.pumpAndSettle();
      final dock = find.byKey(const ValueKey('home_bottom_tabs'));
      for (final bottom in [24.0, 48.0, 24.0]) {
        final safe = FakeViewPadding(top: 24, bottom: bottom);
        t.view.viewPadding = safe;
        t.view.padding = safe;
        await t.pumpAndSettle();
        expect(controller.position, same(position));
        expect(controller.offset, 320);
        expect(t.getTopLeft(find.text('Device 5')).dy, 72);
        expect(t.getBottomLeft(dock).dy, 760 - bottom);
        _checkStyle(
          t.binding.renderViews.first.debugLayer!.find<SystemUiOverlayStyle>(
            const Offset(180, 759),
          ),
          Brightness.light,
        );
      }
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('IME resize and return retain a transparent navigation bar', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 760);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => ZenSystemBars(child: child!),
        home: Scaffold(
          appBar: AppBar(title: const Text('ZenHome')),
          body: const SafeArea(
            child: Align(alignment: Alignment.bottomCenter, child: TextField()),
          ),
        ),
      ),
    );
    for (final bottom in [0.0, 294.0, 0.0]) {
      t.view.viewInsets = FakeViewPadding(bottom: bottom);
      await t.pumpAndSettle();
      expect(
        t.getBottomLeft(find.byType(TextField)).dy,
        lessThanOrEqualTo(760 - bottom),
      );
      final layer = t.binding.renderViews.first.debugLayer!;
      _checkStyle(
        layer.find<SystemUiOverlayStyle>(const Offset(180, 758)),
        Brightness.light,
      );
      expect(t.takeException(), isNull);
    }
  });
}
