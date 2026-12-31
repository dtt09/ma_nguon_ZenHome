import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../utils/localization_extension.dart';
import 'zen_liquid_glass.dart';

class UserAvatar extends StatelessWidget {
  final double radius;
  final VoidCallback? onTap;
  final double blurSigma;
  final ZenGlassSurfaceMode surfaceMode;

  const UserAvatar({
    super.key,
    this.radius = 21,
    this.onTap,
    this.blurSigma = 0.0,
    this.surfaceMode = ZenGlassSurfaceMode.tintedGlass,
  });

  const UserAvatar.lightweight({super.key, this.radius = 21, this.onTap})
    : blurSigma = 0.0,
      surfaceMode = ZenGlassSurfaceMode.tintedGlass;

  static String initials(String input) {
    final parts = input
        .trim()
        .split(RegExp(r'[\s._-]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    return (parts.first.characters.first +
            (parts.length > 1 ? parts.last.characters.first : ''))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final c = context.zenTokens;
    final photo = user?.photoURL?.trim() ?? '';
    final name = user?.displayName?.trim() ?? '';
    final label = name.isNotEmpty
        ? name
        : (user?.email?.split('@').first ?? '');
    final diameter = radius * 2;
    Widget fallback() => ColoredBox(
      color: c.accentPrimary,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(radius * .14),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              initials(label),
              style: Theme.of(context).textTheme.titleSmall!.copyWith(
                fontSize: radius * .78,
                color: c.textInverse,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
    final face = ExcludeSemantics(
      child: ClipOval(
        child: SizedBox.square(
          dimension: diameter,
          child: photo.isEmpty
              ? fallback()
              : Image.network(
                  photo,
                  fit: BoxFit.cover,
                  cacheWidth:
                      (diameter * MediaQuery.devicePixelRatioOf(context))
                          .ceil(),
                  errorBuilder: (_, error, stack) => fallback(),
                  frameBuilder: (_, child, frame, _) =>
                      frame == null ? fallback() : child,
                ),
        ),
      ),
    );
    if (onTap == null) return face;
    return Semantics(
      button: true,
      label: label.isEmpty ? context.tr('profile_title') : label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap!();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(widthFactor: 1, heightFactor: 1, child: face),
          ),
        ),
      ),
    );
  }
}
