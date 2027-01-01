import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/localization_extension.dart';
import '../../../core/widgets/zen_ui/zen_ui.dart';

/// TabBarView handles adjacent swipes and animates straight to a distant tab.
class HomeTabScaffold extends StatelessWidget {
  const HomeTabScaffold({
    super.key,
    required this.pages,
    this.information,
    this.disabledBody,
  });

  final List<Widget> pages;
  final Widget? information;
  final Widget? disabledBody;
  static const transition = Duration(milliseconds: 240);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: pages.length,
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : transition,
      child: Scaffold(
        backgroundColor: context.zenTokens.canvas,
        body:
            disabledBody ??
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ?information,
                  Expanded(
                    child: TabBarView(
                      physics: const BouncingScrollPhysics(),
                      children: pages,
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      return RepaintBoundary(
                        key: const ValueKey('home_bottom_tabs'),
                        child: HomeNavigationDock(
                          controller: DefaultTabController.of(context),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
      ),
    );
  }
}

class HomeNavigationDock extends StatefulWidget {
  const HomeNavigationDock({super.key, required this.controller});

  final TabController controller;

  @override
  State<HomeNavigationDock> createState() => _HomeNavigationDockState();
}

class _HomeNavigationDockState extends State<HomeNavigationDock>
    with SingleTickerProviderStateMixin {
  final _dragPage = ValueNotifier<double?>(null);
  late final _releaseOffset = AnimationController.unbounded(vsync: this);
  late final _selected = ValueNotifier<int>(widget.controller.index);
  late Listenable _motion;

  double get _page => widget.controller.animation!.value;
  double _indicatorPage() => _dragPage.value ?? _page + _releaseOffset.value;

  void _bindController() {
    widget.controller.addListener(_syncIndex);
    _motion = Listenable.merge([
      widget.controller.animation!,
      _dragPage,
      _releaseOffset,
    ]);
    _syncIndex();
  }

  void _syncIndex() => _selected.value = widget.controller.index;

  @override
  void initState() {
    super.initState();
    _bindController();
  }

  @override
  void didUpdateWidget(HomeNavigationDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncIndex);
      _dragPage.value = null;
      _releaseOffset.value = 0;
      _bindController();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) && _releaseOffset.isAnimating) {
      _releaseOffset.value = 0;
    }
  }

  void _endDrag({required bool select}) {
    final preview = _dragPage.value;
    if (preview == null) return;
    // Keep the highlight exactly under the finger on the release frame. Its
    // offset fades to zero along the same curve as the page settles.
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    _releaseOffset.value = reducedMotion ? 0 : preview - _page;
    _dragPage.value = null;
    if (select) _select(preview.round());
    if (_releaseOffset.value != 0) {
      _releaseOffset.animateTo(
        0,
        duration: HomeTabScaffold.transition,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncIndex);
    _selected.dispose();
    _releaseOffset.dispose();
    _dragPage.dispose();
    super.dispose();
  }

  void _select(int index) {
    final controller = widget.controller;
    if (index == controller.index) return;
    HapticFeedback.selectionClick();
    controller.animateTo(
      index,
      curve: Curves.easeOutCubic,
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final accent = c.accentOnSoft;
    final muted = c.textSecondary;
    final tabs = [
      (LucideIcons.house, context.tr('tab_home')),
      (LucideIcons.layoutGrid, context.tr('tab_scene')),
      (LucideIcons.settings2, context.tr('tab_settings')),
    ];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ZenSurface(
            tier: ZenSurfaceTier.dockOpaque,
            padding: const EdgeInsets.all(4),
            radius: 24,
            child: LayoutBuilder(
              builder: (context, constraints) {
                void track(Offset position) {
                  final fraction = position.dx / constraints.maxWidth;
                  _dragPage.value =
                      ((rtl ? 1 - fraction : fraction) * tabs.length - 0.5)
                          .clamp(0, tabs.length - 1)
                          .toDouble();
                }

                return Listener(
                  onPointerCancel: (_) => _endDrag(select: false),
                  child: GestureDetector(
                    onHorizontalDragStart: (event) {
                      _releaseOffset.stop();
                      track(event.localPosition);
                    },
                    onHorizontalDragUpdate: (event) =>
                        track(event.localPosition),
                    onHorizontalDragCancel: () => _endDrag(select: false),
                    onHorizontalDragEnd: (_) => _endDrag(select: true),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Flow(
                              clipBehavior: Clip.none,
                              delegate: _DockIndicatorFlow(
                                motion: _motion,
                                position: _indicatorPage,
                                tabs: tabs.length,
                                rtl: rtl,
                              ),
                              children: [
                                DecoratedBox(
                                  key: const ValueKey('home-dock-indicator'),
                                  decoration: BoxDecoration(
                                    color: c.accentSoft,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ValueListenableBuilder<int>(
                          valueListenable: _selected,
                          builder: (context, selected, _) => Row(
                            children: [
                              for (var i = 0; i < tabs.length; i++)
                                Expanded(
                                  child: Semantics(
                                    selected: i == selected,
                                    button: true,
                                    child: InkWell(
                                      // The animated tab indicator is the tap feedback.
                                      splashFactory: NoSplash.splashFactory,
                                      borderRadius: BorderRadius.circular(20),
                                      onTap: () => _select(i),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: 48,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 3,
                                            vertical: 6,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                tabs[i].$1,
                                                size: 21,
                                                color: i == selected
                                                    ? accent
                                                    : muted,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                tabs[i].$2,
                                                textAlign: TextAlign.center,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium!
                                                    .copyWith(
                                                      fontSize: 12,
                                                      height: 1.2,
                                                      fontWeight: i == selected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      color: i == selected
                                                          ? accent
                                                          : muted,
                                                    ),
                                              ),
                                            ],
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
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Move the selected tab highlight at paint time without rebuilding the dock.
class _DockIndicatorFlow extends FlowDelegate {
  _DockIndicatorFlow({
    required this.motion,
    required this.position,
    required this.tabs,
    required this.rtl,
  }) : super(repaint: motion);

  final Listenable motion;
  final double Function() position;
  final int tabs;
  final bool rtl;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: constraints.maxWidth / tabs,
        height: constraints.maxHeight,
      );

  @override
  void paintChildren(FlowPaintingContext context) {
    final page = position().clamp(0.0, tabs - 1.0);
    final slot = rtl ? tabs - 1 - page : page;
    context.paintChild(
      0,
      transform: Matrix4.translationValues(
        slot * context.size.width / tabs,
        0,
        0,
      ),
    );
  }

  @override
  bool shouldRelayout(_DockIndicatorFlow old) => tabs != old.tabs;

  @override
  bool shouldRepaint(_DockIndicatorFlow old) =>
      motion != old.motion ||
      position != old.position ||
      rtl != old.rtl ||
      tabs != old.tabs;
}
