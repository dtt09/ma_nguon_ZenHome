import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_glass_panel.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_scroll_edges.dart';
import 'package:zenhome_app/features/home/ui/device_card.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

void main() {
  for (final test in [
    (const Size(320, 640), 1.6, true, false),
    (const Size(320, 568), 2.0, false, true),
    (const Size(568, 300), 2.0, true, true),
    (const Size(720, 320), 1.6, false, false),
  ]) {
    final (size, scale, contrast, dark) = test;
    testWidgets(
      'Device choices stay reachable at ${size.width} × ${size.height}, ${scale}x',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final results = <bool?>[];
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('vi'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            scrollBehavior: const ZenScrollBehavior(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                highContrast: contrast,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () async {
                      results.add(
                        await showDialog<bool>(
                          context: context,
                          builder: (_) => const DeviceIntentDialog(
                            name:
                                'Đèn đọc sách cạnh cửa sổ phòng ngủ tầng trên',
                          ),
                        ),
                      );
                    },
                    child: const Text('Mở'),
                  ),
                ),
              ),
            ),
          ),
        );
        for (final label in ['Hủy', 'Tắt', 'Bật']) {
          await tester.tap(find.text('Mở'));
          await tester.pumpAndSettle();
          final dialog = find.byType(DeviceIntentDialog);
          expect(dialog, findsOneWidget);
          expect(
            find.descendant(of: dialog, matching: find.byType(ZenGlassPanel)),
            findsOneWidget,
          );
          if (contrast) {
            expect(
              find.descendant(
                of: dialog,
                matching: find.byType(BackdropFilter),
              ),
              findsNothing,
            );
          }
          if (size.height > size.width) {
            for (final decision in ['Hủy', 'Tắt', 'Bật']) {
              expect(find.text(decision).hitTestable(), findsOneWidget);
            }
          } else {
            await tester.ensureVisible(find.text(label));
            await tester.pumpAndSettle();
          }
          expect(find.text(label).hitTestable(), findsOneWidget);
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(dialog, findsNothing);
        }
        expect(results, [null, false, true]);
      },
    );
  }
}
