import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// A single tinted version of the existing ZenHome mark at all entry points.
class ZenBrandMark extends StatelessWidget {
  const ZenBrandMark({super.key, this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.accentPrimary,
        borderRadius: BorderRadius.circular(size * .30),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: EdgeInsets.all(size * .16),
          child: Image.asset(
            'public/zenhome_logo_transparent.png',
            color: c.textInverse,
            excludeFromSemantics: true,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
          ),
        ),
      ),
    );
  }
}
