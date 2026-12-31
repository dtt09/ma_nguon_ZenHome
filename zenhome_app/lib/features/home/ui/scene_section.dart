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
import 'device_card.dart';
import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

class SceneSection extends ConsumerStatefulWidget {
  const SceneSection({
    super.key,
    this.compactWhenEmpty = false,
    this.readOnly = false,
    this.quick = false,
  });
  final bool compactWhenEmpty, readOnly, quick;

  @override
  ConsumerState<SceneSection> createState() => _SceneSectionState();
}

class _SceneSectionState extends ConsumerState<SceneSection> {
  final List<IconData> _availableIcons = [
    LucideIcons.sparkles,
    LucideIcons.clapperboard,
    LucideIcons.utensilsCrossed,
    LucideIcons.gamepad2,
    LucideIcons.moonStar,
    LucideIcons.briefcaseBusiness,
    LucideIcons.music2,
    LucideIcons.dumbbell,
    LucideIcons.coffee,
    LucideIcons.martini,
    LucideIcons.footprints,
    LucideIcons.house,
  ];

  final List<Color> _availableColors = [
    const Color(0xFF0D9488), // Teal
    const Color(0xFF10B981), // Emerald
    const Color(0xFF3B82F6), // Blue
    const Color(0xFF8B5CF6), // Purple
    const Color(0xFFF59E0B), // Amber
    const Color(0xFFF97316), // Orange
    const Color(0xFFF43F5E), // Rose
    const Color(0xFF06B6D4), // Cyan
  ];

  List<Map<String, dynamic>> _customScenes = [];
  StreamSubscription<QuerySnapshot>? _scenesSubscription;

  @override
  void initState() {
    super.initState();
    _loadScenesFromDisk();
    _subscribeToFirestoreScenes();
  }

  @override
  void dispose() {
    _scenesSubscription?.cancel();
    super.dispose();
  }

  void _subscribeToFirestoreScenes() {
    _scenesSubscription?.cancel();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    if (targetId.isEmpty || targetId == 'guest') return;

    _scenesSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(targetId)
        .collection('scenes')
        .snapshots()
        .listen(
          (snap) async {
            final prefs = await SharedPreferences.getInstance();
            String? data = prefs.getString('custom_scenes_data_$targetId');
            List<dynamic> localScenes = (data != null) ? jsonDecode(data) : [];
            List<dynamic> firestoreScenes = snap.docs
                .map((doc) => doc.data())
                .toList();

            List<Map<String, dynamic>> combined = [];
            combined.addAll(
              localScenes.map((e) => Map<String, dynamic>.from(e)),
            );
            combined.addAll(
              firestoreScenes.map((e) => Map<String, dynamic>.from(e)),
            );

            Map<String, Map<String, dynamic>> uniqueMap = {};
            for (var item in combined) {
              if (item['id'] != null) {
                uniqueMap[item['id']] = item;
              }
            }

            if (mounted) {
              if (!mounted) return;
              setState(() {
                _customScenes = uniqueMap.values
                    .map(
                      (item) => {
                        'id': item['id'],
                        'name': item['name'],
                        'icon': _iconFromName(
                          item['iconName'] ?? 'auto_awesome',
                        ),
                        'color': Color(item['colorValue'] ?? 0xFF10B981),
                        'actions': Map<String, String>.from(
                          item['actions'] ?? {},
                        ),
                        'isShared': item['isShared'] ?? false,
                        'order': item['order'] ?? 0,
                        'authorUid': item['authorUid'] ?? '',
                        'authorName': item['authorName'] ?? '',
                      },
                    )
                    .toList();
                _customScenes.sort(
                  (a, b) => (a['order'] as int).compareTo(b['order'] as int),
                );
              });
            }
          },
          onError: (err) {
            debugPrint("Lỗi stream scenes: $err");
          },
        );
  }

  IconData _iconFromName(String name) {
    switch (name) {
      case 'auto_awesome':
        return LucideIcons.sparkles;
      case 'movie':
        return LucideIcons.clapperboard;
      case 'dinner_dining':
        return LucideIcons.utensilsCrossed;
      case 'sports_esports':
        return LucideIcons.gamepad2;
      case 'nights_stay':
        return LucideIcons.moonStar;
      case 'work':
        return LucideIcons.briefcaseBusiness;
      case 'music_note':
        return LucideIcons.music2;
      case 'fitness_center':
        return LucideIcons.dumbbell;
      case 'coffee':
        return LucideIcons.coffee;
      case 'local_bar':
        return LucideIcons.martini;
      case 'directions_run':
        return LucideIcons.footprints;
      case 'home_filled':
        return LucideIcons.house;
      default:
        return LucideIcons.sparkles;
    }
  }

