import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:zenhome_app/core/models/app_version_info.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/utils/localization_extension.dart';
import 'package:zenhome_app/core/utils/toast_helper.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

class VersionChangelogScreen extends StatefulWidget {
  final AppVersionInfo? updateInfo;

  const VersionChangelogScreen({super.key, this.updateInfo});

  @override
  State<VersionChangelogScreen> createState() => _VersionChangelogScreenState();
}

class _VersionChangelogScreenState extends State<VersionChangelogScreen> {
  PackageInfo? _packageInfo;
  AppVersionInfo? _liveUpdateInfo;
  bool _isLoading = false;
  bool _isCheckingServer = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _liveUpdateInfo = widget.updateInfo;
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final pkg = await AppUpdateService.getPackageInfo();
      _packageInfo = pkg;
      _liveUpdateInfo ??= await AppUpdateService.fetchLatestVersionInfo();
    } catch (e) {
      _failed = true;
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _checkServerLatest() async {
    if (_isCheckingServer) return;
    setState(() => _isCheckingServer = true);
    try {
      final pkg = _packageInfo ?? await AppUpdateService.getPackageInfo();
      final latest = await AppUpdateService.fetchLatestVersionInfo();
      if (!mounted) return;
      final currentBuild = int.tryParse(pkg.buildNumber);
      if (latest == null || currentBuild == null) {
        setState(() => _failed = true);
        return;
      }
      setState(() {
        _packageInfo = pkg;
        _liveUpdateInfo = latest;
        _failed = false;
      });
      showFloatingToast(
        context,
        context.tr('notification'),
        latest.hasUpdate(currentBuild)
            ? context.l10n.uiVersionCheckResult
            : context.tr('you_are_up_to_date'),
      );
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _isCheckingServer = false);
    }
  }

  String _resolveEspFirmwareLabel(BuildContext context) {
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final mqttRepo = container.read(mqttRepositoryProvider);
      final fwVer = mqttRepo.currentFirmwareVersion;
      final fwBuild = mqttRepo.currentFirmwareBuild;
      if (fwVer != null && fwVer.isNotEmpty) {
        return fwBuild != null && fwBuild > 0
            ? 'v$fwVer (Build $fwBuild)'
            : 'v$fwVer';
      }
      return context.l10n.uiNoFirmware;
    } catch (_) {
      return context.l10n.uiNoFirmware;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.zenTokens;
    final type = Theme.of(context).textTheme;
    final l = context.l10n;
    final pkg = _packageInfo;
    final info = _liveUpdateInfo;
    final build = int.tryParse(pkg?.buildNumber ?? '');
    final available = info != null && build != null && info.hasUpdate(build);
    final verified = info != null && build != null && !_failed;
    final notes =
        (Localizations.localeOf(context).languageCode == 'vi'
                ? info?.releaseNotesVi
                : info?.releaseNotesEn)
            ?.trim() ??
        '';
    final published = DateTime.tryParse(info?.publishedAt ?? '');
    final history = [
      ('1.8.21', '209', '24/11/2026', l.uiRelease209),
      ('1.8.20', '208', '07/11/2026', l.uiRelease208),
      ('1.8.19', '207', '07/11/2026', l.uiRelease207),
      ('1.8.18', '206', '07/11/2026', l.uiRelease206),
      ('1.8.17', '205', '06/11/2026', l.uiRelease205),
      ('1.8.1', '186', '25/10/2026', l.uiRelease186),
      ('1.8.0', '185', '24/10/2026', l.uiRelease185),
      ('1.7.14', '184', '24/10/2026', l.uiRelease184),
      ('1.7.13', '183', '24/10/2026', l.uiRelease183),
      ('1.7.10', '180', '23/10/2026', l.uiRelease180),
      ('1.7.0', '170', '15/10/2026', l.uiRelease170),
    ];
    Widget heading(String label) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: SectionHeader(title: label),
    );
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 2,
        children: [
          Text(label, style: type.bodySmall),
          Text(value, style: type.titleSmall!.tabular),
        ],
      ),
    );
    Widget check() => PrimaryButton(
      label: l.check_for_updates,
      icon: LucideIcons.refreshCw,
      isLoading: _isCheckingServer,
      onPressed: _checkServerLatest,
    );
    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BackButton(),
            ),
            Semantics(
              header: true,
              child: Text(l.version_changelog_title, style: type.headlineSmall),
            ),
            const SizedBox(height: 18),
            if (_isLoading)
              SkeletonLoader(label: l.uiVersionWaiting)
            else ...[
              ZenSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l.uiInstalledVersion, style: type.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      pkg == null
                          ? l.uiVersionMissing
                          : 'ZenHome v${pkg.version}',
                      style: type.titleLarge!.tabular,
                    ),
                    if (build != null)
                      Text(
                        l.uiBuildValue('$build'),
                        style: type.bodySmall!.tabular,
                      ),
                    const SizedBox(height: 12),
                    if (verified)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: StatusBadge(
                          tone: available ? c.cloud : c.lan,
                          icon: available
                              ? LucideIcons.download
                              : LucideIcons.circleCheck,
                          label: available
                              ? '${l.update_available_badge} · v${info.latestVersion}'
                              : l.latest_version_badge,
                        ),
                      )
                    else
                      Text(
                        l.uiVersionUnavailable,
                        style: type.bodySmall!.copyWith(color: c.warning.ink),
                      ),
                    const SizedBox(height: 16),
                    if (available) ...[
                      PrimaryButton(
                        label: l.btn_update_now,
                        icon: LucideIcons.download,
                        onPressed: () => AppUpdateService.checkAndPromptUpdate(
                          context,
                          isManualCheck: true,
                        ),
                      ),
                      TextButton(
                        onPressed: _isCheckingServer
                            ? null
                            : _checkServerLatest,
                        child: Text(l.btn_check_again),
                      ),
                    ] else
                      check(),
                  ],
                ),
              ),
              if (info != null) ...[
                heading('${l.whats_new_in_version} · v${info.latestVersion}'),
                ZenSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (published != null)
                        Text(
                          MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(published.toLocal()),
                          style: type.bodySmall!.tabular,
                        ),
                      Text(
                        notes.isEmpty ? l.uiNoReleaseNotes : notes,
                        style: type.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
              heading(l.uiTechnicalName),
              ZenSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pkg != null) row(l.package_name_label, pkg.packageName),
                    if (build != null) row(l.build_number_label, '$build'),
                    row(l.target_platform_label, switch (Theme.of(
                      context,
                    ).platform) {
                      TargetPlatform.android => 'Android',
                      TargetPlatform.iOS => 'iOS',
                      TargetPlatform.macOS => 'macOS',
                      TargetPlatform.windows => 'Windows',
                      TargetPlatform.linux => 'Linux',
                      TargetPlatform.fuchsia => 'Fuchsia',
                    }),
                    row(l.uiHubVersion, _resolveEspFirmwareLabel(context)),
                  ],
                ),
              ),
              heading(l.uiReleaseArchive),
              for (final item in history)
                ZenSurface(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            'v${item.$1} · ${l.uiBuildValue(item.$2)}',
                            style: type.titleSmall!.tabular,
                          ),
                          Text(item.$3, style: type.bodySmall!.tabular),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(item.$4, style: type.bodyMedium),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
