import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/utils/helpers.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/premium_dialog.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

class ScheduleSection extends ConsumerStatefulWidget {
  const ScheduleSection({super.key, this.readOnly = false});
  final bool readOnly;

  @override
  ConsumerState<ScheduleSection> createState() => _ScheduleSectionState();
}

class _ScheduleSectionState extends ConsumerState<ScheduleSection> {
  List<Map<String, dynamic>> _savedSchedules = [];
  StreamSubscription<QuerySnapshot>? _schedulesSubscription;

  @override
  void initState() {
    super.initState();
    _loadSchedulesFromDisk();
    _subscribeToFirestoreSchedules();
  }

  @override
  void dispose() {
    _schedulesSubscription?.cancel();
    super.dispose();
  }

  void _subscribeToFirestoreSchedules() {
    _schedulesSubscription?.cancel();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    if (targetId.isEmpty || targetId == 'guest') return;

    _schedulesSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(targetId)
        .collection('schedules')
        .snapshots()
        .listen(
          (snap) async {
            final prefs = await SharedPreferences.getInstance();
            String? schedulesString = prefs.getString(
              'schedules_data_$targetId',
            );
            List<dynamic> localRaw = (schedulesString != null)
                ? jsonDecode(schedulesString)
                : [];
            // CHỈ giữ lại lịch cá nhân cục bộ, loại bỏ triệt để lịch chia sẻ cũ đã bị xóa trên Firestore (Chống Zombie Document)
            List<dynamic> localPersonalSchedules = localRaw
                .where((e) => e['isShared'] != true)
                .toList();
            List<dynamic> firestoreSchedules = snap.docs
                .map((doc) => doc.data())
                .toList();

            List<Map<String, dynamic>> combined = [];
            combined.addAll(
              localPersonalSchedules.map((e) => Map<String, dynamic>.from(e)),
            );
            combined.addAll(
              firestoreSchedules.map((e) => Map<String, dynamic>.from(e)),
            );

            Map<String, Map<String, dynamic>> uniqueMap = {};
            for (var item in combined) {
              if (item['id'] != null) {
                uniqueMap[item['id']] = item;
              }
            }

            if (mounted) {
              setState(() {
                _savedSchedules = uniqueMap.values
                    .map(
                      (item) => {
                        'id': item['id'],
                        'topic': item['topic'],
                        'topics': item['topics'] != null
                            ? List<String>.from(item['topics'])
                            : (item['topic'] != null ? [item['topic']] : []),
                        'timeOn': item['timeOn'],
                        'timeOff': item['timeOff'],
                        'days': List<bool>.from(
                          item['days'] ?? List.filled(7, true),
                        ),
                        'isActive': item['isActive'] ?? true,
                        'isShared': item['isShared'] ?? false,
                        'authorUid': item['authorUid'] ?? '',
                        'authorName': item['authorName'] ?? '',
                      },
                    )
                    .toList();
              });
            }
          },
          onError: (err) {
            debugPrint("Lỗi stream schedules: $err");
          },
        );
  }

