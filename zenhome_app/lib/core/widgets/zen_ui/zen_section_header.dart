import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

import 'zen_status_badge.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.count,
    this.action,
    this.muted = false,
  });
  final String title;
  final String? count;
  final Widget? action;
  final bool muted;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final font = Theme.of(context).textTheme;
    final heading = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: muted
                ? font.titleSmall!.copyWith(color: c.textMuted)
                : font.titleMedium,
          ),
        ),
        if (count != null)
          StatusBadge(
            label: count!,
            tone: ZenTone(c.accentOnSoft, c.accentSoft),
          ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: LayoutBuilder(
        builder: (context, box) {
          if (action != null &&
              box.maxWidth < MediaQuery.textScalerOf(context).scale(285)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                Align(alignment: AlignmentDirectional.centerEnd, child: action),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: heading),
              if (action != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  fit: FlexFit.loose,
                  child: Align(
                    widthFactor: 1,
                    alignment: AlignmentDirectional.centerEnd,
                    child: action,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
