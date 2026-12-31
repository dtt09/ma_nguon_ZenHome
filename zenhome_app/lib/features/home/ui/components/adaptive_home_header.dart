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
