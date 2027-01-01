import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/features/home/ui/dashboard_screen.dart';
import 'package:zenhome_app/features/home/ui/device_card.dart';
import 'package:zenhome_app/features/home/ui/home_information_bar.dart';
import 'package:zenhome_app/features/home/ui/home_navigation_dock.dart';
import 'package:zenhome_app/features/settings/ui/settings_screen.dart';

import 'support/home_lab.dart';

void main() {
  prepareHomeTests();
  setUpAll(() async {
    // Ahem uses square glyphs, which cannot verify wrapping of Vietnamese names.
    final fonts = FontLoader('Be Vietnam Pro');
    for (final face in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      fonts.addFont(rootBundle.load('assets/fonts/BeVietnamPro-$face.ttf'));
    }
    await fonts.load();
  });
  testWidgets(
    'settings stay lazy and retain their list position after returning home',
    (t) async {
      final lab = HomeLab();
      final key = GlobalKey();
      await lab.show(
        t,
        HomeTabScaffold(
          pages: [
            const Text('Trang đầu'),
            const Text('Thứ hai'),
            SettingsScreen(key: key),
          ],
        ),
        size: const Size(360, 760),
      );
      expect(key.currentState, isNull);
      await t.tap(find.byIcon(LucideIcons.settings2));
      await t.pumpAndSettle();
      final settings = key.currentState;
      expect(settings, isNotNull);
      final list = find.byKey(const PageStorageKey('settings-scroll'));
      await t.drag(list, const Offset(0, -240));
      await t.pumpAndSettle();
      double offset() => t
          .state<ScrollableState>(
            find.descendant(of: list, matching: find.byType(Scrollable)).first,
          )
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(0));
      await t.tap(
        find.descendant(
          of: find.byType(HomeNavigationDock),
          matching: find.byIcon(LucideIcons.house),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Trang đầu').hitTestable(), findsOneWidget);
      expect(key.currentState, same(settings));
      await t.tap(find.byIcon(LucideIcons.settings2));
      await t.pumpAndSettle();
      expect(key.currentState, same(settings));
      expect(offset(), closeTo(before, .5));
      await lab.close(t);
    },
  );

  testWidgets(
    '320 by 568 keeps sort and the first device clear of both edge fades',
    (t) async {
      final lab = HomeLab();
      lab.setState('light', true);
      await lab.show(
        t,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(padding: const EdgeInsets.only(top: 32, bottom: 48)),
            child: const HomeTabScaffold(
              information: HomeInformationBar(),
              pages: [DashboardScreen(), SizedBox(), SizedBox()],
            ),
          ),
        ),
        size: const Size(320, 568),
        scale: 1.3,
      );
      final house = find.byKey(const ValueKey('current_home_button'));
      final status = find.byKey(const ValueKey('hub_connection_button'));
      final sort = find.byTooltip('Sắp xếp');
      final dock = find.byKey(const ValueKey('home_bottom_tabs'));
      final tile = find.byType(DeviceCard).first;
      expect(t.getCenter(house).dy, closeTo(t.getCenter(status).dy, 1));
      expect(t.getSize(status).height, greaterThanOrEqualTo(48));
      expect(t.getSize(sort).shortestSide, greaterThanOrEqualTo(48));
      expect(
        t.getBottomLeft(sort).dy,
        lessThanOrEqualTo(t.getTopLeft(tile).dy),
      );
      expect(
        t.getBottomLeft(tile).dy,
        lessThanOrEqualTo(t.getTopLeft(dock).dy - 24),
      );
      expect(t.getBottomLeft(dock).dy, lessThanOrEqualTo(568 - 48));
      await t.tap(sort);
      await t.pumpAndSettle();
      // The checked menu entry owns the tap. Its ListTile ignores pointers.
      final byName = find.ancestor(
        of: find.text('Theo tên'),
        matching: find.byWidgetPredicate((w) => w is CheckedPopupMenuItem),
      );
      expect(byName.hitTestable(), findsOneWidget);
      final surfaces = find.ancestor(
        of: byName,
        matching: find.byType(Material),
      );
      expect(
        t
            .widgetList<Material>(surfaces)
            .any(
              (m) =>
                  m.shape is RoundedRectangleBorder &&
                  m.clipBehavior == Clip.antiAlias,
            ),
        isTrue,
        reason: 'The selected row must stay inside the rounded popup.',
      );
      await t.tap(byName);
      await t.pumpAndSettle();
      expect(tile.hitTestable(), findsOneWidget);
      expect(lab.network.commands, isEmpty);
      await lab.close(t);
    },
  );

  testWidgets(
    '360 by 760 keeps the third row above the system and app navigation',
    (t) async {
      final lab = HomeLab();
      final devices = lab.home.activeConfig.devices;
      for (final entry in [
        'Quạt đứng',
        'Đèn hắt tường',
        'TV phòng khách',
        'Ổ cắm bàn',
        'Điều hòa',
      ].indexed) {
        devices.add(
          DeviceConfig(
            id: 'light${entry.$1}',
            room: 'room_1',
            name: entry.$2,
            pin: entry.$1 + 10,
            icon: 'light',
          ),
        );
      }
      await lab.show(
        t,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(padding: const EdgeInsets.only(top: 24, bottom: 24)),
            child: const HomeTabScaffold(
              information: HomeInformationBar(),
              pages: [DashboardScreen(), SizedBox(), SizedBox()],
            ),
          ),
        ),
        size: const Size(360, 760),
      );
      final items = find.byType(DeviceCard);
      expect(items, findsNWidgets(6));
      final dock = t
          .getTopLeft(find.byKey(const ValueKey('home_bottom_tabs')))
          .dy;
      for (final card in items.evaluate()) {
        final box = card.renderObject! as RenderBox;
        expect(box.size.height, greaterThanOrEqualTo(48));
        expect(
          box.localToGlobal(Offset(0, box.size.height)).dy,
          lessThanOrEqualTo(dock),
        );
      }
      await lab.close(t);
    },
  );
}
