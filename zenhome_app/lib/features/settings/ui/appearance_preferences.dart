import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/zen_ui/zen_glass_panel.dart';
import '../../../core/widgets/zen_ui/zen_glass_preference.dart';
import '../../../core/utils/localization_extension.dart';

class AppearancePreferences extends StatelessWidget {
  const AppearancePreferences({
    super.key,
    required this.mode,
    required this.language,
    required this.onThemeChanged,
    required this.onLanguageChanged,
    this.preset,
    this.onPresetChanged,
  });

  final ThemeMode mode;
  final String language;
  final void Function(ThemeMode, Offset) onThemeChanged;
  final ValueChanged<String> onLanguageChanged;

  final AppThemePreset? preset;
  final ValueChanged<AppThemePreset>? onPresetChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final label = Theme.of(context).textTheme.titleSmall;
    final palette = ThemePresetConfig.presets;
    String name(ThemePresetConfig item) =>
        language == 'en' ? item.titleEn : item.titleVi;
    final selected = ThemePresetConfig.fromPreset(
      preset ?? AppThemePreset.emeraldZen,
    );
    final scale = MediaQuery.textScalerOf(context);
    final themes = [
      (ThemeMode.light, LucideIcons.sun, context.tr('theme_light')),
      (ThemeMode.system, LucideIcons.monitor, context.tr('theme_system')),
      (ThemeMode.dark, LucideIcons.moon, context.tr('theme_dark')),
    ];
    Widget choice(ThemePresetConfig p) {
      final current = p.preset == preset;
      final swatch = Theme.of(context).brightness == Brightness.dark
          ? p.dark
          : p.light;
      return Semantics(
        button: true,
        selected: current,
        child: Material(
          color: current ? c.accentSoft : c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: current ? c.accentPrimary : c.borderSubtle,
              width: current ? 1.5 : 1,
            ),
          ),
          child: InkWell(
            key: ValueKey('preset-${p.preset.name}'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => !current ? onPresetChanged?.call(p.preset) : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: swatch.primary,
                    ),
                    child: SizedBox.square(
                      dimension: 20,
                      child: current
                          ? Icon(
                              LucideIcons.check,
                              size: 15,
                              color: c.textInverse,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name(p),
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        fontSize: 13,
                        color: current ? c.accentOnSoft : c.textPrimary,
                        fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget controls({required bool compact}) => Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.uiDisplayMode, style: label),
          const SizedBox(height: 8),
          _Segments(
            minWidth: 86,
            children: [
              for (final entry in themes)
                Builder(
                  builder: (buttonContext) => _Choice(
                    label: entry.$3,
                    icon: entry.$2,
                    active: mode == entry.$1,
                    onPressed: () {
                      if (mode == entry.$1) return;
                      final box =
                          buttonContext.findRenderObject()! as RenderBox;
                      onThemeChanged(
                        entry.$1,
                        box.localToGlobal(box.size.center(Offset.zero)),
                      );
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!compact) ...[const _GlassControl(), const SizedBox(height: 16)],
          Text(context.tr('language'), style: label),
          const SizedBox(height: 8),
          _Segments(
            minWidth: 87,
            children: [
              for (final item in const [
                ('vi', 'Tiếng Việt'),
                ('en', 'English'),
              ])
                _Choice(
                  label: item.$2,
                  active: item.$1 == language,
                  onPressed: () {
                    if (item.$1 != language) onLanguageChanged(item.$1);
                  },
                ),
            ],
          ),
          if (compact) ...[const SizedBox(height: 16), const _GlassControl()],
          if (onPresetChanged != null) ...[
            const SizedBox(height: 16),
            Divider(height: 1, color: c.borderSubtle),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(context.tr('theme_preset_title'), style: label),
                Text(
                  name(selected),
                  style: Theme.of(
                    context,
                  ).textTheme.labelMedium!.copyWith(color: c.accentPrimary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              key: const PageStorageKey('settings-color-palette'),
              builder: (context, box) {
                final columns = box.maxWidth >= scale.scale(250) ? 2 : 1;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in palette)
                      SizedBox(
                        width: (box.maxWidth - (columns - 1) * 8) / columns,
                        child: choice(p),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );

    // A settings list already provides vertical scrolling. A bounded host
    // needs its own viewport and keeps both primary choices above the detail.
    return LayoutBuilder(
      builder: (context, bounds) {
        if (!bounds.hasBoundedHeight) return controls(compact: false);
        final compact = bounds.maxHeight < scale.scale(420);
        return SingleChildScrollView(child: controls(compact: compact));
      },
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments({required this.children, required this.minWidth});
  final List<Widget> children;
  final double minWidth;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.zenTokens.subtle,
      borderRadius: BorderRadius.circular(16),
    ),
    padding: const EdgeInsets.all(4),
    child: LayoutBuilder(
      builder: (context, box) {
        final stacked =
            box.maxWidth <
            children.length * MediaQuery.textScalerOf(context).scale(minWidth);
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              )
            : Row(
                children: [for (final item in children) Expanded(child: item)],
              );
      },
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.active,
    required this.onPressed,
    this.icon,
  });
  final String label;
  final bool active;
  final VoidCallback onPressed;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final ink = active ? c.accentOnSoft : c.textSecondary;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? c.card : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: ink, size: 16),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      fontSize: 13,
                      color: ink,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassControl extends StatelessWidget {
  const _GlassControl();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final reduced = ZenGlassPanel.reduced(context);
    final setting = ZenGlassPreference.shared;
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return ValueListenableBuilder<bool>(
      valueListenable: setting,
      builder: (context, enabled, _) {
        Future<void> change(bool next) async {
          final saved = await setting.setEnabled(next);
          if (!saved && context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l.uiGlassSessionOnly)));
          }
        }

        return MergeSemantics(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => change(!enabled),
            child: Row(
              children: [
                Icon(LucideIcons.layers, color: c.accentPrimary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.uiGlassTitle, style: type.titleSmall),
                      const SizedBox(height: 3),
                      Text(
                        reduced ? l.uiGlassReduced : l.uiGlassCaption,
                        style: type.bodySmall!.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  key: const ValueKey('settings-glass'),
                  value: enabled,
                  activeTrackColor: c.accentPrimary,
                  onChanged: change,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
