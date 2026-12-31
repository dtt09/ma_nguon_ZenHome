import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'zen_system_bars.dart';

part 'zen_tokens.dart';

/// Persisted by enum name. Keep names and keys stable across upgrades.
enum AppThemePreset {
  emeraldZen,
  midnightSapphire,
  amethystTwilight,
  champagneGold,
  rubyCoral,
  obsidianCyber,
}

@immutable
class ThemePresetConfig {
  final AppThemePreset preset;
  final String key, titleVi, titleEn;
  final IconData icon;
  final ZenAccent light, dark;
  const ThemePresetConfig({
    required this.preset,
    required this.key,
    required this.titleVi,
    required this.titleEn,
    required this.icon,
    required this.light,
    required this.dark,
  });
  Color get previewColor => light.primary;
  Color get primary => light.primary;
  Color get primaryDark => light.pressed;
  Color get primaryLight => dark.primary;
  Color get primaryAccent => dark.onSoft;
  LinearGradient get brandHero => LinearGradient(colors: [primary, primary]);
  static const presets = <ThemePresetConfig>[
    ThemePresetConfig(
      preset: AppThemePreset.emeraldZen,
      key: 'theme_preset_emerald',
      titleVi: 'Ngọc lục bảo',
      titleEn: 'Emerald',
      icon: LucideIcons.flower2,
      light: ZenAccent(
        Color(0xFF0B7469),
        Color(0xFF095C53),
        Color(0xFFE4F2F0),
        Color(0xFF095C53),
        Color(0xFF96C8C1),
      ),
      dark: ZenAccent(
        Color(0xFF33C2B0),
        Color(0xFF24A897),
        Color(0xFF122B29),
        Color(0xFF5CE0CF),
        Color(0xFF1F5E57),
      ),
    ),
    ThemePresetConfig(
      preset: AppThemePreset.midnightSapphire,
      key: 'theme_preset_sapphire',
      titleVi: 'Lam Sapphire',
      titleEn: 'Sapphire',
      icon: LucideIcons.droplet,
      light: ZenAccent(
        Color(0xFF205C94),
        Color(0xFF194A77),
        Color(0xFFE6F1FC),
        Color(0xFF1C4A75),
        Color(0xFF9EC1E8),
      ),
      dark: ZenAccent(
        Color(0xFF76B7F4),
        Color(0xFF5D9CDC),
        Color(0xFF12273E),
        Color(0xFF9DCEFF),
        Color(0xFF34597C),
      ),
    ),
    ThemePresetConfig(
      preset: AppThemePreset.amethystTwilight,
      key: 'theme_preset_amethyst',
      titleVi: 'Thạch anh',
      titleEn: 'Amethyst',
      icon: LucideIcons.sparkles,
      light: ZenAccent(
        Color(0xFF674599),
        Color(0xFF513579),
        Color(0xFFF2ECFA),
        Color(0xFF53367F),
        Color(0xFFC7B4E5),
      ),
      dark: ZenAccent(
        Color(0xFFC1A4F4),
        Color(0xFFA088DE),
        Color(0xFF271D3D),
        Color(0xFFDAC3FF),
        Color(0xFF654E84),
      ),
    ),
    ThemePresetConfig(
      preset: AppThemePreset.champagneGold,
      key: 'theme_preset_gold',
      titleVi: 'Hổ phách',
      titleEn: 'Amber',
      icon: LucideIcons.sun,
      light: ZenAccent(
        Color(0xFF8A540E),
        Color(0xFF70410B),
        Color(0xFFFCF1DD),
        Color(0xFF714008),
        Color(0xFFE4C18A),
      ),
      dark: ZenAccent(
        Color(0xFFF3BA69),
        Color(0xFFDBA150),
        Color(0xFF2C2212),
        Color(0xFFF9D296),
        Color(0xFF75552D),
      ),
    ),
    ThemePresetConfig(
      preset: AppThemePreset.rubyCoral,
      key: 'theme_preset_ruby',
      titleVi: 'Hồng ngọc',
      titleEn: 'Ruby',
      icon: LucideIcons.heart,
      light: ZenAccent(
        Color(0xFFA3335C),
        Color(0xFF842349),
        Color(0xFFFCEBF2),
        Color(0xFF842349),
        Color(0xFFE4ADC3),
      ),
      dark: ZenAccent(
        Color(0xFFF394B7),
        Color(0xFFD8739D),
        Color(0xFF361A27),
        Color(0xFFFFB7D1),
        Color(0xFF723B52),
      ),
    ),
    ThemePresetConfig(
      preset: AppThemePreset.obsidianCyber,
      key: 'theme_preset_cyber',
      titleVi: 'Titanium',
      titleEn: 'Titanium',
      icon: LucideIcons.layers,
      light: ZenAccent(
        Color(0xFF495D73),
        Color(0xFF394C62),
        Color(0xFFE8EEF4),
        Color(0xFF394C62),
        Color(0xFFB1C0CF),
      ),
      dark: ZenAccent(
        Color(0xFFB2C5DB),
        Color(0xFF92ABC6),
        Color(0xFF202B39),
        Color(0xFFD3E1F0),
        Color(0xFF4B6078),
      ),
    ),
  ];
  static ThemePresetConfig fromPreset(AppThemePreset preset) {
    return presets.firstWhere(
      (p) => p.preset == preset,
      orElse: () => presets.first,
    );
  }

