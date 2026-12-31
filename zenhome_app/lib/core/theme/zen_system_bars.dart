import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Leave system navigation available. Android paints its buttons or gesture
/// handle on top of the current route instead of adding a strip of its own.
class ZenSystemBars extends StatelessWidget {
  const ZenSystemBars({super.key, required this.child});

  final Widget child;

  static SystemUiOverlayStyle styleFor(Brightness brightness) {
    final icons = brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: brightness,
      statusBarIconBrightness: icons,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static void initialize() {
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    SystemChrome.setSystemUIOverlayStyle(
      styleFor(WidgetsBinding.instance.platformDispatcher.platformBrightness),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // A full route annotation keeps the bottom style present even when an
    // AppBar, dialog, theme transition or IME changes the top annotation.
    // Layout insets belong to the individual screen, not this background.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: styleFor(theme.brightness),
      child: ColoredBox(color: theme.scaffoldBackgroundColor, child: child),
    );
  }
}
