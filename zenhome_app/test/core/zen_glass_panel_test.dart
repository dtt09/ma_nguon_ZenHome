import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_glass_preference.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/settings/ui/appearance_preferences.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

Future<void> _show(
  WidgetTester t, {
  bool reduced = false,
  bool contrast = false,
  bool dark = false,
}) async {
  await t.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: const Locale('vi'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: reduced, highContrast: contrast),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => ListView(
            children: [
              TextButton(
                onPressed: () => AppSheet.show<void>(
                  context,
                  (ctx) => AppSheet(
                    title: 'Bảng thứ nhất',
                    child: Column(
                      children: [
                        const TextField(key: ValueKey('draft')),
                        const ZenSurface(
                          tier: ZenSurfaceTier.frostedOverlay,
                          child: Text('Lớp con'),
                        ),
                        TextButton(
                          onPressed: () => AppSheet.show<void>(
                            ctx,
                            (_) => const AppSheet(
                              title: 'Bảng thứ hai',
                              child: Text('Xong'),
                            ),
                          ),
                          child: const Text('Tiếp'),
                        ),
                      ],
                    ),
                  ),
                ),
                child: const Text('Mở'),
              ),
              const ZenSurface(
                tier: ZenSurfaceTier.dockOpaque,
                child: Text('Thanh điều hướng'),
              ),
              const ZenSurface(
                tier: ZenSurfaceTier.frostedOverlay,
                child: Text('Trong danh sách'),
              ),
              AppearancePreferences(
                mode: ThemeMode.system,
                language: 'vi',
                onLanguageChanged: (_) {},
                onThemeChanged: (_, _) {},
              ),
              for (var i = 0; i < 80; i++) ZenSurface(child: Text('Đèn $i')),
            ],
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ZenGlassPreference.shared.setEnabled(true);
  });
  final filters = find.byType(BackdropFilter, skipOffstage: false);

  testWidgets(
    'one clipped backdrop on the top sheet only, never during entrance',
    (t) async {
      await _show(t);
      expect(filters, findsNothing);
      await t.tap(find.text('Mở'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 40));
      expect(filters, findsNothing);
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      expect(
        find.ancestor(of: filters, matching: find.byType(ClipRRect)),
        findsWidgets,
      );
      expect(
        t.getSize(filters).height,
        lessThan(t.getSize(find.byType(Scaffold)).height),
      );
      await t.tap(find.text('Tiếp'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(filters, findsNothing);
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(AppSheet, 'Bảng thứ hai'),
          matching: filters,
        ),
        findsOneWidget,
      );
      Navigator.of(t.element(find.text('Xong'))).pop();
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      Navigator.of(t.element(find.text('Bảng thứ nhất'))).pop();
      await t.pump();
      expect(filters, findsNothing);
      await t.pumpAndSettle();
      expect(filters, findsNothing);
    },
  );

  testWidgets(
    'keyboard and preference changes preserve the same editable state',
    (t) async {
      await _show(t, dark: true);
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      const message = 'Đèn bàn làm việc';
      await t.enterText(find.byType(TextField), message);
      final state = t.state<EditableTextState>(find.byType(EditableText));
      expect(filters, findsOneWidget);
      addTearDown(t.view.resetViewInsets);
      t.view.viewInsets = const FakeViewPadding(bottom: 170);
      await t.pumpAndSettle();
      expect(filters, findsNothing);
      t.view.resetViewInsets();
      await t.pumpAndSettle();
      expect(filters, findsOneWidget);
      await ZenGlassPreference.shared.setEnabled(false);
      await t.pumpAndSettle();
      expect(filters, findsNothing);
      expect(
        t.state<EditableTextState>(find.byType(EditableText)),
        same(state),
      );
      expect(state.widget.controller.text, message);
      expect(state.widget.focusNode.hasFocus, isTrue);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final mode in ['contrast', 'motion']) {
    testWidgets('$mode accessibility setting uses opaque surfaces', (t) async {
      await _show(t, contrast: mode == 'contrast', reduced: mode == 'motion');
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      expect(find.text('Bảng thứ nhất'), findsOneWidget);
      expect(filters, findsNothing);
    });
  }

  testWidgets(
    'the switch persists the choice and a stale load cannot overwrite it',
    (t) async {
      await _show(t);
      await t.tap(find.byKey(const ValueKey('settings-glass')));
      await t.pumpAndSettle();
      expect(ZenGlassPreference.shared.value, isFalse);
      final saved = ZenGlassPreference();
      await saved.restore();
      expect(saved.value, isFalse);
      final restore = saved.restore();
      await saved.setEnabled(true);
      await restore;
      expect(saved.value, isTrue);
      saved.dispose();
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      expect(filters, findsNothing);
    },
  );

  testWidgets(
    'bounded sheet still exposes every setting at 200% with a keyboard',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              viewInsets: const EdgeInsets.only(bottom: 190),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: AppearancePreferences(
                mode: ThemeMode.system,
                language: 'vi',
                onLanguageChanged: (_) {},
                onThemeChanged: (_, _) {},
                onPresetChanged: (_) {},
                preset: AppThemePreset.emeraldZen,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      for (final target in [
        find.text('English'),
        find.byKey(const ValueKey('settings-glass')),
        find.text('Titanium'),
      ]) {
        await t.ensureVisible(target);
        await t.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    },
  );
}