  final _changing = <String>{};
  List<String> get _days => [
    for (final key in ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'])
      context.tr(key),
  ];
  String _repeatLabel(List<bool> days) {
    final labels = _days;
    if (days.length == 7 && days.every((value) => value))
      return context.l10n.uiEveryDay;
    if (days.length == 7 &&
        days.take(5).every((v) => v) &&
        !days[5] &&
        !days[6])
      return '${labels.first} – ${labels[4]}';
    if (days.length == 7 && days.take(5).every((v) => !v) && days[5] && days[6])
      return context.l10n.uiWeekend;
    return [
      for (int i = 0; i < days.length && i < labels.length; i++)
        if (days[i]) labels[i],
    ].join(' · ');
  }

  List<String> _topics(Map<String, dynamic> item) => List<String>.from(
    item['topics'] ?? (item['topic'] != null ? [item['topic']] : []),
  );
  String _displayTime(TimeOfDay value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  Future<void> _loadSchedulesFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;

    // Migration: nếu có dữ liệu cũ chưa có targetId, nạp nó lên và sau đó xóa
    String? schedulesString = prefs.getString('schedules_data_$targetId');
    if (schedulesString == null && prefs.containsKey('schedules_data')) {
      schedulesString = prefs.getString('schedules_data');
      prefs.remove('schedules_data');
    }

    List<dynamic> localSchedules = [];
    if (schedulesString != null) {
      localSchedules = jsonDecode(schedulesString);
    }

    List<dynamic> sharedSchedules = [];
    if (targetId.isNotEmpty && targetId != 'guest') {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(targetId)
            .collection('schedules')
            .get();
        for (var doc in snap.docs) {
          sharedSchedules.add(doc.data());
        }
      } catch (e) {
        debugPrint("Error fetching shared schedules: $e");
      }
    }

    List<Map<String, dynamic>> combined = [];
    combined.addAll(localSchedules.map((e) => Map<String, dynamic>.from(e)));
    combined.addAll(sharedSchedules.map((e) => Map<String, dynamic>.from(e)));

    Map<String, Map<String, dynamic>> uniqueMap = {};
    for (var item in combined) {
      uniqueMap[item['id']] = item;
    }

    if (!mounted) return;
    setState(() {
      _savedSchedules = uniqueMap.values
          .map(
            (item) => {
              'id': item['id'],
              'topic': item['topic'],
              'topics': item['topics'] != null
                  ? List<String>.from(item['topics'])
                  : (item['topic'] != null ? [item['topic']] : []),
              'timeOn': item['timeOn'],
              'timeOff': item['timeOff'],
              'days': List<bool>.from(item['days']),
              'isActive': item['isActive'],
              'isShared': item['isShared'] ?? false,
              'authorUid': item['authorUid'] ?? '',
              'authorName': item['authorName'] ?? '',
            },
          )
          .toList();
    });
  }

