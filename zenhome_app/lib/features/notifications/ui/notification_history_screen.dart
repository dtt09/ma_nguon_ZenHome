import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/premium_dialog.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationProvider.notifier).markAllAsRead();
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

  IconData _getIconForCategory(String? category) {
    switch (category) {
      case 'update':
        return LucideIcons.smartphone;
      case 'important':
        return LucideIcons.triangleAlert;
      case 'schedule':
        return LucideIcons.clock3;
      case 'timer':
        return LucideIcons.timer;
      case 'action':
        return LucideIcons.hand;
      default:
        return LucideIcons.bellRing;
    }
  }

  Color _getColorForCategory(BuildContext context, String? category) {
    final zen = context.zenColors;
    switch (category) {
      case 'update':
        return zen.primary;
      case 'important':
        return zen.danger;
      case 'schedule':
        return zen.success;
      case 'timer':
        return zen.warning;
      case 'action':
        return zen.info;
      default:
        return AppColors.purpleGlow;
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final zen = context.zenColors;
    final notifications = ref.watch(notificationProvider);
    final activeConfig = ref.watch(homeConfigProvider).activeConfig;

    final List<Map<String, dynamic>> filteredNotifs = _selectedCategory == 'all'
        ? notifications
        : notifications
            .where((n) => (n['category'] ?? 'other') == _selectedCategory)
            .toList();

    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor =
        isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return ZenGlassScaffold(
      appBar: ZenGlassAppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr('notification_history_title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 17.5,
                color: textColor,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              '${notifications.length} ${context.tr('notification')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: mutedColor,
              ),
            ),
          ],
        ),
        actions: [
          if (filteredNotifs.isNotEmpty)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: ZenGlassPill.lightweight(
                  isSelected: true,
                  glowColor: zen.danger,
                  borderRadius: 14,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  onTap: _clearHistory,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.listX,
                        color: zen.danger,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          context.tr('clear_all'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: zen.danger,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          ZenGlassScrollableFilterBar<String>(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            borderRadius: 16,
            items: _categories.map((cat) {
              final Color pillColor = cat == 'all'
                  ? zen.primary
                  : _getColorForCategory(context, cat);
              final int count = cat == 'all'
                  ? notifications.length
                  : notifications
                      .where((n) => (n['category'] ?? 'other') == cat)
                      .length;

              return ZenGlassFilterItem<String>(
                value: cat,
                label: _getCategoryName(cat),
                icon: cat == 'all'
                    ? LucideIcons.infinity
                    : _getIconForCategory(cat),
                color: pillColor,
                badgeCount: count > 0 ? count : null,
              );
            }).toList(),
            selectedValue: _selectedCategory,
            onSelected: (cat) {
              setState(() {
                _selectedCategory = cat;
              });
            },
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filteredNotifs.isEmpty
                ? Align(
                    alignment: Alignment.topCenter,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: ZenGlassCard.lightweight(
                        borderRadius: 28,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    zen.primary.withValues(alpha: 0.18),
                                    zen.primaryAccent.withValues(alpha: 0.06),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: zen.primary.withValues(alpha: 0.24),
                                  width: 1.0,
                                ),
                              ),
                              child: Icon(
                                LucideIcons.bell,
                                size: 28,
                                color: isDark ? zen.primaryAccent : zen.primary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              context.tr('no_notifications'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: textColor,
                                fontSize: 17.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.tr('empty_notification_desc'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: mutedColor,
                                fontSize: 13.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    itemCount: filteredNotifs.length,
                    itemBuilder: (context, index) {
                      final notif = filteredNotifs[index];
                      final cat = notif['category'] as String?;
                      final catColor = _getColorForCategory(context, cat);
                      final catIcon = _getIconForCategory(cat);

                      final DateTime time = DateTime.fromMillisecondsSinceEpoch(
                        notif['timestamp'] ?? 0,
                      );
                      final String formattedTime =
                          DateFormat('dd/MM/yyyy HH:mm').format(time);

                      final bool isRead = notif['isRead'] ?? true;
                      final bool isSharedHome = notif['homeId'] != null &&
                          notif['homeId'].toString().isNotEmpty &&
                          notif['homeId'] != activeConfig.userId;

                      return RepaintBoundary(
                        child: ZenGlassCard.lightweight(
                          margin: const EdgeInsets.only(bottom: 12),
                          borderRadius: 22,
                          isActive: !isRead,
                          glowColor: catColor,
                          padding: const EdgeInsets.all(15),
                          onTap: notif['category'] == 'update'
                              ? () {
                                  AppUpdateService.checkAndPromptUpdate(
                                    context,
                                    isManualCheck: true,
                                  );
                                }
                              : null,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      catColor.withValues(
                                        alpha: isDark ? 0.22 : 0.14,
                                      ),
                                      catColor.withValues(
                                        alpha: isDark ? 0.08 : 0.04,
                                      ),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: catColor.withValues(
                                      alpha: isDark ? 0.30 : 0.22,
                                    ),
                                    width: 0.9,
                                  ),
                                ),
                                child: Icon(catIcon, color: catColor, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            notif['title'] ?? '',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: isRead
                                                  ? FontWeight.w700
                                                  : FontWeight.w800,
                                              fontSize: 15,
                                              color: textColor,
                                            ),
                                          ),
                                        ),
                                        if (isSharedHome) ...[
                                          const SizedBox(width: 6),
                                          Flexible(
                                            flex: 0,
                                            child: ZenGlassPill.lightweight(
                                              isSelected: true,
                                              glowColor: AppColors.purpleGlow,
                                              borderRadius: 8,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2.5,
                                              ),
                                              child: Text(
                                                context.tr('shared_home_badge'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 9.5,
                                                  color: AppColors.purpleGlow,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (!isRead) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: catColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      notif['body'] ?? '',
                                      style: TextStyle(
                                        color: mutedColor,
                                        fontSize: 13.2,
                                        height: 1.38,
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    SizedBox(
                                      width: double.infinity,
                                      child: Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8.5,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: catColor.withValues(
                                                alpha: isDark ? 0.16 : 0.10,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color: catColor.withValues(
                                                  alpha: 0.22,
                                                ),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              _getCategoryName(cat ?? 'other'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: catColor,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                LucideIcons.clock,
                                                size: 12,
                                                color: mutedColor.withValues(
                                                  alpha: 0.8,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  formattedTime,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: mutedColor.withValues(
                                                      alpha: 0.85,
                                                    ),
                                                    fontSize: 11.2,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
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
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
