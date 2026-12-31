import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';

void main() {
  for (final mode in Brightness.values) {
    for (final size in [1.0, 1.6, 2.0]) {
      testWidgets('common surfaces at 320dp ${mode.name} text ×$size', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 640);
        addTearDown(tester.view.reset);
        final gate = Completer<void>();
        var calls = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: mode == Brightness.light
                ? AppTheme.lightTheme
                : AppTheme.darkTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PrimaryButton(
                        label: 'Lưu thay đổi',
                        onPressed: () {
                          calls++;
                          return gate.future;
                        },
                      ),
                      DestructiveButton(
                        label: 'Xóa thiết bị',
                        onPressed: () {},
                      ),
                      OutlinedButton(
                        onPressed: () => AppSheet.show<void>(
                          context,
                          (_) => const AppSheet(
                            title: 'Quản lý thành viên',
                            child: Text('Nội dung bảng'),
                          ),
                        ),
                        child: const Text('Mở'),
                      ),
                      SectionHeader(
                        title: 'Thiết bị trong phòng',
                        count: '14',
                        action: TextButton(
                          onPressed: () {},
                          child: const Text('Xem tất cả'),
                        ),
                      ),
                      StatusBadge(
                        label: 'Đang kết nối',
                        tone: context.zenTokens.pending,
                        dot: true,
                      ),
                      ConnectionStatusPill(
                        kind: ConnectionKind.ble,
                        label: 'Bluetooth',
                        onTap: () {},
                      ),
                      OfflineBanner(
                        title: 'Đang ngoại tuyến',
                        message: 'Bạn vẫn có thể xem cấu hình đã lưu.',
                        label: 'Kiểm tra kết nối',
                        onPressed: () {},
                      ),
                      const AdminWarningBanner(
                        title: 'Quản trị viên',
                        message: 'Kiểm tra lại trước khi lưu.',
                      ),
                      const EmptyState(
                        title: 'Chưa có thành viên',
                        message: 'Mời thành viên đầu tiên.',
                      ),
                      ErrorState(
                        title: 'Không thể tải dữ liệu',
                        retryLabel: 'Thử lại',
                        onRetry: () {},
                      ),
                      const SkeletonLoader(label: 'Đang tải'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Lưu thay đổi'));
        await tester.tap(find.text('Lưu thay đổi'));
        await tester.pump();
        expect(calls, 1);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        gate.complete();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mở'));
        await tester.pumpAndSettle();
        expect(find.text('Nội dung bảng'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
