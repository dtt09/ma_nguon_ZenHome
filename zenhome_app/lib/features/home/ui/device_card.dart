import 'dart:async';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

/// Builds only visible rows, letting the tallest device name set each row's height.
class SliverDeviceGrid extends StatelessWidget {
  const SliverDeviceGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height <= 420;
    final minWidth =
        (short ? 120 : 56) + 6 * MediaQuery.textScalerOf(context).scale(16);
    final gap = MediaQuery.sizeOf(context).height <= 800 ? 10.0 : 12.0;
    int? previousColumns;
    Widget? rows;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns =
            ((constraints.crossAxisExtent + gap) ~/ (minWidth + gap)).clamp(
              1,
              4,
            );
        // Scrolling also changes sliver constraints. Reuse the delegate until
        // layout columns or the device inputs change.
        if (columns == previousColumns) return rows!;
        previousColumns = columns;
        final rowCount = (itemCount + columns - 1) ~/ columns;
        return rows = SliverList.builder(
          itemCount: rowCount,
          itemBuilder: (context, row) => Padding(
            padding: EdgeInsets.only(bottom: row + 1 < rowCount ? gap : 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) SizedBox(width: gap),
                  Expanded(
                    child: row * columns + column < itemCount
                        ? itemBuilder(context, row * columns + column)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Maps legacy saved icon keys and the current editor keys to the same symbols.
IconData deviceIcon(String key) => switch (key.toLowerCase()) {
  'light' ||
  'lightbulb' ||
  'lightbulb_rounded' ||
  'lamp' ||
  'led' => LucideIcons.lightbulb,
  'lamp_ceiling' || 'ceiling' => LucideIcons.lampCeiling,
  'fan' || 'mode_fan_off' || 'toys' => LucideIcons.fan,
  'ac' || 'wind' || 'air_conditioner' || 'ac_unit' => LucideIcons.wind,
  'bedtime_rounded' || 'bedtime' || 'moon' || 'night' => LucideIcons.moon,
  'water_drop' ||
  'pump' ||
  'water' ||
  'heater' ||
  'droplet' => LucideIcons.droplet,
  'socket' || 'plug' || 'electrical_services' || 'power' => LucideIcons.plug,
  'tv' || 'television' => LucideIcons.tv,
  'speaker' || 'music' => LucideIcons.speaker,
  'curtain' || 'blinds' => LucideIcons.blinds,
  'door' || 'gate' => LucideIcons.doorOpen,
  _ => LucideIcons.boxes,
};

ZenTone deviceTone(ZenTokens c, IconData icon) {
  if ([
    LucideIcons.lightbulb,
    LucideIcons.flashlight,
    LucideIcons.lampCeiling,
  ].contains(icon)) {
    return c.light;
  }
  if ([
    LucideIcons.moon,
    LucideIcons.moonStar,
    LucideIcons.bed,
  ].contains(icon)) {
    return c.sleep;
  }
  if ([LucideIcons.fan, LucideIcons.wind].contains(icon)) return c.fan;
  if ([
    LucideIcons.droplet,
    LucideIcons.waves,
    LucideIcons.bath,
  ].contains(icon)) {
    return c.water;
  }
  if ([
    LucideIcons.tv,
    LucideIcons.speaker,
    LucideIcons.music2,
    LucideIcons.gamepad2,
  ].contains(icon)) {
    return c.entertainment;
  }
  return c.plug;
}

enum DeviceVisualState { on, off, unknown, pending, locked, restricted }

class DeviceCard extends StatelessWidget {
  final String deviceName;
  final String roomName;
  final IconData icon;
  final bool isOn;
  final bool isCooldown;
  final bool isRestricted;
  final bool showRoomName;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool stateKnown, offline;
  final DateTime? lockedUntil;
  const DeviceCard({
    super.key,
    required this.deviceName,
    required this.roomName,
    required this.icon,
    required this.isOn,
    this.isCooldown = false,
    this.isRestricted = false,
    this.showRoomName = true,
    required this.onTap,
    this.onLongPress,
    this.stateKnown = true,
    this.offline = false,
    this.lockedUntil,
  });

  DeviceVisualState get visualState {
    if (lockedUntil != null) return DeviceVisualState.locked;
    if (isRestricted) return DeviceVisualState.restricted;
    if (isCooldown) return DeviceVisualState.pending;
    if (!stateKnown) return DeviceVisualState.unknown;
    return isOn ? DeviceVisualState.on : DeviceVisualState.off;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final text = Theme.of(context).textTheme;
    // Keep the whole card tappable at every viewport height.
    final height = MediaQuery.sizeOf(context).height;
    final short = height <= 620;
    final dense = height <= 800;
    final regular = height <= 880;
    final state = visualState;
    final locked = state == DeviceVisualState.locked;
    final pending = state == DeviceVisualState.pending;
    final active =
        !offline &&
        (state == DeviceVisualState.on || (pending && isOn && stateKnown));
    final idle = ZenTone(c.textMuted, c.subtle);
    final tone = locked
        ? c.danger
        : active
        ? deviceTone(c, icon)
        : idle;
    final statusTone = isRestricted && !locked ? c.warning : tone;
    final label = switch (state) {
      DeviceVisualState.on => context.l10n.scene_action_turn_on,
      DeviceVisualState.off => context.l10n.scene_action_turn_off,
      DeviceVisualState.unknown => context.l10n.uiUnknown,
      DeviceVisualState.pending => context.tr('msg_processing'),
      DeviceVisualState.locked => context.l10n.uiSafetyLock,
      DeviceVisualState.restricted => context.l10n.uiReadOnly,
    };
    final last =
        offline &&
        (state == DeviceVisualState.on || state == DeviceVisualState.off);
    final caption = last ? context.l10n.uiLastKnown(label) : label;
    final background = locked
        ? c.danger.fill
        : active
        ? c.cardActive
        : offline || isRestricted
        ? Color.lerp(c.card, c.canvas, .44)!
        : c.card;
    final rim = locked
        ? c.danger.ink.withValues(alpha: .50)
        : pending || !stateKnown
        ? c.borderStrong
        : active
        ? tone.ink.withValues(alpha: .35)
        : c.borderSubtle;
    final control = switch (state) {
      DeviceVisualState.locked => LockCountdown(until: lockedUntil!),
      DeviceVisualState.restricted => StatusBadgeIcon(
        icon: LucideIcons.lockKeyhole,
        tone: c.warning,
      ),
      DeviceVisualState.unknown => StatusBadgeIcon(
        icon: LucideIcons.circleHelp,
        tone: idle,
      ),
      DeviceVisualState.pending => SizedBox.square(
        dimension: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          value: MediaQuery.disableAnimationsOf(context) ? .75 : null,
          color: c.accentPrimary,
          backgroundColor: c.sunken,
        ),
      ),
      _ => _SwitchMark(on: isOn, ink: tone.ink, offline: offline),
    };
    final marker = Container(
      width: short ? 32 : 40,
      height: short ? 32 : 40,
      decoration: BoxDecoration(
        color: locked ? c.danger.ink.withValues(alpha: .13) : tone.fill,
        borderRadius: BorderRadius.circular(short ? 11 : 14),
      ),
      child: Icon(
        locked ? LucideIcons.triangleAlert : icon,
        color: tone.ink,
        size: short ? 18 : 21,
      ),
    );
    final labelBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showRoomName) ...[
          Text(
            roomName,
            style: text.bodySmall!.copyWith(fontSize: 11, color: c.textMuted),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
        ],
        Text(
          deviceName,
          style: text.titleSmall!.copyWith(
            fontWeight: FontWeight.w600,
            color: isRestricted || offline ? c.textSecondary : c.textPrimary,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: dense ? 3 : 5),
        Row(
          children: [
            if (locked)
              Icon(LucideIcons.shieldAlert, color: statusTone.ink, size: 14)
            else
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusTone.ink,
                ),
              ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                caption,
                style: text.labelMedium!.copyWith(
                  color: statusTone.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
    Widget stacked() => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            marker,
            const SizedBox(width: 5),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: control,
              ),
            ),
          ],
        ),
        SizedBox(
          height: short
              ? 4
              : dense
              ? 7
              : regular
              ? 9
              : 15,
        ),
        labelBlock,
      ],
    );
    // A short viewport can fit a single compact control row above
    // the dock. Keep text scalable and bound even a long lock countdown.
    Widget inline(BoxConstraints box) {
      final textWidth = 6 * MediaQuery.textScalerOf(context).scale(16);
      if (box.maxWidth < 92 + textWidth) return stacked();
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            marker,
            const SizedBox(width: 8),
            Expanded(child: labelBlock),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: box.maxWidth - 48 - textWidth,
              ),
              child: control,
            ),
          ],
        ),
      );
    }

    return Semantics(
      container: true,
      button: true,
      enabled: !pending,
      toggled: stateKnown && !locked && !isRestricted && !offline ? isOn : null,
      child: ZenSurface(
        color: background,
        borderColor: rim,
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 12 : 14,
          vertical: short
              ? 7
              : dense
              ? 10
              : regular
              ? 11
              : 14,
        ),
        onTap: pending ? null : onTap,
        onLongPress: pending || locked || isRestricted || !stateKnown || offline
            ? null
            : onLongPress,
        child: short
            ? LayoutBuilder(builder: (_, box) => inline(box))
            : stacked(),
      ),
    );
  }
}

