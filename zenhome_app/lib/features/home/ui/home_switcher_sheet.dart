import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';
import 'package:zenhome_app/core/utils/home_helper.dart';
import 'package:zenhome_app/features/home/ui/edit_home_properties_sheet.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

void showHomeSwitcherBottomSheet(BuildContext context, WidgetRef ref) {
  HapticFeedback.lightImpact();
  AppSheet.show<void>(
    context,
    (sheetContext) => Consumer(
      builder: (ctx, watch, _) {
        final notifier = watch.watch(homeConfigProvider);
        final allHomes = notifier.availableHomes;
        final activeConfig = notifier.activeConfig;
        final c = ctx.zenTokens;
        final text = Theme.of(ctx).textTheme;
        void add() {
          HapticFeedback.lightImpact();
          // QUY TẮC: 1 TÀI KHOẢN CHỈ ĐƯỢC CÓ TỐI ĐA 1 NGÔI NHÀ TRỐNG ESP32
          final emptyEspHomeIndex = allHomes.indexWhere(
            (h) =>
                h.role == 'owner' &&
                (h.macAddress.isEmpty || h.macAddress == 'unknown_mac'),
          );

          if (emptyEspHomeIndex != -1) {
            _showExistingEmptyHomeNoticeDialog(
              context,
              ref,
              sheetContext,
              allHomes[emptyEspHomeIndex],
            );
          } else {
            _editName(context, ref, sheetContext);
          }
        }

        Widget homeRow(SmartConfig home) {
          final selected = home.userId == activeConfig.userId;
          final owner = home.role == 'owner';
          final tint = HomeHelper.getThemeColor(
            home.homeColor,
            defaultColor: c.accentPrimary,
          );
          final role = context.tr(
            owner
                ? 'owner_role'
                : home.role == 'co_owner'
                ? 'co_owner'
                : 'member_role',
          );
          final type = HomeHelper.getHomeTypeLabel(home.homeType, ctx);
          final name = home.homeName.isEmpty
              ? ctx.tr('my_home_default')
              : home.homeName;
          Future<void> select() async {
            Navigator.pop(sheetContext);
            if (selected) return;
            HapticFeedback.selectionClick();
            showFloatingToast(
              context,
              context.tr('switch_home'),
              context.l10n.switching_to_home(name),
            );
            try {
              await ref.read(homeConfigProvider).switchActiveHome(home.userId);
              if (context.mounted)
                showFloatingToast(
                  context,
                  context.tr('toast_success'),
                  context.l10n.switched_to_home(name),
                );
            } catch (_) {
              if (context.mounted)
                showFloatingToast(
                  context,
                  context.tr('error'),
                  context.tr('err_switch_home_failed'),
                  isError: true,
                );
            }
          }

          final menu = PopupMenuButton<String>(
            clipBehavior: Clip.antiAlias,
            tooltip: ctx.tr('manage_homes'),
            icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
            onSelected: (action) {
              switch (action) {
                case 'edit_properties':
                  showEditHomePropertiesBottomSheet(context, ref, home);
                case 'rename':
                  _editName(context, ref, sheetContext, home: home);
                case 'delete':
                  _showDeleteHomeDialog(context, ref, home);
              }
            },
            itemBuilder: (_) => [
              for (final entry in [
                (
                  'edit_properties',
                  LucideIcons.palette,
                  ctx.tr('home_customization_title'),
                ),
                ('rename', LucideIcons.pencil, ctx.tr('rename_home')),
                if (home.isSubHome)
                  ('delete', LucideIcons.trash2, ctx.tr('delete_home')),
              ])
                PopupMenuItem(
                  value: entry.$1,
                  child: Row(
                    children: [
                      Icon(
                        entry.$2,
                        color: entry.$1 == 'delete'
                            ? c.danger.ink
                            : c.textSecondary,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          entry.$3,
                          style: text.bodyMedium!.copyWith(
                            color: entry.$1 == 'delete'
                                ? c.danger.ink
                                : c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
          return Semantics(
            selected: selected,
            child: ZenSurface(
              key: ValueKey('home-${home.userId}'),
              color: selected ? c.accentSoft : c.card,
              borderColor: selected ? c.accentBorder : c.borderSubtle,
              onTap: select,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 8, 14),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final compact =
                      bounds.maxWidth <
                      MediaQuery.textScalerOf(context).scale(245);
                  final badge = Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        tint.withValues(alpha: .13),
                        c.card,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      HomeHelper.getIconData(home.homeIcon),
                      size: 22,
                      color: Color.lerp(tint, c.textPrimary, .32),
                    ),
                  );
                  final labels = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text('$type · $role', style: text.bodySmall),
                      const SizedBox(height: 4),
                      Text(
                        home.isHubLinked
                            ? context.l10n.device_count_label(
                                '${home.devices.length}',
                              )
                            : ctx.tr('hub_unlinked_short'),
                        style: text.labelMedium!.copyWith(
                          color: home.isHubLinked ? c.textMuted : c.warning.ink,
                        ),
                      ),
                    ],
                  );
                  final row = Row(
                    children: [
                      badge,
                      const SizedBox(width: 12),
                      if (!compact) Expanded(child: labels) else const Spacer(),
                      if (selected)
                        Icon(
                          LucideIcons.circleCheck,
                          size: 21,
                          color: c.accentOnSoft,
                        ),
                      if (owner) menu else const SizedBox(width: 8),
                    ],
                  );
                  if (!compact) return row;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [row, const SizedBox(height: 6), labels],
                  );
                },
              ),
            ),
          );
        }

        return AppSheet(
          title: ctx.l10n.uiHubSelect,
          subtitle: ctx.tr('multi_home_tip'),
          maxHeightFactor: .90,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (allHomes.isEmpty)
                EmptyState(
                  title: ctx.tr('no_home_to_switch'),
                  icon: LucideIcons.house,
                )
              else
                for (final home in allHomes) homeRow(home),
              const SizedBox(height: 6),
              PrimaryButton(
                label: ctx.tr('btn_add_home'),
                icon: LucideIcons.plus,
                onPressed: add,
              ),
            ],
          ),
        );
      },
    ),
  );
}

