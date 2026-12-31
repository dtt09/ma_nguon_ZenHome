import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/home/ui/scene_section.dart';
import 'package:zenhome_app/features/home/ui/scenes_screen.dart';
import 'package:zenhome_app/features/home/ui/schedule_section.dart';
import 'package:zenhome_app/features/home/ui/timer_section.dart';
import 'package:zenhome_app/features/notifications/ui/notification_history_screen.dart';
import 'support/home_lab.dart';

const _topic = 'guest/sample/room_1/light';
Map<String, Object> _saved() => {
  'custom_scenes_data_guest': jsonEncode([
    {
      'id': 'home',
      'name': 'Về nhà',
      'order': 0,
      'iconName': 'home_filled',
      'actions': {_topic: '1'},
    },
  ]),
  'timer_history_data_guest': jsonEncode([
    {
      'id': 't1',
      'topic': _topic,
      'minutes': 30,
      'timeStr': '06:30',
      'status': 'active',
      'action': 'timer_off',
      'targetTime': DateTime.now().millisecondsSinceEpoch + 872000,
      'isShared': false,
    },
  ]),
  'schedules_data_guest': jsonEncode([
    {
      'id': 's1',
      'topics': [_topic],
      'timeOn': '06:30',
      'timeOff': '07:00',
      'days': [true, true, true, true, true, false, false],
      'isActive': true,
      'isShared': false,
    },
  ]),
};
Future<void> _scroll(WidgetTester t, Finder target, {int tab = 1}) async {
  final list = find.byKey(PageStorageKey('utilities-scroll-$tab'));
  for (var i = 0; i < 14 && target.hitTestable().evaluate().isEmpty; i++) {
    await t.drag(list, const Offset(0, -226));
    await t.pumpAndSettle();
  }
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  prepareHomeTests();
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Offline lists stay scrollable at ${scale}x. All mutations are disabled',
      (t) async {
        final lab = HomeLab(online: false, preferences: _saved());
        await lab.show(
          t,
          const ScenesScreen(),
          size: const Size(320, 640),
          scale: scale,
          dark: scale > 1,
        );
        expect(find.byType(OfflineBanner), findsOneWidget);
        expect(find.text('Kết nối lại'), findsOneWidget);
        await _scroll(t, find.byType(SceneCard), tab: 0);
        expect(t.widget<SceneCard>(find.byType(SceneCard)).onRun, isNull);
        final automation = find.text('Tự động hóa').first;
        await t.ensureVisible(automation);
        await t.pumpAndSettle();
        await t.tap(automation);
        await t.pumpAndSettle();
        await _scroll(t, find.byType(TimerTile));
        expect(t.widget<TimerTile>(find.byType(TimerTile)).onCancel, isNull);
        expect(find.byKey(const ValueKey('start-countdown')), findsNothing);
        await _scroll(t, find.byType(ScheduleTile));
        final schedule = t.widget<ScheduleTile>(find.byType(ScheduleTile));
        expect(schedule.onToggle, isNull);
        expect(schedule.onEdit, isNull);
        expect(schedule.onDelete, isNull);
        expect(schedule.days, 'T2 – T6');
        await t.tap(find.byType(ScheduleTile));
        await t.pumpAndSettle();
        expect(find.byType(AppSheet), findsOneWidget);
        expect(find.textContaining('Giờ bật'), findsOneWidget);
        expect(lab.mqtt.published, isEmpty);
        expect(lab.network.commands, isEmpty);
        await lab.close(t);
      },
    );
  }

  testWidgets('A scene cannot run twice during the cooldown', (t) async {
    final lab = HomeLab(preferences: _saved());
    await lab.show(t, const ScenesScreen());
    lab.network.confirm.complete(true);
    final button = find.text('Chạy');
    await t.tap(button);
    await t.tap(button);
    await t.pump(const Duration(milliseconds: 80));
    expect(lab.network.commands, [('light', '1')]);
    expect(lab.mqtt.published, isEmpty);
    await t.pump(const Duration(seconds: 5));
    await lab.close(t);
  });

  testWidgets(
    'A double tap submits exactly one timer and preserves the MQTT payload',
    (t) async {
      final lab = HomeLab();
      final gate = Completer<bool>();
      lab.mqtt.pending = gate;
      await lab.show(t, const SingleChildScrollView(child: TimerSection()));
      final start = find.byKey(const ValueKey('start-countdown'));
      await t.ensureVisible(start);
      await t.pumpAndSettle();
      await t.tap(start);
      await t.tap(start);
      await t.pump();
      expect(lab.mqtt.published, hasLength(1));
      expect(lab.mqtt.published.single.$1, endsWith('/timer_on'));
      expect(lab.mqtt.published.single.$2, '30');
      gate.complete(true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(TimerTile), findsOneWidget);
      await lab.close(t);
    },
  );

  testWidgets('Only the active countdown repaints. The list stays mounted', (
    t,
  ) async {
    final lab = HomeLab(preferences: _saved());
    await lab.show(t, const SingleChildScrollView(child: TimerSection()));
    final header = t.widget<SectionHeader>(find.byType(SectionHeader).first);
    final active = t.state(find.byType(TimerTile));
    await t.pump(const Duration(seconds: 3));
    expect(
      t.widget<SectionHeader>(find.byType(SectionHeader).first),
      same(header),
    );
    expect(t.state(find.byType(TimerTile)), same(active));
    await lab.close(t);
  });

  testWidgets(
    'Switching a schedule preserves its topics, times and weekday mask',
    (t) async {
      final lab = HomeLab(preferences: _saved());
      await lab.show(
        t,
        const SingleChildScrollView(child: ScheduleSection()),
        size: const Size(360, 640),
      );
      final tile = find.byType(ScheduleTile);
      expect(t.widget<ScheduleTile>(tile).active, isTrue);
      await t.tap(find.descendant(of: tile, matching: find.byType(Switch)));
      await t.pumpAndSettle();
      expect(lab.mqtt.published, [
        ('$_topic/schedule', 's1|06:30|07:00|1111100|0'),
      ]);
      expect(t.widget<ScheduleTile>(tile).active, isFalse);
      await lab.close(t);
    },
  );
  testWidgets(
    'Schedule editor previews an overnight duration. Dismissing sends nothing',
    (t) async {
      final lab = HomeLab();
      await lab.show(
        t,
        const SingleChildScrollView(child: ScheduleSection()),
        size: const Size(320, 640),
        scale: 2,
      );
      await t.tap(find.byKey(const ValueKey('add-schedule')));
      await t.pumpAndSettle();
      expect(find.textContaining('Thời lượng'), findsOneWidget);
      expect(find.textContaining('12 giờ'), findsOneWidget);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(lab.mqtt.published, isEmpty);
      await lab.close(t);
    },
  );
  testWidgets(
    'Filtering notifications distinguishes a critical item and an empty tab',
    (t) async {
      final lab = HomeLab();
      final now = DateTime.now().millisecondsSinceEpoch;
      lab.news.replace([
        {
          'title': 'Khóa rơ-le',
          'body': 'Kiểm tra thiết bị',
          'timestamp': now,
          'homeId': 'guest',
          'category': 'important',
          'isRead': false,
        },
        {
          'title': 'Bật đèn',
          'body': 'Theo lịch',
          'timestamp': now - 86400000,
          'homeId': 'guest',
          'category': 'schedule',
          'isRead': true,
        },
      ]);
      await lab.show(t, const NotificationHistoryScreen(), dark: true);
      expect(find.text('Hôm nay'), findsOneWidget);
      expect(find.text('Hôm qua'), findsOneWidget);
      await t.tap(find.text('Quan trọng').first);
      await t.pumpAndSettle();
      expect(
        find.textContaining('Khóa rơ-le', findRichText: true),
        findsOneWidget,
      );
      expect(find.textContaining('Bật đèn', findRichText: true), findsNothing);
      await t.tap(find.text('Cập nhật').first);
      await t.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(
        find.textContaining('Khóa rơ-le', findRichText: true),
        findsNothing,
      );
      await lab.close(t);
    },
  );
}
