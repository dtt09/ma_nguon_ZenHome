import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:pinput/pinput.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';

class PinEntry extends StatelessWidget {
  const PinEntry({
    super.key,
    required this.controller,
    required this.onCompleted,
    this.focusNode,
    this.readOnly = false,
    this.onChanged,
  });
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool readOnly;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String> onCompleted;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return Semantics(
      label: context.l10n.enter_6_digit_otp,
      child: LayoutBuilder(
        builder: (context, box) {
          const length = 6;
          final gap = math.min(8.0, box.maxWidth * .018);
          final width = math.min(
            54.0,
            (box.maxWidth - gap * (length - 1)) / length,
          );
          final pin = PinTheme(
            width: width,
            height: math.max(
              54.0,
              MediaQuery.textScalerOf(context).scale(22) + 16,
            ),
            textStyle: Theme.of(
              context,
            ).textTheme.titleLarge!.tabular.copyWith(color: c.textPrimary),
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.borderStrong),
              borderRadius: BorderRadius.circular(12),
            ),
          );
          return Pinput(
            length: length,
            controller: controller,
            focusNode: focusNode,
            readOnly: readOnly,
            defaultPinTheme: pin,
            focusedPinTheme: pin.copyDecorationWith(
              border: Border.all(color: c.accentPrimary, width: 2),
            ),
            submittedPinTheme: pin.copyDecorationWith(
              color: c.accentSoft,
              border: Border.all(color: c.accentBorder),
            ),
            separatorBuilder: (_) => SizedBox(width: gap),
            pinAnimationType: MediaQuery.disableAnimationsOf(context)
                ? PinAnimationType.none
                : PinAnimationType.fade,
            onChanged: onChanged,
            onCompleted: onCompleted,
          );
        },
      ),
    );
  }
}
