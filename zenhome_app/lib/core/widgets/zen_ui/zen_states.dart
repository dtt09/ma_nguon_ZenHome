import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_theme.dart';

import 'zen_surface.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.message,
    this.action,
    this.icon = LucideIcons.inbox,
    this.tone,
  });
  final String title;
  final String? message;
  final Widget? action;
  final IconData icon;
  final ZenTone? tone;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final colors = tone ?? ZenTone(c.textMuted, c.subtle);
    return ZenSurface(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.fill,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SizedBox.square(
              dimension: 56,
              child: Icon(icon, color: colors.ink, size: 26),
            ),
          ),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: type.titleMedium),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!, style: type.bodySmall, textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.title,
    required this.retryLabel,
    required this.onRetry,
    this.message,
    this.busy = false,
  });
  final String title, retryLabel;
  final String? message;
  final VoidCallback onRetry;
  final bool busy;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: EmptyState(
      title: title,
      message: message,
      icon: LucideIcons.circleAlert,
      tone: context.zenTokens.danger,
      action: OutlinedButton.icon(
        icon: const Icon(LucideIcons.refreshCw, size: 18),
        onPressed: busy ? null : onRetry,
        label: Text(retryLabel),
      ),
    ),
  );
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    required this.title,
    required this.message,
    required this.label,
    required this.onPressed,
    this.unlinked = false,
  });
  final String title, message, label;
  final VoidCallback? onPressed;
  final bool unlinked;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return _Banner(
      title: title,
      message: message,
      tone: unlinked ? c.warning : c.offline,
      icon: unlinked ? LucideIcons.unlink : LucideIcons.cloudOff,
      action: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: c.card,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

class AdminWarningBanner extends StatelessWidget {
  const AdminWarningBanner({
    super.key,
    required this.title,
    required this.message,
    this.danger = false,
    this.trailing,
  });
  final String title, message;
  final bool danger;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return _Banner(
      title: title,
      message: message,
      tone: danger ? c.danger : c.warning,
      icon: danger ? LucideIcons.triangleAlert : LucideIcons.shieldAlert,
      action: trailing,
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.title,
    required this.message,
    required this.tone,
    required this.icon,
    this.action,
  });
  final String title, message;
  final ZenTone tone;
  final IconData icon;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final font = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: ZenSurface(
        color: tone.fill,
        radius: 16,
        borderColor: tone.ink.withValues(alpha: .28),
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, box) {
            final stack =
                box.maxWidth < MediaQuery.textScalerOf(context).scale(310);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, color: tone.ink, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: font.titleSmall!.copyWith(color: tone.ink),
                      ),
                      if (message.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          message,
                          style: font.bodySmall!.copyWith(color: tone.ink),
                        ),
                      ],
                      if (stack && action != null) ...[
                        const SizedBox(height: 8),
                        action!,
                      ],
                    ],
                  ),
                ),
                if (!stack && action != null) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * .38),
                    child: action!,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Static placeholders have no ticker, including with reduced motion enabled.
class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({super.key, required this.label, this.rows = 3});
  final String label;
  final int rows;
  @override
  Widget build(BuildContext context) {
    final t = context.zenTokens;
    Widget bar(double factor, Color color) => FractionallySizedBox(
      widthFactor: factor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
    return RepaintBoundary(
      child: Semantics(
        label: label,
        liveRegion: true,
        child: ZenSurface(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < rows; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 20, backgroundColor: t.sunken),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(i.isEven ? 0.66 : .48, t.sunken),
                            const SizedBox(height: 7),
                            bar(.85, t.subtle),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 40,
                        height: 22,
                        decoration: BoxDecoration(
                          color: t.sunken,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
