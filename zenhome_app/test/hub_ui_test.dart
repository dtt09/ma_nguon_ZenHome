import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/feedback/ui/bug_report_dialog.dart';
import 'package:zenhome_app/features/settings/ui/esp_ota_dialog.dart';
import 'package:zenhome_app/features/settings/ui/hub_reconfig_screen.dart';
import 'package:zenhome_app/features/settings/ui/wifi_picker_bottom_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'support/home_lab.dart';

void main() {
  prepareHomeTests();
  testWidgets(
    'Empty network scan has an accessible message and does not select a network',
    (tester) async {
      final lab = HomeLab();
      await lab.show(
        tester,
        Align(
          alignment: Alignment.bottomCenter,
          child: WifiPickerBottomSheet(
            wifiList: const [],
            onWifiSelected: (_) => fail('Unexpected selection'),
          ),
        ),
        size: const Size(320, 640),
        scale: 2,
      );
      expect(find.byType(EmptyState), findsOneWidget);
      await lab.close(tester);
    },
  );
  testWidgets(
    'Hub configuration validates missing Wi-Fi locally and conceals credentials',
    (tester) async {
      final lab = HomeLab();
      await lab.show(
        tester,
        const HubReconfigScreen(),
        scale: 1.5,
        size: const Size(360, 640),
      );
      final fields = tester.widgetList<EditableText>(find.byType(EditableText));
      expect(fields.where((t) => t.obscureText), hasLength(3));
      final button = find.byType(PrimaryButton).last;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final name = tester.widget<TextField>(find.byType(TextField).first);
      expect(name.decoration?.errorText, isNotNull);
      expect(lab.mqtt.published, isEmpty);
      await lab.close(tester);
    },
  );
  testWidgets(
    'Feedback has inline validation and never sends an empty report',
    (tester) async {
      final lab = HomeLab();
      await lab.show(
        tester,
        const Align(
          alignment: Alignment.bottomCenter,
          child: BugReportDialog(),
        ),
        size: const Size(360, 640),
        dark: true,
      );
      final submit = find.byType(PrimaryButton);
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Nhập tiêu đề cho báo cáo.'), findsOneWidget);
      expect(find.text('Mô tả sự cố bạn gặp phải.'), findsOneWidget);
      await lab.close(tester);
    },
  );
  for (final role in ['member', 'owner']) {
    testWidgets('Hub update stops before any requests when offline as $role', (
      tester,
    ) async {
      final lab = HomeLab(online: false);
      lab.home.activeConfig.role = role;
      await lab.show(
        tester,
        Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => EspOtaDialog.startOtaProcess(
              context,
              ref,
              lab.home.activeConfig,
            ),
            child: const Text('Check'),
          ),
        ),
      );
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          role == 'owner' ? 'Hub đang ngoại tuyến' : 'Từ chối quyền truy cập',
        ),
        findsWidgets,
      );
      expect(lab.mqtt.published, isEmpty);
      expect(lab.network.commands, isEmpty);
      await lab.close(tester);
    });
  }
}
