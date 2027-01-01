import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'zen_ui/zen_glass_panel.dart';

/// Compatibility widgets for screens that still use the original method names.
/// Surfaces no longer sample or repaint the background behind scrolling content.
double zenBottomNavClearance(BuildContext context) =>
    MediaQuery.paddingOf(context).bottom + 104;

enum ZenGlassSurfaceMode { frostedBlur, tintedGlass, solidElevated }

class ZenAmbientMeshBackground extends StatelessWidget {
  const ZenAmbientMeshBackground({
    super.key,
    this.child,
    this.intensity = 1,
    this.animate = false,
  });
  final Widget? child;
  final double intensity;
  final bool animate;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.zenTokens.canvas,
    child: child ?? const SizedBox.expand(),
  );
}

class ZenLiquidGlass extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;
  final Color? surfaceColor;
  final Color? glowColor;
  final double blurSigma;
  final BoxBorder? customBorder;
  final Gradient? customGradient;
  final List<BoxShadow>? customShadows;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enableSpecularRim;
  final double rimWidth;
  final bool isLightweight;
  final ZenGlassSurfaceMode? surfaceMode;
  final bool enableTopSheen;

  const ZenLiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.alignment,
    this.surfaceColor,
    this.glowColor,
    this.blurSigma = 0,
    this.customBorder,
    this.customGradient,
    this.customShadows,
    this.onTap,
    this.onLongPress,
    this.enableSpecularRim = true,
    this.rimWidth = 0.8,
    this.isLightweight = false,
    this.surfaceMode,
    this.enableTopSheen = false,
  });

  /// Flat surface for scrolling lists and grids.
  const ZenLiquidGlass.lightweight({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.alignment,
    this.surfaceColor,
    this.glowColor,
    this.customBorder,
    this.customGradient,
    this.customShadows,
    this.onTap,
    this.onLongPress,
    this.enableSpecularRim = true,
    this.rimWidth = 0.8,
    this.enableTopSheen = false,
  }) : isLightweight = true,
       blurSigma = 0.0,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final base = surfaceMode == ZenGlassSurfaceMode.solidElevated
        ? c.elevated
        : c.card;
    final tone = surfaceColor == null
        ? base
        : Color.alphaBlend(surfaceColor!, base);
    final corners = BorderRadius.circular(borderRadius);
    final border =
        customBorder ??
        (enableSpecularRim ? Border.all(color: c.borderSubtle) : null);
    final content = Container(
      width: width,
      height: height,
      alignment: alignment,
      padding: padding,
      child: child,
    );
    final interactive = onTap != null || onLongPress != null;
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tone,
          border: border,
          borderRadius: corners,
          gradient: customGradient,
          boxShadow: customShadows,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: interactive
              ? InkWell(
                  borderRadius: corners,
                  onTap: onTap,
                  onLongPress: onLongPress,
                  child: content,
                )
              : content,
        ),
      ),
    );
  }
}

class ZenGlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? glowColor;
  final bool isActive;
  final double blurSigma;
  final BoxBorder? border;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool isLightweight;
  final ZenGlassSurfaceMode? surfaceMode;

  const ZenGlassCard({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin,
    this.width,
    this.height,
    this.glowColor,
    this.isActive = false,
    this.blurSigma = 0.0,
    this.border,
    this.onTap,
    this.onLongPress,
    this.isLightweight = false,
    this.surfaceMode,
  });

  const ZenGlassCard.lightweight({
    super.key,
    required this.child,
    this.borderRadius = 24.0,
    this.padding = const EdgeInsets.all(16.0),
    this.margin,
    this.width,
    this.height,
    this.glowColor,
    this.isActive = false,
    this.border,
    this.onTap,
    this.onLongPress,
  }) : isLightweight = true,
       blurSigma = 0.0,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return ZenLiquidGlass.lightweight(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      borderRadius: borderRadius,
      onTap: onTap,
      onLongPress: onLongPress,
      surfaceColor: isActive ? c.cardActive : c.card,
      customBorder:
          border ??
          Border.all(
            color: isActive
                ? (glowColor ?? c.accentPrimary).withValues(alpha: .38)
                : c.borderSubtle,
          ),
      child: child,
    );
  }
}