  String _iconName(IconData icon) {
    if (icon == LucideIcons.sparkles) return 'auto_awesome';
    if (icon == LucideIcons.clapperboard) return 'movie';
    if (icon == LucideIcons.utensilsCrossed) return 'dinner_dining';
    if (icon == LucideIcons.gamepad2) return 'sports_esports';
    if (icon == LucideIcons.moonStar) return 'nights_stay';
    if (icon == LucideIcons.briefcaseBusiness) return 'work';
    if (icon == LucideIcons.music2) return 'music_note';
    if (icon == LucideIcons.dumbbell) return 'fitness_center';
    if (icon == LucideIcons.coffee) return 'coffee';
    if (icon == LucideIcons.martini) return 'local_bar';
    if (icon == LucideIcons.footprints) return 'directions_run';
    if (icon == LucideIcons.house) return 'home_filled';
    return 'auto_awesome';
  }

  // --- HÀM TẢI NGỮ CẢNH TỪ BỘ NHỚ VÀ FIREBASE LÊN ---
  Future<void> _loadScenesFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;

    // Migration: nếu có dữ liệu cũ chưa có targetId, nạp nó lên và sau đó xóa
    String? data = prefs.getString('custom_scenes_data_$targetId');
    if (data == null && prefs.containsKey('custom_scenes_data')) {
      data = prefs.getString('custom_scenes_data');
      prefs.remove('custom_scenes_data');
    }

    List<dynamic> localScenes = [];
    if (data != null) {
      localScenes = jsonDecode(data);
    }

