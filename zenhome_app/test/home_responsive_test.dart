import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/home/ui/device_card.dart';
import 'package:zenhome_app/features/home/ui/room_tab.dart';
import 'package:zenhome_app/features/home/ui/scene_section.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

Widget _homeContent(
  Widget child,
  double scale, {
  bool sliver = false,
  String lang = 'vi',
}) => ProviderScope(
  child: MaterialApp(
    theme: AppTheme.lightTheme,
    locale: Locale(lang),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale), disableAnimations: true),
      child: child!,
    ),
    home: Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: sliver ? child : SliverToBoxAdapter(child: child),
          ),
        ],
      ),
    ),
  ),
);

void main() {
  test('Timer units follow the selected language and amount', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final vi = await AppLocalizations.delegate.load(const Locale('vi'));
    expect(en.uiDurationMinutes(1), '1 minute');
    expect(en.uiDurationMinutes(15), '15 minutes');
    expect(en.uiDurationHours(1), '1 hour');
    expect(en.uiDurationHours(2), '2 hours');
    expect(vi.uiDurationMinutes(1), '1 phút');
    expect(vi.uiDurationHours(2), '2 giờ');
  });

  testWidgets('A device displays the current state, not an action in English', (
    t,
  ) async {
    Widget device(bool on) => DeviceCard(
      deviceName: 'Lamp',
      roomName: 'Study',
      icon: LucideIcons.lightbulb,
      isOn: on,
      showRoomName: false,
      onTap: () {},
    );
    await t.pumpWidget(
      _homeContent(
        Column(children: [device(true), device(false)]),
        1,
        lang: 'en',
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Turn On'), findsNothing);
    expect(find.text('Turn Off'), findsNothing);
  });

  testWidgets('Landscape keeps the first row readable above the dock fade', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(760, 360);
    addTearDown(t.view.reset);
    int taps = 0;
    Widget grid(double scale) => _homeContent(
      SliverDeviceGrid(
        itemCount: 9,
        itemBuilder: (context, i) => DeviceCard(
          key: ValueKey(i),
          deviceName: 'Đèn trần $i',
          roomName: 'Phòng khách',
          showRoomName: false,
          icon: LucideIcons.lightbulb,
          isOn: i == 0,
          isCooldown: i == 1,
          lockedUntil: i == 5
              ? DateTime.now().add(const Duration(seconds: 15))
              : null,
          onTap: () => taps++,
        ),
      ),
      scale,
      sliver: true,
    );
    await t.pumpWidget(grid(1));
    await t.pump();
    Rect tile(int i) => t.getRect(find.byKey(ValueKey(i)));
    expect(tile(0).height, inInclusiveRange(48, 72));
    expect(tile(0).top, tile(2).top);
    expect(tile(3).top, greaterThan(tile(0).bottom));
    expect(t.getRect(find.text('Bật').first).bottom, lessThan(tile(0).bottom));
    await t.tap(find.byKey(const ValueKey(0)));
    await t.tap(find.byKey(const ValueKey(1)));
    expect(taps, 1);
    t.view.physicalSize = const Size(640, 320);
    await t.pumpWidget(grid(2));
    await t.pump();
    expect(tile(1).top, greaterThan(tile(0).bottom));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  const deviceName = 'Đèn đọc sách bên cửa sổ trong phòng sinh hoạt chung';
  const roomName = 'Phòng sinh hoạt chung của gia đình';
  for (final layout in [(320.0, 2.0, 1), (390.0, 1.0, 2), (840.0, 1.0, 4)]) {
    testWidgets('Lưới thiết bị rộng ${layout.$1} ở cỡ chữ ${layout.$2}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(layout.$1, 900);
      addTearDown(tester.view.reset);
      int taps = 0;
      await tester.pumpWidget(
        _homeContent(
          SliverDeviceGrid(
            itemCount: 80,
            itemBuilder: (context, index) => DeviceCard(
              key: ValueKey(index),
              deviceName: '$deviceName $index',
              roomName: roomName,
              icon: LucideIcons.lightbulb,
              isOn: false,
              isCooldown: index == 1,
              onTap: () => taps++,
            ),
          ),
          layout.$2,
          sliver: true,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey(79), skipOffstage: false), findsNothing);
      final first = tester.getRect(find.byKey(const ValueKey(0)));
      expect(
        tester.getRect(find.byKey(ValueKey(layout.$3 - 1))).top,
        first.top,
      );
      expect(
        tester.getRect(find.byKey(ValueKey(layout.$3))).top,
        greaterThan(first.bottom),
      );
      await tester.tap(find.byKey(const ValueKey(0)));
      await tester.ensureVisible(find.byKey(const ValueKey(1)));
      await tester.tap(find.byKey(const ValueKey(1)));
      expect(taps, 1);
      if (layout.$3 == 4) {
        await tester.scrollUntilVisible(find.byKey(const ValueKey(79)), 500);
        expect(find.byKey(const ValueKey(79)), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Ngữ cảnh trống trên Trang chủ ở cỡ chữ 200% mở được trình tạo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 720);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _homeContent(const SceneSection(compactWhenEmpty: true), 2),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có ngữ cảnh nào'), findsOneWidget);
    final add = find.byTooltip('Tạo ngữ cảnh mới');
    expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
    final container = ProviderScope.containerOf(tester.element(add));
    final home = container.read(homeConfigProvider).activeConfig;
    home.macAddress = '001122334455';
    home.devices.add(
      DeviceConfig(
        id: 'light',
        pin: 1,
        room: 'Phòng khách',
        name: 'Đèn',
        icon: 'light',
      ),
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    final actions = find.byWidgetPredicate(
      (widget) => widget is ListView && widget.scrollDirection == Axis.vertical,
    );
    final enable = find.text('BẬT');
    await tester.dragUntilVisible(enable, actions, const Offset(0, -140));
    await Scrollable.ensureVisible(tester.element(enable), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(enable);
    await tester.pumpAndSettle();
    expect(find.text('1/1 thiết bị'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Phòng và ngữ cảnh tiếng Việt ở cỡ chữ 200%', (tester) async {
    const sceneName = 'Đọc sách cùng gia đình trước giờ đi ngủ';
    SharedPreferences.setMockInitialValues({
      'custom_scenes_data_guest': jsonEncode([
        {
          'id': 'night',
          'name': sceneName,
          'actions': {'light': 'on'},
        },
      ]),
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _homeContent(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: RoomTabWidget(
                roomCode: roomName,
                isSelected: true,
                onTap: () {},
              ),
            ),
            const SceneSection(),
          ],
        ),
        2,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(sceneName), findsOneWidget);
    expect(tester.widget<Text>(find.text(sceneName)).maxLines, 2);
    expect(
      find.ancestor(of: find.text(sceneName), matching: find.byType(FittedBox)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