  Future<void> _saveSchedulesToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final localSchedules = _savedSchedules
        .where((e) => e['isShared'] != true)
        .toList();
    final String encodedData = jsonEncode(localSchedules);
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    await prefs.setString('schedules_data_$targetId', encodedData);
  }

  bool _canManageSchedule(Map<String, dynamic> schedule) {
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final bool isShared = schedule['isShared'] == true;
    final String authorUid = schedule['authorUid'] ?? '';

    // Lịch cá nhân: chỉ tác giả
    if (!isShared) {
      return authorUid.isEmpty || authorUid == currentUid;
    }

    final topics =
        (schedule['topics'] as List?)?.whereType<String>() ??
        [schedule['topic'] ?? ''].whereType<String>();
    return activeConfig.mayEditAutomation &&
        topics.every(activeConfig.canControlTopic);
  }

  bool _checkConflict(
    List<String> newDevices,
    TimeOfDay timeOn,
    TimeOfDay timeOff,
    List<bool> newDays,
    String? ignoreId,
  ) {
    int startMins = timeOn.hour * 60 + timeOn.minute;
    int endMins = timeOff.hour * 60 + timeOff.minute;
    if (endMins <= startMins) endMins += 24 * 60;

    for (var s in _savedSchedules) {
      if (s['id'] == ignoreId) continue;

      List<String> sTopics = List<String>.from(
        s['topics'] ?? (s['topic'] != null ? [s['topic']] : []),
      );
      bool hasSameDevice = false;
      for (String dev in newDevices) {
        if (sTopics.contains(dev)) {
          hasSameDevice = true;
          break;
        }
      }
      if (!hasSameDevice) continue;

      bool hasSameDay = false;
      for (int i = 0; i < 7; i++) {
        if (newDays[i] && s['days'][i]) {
          hasSameDay = true;
          break;
        }
      }

      if (!hasSameDay) continue;

      List<String> sOn = s['timeOn'].split(':');
      List<String> sOff = s['timeOff'].split(':');
      int exStartMins = int.parse(sOn[0]) * 60 + int.parse(sOn[1]);
      int exEndMins = int.parse(sOff[0]) * 60 + int.parse(sOff[1]);

      if (exEndMins <= exStartMins) exEndMins += 24 * 60;
      if (startMins < exEndMins && endMins > exStartMins) return true;
    }
    return false;
  }

  void _showScheduleBottomSheet({Map<String, dynamic>? editSchedule}) {
    if (widget.readOnly) return;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;

    // Kiểm tra nếu tài khoản đang bị Chủ nhà tạm khóa
    if (activeConfig.isDisabled) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('member_disabled_msg'),
        isError: true,
      );
      return;
    }

    // Kiểm tra quyền chỉnh sửa tự động hóa
    if (!activeConfig.mayEditAutomation) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiAutomationDenied,
        isError: true,
      );
      return;
    }

    final allTopics = getSortedDeviceTopicsList(context, activeConfig);
    final dynamicDeviceTopicsList = allTopics.where((topic) {
      return activeConfig.canControlTopic(topic);
    }).toList();

    if (dynamicDeviceTopicsList.isEmpty) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiAutomationNoDevices,
        isError: true,
      );
      return;
    }

    bool isEdit = editSchedule != null;
    List<String> newDevices = isEdit
        ? List<String>.from(
            editSchedule['topics'] ??
                (editSchedule['topic'] != null ? [editSchedule['topic']] : []),
          )
        : (dynamicDeviceTopicsList.isNotEmpty
              ? [dynamicDeviceTopicsList.first]
              : []);
    TimeOfDay timeOn = isEdit
        ? TimeOfDay(
            hour: int.parse(editSchedule['timeOn'].split(':')[0]),
            minute: int.parse(editSchedule['timeOn'].split(':')[1]),
          )
        : const TimeOfDay(hour: 18, minute: 0);
    TimeOfDay timeOff = isEdit
        ? TimeOfDay(
            hour: int.parse(editSchedule['timeOff'].split(':')[0]),
            minute: int.parse(editSchedule['timeOff'].split(':')[1]),
          )
        : const TimeOfDay(hour: 6, minute: 0);
    List<bool> selectedDays = isEdit
        ? List<bool>.from(editSchedule['days'])
        : [true, true, true, true, true, true, true];
    bool shareWithAll = isEdit ? (editSchedule['isShared'] ?? false) : false;
    final homeId = activeConfig.userId;
    String? problem;
    var busy = false;
    AppSheet.show<void>(
      context,
      (_) => StatefulBuilder(
        builder: (ctx, update) {
          final c = ctx.zenTokens;
          final l = ctx.l10n;
          final type = Theme.of(ctx).textTheme;
          final dayLabels = _days;
          final from = timeOn.hour * 60 + timeOn.minute;
          final until = timeOff.hour * 60 + timeOff.minute;
          final duration = (until <= from ? until + 1440 : until) - from;
          final hours = duration ~/ 60;
          final minutes = duration % 60;
          final summary = [
            if (hours > 0) l.uiDurationHours(hours),
            if (minutes > 0) l.uiDurationMinutes(minutes),
          ].join(' ');
          Future<void> save() async {
            if (busy || !mounted || widget.readOnly) return;
            final live = ref.read(homeConfigProvider).activeConfig;
            if (live.userId != homeId ||
                !live.mayEditAutomation ||
                !newDevices.every(live.canControlTopic)) {
              update(() => problem = l.uiAutomationDenied);
              return;
            }
            if (newDevices.isEmpty) {
              update(() => problem = ctx.tr('err_select_device'));
              return;
            }
            if (!selectedDays.contains(true)) {
              update(() => problem = ctx.tr('err_select_day'));
              return;
            }
            if (_checkConflict(
              newDevices,
              timeOn,
              timeOff,
              selectedDays,
              isEdit ? editSchedule['id'] : null,
            )) {
              update(() => problem = ctx.tr('err_conflict'));
              return;
            }
            update(() {
              busy = true;
              problem = null;
            });
            try {
              HapticFeedback.mediumImpact();

              String hOn = timeOn.hour.toString().padLeft(2, '0');
              String mOn = timeOn.minute.toString().padLeft(2, '0');
              String hOff = timeOff.hour.toString().padLeft(2, '0');
              String mOff = timeOff.minute.toString().padLeft(2, '0');
              String daysBinary = selectedDays
                  .map((d) => d ? '1' : '0')
                  .join('');
              String newId = isEdit
                  ? editSchedule['id']
                  : DateTime.now().millisecondsSinceEpoch.toString();

              for (String dev in newDevices) {
                if (!await ref
                    .read(mqttRepositoryProvider)
                    .publishCmd(
                      '$dev/schedule',
                      '$newId|$hOn:$mOn|$hOff:$mOff|$daysBinary|1',
                    )) {
                  if (mounted)
                    showFloatingToast(
                      context,
                      context.tr('error'),
                      context.tr('toast_mqtt_timeout'),
                      isError: true,
                    );
                  return;
                }
                if (!mounted) return;
              }

              final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
              final currentName =
                  FirebaseAuth.instance.currentUser?.displayName ??
                  FirebaseAuth.instance.currentUser?.email ??
                  'Thành viên';
              final authorUid = isEdit
                  ? (editSchedule['authorUid'] ?? currentUid)
                  : currentUid;
              final authorName = isEdit
                  ? (editSchedule['authorName'] ?? currentName)
                  : currentName;

              Map<String, dynamic> newSchedule = {
                'id': newId,
                'topics': newDevices,
                'timeOn': '$hOn:$mOn',
                'timeOff': '$hOff:$mOff',
                'days': List.from(selectedDays),
                'isActive': true,
                'isShared': shareWithAll,
                'authorUid': authorUid,
                'authorName': authorName,
              };

              final activeConfig = ref.read(homeConfigProvider).activeConfig;
              String targetId = activeConfig.userId;
              if (shareWithAll && targetId.isNotEmpty && targetId != 'guest') {
                if (!await HomeAccessService.saveAutomation(
                  context,
                  activeConfig,
                  'schedules',
                  newId,
                  'set',
                  newSchedule,
                ))
                  return;
                if (!mounted) return;

                if (activeConfig.role != 'owner' &&
                    FirebaseAuth.instance.currentUser != null) {
                  String name =
                      FirebaseAuth.instance.currentUser!.displayName ??
                      FirebaseAuth.instance.currentUser!.email ??
                      context.tr('a_member');
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(targetId)
                      .collection('alerts')
                      .add({
                        'type': 'automation_edit',
                        'author': name,
                        'actionName': isEdit
                            ? (context.tr('act_edit_schedule'))
                            : (context.tr('act_add_schedule')),
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                }
              } else if (isEdit &&
                  editSchedule['isShared'] == true &&
                  targetId.isNotEmpty &&
                  targetId != 'guest') {
                if (!await HomeAccessService.saveAutomation(
                  context,
                  activeConfig,
                  'schedules',
                  newId,
                  'delete',
                ))
                  return;
              }
              if (!mounted) return;
              setState(() {
                if (isEdit) {
                  int idx = _savedSchedules.indexWhere(
                    (e) => e['id'] == editSchedule['id'],
                  );
                  if (idx != -1) _savedSchedules[idx] = newSchedule;
                } else if (!_savedSchedules.any(
                  (entry) => entry['id'] == newId,
                )) {
                  _savedSchedules.add(newSchedule);
                }
              });

              _saveSchedulesToDisk();
              if (ctx.mounted) Navigator.pop(ctx);
              if (!mounted) return;
              showAlertDialogHelper(
                context,
                context.tr('msg_saved_title'),
                context.tr('msg_schedule_saved'),
              );
            } catch (_) {
              if (ctx.mounted) update(() => problem = l.uiSaveError);
            } finally {
              if (ctx.mounted) update(() => busy = false);
            }
          }

          Widget timeButton(bool on) {
            final time = on ? timeOn : timeOff;
            return ZenSurface(
              radius: 16,
              color: c.subtle,
              padding: const EdgeInsets.all(12),
              onTap: busy
                  ? null
                  : () async {
                      HapticFeedback.lightImpact();
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: time,
                      );
                      if (picked != null && ctx.mounted)
                        update(() {
                          if (on) {
                            timeOn = picked;
                          } else {
                            timeOff = picked;
                          }
                        });
                    },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(on ? l.uiTurnsOn : l.uiTurnsOff, style: type.bodySmall),
                  const SizedBox(height: 4),
                  Text(
                    _displayTime(time),
                    style: type.titleLarge!.tabular.copyWith(
                      color: c.accentOnSoft,
                    ),
                  ),
                ],
              ),
            );
          }

          return AppSheet(
            title: ctx.tr(isEdit ? 'schedule_edit' : 'schedule_add'),
            icon: LucideIcons.calendarClock,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ZenSurface(
                  onTap: busy
                      ? null
                      : () {
                          showCustomMultiSelectBottomSheetPicker(
                            context: ctx,
                            title: context.tr('select_device'),
                            currentValues: newDevices,
                            items: dynamicDeviceTopicsList
                                .map(
                                  (topic) => PickerItem(
                                    topic,
                                    getDeviceNameHelper(
                                      context,
                                      topic,
                                      activeConfig,
                                    ),
                                  ),
                                )
                                .toList(),
                            onSelected: (val) {
                              if (ctx.mounted) update(() => newDevices = val);
                            },
                          );
                        },
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.monitorSmartphone,
                        color: c.accentPrimary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.uiPickDevice, style: type.bodySmall),
                            Text(
                              newDevices.isEmpty
                                  ? ctx.tr('select_device')
                                  : newDevices
                                        .map(
                                          (t) => getDeviceNameHelper(
                                            context,
                                            t,
                                            activeConfig,
                                          ),
                                        )
                                        .join(', '),
                              style: type.titleSmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(LucideIcons.chevronRight, size: 20),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (_, box) =>
                      box.maxWidth < MediaQuery.textScalerOf(ctx).scale(228)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            timeButton(true),
                            const SizedBox(height: 8),
                            timeButton(false),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: timeButton(true)),
                            const SizedBox(width: 12),
                            Expanded(child: timeButton(false)),
                          ],
                        ),
                ),
                const SizedBox(height: 8),
                Text('${l.uiDuration} · $summary', style: type.bodySmall),
                const SizedBox(height: 16),
                Text(l.uiRepeat, style: type.titleSmall),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final entry in [
                      l.uiEveryDay,
                      l.uiWeekdays,
                      l.uiWeekend,
                    ].indexed)
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => update(
                                () => selectedDays = List.generate(
                                  7,
                                  (i) =>
                                      entry.$1 == 0 ||
                                      (entry.$1 == 1 ? i < 5 : i >= 5),
                                ),
                              ),
                        child: Text(entry.$2),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final day in dayLabels.indexed)
                      FilterChip(
                        showCheckmark: false,
                        label: Text(day.$2),
                        selected: selectedDays[day.$1],
                        onSelected: busy
                            ? null
                            : (v) => update(() => selectedDays[day.$1] = v),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ctx.tr('share_with_all')),
                  subtitle: Text(
                    ctx.tr('schedule_shared_hint'),
                    style: type.bodySmall,
                  ),
                  value: shareWithAll,
                  onChanged: busy
                      ? null
                      : (v) => update(() => shareWithAll = v),
                ),
                if (problem != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      problem!,
                      style: type.bodyMedium!.copyWith(color: c.danger.ink),
                    ),
                  ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: ctx.tr('schedule_save'),
                  icon: LucideIcons.check,
                  isLoading: busy,
                  onPressed: save,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showViewOnlyScheduleBottomSheet(Map<String, dynamic> item) {
    final config = ref.read(homeConfigProvider).activeConfig;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final name = _topics(
      item,
    ).map((t) => getDeviceNameHelper(context, t, config)).join(', ');
    final author = (item['authorName'] as String?)?.trim() ?? '';
    AppSheet.show<void>(
      context,
      (ctx) => AppSheet(
        title: l.uiScheduleTitle,
        icon: LucideIcons.calendarClock,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(name, style: type.titleMedium),
            const SizedBox(height: 12),
            Text(
              '${l.uiTurnsOn} · ${item['timeOn']}',
              style: type.bodyLarge!.tabular,
            ),
            Text(
              '${l.uiTurnsOff} · ${item['timeOff']}',
              style: type.bodyLarge!.tabular,
            ),
            const SizedBox(height: 8),
            Text(_repeatLabel(List<bool>.from(item['days']))),
            const SizedBox(height: 8),
            Text(
              ctx.tr(item['isShared'] == true ? 'shared' : 'private'),
              style: type.bodySmall,
            ),
            if (author.isNotEmpty)
              Text(l.uiByCreator(author), style: type.bodySmall),
            if (!_canManageSchedule(item))
              Text(l.uiNoScheduleAccess, style: type.bodySmall),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleSchedule(Map<String, dynamic> schedule, bool val) async {
    final id = schedule['id'] as String;
    if (widget.readOnly || !_canManageSchedule(schedule) || !_changing.add(id))
      return;
    setState(() {});
    try {
      String daysBinary = List<bool>.from(
        schedule['days'],
      ).map((d) => d ? '1' : '0').join('');
      String activeFlag = val ? '1' : '0';
      String payload =
          '${schedule['id']}|${schedule['timeOn']}|${schedule['timeOff']}|$daysBinary|$activeFlag';
      List<String> sTopics = List<String>.from(
        schedule['topics'] ??
            (schedule['topic'] != null ? [schedule['topic']] : []),
      );
      for (String dev in sTopics) {
        if (!await ref
            .read(mqttRepositoryProvider)
            .publishCmd('$dev/schedule', payload)) {
          if (mounted)
            showFloatingToast(
              context,
              context.tr('error'),
              context.tr('toast_mqtt_timeout'),
              isError: true,
            );
          return;
        }
        if (!mounted) return;
      }

      setState(() => schedule['isActive'] = val);
      final activeConfig = ref.read(homeConfigProvider).activeConfig;
      String targetId = activeConfig.userId;
      if (schedule['isShared'] == true &&
          targetId.isNotEmpty &&
          targetId != 'guest') {
        if (!await HomeAccessService.saveAutomation(
          context,
          activeConfig,
          'schedules',
          schedule['id'],
          'update',
          {'isActive': val},
        ))
          return;
      } else {
        _saveSchedulesToDisk();
      }
    } finally {
      _changing.remove(id);
      if (mounted) setState(() {});
    }
  }

  void _deleteSchedule(String id) {
    if (widget.readOnly) return;

    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context.tr('confirm_delete_schedule'),
      confirmText: context.tr('btn_delete'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.trash2,
      onConfirm: () async {
        if (!mounted || widget.readOnly) return;
        final scheduleToDel = _savedSchedules
            .where((s) => s['id'] == id)
            .firstOrNull;
        if (scheduleToDel == null || !_canManageSchedule(scheduleToDel)) return;
        List<String> sTopics = List<String>.from(
          scheduleToDel['topics'] ??
              (scheduleToDel['topic'] != null ? [scheduleToDel['topic']] : []),
        );
        for (String topic in sTopics) {
          if (!await ref
              .read(mqttRepositoryProvider)
              .publishCmd(
                '$topic/schedule',
                '${scheduleToDel['id']}|00:00|00:00|0000000|0',
              )) {
            if (mounted)
              showFloatingToast(
                context,
                context.tr('error'),
                context.tr('toast_mqtt_timeout'),
                isError: true,
              );
            return;
          }
          if (!mounted) return;
        }

        setState(() => _savedSchedules.removeWhere((s) => s['id'] == id));

        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        String targetId = activeConfig.userId;
        if (scheduleToDel['isShared'] == true &&
            targetId.isNotEmpty &&
            targetId != 'guest') {
          if (!await HomeAccessService.saveAutomation(
            context,
            activeConfig,
            'schedules',
            id,
            'delete',
          ))
            return;

          if (activeConfig.role != 'owner' &&
              FirebaseAuth.instance.currentUser != null) {
            String name =
                FirebaseAuth.instance.currentUser!.displayName ??
                FirebaseAuth.instance.currentUser!.email ??
                context.tr('a_member');
            FirebaseFirestore.instance
                .collection('users')
                .doc(targetId)
                .collection('alerts')
                .add({
                  'type': 'automation_edit',
                  'author': name,
                  'actionName': context.tr('act_delete_schedule'),
                  'timestamp': FieldValue.serverTimestamp(),
                });
          }
        }
        _saveSchedulesToDisk();

        if (mounted)
          showFloatingToast(
            context,
            context.tr('msg_deleted_title'),
            context.tr('msg_schedule_deleted_desc'),
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeConfigProvider, (previous, next) {
      if (previous?.activeConfig.userId != next.activeConfig.userId) {
        _schedulesSubscription?.cancel();
        _loadSchedulesFromDisk();
        _subscribeToFirestoreSchedules();
      }
    });

    final config = ref.watch(
      homeConfigProvider.select((home) => home.activeConfig),
    );
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.uiScheduleTitle,
          count: _savedSchedules.length.toString(),
          action: config.mayEditAutomation
              ? TextButton.icon(
                  key: const ValueKey('add-schedule'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  icon: const Icon(LucideIcons.plus, size: 18),
                  label: Text(context.tr('btn_add')),
                  onPressed: widget.readOnly
                      ? null
                      : () => _showScheduleBottomSheet(),
                )
              : null,
        ),
        const SizedBox(height: 8),
        if (_savedSchedules.isEmpty)
          EmptyState(
            icon: LucideIcons.calendarClock,
            title: context.tr('schedule_empty'),
          ),
        for (final item in _savedSchedules) ...[
          Builder(
            builder: (context) {
              final id = item['id'] as String;
              final manage = _canManageSchedule(item);
              final enabled =
                  manage && !widget.readOnly && !_changing.contains(id);
              return ScheduleTile(
                key: ValueKey('schedule-$id'),
                name: _topics(item)
                    .map((t) => getDeviceNameHelper(context, t, config))
                    .join(', '),
                start: item['timeOn'],
                end: item['timeOff'],
                days: _repeatLabel(List<bool>.from(item['days'])),
                active: item['isActive'] == true,
                shared: item['isShared'] == true,
                busy: _changing.contains(id),
                canManage: manage,
                onToggle: enabled
                    ? (value) => _toggleSchedule(item, value)
                    : null,
                onView: () => _showViewOnlyScheduleBottomSheet(item),
                onEdit: enabled
                    ? () => _showScheduleBottomSheet(editSchedule: item)
                    : null,
                onDelete: enabled ? () => _deleteSchedule(id) : null,
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class ScheduleTile extends StatelessWidget {
  const ScheduleTile({
    super.key,
    required this.name,
    required this.start,
    required this.end,
    required this.days,
    required this.active,
    required this.shared,
    required this.busy,
    required this.canManage,
    required this.onToggle,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });
  final String name, start, end, days;
  final bool active, shared, busy, canManage;
  final ValueChanged<bool>? onToggle;
  final VoidCallback onView;
  final VoidCallback? onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final times = Semantics(
      label: '${l.uiTurnsOn} $start, ${l.uiTurnsOff} $end',
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(start, style: type.titleLarge!.tabular),
          Icon(LucideIcons.arrowRight, color: c.textMuted, size: 18),
          Text(end, style: type.titleLarge!.tabular),
        ],
      ),
    );
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy)
          const SizedBox.square(
            dimension: 48,
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        else
          Semantics(
            label: '${l.uiScheduleTitle} · $name',
            child: Switch.adaptive(value: active, onChanged: onToggle),
          ),
        if (canManage)
          PopupMenuButton<int>(
            clipBehavior: Clip.antiAlias,
            enabled: onEdit != null,
            icon: const Icon(LucideIcons.ellipsis, size: 22),
            onSelected: (v) => v == 0 ? onEdit?.call() : onDelete?.call(),
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 0, child: Text(ctx.tr('schedule_edit'))),
              PopupMenuItem(
                value: 1,
                child: Text(
                  ctx.tr('btn_delete'),
                  style: type.labelLarge!.copyWith(color: c.danger.ink),
                ),
              ),
            ],
          ),
      ],
    );
    return ZenSurface(
      onTap: onView,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth <
                  110 + MediaQuery.textScalerOf(context).scale(178)) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    times,
                    Align(alignment: Alignment.centerRight, child: controls),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: times),
                  controls,
                ],
              );
            },
          ),
          const SizedBox(height: 4),
          Text(name, style: type.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(days, style: type.bodySmall),
              StatusBadge(
                tone: shared ? c.cloud : ZenTone(c.textSecondary, c.subtle),
                label: context.tr(shared ? 'shared' : 'private'),
                icon: shared ? LucideIcons.users : LucideIcons.lockKeyhole,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