  static AppThemePreset fromString(String? val) {
    if (val == null) return AppThemePreset.emeraldZen;
    for (final p in AppThemePreset.values) {
      if (p.name == val) return p;
    }
    return AppThemePreset.emeraldZen;
  }
}

/// Adapter for existing pages. Status colors do not depend on the preset.
class ZenThemeColorsExtension extends ThemeExtension<ZenThemeColorsExtension> {
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primaryAccent;
  final LinearGradient brandHero;
  final LinearGradient navPillGradient;
  final Color activeGlow;

  // Anti-Collision Dynamic Semantic Tokens
  final Color danger;
  final Color dangerLight;
  final LinearGradient dangerGradient;
  final Color warning;
  final Color warningLight;
  final LinearGradient warningGradient;
  final Color success;
  final Color successLight;
  final LinearGradient successGradient;
  final Color info;
  final Color infoLight;
  final LinearGradient infoGradient;
  final Color offline;

  const ZenThemeColorsExtension({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryAccent,
    required this.brandHero,
    required this.navPillGradient,
    required this.activeGlow,
    required this.danger,
    required this.dangerLight,
    required this.dangerGradient,
    required this.warning,
    required this.warningLight,
    required this.warningGradient,
    required this.success,
    required this.successLight,
    required this.successGradient,
    required this.info,
    required this.infoLight,
    required this.infoGradient,
    required this.offline,
  });

  @override
  ZenThemeColorsExtension copyWith({
    Color? primary,
    Color? primaryDark,
    Color? primaryLight,
    Color? primaryAccent,
    LinearGradient? brandHero,
    LinearGradient? navPillGradient,
    Color? activeGlow,
    Color? danger,
    Color? dangerLight,
    LinearGradient? dangerGradient,
    Color? warning,
    Color? warningLight,
    LinearGradient? warningGradient,
    Color? success,
    Color? successLight,
    LinearGradient? successGradient,
    Color? info,
    Color? infoLight,
    LinearGradient? infoGradient,
    Color? offline,
  }) {
    return ZenThemeColorsExtension(
      primary: primary ?? this.primary,
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryAccent: primaryAccent ?? this.primaryAccent,
      brandHero: brandHero ?? this.brandHero,
      navPillGradient: navPillGradient ?? this.navPillGradient,
      activeGlow: activeGlow ?? this.activeGlow,
      danger: danger ?? this.danger,
      dangerLight: dangerLight ?? this.dangerLight,
      dangerGradient: dangerGradient ?? this.dangerGradient,
      warning: warning ?? this.warning,
      warningLight: warningLight ?? this.warningLight,
      warningGradient: warningGradient ?? this.warningGradient,
      success: success ?? this.success,
      successLight: successLight ?? this.successLight,
      successGradient: successGradient ?? this.successGradient,
      info: info ?? this.info,
      infoLight: infoLight ?? this.infoLight,
      infoGradient: infoGradient ?? this.infoGradient,
      offline: offline ?? this.offline,
    );
  }

