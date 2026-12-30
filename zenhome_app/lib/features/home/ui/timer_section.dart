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
import 'package:zenhome_app/features/home/ui/components/home_icons.dart';
import 'package:zenhome_app/features/home/ui/components/timer_duration_picker.dart';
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

class TimerSection extends ConsumerStatefulWidget {
  const TimerSection({super.key});

  @override
  ConsumerState<TimerSection> createState() => _TimerSectionState();
}

class _TimerSectionState extends ConsumerState<TimerSection> {
  List<String> _timerDevices = [];
  String _timerAction = 'delay_off';
  final _timerMinutes = ValueNotifier<int>(30);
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

  void _showCustomTimeDialog() {
    int currentTotalMinutes = _timerMinutes.value;
    int initialHours = (currentTotalMinutes ~/ 60).clamp(0, 24);
    int initialMinutes = (currentTotalMinutes % 60).clamp(0, 59);
    if (initialHours == 0 && initialMinutes == 0) {
      initialMinutes = 30;
    }

    final FixedExtentScrollController hourWheelCtrl =
        FixedExtentScrollController(initialItem: initialHours);
    final FixedExtentScrollController minWheelCtrl =
        FixedExtentScrollController(initialItem: initialMinutes);
    final TextEditingController hoursCtrl =
        TextEditingController(text: initialHours > 0 ? '$initialHours' : '0');
    final TextEditingController minutesCtrl =
        TextEditingController(text: '$initialMinutes');
    bool isSyncingWheel = false;

    showZenGlassBottomSheet(
      context: context,
      padBottomForKeyboard: true,
      accentColor: AppColors.amberGlow,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final amberText = isDark ? AppColors.amberGlow : AppColors.amberDeep;
            int h = int.tryParse(hoursCtrl.text.trim()) ?? 0;
            int m = int.tryParse(minutesCtrl.text.trim()) ?? 0;
            int totalMins = (h * 60) + m;

            String previewText;
            if (totalMins <= 0) {
              previewText = 'Vui lòng nhập thời gian lớn hơn 0';
            } else if (totalMins > 1440) {
              previewText = 'Thời gian tối đa 24 ${context.tr('hours')} (1440 ${context.tr('minutes')})';
            } else if (h > 0 && m > 0) {
              previewText = '$h ${context.tr('hours')} $m ${context.tr('minutes')} ($totalMins ${context.tr('minutes')})';
            } else if (h > 0) {
              previewText = '$h ${context.tr('hours')} ($totalMins ${context.tr('minutes')})';
            } else {
              previewText = '$m ${context.tr('minutes')}';
            }

            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row (showZenGlassBottomSheet already renders drag handle)
                    Row(
                      children: [
                        ZenLiquidGlass(
                          blurSigma: 0,
                          width: 40,
                          height: 40,
                          borderRadius: 13,
                          alignment: Alignment.center,
                          glowColor: AppColors.amberGlow,
                          surfaceColor: AppColors.amberGlow.withOpacity(isDark ? 0.20 : 0.14),
                          customShadows: const [],
                          child: const Icon(
                            LucideIcons.hourglass,
                            color: AppColors.amberGlow,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _timerAction == 'delay_off'
                                ? context.tr('time_off_label')
                                : context.tr('time_on_label'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.darkText : AppColors.lightText,
                            ),
                          ),
                        ),
                        ZenGlassIconButton(
                          icon: LucideIcons.x,
                          size: 36,
                          iconSize: 18,
                          blurSigma: 0,
                          onTap: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Frosted Glass Cupertino Wheel Picker Container (blurSigma: 0)
                    ZenLiquidGlass(
                      blurSigma: 0,
                      height: 146,
                      borderRadius: 20,
                      glowColor: AppColors.amberGlow,
                      surfaceColor: isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.white.withOpacity(0.68),
                      customShadows: const [],
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Row(
                        children: [
                          // Hours Wheel
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: hourWheelCtrl,
                              itemExtent: 38,
                              diameterRatio: 1.25,
                              magnification: 1.08,
                              useMagnifier: true,
                              selectionOverlay: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.amberGlow.withOpacity(isDark ? 0.16 : 0.12),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: AppColors.amberGlow.withOpacity(0.35),
                                  ),
                                ),
                              ),
                              onSelectedItemChanged: (val) {
                                if (isSyncingWheel) return;
                                HapticFeedback.selectionClick();
                                hoursCtrl.text = '$val';
                                if (val == 24 && (int.tryParse(minutesCtrl.text) ?? 0) > 0) {
                                  isSyncingWheel = true;
                                  minutesCtrl.text = '0';
                                  minWheelCtrl.jumpToItem(0);
                                  isSyncingWheel = false;
                                }
                                setDialogState(() {});
                              },
                              children: List.generate(25, (hr) {
                                return Center(
                                  child: Text(
                                    '$hr ${context.tr('hours')}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? AppColors.darkText : AppColors.lightText,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 86,
                            color: isDark
                                ? Colors.white.withOpacity(0.10)
                                : const Color(0xFFCBD5E1).withOpacity(0.7),
                          ),
                          // Minutes Wheel
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: minWheelCtrl,
                              itemExtent: 38,
                              diameterRatio: 1.25,
                              magnification: 1.08,
                              useMagnifier: true,
                              selectionOverlay: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.amberGlow.withOpacity(isDark ? 0.16 : 0.12),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: AppColors.amberGlow.withOpacity(0.35),
                                  ),
                                ),
                              ),
                              onSelectedItemChanged: (val) {
                                if (isSyncingWheel) return;
                                HapticFeedback.selectionClick();
                                minutesCtrl.text = '$val';
                                setDialogState(() {});
                              },
                              children: List.generate(60, (mn) {
                                return Center(
                                  child: Text(
                                    '$mn ${context.tr('minutes')}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? AppColors.darkText : AppColors.lightText,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Two Direct Glass Input Fields: Giờ (Hours) & Phút (Minutes)
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('hours_label'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: hoursCtrl,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.darkText : AppColors.lightText,
                                ),
                                decoration: zenGlassInputDecoration(
                                  ctx,
                                  hintText: '0',
                                  borderRadius: 14,
                                  accentColor: AppColors.amberGlow,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                ).copyWith(
                                  suffixText: context.tr('hours'),
                                  suffixStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: amberText,
                                  ),
                                ),
                                onChanged: (txt) {
                                  final parsed = int.tryParse(txt.trim());
                                  if (parsed != null && parsed >= 0 && parsed <= 24 && hourWheelCtrl.hasClients) {
                                    isSyncingWheel = true;
                                    hourWheelCtrl.jumpToItem(parsed);
                                    isSyncingWheel = false;
                                  }
                                  setDialogState(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('minutes_label'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: minutesCtrl,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.darkText : AppColors.lightText,
                                ),
                                decoration: zenGlassInputDecoration(
                                  ctx,
                                  hintText: '0',
                                  borderRadius: 14,
                                  accentColor: AppColors.amberGlow,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                ).copyWith(
                                  suffixText: context.tr('minutes'),
                                  suffixStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: amberText,
                                  ),
                                ),
                                onChanged: (txt) {
                                  final parsed = int.tryParse(txt.trim());
                                  if (parsed != null && parsed >= 0 && parsed <= 59 && minWheelCtrl.hasClients) {
                                    isSyncingWheel = true;
                                    minWheelCtrl.jumpToItem(parsed);
                                    isSyncingWheel = false;
                                  }
                                  setDialogState(() {});
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Quick Hour Glass Pills
                    Wrap(
                      spacing: 8,
                      runSpacing: 7,
                      children: [1, 2, 3, 4, 6, 8, 12, 24].map((hr) {
                        bool isHrSelected = h == hr && m == 0;
                        return ZenGlassPill(
                          blurSigma: 0,
                          borderRadius: 11,
                          isSelected: isHrSelected,
                          color: AppColors.amberGlow,
                          glowColor: AppColors.amberGlow,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            isSyncingWheel = true;
                            hoursCtrl.text = '$hr';
                            minutesCtrl.text = '0';
                            if (hourWheelCtrl.hasClients) {
                              hourWheelCtrl.animateToItem(
                                hr,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                              );
                            }
                            if (minWheelCtrl.hasClients) {
                              minWheelCtrl.animateToItem(
                                0,
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                              );
                            }
                            Future.delayed(const Duration(milliseconds: 240), () {
                              isSyncingWheel = false;
                            });
                            setDialogState(() {});
                          },
                          child: Text(
                            '$hr ${context.tr('hours')}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isHrSelected ? FontWeight.bold : FontWeight.w600,
                              color: isHrSelected
                                  ? amberText
                                  : (isDark ? AppColors.darkText : AppColors.lightText),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Frosted Glass Preview Banner
                    ZenLiquidGlass(
                      blurSigma: 0,
                      width: double.infinity,
                      borderRadius: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      glowColor: AppColors.amberGlow,
                      surfaceColor: AppColors.amberGlow.withOpacity(isDark ? 0.14 : 0.10),
                      customShadows: const [],
                      child: Row(
                        children: [
                          Icon(LucideIcons.timer, size: 18, color: amberText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              previewText,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: amberText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Confirm ZenGlassButton
                    SizedBox(
                      width: double.infinity,
                      child: ZenGlassButton(
                        label: context.tr('btn_confirm'),
                        icon: LucideIcons.circleCheck,
                        isPrimary: true,
                        accentColor: AppColors.amberGlow,
                        onPressed: totalMins >= 1 && totalMins <= 1440
                            ? () {
                                _timerMinutes.value = totalMins;
                                Navigator.pop(ctx);
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 350), () {
        hourWheelCtrl.dispose();
        minWheelCtrl.dispose();
        hoursCtrl.dispose();
        minutesCtrl.dispose();
      });
    });
  }

  @override
  void dispose() {
    _timerMinutes.dispose();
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
        .listen((snap) async {
      final prefs = await SharedPreferences.getInstance();
      String? data = prefs.getString('timer_history_data_$targetId');
      List<dynamic> localRaw = (data != null) ? jsonDecode(data) : [];
      // CHỈ giữ lại timer cá nhân cục bộ, loại bỏ triệt để timer chia sẻ cũ đã bị xóa trên Firestore (Chống Zombie Document)
      List<dynamic> localPersonalTimers = localRaw.where((e) => e['isShared'] != true).toList();
      List<dynamic> firestoreTimers = snap.docs.map((doc) => doc.data()).toList();

      List<Map<String, dynamic>> combined = [];
      combined.addAll(localPersonalTimers.map((e) => Map<String, dynamic>.from(e)));
      combined.addAll(firestoreTimers.map((e) => Map<String, dynamic>.from(e)));

      Map<String, Map<String, dynamic>> uniqueMap = {};
      for (var item in combined) {
        if (item['id'] != null) {
          uniqueMap[item['id']] = item;
        }
      }

      int now = DateTime.now().millisecondsSinceEpoch;
      List<Map<String, dynamic>> finalList = uniqueMap.values.toList();
      for (var parsedItem in finalList) {
        if (parsedItem['status'] == 'active' && now > (parsedItem['targetTime'] ?? 0)) {
          parsedItem['status'] = 'completed';
        }
      }

      if (mounted) {
        setState(() {
          _timerHistory = finalList;
          _timerHistory.sort((a, b) => (b['createdAt'] ?? 0).compareTo(a['createdAt'] ?? 0));
        });
      }
    }, onError: (err) {
      debugPrint("Lỗi stream timers: $err");
    });
  }

  bool _isMultiDeviceMode = false;

  void _showDevicePicker(List<String> dynamicDeviceTopicsList, SmartConfig activeConfig) {
    final zenOuter = context.zenColors;
    showZenGlassBottomSheet(
      context: context,
      maxHeightFactor: 0.78,
      accentColor: zenOuter.primary,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            final zen = ctx.zenColors;
            final states = ref.read(globalDeviceStatesProvider);

            return SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header & Single/Multi Mode Switcher (showZenGlassBottomSheet already renders drag handle)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                context.tr('select_device'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? AppColors.darkText : AppColors.lightText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ZenGlassIconButton(
                              icon: LucideIcons.x,
                              size: 36,
                              iconSize: 18,
                              blurSigma: 0,
                              onTap: () => Navigator.pop(ctx),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ZenLiquidGlass(
                          blurSigma: 0,
                          borderRadius: 16,
                          padding: const EdgeInsets.all(4),
                          surfaceColor: isDark
                              ? Colors.white.withOpacity(0.06)
                              : Colors.white.withOpacity(0.64),
                          customShadows: const [],
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setSheetState(() {
                                      _isMultiDeviceMode = false;
                                      if (_timerDevices.length > 1) {
                                        _timerDevices = [_timerDevices.first];
                                        _updateDefaultActionForDevice(_timerDevices.first);
                                      }
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    decoration: BoxDecoration(
                                      gradient: !_isMultiDeviceMode ? zen.navPillGradient : null,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: !_isMultiDeviceMode
                                          ? [
                                              BoxShadow(
                                                color: zen.primary.withOpacity(isDark ? 0.35 : 0.22),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: Text(
                                        context.tr('timer_single_device'),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: !_isMultiDeviceMode ? FontWeight.w800 : FontWeight.w600,
                                          color: !_isMultiDeviceMode
                                              ? Colors.white
                                              : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setSheetState(() {
                                      _isMultiDeviceMode = true;
                                    });
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    decoration: BoxDecoration(
                                      gradient: _isMultiDeviceMode ? zen.navPillGradient : null,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: _isMultiDeviceMode
                                          ? [
                                              BoxShadow(
                                                color: zen.primary.withOpacity(isDark ? 0.35 : 0.22),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: Text(
                                        context.tr('timer_multi_device'),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: _isMultiDeviceMode ? FontWeight.w800 : FontWeight.w600,
                                          color: _isMultiDeviceMode
                                              ? Colors.white
                                              : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(
                    color: isDark ? Colors.white.withOpacity(0.08) : const Color(0xFFE2E8F0),
                    height: 1,
                  ),

                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: dynamicDeviceTopicsList.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final topic = dynamicDeviceTopicsList[idx];
                        final devId = topic.split('/').last;
                        final devName = getDeviceNameHelper(ctx, topic, activeConfig);
                        final bool isSelected = _timerDevices.contains(topic);
                        final bool isOn = states[devId] ?? false;

                        final devObj = activeConfig.devices
                            .where((d) => d.id == devId).firstOrNull;

                        return ZenLiquidGlass(
                          blurSigma: 0,
                          borderRadius: 18,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          glowColor: isSelected ? zen.primary : null,
                          rimWidth: isSelected ? 1.4 : 1.05,
                          surfaceColor: isSelected
                              ? zen.primary.withOpacity(isDark ? 0.20 : 0.12)
                              : (isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : Colors.white.withOpacity(0.66)),
                          customShadows: const [],
                          onTap: () {
                            HapticFeedback.selectionClick();
                            if (!_isMultiDeviceMode) {
                              setState(() {
                                _timerDevices = [topic];
                                _timerAction = isOn ? 'delay_off' : 'delay_on';
                              });
                              Navigator.pop(ctx);
                            } else {
                              setSheetState(() {
                                if (isSelected) {
                                  if (_timerDevices.length > 1) {
                                    _timerDevices.remove(topic);
                                  }
                                } else {
                                  _timerDevices.add(topic);
                                }
                              });
                              setState(() {});
                            }
                          },
                          child: Row(
                            children: [
                              ZenLiquidGlass(
                                blurSigma: 0,
                                width: 42,
                                height: 42,
                                borderRadius: 14,
                                alignment: Alignment.center,
                                glowColor: isOn ? AppColors.amberGlow : null,
                                surfaceColor: isOn
                                    ? AppColors.amberGlow.withOpacity(isDark ? 0.20 : 0.14)
                                    : (isDark
                                        ? Colors.white.withOpacity(0.07)
                                        : Colors.white.withOpacity(0.75)),
                                customShadows: const [],
                                child: Icon(
                                  HomeIcons.device(devObj?.icon),
                                  size: 21,
                                  color: isOn
                                      ? AppColors.amberGlow
                                      : (isDark ? AppColors.darkText : AppColors.lightText),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      devName,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? AppColors.darkText : AppColors.lightText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: (isOn ? AppColors.emeraldGlow : Colors.grey).withOpacity(0.16),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: isOn ? AppColors.emeraldGlow : Colors.grey,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                isOn ? 'Đang bật' : 'Đang tắt',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: isOn
                                                      ? (isDark ? AppColors.emeraldGlow : AppColors.emeraldDeep)
                                                      : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!_isMultiDeviceMode)
                                          Text(
                                            isOn ? '→ Tự động: Hẹn giờ TẮT' : '→ Tự động: Hẹn giờ BẬT',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isOn
                                                  ? AppColors.roseGlow
                                                  : (isDark ? zen.primaryAccent : zen.primary),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (!_isMultiDeviceMode)
                                Radio<bool>(
                                  value: true,
                                  groupValue: isSelected,
                                  activeColor: isDark ? zen.primaryAccent : zen.primary,
                                  onChanged: (_) {
                                    setState(() {
                                      _timerDevices = [topic];
                                      _timerAction = isOn ? 'delay_off' : 'delay_on';
                                    });
                                    Navigator.pop(ctx);
                                  },
                                )
                              else
                                Checkbox(
                                  value: isSelected,
                                  activeColor: isDark ? zen.primaryAccent : zen.primary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                  onChanged: (val) {
                                    setSheetState(() {
                                      if (val == true) {
                                        _timerDevices.add(topic);
                                      } else if (_timerDevices.length > 1) {
                                        _timerDevices.remove(topic);
                                      }
                                    });
                                    setState(() {});
                                  },
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  if (_isMultiDeviceMode)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                      child: SizedBox(
                        width: double.infinity,
                        child: ZenGlassButton(
                          label: 'Xác nhận (${_timerDevices.length} thiết bị)',
                          icon: LucideIcons.circleCheck,
                          isPrimary: true,
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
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

  Widget _buildSelector({
    required String title,
    required String valueText,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final zen = context.zenColors;

    return ZenLiquidGlass(
      blurSigma: 0,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      glowColor: zen.primary,
      surfaceColor: isDark
          ? Colors.white.withOpacity(0.06)
          : Colors.white.withOpacity(0.66),
      customShadows: const [],
      onTap: onTap,
      child: Row(
        children: [
          ZenLiquidGlass(
            blurSigma: 0,
            borderRadius: 11,
            padding: const EdgeInsets.all(8),
            glowColor: zen.primary,
            surfaceColor: zen.primary.withOpacity(isDark ? 0.20 : 0.12),
            customShadows: const [],
            child: Icon(icon, size: 20, color: isDark ? zen.primaryAccent : zen.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valueText,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                  ),
                  softWrap: true,
                ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(
              LucideIcons.chevronDown,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              size: 20,
            ),
        ],
      ),
    );
  }

  Future<void> _saveTimerHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final localTimers = _timerHistory.where((e) => e['isShared'] != true).toList();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    await prefs.setString('timer_history_data_$targetId', jsonEncode(localTimers));
  }

  Future<void> _loadTimerHistory() async {
    final prefs = await SharedPreferences.getInstance();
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

    int now = DateTime.now().millisecondsSinceEpoch;
    List<Map<String, dynamic>> combined = [];
    combined.addAll(localTimers.map((e) => Map<String, dynamic>.from(e)));
    combined.addAll(sharedTimers.map((e) => Map<String, dynamic>.from(e)));
    
    Map<String, Map<String, dynamic>> uniqueMap = {};
    for (var item in combined) {
      uniqueMap[item['id']] = item;
    }
    
    List<Map<String, dynamic>> finalList = uniqueMap.values.toList();
    
    bool needsSave = false;
    for (var parsedItem in finalList) {
      if (parsedItem['status'] == 'active' && now > parsedItem['targetTime']) {
        parsedItem['status'] = 'completed';
        needsSave = true;
        String targetId = activeConfig.userId;
        if (parsedItem['isShared'] == true && _canManageTimer(parsedItem) && targetId.isNotEmpty && targetId != 'guest') {
          if (!mounted) return;
          if (!await HomeAccessService.saveAutomation(context, activeConfig, 'timers', parsedItem['id'], 'update', {'status': 'completed'})) return;
        }
      }
    }
    
    if (!mounted) return;
    setState(() {
      _timerHistory = finalList;
      _timerHistory.sort((a, b) => b['id'].compareTo(a['id']));
    });
    
    if (needsSave) _saveTimerHistory();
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
    return activeConfig.mayEditAutomation && topics.every(activeConfig.canControlTopic);
  }

  Future<void> _executeTimer() async {
    if (_startingTimer) return;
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
        'Bạn chưa được cấp quyền quản lý tự động hóa.',
        isError: true,
      );
      return;
    }


    if (_timerDevices.isEmpty) {
      showFloatingToast(context, context.tr('error'), context.tr('err_select_device'), isError: true);
      return;
    }

    final mins = _timerMinutes.value;
    String targetId = activeConfig.userId;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final currentName = FirebaseAuth.instance.currentUser?.displayName ?? 
                        FirebaseAuth.instance.currentUser?.email ?? 'Thành viên';
    int targetTime = DateTime.now().millisecondsSinceEpoch + (mins * 60000);
    String timeStr = '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';

    List<Map<String, dynamic>> createdTimers = [];

    final devices = List<String>.of(_timerDevices);
    final op = _timerAction == 'delay_off' ? 'timer_off' : 'timer_on';
    for (int i = 0; i < devices.length; i++) {
      String deviceTopic = devices[i];
      if (!await ref.read(mqttRepositoryProvider).publishCmd('$deviceTopic/$op', mins.toString())) {
          if (mounted) showFloatingToast(context, context.tr('error'), context.tr('toast_mqtt_timeout'), isError: true);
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
        if (!await HomeAccessService.saveAutomation(context, activeConfig, 'timers', timerId, 'set', newTimer)) return;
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

    if (activeConfig.role != 'owner' && FirebaseAuth.instance.currentUser != null && targetId.isNotEmpty && targetId != 'guest') {
      String name = FirebaseAuth.instance.currentUser!.displayName ?? FirebaseAuth.instance.currentUser!.email ?? context.tr('a_member');
      FirebaseFirestore.instance.collection('users').doc(targetId).collection('alerts').add({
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
          : 'Đã hẹn giờ cho ${_timerDevices.length} thiết bị ($mins ${context.tr('minutes')})',
    );
  }

  void _cancelTimerHistory(int index) {
    final timerItem = _timerHistory[index];
    if (!_canManageTimer(timerItem)) {
      showFloatingToast(context, context.tr('error'), 'Bạn không có quyền hủy đếm ngược này (do Chủ nhà hoặc thành viên khác đặt).', isError: true);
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
        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        final topic = timerItem['topic'];
        final op = _timerOperation(timerItem['action']);
        if (op == null || !await ref.read(mqttRepositoryProvider).publishCmd('$topic/$op', '0')) {
          if (mounted) showFloatingToast(context, context.tr('error'), context.tr('toast_mqtt_timeout'), isError: true);
          return;
        }
        if (!mounted) return;
        String targetId = activeConfig.userId;
        if (timerItem['isShared'] == true && targetId.isNotEmpty && targetId != 'guest') {
          final strings = context.l10n;
          if (!await HomeAccessService.saveAutomation(context, activeConfig, 'timers', timerItem['id'], 'update', {'status': 'canceled'})) return;
          
          if (activeConfig.role != 'owner' && FirebaseAuth.instance.currentUser != null) {
            String name = FirebaseAuth.instance.currentUser!.displayName ?? FirebaseAuth.instance.currentUser!.email ?? strings.a_member;
            FirebaseFirestore.instance.collection('users').doc(targetId).collection('alerts').add({
              'type': 'automation_edit',
              'author': name,
              'actionName': strings.act_cancel_timer,
              'timestamp': FieldValue.serverTimestamp(),
            });
          }
        }
        if (!mounted) return;
        final current = _timerHistory.indexWhere((item) => item['id'] == timerItem['id']);
        if (current >= 0) setState(() => _timerHistory[current]['status'] = 'canceled');
        _saveTimerHistory();
        showFloatingToast(context, context.tr('cancel_cmd'), context.tr('toast_timer_cancel'));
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

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final zen = context.zenColors;
    final Color amberText = isDark ? AppColors.amberGlow : AppColors.amberDeep;
    final activeConfig = ref.watch(homeConfigProvider).activeConfig;
    final allDeviceTopics = getSortedDeviceTopicsList(context, activeConfig);
    final dynamicDeviceTopicsList = allDeviceTopics.where((topic) {
      return activeConfig.canControlTopic(topic);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.timer, size: 22, color: zen.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(context.tr('timer'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 19, fontWeight: FontWeight.w800,
              ),
            )),
          ],
        ),
        const SizedBox(height: 12),

        if (dynamicDeviceTopicsList.isEmpty)
          ZenGlassCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(24),
            blurSigma: 12,
            glowColor: zen.primary,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.timerOff,
                    size: 34,
                    color: (isDark ? Colors.white : Colors.black).withOpacity(0.28),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr('no_device'),
                    style: TextStyle(
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ZenGlassCard.lightweight(
            borderRadius: 22,
            padding: const EdgeInsets.all(14),
            glowColor: zen.primary,
            isActive: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Device Selector (nested inside ZenGlassCard -> blurSigma: 0)
                _buildSelector(
                  title: context.tr('select_device'),
                  valueText: _timerDevices.isEmpty
                      ? context.tr('select_device')
                      : (_timerDevices.length == 1
                          ? getDeviceNameHelper(context, _timerDevices.first, activeConfig)
                          : '${_timerDevices.length} ${context.tr('devices_selected')} (${_timerDevices.map((t) => getDeviceNameHelper(context, t, activeConfig)).join(', ')})'),
                  icon: HomeIcons.selection(_timerDevices, activeConfig.devices),
                  onTap: () => _showDevicePicker(dynamicDeviceTopicsList, activeConfig),
                ),
                const SizedBox(height: 14),

                TimerActionChoice(
                  turnOff: _timerAction == 'delay_off',
                  onChanged: (turnOff) => setState(() {
                    _timerAction = turnOff ? 'delay_off' : 'delay_on';
                  }),
                ),
                const SizedBox(height: 14),
                TimerDurationPicker(
                  minutes: _timerMinutes,
                  label: context.tr(_timerAction == 'delay_off'
                      ? 'time_off_label' : 'time_on_label'),
                  onCustom: _showCustomTimeDialog,
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _startingTimer ? null : _executeTimer,
                    icon: const Icon(LucideIcons.play, size: 20),
                    label: Text(context.tr('timer_start'), textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ),

        // Timer History / Active Countdown List Section
        if (_timerHistory.isNotEmpty) ...[
          const SizedBox(height: 26),
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('timer_history'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkText : AppColors.lightText,
                ),
              ),
              ZenGlassPill(
                blurSigma: 8,
                borderRadius: 14,
                color: AppColors.roseGlow,
                glowColor: AppColors.roseGlow,
                isSelected: false,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                onTap: () {
                  showPremiumConfirmDialog(
                    context: context,
                    title: context.tr('clear_history'),
                    message: context.tr('clear_history_confirm'),
                    confirmText: context.tr('btn_delete'),
                    cancelText: context.tr('btn_cancel'),
                    isDanger: true,
                    icon: LucideIcons.listX,
                    onConfirm: () async {
                      String targetId = activeConfig.userId;
                      if (targetId.isNotEmpty && targetId != 'guest') {
                        for (var t in _timerHistory) {
                          if (t['isShared'] == true && _canManageTimer(t)) {
                            if (!await HomeAccessService.saveAutomation(context, activeConfig, 'timers', t['id'], 'delete')) return;
                          }
                        }
                      }
                      setState(() => _timerHistory.removeWhere(_canManageTimer));
                      _saveTimerHistory();
                    },
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.listX, size: 15, color: AppColors.roseGlow),
                    const SizedBox(width: 4),
                    Text(
                      context.tr('clear_history'),
                      style: const TextStyle(
                        color: AppColors.roseGlow,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _timerHistory.length,
            itemBuilder: (context, index) {
              final item = _timerHistory[index];
              String status = item['status'];
              final bool isActive = status == 'active';
              final Color statusColor = isActive
                  ? AppColors.amberGlow
                  : (status == 'completed' ? AppColors.emeraldGlow : Colors.grey);

              return ZenGlassCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                borderRadius: 20,
                blurSigma: 12,
                isActive: isActive,
                glowColor: isActive
                    ? AppColors.amberGlow
                    : (status == 'completed' ? AppColors.emeraldGlow : null),
                child: Row(
                  children: [
                    ZenLiquidGlass(
                      blurSigma: 0,
                      borderRadius: 14,
                      padding: const EdgeInsets.all(10),
                      glowColor: isActive ? statusColor : null,
                      surfaceColor: statusColor.withOpacity(isDark ? 0.20 : 0.13),
                      customShadows: const [],
                      child: Icon(
                        isActive
                            ? LucideIcons.hourglass
                            : (status == 'completed'
                                ? LucideIcons.circleCheck
                                : LucideIcons.circleX),
                        color: statusColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  getDeviceNameHelper(context, item['topic'], activeConfig),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                    color: isActive
                                        ? (isDark ? AppColors.darkText : AppColors.lightText)
                                        : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              if (item['isShared'] == true)
                                ZenGlassPill(
                                  blurSigma: 0,
                                  borderRadius: 8,
                                  isSelected: true,
                                  color: zen.primary,
                                  glowColor: zen.primary,
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Text(
                                    context.tr('shared'),
                                    style: TextStyle(
                                      color: isDark ? zen.primaryAccent : zen.primary,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              else
                                ZenGlassPill(
                                  blurSigma: 0,
                                  borderRadius: 8,
                                  isSelected: false,
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Text(
                                    context.tr('private'),
                                    style: TextStyle(
                                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_timerActionLabel(context, item['action'])} ${item['minutes']} ${context.tr('minutes')} • ${item['timeStr']}',
                            style: TextStyle(
                              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isActive && _canManageTimer(item))
                      ZenGlassPill(
                        blurSigma: 0,
                        borderRadius: 12,
                        isSelected: true,
                        color: AppColors.roseGlow,
                        glowColor: AppColors.roseGlow,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        onTap: () => _cancelTimerHistory(index),
                        child: Text(
                          context.tr('cancel_cmd'),
                          style: const TextStyle(
                            color: AppColors.roseGlow,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5,
                          ),
                        ),
                      )
                    else if (isActive)
                      Text(
                        item['authorName'] != null && item['authorName'].toString().isNotEmpty
                            ? '${context.tr('status_waiting')} (${item['authorName']})'
                            : context.tr('status_waiting'),
                        style: TextStyle(
                          color: amberText,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      )
                    else if (status == 'completed')
                      Text(
                        context.tr('completed'),
                        style: TextStyle(
                          color: isDark ? AppColors.emeraldGlow : AppColors.emeraldDeep,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      )
                    else
                      Text(
                        context.tr('canceled'),
                        style: TextStyle(
                          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          fontStyle: FontStyle.italic,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
