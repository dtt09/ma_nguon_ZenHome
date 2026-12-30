import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/bouncing_button.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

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

  static const _byCode = <String, IconData>{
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

  static IconData iconFor(String code) {
    final lower = code.trim().toLowerCase();
    final known = _byCode[lower];
    if (known != null) return known;
    final name = lower.replaceAll('_', ' ');
    bool matches(List<String> words) => words.any(name.contains);
    if (matches(['khách', 'khach', 'living'])) return LucideIcons.sofa;
    if (matches(['ngủ', 'phong ngu', 'bed']) || name == 'ngu') {
      return LucideIcons.bed;
    }
    if (matches(['bếp', 'bep', 'kitchen'])) return LucideIcons.utensils;
    if (matches(['thượng', 'thuong', 'rooftop', 'terrace'])) {
      return LucideIcons.house;
    }
    if (matches([
          'ban công',
          'ban cong',
          'balcony',
          'sân',
          'ngoài trời',
          'outdoor',
        ]) ||
        name == 'san' ||
        name.startsWith('san ')) {
      return LucideIcons.fence;
    }
    if (matches(['làm việc', 'lam viec', 'work', 'office'])) {
      return LucideIcons.lampDesk;
    }
    if (matches(['tắm', 'phong tam', 'bath']) || name == 'tam') {
      return LucideIcons.bath;
    }
    if (matches(['phòng ăn', 'phong an', 'dining']) || name == 'an') {
      return LucideIcons.utensilsCrossed;
    }
    if (matches(['phòng thờ', 'phong tho', 'altar']) || name == 'tho') {
      return LucideIcons.landmark;
    }
    if (matches([
      'hành lang',
      'hanh lang',
      'hallway',
      'stairs',
      'cầu thang',
      'cau thang',
    ])) {
      return LucideIcons.footprints;
    }
    if (matches(['gara', 'nhà xe', 'nha xe', 'garage'])) {
      return LucideIcons.warehouse;
    }
    return LucideIcons.doorOpen;
  }

  Color _getRoomGlow(BuildContext context, IconData icon) => switch (icon) {
    LucideIcons.sofa => const Color(0xFFF59E0B),
    LucideIcons.bed => const Color(0xFF8B5CF6),
    LucideIcons.utensils => const Color(0xFFF97316),
    LucideIcons.bath => const Color(0xFF06B6D4),
    LucideIcons.fence => const Color(0xFF10B981),
    LucideIcons.lampDesk => const Color(0xFF3B82F6),
    _ => context.zenColors.primary,
  };

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final IconData roomIcon = iconFor(roomCode);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final Color roomColor = _getRoomGlow(context, roomIcon);

    return RepaintBoundary(
      child: BouncingButton(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        scaleFactor: 0.985,
        child: ZenGlassPill.lightweight(
          isSelected: isSelected,
          glowColor: roomColor,
          borderRadius: 22,
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 196),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.05 : 1.0,
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    roomIcon,
                    size: 17,
                    color: isDark
                        ? roomColor
                        : Color.lerp(roomColor, AppColors.lightText, 0.38),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      fontSize: 13,
                      letterSpacing: 0.2,
                    ),
                    child: Text(
                      context.tr(roomCode),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
