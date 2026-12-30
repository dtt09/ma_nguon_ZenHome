import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/luxury_slider.dart';

/// The chosen duration is the value sent to the Hub. It is never an
/// intermediate animation value. Only this part of the screen listens to it.
class TimerDurationPicker extends StatefulWidget {
  const TimerDurationPicker({
    super.key,
    required this.minutes,
    required this.label,
    required this.onCustom,
  });

  final ValueNotifier<int> minutes;
  final String label;
  final VoidCallback onCustom;

  @override
  State<TimerDurationPicker> createState() => _TimerDurationPickerState();
}

class _TimerDurationPickerState extends State<TimerDurationPicker> {
  static const _quick = [5, 15, 30, 60];
  static const _more = [10, 45, 90, 120, 180, 240, 360, 480, 720];
  bool _expanded = false;
  bool _longRange = false;

  String _format(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    final en = Localizations.localeOf(context).languageCode == 'en';
    return [
      if (h > 0) '$h ${en ? 'hr' : context.tr('hours')}',
      if (m > 0) '$m ${en ? 'min' : context.tr('minutes')}',
    ].join(' ');
  }

  Widget _preset(int value, int selected) {
    final active = selected == value;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark
        ? context.zenColors.primaryAccent
        : const Color(0xFF00675F);
    return Semantics(
      selected: active,
      child: TextButton(
        key: ValueKey('timer-preset-$value'),
        onPressed: () {
          if (active) return;
          HapticFeedback.selectionClick();
          _longRange = false;
          widget.minutes.value = value;
        },
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          backgroundColor: active ? accent.withValues(alpha: .13) : null,
          foregroundColor: active
              ? accent
              : Theme.of(context).colorScheme.onSurface,
          side: BorderSide(color: accent.withValues(alpha: active ? .55 : .16)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        child: Text(_format(value), textAlign: TextAlign.center),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final color = dark ? AppColors.amberGlow : const Color(0xFF8D4300);
    return ValueListenableBuilder<int>(
      valueListenable: widget.minutes,
      builder: (context, minutes, _) {
        final large = MediaQuery.textScalerOf(context).scale(12) > 14;
        // Keep the track's range fixed while dragging from a custom duration.
        final extended = _longRange || minutes > 720;
        final expand = IconButton(
          key: const ValueKey('timer-more'),
          onPressed: () => setState(() => _expanded = !_expanded),
          tooltip: _expanded
              ? context.l10n.timerCollapsePresets
              : context.l10n.timerExpandPresets,
          icon: Icon(_expanded ? LucideIcons.chevronUp : LucideIcons.ellipsis),
          style: IconButton.styleFrom(minimumSize: const Size.square(48)),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(widget.label, style: theme.textTheme.titleSmall),
                TextButton.icon(
                  key: const ValueKey('timer-custom'),
                  onPressed: widget.onCustom,
                  style: TextButton.styleFrom(
                    foregroundColor: color,
                    backgroundColor: color.withValues(alpha: .10),
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(LucideIcons.clock3, size: 18),
                  label: Text(
                    _format(minutes),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            RepaintBoundary(
              child: LuxurySlider(
                value: minutes.toDouble(),
                min: 1,
                max: extended ? 1440 : 720,
                activeGradient: const [Color(0xFFF59E0B), Color(0xFFEA580C)],
                glowColor: AppColors.amberGlow,
                onChanged: (raw) {
                  _longRange = extended;
                  widget.minutes.value = raw.round();
                },
              ),
            ),
            LayoutBuilder(
              builder: (context, box) {
                if (large || box.maxWidth < 276) {
                  return Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final value in _quick) _preset(value, minutes),
                      expand,
                    ],
                  );
                }
                return Row(
                  children: [
                    for (final value in _quick) ...[
                      Expanded(child: _preset(value, minutes)),
                      const SizedBox(width: 4),
                    ],
                    expand,
                  ],
                );
              },
            ),
            if (_expanded) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final value in _more) _preset(value, minutes)],
              ),
            ],
          ],
        );
      },
    );
  }
}

class TimerActionChoice extends StatelessWidget {
  const TimerActionChoice({
    super.key,
    required this.turnOff,
    required this.onChanged,
  });

  final bool turnOff;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    Widget choice(bool off) {
      final active = turnOff == off;
      final ink = off
          ? (dark ? const Color(0xFFFFAAA5) : const Color(0xFFA12B40))
          : (dark ? const Color(0xFF86DFC1) : const Color(0xFF12634E));
      return Semantics(
        selected: active,
        child: OutlinedButton.icon(
          onPressed: () {
            if (active) return;
            HapticFeedback.selectionClick();
            onChanged(off);
          },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            backgroundColor: active ? ink.withValues(alpha: .10) : null,
            foregroundColor: active ? ink : theme.colorScheme.onSurface,
            side: BorderSide(
              color: active ? ink : theme.dividerColor,
              width: active ? 1.5 : 1,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: Icon(off ? LucideIcons.powerOff : LucideIcons.power, size: 18),
          label: Text(
            context.tr(off ? 'timer_action_off' : 'timer_action_on'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth <
            2 * (40 + MediaQuery.textScalerOf(context).scale(60))) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [choice(true), const SizedBox(height: 8), choice(false)],
          );
        }
        return Row(
          children: [
            Expanded(child: choice(true)),
            const SizedBox(width: 8),
            Expanded(child: choice(false)),
          ],
        );
      },
    );
  }
}