class _SwitchMark extends StatelessWidget {
  const _SwitchMark({
    required this.on,
    required this.ink,
    required this.offline,
  });
  final bool on, offline;
  final Color ink;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final track = on ? ink : c.sunken;
    final thumb = on
        ? Colors.white
        : Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF8492A5)
        : const Color(0xFF7C8986);
    return AnimatedContainer(
      key: const ValueKey('device-switch'),
      width: 44,
      height: 25,
      padding: const EdgeInsets.all(3),
      duration: ZenMotion.of(context),
      curve: Curves.easeOutCubic,
      alignment: on
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: track,
        border: Border.all(color: on ? track : c.borderStrong),
      ),
      child: DecoratedBox(
        key: const ValueKey('device-thumb'),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: offline && on ? c.card : thumb,
        ),
        child: const SizedBox.square(dimension: 17),
      ),
    );
  }
}

class StatusBadgeIcon extends StatelessWidget {
  const StatusBadgeIcon({super.key, required this.icon, required this.tone});
  final IconData icon;
  final ZenTone tone;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(color: tone.fill, shape: BoxShape.circle),
    child: Icon(icon, color: tone.ink, size: 18),
  );
}

/// Repaints the countdown only. Expiration is owned by the existing
/// anomaly timer, so a delayed frame cannot independently unlock a relay.
class LockCountdown extends StatefulWidget {
  const LockCountdown({super.key, required this.until});
  final DateTime until;
  @override
  State<LockCountdown> createState() => _LockCountdownState();
}

