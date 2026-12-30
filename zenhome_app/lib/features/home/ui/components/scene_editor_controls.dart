import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/features/home/ui/components/home_icons.dart';

/// All available glyphs stay in the sheet's vertical scrolling area. No nested
/// carousel or hidden first/last choice, even with a large system font.
class SceneIconPicker extends StatelessWidget {
  const SceneIconPicker({
    super.key,
    required this.selected,
    required this.tint,
    required this.onChanged,
  });

  final IconData selected;
  final Color tint;
  final ValueChanged<IconData> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = Color.lerp(
      tint,
      dark ? Colors.white : AppColors.lightText,
      dark ? .48 : .38,
    )!;
    final activeId = HomeIcons.sceneId(selected);
    final strings = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(strings.select_icon, style: theme.textTheme.titleSmall),
            Semantics(
              liveRegion: true,
              child: Text(
                strings.sceneIconLabel(activeId),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, box) {
            const gap = 6.0;
            // Prefer two complete rows on wider phones and five columns on
            // smaller screens. Maintain 48 dp targets at narrower breakpoints.
            final capacity = ((box.maxWidth + gap) ~/ (48 + gap)).clamp(1, 7);
            final columns = capacity == 6 ? 5 : capacity;
            final width = (box.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final entry in HomeIcons.scenes.entries)
                  SizedBox(
                    width: width,
                    height: 50,
                    child: Semantics(
                      selected: entry.key == activeId,
                      child: IconButton(
                        key: ValueKey('scene-icon-${entry.key}'),
                        tooltip: strings.sceneIconLabel(entry.key),
                        isSelected: entry.key == activeId,
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(48),
                          backgroundColor: entry.key == activeId
                              ? tint.withValues(alpha: dark ? .24 : .13)
                              : theme.colorScheme.surface.withValues(
                                  alpha: .75,
                                ),
                          side: BorderSide(
                            color: entry.key == activeId
                                ? accent
                                : theme.dividerColor.withValues(alpha: .15),
                            width: entry.key == activeId ? 1.6 : 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          foregroundColor: entry.key == activeId
                              ? accent
                              : theme.colorScheme.onSurface,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          onChanged(entry.value);
                        },
                        icon: Icon(entry.value, size: 22),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// The wire values are unchanged. Null means leave this relay alone.
class SceneActionPicker extends StatelessWidget {
  const SceneActionPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    Widget choice(String? target) {
      final active = value == target;
      final label = switch (target) {
        '1' => context.tr('action_on'),
        '0' => context.tr('action_off'),
        _ => context.tr('scene_action_keep'),
      };
      final ink = switch (target) {
        '1' => dark ? const Color(0xFF86DFC1) : const Color(0xFF12634E),
        '0' => dark ? const Color(0xFFFFAAA5) : const Color(0xFFA12B40),
        _ => theme.colorScheme.onSurface,
      };
      return Semantics(
        selected: active,
        child: TextButton(
          key: ValueKey('scene-target-${target ?? 'skip'}'),
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: ink,
            backgroundColor: active ? ink.withValues(alpha: .09) : null,
            side: BorderSide(
              color: active ? ink : theme.dividerColor.withValues(alpha: .22),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          onPressed: () {
            if (active) return;
            HapticFeedback.selectionClick();
            onChanged(target);
          },
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final stack =
            box.maxWidth <
            3 * (18 + MediaQuery.textScalerOf(context).scale(46));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stack) ...[choice(null), const SizedBox(height: 6)],
            Row(
              children: [
                if (!stack) ...[
                  Expanded(child: choice(null)),
                  const SizedBox(width: 6),
                ],
                Expanded(child: choice('1')),
                const SizedBox(width: 6),
                Expanded(child: choice('0')),
              ],
            ),
          ],
        );
      },
    );
  }
}
