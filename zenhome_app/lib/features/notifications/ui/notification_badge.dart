import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';

class NotificationBadge extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onPressed;
  final double blurSigma;
  final ZenGlassSurfaceMode surfaceMode;

  const NotificationBadge({
    super.key,
    required this.unreadCount,
    required this.onPressed,
    this.blurSigma = 0.0,
    this.surfaceMode = ZenGlassSurfaceMode.tintedGlass,
  });

  const NotificationBadge.lightweight({
    super.key,
    required this.unreadCount,
    required this.onPressed,
  }) : blurSigma = 0.0,
       surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final hasUnread = unreadCount > 0;
    return Tooltip(
      message: hasUnread
          ? context.l10n.uiNoticesUnread('$unreadCount')
          : context.tr('notification_history_title'),
      child: Semantics(
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            radius: 24,
            onTap: () {
              HapticFeedback.selectionClick();
              onPressed();
            },
            child: SizedBox.square(
              dimension: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: c.card,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.borderSubtle),
                    ),
                    child: Icon(
                      LucideIcons.bell,
                      color: c.textPrimary,
                      size: 21,
                    ),
                  ),
                  if (hasUnread)
                    PositionedDirectional(
                      top: 5,
                      end: 5,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.dangerSolid,
                          border: Border.all(color: c.card, width: 2),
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
}
