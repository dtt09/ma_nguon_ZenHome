import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_glass_preference.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_sheet.dart';

const _frameKey = ValueKey('sheet-edges');

Future<void> _checkEdges(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_frameKey),
  );
  final frame = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      return (bytes, image.width, image.height);
    } finally {
      image.dispose();
    }
  });
  final (bytes, w, h) = frame!;
  int channel(int x, int y, int c) => bytes.getUint8((y * w + x) * 4 + c);
  void sameSurface(int x, int y, int insideX, int insideY) {
    for (var c = 0; c < 3; c++) {
      // Allow the gentle tint of the glass but no separate outline.
      expect(
        (channel(x, y, c) - channel(insideX, insideY, c)).abs(),
        lessThanOrEqualTo(3),
        reason: 'Abrupt change at ($x, $y) on the edge of the sheet',
      );
    }
  }

  for (var i = 0; i < 5; i++) {
    // Sample the rim and the inset highlight at 2x, below all content.
    for (final x in [12, w ~/ 2, w - 13]) {
      sameSurface(x, h - 1 - i, x, h - 9);
    }
    for (final y in [h - 14, h - 36, h - 76]) {
      sameSurface(i, y, 8, y);
      sameSurface(w - i - 1, y, w - 9, y);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final dark in [false, true]) {
    for (final glass in [true, false]) {
      testWidgets(
        'full-width sheet has no bottom or side rim, dark=$dark glass=$glass',
        (t) async {
          SharedPreferences.setMockInitialValues({});
          await ZenGlassPreference.shared.setEnabled(glass);
          addTearDown(() => ZenGlassPreference.shared.setEnabled(true));
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = const Size(360, 740);
          t.view.padding = const FakeViewPadding(bottom: 48);
          addTearDown(t.view.reset);
          await t.pumpWidget(
            MaterialApp(
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              builder: (context, child) =>
                  RepaintBoundary(key: _frameKey, child: child),
              home: Scaffold(
                body: Builder(
                  builder: (context) => Column(
                    children: [
                      TextButton(
                        onPressed: () => AppSheet.show<void>(
                          context,
                          (_) => const AppSheet(
                            title: 'Hub',
                            child: SizedBox(
                              width: double.infinity,
                              height: 100,
                            ),
                          ),
                        ),
                        child: const Text('AppSheet'),
                      ),
                      TextButton(
                        onPressed: () => showZenGlassBottomSheet<void>(
                          context: context,
                          builder: (_) => const SizedBox(
                            width: double.infinity,
                            height: 100,
                          ),
                        ),
                        child: const Text('Actions'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          for (final label in ['AppSheet', 'Actions']) {
            await t.tap(find.text(label));
            await t.pumpAndSettle();
            expect(find.byType(BottomSheet), findsOneWidget);
            final sheet = t.getRect(find.byType(BottomSheet));
            expect(sheet.left, 0);
            expect(sheet.right, 360);
            expect(sheet.bottom, 740);
            await _checkEdges(t);
            Navigator.of(t.element(find.byType(BottomSheet))).pop();
            await t.pumpAndSettle();
          }
        },
      );
    }
  }
}