class _LockCountdownState extends State<LockCountdown> {
  Timer? _ticker;
  int get remaining =>
      (widget.until.difference(DateTime.now()).inMilliseconds / 1000)
          .ceil()
          .clamp(0, 30);
  void _listen() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (remaining <= 0) timer.cancel();
      if (mounted) setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(LockCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.until != widget.until) _listen();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final danger = context.zenTokens.danger;
    return RepaintBoundary(
      child: StatusBadge(
        label: context.l10n.anomaly_locked_pill('$remaining'),
        tone: ZenTone(
          danger.ink,
          Color.alphaBlend(danger.ink.withValues(alpha: .09), danger.fill),
        ),
      ),
    );
  }
}

class DeviceIntentDialog extends StatelessWidget {
  const DeviceIntentDialog({super.key, required this.name});
  final String name;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    Widget choice(bool target) => OutlinedButton.icon(
      onPressed: () => Navigator.pop(context, target),
      icon: Icon(target ? LucideIcons.power : LucideIcons.powerOff, size: 18),
      label: Text(context.tr(target ? 'action_turn_on' : 'action_turn_off')),
    );
    final explanation = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusBadge(
            label: l.uiUnknown,
            icon: LucideIcons.circleHelp,
            tone: c.offline,
            large: true,
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(l.uiIntentTitle(name), style: type.titleLarge),
        ),
        const SizedBox(height: 8),
        Text(
          l.uiIntentBody,
          style: type.bodyMedium!.copyWith(color: c.textSecondary),
        ),
      ],
    );
    final scaler = MediaQuery.textScalerOf(context);
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < scaler.scale(225)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  choice(false),
                  const SizedBox(height: 8),
                  choice(true),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: choice(false)),
                const SizedBox(width: 10),
                Expanded(child: choice(true)),
              ],
            );
          },
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('btn_cancel')),
        ),
      ],
    );
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: ZenSurface(
          tier: ZenSurfaceTier.frostedOverlay,
          padding: EdgeInsets.zero,
          radius: 24,
          child: LayoutBuilder(
            builder: (context, box) {
              // Keep every decision in reach. Very short windows need one
              // scrollable column instead of a footer taller than the window.
              const padding = EdgeInsets.fromLTRB(20, 20, 20, 10);
              if (box.maxHeight < 246 + scaler.scale(52) ||
                  box.maxWidth < 238 ||
                  scaler.scale(16) > 36) {
                return SingleChildScrollView(
                  padding: padding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      explanation,
                      const SizedBox(height: 20),
                      actions,
                    ],
                  ),
                );
              }
              return Padding(
                padding: padding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Flexible(child: SingleChildScrollView(child: explanation)),
                    const SizedBox(height: 18),
                    actions,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
