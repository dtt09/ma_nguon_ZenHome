import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/home/ui/components/home_connection_status.dart';
import 'package:zenhome_app/features/home/ui/dashboard_screen.dart';
import 'package:zenhome_app/features/home/ui/device_card.dart';
import 'support/home_lab.dart';

void main() {
  prepareHomeTests();
  test('connection indicator uses pairing and the actual route', () {
    for (final sample in [
      (false, true, true, true, ConnectionKind.unlinked),
      (true, true, true, true, ConnectionKind.lan),
      (true, false, true, true, ConnectionKind.ble),
      (true, false, false, true, ConnectionKind.cloud),
      (true, false, false, false, ConnectionKind.offline),
    ]) {
      expect(
        resolveHomeConnection(
          linked: sample.$1,
          lan: sample.$2,
          local: sample.$3,
          cloud: sample.$4,
        ),
        sample.$5,
      );
    }
  });
  testWidgets('two taps send one request and wait for a confirmed state', (
    tester,
  ) async {
    final lab = HomeLab()..setState('light', false);
    await lab.show(tester, const DashboardScreen());
    final target = find.text('Đèn bàn');
    await tester.tap(target);
    await tester.tap(target);
    await tester.pump();
    expect(lab.network.commands, [('light', '1')]);
    expect(find.text('Đang xử lý'), findsOneWidget);
    expect(lab.container.read(globalDeviceStatesProvider)['light'], isFalse);
    lab.network.confirm.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Bật'), findsOneWidget);
    expect(lab.container.read(pendingDeviceOperationsProvider), isEmpty);
    expect(lab.mqtt.published, isEmpty);
    await lab.close(tester);
  });
  for (final action in [('Bật', '1'), ('Tắt', '0'), ('Hủy', null)]) {
    testWidgets('unknown state requires an explicit choice, ${action.$1}', (
      tester,
    ) async {
      final lab = HomeLab();
      await lab.show(tester, const DashboardScreen());
      expect(find.text('Chưa rõ'), findsOneWidget);
      await tester.tap(find.text('Đèn bàn'));
      await tester.pumpAndSettle();
      expect(find.byType(DeviceIntentDialog), findsOneWidget);
      expect(lab.network.commands, isEmpty);
      await tester.tap(
        find.descendant(
          of: find.byType(DeviceIntentDialog),
          matching: find.text(action.$1),
        ),
      );
      await tester.pumpAndSettle();
      expect(lab.network.commands, [
        if (action.$2 != null) ('light', action.$2!),
      ]);
      lab.network.confirm.complete(true);
      await tester.pumpAndSettle();
      await lab.close(tester);
    });
  }
  testWidgets('a received update invalidates an open intent dialog', (
    tester,
  ) async {
    final lab = HomeLab();
    await lab.show(tester, const DashboardScreen());
    await tester.tap(find.text('Đèn bàn'));
    await tester.pumpAndSettle();
    lab.setState('light', true);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(DeviceIntentDialog),
        matching: find.text('Tắt'),
      ),
    );
    await tester.pumpAndSettle();
    expect(lab.network.commands, isEmpty);
    expect(lab.mqtt.published, isEmpty);
    await lab.close(tester);
  });
  testWidgets('a 30-second relay lock prevents commands and clears on expiry', (
    tester,
  ) async {
    final lab = HomeLab()..setState('light', true);
    await lab.show(tester, const DashboardScreen());
    lab.mqtt.alarms.add({'pin': 2});
    await tester.pump();
    await tester.pump();
    expect(find.byType(AdminWarningBanner), findsOneWidget);
    expect(
      tester.widget<DeviceCard>(find.byType(DeviceCard)).visualState,
      DeviceVisualState.locked,
    );
    await tester.tap(find.text('Đèn bàn'));
    await tester.pump();
    expect(lab.network.commands, isEmpty);
    await tester.pump(const Duration(seconds: 29));
    expect(find.byType(AdminWarningBanner), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(AdminWarningBanner), findsNothing);
    expect(lab.network.commands, isEmpty);
    await lab.close(tester);
  });
  testWidgets(
    'offline values are display only and the connection sheet opens',
    (tester) async {
      final lab = HomeLab(online: false)..setState('light', true);
      await lab.show(tester, const DashboardScreen());
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(find.text('Bật (lần cuối)'), findsOneWidget);
      await tester.tap(find.text('Đèn bàn'));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheet), findsOneWidget);
      expect(lab.network.commands, isEmpty);
      expect(lab.mqtt.published, isEmpty);
      await lab.close(tester);
    },
  );
  testWidgets(
    'restricted card is read only and room text appears only in All',
    (tester) async {
      final lab = HomeLab();
      lab.home.activeConfig
        ..role = 'member'
        ..allowedDevices = ['fan'];
      await lab.show(
        tester,
        const DashboardScreen(),
        scale: 1.8,
        size: const Size(360, 820),
        dark: true,
      );
      final card = find.byType(DeviceCard).first;
      expect(
        find.descendant(of: card, matching: find.text('Phòng khách')),
        findsNothing,
      );
      expect(
        tester.widget<DeviceCard>(card).visualState,
        DeviceVisualState.restricted,
      );
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pump();
      expect(lab.network.commands, isEmpty);
      expect(find.byType(DeviceIntentDialog), findsNothing);
      await tester.ensureVisible(find.text('Tất cả'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tất cả'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.text('Phòng khách')),
        findsOneWidget,
      );
      await lab.close(tester);
    },
  );
}
