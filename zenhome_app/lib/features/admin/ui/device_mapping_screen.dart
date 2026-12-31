import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/widgets/zalopay_status_dialog.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/features/admin/logic/device_mapping_controller.dart';
import 'package:zenhome_app/features/setup/ui/wifi_setup_screen.dart';

class DeviceMappingScreen extends ConsumerStatefulWidget {
  const DeviceMappingScreen({super.key});

  @override
  ConsumerState<DeviceMappingScreen> createState() =>
      _DeviceMappingScreenState();
}

class _DeviceMappingScreenState extends ConsumerState<DeviceMappingScreen> {
  List<DeviceConfig> _tempDevices = [];

  final List<String> _iconOptions = [
    'lightbulb_rounded',
    'mode_fan_off',
    'bedtime_rounded',
    'water_drop',
    'power',
    'tv',
  ];
  final List<String> _roomOptions = [
    'room_1',
    'room_2',
    'room_3',
    'room_4',
    'room_5',
    'room_6',
    'room_7',
    'room_8',
    'room_9',
    'room_10',
    'room_11',
    'custom',
  ];
  final List<int> _suggestedPins = [
    // Mạch mở rộng I2C PCF8574 (Chân P0 -> P7)
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    // Chân GPIO trực tiếp trên ESP32 (Đã loại trừ 21, 22 bảo vệ I2C)
    12,
    13,
    14,
    15,
    18,
    19,
    23,
    25,
    26,
    27,
  ];

  @override
  void initState() {
    super.initState();
    final activeConfig = ref.read(homeConfigProvider).activeConfig;
    _tempDevices = activeConfig.devices
        .map((e) => DeviceConfig.fromJson(e.toJson()))
        .toList();
  }

  Future<void> _saveMapping() async {
    if (ref.read(deviceMappingProvider)) return;
    final l = context.l10n;
    if (_tempDevices.isEmpty) {
      showZaloPayWarningDialog(
        context,
        title: context.tr('error'),
        message: context.tr('err_need_device'),
      );
      return;
    }

    final controller = ref.read(deviceMappingProvider.notifier);

    // 1. KIỂM TRA TOÀN DIỆN TRÁNH TRÙNG CHÂN GPIO QUA CONTROLLER
    final gpioConflict = controller.checkGpioConflict(_tempDevices);
    if (gpioConflict != null) {
      showZaloPayErrorDialog(
        context,
        title: context.tr('gpio_conflict_title'),
        message: l.mapping_gpio_conflict_detail(
          '${gpioConflict.pin}',
          gpioConflict.deviceNames.join(', '),
        ),
        details: {
          'GPIO': '${gpioConflict.pin}',
          l.uiConflictDevices: gpioConflict.deviceNames.join(', '),
          l.uiRequiredStep: l.mapping_req_change_gpio,
        },
      );
      return;
    }

    // 2. KIỂM TRA TRÙNG TÊN THIẾT BỊ TRONG PHÒNG QUA CONTROLLER
    final nameConflict = controller.checkRoomNameConflict(_tempDevices);
    if (nameConflict != null) {
      final roomTitle = context.tr(nameConflict.roomKey);
      showZaloPayErrorDialog(
        context,
        title: context.tr('room_name_conflict_title'),
        message: l.mapping_room_conflict_detail(
          roomTitle,
          nameConflict.deviceName,
        ),
        details: {
          context.tr('room_hint'): roomTitle,
          l.uiNameTaken: nameConflict.deviceName,
          l.uiRequiredStep: l.mapping_req_rename_device,
        },
      );
      return;
    }

    // 3. THỰC THI ĐỒNG BỘ CẤU HÌNH QUA CONTROLLER
    final result = await controller.saveMapping(_tempDevices);
    if (!mounted) return;

    if (!result.isOffline) {
      await showZaloPaySuccessDialog(
        context,
        title: context.tr('mapping_saved_title'),
        message: context.tr('mapping_saved_desc'),
        details: result.details,
        buttonText: context.tr('btn_confirm'),
      );
      if (mounted) Navigator.pop(context);
    } else {
      await showZaloPayErrorDialog(
        context,
        title: context.tr('offline_saved_title'),
        message: l.uiSyncProblem,
        details: {
          l.uiLocalDraft: l.mapping_saved_offline_mode,
          context.tr('error'): result.errorMessage ?? '',
        },
      );
      if (mounted) Navigator.pop(context);
    }
  }

