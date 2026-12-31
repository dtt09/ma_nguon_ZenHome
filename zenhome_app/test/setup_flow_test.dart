import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/admin/ui/device_mapping_screen.dart';
import 'package:zenhome_app/features/setup/logic/wifi_setup_wizard_controller.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';
import 'support/home_lab.dart';

class _FakeWizard extends WifiSetupWizardController {
  _FakeWizard(super.ref);
  int starts = 0, cancels = 0;
  String? ssid;
  String? server;
  @override
  Future<void> executePairingWorkflow({
    required String wifiSsid,
    required String wifiPass,
    required String adminPass,
    required String mqttServer,
    required String mqttUser,
    required String mqttPass,
    required String defaultServer,
    String? targetHomeId,
  }) async {
    starts++;
    ssid = wifiSsid;
    server = mqttServer;
    state = state.copyWith(
      currentStep: 2,
      pairingProgress: .75,
      pairingFailed: false,
      remainingTimeoutSeconds: 124,
      detectedEspMac: '00:00:00:00:00:00',
    );
  }

  void fail() {
    state = state.copyWith(
      currentStep: 2,
      pairingFailed: true,
      pairingErrorMessage: 'Đã xảy ra lỗi: internal sample token',
    );
  }

  @override
  Future<void> cancelSetupWorkflow() async {
    cancels++;
  }
}

Future<void> _tap(WidgetTester t, Finder target) async {
  // A focused text field can scroll to its caret on the next frame.
  await t.pumpAndSettle();
  await Scrollable.ensureVisible(t.element(target), alignment: .5);
  await t.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  await t.tap(target);
  await t.pumpAndSettle();
}

Future<_FakeWizard> _open(
  WidgetTester t,
  HomeLab lab, {
  double scale = 1,
}) async {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('wifi_iot');
  messenger.setMockMethodCallHandler(
    channel,
    (call) async => call.method == 'getSSID' ? 'Wi-Fi mẫu' : true,
  );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  await lab.show(
    t,
    const SizedBox(),
    size: const Size(320, 640),
    scale: scale,
    dark: true,
  );
  late _FakeWizard wizard;
  t
      .state<NavigatorState>(find.byType(Navigator))
      .push(
        MaterialPageRoute<void>(
          builder: (_) => ProviderScope(
            overrides: [
              wifiSetupWizardProvider.overrideWith(
                (ref) => wizard = _FakeWizard(ref),
              ),
            ],
            child: const WifiSetupScreen(),
          ),
        ),
      );
  await t.pumpAndSettle();
  expect(find.text('Bước 1 / 4'), findsOneWidget);
  expect(find.byType(PrimaryButton), findsOneWidget);
  wizard.setStep(1);
  await t.pumpAndSettle();
  return wizard;
}

void main() {
  prepareHomeTests();
  testWidgets(
    'Wi-Fi setup highlights invalid fields and keeps the MQTT draft collapsed',
    (t) async {
      final lab = HomeLab();
      final wizard = await _open(t, lab, scale: 2);
      expect(find.byType(TextField), findsNWidgets(4));
      await _tap(t, find.text('Máy chủ MQTT nâng cao'));
      expect(find.byType(TextField), findsNWidgets(7));
      await t.enterText(find.byType(TextField).at(4), 'sample.invalid');
      await _tap(t, find.text('Máy chủ MQTT nâng cao'));
      t.view.viewInsets = const FakeViewPadding(bottom: 248);
      await t.pump();
      final send = find.byKey(const ValueKey('start-pairing'));
      await _tap(t, send);
      expect(find.text('Nhập tên Wi-Fi của nhà bạn.'), findsOneWidget);
      await t.enterText(find.byType(TextField).first, '  Nhà mẫu  ');
      await _tap(t, send);
      expect(find.text('Nhập mật khẩu quản trị.'), findsOneWidget);
      await t.enterText(find.byType(TextField).at(2), 'demo');
      await t.enterText(find.byType(TextField).at(3), 'different');
      await _tap(t, send);
      expect(find.text('Mật khẩu nhập lại chưa khớp.'), findsOneWidget);
      expect(wizard.starts, 0);
      await t.enterText(find.byType(TextField).at(3), 'demo');
      await _tap(t, send);
      expect(wizard.starts, 1);
      expect(wizard.ssid, 'Nhà mẫu');
      expect(wizard.server, 'sample.invalid');
      expect(find.text('Còn lại 02:04'), findsOneWidget);
      wizard.fail();
      await t.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.textContaining('internal sample token'), findsNothing);
      await _tap(t, find.text('Sửa thông tin Wi-Fi'));
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        '  Nhà mẫu  ',
      );
      await lab.close(t);
    },
  );

  testWidgets('only a confirmed back action cancels an active pairing', (
    t,
  ) async {
    final lab = HomeLab();
    final wizard = await _open(t, lab, scale: 1.5);
    wizard.setStep(2);
    await t.pumpAndSettle();
    await _tap(t, find.byType(BackButton));
    await _tap(t, find.text('Tiếp tục ghép nối'));
    expect(wizard.cancels, 0);
    expect(find.byType(WifiSetupScreen), findsOneWidget);
    await _tap(t, find.byType(BackButton));
    await _tap(t, find.text('Hủy ghép nối'));
    expect(wizard.cancels, 1);
    expect(find.byType(WifiSetupScreen), findsNothing);
    await lab.close(t);
  });

  testWidgets(
    'the completion shortcut cannot replace the mapping route twice',
    (t) async {
      final lab = HomeLab();
      final wizard = await _open(t, lab);
      wizard.setStep(3);
      await t.pump();
      await _tap(t, find.text('Thiết lập rơ-le'));
      expect(find.byType(DeviceMappingScreen), findsOneWidget);
      final first = t.element(find.byType(DeviceMappingScreen));
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
      expect(t.element(find.byType(DeviceMappingScreen)), same(first));
      await lab.close(t);
    },
  );
}
