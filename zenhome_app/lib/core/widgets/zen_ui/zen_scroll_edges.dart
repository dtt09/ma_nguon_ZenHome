import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../theme/app_theme.dart';
import 'zen_glass_panel.dart';
import 'zen_glass_preference.dart';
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
    // Match the nearest painted surface. A strip can sit on a card inside
    // a sheet, and a popup menu can have its own opaque Material. Resolve
    // this once as the viewport is built, never in a scroll callback.
    var background = c.canvas;
    var overGlass = false;
    context.visitAncestorElements((element) {
      final host = element.widget;
      if (host is ZenGlassPanel) {
        background = host.color;
        overGlass = !host.dock;
      } else if (host is ZenSurface) {
        background = host.color ?? c.card;
      } else if (host is Material &&
          host.type != MaterialType.transparency &&
          host.color?.a == 1) {
        background = host.color!;
      } else {
        return true;
      }
      return false;
    });
    return ZenScrollEdges(
      axis: axis,
      color: background,
      overGlass: overGlass,
      child: content,
    );
  }
}

/// Opaque lists use two narrow paint strips. Over translucent glass, blend
/// with the actual background so the last pixel never forms a solid seam.
class ZenScrollEdges extends StatefulWidget {
  const ZenScrollEdges({
    super.key,
    required this.axis,
    required this.color,
    this.overGlass = false,
    required this.child,
  });

  final Axis axis;
  final Color color;
  final bool overGlass;
  final Widget child;

  @override
  State<ZenScrollEdges> createState() => _ZenScrollEdgesState();
}

class _ZenScrollEdgesState extends State<ZenScrollEdges> {
  final _start = ValueNotifier<int>(0);
  final _end = ValueNotifier<int>(0);
  late final _levels = Listenable.merge([_start, _end]);
  (Size, Axis, int, int)? _maskKey;
  ui.Shader? _cachedMask;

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

  ui.Shader? _glassMask(Size size) {
    final a = _start.value, b = _end.value;
    if ((a == 0 && b == 0) || size.isEmpty) return null;
    final key = (size, widget.axis, a, b);
    if (_maskKey == key) return _cachedMask;
    _maskKey = key;
    final vertical = widget.axis == Axis.vertical;
    final length = vertical ? size.height : size.width;
    final f = (_extent / length).clamp(0.0, .5);
    Color at(int level, double amount) =>
        Colors.white.withValues(alpha: 1 - level / 32 * amount);
    return _cachedMask = ui.Gradient.linear(
      Offset.zero,
      vertical ? Offset(0, length) : Offset(length, 0),
      [
        at(a, 1),
        at(a, .82),
        at(a, .42),
        at(a, .10),
        Colors.white,
        Colors.white,
        at(b, .10),
        at(b, .42),
        at(b, .82),
        at(b, 1),
      ],
      [
        0,
        f * .18,
        f * .48,
        f * .78,
        f,
        1 - f,
        1 - f * .78,
        1 - f * .48,
        1 - f * .18,
        1,
      ],
    );
  }

  Widget _viewport(bool mask) => Stack(
    fit: StackFit.passthrough,
    children: [
      if (widget.overGlass)
        _GlassViewport(
          repaint: _levels,
          mask: mask ? _glassMask : null,
          child: widget.child,
        )
      else
        widget.child,
      if (!mask) ...[_edge(true), _edge(false)],
    ],
  );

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
        child: widget.overGlass
            ? ValueListenableBuilder<bool>(
                valueListenable: ZenGlassPreference.shared,
                builder: (context, enabled, _) => _viewport(
                  enabled &&
                      !ZenGlassPanel.reduced(context) &&
                      MediaQuery.viewInsetsOf(context).bottom == 0,
                ),
              )
            : _viewport(false),
      ),
    );
  }
}

/// Keep a stable child when overflow, keyboard insets or glass change. The
/// viewport needs a single alpha mask only while content is actually clipped.
class _GlassViewport extends SingleChildRenderObjectWidget {
  const _GlassViewport({
    required this.repaint,
    required this.mask,
    required super.child,
  });
  final Listenable repaint;
  final ui.Shader? Function(Size)? mask;

  @override
  _RenderGlassViewport createRenderObject(BuildContext context) =>
      _RenderGlassViewport(repaint, mask);
  @override
  void updateRenderObject(
    BuildContext context,
    _RenderGlassViewport renderObject,
  ) => renderObject.update(repaint, mask);
}

class _RenderGlassViewport extends RenderProxyBox {
  _RenderGlassViewport(this._repaint, this._mask);
  Listenable _repaint;
  ui.Shader? Function(Size)? _mask;

  void update(Listenable repaint, ui.Shader? Function(Size)? mask) {
    if (attached && _mask != null) _repaint.removeListener(markNeedsPaint);
    _repaint = repaint;
    if ((_mask == null) != (mask == null)) markNeedsCompositingBitsUpdate();
    _mask = mask;
    if (attached && _mask != null) _repaint.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (_mask != null) _repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    if (_mask != null) _repaint.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get alwaysNeedsCompositing => _mask != null;
  @override
  ShaderMaskLayer? get layer => super.layer as ShaderMaskLayer?;

  @override
  void paint(PaintingContext context, Offset offset) {
    final shader = _mask?.call(size);
    if (shader == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer ??= ShaderMaskLayer();
    layer!
      ..shader = shader
      ..maskRect = offset & size
      ..blendMode = BlendMode.dstIn;
    context.pushLayer(layer!, super.paint, offset);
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
