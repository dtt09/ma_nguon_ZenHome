import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_scroll_edges.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_glass_panel.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_glass_preference.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_surface.dart';

const _probeKey = ValueKey('edge-probe');
const _ink = Color(0xFF080808);

Future<List<int>> _sample(WidgetTester t, Axis axis) async {
  final box = t.renderObject<RenderRepaintBoundary>(find.byKey(_probeKey));
  final values = await t.runAsync(() async {
    final frame = await box.toImage();
    final bytes = (await frame.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final data = [
      for (final offset in [0, 4, 12, 32, 60, 87, 107, 115, 119])
        bytes.getUint8(
          4 *
              (axis == Axis.vertical
                  ? offset * frame.width + 60
                  : 60 * frame.width + offset),
        ),
    ];
    frame.dispose();
    return data;
  });
  return values!;
}

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  bool contrast = false,
}) async {
  await t.pumpWidget(
    MaterialApp(
      scrollBehavior: const ZenScrollBehavior(),
      theme: AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(highContrast: contrast),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: RepaintBoundary(
            key: _probeKey,
            child: SizedBox.square(dimension: 120, child: child),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  for (final axis in Axis.values) {
    for (final reverse in [false, true]) {
      testWidgets('paint only hidden $axis edges, reverse=$reverse', (t) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        var builds = 0;
        var taps = 0;
        await _pump(
          t,
          SingleChildScrollView(
            controller: controller,
            scrollDirection: axis,
            reverse: reverse,
            child: Builder(
              builder: (_) {
                builds++;
                return GestureDetector(
                  onTap: () => taps++,
                  child: const ColoredBox(
                    color: _ink,
                    child: SizedBox.square(dimension: 500),
                  ),
                );
              },
            ),
          ),
        );
        expect(find.byType(ZenScrollEdges), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byType(ShaderMask), findsNothing);
        final firstBuilds = builds;
        final start = await _sample(t, axis);
        final uncovered = reverse ? start.last : start.first;
        final blurred = reverse ? start.first : start.last;
        expect(uncovered, 8);
        expect(blurred, greaterThan(210));
        controller.jumpTo(8);
        await t.pumpAndSettle();
        final partial = await _sample(t, axis);
        expect(
          reverse ? partial.last : partial.first,
          inExclusiveRange(8, blurred),
        );
        controller.jumpTo(180);
        await t.pumpAndSettle();
        final middle = await _sample(t, axis);
        expect(middle.first, greaterThan(middle[1]));
        expect(middle[1], greaterThan(middle[2]));
        expect(middle[2], greaterThan(middle[3]));
        expect(middle[3], 8);
        expect(middle[4], 8);
        expect(middle[5], 8);
        expect(middle.last, greaterThan(middle[7]));
        final origin = t.getTopLeft(find.byKey(_probeKey));
        await t.tapAt(
          origin +
              (axis == Axis.vertical
                  ? const Offset(40, 3)
                  : const Offset(3, 40)),
        );
        expect(taps, 1);
        controller.jumpTo(controller.position.maxScrollExtent);
        await t.pumpAndSettle();
        final end = await _sample(t, axis);
        expect(reverse ? end.first : end.last, 8);
        expect(reverse ? end.last : end.first, greaterThan(210));
        expect(builds, firstBuilds);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'short content is unshaded and resizing clears obsolete shadows',
    (t) async {
      final large = ValueNotifier<bool>(true);
      addTearDown(large.dispose);
      await _pump(
        t,
        SingleChildScrollView(
          child: ValueListenableBuilder<bool>(
            valueListenable: large,
            builder: (_, big, _) => ColoredBox(
              color: _ink,
              child: SizedBox(height: big ? 300 : 120, width: 120),
            ),
          ),
        ),
      );
      expect((await _sample(t, Axis.vertical)).last, greaterThan(210));
      large.value = false;
      await t.pumpAndSettle();
      expect(await _sample(t, Axis.vertical), everyElement(8));
    },
  );

  testWidgets(
    'page swipes, editable text and high contrast bypass edge effects',
    (t) async {
      await _pump(t, PageView(children: const [Text('1'), Text('2')]));
      expect(find.byType(ZenScrollEdges), findsNothing);
      await _pump(t, const TextField());
      expect(find.byType(ZenScrollEdges), findsNothing);
      await _pump(
        t,
        ListView(children: const [SizedBox(height: 420)]),
        contrast: true,
      );
      expect(find.byType(ZenScrollEdges), findsNothing);
    },
  );

  testWidgets('the fade follows the surface nearest the moving content', (
    t,
  ) async {
    const list = SingleChildScrollView(
      child: ColoredBox(color: _ink, child: SizedBox(width: 120, height: 400)),
    );
    // The renderer samples the outermost pixel at 0.5 dp from the edge.
    // The first part of the 24 dp fade has a linear slope of 1 / 24.
    int outerRed(Color surface) =>
        (Color.lerp(surface, _ink, .5 / 24)!.toARGB32() >> 16) & 255;
    const menu = Color(0xffc8b6a0);
    await _pump(
      t,
      const Material(type: MaterialType.card, color: menu, child: list),
    );
    Color fade() => t.widget<ZenScrollEdges>(find.byType(ZenScrollEdges)).color;
    expect(fade(), menu);
    expect((await _sample(t, Axis.vertical)).last, closeTo(outerRed(menu), 1));
    const panel = Color(0xff344758);
    const card = Color(0xff496176);
    Widget sheet(Widget child) => ZenGlassPanel(
      color: panel,
      rim: panel,
      corners: BorderRadius.zero,
      child: child,
    );
    await _pump(t, sheet(list));
    expect(fade(), panel);
    await _pump(
      t,
      sheet(
        const ZenSurface(padding: EdgeInsets.zero, color: card, child: list),
      ),
    );
    expect(fade(), card);
    expect((await _sample(t, Axis.vertical)).last, closeTo(outerRed(card), 1));
  });

  testWidgets(
    'an overflowing glass sheet fades to the real backdrop and keeps its scroll',
    (t) async {
      final controller = ScrollController();
      final glass = ZenGlassPreference.shared;
      final original = glass.value;
      addTearDown(() {
        glass.value = original;
        controller.dispose();
      });
      glass.value = true;
      const tint = Color(0xff907080);
      const solid = Color(0xfff0e0d0);
      Widget content(double height) => ColoredBox(
        color: tint,
        child: ZenScrollEdges(
          axis: Axis.vertical,
          overGlass: true,
          color: solid,
          child: ScrollConfiguration(
            behavior: const MaterialScrollBehavior(),
            child: SingleChildScrollView(
              controller: controller,
              child: ColoredBox(
                color: _ink,
                child: SizedBox(width: 120, height: height),
              ),
            ),
          ),
        ),
      );
      await _pump(t, content(420));
      final start = await _sample(t, Axis.vertical);
      expect(start.first, 8);
      expect(start.last, closeTo(141, 2));
      controller.jumpTo(83);
      await t.pumpAndSettle();
      final both = await _sample(t, Axis.vertical);
      expect(both.first, closeTo(141, 2));
      expect(both[4], 8);
      final position = controller.position;
      glass.value = false;
      await t.pumpAndSettle();
      expect(controller.position, same(position));
      expect(controller.offset, 83);
      expect((await _sample(t, Axis.vertical)).first, closeTo(235, 2));
      glass.value = true;
      await _pump(t, content(120));
      expect(await _sample(t, Axis.vertical), everyElement(8));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('horizontal strip cannot turn on the parent vertical fade', (
    t,
  ) async {
    final strip = ScrollController();
    addTearDown(strip.dispose);
    await _pump(
      t,
      SingleChildScrollView(
        child: SingleChildScrollView(
          controller: strip,
          scrollDirection: Axis.horizontal,
          child: const ColoredBox(
            color: _ink,
            child: SizedBox(width: 420, height: 120),
          ),
        ),
      ),
    );
    expect(find.byType(ZenScrollEdges), findsNWidgets(2));
    strip.jumpTo(98);
    await t.pumpAndSettle();
    expect(await _sample(t, Axis.vertical), everyElement(8));
    final middle = await _sample(t, Axis.horizontal);
    expect(middle.first, greaterThan(210));
    expect(middle.last, greaterThan(210));
  });
}
