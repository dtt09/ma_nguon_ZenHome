import 'dart:collection';
import 'dart:convert';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:zenhome_app/main.dart' as app;

/// Separate entry point. The shipping app never imports this file.
/// Only frame durations and an ordinal are logged, never input or app state.
void main() {
  if (!kProfileMode) throw StateError('Run this target in profile mode.');
  WidgetsFlutterBinding.ensureInitialized();
  _GestureProbe().attach();
  app.main();
}

class _GestureProbe {
  final _frames = Queue<FrameTiming>();
  final _binding = WidgetsBinding.instance;
  int _sequence = 0;
  int? _pointer;
  int? _start;
  int? _pending;

  int get _frame => _binding.platformDispatcher.frameData.frameNumber;

  void attach() {
    _binding.addTimingsCallback((batch) {
      _frames.addAll(batch);
      while (_frames.length > 600) {
        _frames.removeFirst();
      }
    });
    _binding.pointerRouter.addGlobalRoute(_handlePointer);
  }

  void _handlePointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      _pointer = event.pointer;
      _start = _frame;
      _pending = ++_sequence;
    } else if (event.pointer == _pointer) {
      if (event is PointerCancelEvent) {
        _pointer = _pending = null;
      } else if (event is PointerUpEvent) {
        _pointer = null;
        _finish(_pending!, _start!);
      }
    }
  }

  Future<void> _finish(int sequence, int start) async {
    // A second touch within the tail makes this an ambiguous gesture.
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (_pending != sequence) return;
    final end = _frame;
    final hz = _binding.platformDispatcher.views.first.display.refreshRate;
    // Profile builds deliver engine timings in batches, often after 1 s.
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final sample = _frames
        .where((f) => f.frameNumber > start && f.frameNumber <= end)
        .toList();
    final origin = sample.isEmpty
        ? 0
        : sample.first.timestampInMicroseconds(FramePhase.vsyncStart);
    final values = [
      for (final f in sample)
        [
          f.timestampInMicroseconds(FramePhase.vsyncStart) - origin,
          f.buildDuration.inMicroseconds,
          f.rasterDuration.inMicroseconds,
          f.vsyncOverhead.inMicroseconds,
        ],
    ];
    // Keep lines comfortably below Android's logcat payload limit.
    for (var i = 0; i < values.length || i == 0; i += 32) {
      final data = {
        'id': sequence,
        'hz': hz,
        'offset': i,
        'count': values.length,
        'frames': values.skip(i).take(32).toList(),
      };
      debugPrintSynchronously('ZH_UI_V1 ${jsonEncode(data)}');
    }
  }
}
