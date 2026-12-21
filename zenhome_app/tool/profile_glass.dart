// Run on a physical phone with: flutter run --profile -t tool/profile_glass.dart
// Scrolls production device cards with local data and prints engine frame timings.
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';
import 'package:zenhome_app/features/home/ui/device_card.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

void main() => runApp(
  MaterialApp(
    theme: AppTheme.darkTheme,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('vi'),
    home: const _ProfileGrid(),
  ),
);

class _ProfileGrid extends StatefulWidget {
  const _ProfileGrid();
  @override
  State<_ProfileGrid> createState() => _ProfileGridState();
}

class _ProfileGridState extends State<_ProfileGrid> {
  final _scroll = ScrollController();
  final _frames = <FrameTiming>[];
  String? _result;
  bool _collecting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  Future<void> _measure() async {
    // Warm up glyphs, materials and scrolling before collecting timings.
    await _scroll.animateTo(
      700,
      duration: const Duration(seconds: 1),
      curve: Curves.linear,
    );
    if (!mounted) return;
    _scroll.jumpTo(0);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final scheduler = SchedulerBinding.instance;
    final warmupFrame = scheduler.platformDispatcher.frameData.frameNumber;
    scheduler.addTimingsCallback(_frames.addAll);
    _collecting = true;
    for (final target in [1900.0, 0.0, 1900.0, 0.0]) {
      if (!mounted) return;
      await _scroll.animateTo(
        target,
        duration: const Duration(seconds: 2),
        curve: Curves.linear,
      );
    }
    final lastScrollFrame = scheduler.platformDispatcher.frameData.frameNumber;
    // Web may flush the tail of the batch on the next rendered frame.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    await scheduler.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    scheduler.removeTimingsCallback(_frames.addAll);
    _frames.removeWhere(
      (frame) =>
          frame.frameNumber <= warmupFrame ||
          frame.frameNumber > lastScrollFrame,
    );
    _collecting = false;
    final result = _summarize(View.of(context).display.refreshRate);
    debugPrint(result);
    setState(() => _result = result);
  }

  String _summarize(double displayHz) {
    if (_frames.length < 2) return 'Glass profile: insufficient engine frames';
    _frames.sort(
      (a, b) => a
          .timestampInMicroseconds(FramePhase.vsyncStart)
          .compareTo(b.timestampInMicroseconds(FramePhase.vsyncStart)),
    );
    final build = _frames.map((f) => f.buildDuration.inMicroseconds).toList()
      ..sort();
    final raster = _frames.map((f) => f.rasterDuration.inMicroseconds).toList()
      ..sort();
    final p95 = (_frames.length * 0.95).ceil() - 1;
    // Frame spacing distinguishes a 60 Hz cadence from fast build/raster
    // times. A single missed refresh is visible even on a fast GPU.
    final intervals = <int>[
      for (int i = 1; i < _frames.length; i++)
        _frames[i].timestampInMicroseconds(FramePhase.vsyncStart) -
            _frames[i - 1].timestampInMicroseconds(FramePhase.vsyncStart),
    ]..sort();
    final p50Interval = intervals[(intervals.length - 1) ~/ 2] / 1000;
    final p95Interval = intervals[(intervals.length * 0.95).ceil() - 1] / 1000;
    final span =
        _frames.last.timestampInMicroseconds(FramePhase.vsyncStart) -
        _frames.first.timestampInMicroseconds(FramePhase.vsyncStart);
    final slow = _frames
        .where(
          (f) =>
              math.max(
                f.buildDuration.inMicroseconds,
                f.rasterDuration.inMicroseconds,
              ) >
              1000000 / 120,
        )
        .length;
    final fps = span > 0 ? 1000000 * (_frames.length - 1) / span : 0.0;
    return 'Display reports ${displayHz.toStringAsFixed(1)} Hz; '
        '${_frames.length} frames, ${fps.toStringAsFixed(1)} frames/s; '
        'frame interval p50/p95 ${p50Interval.toStringAsFixed(2)}/${p95Interval.toStringAsFixed(2)} ms; '
        'p95 build ${(build[p95] / 1000).toStringAsFixed(2)} ms, '
        'p95 raster ${(raster[p95] / 1000).toStringAsFixed(2)} ms; '
        '$slow frames over 8.33 ms on either stage';
  }

  @override
  void dispose() {
    if (_collecting) {
      SchedulerBinding.instance.removeTimingsCallback(_frames.addAll);
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        const ZenAmbientMeshBackground(),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.all(20),
                    sliver: SliverDeviceGrid(
                      itemCount: 80,
                      itemBuilder: (context, index) => DeviceCard(
                        deviceName: 'Đèn đọc sách ${index + 1}',
                        roomName: 'Phòng khách',
                        icon: LucideIcons.lightbulb,
                        isOn: index.isEven,
                        onTap: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_result != null)
          Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_result!),
              ),
            ),
          ),
      ],
    ),
  );
}
