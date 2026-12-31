import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'zen_glass_panel.dart';
import 'zen_surface.dart';

/// Apply the same edge treatment to scrollable content throughout ZenHome.
/// The viewport, physics, overscroll, scrollbar and semantics remain Flutter's.
class ZenScrollBehavior extends MaterialScrollBehavior {
  const ZenScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final content = super.buildOverscrollIndicator(context, child, details);
    final scrollable = context.widget;
    // Page views already animate the whole page. Text inputs opt out of
    // overscroll via EditableText. Do not mask either during a gesture.
    if (details.controller is PageController ||
        (scrollable is Scrollable &&
            scrollable.physics is NeverScrollableScrollPhysics) ||
        MediaQuery.highContrastOf(context)) {
      return content;
    }
    final axis = axisDirectionToAxis(details.direction);
    final c = context.zenTokens;
    final panel = context.findAncestorWidgetOfExactType<ZenGlassPanel>();
    final card = axis == Axis.horizontal
        ? context.findAncestorWidgetOfExactType<ZenSurface>()
        : null;
    final background =
        panel?.color ?? (card == null ? c.canvas : card.color ?? c.card);
    return ZenScrollEdges(axis: axis, color: background, child: content);
  }
}

/// Draw only the two narrow visible edge strips, with no mask, saveLayer or
/// sampling of the moving list. The host widget never rebuilds on a scroll.
class ZenScrollEdges extends StatefulWidget {
  const ZenScrollEdges({
    super.key,
    required this.axis,
    required this.color,
    required this.child,
  });

  final Axis axis;
  final Color color;
  final Widget child;

  @override
  State<ZenScrollEdges> createState() => _ZenScrollEdgesState();
}

class _ZenScrollEdgesState extends State<ZenScrollEdges> {
  final _start = ValueNotifier<int>(0);
  final _end = ValueNotifier<int>(0);

  // Fade with the distance actually hidden, including a partial final row.
  // Once content is more than one strip away there is no more paint work.
  void _update(int depth, ScrollMetrics m) {
    if (depth != 0 || m.axis != widget.axis) return;
    if (m.maxScrollExtent <= m.minScrollExtent) {
      _start.value = _end.value = 0;
      return;
    }
    int level(double distance) {
      final amount = (distance / _extent).clamp(0.0, 1.0);
      return (amount * amount * (3 - 2 * amount) * 32).round();
    }

    final reversed = axisDirectionIsReversed(m.axisDirection);
    _start.value = level(reversed ? m.extentAfter : m.extentBefore);
    _end.value = level(reversed ? m.extentBefore : m.extentAfter);
  }

  double get _extent => widget.axis == Axis.vertical ? 24 : 20;

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Widget _edge(bool start) {
    final vertical = widget.axis == Axis.vertical;
    return Positioned(
      top: !vertical || start ? 0 : null,
      bottom: !vertical || !start ? 0 : null,
      left: vertical || start ? 0 : null,
      right: vertical || !start ? 0 : null,
      height: vertical ? _extent : null,
      width: vertical ? null : _extent,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _EdgePainter(
              color: widget.color,
              vertical: vertical,
              start: start,
              level: start ? _start : _end,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (event) {
        _update(event.depth, event.metrics);
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (event) {
          _update(event.depth, event.metrics);
          return false;
        },
        child: Stack(
          fit: StackFit.passthrough,
          children: [widget.child, _edge(true), _edge(false)],
        ),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  _EdgePainter({
    required this.color,
    required this.vertical,
    required this.start,
    required this.level,
  }) : super(repaint: level);
  final Color color;
  final bool vertical;
  final bool start;
  final ValueNotifier<int> level;

  @override
  void paint(Canvas canvas, Size size) {
    if (level.value == 0 || size.isEmpty) return;
    final length = vertical ? size.height : size.width;
    final a = level.value / 32;
    final far = vertical ? Offset(0, length) : Offset(length, 0);
    final brush = Paint()
      ..shader = ui.Gradient.linear(
        start ? Offset.zero : far,
        start ? far : Offset.zero,
        [
          color.withValues(alpha: a),
          color.withValues(alpha: a * .82),
          color.withValues(alpha: a * .42),
          color.withValues(alpha: a * .10),
          color.withValues(alpha: 0),
        ],
        const [0, .18, .48, .78, 1],
      );
    canvas.drawRect(Offset.zero & size, brush);
  }

  @override
  bool shouldRepaint(_EdgePainter oldDelegate) =>
      color != oldDelegate.color ||
      vertical != oldDelegate.vertical ||
      start != oldDelegate.start ||
      level != oldDelegate.level;
}
