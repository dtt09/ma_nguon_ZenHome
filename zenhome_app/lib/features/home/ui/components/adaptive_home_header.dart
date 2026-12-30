import 'package:flutter/material.dart';

/// Gives the heading its own line when a status or action would crowd it out.
class AdaptiveHomeHeader extends StatelessWidget {
  const AdaptiveHomeHeader({
    super.key,
    required this.heading,
    required this.trailing,
    this.trailingWidth = 104,
  });

  final Widget heading;
  final Widget trailing;
  final double trailingWidth;

  @override
  Widget build(BuildContext context) {
    final minimumRowWidth =
        trailingWidth + 10 + 8 * MediaQuery.textScalerOf(context).scale(16);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < minimumRowWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 8), trailing],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 10),
            trailing,
          ],
        );
      },
    );
  }
}

/// Keeps the connection label readable when Android uses large text. The
/// optional retry control stays next to the connection it acts on.
class HomeStatusRow extends StatelessWidget {
  const HomeStatusRow({
    super.key,
    required this.home,
    required this.connection,
    this.retry,
  });

  final Widget home;
  final Widget connection;
  final Widget? retry;

  @override
  Widget build(BuildContext context) {
    final minWidth = MediaQuery.textScalerOf(context).scale(14) * 16;
    return LayoutBuilder(
      builder: (context, bounds) {
        final stacked = bounds.maxWidth - (retry == null ? 0 : 48) < minWidth;
        final controls = Row(
          children: [
            if (!stacked) Expanded(flex: 6, child: home),
            Expanded(
              flex: 5,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: connection,
              ),
            ),
            if (retry != null) SizedBox(width: 48, child: retry!),
          ],
        );
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [home, controls],
              )
            : controls;
      },
    );
  }
}
