import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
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

  IconData _getRoomIcon(String code) {
    final lower = code.toLowerCase();
    if (lower == 'all' || lower == 'room_all') {
      return LucideIcons.grid2x2;
    }
    if (lower.contains('khach') ||
        lower.contains('living') ||
        lower == 'room_1') {
      return LucideIcons.sofa;
    }
    if (lower.contains('ngu') || lower.contains('bed') || lower == 'room_2') {
      return LucideIcons.bed;
    }
    if (lower.contains('bep') ||
        lower.contains('kitchen') ||
        lower == 'room_3') {
      return LucideIcons.utensils;
    }
    if (lower.contains('cong') ||
        lower.contains('balcony') ||
        lower.contains('san') ||
        lower == 'room_4') {
      return LucideIcons.fence;
    }
    if (lower.contains('lam_viec') ||
        lower.contains('work') ||
        lower.contains('office') ||
        lower == 'room_5') {
      return LucideIcons.lampDesk;
    }
    if (lower.contains('tam') || lower.contains('bath') || lower == 'room_6') {
      return LucideIcons.bath;
    }
    if (lower.contains('an') || lower.contains('dining') || lower == 'room_7') {
      return LucideIcons.utensilsCrossed;
    }
    if (lower.contains('tho') || lower.contains('altar') || lower == 'room_8') {
      return LucideIcons.landmark;
    }
    if (lower.contains('thuong') ||
        lower.contains('terrace') ||
        lower == 'room_9') {
      return LucideIcons.house;
    }
    if (lower.contains('hanh_lang') ||
        lower.contains('stairs') ||
        lower.contains('cau_thang') ||
        lower == 'room_10') {
      return LucideIcons.footprints;
    }
    if (lower.contains('gara') ||
        lower.contains('garage') ||
        lower.contains('xe') ||
        lower == 'room_11') {
      return LucideIcons.warehouse;
    }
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
                alignment: Alignment.center,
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
                    Icon(_getRoomIcon(roomCode), size: 16, color: ink),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        fontSize: 13,
                        color: ink,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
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

class RoomChipBar extends StatelessWidget {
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
  Widget build(BuildContext context) => RepaintBoundary(
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final room in [if (rooms.length > 1) 'room_all', ...rooms])
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: RoomTabWidget(
                key: ValueKey('room_$room'),
                roomCode: room,
                isSelected: room == selected,
                onTap: () => onSelected(room),
              ),
            ),
        ],
      ),
    ),
  );
}
