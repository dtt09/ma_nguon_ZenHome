import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zenhome_app/core/services/home_access_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/utils/helpers.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/premium_dialog.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'device_card.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

String? _timerOperation(Object? action) {
  if (action == 'timer_on' || action == 'timer_off') return action as String;
  // Older records stored the button label in the language used when saving.
  for (final locale in AppLocalizations.supportedLocales) {
    final labels = lookupAppLocalizations(locale);
    if (action == labels.timer_action_on) return 'timer_on';
    if (action == labels.timer_action_off) return 'timer_off';
  }
  return null;
}

String _timerActionLabel(BuildContext context, Object? action) {
  return switch (_timerOperation(action)) {
    'timer_on' => context.tr('timer_action_on'),
    'timer_off' => context.tr('timer_action_off'),
    _ => action?.toString() ?? '',
  };
}

// A local deadline cannot establish the physical state of a device.
String visibleHistoryStatus(Map<String, dynamic> item, int nowMs) {
  final status = item['status'];
  final deadline = item['targetTime'];
  if (status == 'active' &&
      deadline is num &&
      deadline > 0 &&
      deadline <= nowMs) {
    return 'due';
  }
  return status is String ? status : 'unknown';
}

class TimerSection extends ConsumerStatefulWidget {
  const TimerSection({super.key, this.readOnly = false});
  final bool readOnly;

  @override
  ConsumerState<TimerSection> createState() => _TimerSectionState();
}

class _TimerSectionState extends ConsumerState<TimerSection> {
  List<String> _timerDevices = [];
  String _timerAction = 'delay_off';
  final _duration = ValueNotifier<double>(30);
  double get _timerMinutes => _duration.value;
  List<Map<String, dynamic>> _timerHistory = [];
  StreamSubscription<QuerySnapshot>? _timersSubscription;
  bool _selectedInitialDevice = false;
  bool _startingTimer = false;

