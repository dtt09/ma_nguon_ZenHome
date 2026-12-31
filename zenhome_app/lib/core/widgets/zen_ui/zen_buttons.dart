import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

typedef ZenAction = FutureOr<void> Function();

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.compact = false,
    this.expand = true,
  });
  final String label;
  final IconData? icon;
  final ZenAction? onPressed;
  final bool isLoading, compact, expand;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return _Action(
      label: label,
      onPressed: onPressed,
      icon: icon,
      loading: isLoading,
      compact: compact,
      expand: expand,
      background: c.accentPrimary,
      pressed: c.accentHoverPressed,
      ink: c.textInverse,
    );
  }
}

class DestructiveButton extends StatelessWidget {
  const DestructiveButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.tonal = false,
    this.compact = false,
    this.expand = true,
  });
  final String label;
  final IconData? icon;
  final ZenAction? onPressed;
  final bool isLoading, tonal, compact, expand;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return _Action(
      label: label,
      onPressed: onPressed,
      icon: icon,
      loading: isLoading,
      compact: compact,
      expand: expand,
      background: tonal ? c.danger.fill : c.dangerSolid,
      pressed: tonal
          ? Color.alphaBlend(c.danger.ink.withValues(alpha: .10), c.danger.fill)
          : const Color(0xFF911A23),
      ink: tonal ? c.danger.ink : c.onDangerSolid,
    );
  }
}

class _Action extends StatefulWidget {
  const _Action({
    required this.label,
    required this.onPressed,
    required this.icon,
    required this.loading,
    required this.compact,
    required this.expand,
    required this.background,
    required this.pressed,
    required this.ink,
  });
  final String label;
  final IconData? icon;
  final ZenAction? onPressed;
  final bool loading, compact, expand;
  final Color background, pressed, ink;
  @override
  State<_Action> createState() => _ActionState();
}

class _ActionState extends State<_Action> {
  bool _busy = false;
  Future<void> _submit() async {
    if (_busy || widget.loading || widget.onPressed == null) return;
    final result = widget.onPressed!();
    if (result is Future<void>) {
      if (!mounted) return;
      setState(() => _busy = true);
      try {
        await result;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final busy = _busy || widget.loading;
    final enabled = !busy && widget.onPressed != null;
    final paint = enabled || busy;
    final ink = paint ? widget.ink : c.textMuted;
    final button = FilledButton(
      onPressed: enabled ? _submit : null,
      style: ButtonStyle(
        animationDuration: ZenMotion.of(context, ZenMotion.micro),
        minimumSize: WidgetStatePropertyAll(Size(48, widget.compact ? 48 : 52)),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(
            horizontal: widget.compact ? 12 : 20,
            vertical: 12,
          ),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ZenRadius.lg),
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => !paint
              ? c.sunken
              : s.contains(WidgetState.pressed)
              ? widget.pressed
              : widget.background,
        ),
        foregroundColor: WidgetStatePropertyAll(ink),
        elevation: const WidgetStatePropertyAll(0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (busy || widget.icon != null) ...[
            if (busy)
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  value: MediaQuery.disableAnimationsOf(context) ? 0.75 : null,
                  color: ink,
                  strokeWidth: 2,
                ),
              )
            else
              Icon(widget.icon, size: 19, color: ink),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w600,
                fontSize: widget.compact ? 13 : 15,
              ),
            ),
          ),
        ],
      ),
    );
    if (!widget.expand) return button;
    return LayoutBuilder(
      builder: (_, box) => box.hasBoundedWidth
          ? SizedBox(width: box.maxWidth, child: button)
          : button,
    );
  }
}
