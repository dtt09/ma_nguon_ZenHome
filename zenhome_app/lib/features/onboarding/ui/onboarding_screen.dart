import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/core/widgets/animations/zen_page_route.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool _leaving = false;
  void _onSkip() async {
    if (_leaving) return;
    _leaving = true;
    HapticFeedback.selectionClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isFirstRun', false);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        ZenPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  void _onNext() async {
    HapticFeedback.lightImpact();
    if (_currentPage == 2) {
      _onSkip();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(_currentPage + 1);
    } else {
      _pageController.nextPage(
        duration: ZenMotion.normal,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final pages = [
      (l.onboarding_title_1, l.onboarding_desc_1),
      (l.onboarding_title_2, l.onboarding_desc_2),
      (l.onboarding_title_3, l.onboarding_desc_3),
    ];
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 12, 0),
                  child: Row(
                    children: [
                      const ZenBrandMark(size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text('ZenHome', style: type.titleLarge),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(onPressed: _onSkip, child: Text(l.btn_skip)),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemCount: pages.length,
                    itemBuilder: (context, index) => LayoutBuilder(
                      builder: (ctx, box) => SingleChildScrollView(
                        key: PageStorageKey('intro-$index'),
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 20),
                              _Example(page: index),
                              const SizedBox(height: 32),
                              Semantics(
                                header: true,
                                child: Text(
                                  pages[index].$1,
                                  style: type.headlineMedium,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                pages[index].$2,
                                style: type.bodyLarge!.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    children: [
                      Semantics(
                        label: l.uiPagePosition('${_currentPage + 1}', '3'),
                        liveRegion: true,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (int i = 0; i < pages.length; i++)
                              AnimatedContainer(
                                duration: ZenMotion.of(context),
                                width: i == _currentPage ? 22 : 7,
                                height: 7,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: i == _currentPage
                                      ? c.accentPrimary
                                      : c.borderStrong,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: _currentPage == 2
                            ? l.btn_get_started
                            : l.btn_next,
                        icon: _currentPage == 2
                            ? LucideIcons.check
                            : LucideIcons.arrowRight,
                        onPressed: _onNext,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// These non-interactive examples explain one feature per page.
class _Example extends StatelessWidget {
  const _Example({required this.page});
  final int page;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final (title, icon, subtitle) = switch (page) {
      0 => (l.room_1, LucideIcons.house, l.uiIntroDevices),
      1 => (l.tab_automation, LucideIcons.clock3, l.uiIntroRoutine),
      _ => (l.notification, LucideIcons.bell, l.uiIntroRecent),
    };
    final entries = switch (page) {
      0 => [
        (LucideIcons.lightbulb, l.uiLightIcon, l.uiEnable, c.light),
        (LucideIcons.fan, l.uiFanIcon, l.uiDisable, c.offline),
      ],
      1 => [
        (LucideIcons.sunrise, l.uiIntroMorning, '06:30', c.light),
        (LucideIcons.moon, l.scene_sleep, '22:00', c.sleep),
      ],
      _ => [
        (LucideIcons.shieldCheck, l.uiIntroAccess, '18:45', c.lan),
        (LucideIcons.router, l.uiIntroConnected, '17:30', c.cloud),
      ],
    };
    return ExcludeSemantics(
      child: ZenSurface(
        color: c.accentSoft,
        borderColor: c.accentBorder,
        radius: 24,
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Icon(icon, color: c.accentOnSoft, size: 25),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: type.titleMedium!.copyWith(
                            color: c.accentOnSoft,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: type.bodySmall!.copyWith(
                            color: c.accentOnSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ZenSurface(
              borderColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: Column(
                children: [
                  for (int i = 0; i < entries.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: entries[i].$4.fill,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(
                                entries[i].$1,
                                color: entries[i].$4.ink,
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(entries[i].$2, style: type.titleSmall),
                                if (page == 0)
                                  StatusBadge(
                                    label: entries[i].$3,
                                    tone: entries[i].$4,
                                    dot: true,
                                  )
                                else
                                  Text(
                                    entries[i].$3,
                                    style: type.bodyMedium!.tabular.copyWith(
                                      color: c.textSecondary,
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
          ],
        ),
      ),
    );
  }
}