  @override
  void initState() {
    super.initState();
    _loadTimerHistory();
    _subscribeToFirestoreTimers();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedInitialDevice) return;
    _selectedInitialDevice = true;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final allTopics = getSortedDeviceTopicsList(context, activeConfig);
    final dynamicDeviceTopicsList = allTopics.where((topic) {
      return activeConfig.canControlTopic(topic);
    }).toList();
    if (dynamicDeviceTopicsList.isNotEmpty) {
      _timerDevices = [dynamicDeviceTopicsList.first];
      final deviceId = _timerDevices.first.split('/').last;
      final isOn = ref.read(globalDeviceStatesProvider)[deviceId] ?? false;
      _timerAction = isOn ? 'delay_off' : 'delay_on';
    }
  }

  Future<void> _showCustomTimeDialog() async {
    if (widget.readOnly) return;
    final minutes = await AppSheet.show<int>(
      context,
      (_) => _DurationSheet(initial: _timerMinutes.round()),
    );
    if (mounted && minutes != null && !widget.readOnly)
      _duration.value = minutes.toDouble();
  }

  @override
  void dispose() {
    _duration.dispose();
    _timersSubscription?.cancel();
    super.dispose();
  }

  void _subscribeToFirestoreTimers() {
    _timersSubscription?.cancel();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    if (targetId.isEmpty || targetId == 'guest') return;

    _timersSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(targetId)
        .collection('timers')
        .snapshots()
        .listen(
          (snap) async {
            final prefs = await SharedPreferences.getInstance();
            String? data = prefs.getString('timer_history_data_$targetId');
            List<dynamic> localRaw = (data != null) ? jsonDecode(data) : [];
            // CHỈ giữ lại timer cá nhân cục bộ, loại bỏ triệt để timer chia sẻ cũ đã bị xóa trên Firestore (Chống Zombie Document)
            List<dynamic> localPersonalTimers = localRaw
                .where((e) => e['isShared'] != true)
                .toList();
            List<dynamic> firestoreTimers = snap.docs
                .map((doc) => doc.data())
                .toList();

            List<Map<String, dynamic>> combined = [];
            combined.addAll(
              localPersonalTimers.map((e) => Map<String, dynamic>.from(e)),
            );
            combined.addAll(
              firestoreTimers.map((e) => Map<String, dynamic>.from(e)),
            );

            Map<String, Map<String, dynamic>> uniqueMap = {};
            for (var item in combined) {
              if (item['id'] != null) {
                uniqueMap[item['id']] = item;
              }
            }

            final finalList = uniqueMap.values.toList();
            if (mounted) {
              setState(() {
                _timerHistory = finalList;
                _timerHistory.sort(
                  (a, b) =>
                      (b['createdAt'] ?? 0).compareTo(a['createdAt'] ?? 0),
                );
              });
            }
          },
          onError: (err) {
            debugPrint("Lỗi stream timers: $err");
          },
        );
  }

  bool _isMultiDeviceMode = false;

  void _showDevicePicker(List<String> topics, SmartConfig config) {
    if (widget.readOnly) return;
    AppSheet.show<void>(
      context,
      (_) => StatefulBuilder(
        builder: (ctx, refresh) {
          final c = ctx.zenTokens;
          final l = ctx.l10n;
          final states = ref.read(globalDeviceStatesProvider);
          void select(String topic) {
            if (!mounted || widget.readOnly) return;
            HapticFeedback.selectionClick();
            if (!_isMultiDeviceMode) {
              setState(() => _timerDevices = [topic]);
              _updateDefaultActionForDevice(topic);
              Navigator.pop(ctx);
              return;
            }
            setState(() {
              if (!_timerDevices.contains(topic)) {
                _timerDevices.add(topic);
              } else if (_timerDevices.length > 1) {
                _timerDevices.remove(topic);
              }
            });
            refresh(() {});
          }

          return AppSheet(
            title: l.uiPickDevice,
            icon: LucideIcons.listChecks,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ZenGlassSegmentedBar<bool>(
                  selectedValue: _isMultiDeviceMode,
                  items: [
                    ZenGlassSegmentedItem(
                      value: false,
                      label: l.device_count_label('1'),
                    ),
                    ZenGlassSegmentedItem(
                      value: true,
                      label: ctx.tr('timer_multi_device'),
                    ),
                  ],
                  onValueChanged: (multi) {
                    if (!mounted || widget.readOnly) return;
                    setState(() {
                      _isMultiDeviceMode = multi;
                      if (!multi && _timerDevices.length > 1)
                        _timerDevices = [_timerDevices.first];
                    });
                    if (!multi && _timerDevices.isNotEmpty)
                      _updateDefaultActionForDevice(_timerDevices.first);
                    refresh(() {});
                  },
                ),
                const SizedBox(height: 8),
                for (final topic in topics)
                  Builder(
                    builder: (_) {
                      final id = topic.split('/').last;
                      final dev = config.devices
                          .where((device) => device.id == id)
                          .firstOrNull;
                      final selected = _timerDevices.contains(topic);
                      final state = states[id];
                      return Semantics(
                        checked: selected,
                        child: ZenSurface(
                          onTap: () => select(topic),
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(bottom: 8),
                          color: selected ? c.accentSoft : c.card,
                          borderColor: selected
                              ? c.accentBorder
                              : c.borderSubtle,
                          child: Row(
                            children: [
                              Icon(
                                deviceIcon(dev?.icon ?? ''),
                                color: selected
                                    ? c.accentOnSoft
                                    : c.textSecondary,
                                size: 21,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dev?.name ??
                                          getDeviceNameHelper(
                                            ctx,
                                            topic,
                                            config,
                                          ),
                                      style: Theme.of(ctx).textTheme.titleSmall,
                                    ),
                                    Text(
                                      [
                                        if (dev != null) ctx.tr(dev.room),
                                        state == null
                                            ? l.uiUnknown
                                            : ctx.tr(
                                                state
                                                    ? 'action_turn_on'
                                                    : 'action_turn_off',
                                              ),
                                      ].join(' · '),
                                      style: Theme.of(ctx).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                selected
                                    ? LucideIcons.circleCheck
                                    : LucideIcons.circle,
                                size: 20,
                                color: selected ? c.accentOnSoft : c.textMuted,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                if (_isMultiDeviceMode)
                  PrimaryButton(
                    label:
                        '${ctx.tr('btn_confirm')} · ${l.device_count_label('${_timerDevices.length}')}',
                    onPressed: () => Navigator.pop(ctx),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _updateDefaultActionForDevice(String deviceTopic) {
    final parts = deviceTopic.split('/');
    if (parts.length >= 2) {
      String devId = parts.last;
      final states = ref.read(globalDeviceStatesProvider);
      bool isOn = states[devId] ?? false;
      setState(() {
        _timerAction = isOn ? 'delay_off' : 'delay_on';
      });
    }
  }

  Future<void> _saveTimerHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final localTimers = _timerHistory
        .where((e) => e['isShared'] != true)
        .toList();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    await prefs.setString(
      'timer_history_data_$targetId',
      jsonEncode(localTimers),
    );
  }

  Future<void> _loadTimerHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;

    // Migration: nếu có dữ liệu cũ chưa có targetId, nạp nó lên và sau đó xóa
    String? data = prefs.getString('timer_history_data_$targetId');
    if (data == null && prefs.containsKey('timer_history_data')) {
      data = prefs.getString('timer_history_data');
      prefs.remove('timer_history_data');
    }

    List<dynamic> localTimers = [];
    if (data != null) {
      localTimers = jsonDecode(data);
    }

    List<dynamic> sharedTimers = [];
    if (targetId.isNotEmpty && targetId != 'guest') {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(targetId)
            .collection('timers')
            .get();
        for (var doc in snap.docs) {
          sharedTimers.add(doc.data());
        }
      } catch (e) {
        debugPrint("Error fetching shared timers: $e");
      }
    }

    List<Map<String, dynamic>> combined = [];
    combined.addAll(localTimers.map((e) => Map<String, dynamic>.from(e)));
    combined.addAll(sharedTimers.map((e) => Map<String, dynamic>.from(e)));

    Map<String, Map<String, dynamic>> uniqueMap = {};
    for (var item in combined) {
      uniqueMap[item['id']] = item;
    }

    List<Map<String, dynamic>> finalList = uniqueMap.values.toList();

    // The clock alone does not prove a successful command. Keep history intact.
    if (!mounted) return;
    setState(() {
      _timerHistory = finalList;
      _timerHistory.sort((a, b) => b['id'].compareTo(a['id']));
    });
  }

  bool _canManageTimer(Map<String, dynamic> timer) {
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final bool isShared = timer['isShared'] == true;
    final String authorUid = timer['authorUid'] ?? '';

    // Đếm ngược cá nhân: chỉ người tạo
    if (!isShared) {
      return authorUid.isEmpty || authorUid == currentUid;
    }

    final topics = [(timer['topic'] ?? '') as String];
    return activeConfig.mayEditAutomation &&
        topics.every(activeConfig.canControlTopic);
  }

  Future<void> _executeTimer() async {
    if (_startingTimer || widget.readOnly) return;
    setState(() => _startingTimer = true);
    try {
      await _startSelectedTimers();
    } finally {
      if (mounted) setState(() => _startingTimer = false);
    }
  }

  Future<void> _startSelectedTimers() async {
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

    if (_timerDevices.isEmpty) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('err_select_device'),
        isError: true,
      );
      return;
    }

    int mins = _timerMinutes.toInt();
    String targetId = activeConfig.userId;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final currentName =
        FirebaseAuth.instance.currentUser?.displayName ??
        FirebaseAuth.instance.currentUser?.email ??
        'Thành viên';
    int targetTime = DateTime.now().millisecondsSinceEpoch + (mins * 60000);
    String timeStr =
        '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';

    List<Map<String, dynamic>> createdTimers = [];

    final devices = List<String>.of(_timerDevices);
    final op = _timerAction == 'delay_off' ? 'timer_off' : 'timer_on';
    for (int i = 0; i < devices.length; i++) {
      String deviceTopic = devices[i];
      if (!await ref
          .read(mqttRepositoryProvider)
          .publishCmd('$deviceTopic/$op', mins.toString())) {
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
      String timerId = '${DateTime.now().millisecondsSinceEpoch}_$i';

      Map<String, dynamic> newTimer = {
        'id': timerId,
        'topic': deviceTopic,
        'action': op,
        'minutes': mins,
        'timeStr': timeStr,
        'status': 'active',
        'targetTime': targetTime,
        'isShared': true,
        'authorUid': currentUid,
        'authorName': currentName,
      };

      createdTimers.add(newTimer);

      if (targetId.isNotEmpty && targetId != 'guest') {
        if (!await HomeAccessService.saveAutomation(
          context,
          activeConfig,
          'timers',
          timerId,
          'set',
          newTimer,
        ))
          return;
      }
    }

    if (!mounted) return;
    setState(() {
      for (var t in createdTimers) {
        _timerHistory.removeWhere((entry) => entry['id'] == t['id']);
        _timerHistory.insert(0, t);
      }
    });

    _saveTimerHistory();

    if (activeConfig.role != 'owner' &&
        FirebaseAuth.instance.currentUser != null &&
        targetId.isNotEmpty &&
        targetId != 'guest') {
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
            'actionName': context.tr('act_add_timer'),
            'timestamp': FieldValue.serverTimestamp(),
          });
    }

    showFloatingToast(
      context,
      context.tr('toast_timer_title'),
      _timerDevices.length == 1
          ? '${context.tr('toast_timer_set')} $mins ${context.tr('minutes')}'
          : context.l10n.uiTimerSetMany('${_timerDevices.length}', '$mins'),
    );
  }

  void _cancelTimerHistory(int index) {
    if (widget.readOnly) return;
    if (index < 0 || index >= _timerHistory.length) return;
    final timerItem = _timerHistory[index];
    if (visibleHistoryStatus(
          timerItem,
          DateTime.now().millisecondsSinceEpoch,
        ) !=
        'active')
      return;
    if (!_canManageTimer(timerItem)) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiTimerCancelDenied,
        isError: true,
      );
      return;
    }

    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context.tr('confirm_delete_timer'),
      confirmText: context.tr('btn_delete'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.timerOff,
      onConfirm: () async {
        if (!mounted || widget.readOnly) return;
        final latest = _timerHistory
            .where((row) => row['id'] == timerItem['id'])
            .firstOrNull;
        if (latest == null ||
            latest['topic'] != timerItem['topic'] ||
            latest['action'] != timerItem['action'] ||
            latest['targetTime'] != timerItem['targetTime'] ||
            visibleHistoryStatus(
                  latest,
                  DateTime.now().millisecondsSinceEpoch,
                ) !=
                'active' ||
            !_canManageTimer(latest))
          return;
        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        final topic = timerItem['topic'];
        final op = _timerOperation(timerItem['action']);
        if (op == null ||
            !await ref
                .read(mqttRepositoryProvider)
                .publishCmd('$topic/$op', '0')) {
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
        String targetId = activeConfig.userId;
        if (timerItem['isShared'] == true &&
            targetId.isNotEmpty &&
            targetId != 'guest') {
          if (!await HomeAccessService.saveAutomation(
            context,
            activeConfig,
            'timers',
            timerItem['id'],
            'update',
            {'status': 'canceled'},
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
                  'actionName': context.tr('act_cancel_timer'),
                  'timestamp': FieldValue.serverTimestamp(),
                });
          }
        }
        if (!mounted) return;
        final current = _timerHistory.indexWhere(
          (item) => item['id'] == timerItem['id'],
        );
        if (current >= 0)
          setState(() => _timerHistory[current]['status'] = 'canceled');
        _saveTimerHistory();
        showFloatingToast(
          context,
          context.tr('cancel_cmd'),
          context.tr('toast_timer_cancel'),
        );
      },
    );
  }

  void _clearHistory(SmartConfig activeConfig) {
    if (widget.readOnly) return;
    showPremiumConfirmDialog(
      context: context,
      title: context.tr('clear_history'),
      message: context.tr('clear_history_confirm'),
      confirmText: context.tr('btn_delete'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.listX,
      onConfirm: () async {
        if (!mounted || widget.readOnly) return;
        String targetId = activeConfig.userId;
        if (targetId.isNotEmpty && targetId != 'guest') {
          for (var t in _timerHistory) {
            if (t['isShared'] == true && _canManageTimer(t)) {
              if (!await HomeAccessService.saveAutomation(
                context,
                activeConfig,
                'timers',
                t['id'],
                'delete',
              ))
                return;
            }
          }
        }
        if (!mounted) return;
        setState(() => _timerHistory.removeWhere(_canManageTimer));
        _saveTimerHistory();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeConfigProvider, (previous, next) {
      if (previous?.activeConfig.userId != next.activeConfig.userId) {
        _timersSubscription?.cancel();
        _loadTimerHistory();
        _subscribeToFirestoreTimers();
      }
    });

    final activeConfig = ref.watch(homeConfigProvider).activeConfig;
    final allDeviceTopics = getSortedDeviceTopicsList(context, activeConfig);
    final dynamicDeviceTopicsList = allDeviceTopics.where((topic) {
      return activeConfig.canControlTopic(topic);
    }).toList();

    final c = context.zenTokens;
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final disabled =
        widget.readOnly || _startingTimer || !activeConfig.mayEditAutomation;
    final deviceNames = _timerDevices
        .map((topic) => getDeviceNameHelper(context, topic, activeConfig))
        .join(', ');
    final canStart =
        !disabled &&
        _timerDevices.isNotEmpty &&
        _timerDevices.every(dynamicDeviceTopicsList.contains);
    Widget controls() => ZenSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZenSurface(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            color: c.subtle,
            radius: 14,
            onTap: disabled
                ? null
                : () =>
                      _showDevicePicker(dynamicDeviceTopicsList, activeConfig),
            child: Row(
              children: [
                Icon(LucideIcons.plug, color: c.textSecondary, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    deviceNames.isEmpty ? l.uiPickDevice : deviceNames,
                    style: text.titleSmall,
                  ),
                ),
                Icon(LucideIcons.chevronDown, color: c.textSecondary, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in [
                ('delay_off', 'timer_action_off'),
                ('delay_on', 'timer_action_on'),
              ])
                ChoiceChip(
                  showCheckmark: false,
                  selectedColor: c.accentSoft,
                  backgroundColor: c.card,
                  avatar: Icon(
                    option.$1 == 'delay_off'
                        ? LucideIcons.powerOff
                        : LucideIcons.power,
                    size: 16,
                    color: _timerAction == option.$1
                        ? c.accentOnSoft
                        : c.textSecondary,
                  ),
                  selected: option.$1 == _timerAction,
                  label: Text(context.tr(option.$2)),
                  onSelected: disabled
                      ? null
                      : (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _timerAction = option.$1);
                        },
                ),
            ],
          ),
          ValueListenableBuilder<double>(
            valueListenable: _duration,
            builder: (context, value, _) {
              final minutes = value.round();
              String label(int total) => total >= 60 && total % 60 == 0
                  ? l.uiDurationHours(total ~/ 60)
                  : l.uiDurationMinutes(total);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        label(minutes),
                        style: text.titleLarge!.tabular.copyWith(
                          color: c.accentPrimary,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: disabled ? null : _showCustomTimeDialog,
                        icon: const Icon(LucideIcons.clock3, size: 16),
                        label: Text(l.uiCustomTime),
                      ),
                    ],
                  ),
                  Slider(
                    value: value,
                    min: 1,
                    max: value > 720 ? 1440 : 720,
                    semanticFormatterCallback: (v) => label(v.round()),
                    onChanged: disabled
                        ? null
                        : (v) => _duration.value = v.roundToDouble(),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final t in [
                          5,
                          10,
                          15,
                          30,
                          45,
                          60,
                          90,
                          120,
                          180,
                          240,
                          360,
                          480,
                          720,
                        ])
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(
                                label(t),
                                style: text.labelMedium!.tabular,
                              ),
                              showCheckmark: false,
                              selectedColor: c.accentSoft,
                              backgroundColor: c.card,
                              selected: minutes == t,
                              onSelected: disabled
                                  ? null
                                  : (_) {
                                      HapticFeedback.selectionClick();
                                      _duration.value = t.toDouble();
                                    },
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            key: const ValueKey('start-countdown'),
            icon: LucideIcons.timer,
            label: context.tr('timer_start'),
            isLoading: _startingTimer,
            onPressed: canStart ? _executeTimer : null,
          ),
        ],
      ),
    );
    String historyDuration(Object? value) {
      final amount = int.tryParse(value?.toString() ?? '');
      return amount == null ? '– ${l.minutes}' : l.uiDurationMinutes(amount);
    }

    final hasHistory = _timerHistory.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l.uiTimerTitle),
        if (widget.readOnly && hasHistory)
          const SizedBox.shrink()
        else if (dynamicDeviceTopicsList.isEmpty)
          EmptyState(icon: LucideIcons.timer, title: context.tr('no_device'))
        else if (!widget.readOnly)
          controls()
        else
          EmptyState(icon: LucideIcons.timer, title: l.uiTimerEmpty),
        if (hasHistory) ...[
          if (!widget.readOnly) const SizedBox(height: 12),
          SectionHeader(
            title: context.tr('timer_history'),
            action: IconButton(
              tooltip: context.tr('clear_history'),
              onPressed: widget.readOnly || !_timerHistory.any(_canManageTimer)
                  ? null
                  : () => _clearHistory(activeConfig),
              icon: Icon(
                LucideIcons.trash2,
                size: 18,
                color: widget.readOnly ? c.textMuted : c.danger.ink,
              ),
            ),
          ),
          for (final (index, item) in _timerHistory.indexed)
            TimerTile(
              key: ValueKey('timer-${item['id']}'),
              target: (item['targetTime'] as num?)?.toInt() ?? 0,
              state: item['status']?.toString() ?? 'completed',
              name: getDeviceNameHelper(
                context,
                item['topic']?.toString() ?? '',
                activeConfig,
              ),
              description:
                  '${_timerActionLabel(context, item['action'])} ${historyDuration(item['minutes'])}',
              createdAt: item['timeStr']?.toString() ?? '',
              shared: item['isShared'] == true,
              author: item['authorName']?.toString() ?? '',
              onCancel: widget.readOnly || !_canManageTimer(item)
                  ? null
                  : () => _cancelTimerHistory(index),
            ),
        ],
      ],
    );
  }
}