  IconData _getIconData(String iconStr) {
    switch (iconStr) {
      case 'lightbulb_rounded':
        return LucideIcons.lightbulb;
      case 'mode_fan_off':
        return LucideIcons.fan;
      case 'bedtime_rounded':
        return LucideIcons.moon;
      case 'water_drop':
        return LucideIcons.droplet;
      case 'power':
        return LucideIcons.plugZap;
      case 'tv':
        return LucideIcons.tv;
      default:
        return LucideIcons.boxes;
    }
  }

  ZenTone _tone(ZenTokens c, String id) => switch (id) {
    'lightbulb_rounded' => c.light,
    'mode_fan_off' => c.fan,
    'bedtime_rounded' => c.sleep,
    'water_drop' => c.water,
    'tv' => c.entertainment,
    _ => c.plug,
  };
  // Compare in order without serializing both device lists on each build.
  bool _changed(List<DeviceConfig> original) {
    if (_tempDevices.length != original.length) return true;
    for (int i = 0; i < original.length; i++) {
      final a = original[i], b = _tempDevices[i];
      if (a.id != b.id ||
          a.room != b.room ||
          a.pin != b.pin ||
          a.name != b.name ||
          a.icon != b.icon)
        return true;
    }
    return false;
  }

  Future<bool> _confirmDiscard() async {
    final l = context.l10n;
    return await AppSheet.show<bool>(
          context,
          (ctx) => AppSheet(
            title: l.unsaved_changes_device_title,
            icon: LucideIcons.triangleAlert,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.unsaved_changes_device_desc),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: l.uiContinueEditing,
                  onPressed: () => Navigator.pop(ctx, false),
                ),
                const SizedBox(height: 10),
                DestructiveButton(
                  label: l.uiDiscard,
                  tonal: true,
                  icon: LucideIcons.trash2,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
              ],
            ),
          ),
        ) ??
        false;
  }

  Future<void> _showDeleteConfirmDialog(int index) async {
    final dev = _tempDevices[index];
    final l = context.l10n;
    final confirmed = await AppSheet.show<bool>(
      context,
      (ctx) => AppSheet(
        title: context.tr('confirm_delete_device_title'),
        subtitle: '${dev.name} · GPIO ${dev.pin}',
        icon: LucideIcons.trash2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminWarningBanner(
              danger: true,
              title: context.tr('confirm_delete_device_desc'),
              message: l.mapping_delete_warning_detail(
                context.tr(dev.room),
                dev.id,
              ),
            ),
            const SizedBox(height: 16),
            DestructiveButton(
              key: const ValueKey('confirm-remove-relay'),
              label: l.uiRemoveRelay,
              icon: LucideIcons.trash2,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.tr('btn_cancel')),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true &&
        mounted &&
        !ref.read(deviceMappingProvider) &&
        index < _tempDevices.length &&
        identical(_tempDevices[index], dev)) {
      setState(() => _tempDevices.removeAt(index));
    }
  }

  void _showDeviceBottomSheet({DeviceConfig? editDevice, int? index}) {
    bool isEdit = editDevice != null;
    String devId = isEdit ? editDevice.id : 'relay_${_tempDevices.length + 1}';
    String name = isEdit ? editDevice.name : '';
    int pin = isEdit ? editDevice.pin : 2;
    String room = isEdit ? editDevice.room : _roomOptions.first;
    String icon = isEdit ? editDevice.icon : _iconOptions.first;
    bool isCustomRoom = isEdit && !_roomOptions.contains(editDevice.room);

    final formKey = GlobalKey<FormState>();
    String customName = isCustomRoom ? room : '';
    int pinRevision = 0;
    AppSheet.show<void>(
      context,
      (_) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final c = ctx.zenTokens;
          final type = Theme.of(ctx).textTheme;
          final l = ctx.l10n;
          final descriptions = [
            l.uiLightIcon,
            l.uiFanIcon,
            l.uiSleepIcon,
            l.uiWaterIcon,
            l.uiPowerIcon,
            l.uiTvIcon,
          ];
          String? requiredText(String? value) =>
              value == null || value.trim().isEmpty
              ? ctx.tr('err_empty_field')
              : null;
          return AppSheet(
            title: ctx.tr(isEdit ? 'edit_device_title' : 'add_device_title'),
            icon: LucideIcons.cpu,
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('relay-id'),
                    initialValue: devId,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l.device_id_label,
                      hintText: 'relay_1',
                      prefixIcon: const Icon(LucideIcons.hash, size: 18),
                    ),
                    onChanged: (v) => devId = v.trim(),
                    validator: requiredText,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const ValueKey('relay-name'),
                    initialValue: name,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l.device_name_label,
                      hintText: ctx.tr('dev_name_hint'),
                      prefixIcon: const Icon(LucideIcons.tag, size: 18),
                    ),
                    onChanged: (v) => name = v.trim(),
                    validator: requiredText,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: ValueKey('relay-pin-$pinRevision'),
                    initialValue: pin.toString(),
                    keyboardType: TextInputType.number,
                    style: type.bodyLarge!.tabular,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l.select_pin_label,
                      prefixIcon: const Icon(LucideIcons.cpu, size: 18),
                    ),
                    validator: (v) => int.tryParse(v?.trim() ?? '') == null
                        ? l.uiEmptyPin
                        : null,
                    onChanged: (v) =>
                        setModalState(() => pin = int.tryParse(v) ?? 0),
                  ),
                  const SizedBox(height: 12),
                  Text(l.uiPinSuggestions, style: type.labelMedium),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final p in _suggestedPins)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(
                                '$p',
                                style: type.labelLarge!.tabular,
                              ),
                              showCheckmark: false,
                              selected: p == pin,
                              onSelected: (_) => setModalState(() {
                                pin = p;
                                pinRevision++;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    itemHeight: null,
                    initialValue: isCustomRoom || !_roomOptions.contains(room)
                        ? 'custom'
                        : room,
                    decoration: InputDecoration(
                      labelText: ctx.tr('room_hint'),
                      prefixIcon: const Icon(LucideIcons.house, size: 18),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    dropdownColor: c.elevated,
                    items: [
                      for (final item in _roomOptions)
                        DropdownMenuItem(
                          value: item,
                          child: Text(
                            item == 'custom'
                                ? ctx.tr('custom_room')
                                : ctx.tr(item),
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setModalState(() {
                        isCustomRoom = value == 'custom';
                        room = isCustomRoom ? customName : value;
                      });
                    },
                  ),
                  if (isCustomRoom || !_roomOptions.contains(room)) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: customName,
                      decoration: InputDecoration(
                        labelText: ctx.tr('custom_room'),
                      ),
                      onChanged: (v) {
                        room = v.trim();
                        customName = room;
                      },
                      validator: (v) =>
                          isCustomRoom && (v == null || v.trim().isEmpty)
                          ? ctx.tr('err_empty_custom_room')
                          : null,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(l.choose_icon, style: type.titleSmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in _iconOptions.indexed)
                        Builder(
                          builder: (ctx) {
                            final selected = icon == option.$2;
                            final tone = _tone(c, option.$2);
                            return Semantics(
                              button: true,
                              selected: selected,
                              child: IconButton(
                                tooltip: descriptions[option.$1],
                                icon: Icon(_getIconData(option.$2), size: 22),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size.square(50),
                                  foregroundColor: tone.ink,
                                  backgroundColor: tone.fill,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    side: BorderSide(
                                      color: selected
                                          ? c.accentPrimary
                                          : c.borderSubtle,
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                ),
                                onPressed: () =>
                                    setModalState(() => icon = option.$2),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(
                    key: const ValueKey('apply-relay'),
                    label: ctx.tr(
                      isEdit ? 'btn_update_device' : 'btn_add_device',
                    ),
                    icon: LucideIcons.check,
                    onPressed: () {
                      if (!mounted || ref.read(deviceMappingProvider)) return;
                      if (formKey.currentState!.validate()) {
                        // 1. Kiểm tra Device ID trùng
                        bool exists = false;
                        for (int i = 0; i < _tempDevices.length; i++) {
                          if (i != index &&
                              _tempDevices[i].id.trim().toLowerCase() ==
                                  devId.trim().toLowerCase()) {
                            exists = true;
                            break;
                          }
                        }
                        if (exists) {
                          showZaloPayWarningDialog(
                            context,
                            title: context.tr('err_duplicate_dev_id'),
                            message: l.mapping_dup_id_detail(devId),
                            details: {l.uiTechID: devId},
                          );
                          return;
                        }

                        // 2. Kiểm tra trùng chân GPIO
                        DeviceConfig? conflictingPinDev;
                        for (int i = 0; i < _tempDevices.length; i++) {
                          if (i != index && _tempDevices[i].pin == pin) {
                            conflictingPinDev = _tempDevices[i];
                            break;
                          }
                        }
                        if (conflictingPinDev != null) {
                          showZaloPayWarningDialog(
                            context,
                            title: context.tr('gpio_conflict_title'),
                            message: l.mapping_gpio_in_use_detail(
                              '$pin',
                              conflictingPinDev.name,
                              context.tr(conflictingPinDev.room),
                            ),
                            details: {
                              'GPIO': '$pin',
                              l.uiPinTaken: conflictingPinDev.name,
                              l.room_hint: context.tr(conflictingPinDev.room),
                            },
                          );
                          return;
                        }

                        // 3. Kiểm tra trùng tên thiết bị trong cùng 1 phòng
                        DeviceConfig? conflictingNameDev;
                        for (int i = 0; i < _tempDevices.length; i++) {
                          if (i != index &&
                              _tempDevices[i].room == room &&
                              _tempDevices[i].name.trim().toLowerCase() ==
                                  name.trim().toLowerCase()) {
                            conflictingNameDev = _tempDevices[i];
                            break;
                          }
                        }
                        if (conflictingNameDev != null) {
                          showZaloPayWarningDialog(
                            context,
                            title: context.tr('room_name_conflict_title'),
                            message: l.mapping_room_name_exists_detail(
                              context.tr(room),
                              name,
                            ),
                            details: {
                              l.room_hint: context.tr(room),
                              l.uiNameTaken: name,
                            },
                          );
                          return;
                        }

                        setState(() {
                          final finalRoom =
                              (isCustomRoom || !_roomOptions.contains(room))
                              ? (customName.trim().isNotEmpty
                                    ? customName.trim()
                                    : room)
                              : room;
                          DeviceConfig newConfig = DeviceConfig(
                            id: devId,
                            pin: pin,
                            room: finalRoom,
                            name: name,
                            icon: icon,
                          );
                          if (isEdit && index != null) {
                            _tempDevices[index] = newConfig;
                          } else {
                            _tempDevices.add(newConfig);
                          }
                        });
                        Navigator.pop(ctx);
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _device(BuildContext context, int index, bool syncing) {
    final dev = _tempDevices[index];
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final tone = _tone(c, dev.icon);
    final mapped = dev.pin >= 0 && dev.id.trim().isNotEmpty;
    final edit = syncing
        ? null
        : () => _showDeviceBottomSheet(editDevice: dev, index: index);
    return ZenSurface(
      key: ValueKey('relay-${dev.id}'),
      onTap: edit,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 10),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tone.fill,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SizedBox.square(
                  dimension: 42,
                  child: Icon(
                    _getIconData(dev.icon),
                    color: tone.ink,
                    size: 21,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dev.name, style: type.titleMedium),
                    const SizedBox(height: 3),
                    Text(context.tr(dev.room), style: type.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('edit_device_title'),
                icon: const Icon(LucideIcons.pencil, size: 18),
                onPressed: edit,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              StatusBadge(
                label: mapped ? 'GPIO ${dev.pin}' : context.l10n.uiRelayUnknown,
                icon: LucideIcons.cpu,
                tone: mapped ? c.plug : c.warning,
              ),
              Text(dev.id, style: type.bodySmall!.tabular),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DestructiveButton(
              key: ValueKey('remove-${dev.id}'),
              label: context.tr('btn_delete'),
              icon: LucideIcons.trash2,
              expand: false,
              compact: true,
              tonal: true,
              onPressed: syncing ? null : () => _showDeleteConfirmDialog(index),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeConfig = ref.watch(homeConfigProvider).activeConfig;
    final bool isEspOnline = ref.watch(espOnlineStateProvider);
    final bool isSyncing = ref.watch(deviceMappingProvider);

    final bool isUnlinked =
        activeConfig.macAddress == 'unknown_mac' ||
        activeConfig.macAddress.isEmpty ||
        activeConfig.macAddress == 'unknown';

    final String statusText = isUnlinked
        ? context.tr('status_unlinked')
        : (isEspOnline ? context.tr('online') : context.tr('offline'));
    final hasUnsavedChanges = _changed(activeConfig.devices);
    final c = context.zenTokens;
    final l = context.l10n;
    final type = Theme.of(context).textTheme;
    void sort() {
      setState(() {
        _tempDevices.sort((a, b) {
          int roomCompare = context.tr(a.room).compareTo(context.tr(b.room));
          if (roomCompare != 0) return roomCompare;
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        });
      });
      showFloatingToast(
        context,
        context.tr('toast_success'),
        context.tr('sorted_devices_success'),
      );
    }

    void add() {
      final currentConfig = ref.read(homeConfigProvider).activeConfig;
      if (currentConfig.macAddress == 'unknown_mac' ||
          currentConfig.macAddress.isEmpty ||
          currentConfig.macAddress == 'unknown') {
        showFloatingToast(
          context,
          context.tr('error'),
          context.tr('err_link_esp_first'),
          isError: true,
        );
        return;
      }
      _showDeviceBottomSheet();
    }

    Future<void> refresh() async {
      if (isSyncing) return;
      if (hasUnsavedChanges && !await _confirmDiscard()) return;
      if (!mounted) return;
      await ref.read(homeConfigProvider).syncFromFirestore();
      if (!mounted) return;
      final activeConfig = ref.read(homeConfigProvider).activeConfig;
      if (mounted) {
        setState(() {
          _tempDevices = activeConfig.devices
              .map((e) => DeviceConfig.fromJson(e.toJson()))
              .toList();
        });
      }
    }

    return PopScope(
      canPop: !hasUnsavedChanges && !isSyncing,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || isSyncing) return;
        if (await _confirmDiscard() && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: c.canvas,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(8, 2, 12, 6),
                child: Row(
                  children: [
                    const BackButton(),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(l.admin_mapping_title, style: type.titleLarge),
                            if (hasUnsavedChanges)
                              StatusBadge(
                                label: l.uiDraft,
                                icon: LucideIcons.pencil,
                                tone: c.pending,
                              ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('sort_devices'),
                      onPressed: isSyncing ? null : sort,
                      icon: const Icon(LucideIcons.arrowDownAZ, size: 20),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: c.accentPrimary,
                  onRefresh: refresh,
                  child: CustomScrollView(
                    key: const PageStorageKey('relay-list'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  StatusBadge(
                                    label: isUnlinked
                                        ? 'Hub · $statusText'
                                        : 'MQTT · $statusText',
                                    dot: true,
                                    tone: isUnlinked
                                        ? c.warning
                                        : isEspOnline
                                        ? c.lan
                                        : c.offline,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              AdminWarningBanner(
                                title: l.uiWiringTitle,
                                message: l.uiWiringBody,
                              ),
                              if (isUnlinked) ...[
                                const SizedBox(height: 12),
                                OfflineBanner(
                                  unlinked: true,
                                  title: context.tr('status_unlinked'),
                                  message: context.tr('err_link_esp_first'),
                                  label: context.tr('btn_link_hub_now'),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => const WifiSetupScreen(),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              SectionHeader(
                                title: l.relay_device_title,
                                count: '${_tempDevices.length}',
                              ),
                              const SizedBox(height: 6),
                              if (_tempDevices.isEmpty)
                                EmptyState(
                                  title: l.device_empty_list,
                                  message: l.device_empty_desc,
                                  icon: LucideIcons.circuitBoard,
                                ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        sliver: SliverList.builder(
                          itemCount: _tempDevices.length,
                          itemBuilder: (context, index) =>
                              _device(context, index, isSyncing),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.dock,
                  border: Border(top: BorderSide(color: c.borderDock)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final create = OutlinedButton.icon(
                        key: const ValueKey('add-relay'),
                        onPressed: isSyncing ? null : add,
                        icon: const Icon(LucideIcons.plus, size: 18),
                        label: Text(
                          l.btn_add_device,
                          textAlign: TextAlign.center,
                        ),
                      );
                      final save = PrimaryButton(
                        key: const ValueKey('save-mapping'),
                        label: context.tr('btn_save'),
                        icon: LucideIcons.check,
                        isLoading: isSyncing,
                        onPressed: isSyncing ? null : _saveMapping,
                      );
                      if (box.maxWidth <
                          MediaQuery.textScalerOf(context).scale(281)) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [create, const SizedBox(height: 8), save],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(flex: 3, child: create),
                          const SizedBox(width: 12),
                          Expanded(flex: 2, child: save),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
