import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.dot = false,
    this.outline = false,
    this.large = false,
  });
  final String label;
  final ZenTone tone;
  final IconData? icon;
  final bool dot, outline, large;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 11 : 9,
        vertical: large ? 6 : 4,
      ),
      constraints: BoxConstraints(minHeight: large ? 34 : 22),
      decoration: BoxDecoration(
        color: tone.fill,
        borderRadius: BorderRadius.circular(ZenRadius.pill),
        border: outline
            ? Border.all(color: tone.ink.withValues(alpha: .24))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null)
            Icon(icon, color: tone.ink, size: large ? 16 : 14)
          else if (dot)
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tone.ink,
              ),
              child: const SizedBox.square(dimension: 6),
            ),
          if (icon != null || dot) const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium!.tabular.copyWith(
                fontSize: large ? 12 : 11,
                color: tone.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum ConnectionKind { lan, cloud, ble, offline, unlinked }

extension ConnectionVisuals on ConnectionKind {
  ZenTone tone(ZenTokens c) => switch (this) {
    ConnectionKind.lan => c.lan,
    ConnectionKind.cloud => c.cloud,
    ConnectionKind.ble => c.ble,
    ConnectionKind.offline => c.offline,
    ConnectionKind.unlinked => c.warning,
  };
  IconData get icon => switch (this) {
    ConnectionKind.lan => LucideIcons.wifi,
    ConnectionKind.cloud => LucideIcons.cloud,
    ConnectionKind.ble => LucideIcons.bluetooth,
    ConnectionKind.offline => LucideIcons.cloudOff,
    ConnectionKind.unlinked => LucideIcons.unlink,
  };
}

class ConnectionStatusPill extends StatelessWidget {
  const ConnectionStatusPill({
    super.key,
    required this.kind,
    required this.label,
    required this.onTap,
  });
  final ConnectionKind kind;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        // The pressed highlight already gives feedback. A long-lived ripple
        // keeps invalidating the backdrop underneath the open sheet.
        splashFactory: NoSplash.splashFactory,
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: StatusBadge(
              label: label,
              tone: kind.tone(context.zenTokens),
              icon: kind.icon,
              large: true,
              outline: true,
            ),
          ),
        ),
      ),
    ),
  );
}
