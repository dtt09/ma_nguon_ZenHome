part of 'app_theme.dart';

/// Foreground and background travel together when switching themes.
@immutable
class ZenTone {
  final Color ink, fill;
  const ZenTone(this.ink, this.fill);
  ZenTone lerp(ZenTone other, double t) =>
      ZenTone(Color.lerp(ink, other.ink, t)!, Color.lerp(fill, other.fill, t)!);
}

@immutable
class ZenAccent {
  final Color primary, pressed, soft, onSoft, border;
  const ZenAccent(
    this.primary,
    this.pressed,
    this.soft,
    this.onSoft,
    this.border,
  );
  ZenAccent lerp(ZenAccent other, double t) => ZenAccent(
    Color.lerp(primary, other.primary, t)!,
    Color.lerp(pressed, other.pressed, t)!,
    Color.lerp(soft, other.soft, t)!,
    Color.lerp(onSoft, other.onSoft, t)!,
    Color.lerp(border, other.border, t)!,
  );
}

abstract final class ZenSpace {
  static const double xxs = 2,
      xs = 4,
      sm = 8,
      md = 12,
      lg = 16,
      page = 20,
      xl = 24,
      xxl = 32,
      huge = 40;
}

abstract final class ZenRadius {
  static const double xs = 8,
      sm = 12,
      md = 14,
      lg = 16,
      card = 20,
      sheet = 24,
      pill = 999;
}

abstract final class ZenMotion {
  static const instant = Duration.zero,
      micro = Duration(milliseconds: 120),
      fast = Duration(milliseconds: 180),
      normal = Duration(milliseconds: 240),
      sheet = Duration(milliseconds: 280);
  static Duration of(BuildContext context, [Duration duration = fast]) =>
      MediaQuery.disableAnimationsOf(context) ? instant : duration;
}

extension ZenNumericStyle on TextStyle {
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

@immutable
class ZenTokens extends ThemeExtension<ZenTokens> {
  final Color canvas,
      subtle,
      card,
      cardActive,
      elevated,
      dock,
      sunken,
      scrim,
      borderSubtle,
      borderStrong,
      borderDock,
      textPrimary,
      textSecondary,
      textMuted,
      textDisabled,
      textInverse,
      dangerSolid,
      onDangerSolid;
  final ZenTone lan,
      cloud,
      ble,
      offline,
      warning,
      danger,
      pending,
      light,
      fan,
      sleep,
      water,
      plug,
      entertainment;
  final ZenAccent accent;
  Color get borderFocus => accent.primary;
  Color get accentPrimary => accent.primary;
  Color get accentHoverPressed => accent.pressed;
  Color get accentSoft => accent.soft;
  Color get accentOnSoft => accent.onSoft;
  Color get accentBorder => accent.border;

  const ZenTokens({
    required this.canvas,
    required this.subtle,
    required this.card,
    required this.cardActive,
    required this.elevated,
    required this.dock,
    required this.sunken,
    required this.scrim,
    required this.borderSubtle,
    required this.borderStrong,
    required this.borderDock,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textDisabled,
    required this.textInverse,
    required this.dangerSolid,
    required this.onDangerSolid,
    required this.lan,
    required this.cloud,
    required this.ble,
    required this.offline,
    required this.warning,
    required this.danger,
    required this.pending,
    required this.light,
    required this.fan,
    required this.sleep,
    required this.water,
    required this.plug,
    required this.entertainment,
    required this.accent,
  });