    List<dynamic> sharedScenes = [];
    if (targetId.isNotEmpty && targetId != 'guest') {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(targetId)
            .collection('scenes')
            .get();
        for (var doc in snap.docs) {
          sharedScenes.add(doc.data());
        }
      } catch (e) {
        debugPrint("Error fetching shared scenes: $e");
      }
    }

    List<Map<String, dynamic>> combined = [];
    combined.addAll(localScenes.map((e) => Map<String, dynamic>.from(e)));
    combined.addAll(sharedScenes.map((e) => Map<String, dynamic>.from(e)));

    Map<String, Map<String, dynamic>> uniqueMap = {};
    for (var item in combined) {
      final id = item['id'];
      if (id != null && id.toString().isNotEmpty) {
        uniqueMap[id.toString()] = item;
      }
    }

    if (!mounted) return;
    setState(() {
      _customScenes = uniqueMap.values.map((item) {
        final rawColor = item['colorValue'];
        final colorInt = (rawColor is int) ? rawColor : 0xFF4F46E5;
        final rawActions = item['actions'];
        final actionsMap = (rawActions is Map)
            ? rawActions.map((k, v) => MapEntry(k.toString(), v.toString()))
            : <String, String>{};
        final rawOrder = item['order'];
        final orderVal = (rawOrder is int) ? rawOrder : 0;

        return {
          'id': item['id']?.toString() ?? '',
          'name': item['name']?.toString() ?? 'Ngữ cảnh',
          'icon': _iconFromName(item['iconName']?.toString() ?? 'auto_awesome'),
          'color': Color(colorInt),
          'actions': actionsMap,
          'isShared': item['isShared'] ?? false,
          'order': orderVal,
          'authorUid': item['authorUid']?.toString() ?? '',
          'authorName': item['authorName']?.toString() ?? '',
        };
      }).toList();
      _customScenes.sort(
        (a, b) =>
            ((a['order'] ?? 0) as int).compareTo((b['order'] ?? 0) as int),
      );
    });
  }

  // --- HÀM LƯU NGỮ CẢNH XUỐNG BỘ NHỚ ---
  Future<void> _saveScenesToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> toSave = _customScenes
        .map(
          (item) => {
            'id': item['id'],
            'name': item['name'],
            'iconName': _iconName(item['icon'] as IconData),
            'colorValue': (item['color'] as Color).toARGB32(),
            'actions': item['actions'],
            'isShared': item['isShared'] ?? false,
            'order': item['order'] ?? 0,
            'authorUid': item['authorUid'] ?? '',
            'authorName': item['authorName'] ?? '',
          },
        )
        .toList();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    await prefs.setString('custom_scenes_data_$targetId', jsonEncode(toSave));
  }

  String _getSceneName(Map<String, dynamic> scene) {
    if (scene['id'] == 'leave') return context.tr('scene_leave');
    if (scene['id'] == 'home') return context.tr('scene_home');
    return scene['name'];
  }

  bool _canManageScene(Map<String, dynamic> scene) {
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final bool isShared = scene['isShared'] == true;
    final String authorUid = scene['authorUid'] ?? '';

    // Ngữ cảnh cá nhân: chỉ tác giả
    if (!isShared) {
      return authorUid.isEmpty || authorUid == currentUid;
    }

    final topics =
        (scene['actions'] as Map?)?.keys.whereType<String>() ?? <String>[];
    return activeConfig.mayEditAutomation &&
        topics.every(activeConfig.canControlTopic);
  }

  String? _runningId;
  bool _isSceneOnCooldown = false;

  void _executeCustomScene(Map<String, dynamic> scene) {
    if (widget.readOnly) return;
    if (_isSceneOnCooldown) {
      showFloatingToast(
        context,
        context.tr('toast_sys_report'),
        context.tr('msg_processing'),
      );
      return;
    }

    final activeConfig = ref.read(homeConfigProvider).activeConfig;

    // Kiểm tra nếu tài khoản đang bị Chủ nhà tạm khóa quyền điều khiển
    if (activeConfig.isDisabled) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('member_disabled_msg'),
        isError: true,
      );
      return;
    }

    final localService = ref.read(localNetworkServiceProvider);
    final isLocalAvailable =
        activeConfig.role == 'owner' && localService.isLocalAvailable;
    final mqttState = ref.read(mqttConnectionStateProvider);
    final isOnline = ref.read(espOnlineStateProvider);

    if (activeConfig.role == 'owner' &&
        !isLocalAvailable &&
        (mqttState != 2 || !isOnline)) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.tr('toast_mqtt_wait'),
        isError: true,
      );
      return;
    }

    // Lọc các thiết bị mà thành viên được phép điều khiển
    Map<String, String> actions = Map<String, String>.from(
      scene['actions'] ?? {},
    );
    if (actions.isEmpty || !actions.keys.every(activeConfig.canControlTopic)) {
      showFloatingToast(
        context,
        context.tr('error'),
        context.l10n.uiSceneRunDenied,
        isError: true,
      );
      return;
    }

    setState(() {
      _isSceneOnCooldown = true;
      _runningId = scene['id'];
    });

    HapticFeedback.heavyImpact(); // Rung mạnh khi kích hoạt ngữ cảnh

    // Thực thi các hành động với độ trễ xen kẽ (Staggered Execution: 60ms) chống sụt áp nguồn (Brownout Protection)
    final mqttPrefix = activeConfig.mqttPrefix;

    final user = FirebaseAuth.instance.currentUser;
    String currentUsername = activeConfig.userId;
    if (user != null) {
      currentUsername =
          user.email?.split('@')[0] ??
          (activeConfig.userId.isNotEmpty
              ? activeConfig.userId
              : (user.displayName ?? user.uid));
    }

    int delayMs = 0;
    actions.forEach((topic, command) {
      String devId = topic.split('/').last;
      String roomId = 'living_room';
      final parts = topic.split('/');
      if (parts.length >= 2) {
        roomId = parts[parts.length - 2];
      }

      final payloadMap = {
        'action': command,
        'user': currentUsername,
        'timestamp': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      };
      final mqttPayload = jsonEncode(payloadMap);

      Future.delayed(Duration(milliseconds: delayMs), () {
        if (!mounted ||
            !ref.read(homeConfigProvider).activeConfig.canControlTopic(topic))
          return;
        ref
            .read(pendingDeviceOperationsProvider.notifier)
            .setPending(devId, true);

        if (isLocalAvailable) {
          localService.sendLocalControl(devId: devId, cmd: command).then((
            success,
          ) {
            if (!success) {
              // Dự phòng sang MQTT Cloud nếu LAN không nhận lệnh
              ref
                  .read(mqttRepositoryProvider)
                  .publishCmd('$mqttPrefix/$roomId/$devId/cmd', mqttPayload);
            }
          });
        } else {
          final targetTopic = '$mqttPrefix/$roomId/$devId/cmd';
          ref.read(mqttRepositoryProvider).publishCmd(targetTopic, mqttPayload);
        }
      });
      delayMs += 60; // Xen kẽ 60ms giữa các cuộn hút rơ-le
    });

    if (isLocalAvailable) {
      showFloatingToast(
        context,
        context.tr('toast_activated'),
        '${_getSceneName(scene)} (LAN / BLE)',
      );
    } else {
      showFloatingToast(
        context,
        context.tr('toast_activated'),
        '${_getSceneName(scene)} (Cloud)',
      );
    }

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isSceneOnCooldown = false;
          _runningId = null;
        });
      }
    });
  }

  void _showAddSceneBottomSheet({Map<String, dynamic>? editScene}) {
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

    final zenInit = context.zenColors;
    bool isEdit = editScene != null;
    String newSceneName = isEdit ? editScene['name'] : '';
    IconData selectedIcon = isEdit ? editScene['icon'] : LucideIcons.sparkles;
    Color selectedColor = isEdit ? editScene['color'] : zenInit.primary;
    bool shareWithAll = isEdit ? (editScene['isShared'] ?? false) : false;

    final List<Color> colorOptions = [
      if (!_availableColors.any(
        (c) => c.toARGB32() == zenInit.primary.toARGB32(),
      ))
        zenInit.primary,
      ..._availableColors,
    ];
    if (isEdit &&
        !colorOptions.any((c) => c.toARGB32() == selectedColor.toARGB32())) {
      colorOptions.insert(0, selectedColor);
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
    Map<String, String?> newActions = {};
    for (String baseTopic in dynamicDeviceTopicsList) {
      newActions[baseTopic] = null;
    }

    if (isEdit) {
      Map<String, String> existingActions = editScene['actions'];
      existingActions.forEach((key, val) {
        if (newActions.containsKey(key)) {
          newActions[key] = val;
        }
      });
    }

    final sourceId = activeConfig.userId;
    String? error;
    bool saving = false;
    showZenGlassBottomSheet<void>(
      context: context,
      maxHeightFactor: .93,
      padBottomForKeyboard: true,
      builder: (sheet) => StatefulBuilder(
        builder: (ctx, update) {
          final c = ctx.zenTokens;
          final type = Theme.of(ctx).textTheme;
          final l = ctx.l10n;
          final count = newActions.values.whereType<String>().length;
          Future<void> save() async {
            if (saving || !mounted || widget.readOnly) return;
            final now = ref.read(homeConfigProvider).activeConfig;
            if (now.userId != sourceId ||
                !now.mayEditAutomation ||
                !newActions.entries
                    .where((e) => e.value != null)
                    .every((e) => now.canControlTopic(e.key))) {
              update(() => error = l.uiAutomationDenied);
              return;
            }
            if (newSceneName.trim().isEmpty) {
              update(() => error = ctx.tr('err_empty_name'));
              return;
            }
            final finalActions = <String, String>{
              for (final entry in newActions.entries)
                if (entry.value != null) entry.key: entry.value!,
            };
            if (finalActions.isEmpty) {
              update(() => error = ctx.tr('err_no_action'));
              return;
            }
            update(() {
              saving = true;
              error = null;
            });
            try {
              HapticFeedback.heavyImpact();
              String newId = isEdit
                  ? editScene['id']
                  : DateTime.now().millisecondsSinceEpoch.toString();
              final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
              final currentName =
                  FirebaseAuth.instance.currentUser?.displayName ??
                  FirebaseAuth.instance.currentUser?.email ??
                  context.tr('a_member');
              final authorUid = isEdit
                  ? (editScene['authorUid'] ?? currentUid)
                  : currentUid;
              final authorName = isEdit
                  ? (editScene['authorName'] ?? currentName)
                  : currentName;

              Map<String, dynamic> newScene = {
                'id': newId,
                'name': newSceneName,
                'icon': selectedIcon,
                'color': selectedColor,
                'actions': finalActions,
                'isShared': shareWithAll,
                'order': isEdit ? editScene['order'] : _customScenes.length,
                'authorUid': authorUid,
                'authorName': authorName,
                'iconName': _iconName(selectedIcon),
                'colorValue': selectedColor.toARGB32(),
              };

              Map<String, dynamic> firebaseScene = {
                'id': newId,
                'name': newSceneName,
                'actions': finalActions,
                'isShared': shareWithAll,
                'iconName': _iconName(selectedIcon),
                'colorValue': selectedColor.toARGB32(),
                'order': newScene['order'],
                'authorUid': authorUid,
                'authorName': authorName,
              };

              if (!mounted) return;
              final activeConfig = ref.read(homeConfigProvider).activeConfig;
              String targetId = activeConfig.userId;
              if (shareWithAll && targetId.isNotEmpty && targetId != 'guest') {
                if (!await HomeAccessService.saveAutomation(
                  context,
                  activeConfig,
                  'scenes',
                  newId,
                  'set',
                  firebaseScene,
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
                        'actionName': isEdit
                            ? (context.tr('act_edit_scene'))
                            : (context.tr('act_add_scene')),
                        'timestamp': FieldValue.serverTimestamp(),
                      });
                }
              } else if (isEdit &&
                  editScene['isShared'] == true &&
                  targetId.isNotEmpty &&
                  targetId != 'guest') {
                if (!await HomeAccessService.saveAutomation(
                  context,
                  activeConfig,
                  'scenes',
                  newId,
                  'delete',
                ))
                  return;
              }
              if (!mounted) return;
              setState(() {
                if (isEdit) {
                  int idx = _customScenes.indexWhere(
                    (s) => s['id'] == editScene['id'],
                  );
                  if (idx >= 0) _customScenes[idx] = newScene;
                } else if (!_customScenes.any(
                  (entry) => entry['id'] == newId,
                )) {
                  _customScenes.add(newScene);
                }
              });

              _saveScenesToDisk();

              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted)
                showAlertDialogHelper(
                  context,
                  context.tr('msg_saved_title'),
                  context.tr('msg_saved_desc'),
                );
            } catch (_) {
              if (ctx.mounted) update(() => error = l.uiSaveError);
            } finally {
              if (ctx.mounted) update(() => saving = false);
            }
          }

          Widget choice(
            String label,
            Widget sample,
            bool selected,
            VoidCallback onTap,
          ) {
            return Tooltip(
              message: label,
              child: Semantics(
                selected: selected,
                button: true,
                child: ZenSurface(
                  padding: EdgeInsets.zero,
                  radius: 14,
                  color: selected ? c.accentSoft : c.card,
                  borderColor: selected ? c.accentBorder : c.borderSubtle,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap();
                  },
                  child: SizedBox.square(
                    dimension: 48,
                    child: Center(child: sample),
                  ),
                ),
              ),
            );
          }

          Widget device(String topic) {
            final device = activeConfig.devices
                .where((d) => d.id == topic.split('/').last)
                .firstOrNull;
            final action = newActions[topic];
            return ZenSurface(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              borderColor: action == null ? c.borderSubtle : c.accentBorder,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        deviceIcon(device?.icon ?? ''),
                        color: c.accentPrimary,
                        size: 21,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device?.name ??
                                  getDeviceNameHelper(
                                    context,
                                    topic,
                                    activeConfig,
                                  ),
                              style: type.titleSmall,
                            ),
                            if (device != null)
                              Text(ctx.tr(device.room), style: type.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final entry in [
                        (null, ctx.tr('action_ignore')),
                        ('1', ctx.tr('action_on')),
                        ('0', ctx.tr('action_off')),
                      ])
                        ChoiceChip(
                          showCheckmark: false,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          label: Text(
                            entry.$2,
                            style: type.labelMedium!.copyWith(
                              color: entry.$1 == action
                                  ? c.accentOnSoft
                                  : c.textSecondary,
                            ),
                          ),
                          backgroundColor: c.card,
                          selectedColor: c.accentSoft,
                          selected: action == entry.$1,
                          onSelected: (_) {
                            HapticFeedback.selectionClick();
                            update(() => newActions[topic] = entry.$1);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            );
          }

          final footer = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error!,
                    style: type.bodySmall!.copyWith(color: c.danger.ink),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l.device_count_label(
                      '$count/${dynamicDeviceTopicsList.length}',
                    ),
                    style: type.labelMedium,
                  ),
                ),
              ),
              PrimaryButton(
                label: ctx.tr('btn_save'),
                onPressed: save,
                isLoading: saving,
                icon: LucideIcons.check,
              ),
            ],
          );
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final fixed =
                    bounds.maxHeight >
                    280 + MediaQuery.textScalerOf(context).scale(64);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ctx.tr(
                                    isEdit ? 'scene_edit' : 'scene_create',
                                  ),
                                  style: type.titleLarge,
                                ),
                              ),
                              IconButton(
                                tooltip: ctx.tr('btn_close'),
                                onPressed: saving
                                    ? null
                                    : () => Navigator.pop(ctx),
                                icon: const Icon(LucideIcons.x, size: 20),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            initialValue: newSceneName,
                            onChanged: (v) => newSceneName = v,
                            decoration: InputDecoration(
                              labelText: l.uiSceneName,
                              hintText: ctx.tr('scene_name_example_hint'),
                              prefixIcon: Icon(
                                selectedIcon,
                                color: Color.lerp(
                                  selectedColor,
                                  c.textPrimary,
                                  .36,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(ctx.tr('select_icon'), style: type.titleSmall),
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final (index, icon)
                                    in _availableIcons.indexed)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 8,
                                    ),
                                    child: choice(
                                      l.uiIconNumber('${index + 1}'),
                                      Icon(
                                        icon,
                                        size: 21,
                                        color: icon == selectedIcon
                                            ? c.accentOnSoft
                                            : c.textSecondary,
                                      ),
                                      icon == selectedIcon,
                                      () => update(() => selectedIcon = icon),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(ctx.tr('choose_color'), style: type.titleSmall),
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final (index, color)
                                    in colorOptions.indexed)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 8,
                                    ),
                                    child: choice(
                                      l.uiColorNumber('${index + 1}'),
                                      CircleAvatar(
                                        radius: 15,
                                        backgroundColor: color,
                                        child: color == selectedColor
                                            ? const Icon(
                                                LucideIcons.check,
                                                size: 18,
                                                color: Colors.white,
                                              )
                                            : null,
                                      ),
                                      color == selectedColor,
                                      () => update(() => selectedColor = color),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(ctx.tr('set_actions'), style: type.titleMedium),
                          const SizedBox(height: 10),
                          for (final topic in dynamicDeviceTopicsList)
                            device(topic),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              ctx.tr('share_with_all'),
                              style: type.titleSmall,
                            ),
                            subtitle: Text(
                              ctx.tr('scene_share_hint'),
                              style: type.bodySmall,
                            ),
                            value: shareWithAll,
                            onChanged: (v) => update(() => shareWithAll = v),
                          ),
                          if (!fixed) footer,
                        ],
                      ),
                    ),
                    if (fixed) footer,
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _delete(Map<String, dynamic> scene) {
    if (widget.readOnly || !_canManageScene(scene)) return;
    showPremiumConfirmDialog(
      context: context,
      title: context.tr('confirm_title'),
      message: context.tr('confirm_delete_scene'),
      confirmText: context.tr('btn_delete'),
      cancelText: context.tr('btn_cancel'),
      isDanger: true,
      icon: LucideIcons.trash2,
      onConfirm: () async {
        if (!mounted || widget.readOnly || !_canManageScene(scene)) return;
        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        String targetId = activeConfig.userId;
        if (scene['isShared'] == true &&
            targetId.isNotEmpty &&
            targetId != 'guest') {
          if (!await HomeAccessService.saveAutomation(
            context,
            activeConfig,
            'scenes',
            scene['id'],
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
                  'actionName': context.tr('act_delete_scene'),
                  'timestamp': FieldValue.serverTimestamp(),
                });
          }
        }
        if (!mounted) return;
        setState(
          () => _customScenes.removeWhere((item) => item['id'] == scene['id']),
        );
        _saveScenesToDisk();
        showFloatingToast(
          context,
          context.tr('msg_deleted_title'),
          context.tr('msg_scene_deleted'),
        );
      },
    );
  }

  void _showSceneOptionsSheet(Map<String, dynamic> scene) {
    final canEdit = _canManageScene(scene);
    final title = _getSceneName(scene);
    final data = Map<String, String>.from(scene['actions'] ?? {});
    final config = ref.read(homeConfigProvider).activeConfig;
    AppSheet.show<void>(
      context,
      (ctx) => AppSheet(
        title: title,
        icon: scene['icon'] as IconData,
        subtitle: ctx.tr(scene['isShared'] == true ? 'shared' : 'private'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in data.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ZenSurface(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          getDeviceNameHelper(context, entry.key, config),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(
                        label: ctx.tr(
                          entry.value == '1' ||
                                  entry.value.toLowerCase() == 'on'
                              ? 'action_turn_on'
                              : 'action_turn_off',
                        ),
                        tone: ctx.zenTokens.offline,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: ctx.tr('scene_run_now_title'),
              icon: LucideIcons.play,
              onPressed: widget.readOnly || _isSceneOnCooldown
                  ? null
                  : () {
                      Navigator.pop(ctx);
                      _executeCustomScene(scene);
                    },
            ),
            if (canEdit) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(LucideIcons.pencil, size: 18),
                label: Text(ctx.tr('scene_edit')),
                onPressed: widget.readOnly
                    ? null
                    : () {
                        Navigator.pop(ctx);
                        _showAddSceneBottomSheet(editScene: scene);
                      },
              ),
              const SizedBox(height: 10),
              DestructiveButton(
                label: ctx.tr('scene_delete'),
                icon: LucideIcons.trash2,
                tonal: true,
                onPressed: widget.readOnly
                    ? null
                    : () {
                        Navigator.pop(ctx);
                        _delete(scene);
                      },
              ),
            ] else ...[
              const SizedBox(height: 12),
              if ((scene['authorName'] ?? '').toString().isNotEmpty)
                Text(
                  ctx.l10n.uiByCreator(scene['authorName'].toString()),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              Text(
                ctx.tr('scene_shared_readonly'),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    if (widget.readOnly || !mounted) return;
    setState(() {
      final Map<String, dynamic> item = _customScenes.removeAt(oldIndex);
      _customScenes.insert(newIndex, item);

      for (int i = 0; i < _customScenes.length; i++) {
        _customScenes[i]['order'] = i;
      }
      _saveScenesToDisk();
    });
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    String targetId = activeConfig.userId;
    if (targetId.isNotEmpty && targetId != 'guest') {
      for (var s in _customScenes) {
        if (s['isShared'] == true && _canManageScene(s)) {
          if (!await HomeAccessService.saveAutomation(
            context,
            activeConfig,
            'scenes',
            s['id'],
            'update',
            {'order': s['order']},
          ))
            return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeConfigProvider, (previous, next) {
      if (previous?.activeConfig.userId != next.activeConfig.userId) {
        _scenesSubscription?.cancel();
        _loadScenesFromDisk();
        _subscribeToFirestoreScenes();
      }
    });

    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final canEdit = ref.watch(
      homeConfigProvider.select((h) => h.activeConfig.mayEditAutomation),
    );
    final canAdd = canEdit && !widget.readOnly;
    final tabs = DefaultTabController.maybeOf(context);
    if (widget.quick && _customScenes.isEmpty) return const SizedBox.shrink();
    if (widget.compactWhenEmpty && _customScenes.isEmpty) {
      return ZenSurface(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(context.tr('scene_empty'), style: text.bodyMedium),
            ),
            IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(minimumSize: const Size.square(48)),
              tooltip: context.tr('scene_create'),
              onPressed: canAdd ? () => _showAddSceneBottomSheet() : null,
              icon: const Icon(LucideIcons.plus),
            ),
          ],
        ),
      );
    }
    Widget card(int index, {bool compact = false}) {
      final scene = _customScenes[index];
      final name = _getSceneName(scene);
      final actions = Map<String, String>.from(scene['actions'] ?? {});
      final icon = scene['icon'] as IconData;
      final stored = scene['color'] as Color;
      final tone = icon == LucideIcons.moonStar
          ? c.sleep
          : icon == LucideIcons.house
          ? c.plug
          : icon == LucideIcons.clapperboard
          ? c.entertainment
          : ZenTone(
              Color.lerp(stored, c.textPrimary, .39)!,
              Color.alphaBlend(stored.withValues(alpha: .10), c.card),
            );
      final config = ref.read(homeConfigProvider).activeConfig;
      final canRun =
          !widget.readOnly &&
          !_isSceneOnCooldown &&
          actions.isNotEmpty &&
          actions.keys.every(config.canControlTopic);
      void run() {
        if (canRun) _executeCustomScene(scene);
      }

      final summary = actions.isEmpty
          ? ''
          : getDeviceNameHelper(context, actions.keys.first, config);
      if (compact) {
        return QuickActionTile(
          label: name,
          icon: icon,
          tone: tone,
          onTap: canRun ? run : null,
          onHold: () => _showSceneOptionsSheet(scene),
        );
      }
      final row = SceneCard(
        title: name,
        icon: icon,
        tone: tone,
        count: l.device_count_label('${actions.length}'),
        summary: summary,
        processing: _runningId == scene['id'],
        onRun: canRun ? run : null,
        onDetails: () => _showSceneOptionsSheet(scene),
      );
      return Padding(
        key: ValueKey('scene-${scene['id']}'),
        padding: const EdgeInsets.only(bottom: 10),
        child: widget.readOnly || !canEdit
            ? row
            : ReorderableDelayedDragStartListener(index: index, child: row),
      );
    }

    if (widget.quick) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: l.uiQuickActions,
            action: tabs == null
                ? null
                : TextButton(
                    onPressed: () => tabs.animateTo(
                      1,
                      duration: ZenMotion.of(context, ZenMotion.normal),
                    ),
                    child: Text(context.tr('see_all')),
                  ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int i = 0; i < _customScenes.length; i++)
                  card(i, compact: true),
              ],
            ),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.tr('scene_title'),
          action: canEdit
              ? TextButton.icon(
                  icon: const Icon(LucideIcons.plus, size: 17),
                  label: Text(context.tr('btn_add')),
                  onPressed: canAdd ? () => _showAddSceneBottomSheet() : null,
                )
              : null,
        ),
        const SizedBox(height: 8),
        if (_customScenes.isEmpty)
          EmptyState(
            icon: LucideIcons.sparkles,
            title: context.tr('scene_empty'),
            message: context.tr('scenes_subtitle'),
            action: canAdd
                ? PrimaryButton(
                    label: context.tr('scene_create'),
                    onPressed: () => _showAddSceneBottomSheet(),
                  )
                : null,
          )
        else ...[
          ReorderableListView.builder(
            primary: false,
            shrinkWrap: true,
            buildDefaultDragHandles: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _customScenes.length,
            onReorderStart: (_) => HapticFeedback.heavyImpact(),
            onReorderItem: _reorder,
            itemBuilder: (_, i) => card(i),
          ),
          if (!widget.readOnly && _customScenes.length > 1 && canEdit)
            Text(l.uiDragScenes, style: text.bodySmall),
        ],
      ],
    );
  }
}

