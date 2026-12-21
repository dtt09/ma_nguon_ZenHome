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

  IconData _getRoomIcon(String code) {
    final lower = code.toLowerCase();
    if (lower == 'all' || lower == 'room_all') {
      return LucideIcons.grid2x2;
    }
    if (lower.contains('khach') ||
        lower.contains('living') ||
        lower.contains('room_1')) {
      return LucideIcons.sofa;
    }
    if (lower.contains('ngu') ||
        lower.contains('bed') ||
        lower.contains('room_2')) {
      return LucideIcons.bed;
    }
    if (lower.contains('bep') ||
        lower.contains('kitchen') ||
        lower.contains('room_3')) {
      return LucideIcons.utensils;
    }
    if (lower.contains('cong') ||
        lower.contains('balcony') ||
        lower.contains('san') ||
        lower.contains('room_4')) {
      return LucideIcons.fence;
    }
    if (lower.contains('lam_viec') ||
        lower.contains('work') ||
        lower.contains('office') ||
        lower.contains('room_5')) {
      return LucideIcons.lampDesk;
    }
    if (lower.contains('tam') ||
        lower.contains('bath') ||
        lower.contains('room_6')) {
      return LucideIcons.bath;
    }
    if (lower.contains('an') ||
        lower.contains('dining') ||
        lower.contains('room_7')) {
      return LucideIcons.utensilsCrossed;
    }
    if (lower.contains('tho') ||
        lower.contains('altar') ||
        lower.contains('room_8')) {
      return LucideIcons.landmark;
    }
    if (lower.contains('thuong') ||
        lower.contains('terrace') ||
        lower.contains('room_9')) {
      return LucideIcons.house;
    }
    if (lower.contains('hanh_lang') ||
        lower.contains('stairs') ||
        lower.contains('cau_thang') ||
        lower.contains('room_10')) {
      return LucideIcons.footprints;
    }
    if (lower.contains('gara') ||
        lower.contains('garage') ||
        lower.contains('xe') ||
        lower.contains('room_11')) {
      return LucideIcons.warehouse;
    }
    return LucideIcons.doorOpen;
  }

  Color _getRoomGlow(BuildContext context, String code) {
    final lower = code.toLowerCase();
    if (lower.contains('khach') || lower.contains('living')) {
      return const Color(0xFFF59E0B);
    }
    if (lower.contains('ngu') || lower.contains('bed')) {
      return const Color(0xFF8B5CF6);
    }
    if (lower.contains('bep') || lower.contains('kitchen')) {
      return const Color(0xFFF97316);
    }
    if (lower.contains('tam') || lower.contains('bath')) {
      return const Color(0xFF06B6D4);
    }
    if (lower.contains('cong') ||
        lower.contains('balcony') ||
        lower.contains('san')) {
      return const Color(0xFF10B981);
    }
    if (lower.contains('lam_viec') ||
        lower.contains('work') ||
        lower.contains('office')) {
      return const Color(0xFF3B82F6);
    }
    return context.zenColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final IconData roomIcon = _getRoomIcon(roomCode);
    final Color roomColor = _getRoomGlow(context, roomCode);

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
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    roomIcon,
                    size: 17,
                    color: isDark ? roomColor : Color.lerp(roomColor, AppColors.lightText, 0.38),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    style: TextStyle(
                      color: isDark ? AppColors.darkText : AppColors.lightText,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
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
