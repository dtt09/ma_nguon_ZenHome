import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/widgets/zen_liquid_glass.dart';

/// Provider theo dõi trạng thái kết nối Internet thực tế (true: có mạng, false: mất mạng)
final connectivityProvider =
    StateNotifierProvider<ConnectivityNotifier, bool>((ref) {
  return ConnectivityNotifier();
});

class ConnectivityNotifier extends StateNotifier<bool> {
  Timer? _timer;
  bool _isChecking = false;

  ConnectivityNotifier() : super(true) {
    // Kiểm tra ngay khi khởi tạo
    checkConnectivity();
    // Định kỳ kiểm tra kết nối mạng mỗi 4 giây
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      checkConnectivity();
    });
  }

  Future<bool> checkConnectivity() async {
    if (_isChecking) return state;
    _isChecking = true;

    bool hasInternet = false;
    try {
      // 1. Thử kết nối TCP Socket tới Cloudflare DNS (1.1.1.1:53) hoặc Google DNS (8.8.8.8:53)
      final socket = await Socket.connect(
        '1.1.1.1',
        53,
        timeout: const Duration(milliseconds: 2000),
      ).catchError(
        (_) => Socket.connect(
          '8.8.8.8',
          53,
          timeout: const Duration(milliseconds: 2000),
        ),
      );
      socket.destroy();
      hasInternet = true;
    } catch (_) {
      try {
        // Dự phòng: DNS Lookup
        final result = await InternetAddress.lookup('google.com')
            .timeout(const Duration(milliseconds: 2000));
        if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
          hasInternet = true;
        }
      } catch (_) {
        hasInternet = false;
      }
    } finally {
      _isChecking = false;
    }

    if (mounted && state != hasInternet) {
      state = hasInternet;
    }
    return hasInternet;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Widget bọc toàn bộ ứng dụng (MaterialApp.builder)
/// Tự động hiển thị thanh thông báo Kính Lỏng trạng thái mạng mượt mà
class ConnectivityBannerWrapper extends ConsumerStatefulWidget {
  final Widget child;
  const ConnectivityBannerWrapper({super.key, required this.child});

  @override
  ConsumerState<ConnectivityBannerWrapper> createState() =>
      _ConnectivityBannerWrapperState();
}

class _ConnectivityBannerWrapperState
    extends ConsumerState<ConnectivityBannerWrapper> {
  bool _showRestoredBanner = false;
  Timer? _restoredTimer;
  bool _wasOffline = false;

  @override
  void dispose() {
    _restoredTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(connectivityProvider);
    final zen = context.zenColors;

    // Khi vừa khôi phục kết nối từ trạng thái offline -> hiện banner xanh trong 2.5s
    if (isOnline && _wasOffline) {
      _wasOffline = false;
      _showRestoredBanner = true;
      _restoredTimer?.cancel();
      _restoredTimer = Timer(const Duration(milliseconds: 2500), () {
        if (mounted) setState(() => _showRestoredBanner = false);
      });
    } else if (!isOnline) {
      _wasOffline = true;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (!isOnline || _showRestoredBanner)
          Positioned(
            left: 12,
            right: 12,
            bottom: 4,
            child: IgnorePointer(
              child: SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Semantics(
                    liveRegion: true,
                    child: Material(
                      type: MaterialType.transparency,
                      child: ZenGlassPill.lightweight(
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOnline ? LucideIcons.wifi : LucideIcons.wifiOff,
                              size: 15,
                              color: isOnline ? zen.success : zen.warning,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                context.tr(isOnline ? 'internet_restored_banner' : 'no_internet_title'),
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Màn hình Offline toàn diện với Nền Cực Quang & Thẻ Kính Lỏng
class NoInternetScreen extends ConsumerStatefulWidget {
  final VoidCallback? onRetry;
  final VoidCallback? onContinueOffline;

  const NoInternetScreen({
    super.key,
    this.onRetry,
    this.onContinueOffline,
  });

  @override
  ConsumerState<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends ConsumerState<NoInternetScreen> {
  bool _isChecking = false;

  void _handleRetry() async {
    setState(() => _isChecking = true);
    final hasNet =
        await ref.read(connectivityProvider.notifier).checkConnectivity();
    if (mounted) {
      setState(() => _isChecking = false);
    }
    if (hasNet) {
      widget.onRetry?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final zen = context.zenColors;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final mutedColor =
        isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    return ZenGlassScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26.0),
            child: ZenGlassCard(
              borderRadius: 30,
              blurSigma: 22,
              isActive: true,
              glowColor: zen.warning,
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          zen.warning.withOpacity(0.24),
                          zen.warning.withOpacity(0.06),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: zen.warning.withOpacity(0.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: zen.warning.withOpacity(0.24),
                          blurRadius: 26,
                        ),
                      ],
                    ),
                    child: Icon(
                      LucideIcons.wifiOff,
                      color: zen.warning,
                      size: 42,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    context.tr('no_internet_title'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr('no_internet_desc'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: mutedColor,
                      height: 1.48,
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ZenGlassButton(
                      label: context.tr('btn_retry'),
                      icon: LucideIcons.refreshCw,
                      isLoading: _isChecking,
                      onPressed: _isChecking ? null : _handleRetry,
                    ),
                  ),
                  if (widget.onContinueOffline != null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ZenGlassButton(
                        label: context.tr('btn_continue_offline'),
                        isPrimary: false,
                        onPressed: widget.onContinueOffline,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
