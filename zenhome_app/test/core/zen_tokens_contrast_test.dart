import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';

double _ratio(Color foreground, Color background) {
  final a = Color.alphaBlend(foreground, background).computeLuminance();
  final b = background.computeLuminance();
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

void main() {
  for (final preset in AppThemePreset.values) {
    for (final mode in Brightness.values) {
      test(
        '${preset.name} ${mode.name} text, actions and status pairs meet AA',
        () {
          final theme = mode == Brightness.dark
              ? AppTheme.getDarkTheme(preset)
              : AppTheme.getLightTheme(preset);
          final c = theme.extension<ZenTokens>()!;
          expect(c.dock.a, greaterThanOrEqualTo(.96));
          expect(theme.textTheme.bodyMedium!.fontFamily, 'Be Vietnam Pro');
          expect(ThemePresetConfig.fromString(preset.name), preset);
          final pairs = {
            'body on canvas': ZenTone(c.textPrimary, c.canvas),
            'body on card': ZenTone(c.textPrimary, c.card),
            'caption on card': ZenTone(c.textMuted, c.card),
            'caption on canvas': ZenTone(c.textMuted, c.canvas),
            'caption on sheet': ZenTone(c.textMuted, c.elevated),
            'secondary on card': ZenTone(c.textSecondary, c.card),
            'secondary on canvas': ZenTone(c.textSecondary, c.canvas),
            'primary action': ZenTone(c.textInverse, c.accentPrimary),
            'action pressed': ZenTone(c.textInverse, c.accentHoverPressed),
            'selected label': ZenTone(c.accentOnSoft, c.accentSoft),
            'destructive action': ZenTone(c.onDangerSolid, c.dangerSolid),
            'link': ZenTone(c.accentPrimary, c.canvas),
            'link on card': ZenTone(c.accentPrimary, c.card),
            'pending': c.pending,
            'LAN': c.lan,
            'BLE': c.ble,
            'cloud': c.cloud,
            'offline': c.offline,
            'warning': c.warning,
            'danger': c.danger,
            'light': c.light,
            'fan': c.fan,
            'sleep': c.sleep,
            'water': c.water,
            'plug': c.plug,
            'media': c.entertainment,
          };
          for (final entry in pairs.entries) {
            expect(
              _ratio(entry.value.ink, entry.value.fill),
              greaterThanOrEqualTo(4.5),
              reason: entry.key,
            );
          }
        },
      );
    }
  }
}
