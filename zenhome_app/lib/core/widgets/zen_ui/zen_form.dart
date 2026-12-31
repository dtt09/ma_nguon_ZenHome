import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/localization_extension.dart';

/// Scroll the title with the form. The keyboard must never trap a field or an action.
class ZenFormPage extends StatelessWidget {
  const ZenFormPage({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.leading,
    this.icon,
    this.actions = const [],
    this.footer,
    this.back = true,
    this.maxWidth = 480,
  });
  final String title;
  final String? subtitle;
  final Widget body;
  final Widget? leading, footer;
  final IconData? icon;
  final List<Widget> actions;
  final bool back;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.canvas,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: maxWidth,
                  minHeight: (box.maxHeight - 24).clamp(0, double.infinity),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (back || actions.isNotEmpty)
                          Row(
                            children: [
                              if (back) const BackButton(),
                              Expanded(
                                child: Wrap(
                                  alignment: WrapAlignment.end,
                                  spacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: actions,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 16),
                        if (leading != null || icon != null) ...[
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child:
                                leading ??
                                Container(
                                  decoration: BoxDecoration(
                                    color: c.accentSoft,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  width: 54,
                                  height: 54,
                                  child: Icon(
                                    icon,
                                    size: 26,
                                    color: c.accentOnSoft,
                                  ),
                                ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: back
                                ? type.headlineSmall
                                : type.headlineMedium,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: type.bodyMedium!.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        body,
                      ],
                    ),
                    if (footer != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: footer,
                      ),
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

class ZenField extends StatelessWidget {
  const ZenField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.focusNode,
    this.onTap,
    this.hint,
    this.error,
    this.onChanged,
    this.onSubmitted,
    this.keyboard,
    this.autofillHints,
    this.action = TextInputAction.next,
    this.obscure = false,
    this.onToggle,
    this.trailing,
    this.enabled = true,
    this.formatters,
    this.suffix,
    this.capitalization = TextCapitalization.none,
    this.readOnly = false,
  });
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final String? hint, error;
  final ValueChanged<String>? onChanged, onSubmitted;
  final TextInputType? keyboard;
  final Iterable<String>? autofillHints;
  final TextInputAction action;
  final bool obscure, enabled, readOnly;
  final VoidCallback? onToggle;
  final Widget? trailing, suffix;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization capitalization;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final isSecret = onToggle != null;
    final header = ExcludeSemantics(
      child: Text(
        label,
        style: type.labelLarge!.copyWith(color: c.textPrimary),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trailing == null) ...[
          header,
          const SizedBox(height: 8),
        ] else
          Wrap(
            spacing: 10,
            runSpacing: 0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [header, trailing!],
          ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onTap: onTap,
            keyboardType: keyboard,
            inputFormatters: formatters,
            enabled: enabled,
            obscureText: obscure,
            autocorrect: false,
            enableSuggestions: !isSecret && !obscure,
            readOnly: readOnly,
            textCapitalization: capitalization,
            autofillHints: autofillHints,
            textInputAction: action,
            scrollPadding: const EdgeInsets.fromLTRB(20, 24, 20, 82),
            onSubmitted: onSubmitted,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hint,
              hintMaxLines: 2,
              errorText: error,
              errorMaxLines: 6,
              fillColor: error == null ? c.card : c.danger.fill,
              filled: true,
              prefixIcon: Icon(icon, size: 19),
              suffixIcon: isSecret
                  ? IconButton(
                      tooltip: context.tr(
                        obscure ? 'show_password' : 'hide_password',
                      ),
                      icon: Icon(
                        obscure ? LucideIcons.eyeOff : LucideIcons.eye,
                        size: 19,
                      ),
                      onPressed: enabled ? onToggle : null,
                    )
                  : suffix,
            ),
          ),
        ),
      ],
    );
  }
}
