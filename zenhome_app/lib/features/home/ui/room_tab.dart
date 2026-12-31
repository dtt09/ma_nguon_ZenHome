import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';

class RoomTabWidget extends StatelessWidget {
  final String roomCode;
  final bool isSelected;
  final VoidCallback onTap;

  const RoomTabWidget({
    super.key,
    required this.roomCode,
    required this.isSelected,
    required this.onTap,
  });

  static IconData iconFor(String code) {
    const standard = {
      'all': LucideIcons.grid2x2,
      'room_all': LucideIcons.grid2x2,
      'room_1': LucideIcons.sofa,
      'room_2': LucideIcons.bed,
      'room_3': LucideIcons.utensils,
      'room_4': LucideIcons.fence,
      'room_5': LucideIcons.lampDesk,
      'room_6': LucideIcons.bath,
      'room_7': LucideIcons.utensilsCrossed,
      'room_8': LucideIcons.landmark,
      'room_9': LucideIcons.house,
      'room_10': LucideIcons.footprints,
      'room_11': LucideIcons.warehouse,
    };
    final key = code.trim().toLowerCase();
    final known = standard[key];
    if (known != null) return known;
    // Compare whole words so "ban công" and "hành lang" don't match "ăn".
    final name = ' ${key.replaceAll(RegExp(r'[\s_/-]+'), ' ')} ';
    bool has(List<String> words) =>
        words.any((word) => name.contains(' $word '));
    if (has(['khách', 'khach', 'living'])) return LucideIcons.sofa;
    if (has(['ngủ', 'ngu', 'bed', 'bedroom'])) return LucideIcons.bed;
    if (has(['bếp', 'bep', 'kitchen'])) return LucideIcons.utensils;
    if (has(['làm việc', 'lam viec', 'work', 'office']))
      return LucideIcons.lampDesk;
    if (has(['tắm', 'tam', 'bath', 'bathroom'])) return LucideIcons.bath;
    if (has(['ăn', 'an', 'dining'])) return LucideIcons.utensilsCrossed;
    if (has(['thờ', 'tho', 'altar'])) return LucideIcons.landmark;
    if (has(['sân thượng', 'san thuong', 'terrace'])) return LucideIcons.house;
    if (has(['hành lang', 'hanh lang', 'stairs', 'cầu thang', 'cau thang']))
      return LucideIcons.footprints;
    if (has(['gara', 'garage', 'xe'])) return LucideIcons.warehouse;
    if (has([
      'ban công',
      'ban cong',
      'sân',
      'san',
      'ngoài trời',
      'ngoai troi',
      'balcony',
      'garden',
    ]))
      return LucideIcons.fence;
    return LucideIcons.doorOpen;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final label = roomCode == 'room_all'
        ? context.tr('all')
        : context.tr(roomCode);
    final ink = isSelected ? c.accentOnSoft : c.textSecondary;
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            if (isSelected) return;
            HapticFeedback.selectionClick();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: ZenMotion.of(context, ZenMotion.micro),
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? c.accentSoft : c.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected ? c.accentBorder : c.borderSubtle,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(iconFor(roomCode), size: 16, color: ink),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        label,
                        softWrap: true,
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          fontSize: 13,
                          color: ink,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RoomChipBar extends StatefulWidget {
  const RoomChipBar({
    super.key,
    required this.rooms,
    required this.selected,
    required this.onSelected,
  });
  final List<String> rooms;
  final String selected;
  final ValueChanged<String> onSelected;
  @override
  State<RoomChipBar> createState() => _RoomChipBarState();
}

class _RoomChipBarState extends State<RoomChipBar> {
  final _current = GlobalKey();
  bool _scheduled = false;
  double? _width;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reveal();
  }

  @override
  void didUpdateWidget(RoomChipBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected ||
        !listEquals(oldWidget.rooms, widget.rooms)) {
      _reveal(animate: oldWidget.selected != widget.selected);
    }
  }

  // Moving this strip must never scroll the dashboard or swipe a parent tab.
  void _reveal({bool animate = false}) {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      final target = _current.currentContext;
      if (!mounted || target == null) return;
      final chip = target.findRenderObject()! as RenderBox;
      final strip = context.findRenderObject()! as RenderBox;
      if (!chip.hasSize || !strip.hasSize) return;
      final x = chip.localToGlobal(Offset.zero, ancestor: strip).dx;
      if (x >= -.5 && x + chip.size.width <= strip.size.width + .5) return;
      Scrollable.of(target, axis: Axis.horizontal).position.ensureVisible(
        chip,
        alignment: .5,
        duration: animate ? ZenMotion.of(context) : Duration.zero,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    MediaQuery.textScalerOf(context);
    Localizations.localeOf(context);
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth != _width) {
            _width = box.maxWidth;
            _reveal();
          }
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final room in [
                  if (widget.rooms.length > 1) 'room_all',
                  ...widget.rooms,
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ConstrainedBox(
                      key: room == widget.selected ? _current : null,
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: RoomTabWidget(
                        key: ValueKey('room_$room'),
                        roomCode: room,
                        isSelected: room == widget.selected,
                        onTap: () => widget.onSelected(room),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
