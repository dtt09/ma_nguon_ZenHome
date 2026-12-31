import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'zen_glass_panel.dart';

enum ZenSurfaceTier { solidFlat, dockOpaque, frostedOverlay }

/// Opaque by default. Only a standalone modal may opt in to the overlay tint.
class ZenSurface extends StatelessWidget {
  const ZenSurface({
    super.key,
    required this.child,
    this.tier = ZenSurfaceTier.solidFlat,
    this.color,
    this.borderColor,
    this.radius = ZenRadius.card,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.onLongPress,
    this.margin = EdgeInsets.zero,
  });
  final Widget child;
  final ZenSurfaceTier tier;
  final Color? color, borderColor;
  final double radius;
  final EdgeInsetsGeometry padding, margin;
  final VoidCallback? onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final t = context.zenTokens;
    final dock = tier == ZenSurfaceTier.dockOpaque;
    final elevated = tier == ZenSurfaceTier.frostedOverlay;
    final background =
        color ??
        (dock
            ? t.dock
            : elevated
            ? t.elevated
            : t.card);
    final rim = borderColor ?? (dock ? t.borderDock : t.borderSubtle);
    final corners = BorderRadius.circular(radius);
    final body = Padding(padding: padding, child: child);
    final interactive = onTap != null || onLongPress != null;
    final content = Material(
      type: MaterialType.transparency,
      child: interactive
          ? InkWell(
              borderRadius: corners,
              onTap: onTap,
              onLongPress: onLongPress,
              child: body,
            )
          : body,
    );
    if (!dock && !elevated) {
      return Padding(
        padding: margin,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: corners,
            border: Border.all(color: rim),
          ),
          child: content,
        ),
      );
    }
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .055),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ZenGlassPanel(
        color: background,
        rim: rim,
        corners: corners,
        dock: dock,
        child: content,
      ),
    );
    return Padding(padding: margin, child: panel);
  }
}
