import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:zenhome_app/core/models/app_version_info.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/animations/zen_page_route.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/settings/ui/version_changelog_screen.dart';

class AppUpdateDialog extends StatefulWidget {
  final AppVersionInfo updateInfo;
  final String currentVersion;
  final int currentBuildNumber;

  const AppUpdateDialog({
    super.key,
    required this.updateInfo,
    required this.currentVersion,
    required this.currentBuildNumber,
  });

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _isDownloading = false;
  bool _isAlreadyComplete = false;
  bool _askingToCancel = false;
  String? _errorMessage;
  double _progress = 0;
  int _receivedBytes = 0;

  @override
  void initState() {
    super.initState();
    _isDownloading = AppUpdateService.isDownloadingNotifier.value;
    _progress = AppUpdateService.downloadProgressNotifier.value;
    _receivedBytes = AppUpdateService.downloadReceivedBytesNotifier.value;
    _errorMessage = AppUpdateService.downloadErrorNotifier.value;
    AppUpdateService.isDownloadingNotifier.addListener(_onState);
    AppUpdateService.installingNotifier.addListener(_onState);
    AppUpdateService.downloadErrorNotifier.addListener(_onError);
    _checkExistingProgress();
  }

  @override
  void dispose() {
    AppUpdateService.isDownloadingNotifier.removeListener(_onState);
    AppUpdateService.installingNotifier.removeListener(_onState);
    AppUpdateService.downloadErrorNotifier.removeListener(_onError);
    super.dispose();
  }

  void _onState() {
    if (!mounted) return;
    setState(() {
      _isDownloading = AppUpdateService.isDownloadingNotifier.value;
      _progress = AppUpdateService.downloadProgressNotifier.value;
      _receivedBytes = AppUpdateService.downloadReceivedBytesNotifier.value;
      if (!_isDownloading && _progress >= 1) _isAlreadyComplete = true;
    });
  }

  void _onError() {
    if (mounted)
      setState(
        () => _errorMessage = AppUpdateService.downloadErrorNotifier.value,
      );
  }

  Future<void> _checkExistingProgress() async {
    if (_isDownloading) return;
    final latestVer = widget.updateInfo.latestVersion;
    final expectedBytes = widget.updateInfo.fileSizeBytes;

    final isDone = await AppUpdateService.isApkAlreadyDownloaded(
      latestVer,
      expectedBytes,
    );
    if (isDone && mounted && !_isDownloading) {
      setState(() {
        _isAlreadyComplete = true;
        _progress = 1.0;
        _receivedBytes = expectedBytes ?? 0;
      });
      return;
    }

    final partialBytes = await AppUpdateService.getExistingPartialBytes(
      latestVer,
    );
    if (partialBytes > 0 && mounted && !_isDownloading) {
      setState(() {
        _receivedBytes = partialBytes;
        if (expectedBytes != null && expectedBytes > 0) {
          _progress = (partialBytes / expectedBytes).clamp(0.0, 1.0);
        }
      });
    }
  }

