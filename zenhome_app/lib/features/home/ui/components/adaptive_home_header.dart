import 'package:flutter/material.dart';

/// The header normally fits on one line of actions. Keep the full title when
/// the available space would otherwise split short names into many lines.
class AdaptiveHomeHeader extends StatelessWidget {
  const AdaptiveHomeHeader({
    super.key,
    required this.heading,
    required this.trailing,
    this.actionWidth = 104,
  });
  final Widget heading, trailing;
  final double actionWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final stack =
          box.maxWidth <
          actionWidth + 12 + MediaQuery.textScalerOf(context).scale(116);
      if (stack) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading,
            const SizedBox(height: 4),
            Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: heading),
          const SizedBox(width: 12),
          trailing,
        ],
      );
    },
  );
}

/// Keep the first row of device controls in reach on short landscape screens.
/// A single Wrap preserves the weather state across rotation and while a
/// warning appears or disappears. Notices always span the entire safe width.
class DashboardOverview extends StatelessWidget {
  const DashboardOverview({
    super.key,
    required this.greeting,
    required this.weather,
    this.notices = const [],
    this.rooms,
    this.section,
  });

  final Widget greeting, weather;
  final List<Widget> notices;
  final Widget? rooms, section;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = MediaQuery.sizeOf(context);
      final scale = MediaQuery.textScalerOf(context);
      final compact = size.height <= 880;
      const gap = 16.0;
      final width = box.maxWidth;
      final minHeader = 128 + scale.scale(116);
      // Reserve both temperature readings, their icons and the divider.
      final minWeather = 130 + scale.scale(186);
      final wide =
          size.height <= 500 &&
          size.width > size.height &&
          width >= minHeader + minWeather + gap;
      final right = wide
          ? ((width - gap) * .53).clamp(minWeather, width - gap - minHeader)
          : width;
      final left = wide ? width - gap - right : width;
      final pair =
          wide && rooms != null && section != null && right >= scale.scale(285);

      Widget line(Widget child, double w, String id) =>
          SizedBox(key: ValueKey(id), width: w, child: child);
      final alerts = [
        for (var i = 0; i < notices.length; i++)
          line(notices[i], width, 'notice-$i'),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: gap,
            runSpacing: wide ? 8 : (compact ? 10 : 14),
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              line(greeting, left, 'greeting'),
              if (!wide) ...alerts,
              line(weather, right, 'weather'),
              if (wide) ...alerts,
            ],
          ),
          if (rooms != null || section != null) ...[
            SizedBox(height: wide ? 4 : (compact ? 8 : 10)),
            Wrap(
              spacing: gap,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (rooms != null) line(rooms!, pair ? left : width, 'rooms'),
                if (section != null)
                  line(section!, pair ? right : width, 'section'),
              ],
            ),
          ],
        ],
      );
    },
  );
}
