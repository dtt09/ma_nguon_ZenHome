import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/features/home/ui/home_navigation_dock.dart';

void main() {
  testWidgets('Home information and tabs stay in the safe area during scroll', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 28, bottom: 16),
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: HomeTabScaffold(
          information: const Text('Nhà đang chọn', key: ValueKey('info')),
          pages: [
            ListView.builder(
              itemCount: 50,
              itemBuilder: (context, i) => ListTile(title: Text('Thiết bị $i')),
            ),
            const Text('Các tiện ích'),
            const Text('Tùy chọn'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final info = find.byKey(const ValueKey('info'));
    final tabs = find.byKey(const ValueKey('home_bottom_tabs'));
    final bounds = tester.getRect(tabs);
    expect(tester.getTopLeft(info).dy, 28);
    expect(bounds.bottom, 640 - 16);
    expect(tester.getTopLeft(find.byType(ListView)).dy, tester.getBottomLeft(info).dy);
    expect(tester.getBottomLeft(find.byType(ListView)).dy, bounds.top);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(tester.getRect(tabs), bounds);
    expect(tester.getTopLeft(info).dy, 28);
    await tester.tap(find.byIcon(LucideIcons.settings2));
    await tester.pumpAndSettle();
    expect(find.text('Tùy chọn').hitTestable(), findsOneWidget);
    expect(tester.getRect(tabs), bounds);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Tapping across two tabs skips mounting the middle page', (
    tester,
  ) async {
    var middleBuilds = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: HomeTabScaffold(
          pages: [
            const Text('0'),
            Builder(
              builder: (_) {
                middleBuilds++;
                return const Text('1');
              },
            ),
            const Text('2'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.settings2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('2').hitTestable(), findsOneWidget);
    expect(middleBuilds, 0);
    final indicator = find.byKey(const ValueKey('home-dock-indicator'));
    final selectedX = tester.getCenter(indicator).dx;
    final pageGesture = await tester.startGesture(const Offset(80, 100));
    await pageGesture.moveBy(const Offset(40, 0));
    await pageGesture.moveBy(const Offset(460, 0));
    await tester.pump();
    expect(tester.getCenter(indicator).dx, lessThan(selectedX));
    await pageGesture.up();
    await tester.pumpAndSettle();
    expect(find.text('1').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final cancel in [false, true]) {
    testWidgets('Dock release stays under finger when cancel=$cancel', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeTabScaffold(pages: [Text('0'), Text('1'), Text('2')]),
        ),
      );
      await tester.pumpAndSettle();

      final indicator = find.byKey(const ValueKey('home-dock-indicator'));
      final start = tester.getCenter(indicator);
      final slot = tester.getSize(indicator).width;
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(Offset(slot * 0.5, 0));
      await gesture.moveBy(Offset(slot * 1.2, 0));
      await tester.pump();
      final releaseX = tester.getCenter(indicator).dx;
      expect(releaseX, closeTo(start.dx + 1.7 * slot, 0.1));
      if (cancel) {
        await gesture.cancel();
      } else {
        await gesture.up();
      }
      await tester.pump();
      expect(tester.getCenter(indicator).dx, closeTo(releaseX, 0.1));
      await tester.pump(const Duration(milliseconds: 80));
      final targetX = start.dx + (cancel ? 0 : 2 * slot);
      final midX = tester.getCenter(indicator).dx;
      expect(midX, cancel ? lessThan(releaseX) : greaterThan(releaseX));
      expect(midX, cancel ? greaterThan(targetX) : lessThan(targetX));
      await tester.pumpAndSettle();
      expect(tester.getCenter(indicator).dx, closeTo(targetX, 0.1));
      expect(find.text(cancel ? '0' : '2').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
