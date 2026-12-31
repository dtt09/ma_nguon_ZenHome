import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/services/connectivity_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/features/onboarding/ui/onboarding_screen.dart';
import 'package:zenhome_app/features/setup/logic/wifi_setup_wizard_controller.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

class _Offline extends ConnectivityNotifier {
  @override
  Future<bool> checkConnectivity() async {
    state = false;
    return false;
  }
}

void main() {
  testWidgets('Bảng trạng thái ngoại tuyến cho phép mở và nhập biểu mẫu Hub', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [connectivityProvider.overrideWith((ref) => _Offline())],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (_, child) => ConnectivityBannerWrapper(child: child!),
          home: Builder(
            builder: (context) => Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const WifiSetupScreen(),
                    ),
                  ),
                  child: const Text('Mở cấu hình Hub'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Không có kết nối mạng'), findsOneWidget);
    await tester.tap(find.text('Mở cấu hình Hub'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(WifiSetupScreen), findsOneWidget);
    container.read(wifiSetupWizardProvider.notifier).setStep(1);
    await tester.pump();
    final ssid = find.byType(EditableText).first;
    await tester.ensureVisible(ssid);
    await tester.enterText(ssid, 'Nhà thử nghiệm');
    await tester.pump();
    expect(tester.widget<EditableText>(ssid).controller.text, 'Nhà thử nghiệm');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(seconds: 2));
  });

  for (final size in [const Size(320, 640), const Size(640, 320)]) {
    testWidgets('Giới thiệu và thiết lập Wi-Fi ở $size, cỡ chữ 200%', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      Widget host(Widget screen) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('vi'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: screen,
        ),
      );
      await tester.pumpWidget(host(const OnboardingScreen()));
      await tester.pumpAndSettle();
      for (var page = 1; page < 3; page++) {
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Bắt đầu'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Giới thiệu');

      await tester.pumpWidget(host(const WifiSetupScreen()));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Chuẩn bị');
      final controller = container.read(wifiSetupWizardProvider.notifier);
      for (var step = 1; step < 4; step++) {
        controller.setStep(step);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Bước ${step + 1}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