class ZenGlassPill extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? glowColor;
  final bool isSelected;
  final double blurSigma;
  final Gradient? customGradient;
  final VoidCallback? onTap;
  final bool isLightweight;
  final ZenGlassSurfaceMode? surfaceMode;

  const ZenGlassPill({
    super.key,
    required this.child,
    this.borderRadius = 22.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 14.0, vertical: 7.0),
    this.margin,
    this.color,
    this.glowColor,
    this.isSelected = false,
    this.blurSigma = 0.0,
    this.customGradient,
    this.onTap,
    this.isLightweight = false,
    this.surfaceMode,
  });

  const ZenGlassPill.lightweight({
    super.key,
    required this.child,
    this.borderRadius = 22.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 14.0, vertical: 7.0),
    this.margin,
    this.color,
    this.glowColor,
    this.isSelected = false,
    this.customGradient,
    this.onTap,
  }) : isLightweight = true,
       blurSigma = 0.0,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final base = glowColor ?? color ?? c.accentPrimary;
    return ZenLiquidGlass.lightweight(
      margin: margin,
      padding: padding,
      borderRadius: borderRadius,
      surfaceColor: isSelected
          ? Color.alphaBlend(base.withValues(alpha: .11), c.card)
          : c.card,
      customBorder: Border.all(
        color: isSelected ? base.withValues(alpha: .42) : c.borderSubtle,
      ),
      customGradient: isSelected ? customGradient : null,
      onTap: onTap,
      child: child,
    );
  }
}

class ZenGlassContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? glowColor;
  final double blurSigma;
  final bool isLightweight;
  final ZenGlassSurfaceMode? surfaceMode;

  const ZenGlassContainer({
    super.key,
    required this.child,
    this.borderRadius = 32.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
    this.margin = const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
    this.glowColor,
    this.blurSigma = 0,
    this.isLightweight = false,
    this.surfaceMode,
  });

  const ZenGlassContainer.lightweight({
    super.key,
    required this.child,
    this.borderRadius = 32.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
    this.margin = const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
    this.glowColor,
  }) : isLightweight = true,
       blurSigma = 0.0,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return ZenLiquidGlass.lightweight(
      margin: margin,
      padding: padding,
      borderRadius: borderRadius,
      surfaceColor: c.card,
      customBorder: Border.all(color: c.borderSubtle),
      child: child,
    );
  }
}

class ZenGlassSegmentedItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Widget? customWidget;
  final Color? activeGlowColor;

  const ZenGlassSegmentedItem({
    required this.value,
    required this.label,
    this.icon,
    this.customWidget,
    this.activeGlowColor,
  });
}

class ZenGlassSegmentedBar<T> extends StatelessWidget {
  final List<ZenGlassSegmentedItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onValueChanged;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double blurSigma;
  final Color? glowColor;
  final Gradient? activeGradient;
  final ZenGlassSurfaceMode surfaceMode;
  final Curve slideCurve;
  final Duration slideDuration;

  const ZenGlassSegmentedBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onValueChanged,
    this.height = 46.0,
    this.borderRadius = 24.0,
    this.margin = const EdgeInsets.symmetric(horizontal: 0.0, vertical: 6.0),
    this.padding = const EdgeInsets.all(4.0),
    this.blurSigma = 0,
    this.glowColor,
    this.activeGradient,
    this.surfaceMode = ZenGlassSurfaceMode.tintedGlass,
    this.slideCurve = Curves.easeOutCubic,
    this.slideDuration = const Duration(milliseconds: 240),
  });

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    Widget segment(ZenGlassSegmentedItem<T> item) {
      final selected = selectedValue == item.value;
      final ink = selected ? c.accentPrimary : c.textSecondary;
      return Semantics(
        button: true,
        selected: selected,
        child: AnimatedContainer(
          duration: ZenMotion.of(context, slideDuration),
          curve: slideCurve,
          constraints: BoxConstraints(minHeight: math.max(height - 8, 48)),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.card : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? c.borderSubtle : Colors.transparent,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: () {
                if (item.value == selectedValue) return;
                HapticFeedback.selectionClick();
                onValueChanged(item.value);
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child:
                    item.customWidget ??
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (item.icon != null) ...[
                          Icon(item.icon, size: 17, color: ink),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleSmall!
                                .copyWith(
                                  color: ink,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                          ),
                        ),
                      ],
                    ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: c.subtle,
        borderRadius: BorderRadius.circular(math.min(18, borderRadius)),
        border: Border.all(color: c.borderSubtle),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final vertical =
              box.maxWidth <
              items.length * MediaQuery.textScalerOf(context).scale(104);
          return vertical
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: items.map(segment).toList(),
                )
              : Row(
                  children: [
                    for (final item in items) Expanded(child: segment(item)),
                  ],
                );
        },
      ),
    );
  }
}

class ZenGlassFilterItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Color? color;
  final int? badgeCount;

  const ZenGlassFilterItem({
    required this.value,
    required this.label,
    this.icon,
    this.color,
    this.badgeCount,
  });
}

class ZenGlassScrollableFilterBar<T> extends StatelessWidget {
  final List<ZenGlassFilterItem<T>> items;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final double height;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final bool showOuterContainer;

  const ZenGlassScrollableFilterBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onSelected,
    this.height = 46.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0),
    this.borderRadius = 22.0,
    this.blurSigma = 0,
    this.showOuterContainer = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    Widget pill(ZenGlassFilterItem<T> item) {
      final active = selectedValue == item.value;
      final ink = active ? c.accentOnSoft : c.textSecondary;
      return Semantics(
        selected: active,
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(borderRadius),
            onTap: () {
              HapticFeedback.selectionClick();
              onSelected(item.value);
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: math.max(48, height)),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: active ? c.accentSoft : c.card,
                    borderRadius: BorderRadius.circular(borderRadius),
                    border: Border.all(
                      color: active ? c.accentBorder : c.borderSubtle,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.icon != null) ...[
                        Icon(item.icon, size: 16, color: ink),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        item.label,
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge!.copyWith(color: ink),
                      ),
                      if (item.badgeCount != null && item.badgeCount! > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (item.color ?? ink).withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            '${item.badgeCount}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall!
                                .tabular
                                .copyWith(color: item.color ?? ink),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final i in items.indexed) ...[
            if (i.$1 > 0) const SizedBox(width: 8),
            pill(i.$2),
          ],
        ],
      ),
    );
  }
}

class ZenGlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final double borderRadius;
  final Color? iconColor;
  final Color? glowColor;
  final String? tooltip;
  final double blurSigma;
  final bool isLightweight;
  final ZenGlassSurfaceMode? surfaceMode;

  const ZenGlassIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 40.0,
    this.iconSize = 20.0,
    this.borderRadius = 14.0,
    this.iconColor,
    this.glowColor,
    this.tooltip,
    this.blurSigma = 0.0,
    this.isLightweight = false,
    this.surfaceMode,
  });

  const ZenGlassIconButton.lightweight({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 40.0,
    this.iconSize = 20.0,
    this.borderRadius = 14.0,
    this.iconColor,
    this.glowColor,
    this.tooltip,
  }) : isLightweight = true,
       blurSigma = 0.0,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return IconButton(
      onPressed: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(
        minHeight: math.max(48, size),
        minWidth: math.max(48, size),
      ),
      icon: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: c.borderSubtle),
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: onTap == null
              ? c.textDisabled
              : iconColor ?? glowColor ?? c.textPrimary,
        ),
      ),
    );
  }
}

class ZenGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final String? titleText;
  final Widget? leading;
  final List<Widget>? actions;
  final bool centerTitle;
  final bool automaticallyImplyLeading;
  final VoidCallback? onBack;
  final PreferredSizeWidget? bottom;
  final double toolbarHeight;
  final double blurSigma;

  const ZenGlassAppBar({
    super.key,
    this.title,
    this.titleText,
    this.leading,
    this.actions,
    this.centerTitle = false,
    this.automaticallyImplyLeading = true,
    this.onBack,
    this.bottom,
    this.toolbarHeight = 60.0,
    this.blurSigma = 0,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(toolbarHeight + (bottom?.preferredSize.height ?? 0.0));

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return AppBar(
      toolbarHeight: toolbarHeight,
      centerTitle: centerTitle,
      automaticallyImplyLeading: false,
      leading:
          leading ??
          (automaticallyImplyLeading && canPop
              ? IconButton(
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(LucideIcons.chevronLeftDir),
                )
              : null),
      title:
          title ??
          (titleText == null
              ? null
              : Text(
                  titleText!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                )),
      actions: actions == null ? null : [...actions!, const SizedBox(width: 8)],
      bottom: bottom,
    );
  }
}

class ZenGlassScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final bool extendBodyBehindAppBar;
  final bool extendBody;
  final bool resizeToAvoidBottomInset;
  final double meshIntensity;
  final bool animateMesh;

  const ZenGlassScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.extendBodyBehindAppBar = false,
    this.extendBody = false,
    this.resizeToAvoidBottomInset = true,
    this.meshIntensity = 1.0,
    this.animateMesh = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      extendBody: extendBody,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}

class ZenGlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isDanger;
  final bool isLoading;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;
  final double? width;
  final double? height;
  final bool isLightweight;
  final int maxLines;
  final TextAlign textAlign;
  final ZenGlassSurfaceMode? surfaceMode;

  const ZenGlassButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isPrimary = true,
    this.isDanger = false,
    this.isLoading = false,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.accentColor,
    this.width,
    this.height,
    this.isLightweight = true,
    this.maxLines = 1,
    this.textAlign = TextAlign.center,
    this.surfaceMode,
  });

  const ZenGlassButton.lightweight({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isPrimary = true,
    this.isDanger = false,
    this.isLoading = false,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.accentColor,
    this.width,
    this.height,
    this.maxLines = 1,
    this.textAlign = TextAlign.center,
  }) : isLightweight = true,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final foreground = isPrimary
        ? (isDanger ? c.onDangerSolid : c.textInverse)
        : (isDanger ? c.danger.ink : c.textPrimary);
    final disabled = onPressed == null && !isLoading;
    final bg = disabled
        ? c.sunken
        : isPrimary
        ? (isDanger ? c.dangerSolid : c.accentPrimary)
        : c.card;
    final fg = disabled ? c.textMuted : foreground;
    return SizedBox(
      width: width,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg,
          disabledForegroundColor: fg,
          padding: padding,
          minimumSize: Size(48, math.max(48, height ?? 0)),
          animationDuration: ZenMotion.of(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            side: isPrimary
                ? BorderSide.none
                : BorderSide(color: c.borderStrong),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null || isLoading) ...[
              if (isLoading)
                SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: fg,
                    value: MediaQuery.disableAnimationsOf(context)
                        ? 0.75
                        : null,
                  ),
                )
              else
                Icon(icon, size: 18, color: fg),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                textAlign: textAlign,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge!.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration zenGlassInputDecoration(
  BuildContext context, {
  String? labelText,
  String? hintText,
  String? helperText,
  String? errorText,
  IconData? prefixIcon,
  Widget? prefix,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
  double borderRadius = 16.0,
  Color? accentColor,
}) {
  final c = context.zenTokens;
  OutlineInputBorder edge(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(borderRadius),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    helperText: helperText,
    errorText: errorText,
    errorMaxLines: 4,
    hintStyle: Theme.of(
      context,
    ).textTheme.bodyMedium!.copyWith(color: c.textMuted),
    prefixIcon: prefixIcon == null
        ? prefix
        : Icon(prefixIcon, size: 20, color: accentColor ?? c.accentPrimary),
    suffixIcon: suffixIcon,
    contentPadding: contentPadding,
    filled: true,
    fillColor: c.card,
    enabledBorder: edge(c.borderStrong),
    focusedBorder: edge(accentColor ?? c.borderFocus, 1.5),
    errorBorder: edge(c.danger.ink),
    focusedErrorBorder: edge(c.danger.ink, 1.5),
    disabledBorder: edge(c.borderSubtle),
  );
}

class ZenGlassDialogSurface extends StatelessWidget {
  final Widget child;
  final Color? accentColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final bool scrollable;
  final double maxHeightFactor;

  const ZenGlassDialogSurface({
    super.key,
    required this.child,
    this.accentColor,
    this.borderRadius = 24.0,
    this.padding = const EdgeInsets.fromLTRB(24, 24, 24, 20),
    this.maxWidth = 400.0,
    this.scrollable = true,
    this.maxHeightFactor = 0.85,
  });

  @override
  Widget build(BuildContext context) {
    final double maxHeight =
        MediaQuery.sizeOf(context).height * maxHeightFactor;

    Widget content = Padding(padding: padding, child: child);

    if (scrollable) {
      content = SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: content,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
      child: ZenGlassPanel(
        color: context.zenTokens.elevated,
        corners: BorderRadius.circular(borderRadius),
        rim: context.zenTokens.borderSubtle,
        child: Material(type: MaterialType.transparency, child: content),
      ),
    );
  }
}