  @override
  ZenThemeColorsExtension lerp(
    ThemeExtension<ZenThemeColorsExtension>? other,
    double t,
  ) {
    if (other is! ZenThemeColorsExtension) return this;
    return ZenThemeColorsExtension(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primaryAccent: Color.lerp(primaryAccent, other.primaryAccent, t)!,
      brandHero:
          LinearGradient.lerp(brandHero, other.brandHero, t) ?? brandHero,
      navPillGradient:
          LinearGradient.lerp(navPillGradient, other.navPillGradient, t) ??
          navPillGradient,
      activeGlow: Color.lerp(activeGlow, other.activeGlow, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerLight: Color.lerp(dangerLight, other.dangerLight, t)!,
      dangerGradient:
          LinearGradient.lerp(dangerGradient, other.dangerGradient, t) ??
          dangerGradient,
      warning: Color.lerp(warning, other.warning, t)!,
      warningLight: Color.lerp(warningLight, other.warningLight, t)!,
      warningGradient:
          LinearGradient.lerp(warningGradient, other.warningGradient, t) ??
          warningGradient,
      success: Color.lerp(success, other.success, t)!,
      successLight: Color.lerp(successLight, other.successLight, t)!,
      successGradient:
          LinearGradient.lerp(successGradient, other.successGradient, t) ??
          successGradient,
      info: Color.lerp(info, other.info, t)!,
      infoLight: Color.lerp(infoLight, other.infoLight, t)!,
      infoGradient:
          LinearGradient.lerp(infoGradient, other.infoGradient, t) ??
          infoGradient,
      offline: Color.lerp(offline, other.offline, t)!,
    );
  }
}

extension ZenThemeContext on BuildContext {
  ZenTokens get zenTokens {
    final theme = Theme.of(this);
    return theme.extension<ZenTokens>() ??
        ZenTokens.forTheme(theme.brightness, ThemePresetConfig.presets.first);
  }