void _showExistingEmptyHomeNoticeDialog(
  BuildContext context,
  WidgetRef ref,
  BuildContext sheetContext,
  SmartConfig emptyHome,
) {
  final navigator = Navigator.of(context);
  showZenGlassDialog<void>(
    context: context,
    builder: (dialogCtx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminWarningBanner(
          title: context.tr('empty_esp_limit_title'),
          message: context.l10n.empty_esp_limit_desc(emptyHome.homeName),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: context.tr('btn_setup_esp_now'),
          onPressed: () async {
            Navigator.pop(dialogCtx);
            Navigator.pop(sheetContext);
            await ref
                .read(homeConfigProvider)
                .switchActiveHome(emptyHome.userId);
            if (navigator.mounted)
              navigator.push(
                MaterialPageRoute(
                  builder: (_) => WifiSetupScreen(targetHome: emptyHome),
                ),
              );
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.pop(dialogCtx),
          child: Text(context.tr('btn_cancel')),
        ),
      ],
    ),
  );
}

void _editName(
  BuildContext context,
  WidgetRef ref,
  BuildContext sheetContext, {
  SmartConfig? home,
}) {
  final create = home == null;
  final homeId =
      home?.userId ??
      'home_${FirebaseFirestore.instance.collection('users').doc().id}';
  final navigator = Navigator.of(context);
  var name = home?.homeName ?? '';
  String? error;
  bool busy = false;
  showZenGlassDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, update) {
        Future<void> submit() async {
          final value = name.trim();
          if (busy) return;
          if (value.isEmpty) {
            update(() => error = ctx.tr('err_empty_home_name'));
            return;
          }
          update(() {
            busy = true;
            error = null;
          });
          try {
            if (home == null) {
              final created = await ref
                  .read(homeConfigProvider)
                  .createNewHome(homeName: value, homeId: homeId);
              if (!dialogCtx.mounted || !sheetContext.mounted) return;
              if (created == null) {
                update(() => error = ctx.tr('err_create_home_failed'));
                return;
              }
              Navigator.pop(dialogCtx);
              Navigator.pop(sheetContext);
              if (context.mounted)
                showFloatingToast(
                  context,
                  context.tr('toast_success'),
                  context.tr('created_home_success'),
                );
              if (navigator.mounted)
                navigator.push(
                  MaterialPageRoute(
                    builder: (_) => WifiSetupScreen(targetHome: created),
                  ),
                );
            } else {
              final success = await ref
                  .read(homeConfigProvider)
                  .renameHome(home.userId, value);
              if (!ctx.mounted) return;
              if (!success) {
                update(() => error = ctx.tr('err_rename_home'));
                return;
              }
              Navigator.pop(dialogCtx);
              if (context.mounted)
                showFloatingToast(
                  context,
                  context.tr('toast_success'),
                  context.tr('msg_rename_home_success'),
                );
            }
          } catch (_) {
            if (ctx.mounted)
              update(
                () => error = ctx.tr(
                  create ? 'err_create_home_failed' : 'err_rename_home',
                ),
              );
          } finally {
            if (ctx.mounted) update(() => busy = false);
          }
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ctx.tr(create ? 'create_new_home' : 'rename_home'),
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              initialValue: home?.homeName,
              autofocus: true,
              maxLength: create ? 80 : null,
              enabled: !busy,
              textInputAction: TextInputAction.done,
              onChanged: (v) => name = v,
              onFieldSubmitted: (_) => submit(),
              decoration: InputDecoration(
                labelText: ctx
                    .tr('enter_home_name')
                    .replaceFirst(RegExp(r':\s*$'), ''),
                hintText: ctx.tr(
                  create ? 'hint_home_name' : 'hint_new_home_name',
                ),
                errorText: error,
                errorMaxLines: 4,
              ),
            ),
            if (create)
              Text(
                ctx.tr('create_home_then_setup_desc'),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: ctx.tr(create ? 'btn_create_and_setup_esp' : 'btn_save'),
              onPressed: submit,
              isLoading: busy,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: busy ? null : () => Navigator.pop(dialogCtx),
              child: Text(ctx.tr('btn_cancel')),
            ),
          ],
        );
      },
    ),
  );
}

