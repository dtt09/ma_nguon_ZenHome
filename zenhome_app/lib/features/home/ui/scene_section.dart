import 'package:zenhome_app/features/home/ui/components/scene_editor_controls.dart';
import 'package:zenhome_app/features/home/ui/components/home_icons.dart';
import 'package:zenhome_app/features/home/ui/components/scene_shortcuts.dart';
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
import 'package:zenhome_app/features/home/ui/components/adaptive_home_header.dart';
import 'package:zenhome_app/core/providers/local_network_provider.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

class SceneSection extends ConsumerStatefulWidget {
  const SceneSection({super.key, this.compactWhenEmpty = false});

  final bool compactWhenEmpty;

  @override
  ConsumerState<SceneSection> createState() => _SceneSectionState();
}

class _SceneSectionState extends ConsumerState<SceneSection> {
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
        .listen((snap) async {
      final prefs = await SharedPreferences.getInstance();
      String? data = prefs.getString('custom_scenes_data_$targetId');
      List<dynamic> localScenes = (data != null) ? jsonDecode(data) : [];
      List<dynamic> firestoreScenes = snap.docs.map((doc) => doc.data()).toList();

      List<Map<String, dynamic>> combined = [];
      combined.addAll(localScenes.map((e) => Map<String, dynamic>.from(e)));
      combined.addAll(firestoreScenes.map((e) => Map<String, dynamic>.from(e)));

      Map<String, Map<String, dynamic>> uniqueMap = {};
      for (var item in combined) {
        if (item['id'] != null) {
          uniqueMap[item['id']] = item;
        }
      }

      if (mounted) {
        if (!mounted) return;
    setState(() {
          _customScenes = uniqueMap.values.map((item) => {
            'id': item['id'],
            'name': item['name'],
            'icon': HomeIcons.scene(item['iconName']?.toString() ?? 'auto_awesome'),
            'originalIconId': item['iconName']?.toString(),
            'color': Color(item['colorValue'] ?? 0xFF10B981),
            'actions': Map<String, String>.from(item['actions'] ?? {}),
            'isShared': item['isShared'] ?? false,
            'order': item['order'] ?? 0,
            'authorUid': item['authorUid'] ?? '',
            'authorName': item['authorName'] ?? '',
          }).toList();
          _customScenes.sort((a, b) => (a['order'] as int).compareTo(b['order'] as int));
        });
      }
    }, onError: (err) {
      debugPrint("Lỗi stream scenes: $err");
    });
  }

  IconData _sceneIcon(Map<String, dynamic> scene) => HomeIcons.scenePreview(
    icon: scene['icon'] as IconData,
    name: _getSceneName(scene),
    actions: (scene['actions'] as Map).values,
    originalId: scene['originalIconId'] as String?,
  );

  // --- HÀM TẢI NGỮ CẢNH TỪ BỘ NHỚ VÀ FIREBASE LÊN ---
  Future<void> _loadScenesFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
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
          'icon': HomeIcons.scene(item['iconName']?.toString() ?? 'auto_awesome'),
          'originalIconId': item['iconName']?.toString(),
          'color': Color(colorInt),
          'actions': actionsMap,
          'isShared': item['isShared'] ?? false,
          'order': orderVal,
          'authorUid': item['authorUid']?.toString() ?? '',
          'authorName': item['authorName']?.toString() ?? '',
        };
      }).toList();
      _customScenes.sort((a, b) => ((a['order'] ?? 0) as int).compareTo((b['order'] ?? 0) as int));
    });
  }

  // --- HÀM LƯU NGỮ CẢNH XUỐNG BỘ NHỚ ---
  Future<void> _saveScenesToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> toSave = _customScenes.map((item) => {
      'id': item['id'],
      'name': item['name'],
      'iconName': item['originalIconId'] ?? HomeIcons.sceneId(item['icon'] as IconData),
      'colorValue': (item['color'] as Color).value,
      'actions': item['actions'],
      'isShared': item['isShared'] ?? false,
      'order': item['order'] ?? 0,
      'authorUid': item['authorUid'] ?? '',
      'authorName': item['authorName'] ?? '',
    }).toList();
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

    final topics = (scene['actions'] as Map?)?.keys.whereType<String>() ?? <String>[];
    return activeConfig.mayEditAutomation && topics.every(activeConfig.canControlTopic);
  }

  bool _isSceneOnCooldown = false;

  void _executeCustomScene(Map<String, dynamic> scene) {
    if (_isSceneOnCooldown) {
      showFloatingToast(context, context.tr('toast_sys_report'), context.tr('msg_processing'));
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
    final isLocalAvailable = activeConfig.role == 'owner' && localService.isLocalAvailable;
    final mqttState = ref.read(mqttConnectionStateProvider);
    final isOnline = ref.read(espOnlineStateProvider);

    if (activeConfig.role == 'owner' && !isLocalAvailable && (mqttState != 2 || !isOnline)) {
      showFloatingToast(context, context.tr('error'), context.tr('toast_mqtt_wait'), isError: true);
      return;
    }

    // Lọc các thiết bị mà thành viên được phép điều khiển
    Map<String, String> actions = Map<String, String>.from(scene['actions'] ?? {});
    if (actions.isEmpty || !actions.keys.every(activeConfig.canControlTopic)) {
      showFloatingToast(
        context,
        context.tr('error'),
        'Bạn không có quyền điều khiển các thiết bị trong ngữ cảnh này!',
        isError: true,
      );
      return;
    }
    
    setState(() => _isSceneOnCooldown = true);
    
    HapticFeedback.heavyImpact(); // Rung mạnh khi kích hoạt ngữ cảnh

    // Thực thi các hành động với độ trễ xen kẽ (Staggered Execution: 60ms) chống sụt áp nguồn (Brownout Protection)
    final mqttPrefix = activeConfig.mqttPrefix;

    final user = FirebaseAuth.instance.currentUser;
    String currentUsername = activeConfig.userId;
    if (user != null) {
      currentUsername = user.email?.split('@')[0] ?? (activeConfig.userId.isNotEmpty ? activeConfig.userId : (user.displayName ?? user.uid));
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
        if (!mounted || !ref.read(homeConfigProvider).activeConfig.canControlTopic(topic)) return;
        ref.read(pendingDeviceOperationsProvider.notifier).setPending(devId, true);

        if (isLocalAvailable) {
          localService.sendLocalControl(devId: devId, cmd: command).then((success) {
            if (!success) {
              // Dự phòng sang MQTT Cloud nếu LAN không nhận lệnh
              ref.read(mqttRepositoryProvider).publishCmd('$mqttPrefix/$roomId/$devId/cmd', mqttPayload);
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
      showFloatingToast(context, context.tr('toast_activated'), '${_getSceneName(scene)} (Local ⚡)');
    } else {
      showFloatingToast(context, context.tr('toast_activated'), '${_getSceneName(scene)} (Cloud)');
    }

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isSceneOnCooldown = false);
      }
    });
  }

  void _showAddSceneBottomSheet({Map<String, dynamic>? editScene}) {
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

    final zenInit = context.zenColors;
    bool isEdit = editScene != null;
    String newSceneName = isEdit ? editScene['name'] : '';
    IconData selectedIcon = isEdit ? _sceneIcon(editScene) : LucideIcons.sparkles;
    bool iconChanged = false;
    Color selectedColor = isEdit ? editScene['color'] : zenInit.primary;
    bool shareWithAll = isEdit ? (editScene['isShared'] ?? false) : false;

    final List<Color> colorOptions = [
      if (!_availableColors.any((c) => c.value == zenInit.primary.value)) zenInit.primary,
      ..._availableColors,
    ];
    if (isEdit && !colorOptions.any((c) => c.value == selectedColor.value)) {
      colorOptions.insert(0, selectedColor);
    }

    final allTopics = getSortedDeviceTopicsList(context, activeConfig);
    final dynamicDeviceTopicsList = allTopics.where((topic) {
      return activeConfig.canControlTopic(topic);
    }).toList();

    if (dynamicDeviceTopicsList.isEmpty) {
      showFloatingToast(context, context.tr('error'), 'Bạn không có quyền điều khiển thiết bị nào để tạo ngữ cảnh.', isError: true);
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

    showZenGlassBottomSheet(
      context: context,
      maxHeightFactor: 0.88,
      padBottomForKeyboard: true,
      accentColor: selectedColor,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            final bool isDark = Theme.of(ctx).brightness == Brightness.dark;
            final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
            final Color subTextColor = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        physics: const BouncingScrollPhysics(),
                        children: [
                          Row(
                            children: [
                              ZenLiquidGlass(
                                blurSigma: 0,
                                borderRadius: 18,
                                padding: const EdgeInsets.all(11),
                                glowColor: selectedColor,
                                rimWidth: 1.35,
                                surfaceColor: selectedColor.withOpacity(isDark ? 0.22 : 0.14),
                                customGradient: LinearGradient(
                                  colors: [
                                    selectedColor.withOpacity(isDark ? 0.30 : 0.20),
                                    selectedColor.withOpacity(isDark ? 0.10 : 0.06),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                customShadows: [
                                  BoxShadow(
                                    color: selectedColor.withOpacity(isDark ? 0.32 : 0.20),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                                child: Icon(selectedIcon, color: selectedColor, size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  isEdit ? context.tr('scene_edit') : context.tr('scene_create'),
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              ZenGlassIconButton(
                                icon: LucideIcons.x,
                                size: 48,
                                tooltip: context.tr('btn_close'),
                                iconSize: 19,
                                blurSigma: 0,
                                onTap: () => Navigator.pop(ctx),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // 1. Tên Ngữ cảnh (Zen Glass Input)
                          TextFormField(
                            initialValue: newSceneName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                            decoration: zenGlassInputDecoration(
                              ctx,
                              labelText: context.l10n.sceneNameLabel,
                              hintText: context.tr('scene_name_example_hint'),
                              borderRadius: 18,
                              accentColor: selectedColor,
                            ).copyWith(
                              prefixIcon: Icon(LucideIcons.notebookPen, color: selectedColor, size: 22),
                              floatingLabelStyle: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: selectedColor,
                              ),
                            ),
                            onChanged: (val) => newSceneName = val,
                          ),
                          const SizedBox(height: 20),

                          SceneIconPicker(
                            selected: selectedIcon,
                            tint: selectedColor,
                            onChanged: (icon) => setModalState(() {
                              selectedIcon = icon;
                              iconChanged = true;
                            }),
                          ),
                          const SizedBox(height: 20),

                          // 3. Chọn Màu Sắc Thần Thái
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                context.tr('choose_color'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: selectedColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: selectedColor.withOpacity(0.65),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 48,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: colorOptions.length,
                              itemBuilder: (ctx, index) {
                                final col = colorOptions[index];
                                final bool isSelected = selectedColor.toARGB32() == col.toARGB32();
                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setModalState(() => selectedColor = col);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    width: 44,
                                    height: 44,
                                    margin: const EdgeInsets.only(right: 10, top: 2, bottom: 2),
                                    decoration: BoxDecoration(
                                      color: col,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white.withOpacity(isDark ? 0.22 : 0.55),
                                        width: isSelected ? 2.8 : 1.2,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: col.withOpacity(0.65),
                                                blurRadius: 10,
                                                spreadRadius: 1.5,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(0.14),
                                                blurRadius: 4,
                                                offset: const Offset(0, 1),
                                              ),
                                            ],
                                    ),
                                    child: isSelected
                                        ? const Center(
                                            child: Icon(
                                              LucideIcons.check,
                                              color: Colors.white,
                                              size: 21,
                                            ),
                                          )
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 22),

                          // 4. Thiết lập hành động thiết bị
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                context.tr('set_actions'),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                ),
                              ),
                              ZenGlassPill(
                                blurSigma: 0,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                                child: Text(
                                  context.l10n.device_count_label(
                                    '${newActions.values.where((v) => v != null).length}/${dynamicDeviceTopicsList.length}',
                                  ),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: subTextColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Danh sách thiết bị dạng Translucent Glass Card (blurSigma: 0)
                          ...dynamicDeviceTopicsList.map((topic) {
                            final devId = topic.split('/').last;
                            final dev = activeConfig.devices.where((d) => d.id == devId).firstOrNull;
                            final name = dev?.name ?? getDeviceNameHelper(context, topic, activeConfig);
                            final roomName = dev?.room ?? '';
                            final devIcon = HomeIcons.device(dev?.icon);

                            final currentAction = newActions[topic];
                            final Color? actionGlow = currentAction == '1'
                                ? AppColors.emeraldGlow
                                : (currentAction == '0' ? AppColors.roseGlow : null);

                            return ZenLiquidGlass(
                              blurSigma: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              borderRadius: 20,
                              glowColor: actionGlow,
                              rimWidth: currentAction != null ? 1.35 : 1.05,
                              surfaceColor: isDark
                                  ? Colors.white.withOpacity(currentAction != null ? 0.08 : 0.05)
                                  : Colors.white.withOpacity(currentAction != null ? 0.76 : 0.62),
                              customShadows: [
                                if (actionGlow != null)
                                  BoxShadow(
                                    color: actionGlow.withOpacity(isDark ? 0.18 : 0.10),
                                    blurRadius: 12,
                                    offset: const Offset(0, 3),
                                  ),
                              ],
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Thông tin thiết bị
                                  Row(
                                    children: [
                                      ZenLiquidGlass(
                                        blurSigma: 0,
                                        borderRadius: 12,
                                        padding: const EdgeInsets.all(8),
                                        glowColor: actionGlow,
                                        surfaceColor: actionGlow != null
                                            ? actionGlow.withOpacity(isDark ? 0.20 : 0.14)
                                            : (isDark
                                                ? Colors.white.withOpacity(0.07)
                                                : Colors.white.withOpacity(0.72)),
                                        customShadows: const [],
                                        child: Icon(
                                          devIcon,
                                          size: 18,
                                          color: actionGlow ?? subTextColor,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.5,
                                                color: textColor,
                                              ),
                                            ),
                                            if (roomName.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                context.tr(roomName),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: subTextColor,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  SceneActionPicker(
                                    value: currentAction,
                                    onChanged: (action) => setModalState(() => newActions[topic] = action),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 14),

                          // 5. Thẻ Chia Sẻ Gia Đình (Translucent Glass Family Sharing Card)
                          ZenLiquidGlass(
                            blurSigma: 0,
                            padding: const EdgeInsets.all(14),
                            borderRadius: 20,
                            glowColor: shareWithAll ? selectedColor : null,
                            surfaceColor: isDark
                                ? Colors.white.withOpacity(0.05)
                                : Colors.white.withOpacity(0.64),
                            customShadows: const [],
                            child: Row(
                              children: [
                                ZenLiquidGlass(
                                  blurSigma: 0,
                                  borderRadius: 12,
                                  padding: const EdgeInsets.all(9),
                                  glowColor: selectedColor,
                                  surfaceColor: selectedColor.withOpacity(isDark ? 0.18 : 0.12),
                                  customShadows: const [],
                                  child: Icon(
                                    LucideIcons.network,
                                    color: selectedColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        context.tr('share_with_all'),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: textColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        context.l10n.sceneFamilyHint,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: subTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: shareWithAll,
                                  activeColor: selectedColor,
                                  onChanged: (val) {
                                    HapticFeedback.selectionClick();
                                    setModalState(() => shareWithAll = val);
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Thanh nút bấm Luminous Glass Action bên dưới
                    Row(
                      children: [
                        Expanded(
                          child: ZenGlassButton(
                            label: context.tr('btn_close'),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                            isPrimary: false,
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: MediaQuery.textScalerOf(ctx).scale(14) > 18 ? 1 : 2,
                          child: ZenGlassButton(
                            label: context.tr('btn_save'),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                            icon: MediaQuery.textScalerOf(ctx).scale(14) > 18 ? null : LucideIcons.circleCheck,
                            isPrimary: true,
                            accentColor: selectedColor,
                            onPressed: () async {
                              if (newSceneName.trim().isEmpty) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(context.tr('err_empty_name')),
                                    backgroundColor: AppColors.roseGlow,
                                  ),
                                );
                                return;
                              }

                              Map<String, String> finalActions = {};
                              newActions.forEach((key, value) {
                                if (value != null) finalActions[key] = value;
                              });

                              if (finalActions.isEmpty) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text(context.tr('err_no_action')),
                                    backgroundColor: AppColors.roseGlow,
                                  ),
                                );
                                return;
                              }

                              HapticFeedback.heavyImpact();
                              String newId = isEdit ? editScene['id'] : DateTime.now().millisecondsSinceEpoch.toString();
                              final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
                              final currentName = FirebaseAuth.instance.currentUser?.displayName ??
                                  FirebaseAuth.instance.currentUser?.email ??
                                  'Thành viên';
                              final authorUid = isEdit ? (editScene['authorUid'] ?? currentUid) : currentUid;
                              final authorName = isEdit ? (editScene['authorName'] ?? currentName) : currentName;

                              final String iconId = !iconChanged && isEdit
                                  ? editScene['originalIconId'] ?? editScene['iconName'] ?? HomeIcons.sceneId(selectedIcon)
                                  : HomeIcons.sceneId(selectedIcon);
                              Map<String, dynamic> newScene = {
                                'id': newId,
                                'name': newSceneName,
                                'icon': HomeIcons.scene(iconId),
                                'originalIconId': iconId,
                                'color': selectedColor,
                                'actions': finalActions,
                                'isShared': shareWithAll,
                                'order': isEdit ? editScene['order'] : _customScenes.length,
                                'authorUid': authorUid,
                                'authorName': authorName,
                                'iconName': iconId,
                                'colorValue': selectedColor.value,
                              };

                              Map<String, dynamic> firebaseScene = {
                                'id': newId,
                                'name': newSceneName,
                                'actions': finalActions,
                                'isShared': shareWithAll,
                                'iconName': iconId,
                                'colorValue': selectedColor.value,
                                'order': newScene['order'],
                                'authorUid': authorUid,
                                'authorName': authorName,
                              };

                              if (!mounted) return;
                              final activeConfig = ref.read(homeConfigProvider).activeConfig;
                              String targetId = activeConfig.userId;
                              if (shareWithAll && targetId.isNotEmpty && targetId != 'guest') {
                                final strings = context.l10n;
                                if (!await HomeAccessService.saveAutomation(context, activeConfig, 'scenes', newId, 'set', firebaseScene)) return;

                                if (activeConfig.role != 'owner' && FirebaseAuth.instance.currentUser != null) {
                                  String name = FirebaseAuth.instance.currentUser!.displayName ??
                                      FirebaseAuth.instance.currentUser!.email ??
                                      strings.a_member;
                                  FirebaseFirestore.instance.collection('users').doc(targetId).collection('alerts').add({
                                    'type': 'automation_edit',
                                    'author': name,
                                    'actionName': isEdit
                                        ? strings.act_edit_scene
                                        : strings.act_add_scene,
                                    'timestamp': FieldValue.serverTimestamp(),
                                  });
                                }
                              } else if (isEdit && editScene['isShared'] == true && targetId.isNotEmpty && targetId != 'guest') {
                                if (!await HomeAccessService.saveAutomation(context, activeConfig, 'scenes', newId, 'delete')) return;
                              }
                              if (!mounted) return;
                              setState(() {
                                if (isEdit) {
                                  int idx = _customScenes.indexWhere((s) => s['id'] == editScene['id']);
                                  if (idx >= 0) _customScenes[idx] = newScene;
                                } else if (!_customScenes.any((entry) => entry['id'] == newId)) {
                                  _customScenes.add(newScene);
                                }
                              });

                              _saveScenesToDisk();

                              if (ctx.mounted) Navigator.pop(ctx);
                              if (mounted) {
                                showAlertDialogHelper(context, context.tr('msg_saved_title'), context.tr('msg_saved_desc'));
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSceneOptionTile({
    required BuildContext ctx,
    required IconData icon,
    required String label,
    String? subtitle,
    required Color accentColor,
    required VoidCallback onTap,
    bool isDanger = false,
  }) {
    final isDark = Theme.of(ctx).brightness == Brightness.dark;
    final effectiveColor = isDanger ? AppColors.roseGlow : accentColor;

    return ZenLiquidGlass(
      blurSigma: 0,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 18,
      glowColor: isDanger ? AppColors.roseGlow : null,
      surfaceColor: isDanger
          ? AppColors.roseGlow.withOpacity(isDark ? 0.14 : 0.08)
          : (isDark
              ? Colors.white.withOpacity(0.06)
              : Colors.white.withOpacity(0.68)),
      customShadows: const [],
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Row(
        children: [
          ZenLiquidGlass(
            blurSigma: 0,
            width: 38,
            height: 38,
            borderRadius: 12,
            alignment: Alignment.center,
            glowColor: effectiveColor,
            surfaceColor: effectiveColor.withOpacity(isDark ? 0.20 : 0.12),
            customShadows: const [],
            child: Icon(icon, color: effectiveColor, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isDanger
                        ? AppColors.roseGlow
                        : (isDark ? AppColors.darkText : AppColors.lightText),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            LucideIcons.chevronRightDir,
            size: 20,
            color: isDanger
                ? AppColors.roseGlow.withOpacity(0.75)
                : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
          ),
        ],
      ),
    );
  }

  void _showSceneOptionsSheet(Map<String, dynamic> scene, int index) {
    final Color sceneColor = scene['color'] as Color;
    final int actionCount = (scene['actions'] as Map?)?.length ?? 0;
    final zen = context.zenColors;

    showZenGlassBottomSheet(
      context: context,
      accentColor: sceneColor,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final isEn = Localizations.localeOf(context).languageCode == 'en';

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row (showZenGlassBottomSheet already renders drag handle)
                Row(
                  children: [
                    ZenLiquidGlass(
                      blurSigma: 0,
                      width: 46,
                      height: 46,
                      borderRadius: 15,
                      alignment: Alignment.center,
                      glowColor: sceneColor,
                      surfaceColor: sceneColor.withOpacity(isDark ? 0.22 : 0.14),
                      customShadows: [
                        BoxShadow(
                          color: sceneColor.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      child: Icon(_sceneIcon(scene), color: sceneColor, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getSceneName(scene),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: isDark ? AppColors.darkText : AppColors.lightText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$actionCount ${context.tr('action')} • ${scene['isShared'] == true ? context.tr('shared') : context.tr('private')}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                            ),
                          ),
                        ],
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
                const SizedBox(height: 18),

                // Option 1: Run Scene Immediately
                _buildSceneOptionTile(
                  ctx: ctx,
                  icon: LucideIcons.play,
                  label: isEn ? 'Run Scene Now' : 'Kích hoạt ngữ cảnh ngay',
                  subtitle: isEn
                      ? 'Execute $actionCount configured device actions'
                      : 'Thực thi đồng bộ $actionCount thiết bị ngay lập tức',
                  accentColor: sceneColor,
                  onTap: () {
                    Navigator.pop(ctx);
                    _executeCustomScene(scene);
                  },
                ),

                if (_canManageScene(scene)) ...[
                  // Option 2: Edit Scene
                  _buildSceneOptionTile(
                    ctx: ctx,
                    icon: LucideIcons.pencil,
                    label: context.tr('scene_edit'),
                    subtitle: isEn
                        ? 'Customize icon, color & device actions'
                        : 'Tùy chỉnh biểu tượng, màu sắc và thiết bị',
                    accentColor: isDark ? zen.primaryAccent : zen.primary,
                    onTap: () {
                      Navigator.pop(ctx);
                      _showAddSceneBottomSheet(editScene: scene);
                    },
                  ),

                  // Option 3: Delete Scene (AppColors.roseGlow)
                  _buildSceneOptionTile(
                    ctx: ctx,
                    icon: LucideIcons.trash2,
                    label: context.tr('scene_delete'),
                    subtitle: isEn
                        ? 'Permanently remove this smart scene'
                        : 'Xóa vĩnh viễn ngữ cảnh này khỏi danh sách',
                    accentColor: AppColors.roseGlow,
                    isDanger: true,
                    onTap: () {
                      Navigator.pop(ctx);

                      showPremiumConfirmDialog(
                        context: context,
                        title: context.tr('confirm_title'),
                        message: context.tr('confirm_delete_scene'),
                        confirmText: context.tr('btn_delete'),
                        cancelText: context.tr('btn_cancel'),
                        isDanger: true,
                        icon: LucideIcons.trash2,
                        onConfirm: () async {
                          final activeConfig = ref.read(homeConfigProvider).activeConfig;
                          String targetId = activeConfig.userId;
                          if (scene['isShared'] == true && targetId.isNotEmpty && targetId != 'guest') {
                            final strings = context.l10n;
                            if (!await HomeAccessService.saveAutomation(context, activeConfig, 'scenes', scene['id'], 'delete')) return;

                            if (activeConfig.role != 'owner' && FirebaseAuth.instance.currentUser != null) {
                              String name = FirebaseAuth.instance.currentUser!.displayName ??
                                  FirebaseAuth.instance.currentUser!.email ??
                                  strings.a_member;
                              FirebaseFirestore.instance.collection('users').doc(targetId).collection('alerts').add({
                                'type': 'automation_edit',
                                'author': name,
                                'actionName': strings.act_delete_scene,
                                'timestamp': FieldValue.serverTimestamp(),
                              });
                            }
                          }
                          if (!mounted) return;
                          setState(() => _customScenes.removeWhere((item) => item['id'] == scene['id']));
                          _saveScenesToDisk();
                          showFloatingToast(
                            context,
                            context.tr('msg_deleted_title'),
                            context.tr('msg_scene_deleted'),
                          );
                        },
                      );
                    },
                  ),
                ] else ...[
                  ZenLiquidGlass(
                    blurSigma: 0,
                    padding: const EdgeInsets.all(14),
                    borderRadius: 18,
                    glowColor: zen.primary,
                    surfaceColor: zen.primary.withOpacity(isDark ? 0.14 : 0.08),
                    customShadows: const [],
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ZenLiquidGlass(
                          blurSigma: 0,
                          width: 36,
                          height: 36,
                          borderRadius: 11,
                          alignment: Alignment.center,
                          surfaceColor: zen.primary.withOpacity(isDark ? 0.22 : 0.14),
                          customShadows: const [],
                          child: Icon(
                            LucideIcons.info,
                            color: isDark ? zen.primaryAccent : zen.primary,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('perm_view_activate_only'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: isDark ? AppColors.darkText : AppColors.lightText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isEn
                                    ? (scene['authorName'] != null && scene['authorName'].toString().isNotEmpty
                                        ? 'Created by ${scene['authorName']}. You can activate it but cannot edit or delete.'
                                        : 'You can activate this shared scene but cannot edit or delete it.')
                                    : (scene['authorName'] != null && scene['authorName'].toString().isNotEmpty
                                        ? 'Ngữ cảnh này do ${scene['authorName']} tạo. Bạn có thể bấm để kích hoạt nhưng không có quyền sửa hoặc xóa.'
                                        : 'Bạn có thể bấm để kích hoạt nhưng không có quyền sửa hoặc xóa ngữ cảnh chung này.'),
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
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

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final zen = context.zenColors;

    if (widget.compactWhenEmpty && _customScenes.isEmpty) {
      return ZenGlassCard.lightweight(
        borderRadius: 18,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
        child: Row(
          children: [
            Icon(LucideIcons.sparkles, size: 20, color: zen.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr('scene_empty'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            IconButton(
              tooltip: context.tr('scene_create'),
              style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(LucideIcons.plus),
              onPressed: () => _showAddSceneBottomSheet(),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdaptiveHomeHeader(
          trailingWidth: 86,
          heading: Text(
            _customScenes.length > 2 ? '${context.tr('tab_scenes')} · ${_customScenes.length}' : context.tr('tab_scenes'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 19, fontWeight: FontWeight.w800,
            ),
          ),
          trailing: TextButton.icon(
            onPressed: () => _showAddSceneBottomSheet(),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(context.tr('btn_add')),
          ),
        ),
        const SizedBox(height: 4),
        if (_customScenes.isEmpty)
          ZenGlassCard(
            borderRadius: 22,
            padding: const EdgeInsets.all(24),
            blurSigma: 0,
            glowColor: zen.primary,
            child: Center(
              child: Column(
                children: [
                  Icon(
                    LucideIcons.sparkles,
                    size: 36,
                    color: (isDark ? Colors.white : Colors.black).withOpacity(0.28),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr('scene_empty'),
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
          SceneShortcuts(
            count: _customScenes.length,
            onReorder: (int oldIndex, int newIndex) async {
              if (!mounted) return;
              setState(() {
                final item = _customScenes.removeAt(oldIndex);
                _customScenes.insert(newIndex, item);
                for (int i = 0; i < _customScenes.length; i++) {
                  _customScenes[i]['order'] = i;
                }
              });
              final activeConfig = ref.read(homeConfigProvider).activeConfig;
              final targetId = activeConfig.userId;
              final shared = [
                for (final scene in _customScenes)
                  if (scene['isShared'] == true && _canManageScene(scene))
                    (id: scene['id'] as String, order: scene['order'] as int),
              ];
              await _saveScenesToDisk();
              if (targetId.isEmpty || targetId == 'guest') return;
              for (final scene in shared) {
                if (!context.mounted) return;
                final saved = await HomeAccessService.saveAutomation(
                  context, activeConfig, 'scenes', scene.id, 'update', {'order': scene.order},
                );
                if (!saved) return;
              }
            },
            buildTile: (context, index) {
              final scene = _customScenes[index];
              return SceneShortcutTile(
                key: ValueKey(scene['id']),
                name: _getSceneName(scene),
                icon: _sceneIcon(scene),
                tint: scene['color'] as Color,
                isShared: scene['isShared'] == true,
                actionCount: (scene['actions'] as Map).length,
                onRun: () {
                  HapticFeedback.mediumImpact();
                  _executeCustomScene(scene);
                },
                onOptions: () {
                  HapticFeedback.selectionClick();
                  _showSceneOptionsSheet(scene, index);
                },
              );
            },
          ),
        if (!widget.compactWhenEmpty && _customScenes.length > 1) ...[
          const SizedBox(height: 8),
          Text(
            context.tr('tip_scene'),
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}