Future<T?> showZenGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? accentColor,
  double borderRadius = 24.0,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(24, 24, 24, 20),
  double maxWidth = 400.0,
  bool scrollable = true,
  double maxHeightFactor = 0.85,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.zenTokens.scrim,
    transitionDuration: ZenMotion.of(context, ZenMotion.normal),
    pageBuilder: (ctx, anim1, anim2) {
      return SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 16,
              bottom: 16 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Material(
              color: Colors.transparent,
              child: ZenGlassDialogSurface(
                accentColor: accentColor,
                borderRadius: borderRadius,
                padding: padding,
                maxWidth: maxWidth,
                scrollable: scrollable,
                maxHeightFactor: maxHeightFactor,
                child: builder(ctx),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, secondaryAnim, child) {
      if (MediaQuery.maybeDisableAnimationsOf(ctx) ?? false) {
        return child;
      }
      final Animation<double> curved = anim.drive(
        CurveTween(
          curve: anim.status == AnimationStatus.reverse
              ? Curves.easeInCubic
              : Curves.easeOutCubic,
        ),
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// 11. Zen Glass Popup Menu
class ZenGlassMenuOption<T> {
  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
  final Color? color;
  final bool isDanger;
  final bool showDividerAbove;

  const ZenGlassMenuOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
    this.color,
    this.isDanger = false,
    this.showDividerAbove = false,
  });
}

class ZenGlassPopupMenuButton<T> extends StatelessWidget {
  final List<ZenGlassMenuOption<T>> items;
  final ValueChanged<T> onSelected;
  final Widget? child;
  final IconData icon;
  final Color? iconColor;
  final double iconSize;
  final String? tooltip;

  const ZenGlassPopupMenuButton({
    super.key,
    required this.items,
    required this.onSelected,
    this.child,
    this.icon = LucideIcons.ellipsisVertical,
    this.iconColor,
    this.iconSize = 20.0,
    this.tooltip,
  });

  Future<void> _openMenu(BuildContext context) async {
    HapticFeedback.selectionClick();
    final box = context.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;

    final targetGlobal = box.localToGlobal(Offset.zero, ancestor: overlay);
    final triggerRect = targetGlobal & box.size;

    final c = context.zenTokens;
    final result = await showMenu<T>(
      clipBehavior: Clip.antiAlias,
      context: context,
      position: RelativeRect.fromRect(triggerRect, Offset.zero & overlay.size),
      color: c.elevated,
      popUpAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      items: [
        for (final item in items) ...[
          if (item.showDividerAbove) const PopupMenuDivider(),
          PopupMenuItem<T>(
            value: item.value,
            child: Row(
              children: [
                if (item.icon != null) ...[
                  Icon(
                    item.icon,
                    size: 19,
                    color: item.isDanger
                        ? c.danger.ink
                        : item.color ?? c.textSecondary,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        style: Theme.of(context).textTheme.titleSmall!.copyWith(
                          color: item.isDanger
                              ? c.danger.ink
                              : item.color ?? c.textPrimary,
                        ),
                      ),
                      if (item.subtitle != null)
                        Text(
                          item.subtitle!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    if (result != null) {
      onSelected(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (child != null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openMenu(context),
        child: child,
      );
    }
    return ZenGlassIconButton.lightweight(
      icon: icon,
      iconSize: iconSize,
      iconColor: iconColor,
      tooltip: tooltip,
      size: 36,
      borderRadius: 12,
      onTap: () => _openMenu(context),
    );
  }
}

Future<T?> showZenGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  double maxHeightFactor = 0.88,
  Color? accentColor,
  bool padBottomForKeyboard = false,
  bool showHandle = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.zenTokens.scrim,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: ZenMotion.sheet,
            reverseDuration: ZenMotion.fast,
          ),
    builder: (ctx) {
      final c = ctx.zenTokens;
      return Padding(
        padding: EdgeInsets.only(
          bottom: padBottomForKeyboard
              ? MediaQuery.viewInsetsOf(ctx).bottom
              : 0,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * maxHeightFactor,
          ),
          child: Material(
            color: c.elevated,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: c.borderSubtle),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showHandle)
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: c.borderStrong,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  Flexible(child: builder(ctx)),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