void _showDeleteHomeDialog(
  BuildContext context,
  WidgetRef ref,
  SmartConfig home,
) {
  if (!home.isSubHome || home.role != 'owner') return;
  bool busy = false;
  String? error;
  showZenGlassDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, update) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminWarningBanner(
            danger: true,
            title: ctx.tr('delete_home_confirm_title'),
            message: ctx.l10n.delete_home_confirm_desc(home.homeName),
          ),
          if (error != null)
            Text(error!, style: TextStyle(color: ctx.zenTokens.danger.ink)),
          const SizedBox(height: 16),
          DestructiveButton(
            label: ctx.tr('btn_delete'),
            isLoading: busy,
            icon: LucideIcons.trash2,
            onPressed: () async {
              if (busy) return;
              update(() => busy = true);
              try {
                final success = await ref
                    .read(homeConfigProvider)
                    .deleteHome(home.userId);
                if (!ctx.mounted) return;
                if (!success) {
                  update(() => error = ctx.tr('err_delete_home'));
                  return;
                }
                Navigator.pop(ctx);
                if (context.mounted)
                  showFloatingToast(
                    context,
                    context.tr('toast_success'),
                    context.tr('msg_delete_home_success'),
                  );
              } catch (_) {
                if (ctx.mounted)
                  update(() => error = ctx.tr('err_delete_home'));
              } finally {
                if (ctx.mounted) update(() => busy = false);
              }
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: busy ? null : () => Navigator.pop(dialogCtx),
            child: Text(ctx.tr('btn_cancel')),
          ),
        ],
      ),
    ),
  );
}
