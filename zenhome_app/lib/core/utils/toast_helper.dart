import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/haptic_helper.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

void showFloatingToast(
  BuildContext context,
  String title,
  String message, {
  bool isError = false,
}) {
  if (isError) {
    HapticHelper.errorVibrate();
  } else {
    HapticHelper.medium();
  }

  final c = context.zenTokens;
  final tone = isError ? c.danger : c.lan;
  final text = Theme.of(context).textTheme;
  final animatedToast = Semantics(
    liveRegion: true,
    child: ZenSurface(
      tier: ZenSurfaceTier.frostedOverlay,
      padding: const EdgeInsets.all(14),
      radius: 16,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tone.fill,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isError ? LucideIcons.circleAlert : LucideIcons.check,
              size: 22,
              color: tone.ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                if (message.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(message, style: text.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(bottom: 20, left: 16, right: 16),
      duration: const Duration(seconds: 3),
      content: animatedToast,
    ),
  );
}
