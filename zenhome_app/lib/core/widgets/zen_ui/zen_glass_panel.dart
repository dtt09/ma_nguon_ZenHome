import 'dart:ui' as ui;
import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'zen_glass_preference.dart';

/// Only the background changes when a route settles or the keyboard opens.
/// Keeping the content in a stable slot preserves focus, scroll and drafts.
class ZenGlassPanel extends StatelessWidget {
  const ZenGlassPanel({
    super.key,
    required this.child,
    required this.color,
    this.rim,
    required this.corners,
    this.dock = false,
  });
  final Widget child;
  final Color color;

  /// Floating panels have an outline. Full-width sheets meet the system
  /// gesture area directly, so neither the stroke nor its inset is drawn.
  final Color? rim;
  final BorderRadius corners;
  final bool dock;

  static bool reduced(BuildContext context) =>
      MediaQuery.highContrastOf(context) ||
      MediaQuery.disableAnimationsOf(context);

  @override
  Widget build(BuildContext context) {
    final outline = rim;
    final nested = context.getInheritedWidgetOfExactType<_PanelScope>() != null;
    return ClipRRect(
      borderRadius: corners,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: ValueListenableBuilder<bool>(
                  valueListenable: ZenGlassPreference.shared,
                  builder: (context, enabled, _) {
                    if (!enabled || nested || reduced(context)) {
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 1),
                          borderRadius: corners,
                          border: outline == null
                              ? null
                              : Border.all(color: outline),
                        ),
                      );
                    }
                    return _PanelFinish(
                      color: color,
                      rim: rim,
                      corners: corners,
                      dock: dock,
                    );
                  },
                ),
              ),
            ),
          ),
          _PanelScope(child: child),
        ],
      ),
    );
  }
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({required super.child});
  @override
  bool updateShouldNotify(_PanelScope oldWidget) => false;
}

class _PanelFinish extends StatefulWidget {
  const _PanelFinish({
    required this.color,
    required this.rim,
    required this.corners,
    required this.dock,
  });
  final Color color;
  final Color? rim;
  final BorderRadius corners;
  final bool dock;

  @override
  State<_PanelFinish> createState() => _PanelFinishState();
}

class _PanelFinishState extends State<_PanelFinish> {
  static final _blur = ui.ImageFilter.blur(
    sigmaX: 9,
    sigmaY: 9,
    tileMode: ui.TileMode.clamp,
  );
  Animation<double>? _entrance;
  Animation<double>? _cover;

  // A status change invalidates the backing at most twice per transition.
  // No animation tick reaches the list, the form, or the navigation dock.
  void _statusChanged(AnimationStatus _) {
    if (mounted) setState(() {});
  }

  void _bind(Animation<double>? entrance, Animation<double>? cover) {
    if (_entrance == entrance && _cover == cover) return;
    _entrance?.removeStatusListener(_statusChanged);
    _cover?.removeStatusListener(_statusChanged);
    _entrance = entrance;
    _cover = cover;
    _entrance?.addStatusListener(_statusChanged);
    _cover?.addStatusListener(_statusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = widget.dock ? null : ModalRoute.of(context);
    _bind(route?.animation, route?.secondaryAnimation);
  }

  @override
  void dispose() {
    _bind(null, null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dock = widget.dock;
    final rim = widget.rim;
    // A dock, snackbar, scrolling cell or covered dialog never samples the
    // framebuffer. A single settled popup may sample its clipped bounds.
    final blur =
        !dock &&
        ModalRoute.of(context) is PopupRoute &&
        ModalRoute.isCurrentOf(context) == true &&
        _entrance?.status == AnimationStatus.completed &&
        (_cover == null || _cover!.status == AnimationStatus.dismissed) &&
        MediaQuery.viewInsetsOf(context).bottom == 0 &&
        Scrollable.maybeOf(context) == null;
    final alpha = dock
        ? .96
        : blur
        ? (dark ? .88 : .89)
        : 1.0;
    final base = widget.color.withValues(alpha: 1);
    Color glaze(Color tint, double amount) =>
        Color.lerp(base, tint, amount)!.withValues(alpha: alpha);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: widget.corners,
        border: rim == null
            ? null
            : Border.all(
                color: Color.lerp(rim, c.accentPrimary, dark ? .20 : .12)!,
              ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            glaze(c.accentPrimary, dark ? .12 : .09),
            glaze(Colors.white, dark ? .022 : .45),
            glaze(c.accentPrimary, dark ? .025 : .03),
            glaze(c.accentPrimary, dock ? .08 : .055),
          ],
          stops: const [0, .34, .72, 1],
        ),
      ),
      child: rim == null
          ? null
          : Padding(
              padding: const EdgeInsets.all(1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: widget.corners * .96,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: dark ? .085 : .80),
                  ),
                ),
              ),
            ),
    );
    return blur ? BackdropFilter(filter: _blur, child: surface) : surface;
  }
}
