import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/luxury_slider.dart';
import 'package:zenhome_app/features/home/ui/components/adaptive_home_header.dart';
import 'package:zenhome_app/features/home/ui/components/home_icons.dart';
import 'package:zenhome_app/features/home/ui/components/scene_editor_controls.dart';
import 'package:zenhome_app/features/home/ui/components/scene_shortcuts.dart';
import 'package:zenhome_app/features/home/ui/components/timer_duration_picker.dart';
import 'package:zenhome_app/features/home/ui/room_tab.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

Widget _screen(
  Widget content, {
  double scale = 1,
  String language = 'vi',
  bool dark = false,
}) => MaterialApp(
  theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
  locale: Locale(language),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: content,
    ),
  ),
);

void _size(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 760);
  addTearDown(tester.view.reset);
}

SceneShortcutTile _scene(
  String name, {
  VoidCallback? run,
  VoidCallback? options,
}) => SceneShortcutTile(
  key: ValueKey(name),
  name: name,
  icon: LucideIcons.bookOpen,
  tint: Colors.teal,
  isShared: true,
  actionCount: 2,
  onRun: run ?? () {},
  onOptions: options ?? () {},
);

void main() {
  for (final (width, scale, retry, stacked) in [
    (360.0, 1.0, false, false),
    (320.0, 2.0, false, true),
    (320.0, 2.0, true, true),
  ]) {
    testWidgets('Nhà và Hub ở $width dp, chữ $scale, thử lại $retry', (
      tester,
    ) async {
      _size(tester, width);
      var presses = 0;
      await tester.pumpWidget(
        _screen(
          HomeStatusRow(
            home: const SizedBox(height: 48, child: Text('Nhà mẫu')),
            connection: const Text('Hub · Trực tuyến'),
            retry: retry
                ? IconButton(
                    icon: const Icon(LucideIcons.refreshCw),
                    onPressed: () => presses++,
                  )
                : null,
          ),
          scale: scale,
        ),
      );
      await tester.pumpAndSettle();
      final title = tester.getRect(find.text('Nhà mẫu'));
      final status = tester.getRect(find.text('Hub · Trực tuyến'));
      expect(status.top >= title.bottom, stacked);
      expect(
        status.right,
        lessThanOrEqualTo(width - 20 - (retry ? 48 : 0) + .01),
      );
      if (retry) {
        await tester.tap(find.byIcon(LucideIcons.refreshCw));
        expect(presses, 1);
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('Icon thiết bị cũ và mới dùng chung ký hiệu', () {
    for (final id in [' FAN ', 'mode_fan_off']) {
      expect(HomeIcons.device(id), LucideIcons.fan);
    }
    for (final id in ['light', 'lightbulb_rounded', 'lamp']) {
      expect(HomeIcons.device(id), LucideIcons.lightbulb);
    }
    expect(HomeIcons.device('water_drop'), LucideIcons.droplet);
    expect(HomeIcons.device('power'), LucideIcons.plugZap);
    expect(HomeIcons.device('other'), LucideIcons.boxes);
    expect(HomeIcons.device(null), LucideIcons.boxes);
  });

  test('Bộ chọn giữ đúng loại thiết bị theo mã cuối của topic', () {
    final devices = [
      DeviceConfig(
        id: 'fan',
        pin: 1,
        room: 'room_1',
        name: 'Quạt',
        icon: 'mode_fan_off',
      ),
      DeviceConfig(
        id: 'lamp',
        pin: 2,
        room: 'room_1',
        name: 'Đèn',
        icon: 'light',
      ),
    ];
    const fan = 'house/hub/room_1/fan', lamp = 'house/hub/room_1/lamp';
    expect(HomeIcons.selection([fan], devices), LucideIcons.fan);
    expect(HomeIcons.selection([lamp], devices), LucideIcons.lightbulb);
    expect(HomeIcons.selection([lamp, fan], devices), LucideIcons.layoutGrid);
    expect(HomeIcons.selection([], devices), LucideIcons.boxes);
    expect(HomeIcons.selection(['removed'], devices), LucideIcons.boxes);
  });

  test('Mã phòng 10 và 11 không dùng nhầm sofa của phòng 1', () {
    expect(RoomTabWidget.iconFor('room_1'), LucideIcons.sofa);
    expect(RoomTabWidget.iconFor('Phòng khách'), LucideIcons.sofa);
    expect(RoomTabWidget.iconFor('room_10'), LucideIcons.footprints);
    expect(RoomTabWidget.iconFor('room_11'), LucideIcons.warehouse);
    expect(RoomTabWidget.iconFor('room_12'), LucideIcons.doorOpen);
    expect(RoomTabWidget.iconFor('Sân thượng'), LucideIcons.house);
    expect(RoomTabWidget.iconFor('Phòng làm việc'), LucideIcons.lampDesk);
    expect(RoomTabWidget.iconFor('Phòng ăn'), LucideIcons.utensilsCrossed);
    expect(RoomTabWidget.iconFor('Hành lang'), LucideIcons.footprints);
  });

  test('Ngữ cảnh giữ biểu tượng đã chọn và đọc được mã cũ', () {
    for (final entry in HomeIcons.scenes.entries) {
      expect(HomeIcons.sceneId(HomeIcons.scene(entry.key)), entry.key);
    }
    IconData preview(String id, String name, List<String> actions) =>
        HomeIcons.scenePreview(
          icon: HomeIcons.scene(id),
          originalId: id,
          name: name,
          actions: actions,
        );
    expect(
      preview('auto_awesome', ' ĐỌC SÁCH ', ['1', '0']),
      LucideIcons.bookOpen,
    );
    expect(preview('auto_awesome', 'Reading', ['1']), LucideIcons.bookOpen);
    expect(preview('auto_awesome', 'Ra ngoài', ['0', '0']), LucideIcons.power);
    expect(preview('nightlight', 'Tắt tất cả', ['0']), LucideIcons.power);
    expect(preview('nightlight', 'Ban đêm', ['1']), LucideIcons.moonStar);
    expect(preview('movie', 'Đọc sách', ['0']), LucideIcons.clapperboard);
    expect(preview('auto_awesome', 'Khác', []), LucideIcons.sparkles);
    expect(preview('nightlight', 'Chúc ngủ ngon', ['0']), LucideIcons.moonStar);
    expect(preview('unknown', 'Reading', ['1']), LucideIcons.sparkles);
  });

  for (final (width, scale) in [(320.0, 2.0), (360.0, 1.0), (412.0, 1.3)]) {
    testWidgets('Hai ngữ cảnh ở $width dp, chữ $scale, menu tách khỏi chạy', (
      tester,
    ) async {
      _size(tester, width);
      final names = ['Đọc sách ở ban công vào mỗi buổi tối', 'Tắt tất cả'];
      int runs = 0, menus = 0;
      await tester.pumpWidget(
        _screen(
          SceneShortcuts(
            count: names.length,
            buildTile: (context, i) =>
                _scene(names[i], run: () => runs++, options: () => menus++),
            onReorder: (_, _) {},
          ),
          scale: scale,
          dark: scale > 1,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final a = tester.getRect(find.byType(SceneShortcutTile).first);
      final b = tester.getRect(find.byType(SceneShortcutTile).last);
      expect(b.right, lessThanOrEqualTo(width - 20 + .01));
      if (width == 320) {
        expect(b.top, greaterThan(a.bottom));
      } else {
        expect(b.top, a.top);
      }
      final more = find.byType(IconButton).first;
      expect(tester.getSize(more).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect((menus, runs), (1, 0));
      await tester.tap(find.text(names.last));
      await tester.pumpAndSettle();
      expect((menus, runs), (1, 1));
    });
  }

  testWidgets('Vuốt qua hai thẻ vừa hàng vẫn chuyển trang', (tester) async {
    _size(tester, 360);
    var page = 0;
    await tester.pumpWidget(
      _screen(
        SizedBox(
          height: 240,
          child: PageView(
            onPageChanged: (value) => page = value,
            children: [
              SceneShortcuts(
                count: 2,
                buildTile: (_, i) => _scene('Cảnh $i'),
                onReorder: (_, _) {},
              ),
              const Text('Trang kế'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(295, 82), const Offset(-255, 0));
    await tester.pumpAndSettle();
    expect(page, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nhấn giữ đổi thứ tự một lần, không kích hoạt ngữ cảnh', (
    tester,
  ) async {
    _size(tester, 360);
    final order = ['A', 'B'];
    var runs = 0;
    await tester.pumpWidget(
      _screen(
        StatefulBuilder(
          builder: (context, change) => SceneShortcuts(
            count: order.length,
            buildTile: (_, i) => _scene(order[i], run: () => runs++),
            onReorder: (from, to) =>
                change(() => order.insert(to, order.removeAt(from))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final start = tester.getCenter(find.byType(SceneShortcutTile).first);
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(start + const Offset(8, 0));
    await tester.pump();
    for (final dx in [28.0, 63.0, 98.0, 124.0, 164.0]) {
      await gesture.moveTo(start + Offset(dx, 0));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(runs, 0);
    expect(order, ['B', 'A']);
    expect(tester.takeException(), isNull);
  });

  for (final (width, scale, lang) in [
    (320.0, 2.0, 'vi'),
    (320.0, 2.0, 'en'),
    (360.0, 1.0, 'vi'),
    (412.0, 1.3, 'vi'),
  ]) {
    testWidgets('Hẹn giờ $lang ở $width dp, chữ $scale giữ đủ 13 mốc', (
      tester,
    ) async {
      _size(tester, width);
      final minutes = ValueNotifier(30);
      addTearDown(minutes.dispose);
      var off = true, custom = 0;
      await tester.pumpWidget(
        _screen(
          StatefulBuilder(
            builder: (context, change) => Column(
              children: [
                TimerActionChoice(
                  turnOff: off,
                  onChanged: (v) => change(() => off = v),
                ),
                TimerDurationPicker(
                  minutes: minutes,
                  label: lang == 'vi'
                      ? 'Thời gian tắt'
                      : 'Time until switched off',
                  onCustom: () => custom++,
                ),
              ],
            ),
          ),
          scale: scale,
          language: lang,
          dark: lang == 'en',
        ),
      );
      await tester.pumpAndSettle();
      Finder key(String id) => find.byKey(ValueKey('timer-$id'));
      Future<void> click(Finder control) async {
        await tester.ensureVisible(control);
        await tester.pumpAndSettle();
        await tester.tap(control);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await click(find.byIcon(LucideIcons.power));
      expect(off, isFalse);
      await click(key('custom'));
      expect(custom, 1);
      for (final n in [5, 15, 30, 60]) {
        expect(
          tester.getSize(key('preset-$n')).shortestSide,
          greaterThanOrEqualTo(48),
        );
      }
      expect(key('preset-10'), findsNothing);
      await click(key('more'));
      for (final n in [
        5,
        10,
        15,
        30,
        45,
        60,
        90,
        120,
        180,
        240,
        360,
        480,
        720,
      ]) {
        expect(key('preset-$n'), findsOneWidget);
      }
      await click(key('preset-90'));
      expect(minutes.value, 90);
      await click(key('more'));
      expect(minutes.value, 90);
      expect(key('preset-90'), findsNothing);
      minutes.value = 1440;
      await tester.pumpAndSettle();
      expect(
        tester.widget<LuxurySlider>(find.byType(LuxurySlider)).max,
        greaterThanOrEqualTo(1440),
      );
      tester.widget<LuxurySlider>(find.byType(LuxurySlider)).onChanged(900);
      await tester.pumpAndSettle();
      expect(tester.widget<LuxurySlider>(find.byType(LuxurySlider)).max, 1440);
      tester.widget<LuxurySlider>(find.byType(LuxurySlider)).onChanged(642);
      await tester.pumpAndSettle();
      expect(tester.widget<LuxurySlider>(find.byType(LuxurySlider)).max, 1440);
      await click(key('preset-5'));
      expect(minutes.value, 5);
      await click(key('preset-30'));
      expect(minutes.value, 30);
      tester.widget<LuxurySlider>(find.byType(LuxurySlider)).onChanged(45.6);
      await tester.pumpAndSettle();
      expect(minutes.value, 46);
      expect(tester.takeException(), isNull);
    });
  }

  for (final lang in ['vi', 'en']) {
    testWidgets('Bảng biểu tượng và lệnh thiết bị $lang, 320 dp ở 200%', (
      tester,
    ) async {
      _size(tester, 320);
      IconData selected = LucideIcons.sparkles;
      String? choice;
      await tester.pumpWidget(
        _screen(
          StatefulBuilder(
            builder: (context, change) => Column(
              children: [
                SceneIconPicker(
                  selected: selected,
                  tint: Colors.amber,
                  onChanged: (next) => change(() => selected = next),
                ),
                const SizedBox(height: 10),
                SceneActionPicker(
                  value: choice,
                  onChanged: (next) => change(() => choice = next),
                ),
              ],
            ),
          ),
          scale: 2,
          language: lang,
          dark: lang == 'en',
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(IconButton), findsNWidgets(14));
      final labels = <String>{};
      for (final entry in HomeIcons.scenes.entries) {
        final icon = find.byKey(ValueKey('scene-icon-${entry.key}'));
        final area = tester.getRect(icon);
        expect(area.shortestSide, greaterThanOrEqualTo(48));
        expect(area.right, lessThanOrEqualTo(300.01));
        final label = tester.widget<IconButton>(icon).tooltip!;
        labels.add(label);
        await tester.ensureVisible(icon);
        await tester.tap(icon);
        await tester.pumpAndSettle();
        expect(selected, entry.value);
        expect(find.text(label), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      expect(labels.length, 14);
      for (final value in ['1', '0', null]) {
        final control = find.byKey(ValueKey('scene-target-${value ?? 'skip'}'));
        await tester.ensureVisible(control);
        await tester.pumpAndSettle();
        await tester.tap(control);
        await tester.pumpAndSettle();
        expect(choice, value);
        expect(tester.takeException(), isNull);
      }
    });
  }
  testWidgets('Danh sách dài cuộn được tới ngữ cảnh cuối', (tester) async {
    _size(tester, 360);
    await tester.pumpWidget(
      _screen(
        SceneShortcuts(
          count: 9,
          buildTile: (_, i) => _scene('Cảnh $i'),
          onReorder: (_, _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Scrollbar), findsOneWidget);
    expect(find.text('Cảnh 8'), findsNothing);
    for (
      int i = 0;
      i < 6 && find.text('Cảnh 8').hitTestable().evaluate().isEmpty;
      i++
    ) {
      await tester.dragFrom(const Offset(300, 80), const Offset(-260, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text('Cảnh 8').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
