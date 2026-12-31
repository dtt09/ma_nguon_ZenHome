import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../../../core/widgets/animations/zen_page_route.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/home/ui/main_layout.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/onboarding/ui/onboarding_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    // Tự động đồng bộ dữ liệu mới nhất từ Firestore ngay khi mở app
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final activeConfig = ref.read(homeConfigProvider).activeConfig;
      if (activeConfig.userId != 'guest' && activeConfig.userId.isNotEmpty) {
        ref.read(homeConfigProvider).syncFromFirestore().catchError((e) {
          debugPrint("Lỗi sync ngầm khi mở app: $e");
          return false;
        });
      }
    });

    _navTimer = Timer(const Duration(milliseconds: 1300), () async {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      bool isFirstRun = prefs.getBool('isFirstRun') ?? true;

      Widget nextScreen;
      if (isFirstRun) {
        nextScreen = const OnboardingScreen();
      } else {
        final activeConfig = ref.read(homeConfigProvider).activeConfig;
        nextScreen =
            (activeConfig.userId == 'guest' || activeConfig.userId.isEmpty)
            ? const LoginScreen()
            : const MainLayout();
      }

      if (mounted) {
        Navigator.of(
          context,
        ).pushReplacement(ZenPageRoute(builder: (context) => nextScreen));
      }
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ZenBrandMark(size: 86),
                const SizedBox(height: 18),
                Text(
                  'ZenHome',
                  textAlign: TextAlign.center,
                  style: type.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'STEM 2026',
                  style: type.labelMedium?.copyWith(
                    letterSpacing: 1.3,
                    color: c.textSecondary,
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