class SceneCard extends StatelessWidget {
  const SceneCard({
    super.key,
    required this.title,
    required this.icon,
    required this.tone,
    required this.count,
    required this.summary,
    required this.onRun,
    required this.onDetails,
    required this.processing,
  });
  final String title, count, summary;
  final IconData icon;
  final ZenTone tone;
  final VoidCallback? onRun;
  final VoidCallback onDetails;
  final bool processing;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return ZenSurface(
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
      onTap: onRun ?? onDetails,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final stack =
              bounds.maxWidth < MediaQuery.textScalerOf(context).scale(290);
          final actions = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: PrimaryButton(
                  compact: true,
                  expand: false,
                  isLoading: processing,
                  icon: LucideIcons.play,
                  label: context.l10n.uiRun,
                  onPressed: onRun,
                ),
              ),
              IconButton(
                tooltip: context.tr('scene_options'),
                onPressed: onDetails,
                icon: Icon(
                  LucideIcons.ellipsisVertical,
                  size: 19,
                  color: c.textSecondary,
                ),
              ),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tone.fill,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, size: 21, color: tone.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: type.titleSmall!.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary.isEmpty ||
                                  bounds.maxWidth <
                                      MediaQuery.textScalerOf(
                                        context,
                                      ).scale(450)
                              ? count
                              : '$count · $summary',
                          style: type.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (!stack) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: bounds.maxWidth * .47,
                      ),
                      child: actions,
                    ),
                  ],
                ],
              ),
              if (stack) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: actions,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class QuickActionTile extends StatelessWidget {
  const QuickActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
    required this.onHold,
  });
  final String label;
  final IconData icon;
  final ZenTone tone;
  final VoidCallback? onTap;
  final VoidCallback onHold;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * .64,
    ),
    child: ZenSurface(
      radius: 15,
      margin: const EdgeInsetsDirectional.only(end: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      onTap: onTap,
      onLongPress: onHold,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: onTap == null ? context.zenTokens.textMuted : tone.ink,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
