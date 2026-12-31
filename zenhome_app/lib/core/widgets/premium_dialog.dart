import 'package:flutter/material.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/haptic_helper.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

Future<bool?> showPremiumConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmText,
  required String cancelText,
  required VoidCallback onConfirm,
  bool isDanger = false,
  IconData? icon,
}) {
  if (isDanger) {
    HapticHelper.errorVibrate();
  } else {
    HapticHelper.light();
  }

  final c = context.zenTokens;
  final tone = isDanger ? c.danger : ZenTone(c.accentOnSoft, c.accentSoft);
  final text = Theme.of(context).textTheme;

  return showZenGlassDialog<bool>(
    context: context,
    builder: (ctx) {
      void submit() {
        onConfirm();
        Navigator.of(ctx).pop(true);
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            CircleAvatar(
              radius: 28,
              backgroundColor: tone.fill,
              child: Icon(icon, color: tone.ink, size: 26),
            ),
            const SizedBox(height: 16),
          ],
          Text(title, textAlign: TextAlign.center, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
          const SizedBox(height: 24),
          if (isDanger)
            DestructiveButton(label: confirmText, onPressed: submit)
          else
            PrimaryButton(label: confirmText, onPressed: submit),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(cancelText),
            ),
          ),
        ],
      );
    },
  );
}