  Future<void> _confirmCancel() async {
    if (_askingToCancel) return;
    _askingToCancel = true;
    final l = context.l10n;
    try {
      final cancel = await AppSheet.show<bool>(
        context,
        (ctx) => AppSheet(
          icon: LucideIcons.circlePause,
          title: l.update_confirm_cancel_title,
          subtitle: l.update_confirm_cancel_desc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PrimaryButton(
                label: l.update_keep_downloading,
                icon: LucideIcons.download,
                onPressed: () => Navigator.pop(ctx, false),
              ),
              const SizedBox(height: 8),
              DestructiveButton(
                tonal: true,
                label: l.update_btn_cancel_download,
                onPressed: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      );
      if (cancel == true && mounted && _isDownloading)
        AppUpdateService.cancelDownload();
    } finally {
      _askingToCancel = false;
    }
  }

  Future<void> _openInBrowser() async {
    final info = widget.updateInfo;
    final direct = info.directApkUrl?.trim();
    await AppUpdateService.launchDownloadUrl(
      direct != null && direct.isNotEmpty ? direct : info.downloadUrl,
    );
  }

  Future<void> _showRetryDialog() async {
    final l = context.l10n;
    final liveBase = await AppUpdateService.getLiveServerBaseUrl();
    if (!mounted) return;
    final host = liveBase == null ? null : Uri.tryParse(liveBase)?.host;
    final retry = await AppSheet.show<bool>(
      context,
      (ctx) => AppSheet(
        title: l.update_download_failed_title,
        icon: LucideIcons.cloudOff,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.uiUpdateHelp),
            if (host != null && host.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                l.update_troubleshoot_step2(host),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: l.uiRetry,
              icon: LucideIcons.refreshCw,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(ctx, false),
              icon: const Icon(LucideIcons.externalLink, size: 18),
              label: Text(l.update_btn_browser, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
    if (!mounted || retry == null) return;
    if (retry) {
      await _startDownload();
    } else {
      await _openInBrowser();
    }
  }

  Future<void> _startDownload() async {
    final updateInfo = widget.updateInfo;
    final isVi = Localizations.localeOf(context).languageCode == 'vi';

    if (AppUpdateService.isDownloadingNotifier.value) return;

    setState(() {
      _errorMessage = null;
    });

    String targetUrl = updateInfo.downloadUrl;
    if (updateInfo.directApkUrl != null &&
        updateInfo.directApkUrl!.trim().isNotEmpty) {
      final direct = updateInfo.directApkUrl!.trim();
      if (direct.startsWith('http://') || direct.startsWith('https://')) {
        targetUrl = direct;
      } else if (targetUrl.isEmpty) {
        targetUrl = direct;
      }
    }

    final isApkFile =
        _isAlreadyComplete ||
        (Uri.tryParse(targetUrl)?.path.toLowerCase().endsWith('.apk') ?? false) ||
        targetUrl.contains('/downloads/');

    if (isApkFile) {
      final success = await AppUpdateService.startBackgroundDownload(
        url: targetUrl,
        version: updateInfo.latestVersion,
        expectedBuild: updateInfo.latestBuildNumber,
        isVi: isVi,
        expectedTotalBytes: updateInfo.fileSizeBytes,
        expectedHash: updateInfo.sha256,
        title: context.tr('downloading_in_background_title'),
        downloadingText: context.tr('downloading_update'),
        failedText: context.tr('download_error'),
      );

      if (!success && mounted && AppUpdateService.installError == null) {
        final err =
            AppUpdateService.downloadErrorNotifier.value ??
            context.tr('download_error');
        setState(() {
          _errorMessage = err;
        });
        await _showRetryDialog();
      }
    } else {
      final launched = await AppUpdateService.launchDownloadUrl(targetUrl);
      if (!mounted) return;
      if (!launched) {
        final err = isVi
            ? 'Không thể mở liên kết: $targetUrl'
            : 'Could not open update link: $targetUrl';
        setState(() {
          _errorMessage = err;
        });
        await _showRetryDialog();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.updateInfo;
    final required = info.isMustUpdate(widget.currentBuildNumber);
    final l = context.l10n;
    final vi = Localizations.localeOf(context).languageCode == 'vi';
    final title = (vi ? info.titleVi : info.titleEn).trim();
    final notes = (vi ? info.releaseNotesVi : info.releaseNotesEn).trim();
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final installing = AppUpdateService.installingNotifier.value;
    final target = _isAlreadyComplete
        ? (_errorMessage == null ? l.btn_update_now : l.uiRetry)
        : _receivedBytes > 0
        ? l.uiUpdateResume('${(_progress * 100).clamp(0, 100).toInt()}%')
        : _errorMessage != null
        ? l.uiRetry
        : l.btn_update_now;
    return PopScope(
      canPop: !required && !_isDownloading,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isDownloading && !installing) _confirmCancel();
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ZenSurface(
            tier: ZenSurfaceTier.frostedOverlay,
            padding: EdgeInsets.zero,
            radius: 24,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: StatusBadge(
                      label: required
                          ? l.update_dialog_critical_badge
                          : l.update_dialog_new_badge,
                      icon: required
                          ? LucideIcons.shieldAlert
                          : LucideIcons.download,
                      tone: required
                          ? c.warning
                          : ZenTone(c.accentOnSoft, c.accentSoft),
                      large: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      title.isEmpty ? 'ZenHome' : title,
                      style: type.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _BuildLabel(
                    label: l.current_version,
                    version: widget.currentVersion,
                    buildNumber: widget.currentBuildNumber,
                  ),
                  const SizedBox(height: 8),
                  _BuildLabel(
                    label: l.latest_version,
                    version: info.latestVersion,
                    buildNumber: info.latestBuildNumber,
                    latest: true,
                  ),
                  if (notes.isNotEmpty) ...[
                    const Divider(height: 28),
                    Text(l.whats_new_in_release, style: type.titleSmall),
                    const SizedBox(height: 6),
                    Text(
                      notes,
                      style: type.bodyMedium!.copyWith(color: c.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (installing) ...[
                    const LinearProgressIndicator(),
                    const SizedBox(height: 14),
                    Text(
                      vi ? 'Đang cài bản cập nhật ZenHome…' : 'Installing the ZenHome update…',
                      style: type.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      vi
                          ? 'Ứng dụng có thể tự đóng khi cập nhật xong. Nếu Android yêu cầu, hãy cấp quyền hoặc xác nhận trên màn hình hệ thống.'
                          : 'The app may close when updated. If Android asks, grant permission or confirm the update on the system screen.',
                      style: type.bodyMedium,
                    ),
                  ] else if (_isDownloading) ...[
                    _DownloadProgress(fallbackBytes: info.fileSizeBytes),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: l.btn_download_in_background,
                      icon: LucideIcons.arrowDown,
                      onPressed: () {
                        Navigator.of(context).pop();
                        showFloatingToast(
                          context,
                          context.tr('notification'),
                          context.tr('downloading_in_background_title'),
                          isError: false,
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    DestructiveButton(
                      tonal: true,
                      label: l.update_btn_cancel_download,
                      onPressed: _confirmCancel,
                    ),
                  ] else ...[
                    if (_errorMessage != null && AppUpdateService.installError != null) ...[
                      AdminWarningBanner(
                        danger: true,
                        title: vi ? 'Chưa cài bản cập nhật' : 'Update not installed',
                        message: _errorMessage!,
                      ),
                    ] else if (_errorMessage != null) ...[
                      AdminWarningBanner(
                        danger: true,
                        title: l.update_direct_failed,
                        message: l.uiUpdateHelp,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        icon: const Icon(LucideIcons.externalLink, size: 18),
                        onPressed: _openInBrowser,
                        label: Text(
                          l.update_btn_browser,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ] else if (_isAlreadyComplete)
                      Text(
                        l.uiUpdateReady,
                        style: type.bodyMedium!.copyWith(color: c.lan.ink),
                      ),
                    TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        ZenPageRoute(
                          builder: (_) =>
                              VersionChangelogScreen(updateInfo: info),
                        ),
                      ),
                      icon: const Icon(LucideIcons.history, size: 18),
                      label: Text(
                        l.version_changelog_title,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      key: const ValueKey('app-update-now'),
                      label: target,
                      icon: _isAlreadyComplete
                          ? LucideIcons.packageCheck
                          : LucideIcons.download,
                      onPressed: _startDownload,
                    ),
                    if (!required)
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(l.btn_later),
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

class _BuildLabel extends StatelessWidget {
  const _BuildLabel({
    required this.label,
    required this.version,
    required this.buildNumber,
    this.latest = false,
  });
  final String label, version;
  final int buildNumber;
  final bool latest;
  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final c = context.zenTokens;
    return Wrap(
      spacing: 10,
      runSpacing: 4,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label, style: type.bodySmall!.copyWith(color: c.textSecondary)),
        Text(
          'v$version (+$buildNumber)',
          style: type.titleSmall!.tabular.copyWith(
            color: latest ? c.accentPrimary : c.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Frequent transfer updates are scoped to this subtree, away from the changelog.
class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.fallbackBytes});
  final int? fallbackBytes;
  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    return RepaintBoundary(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          AppUpdateService.downloadProgressNotifier,
          AppUpdateService.downloadStatusNotifier,
          AppUpdateService.downloadSpeedNotifier,
          AppUpdateService.downloadReceivedBytesNotifier,
          AppUpdateService.downloadTotalBytesNotifier,
        ]),
        builder: (ctx, _) {
          final p = AppUpdateService.downloadProgressNotifier.value.clamp(
            0.0,
            1.0,
          );
          final received = AppUpdateService.downloadReceivedBytesNotifier.value;
          final total = AppUpdateService.downloadTotalBytesNotifier.value;
          final expected = total > 0 ? total : fallbackBytes ?? 0;
          final speed = AppUpdateService.downloadSpeedNotifier.value;
          final status = AppUpdateService.downloadStatusNotifier.value;
          String mb(int value) => (value / 1048576).toStringAsFixed(1);
          final percent = '${(p * 100).toInt()}%';
          final amount = expected > 0
              ? '${mb(received)} / ${mb(expected)} MB'
              : '${mb(received)} MB';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                status.isEmpty ? l.downloading_update : status,
                style: type.bodySmall,
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: p > 0 || MediaQuery.disableAnimationsOf(ctx) ? p : null,
                borderRadius: BorderRadius.circular(6),
                minHeight: 7,
                color: c.accentPrimary,
                backgroundColor: c.accentSoft,
                semanticsLabel: l.downloading_update,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (p > 0)
                    Text(
                      percent,
                      style: type.labelLarge!.tabular.copyWith(
                        color: c.accentPrimary,
                      ),
                    ),
                  Text(amount, style: type.bodySmall!.tabular),
                  if (speed.isNotEmpty && !status.contains(speed))
                    Text(speed, style: type.bodySmall!.tabular),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
