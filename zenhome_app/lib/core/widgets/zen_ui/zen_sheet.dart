import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_theme.dart';
import 'zen_glass_panel.dart';

/// The header and body share a scroll area so even the close button can be
/// reached when the keyboard and large type leave little vertical space.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.subtitle,
    this.action,
    this.maxHeightFactor = .92,
    this.scrollable = true,
    this.showCloseButton = true,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;
  final Widget? action;
  final bool scrollable, showCloseButton;
  final double maxHeightFactor;
  static Future<T?> show<T>(BuildContext context, WidgetBuilder builder) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        barrierColor: context.zenTokens.scrim,
        backgroundColor: Colors.transparent,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : const AnimationStyle(
                duration: ZenMotion.sheet,
                reverseDuration: ZenMotion.fast,
              ),
        builder: builder,
      );
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final head = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: c.borderStrong,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        Row(
          children: [
            if (icon != null &&
                MediaQuery.sizeOf(context).width >=
                    MediaQuery.textScalerOf(context).scale(285)) ...[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.accentSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: c.accentOnSoft, size: 22),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: text.titleLarge),
                  ),
                  if (subtitle != null) Text(subtitle!, style: text.bodySmall),
                ],
              ),
            ),
            if (showCloseButton) const SizedBox(width: 8),
            if (showCloseButton)
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(LucideIcons.x, size: 20),
              ),
          ],
        ),
        if (action != null)
          Align(alignment: AlignmentDirectional.centerEnd, child: action),
        const SizedBox(height: 16),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * maxHeightFactor,
        ),
        child: ZenGlassPanel(
          color: c.elevated,
          rim: c.borderSubtle,
          corners: const BorderRadius.vertical(top: Radius.circular(24)),
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: scrollable
                    ? SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [head, child],
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          head,
                          Flexible(child: child),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
