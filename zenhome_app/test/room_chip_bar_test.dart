import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/features/home/ui/room_tab.dart';
import 'support/home_lab.dart';

void main() {
  prepareHomeTests();
  test('room symbols use full words in Vietnamese and saved room IDs', () {
    for (final item in {
      'Phòng ăn': LucideIcons.utensilsCrossed,
      'Hành lang': LucideIcons.footprints,
      'Ban công': LucideIcons.fence,
      'Sân thượng': LucideIcons.house,
      'Phòng ngủ của bé': LucideIcons.bed,
      'Nhà bếp': LucideIcons.utensils,
      'Phòng khách': LucideIcons.sofa,
      'phong_lam_viec': LucideIcons.lampDesk,
      'Gara': LucideIcons.warehouse,
      'room_4': LucideIcons.fence,
      'room_10': LucideIcons.footprints,
      'Thanh Hóa': LucideIcons.doorOpen,
    }.entries) {
      expect(RoomTabWidget.iconFor(item.key), item.value, reason: item.key);
    }
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets(
      'selected room stays visible without moving the dashboard at ${scale}x',
      (t) async {
        final lab = HomeLab();
        const rooms = [
          'room_1',
          'room_2',
          'room_3',
          'room_6',
          'Hành lang và cầu thang tầng hai',
        ];
        final selected = ValueNotifier(rooms.last);
        final scroll = ScrollController(initialScrollOffset: 60);
        addTearDown(selected.dispose);
        addTearDown(scroll.dispose);
        await lab.show(
          t,
          SingleChildScrollView(
            controller: scroll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 120),
                  ValueListenableBuilder<String>(
                    valueListenable: selected,
                    builder: (_, code, child) => RoomChipBar(
                      rooms: rooms,
                      selected: code,
                      onSelected: (v) => selected.value = v,
                    ),
                  ),
                  const SizedBox(height: 900),
                ],
              ),
            ),
          ),
          size: const Size(320, 640),
          scale: scale,
        );
        for (final room in [
          rooms.last,
          'room_all',
          'room_3',
          'room_1',
          rooms.last,
        ]) {
          selected.value = room;
          await t.pumpAndSettle();
          final box = t.getRect(find.byKey(ValueKey('room_$room')));
          expect(box.left, greaterThanOrEqualTo(19.5));
          expect(box.right, lessThanOrEqualTo(300.5));
          expect(box.height, greaterThanOrEqualTo(48));
          expect(scroll.offset, 60);
        }
        await lab.close(t);
      },
    );
  }
}
