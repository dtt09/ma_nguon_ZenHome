import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/models/app_version_info.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/core/widgets/app_update_dialog.dart';
import 'support/home_lab.dart';

AppUpdateDialog _panel({bool force = false, int minimum = 1}) =>
    AppUpdateDialog(
      updateInfo: AppVersionInfo(
        latestVersion: '1.9.3',
        latestBuildNumber: 218,
        minVersion: '1.0.0',
        minBuildNumber: minimum,
        titleVi: 'Cập nhật ZenHome',
        titleEn: 'Update ZenHome',
        releaseNotesVi:
            'Cải thiện tốc độ mở bảng điều khiển và hiển thị trạng thái.',
        releaseNotesEn: 'Improved controls.',
        downloadUrl: '',
        fileSizeBytes: 10485760,
        isForceUpdate: force,
      ),
      currentVersion: '1.9.2',
      currentBuildNumber: 217,
    );

void _reset() {
  AppUpdateService.isDownloadingNotifier.value = false;
  AppUpdateService.downloadProgressNotifier.value = 0;
  AppUpdateService.downloadStatusNotifier.value = '';
  AppUpdateService.downloadSpeedNotifier.value = '';
  AppUpdateService.downloadReceivedBytesNotifier.value = 0;
  AppUpdateService.downloadTotalBytesNotifier.value = 0;
  AppUpdateService.downloadErrorNotifier.value = null;
}

void main() {
  prepareHomeTests();
  setUp(_reset);
  tearDown(_reset);
  for (final mode in ['optional', 'forced', 'minimum']) {
    testWidgets('$mode update at 200% uses the service update policy', (
      t,
    ) async {
      final lab = HomeLab();
      await lab.show(
        t,
        _panel(force: mode == 'forced', minimum: mode == 'minimum' ? 218 : 1),
        size: const Size(320, 640),
        scale: 2,
        dark: mode == 'minimum',
      );
      final required = mode != 'optional';
      expect(find.text('Để sau'), required ? findsNothing : findsOneWidget);
      expect(
        find.text(required ? 'Cần cập nhật' : 'Có bản cập nhật'),
        findsOneWidget,
      );
      expect(find.text('v1.9.2 (+217)'), findsOneWidget);
      expect(find.text('v1.9.3 (+218)'), findsOneWidget);
      final pop = t.widget<PopScope>(
        find.descendant(
          of: find.byType(AppUpdateDialog),
          matching: find.byWidgetPredicate((widget) => widget is PopScope),
        ),
      );
      expect(pop.canPop, !required);
      await t.ensureVisible(find.byKey(const ValueKey('app-update-now')));
      await t.pumpAndSettle();
      await lab.close(t);
    });
  }

  testWidgets('download only rebuilds the meter and asks before cancellation', (
    t,
  ) async {
    final lab = HomeLab();
    AppUpdateService.isDownloadingNotifier.value = true;
    AppUpdateService.downloadProgressNotifier.value = .42;
    AppUpdateService.downloadReceivedBytesNotifier.value = 4404019;
    await lab.show(t, _panel(), size: const Size(320, 640), scale: 2);
    final title = find.text('Cập nhật ZenHome');
    final original = t.widget<Text>(title);
    expect(find.text('42%'), findsOneWidget);
    expect(find.text('4.2 / 10.0 MB'), findsOneWidget);
    AppUpdateService.downloadProgressNotifier.value = .75;
    AppUpdateService.downloadSpeedNotifier.value = '1.3 MB/s';
    await t.pump();
    expect(t.widget<Text>(title), same(original));
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('1.3 MB/s'), findsOneWidget);
    await t.ensureVisible(find.text('Hủy tải'));
    await t.pumpAndSettle();
    await t.tap(find.text('Hủy tải'));
    await t.pumpAndSettle();
    expect(find.text('Dừng tải bản cập nhật?'), findsOneWidget);
    await t.ensureVisible(find.text('Tiếp tục tải'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tiếp tục tải'));
    await t.pumpAndSettle();
    expect(AppUpdateService.isDownloadingNotifier.value, isTrue);
    expect(find.text('Dừng tải bản cập nhật?'), findsNothing);
    await lab.close(t);
  });

  testWidgets('download errors offer a retry without exposing raw details', (
    t,
  ) async {
    final lab = HomeLab();
    await lab.show(t, _panel(), dark: true);
    AppUpdateService.downloadErrorNotifier.value =
        'SocketException private.test';
    await t.pumpAndSettle();
    expect(find.textContaining('private.test'), findsNothing);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Mở trong trình duyệt'), findsOneWidget);
    await lab.close(t);
  });
}
