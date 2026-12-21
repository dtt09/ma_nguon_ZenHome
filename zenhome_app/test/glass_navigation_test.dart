import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';
import 'package:zenhome_app/features/home/ui/home_navigation_dock.dart';
import 'package:zenhome_app/features/settings/ui/appearance_preferences.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

Widget _app(Widget child, {double inset = 0}) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('vi'),
      theme: AppTheme.getLightTheme(AppThemePreset.emeraldZen),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: const TextScaler.linear(2),
          disableAnimations: true,
          viewInsets: EdgeInsets.only(bottom: inset),
        ),
        child: child!,
      ),
      home: child,
    ),
  );
}

void main() {
  testWidgets('Interrupted dock drag settles on the last target in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: HomeTabScaffold(
            pages: [Text('page 0'), Text('page 1'), Text('page 2')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final home = tester.getCenter(find.byIcon(LucideIcons.house));
    final settings = tester.getCenter(find.byIcon(LucideIcons.settings2));
    final indicator = find.byKey(const ValueKey('home-dock-indicator'));
    await tester.tapAt(settings);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 65));
    final returning = await tester.startGesture(tester.getCenter(indicator));
    await returning.moveTo(home - const Offset(45, 0));
    await returning.moveTo(home);
    await tester.pump();
    final releaseX = tester.getCenter(indicator).dx;
    await returning.up();
    await tester.pump();
    expect(tester.getCenter(indicator).dx, closeTo(releaseX, 0.1));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, closeTo(home.dx, 0.1));
    expect(find.text('page 0').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Vietnamese dock selects by tap and drag at 320 dp with large type',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(const HomeTabScaffold(pages: [Text('0'), Text('1'), Text('2')])),
      );
      await tester.pumpAndSettle();
      for (final label in ['Trang chủ', 'Tiện ích', 'Cài đặt']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.tap(find.text('Cài đặt'));
      await tester.pump();
      expect(find.text('2').hitTestable(), findsOneWidget);
      final start = tester.getCenter(find.text('Cài đặt'));
      await tester.dragFrom(
        start,
        tester.getCenter(find.text('Trang chủ')) - start,
      );
      await tester.pumpAndSettle();
      expect(find.text('0').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('appearance choices wrap and retain callbacks at large scale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    ThemeMode? selectedMode;
    String? selectedLanguage;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AppearancePreferences(
              mode: ThemeMode.light,
              language: 'vi',
              onThemeChanged: (value, _) => selectedMode = value,
              onLanguageChanged: (value) => selectedLanguage = value,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tối'));
    await tester.tap(find.text('English'));
    expect(selectedMode, ThemeMode.dark);
    expect(selectedLanguage, 'en');
    expect(tester.takeException(), isNull);
  });

  testWidgets('login can scroll to alternative actions above keyboard', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const LoginScreen(), inset: 240));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, 'test');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).obscureText,
      isTrue,
    );
    final reveal = find.byIcon(LucideIcons.eyeOff);
    await Scrollable.ensureVisible(tester.element(reveal), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(reveal.hitTestable(), findsOneWidget);
    await tester.tap(reveal);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField).last).obscureText,
      isFalse,
    );
    await tester.ensureVisible(find.text('Google'));
    await tester.pumpAndSettle();
    expect(find.text('Google').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
