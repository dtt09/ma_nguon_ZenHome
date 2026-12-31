import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/haptic_helper.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';

/// Các phân loại thông báo trạng thái của ZenHome
enum ZenHomeStatusType { success, error, warning, caution }

/// Status and acknowledgement dialog shared across the application.
class ZenHomeLuxuryDialog extends StatelessWidget {
  final ZenHomeStatusType type;
  final String title;
  final String message;
  final Map<String, String>? details;
  final String? primaryButtonText;
  final String? secondaryButtonText;
  final VoidCallback? onPrimaryPressed;
  final VoidCallback? onSecondaryPressed;

  const ZenHomeLuxuryDialog({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    this.details,
    this.primaryButtonText,
    this.secondaryButtonText,
    this.onPrimaryPressed,
    this.onSecondaryPressed,
  });

  IconData _getIconData() {
    switch (type) {
      case ZenHomeStatusType.success:
        return LucideIcons.circleCheck;
      case ZenHomeStatusType.error:
        return LucideIcons.circleX;
      case ZenHomeStatusType.warning:
        return LucideIcons.triangleAlert;
      case ZenHomeStatusType.caution:
        return LucideIcons.shield;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final tone = switch (type) {
      ZenHomeStatusType.success => c.lan,
      ZenHomeStatusType.error => c.danger,
      ZenHomeStatusType.warning || ZenHomeStatusType.caution => c.warning,
    };
    final text = Theme.of(context).textTheme;
    void close(VoidCallback? action) {
      HapticHelper.light();
      Navigator.of(context, rootNavigator: true).pop();
      action?.call();
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(20),
      child: ZenGlassDialogSurface(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: tone.fill,
              child: Icon(_getIconData(), size: 26, color: tone.ink),
            ),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: text.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
            if (details?.isNotEmpty ?? false) ...[
              const SizedBox(height: 16),
              ZenSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final row in details!.entries)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text.rich(
                          TextSpan(
                            style: text.bodySmall,
                            children: [
                              TextSpan(text: '${row.key}  '),
                              TextSpan(text: row.value, style: text.titleSmall),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label:
                  primaryButtonText ??
                  context.tr(
                    type == ZenHomeStatusType.error ? 'btn_close' : 'btn_agree',
                  ),
              onPressed: () => close(onPrimaryPressed),
            ),
            if (secondaryButtonText != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => close(onSecondaryPressed),
                child: Text(secondaryButtonText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _showLuxuryStatusDialog(
  BuildContext context, {
  required ZenHomeLuxuryDialog dialog,
}) {
  final bool disableAnimations =
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.zenTokens.scrim,
    transitionDuration: disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 220),
    pageBuilder: (ctx, animation, secondaryAnimation) => dialog,
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      if (disableAnimations) return child;
      final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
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

Future<void> showZenHomeSuccessDialog(
  BuildContext context, {
  required String title,
  required String message,
  Map<String, String>? details,
  String? buttonText,
  VoidCallback? onDismiss,
}) {
  HapticHelper.heavy();
  return _showLuxuryStatusDialog(
    context,
    dialog: ZenHomeLuxuryDialog(
      type: ZenHomeStatusType.success,
      title: title,
      message: message,
      details: details,
      primaryButtonText: buttonText,
      onPrimaryPressed: onDismiss,
    ),
  );
}

Future<void> showZenHomeErrorDialog(
  BuildContext context, {
  required String title,
  required String message,
  Map<String, String>? details,
  String? buttonText,
  VoidCallback? onDismiss,
}) {
  HapticHelper.errorVibrate();
  return _showLuxuryStatusDialog(
    context,
    dialog: ZenHomeLuxuryDialog(
      type: ZenHomeStatusType.error,
      title: title,
      message: message,
      details: details,
      primaryButtonText: buttonText ?? context.tr('btn_close'),
      onPrimaryPressed: onDismiss,
    ),
  );
}

Future<void> showZenHomeWarningDialog(
  BuildContext context, {
  required String title,
  required String message,
  Map<String, String>? details,
  String? buttonText,
  VoidCallback? onDismiss,
}) {
  HapticHelper.warning();
  return _showLuxuryStatusDialog(
    context,
    dialog: ZenHomeLuxuryDialog(
      type: ZenHomeStatusType.warning,
      title: title,
      message: message,
      details: details,
      primaryButtonText: buttonText ?? context.tr('btn_understood'),
      onPrimaryPressed: onDismiss,
    ),
  );
}

/// A destructive action requires an explicit choice.
Future<bool> showZenHomeCautionDialog(
  BuildContext context, {
  required String title,
  required String warningText,
  String? cautionDetails,
  String confirmText = 'Xác nhận thực hiện',
  String cancelText = 'Hủy bỏ',
  bool isDanger = true,
}) async {
  HapticHelper.warning();
  final c = context.zenTokens;
  final tone = isDanger ? c.danger : c.warning;
  final text = Theme.of(context).textTheme;
  final result = await showZenGlassDialog<bool>(
    context: context,
    barrierDismissible: false,
    maxWidth: 390,
    builder: (ctx) {
      void confirm() {
        HapticHelper.medium();
        Navigator.pop(ctx, true);
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: tone.fill,
            child: Icon(LucideIcons.triangleAlert, color: tone.ink, size: 26),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(
            warningText,
            style: text.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (cautionDetails != null && cautionDetails.isNotEmpty) ...[
            const SizedBox(height: 12),
            ZenSurface(
              color: tone.fill,
              borderColor: tone.fill,
              radius: 14,
              child: Text(
                cautionDetails,
                style: text.bodySmall!.copyWith(color: tone.ink),
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (isDanger)
            DestructiveButton(label: confirmText, onPressed: confirm)
          else
            PrimaryButton(label: confirmText, onPressed: confirm),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () {
              HapticHelper.light();
              Navigator.pop(ctx, false);
            },
            child: Text(cancelText),
          ),
        ],
      );
    },
  );

  return result == true;
}

// ==============================================================================
// CÁC HÀM VÀ LỚP BẢO LƯU TƯƠNG THÍCH (BACKWARD COMPATIBILITY ALIASES)
// ==============================================================================
typedef ZaloPayStatusType = ZenHomeStatusType;
typedef ZaloPayStatusDialog = ZenHomeLuxuryDialog;

Future<void> showZaloPaySuccessDialog(
  BuildContext context, {
  required String title,
  required String message,
  Map<String, String>? details,
  String? buttonText,
  VoidCallback? onDismiss,
}) => showZenHomeSuccessDialog(
  context,
  title: title,
  message: message,
  details: details,
  buttonText: buttonText,
  onDismiss: onDismiss,
);

Future<void> showZaloPayErrorDialog(
  BuildContext context, {
  required String title,
  required String message,
  Map<String, String>? details,
  String? buttonText,
  VoidCallback? onDismiss,
}) => showZenHomeErrorDialog(
  context,
  title: title,
  message: message,
  details: details,
  buttonText: buttonText,
  onDismiss: onDismiss,
);

Future<void> showZaloPayWarningDialog(
  BuildContext context, {
  required String title,
  required String message,
  Map<String, String>? details,
  String? buttonText,
  VoidCallback? onDismiss,
}) => showZenHomeWarningDialog(
  context,
  title: title,
  message: message,
  details: details,
  buttonText: buttonText,
  onDismiss: onDismiss,
);

Future<bool> showCautionConfirmDialog(
  BuildContext context, {
  required String title,
  required String warningText,
  String? cautionDetails,
  String confirmText = 'Xác nhận thực hiện',
  String cancelText = 'Hủy bỏ',
  bool isDanger = true,
}) => showZenHomeCautionDialog(
  context,
  title: title,
  warningText: warningText,
  cautionDetails: cautionDetails,
  confirmText: confirmText,
  cancelText: cancelText,
  isDanger: isDanger,
);
