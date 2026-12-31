import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

class PasswordStrengthEvaluation {
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasLowercase;
  final bool hasNumber;
  final bool hasSpecialChar;

  const PasswordStrengthEvaluation({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasNumber,
    required this.hasSpecialChar,
  });

  int get passedCount =>
      (hasMinLength ? 1 : 0) +
      (hasUppercase ? 1 : 0) +
      (hasLowercase ? 1 : 0) +
      (hasNumber ? 1 : 0) +
      (hasSpecialChar ? 1 : 0);

  double get percent => passedCount / 5.0;

  bool get isValid => passedCount == 5;
}

class PasswordStrengthCard extends StatelessWidget {
  final String password;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  const PasswordStrengthCard({
    super.key,
    required this.password,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 16.0,
  });

  static PasswordStrengthEvaluation evaluate(String password) {
    return PasswordStrengthEvaluation(
      hasMinLength: password.length >= 8,
      hasUppercase: password.contains(RegExp(r'[A-Z]')),
      hasLowercase: password.contains(RegExp(r'[a-z]')),
      hasNumber: password.contains(RegExp(r'[0-9]')),
      hasSpecialChar: password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>]')),
    );
  }

  static bool isPasswordValid(String password) => evaluate(password).isValid;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    final values = evaluate(password);
    final rules = [
      (values.hasMinLength, l.req_min_length),
      (values.hasUppercase, l.req_uppercase),
      (values.hasLowercase, l.req_lowercase),
      (values.hasNumber, l.req_number),
      (values.hasSpecialChar, l.req_special_char),
    ];
    return RepaintBoundary(
      child: ZenSurface(
        color: c.subtle,
        radius: borderRadius,
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              label: l.uiPasswordRules('${values.passedCount}'),
              child: Row(
                children: [
                  for (final (i, _) in rules.indexed)
                    Expanded(
                      child: Container(
                        height: 5,
                        margin: EdgeInsetsDirectional.only(end: i == 4 ? 0 : 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: i < values.passedCount
                              ? c.accentPrimary
                              : c.borderStrong,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final rule in rules)
              Semantics(
                label: rule.$1
                    ? l.uiRuleMet(rule.$2)
                    : l.uiRuleMissing(rule.$2),
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          rule.$1
                              ? LucideIcons.circleCheck
                              : LucideIcons.circle,
                          size: 15,
                          color: rule.$1 ? c.accentOnSoft : c.textMuted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rule.$2,
                          style: type.bodySmall!.copyWith(
                            color: rule.$1 ? c.accentOnSoft : c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Only the checklist listens to each keystroke.
class LivePasswordRules extends StatelessWidget {
  const LivePasswordRules({super.key, required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (_, value, _) => PasswordStrengthCard(password: value.text),
      );
}