  factory ZenTokens.forTheme(Brightness brightness, ThemePresetConfig preset) {
    if (brightness == Brightness.dark) {
      return ZenTokens(
        canvas: const Color(0xFF0B0F14),
        subtle: const Color(0xFF111720),
        card: const Color(0xFF141B24),
        cardActive: const Color(0xFF17222E),
        elevated: const Color(0xFF1C2531),
        dock: const Color(0xF5141B24),
        sunken: const Color(0xFF0F141B),
        scrim: const Color(0x8C000000),
        borderSubtle: const Color(0xFF26303D),
        borderStrong: const Color(0xFF3A4758),
        borderDock: const Color(0xFF26303D),
        textPrimary: const Color(0xFFF0F3F6),
        textSecondary: const Color(0xFFA8B3C1),
        textMuted: const Color(0xFF8A97A8),
        textDisabled: const Color(0xFF5B6777),
        textInverse: const Color(0xFF071412),
        dangerSolid: const Color(0xFFB4232E),
        onDangerSolid: const Color(0xFFFFFFFF),
        lan: const ZenTone(Color(0xFF4DD4A0), Color(0xFF10261F)),
        cloud: const ZenTone(Color(0xFF63B3ED), Color(0xFF122333)),
        ble: const ZenTone(Color(0xFFA89DF5), Color(0xFF1E1C36)),
        offline: const ZenTone(Color(0xFF97A3B2), Color(0xFF1E2631)),
        warning: const ZenTone(Color(0xFFF4BE5E), Color(0xFF2B2111)),
        danger: const ZenTone(Color(0xFFF8868E), Color(0xFF2E1518)),
        pending: const ZenTone(Color(0xFFA8B3C1), Color(0xFF1E2631)),
        light: const ZenTone(Color(0xFFF5B060), Color(0xFF2A1E11)),
        fan: const ZenTone(Color(0xFF5AC8EA), Color(0xFF10242E)),
        sleep: const ZenTone(Color(0xFFB09DF2), Color(0xFF1F1B33)),
        water: const ZenTone(Color(0xFF63B3ED), Color(0xFF122333)),
        plug: const ZenTone(Color(0xFF33C2B0), Color(0xFF122B29)),
        entertainment: const ZenTone(Color(0xFFF48FA9), Color(0xFF2B1720)),
        accent: preset.dark,
      );
    }
    return ZenTokens(
      canvas: const Color(0xFFF4F2EE),
      subtle: const Color(0xFFECE9E2),
      card: const Color(0xFFFFFFFF),
      cardActive: const Color(0xFFFAFDFC),
      elevated: const Color(0xFFFAF9F7),
      dock: const Color(0xF5FAF9F7),
      sunken: const Color(0xFFE8E4DC),
      scrim: const Color(0x66141918),
      borderSubtle: const Color(0xFFE2DDD5),
      borderStrong: const Color(0xFFC7C0B5),
      borderDock: const Color(0xFFDAD4CA),
      textPrimary: const Color(0xFF141918),
      textSecondary: const Color(0xFF4A5451),
      textMuted: const Color(0xFF596360),
      textDisabled: const Color(0xFF8A908D),
      textInverse: const Color(0xFFFFFFFF),
      dangerSolid: const Color(0xFFB4232E),
      onDangerSolid: const Color(0xFFFFFFFF),
      lan: const ZenTone(Color(0xFF146B4F), Color(0xFFE6F4EE)),
      cloud: const ZenTone(Color(0xFF175C8A), Color(0xFFE6F1F8)),
      ble: const ZenTone(Color(0xFF4D43A6), Color(0xFFEEECF9)),
      offline: const ZenTone(Color(0xFF4E5966), Color(0xFFECEEF1)),
      warning: const ZenTone(Color(0xFF8A5100), Color(0xFFFDF3E1)),
      danger: const ZenTone(Color(0xFFB4232E), Color(0xFFFDECEE)),
      pending: const ZenTone(Color(0xFF4A5451), Color(0xFFECE9E2)),
      light: const ZenTone(Color(0xFF9A4E09), Color(0xFFFDF1E6)),
      fan: const ZenTone(Color(0xFF11698E), Color(0xFFE6F3F8)),
      sleep: const ZenTone(Color(0xFF5B459E), Color(0xFFF0ECF8)),
      water: const ZenTone(Color(0xFF175C8A), Color(0xFFE6F1F8)),
      plug: const ZenTone(Color(0xFF0B7469), Color(0xFFE4F2F0)),
      entertainment: const ZenTone(Color(0xFFA63252), Color(0xFFFCECEF)),
      accent: preset.light,
    );
  }
  @override
  ZenTokens copyWith({
    Color? canvas,
    Color? subtle,
    Color? card,
    Color? cardActive,
    Color? elevated,
    Color? dock,
    Color? sunken,
    Color? scrim,
    Color? borderSubtle,
    Color? borderStrong,
    Color? borderDock,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? textDisabled,
    Color? textInverse,
    Color? dangerSolid,
    Color? onDangerSolid,
    ZenTone? lan,
    ZenTone? cloud,
    ZenTone? ble,
    ZenTone? offline,
    ZenTone? warning,
    ZenTone? danger,
    ZenTone? pending,
    ZenTone? light,
    ZenTone? fan,
    ZenTone? sleep,
    ZenTone? water,
    ZenTone? plug,
    ZenTone? entertainment,
    ZenAccent? accent,
  }) => ZenTokens(
    canvas: canvas ?? this.canvas,
    subtle: subtle ?? this.subtle,
    card: card ?? this.card,
    cardActive: cardActive ?? this.cardActive,
    elevated: elevated ?? this.elevated,
    dock: dock ?? this.dock,
    sunken: sunken ?? this.sunken,
    scrim: scrim ?? this.scrim,
    borderSubtle: borderSubtle ?? this.borderSubtle,
    borderStrong: borderStrong ?? this.borderStrong,
    borderDock: borderDock ?? this.borderDock,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    textDisabled: textDisabled ?? this.textDisabled,
    textInverse: textInverse ?? this.textInverse,
    dangerSolid: dangerSolid ?? this.dangerSolid,
    onDangerSolid: onDangerSolid ?? this.onDangerSolid,
    lan: lan ?? this.lan,
    cloud: cloud ?? this.cloud,
    ble: ble ?? this.ble,
    offline: offline ?? this.offline,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
    pending: pending ?? this.pending,
    light: light ?? this.light,
    fan: fan ?? this.fan,
    sleep: sleep ?? this.sleep,
    water: water ?? this.water,
    plug: plug ?? this.plug,
    entertainment: entertainment ?? this.entertainment,
    accent: accent ?? this.accent,
  );
  @override
  ZenTokens lerp(covariant ZenTokens? other, double t) {
    if (other == null || identical(this, other)) return this;
    return ZenTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardActive: Color.lerp(cardActive, other.cardActive, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      dock: Color.lerp(dock, other.dock, t)!,
      sunken: Color.lerp(sunken, other.sunken, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      borderDock: Color.lerp(borderDock, other.borderDock, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t)!,
      textInverse: Color.lerp(textInverse, other.textInverse, t)!,
      dangerSolid: Color.lerp(dangerSolid, other.dangerSolid, t)!,
      onDangerSolid: Color.lerp(onDangerSolid, other.onDangerSolid, t)!,
      lan: lan.lerp(other.lan, t),
      cloud: cloud.lerp(other.cloud, t),
      ble: ble.lerp(other.ble, t),
      offline: offline.lerp(other.offline, t),
      warning: warning.lerp(other.warning, t),
      danger: danger.lerp(other.danger, t),
      pending: pending.lerp(other.pending, t),
      light: light.lerp(other.light, t),
      fan: fan.lerp(other.fan, t),
      sleep: sleep.lerp(other.sleep, t),
      water: water.lerp(other.water, t),
      plug: plug.lerp(other.plug, t),
      entertainment: entertainment.lerp(other.entertainment, t),
      accent: accent.lerp(other.accent, t),
    );
  }
}