class TimerTile extends StatefulWidget {
  const TimerTile({
    super.key,
    required this.target,
    required this.state,
    required this.name,
    required this.description,
    required this.createdAt,
    required this.shared,
    required this.author,
    required this.onCancel,
  });
  final int target;
  final String state, name, description, createdAt, author;
  final bool shared;
  final VoidCallback? onCancel;
  @override
  State<TimerTile> createState() => _TimerTileState();
}

class _TimerTileState extends State<TimerTile> with WidgetsBindingObserver {
  Timer? _tick;
  int _seconds = 0;
  int _remaining() =>
      ((widget.target - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
  void _listen() {
    _tick?.cancel();
    _tick = null;
    _seconds = _remaining();
    if (widget.state != 'active' || _seconds <= 0) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (timer) {
      final left = _remaining();
      if (left <= 0) timer.cancel();
      if (mounted && _seconds != left) setState(() => _seconds = left);
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listen();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted && state == AppLifecycleState.resumed) setState(_listen);
  }

  @override
  void didUpdateWidget(TimerTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target || oldWidget.state != widget.state)
      _listen();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final active = widget.state == 'active' && _seconds > 0;
    String two(int n) => n.toString().padLeft(2, '0');
    final time = active
        ? [
            if (_seconds >= 3600) two(_seconds ~/ 3600),
            two(_seconds % 3600 ~/ 60),
            two(_seconds % 60),
          ].join(':')
        : widget.createdAt;
    final finished = widget.state == 'canceled'
        ? l.uiTimerCancelled
        : widget.state == 'active' || widget.state == 'due'
        ? (Localizations.localeOf(context).languageCode == 'vi'
              ? 'Đã đến hạn'
              : 'Time reached')
        : l.uiTimerDone;
    return RepaintBoundary(
      child: ZenSurface(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        borderColor: active ? c.accentBorder : c.borderSubtle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  time,
                  style: text.titleMedium!.tabular.copyWith(
                    fontSize: 19,
                    color: active ? c.accentPrimary : c.textMuted,
                  ),
                ),

                if (active)
                  OutlinedButton(
                    onPressed: widget.onCancel,
                    child: Text(context.tr('btn_cancel')),
                  )
                else
                  StatusBadge(tone: c.offline, label: finished),
              ],
            ),
            const SizedBox(height: 4),
            Text(widget.name, style: text.titleSmall),
            const SizedBox(height: 4),
            Text(
              [
                widget.description,
                context.tr(widget.shared ? 'shared' : 'private'),
                if (widget.author.isNotEmpty) widget.author,
              ].join(' · '),
              style: text.bodySmall!.tabular,
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationSheet extends StatefulWidget {
  const _DurationSheet({required this.initial});
  final int initial;
  @override
  State<_DurationSheet> createState() => _DurationSheetState();
}

class _DurationSheetState extends State<_DurationSheet> {
  late final _h = TextEditingController(text: '${widget.initial ~/ 60}');
  late final _m = TextEditingController(text: '${widget.initial % 60}');
  late final _hours = FixedExtentScrollController(
    initialItem: widget.initial ~/ 60,
  );
  late final _minutes = FixedExtentScrollController(
    initialItem: widget.initial % 60,
  );
  @override
  void dispose() {
    _h.dispose();
    _m.dispose();
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final h = int.tryParse(_h.text) ?? 0, m = int.tryParse(_m.text) ?? 0;
    final total = 60 * h + m;
    final valid = total >= 1 && total <= 1440 && m <= 59;
    void setHour(int value) {
      _h.text = '$value';
      if (value == 24) {
        _m.text = '0';
        if (_minutes.hasClients) _minutes.jumpToItem(0);
      }
    }

    Widget field(bool hours) {
      final controller = hours ? _h : _m;
      final wheel = hours ? _hours : _minutes;
      return Column(
        children: [
          SizedBox(
            height: 150,
            child: CupertinoPicker.builder(
              scrollController: wheel,
              itemExtent: MediaQuery.textScalerOf(context).scale(34),
              childCount: hours ? 25 : 60,
              onSelectedItemChanged: (i) => setState(() {
                if (hours) {
                  setHour(i);
                } else {
                  _m.text = '$i';
                }
              }),
              itemBuilder: (_, i) =>
                  Center(child: Text('$i', style: text.titleMedium!.tabular)),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            decoration: InputDecoration(
              labelText: context.tr(hours ? 'hours_label' : 'minutes_label'),
            ),
            onChanged: (v) {
              final value = int.tryParse(v);
              if (value != null &&
                  value < (hours ? 25 : 60) &&
                  wheel.hasClients)
                wheel.jumpToItem(value);
              setState(() {});
            },
          ),
        ],
      );
    }

    return AppSheet(
      title: l.uiDuration,
      icon: LucideIcons.clock3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: field(true)),
              const SizedBox(width: 12),
              Expanded(child: field(false)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final hour in [1, 2, 3, 4, 6, 8, 12, 24])
                ChoiceChip(
                  label: Text(l.uiDurationHours(hour)),
                  selected: hour == h && m == 0,
                  onSelected: (_) {
                    setState(() {
                      setHour(hour);
                      _m.text = '0';
                    });
                    _hours.jumpToItem(hour);
                    _minutes.jumpToItem(0);
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            valid
                ? l.uiDurationMinutes(total)
                : context.tr('quick_timer_invalid_minutes'),
            style: text.bodyMedium!.tabular.copyWith(
              color: valid ? c.textPrimary : c.danger.ink,
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: context.tr('btn_confirm'),
            onPressed: valid ? () => Navigator.pop(context, total) : null,
          ),
        ],
      ),
    );
  }
}
