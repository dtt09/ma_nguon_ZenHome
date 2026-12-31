import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/premium_dialog.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/notifications/logic/notification_provider.dart';

class NotificationHistoryScreen extends ConsumerStatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  ConsumerState<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState
    extends ConsumerState<NotificationHistoryScreen> {
  String _selectedCategory = 'all';

  final List<String> _categories = const [
    'all',
    'update',
    'important',
    'schedule',
    'timer',
    'action',
    'other',
  ];
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await ref.read(notificationProvider.notifier).markAllAsRead();
      } finally {
        if (mounted) setState(() => _initializing = false);
      }
    });
  }

  Future<void> _clearHistory() async {
    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context.tr('clear_history_confirm'),
      confirmText: context.tr('btn_yes'),
      cancelText: context.tr('btn_no'),
      isDanger: true,
      icon: LucideIcons.listX,
      onConfirm: () async {
        await ref.read(notificationProvider.notifier).clearAll();
      },
    );
  }

  (IconData, ZenTone) _categoryStyle(ZenTokens c, String category) =>
      switch (category) {
        'important' => (LucideIcons.shieldAlert, c.danger),
        'update' => (LucideIcons.packageOpen, c.cloud),
        'schedule' => (LucideIcons.calendarClock, c.sleep),
        'timer' => (LucideIcons.timer, c.warning),
        'action' => (LucideIcons.zap, c.lan),
        _ => (LucideIcons.bell, c.offline),
      };

  String _getCategoryName(String category) {
    switch (category) {
      case 'all':
        return context.tr('notification_category_all');
      case 'update':
        return context.tr('notification_category_update');
      case 'important':
        return context.tr('notification_category_important');
      case 'schedule':
        return context.tr('notification_category_schedule');
      case 'timer':
        return context.tr('notification_category_timer');
      case 'action':
        return context.tr('notification_category_action');
      case 'other':
        return context.tr('notification_category_other');
      default:
        return category;
    }
  }

  static String _category(Map<String, dynamic> n) =>
      n['category']?.toString() ?? 'other';
  static DateTime? _timestamp(Map<String, dynamic> n) {
    final ms = int.tryParse('${n['timestamp']}');
    return ms == null || ms <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final notifications = ref.watch(notificationProvider);
    final id = ref.watch(
      homeConfigProvider.select((state) => state.activeConfig.userId),
    );
    final filtered = _selectedCategory == 'all'
        ? notifications
        : notifications
              .where((n) => _category(n) == _selectedCategory)
              .toList();
    final counts = <String, int>{};
    for (final n in notifications) {
      counts.update(_category(n), (v) => v + 1, ifAbsent: () => 1);
    }
    counts['all'] = notifications.length;
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final dateFormat = DateFormat('dd/MM/yyyy');
    final clock = DateFormat('HH:mm');
    String day(DateTime? time) {
      if (time == null) return _getCategoryName('other');
      if (DateUtils.isSameDay(time, today)) return l.uiToday;
      if (DateUtils.isSameDay(time, yesterday)) return l.uiYesterday;
      return dateFormat.format(time);
    }

    Widget chip(String key) {
      final selected = _selectedCategory == key;
      final tone = _categoryStyle(c, key).$2;
      final count = counts[key] ?? 0;
      return Semantics(
        button: true,
        selected: selected,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: () => setState(() => _selectedCategory = key),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? c.accentSoft : c.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: selected ? c.accentBorder : c.borderSubtle,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _getCategoryName(key),
                          style: type.labelLarge!.copyWith(
                            fontSize: 13,
                            color: selected ? c.accentOnSoft : c.textSecondary,
                          ),
                        ),
                        if (count > 0) ...[
                          const SizedBox(width: 7),
                          StatusBadge(
                            label: '$count',
                            tone: key == 'all'
                                ? ZenTone(c.accentOnSoft, c.accentSoft)
                                : tone,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget entry(int i) {
      final item = filtered[i];
      final category = _category(item);
      final (icon, tone) = _categoryStyle(c, category);
      final time = _timestamp(item);
      final date = day(time);
      final showDay = i == 0 || date != day(_timestamp(filtered[i - 1]));
      final shared =
          item['homeId'] != null &&
          item['homeId'].toString().isNotEmpty &&
          item['homeId'] != id;
      final read = item['isRead'] != false;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showDay)
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 10),
              child: Semantics(
                header: true,
                child: Text(
                  date,
                  style: type.labelMedium!.copyWith(color: c.textMuted),
                ),
              ),
            ),
          ZenSurface(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            borderColor: read
                ? c.borderSubtle
                : tone.ink.withValues(alpha: .50),
            onTap: category == 'update'
                ? () => AppUpdateService.checkAndPromptUpdate(
                    context,
                    isManualCheck: true,
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: tone.fill,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: tone.ink, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text.rich(
                            TextSpan(
                              children: [
                                if (!read)
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: const EdgeInsetsDirectional.only(
                                        end: 6,
                                      ),
                                      child: Icon(
                                        LucideIcons.dot,
                                        color: tone.ink,
                                        size: 15,
                                      ),
                                    ),
                                  ),
                                TextSpan(text: item['title']?.toString() ?? ''),
                              ],
                            ),
                            style: type.titleSmall!.copyWith(
                              fontWeight: read
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                            ),
                          ),
                          if (time != null)
                            Text(
                              clock.format(time),
                              style: type.bodySmall!.tabular.copyWith(
                                fontSize: 11,
                                color: c.textMuted,
                              ),
                            ),
                        ],
                      ),
                      if ((item['body']?.toString() ?? '').isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          item['body'].toString(),
                          style: type.bodySmall!.copyWith(height: 1.48),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          StatusBadge(
                            label: _getCategoryName(category),
                            tone: tone,
                          ),
                          if (shared)
                            StatusBadge(
                              label: context.tr('shared_home_badge'),
                              tone: c.ble,
                              icon: LucideIcons.house,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final compact =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(382);
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          key: PageStorageKey('notifications-$_selectedCategory'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const BackButton(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              context.tr('notification_history_title'),
                              style: type.titleMedium,
                            ),
                          ),
                          Text(
                            l.uiRecentCount('${notifications.length}'),
                            style: type.bodySmall!.tabular,
                          ),
                        ],
                      ),
                    ),
                    if (notifications.isNotEmpty)
                      Tooltip(
                        message: context.tr('clear_all'),
                        child: compact
                            ? IconButton(
                                onPressed: _clearHistory,
                                icon: Icon(
                                  LucideIcons.trash2,
                                  size: 19,
                                  color: c.danger.ink,
                                ),
                              )
                            : DestructiveButton(
                                tonal: true,
                                compact: true,
                                expand: false,
                                label: context.tr('clear_all'),
                                icon: LucideIcons.trash2,
                                onPressed: _clearHistory,
                              ),
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                child: Row(
                  children: [for (final key in _categories) chip(key)],
                ),
              ),
            ),
            if (filtered.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverToBoxAdapter(
                  child: _initializing
                      ? SkeletonLoader(label: context.tr('msg_processing'))
                      : EmptyState(
                          icon: LucideIcons.bellOff,
                          title: notifications.isEmpty
                              ? context.tr('no_notifications')
                              : l.uiFilterEmpty,
                          message: notifications.isEmpty
                              ? context.tr('empty_notification_desc')
                              : null,
                          action: notifications.isEmpty
                              ? null
                              : TextButton(
                                  onPressed: () =>
                                      setState(() => _selectedCategory = 'all'),
                                  child: Text(context.tr('see_all')),
                                ),
                        ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                sliver: SliverList.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, index) => entry(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
