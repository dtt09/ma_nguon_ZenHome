import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/home_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';

void showEditHomePropertiesBottomSheet(
  BuildContext context,
  WidgetRef ref,
  SmartConfig home,
) {
  AppSheet.show<void>(context, (_) => _EditHomePropertiesContent(home: home));
}

class _EditHomePropertiesContent extends ConsumerStatefulWidget {
  final SmartConfig home;

  const _EditHomePropertiesContent({required this.home});

  @override
  ConsumerState<_EditHomePropertiesContent> createState() =>
      _EditHomePropertiesContentState();
}

class _EditHomePropertiesContentState
    extends ConsumerState<_EditHomePropertiesContent> {
  late TextEditingController _nameController;
  late String _selectedType;
  late String _selectedIcon;
  late String _selectedColorHex;
  late List<String> _activeRules;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.home.homeName);
    _selectedType = widget.home.homeType.isNotEmpty
        ? widget.home.homeType
        : 'townhouse';
    _selectedIcon = widget.home.homeIcon.isNotEmpty
        ? widget.home.homeIcon
        : 'home';
    _selectedColorHex = widget.home.homeColor.isNotEmpty
        ? widget.home.homeColor
        : '#0F766E';
    _activeRules = List<String>.from(widget.home.homeRules);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;
    final newName = _nameController.text.trim();
    if (newName.isEmpty) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('err_empty_home_name'),
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);
    HapticFeedback.mediumImpact();

    try {
      final success = await ref
          .read(homeConfigProvider)
          .updateHomeProperties(
            homeId: widget.home.userId,
            homeName: newName,
            homeIcon: _selectedIcon,
            homeType: _selectedType,
            homeColor: _selectedColorHex,
            homeRules: _activeRules,
          );

      if (mounted) {
        setState(() => _isSaving = false);
        if (success) {
          Navigator.pop(context);
          showFloatingToast(
            context,
            context.tr('toast_success'),
            context.tr('home_props_saved'),
          );
        } else {
          showFloatingToast(
            context,
            context.tr('error'),
            context.tr('err_save_home_props'),
            isError: true,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        showFloatingToast(
          context,
          context.tr('error'),
          '${context.tr('err_save_home_props')} $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final color = HomeHelper.getThemeColor(_selectedColorHex);
    final icon = HomeHelper.getIconData(_selectedIcon);
    final name = _nameController.text.trim();
    String clean(String key) =>
        context.tr(key).replaceFirst(RegExp(r':\s*$'), '');
    Widget heading(String key) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(clean(key), style: text.titleMedium),
    );
    const iconNames = [
      'home_type_townhouse',
      'home_type_villa',
      'home_type_apartment',
      'home_type_countryside',
      'home_type_office',
      'home_icon_eco',
      'home_icon_beach',
      'home_type_store',
      'home_icon_castle',
      'home_icon_warehouse',
    ];
    const colorNames = [
      'home_color_zen',
      'home_color_royal',
      'home_color_purple',
      'home_color_orange',
      'home_color_emerald',
      'home_color_ruby',
      'home_color_amber',
      'home_color_slate',
    ];
    Widget pick({
      required Widget sample,
      required String label,
      required bool selected,
      required VoidCallback onTap,
    }) {
      return Semantics(
        selected: selected,
        button: true,
        child: Tooltip(
          message: label,
          child: ZenSurface(
            color: selected ? c.accentSoft : c.card,
            borderColor: selected ? c.accentBorder : c.borderSubtle,
            radius: 14,
            padding: EdgeInsets.zero,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox.square(dimension: 50, child: Center(child: sample)),
          ),
        ),
      );
    }

    return AppSheet(
      title: context.tr('home_customization_title'),
      maxHeightFactor: .93,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZenSurface(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(
                      color.withValues(alpha: .12),
                      c.card,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    icon,
                    color: Color.lerp(color, c.textPrimary, .3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? context.tr('my_home_default') : name,
                        style: text.titleMedium,
                      ),
                      Text(
                        HomeHelper.getHomeTypeLabel(_selectedType, context),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: clean('enter_home_name'),
              hintText: context.tr('hint_home_name'),
              prefixIcon: const Icon(LucideIcons.house),
            ),
          ),
          heading('home_type_title'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in HomeHelper.availableHomeTypes)
                ChoiceChip(
                  backgroundColor: c.card,
                  selectedColor: c.accentSoft,
                  showCheckmark: false,
                  avatar: Icon(
                    type['icon'] as IconData,
                    size: 17,
                    color: c.textSecondary,
                  ),
                  label: Text(context.tr(type['labelKey'] as String)),
                  selected: _selectedType == type['id'],
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedType = type['id'] as String);
                  },
                ),
            ],
          ),
          heading('home_icon_title'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, item) in HomeHelper.availableIcons.indexed)
                pick(
                  label: context.tr(iconNames[index]),
                  sample: Icon(
                    item['icon'] as IconData,
                    color: _selectedIcon == item['id']
                        ? c.accentOnSoft
                        : c.textSecondary,
                    size: 22,
                  ),
                  selected: _selectedIcon == item['id'],
                  onTap: () =>
                      setState(() => _selectedIcon = item['id'] as String),
                ),
            ],
          ),
          heading('home_color_title'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, item) in HomeHelper.availableColors.indexed)
                Builder(
                  builder: (_) {
                    final hex = item['hex'] as String;
                    final selected =
                        _selectedColorHex.toLowerCase() == hex.toLowerCase();
                    return pick(
                      label: context.tr(colorNames[index]),
                      selected: selected,
                      sample: CircleAvatar(
                        radius: 16,
                        backgroundColor: item['color'] as Color,
                        child: selected
                            ? const Icon(
                                LucideIcons.check,
                                size: 18,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      onTap: () => setState(() => _selectedColorHex = hex),
                    );
                  },
                ),
            ],
          ),
          heading('home_rules_title'),
          Text(clean('home_rules_desc'), style: text.bodySmall),
          const SizedBox(height: 12),
          ZenSurface(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                for (final (index, rule)
                    in HomeHelper.ruleDefinitions.indexed) ...[
                  if (index > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(rule.icon, color: c.accentPrimary, size: 19),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                context.tr(rule.titleKey),
                                style: text.titleSmall,
                              ),
                            ),
                            Switch(
                              value: _activeRules.contains(rule.id),
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (v) {
                                    _activeRules.add(rule.id);
                                  } else {
                                    _activeRules.remove(rule.id);
                                  }
                                });
                              },
                            ),
                          ],
                        ),
                        if (rule.recommendedTypes.contains(_selectedType))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: StatusBadge(
                              label: context.tr('badge_recommended'),
                              tone: c.lan,
                            ),
                          ),
                        Text(context.tr(rule.descKey), style: text.bodySmall),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: context.tr('btn_save_changes'),
            onPressed: _handleSave,
            icon: LucideIcons.check,
            isLoading: _isSaving,
          ),
        ],
      ),
    );
  }
}