  ZenThemeColorsExtension get zenColors =>
      Theme.of(this).extension<ZenThemeColorsExtension>() ??
      AppTheme.legacy(zenTokens);
}

/// Legacy aliases retained for modules outside the presentation migration.
class AppColors {
  static const Color primary = Color(0xFF0B7469);
  static const Color primaryDark = Color(0xFF095C53);
  static const Color primaryLight = Color(0xFF33C2B0);
  static const Color primaryAccent = Color(0xFF5CE0CF);
  static const Color amberGlow = Color(0xFF9A4E09);
  static const Color amberDeep = Color(0xFF8A5100);
  static const Color champagneGold = Color(0xFF8A540E);
  static const Color cyanGlow = Color(0xFF11698E);
  static const Color cyanDeep = Color(0xFF175C8A);
  static const Color emeraldGlow = Color(0xFF146B4F);
  static const Color emeraldDeep = Color(0xFF095C53);
  static const Color roseGlow = Color(0xFFB4232E);
  static const Color purpleGlow = Color(0xFF5B459E);
  static const Color purpleDeep = Color(0xFF4D43A6);
  static const Color lightBg = Color(0xFFF4F2EE);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardElevated = Color(0xFFFAF9F7);
  static const Color lightCardBorder = Color(0xFFE2DDD5);
  static const Color lightText = Color(0xFF141918);
  static const Color lightTextMuted = Color(0xFF596360);
  static const Color darkBg = Color(0xFF0B0F14);
  static const Color darkCard = Color(0xFF141B24);
  static const Color darkCardElevated = Color(0xFF1C2531);
  static const Color darkCardBorder = Color(0xFF26303D);
  static const Color darkText = Color(0xFFF0F3F6);
  static const Color darkTextMuted = Color(0xFFA8B3C1);
  static const LinearGradient brandHero = LinearGradient(
    colors: [Color(0xFF0B7469), Color(0xFF095C53)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient mintHighlight = LinearGradient(
    colors: [Color(0xFF0F766E), Color(0xFF2DD4BF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient weatherDay = LinearGradient(
    colors: [Color(0xFF0284C7), Color(0xFF0B7469)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient weatherNight = LinearGradient(
    colors: [Color(0xFF0A0F1D), Color(0xFF1E1B4B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient lightOn = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient fanOn = LinearGradient(
    colors: [Color(0xFF06B6D4), Color(0xFF0284C7)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient deviceDefaultOn = LinearGradient(
    colors: [Color(0xFF0B7469), Color(0xFF10B981)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient navPillGradient = LinearGradient(
    colors: [Color(0xFF0B7469), Color(0xFF095C53)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class AppTheme {
  static const font = 'Be Vietnam Pro';
  static const fallback = ['Inter', 'Roboto', 'sans-serif'];
  static ThemeData get lightTheme => getLightTheme();
  static ThemeData get darkTheme => getDarkTheme();
  static ThemeData getLightTheme([
    AppThemePreset preset = AppThemePreset.emeraldZen,
  ]) => _get(Brightness.light, preset);
  static ThemeData getDarkTheme([
    AppThemePreset preset = AppThemePreset.emeraldZen,
  ]) => _get(Brightness.dark, preset);

  // Existing artwork with white foregrounds stays on a dark base in both modes.
  static ZenThemeColorsExtension legacy(ZenTokens c) {
    final dark = c.textInverse != Colors.white;
    final base = dark
        ? Color.lerp(c.accentPrimary, Colors.black, .54)!
        : c.accentPrimary;
    LinearGradient solid(Color color) => LinearGradient(colors: [color, color]);
    return ZenThemeColorsExtension(
      primary: c.accentPrimary,
      primaryDark: c.accentHoverPressed,
      primaryLight: c.accentPrimary,
      primaryAccent: c.accentOnSoft,
      brandHero: solid(base),
      navPillGradient: solid(base),
      activeGlow: c.accentPrimary,
      danger: c.danger.ink,
      dangerLight: c.danger.fill,
      dangerGradient: solid(c.dangerSolid),
      warning: c.warning.ink,
      warningLight: c.warning.fill,
      warningGradient: solid(const Color(0xFF8A5100)),
      success: c.lan.ink,
      successLight: c.lan.fill,
      successGradient: solid(const Color(0xFF146B4F)),
      info: c.cloud.ink,
      infoLight: c.cloud.fill,
      infoGradient: solid(const Color(0xFF175C8A)),
      offline: c.offline.ink,
    );
  }

  static TextTheme _typography(ZenTokens c) {
    TextStyle type(
      double size,
      double height,
      FontWeight weight, [
      Color? color,
    ]) => TextStyle(
      fontFamily: font,
      fontFamilyFallback: fallback,
      fontSize: size,
      height: height,
      fontWeight: weight,
      letterSpacing: 0,
      color: color ?? c.textPrimary,
    );
    final display = type(32, 1.18, FontWeight.w700);
    final headline = type(24, 1.25, FontWeight.w700);
    return TextTheme(
      displayLarge: display,
      displayMedium: display,
      displaySmall: display,
      headlineLarge: headline,
      headlineMedium: headline,
      headlineSmall: headline,
      titleLarge: type(20, 1.28, FontWeight.w700),
      titleMedium: type(16, 1.32, FontWeight.w600),
      titleSmall: type(14, 1.35, FontWeight.w600),
      bodyLarge: type(16, 1.45, FontWeight.w400),
      bodyMedium: type(14, 1.45, FontWeight.w400),
      bodySmall: type(13, 1.42, FontWeight.w400, c.textSecondary),
      labelLarge: type(14, 1.35, FontWeight.w600),
      labelMedium: type(12, 1.30, FontWeight.w600),
      labelSmall: type(11, 1.30, FontWeight.w500, c.textMuted),
    );
  }

  static ThemeData _get(Brightness brightness, AppThemePreset preset) {
    final c = ZenTokens.forTheme(
      brightness,
      ThemePresetConfig.fromPreset(preset),
    );
    final type = _typography(c);
    RoundedRectangleBorder shape(double radius) => RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: c.borderSubtle),
    );
    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(ZenRadius.md),
          borderSide: BorderSide(color: color, width: width),
        );
    final scheme = ColorScheme.fromSeed(
      seedColor: c.accentPrimary,
      brightness: brightness,
      primary: c.accentPrimary,
      onPrimary: c.textInverse,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.accentOnSoft,
      secondary: c.accentPrimary,
      onSecondary: c.textInverse,
      secondaryContainer: c.accentSoft,
      onSecondaryContainer: c.accentOnSoft,
      surface: c.card,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainer: c.elevated,
      surfaceContainerHighest: c.subtle,
      surfaceContainerLow: c.card,
      outline: c.borderStrong,
      outlineVariant: c.borderSubtle,
      scrim: c.scrim,
      error: c.danger.ink,
      onError: c.textInverse,
      errorContainer: c.danger.fill,
      onErrorContainer: c.danger.ink,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      primaryColor: c.accentPrimary,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      disabledColor: c.textDisabled,
      fontFamily: font,
      fontFamilyFallback: fallback,
      textTheme: type,
      iconTheme: IconThemeData(color: c.textPrimary, size: 24),
      primaryIconTheme: IconThemeData(color: c.textPrimary, size: 24),
      appBarTheme: AppBarThemeData(
        systemOverlayStyle: ZenSystemBars.styleFor(brightness),
        centerTitle: false,
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: type.titleLarge,
        iconTheme: IconThemeData(color: c.textPrimary),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: c.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        errorMaxLines: 4,
        border: field(c.borderStrong),
        enabledBorder: field(c.borderStrong),
        disabledBorder: field(c.borderSubtle),
        focusedBorder: field(c.borderFocus, 1.5),
        errorBorder: field(c.danger.ink),
        focusedErrorBorder: field(c.danger.ink, 1.5),
        hintStyle: type.bodyMedium!.copyWith(color: c.textMuted),
        errorStyle: type.bodySmall!.copyWith(color: c.danger.ink),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: c.accentPrimary,
          foregroundColor: c.textInverse,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.accentPrimary,
          side: BorderSide(color: c.borderStrong),
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: c.accentPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.card,
        elevation: 0,
        shape: shape(ZenRadius.card),
      ),
      dividerTheme: DividerThemeData(thickness: 1, color: c.borderSubtle),
      dialogTheme: DialogThemeData(
        backgroundColor: c.elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: type.titleLarge,
        contentTextStyle: type.bodyMedium,
        shape: shape(ZenRadius.sheet),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.elevated,
        elevation: 2,
        surfaceTintColor: Colors.transparent,
        shape: shape(ZenRadius.card),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.elevated,
        modalBackgroundColor: c.elevated,
        modalBarrierColor: c.scrim,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ZenRadius.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: type.bodyMedium!.copyWith(color: c.canvas),
        shape: shape(ZenRadius.lg),
      ),
      extensions: [c, legacy(c)],
    );
  }
}
