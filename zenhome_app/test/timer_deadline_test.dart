import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/features/home/ui/timer_section.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

void main() {
  Map<String, dynamic> record(Object? ms, [String state = 'active']) => {
    'status': state,
    'targetTime': ms,
  };

  test('A deadline changes presentation without claiming a hardware ACK', () {
    final row = record(1000);
    expect(visibleHistoryStatus(row, 999), 'active');
    expect(visibleHistoryStatus(row, 1000), 'due');
    expect(visibleHistoryStatus(row, 1001), 'due');
    expect(row['status'], 'active');
  });

  test('Canceled and confirmed entries keep their saved status', () {
    for (final state in ['canceled', 'completed']) {
      expect(visibleHistoryStatus(record(1000, state), 2000), state);
    }
  });

  test('Unknown and malformed records cannot generate a confirmation', () {
    for (final value in [null, 0, -1, 'invalid', double.nan]) {
      expect(visibleHistoryStatus(record(value), 1000), 'active');
    }
    expect(visibleHistoryStatus({}, 1000), 'unknown');
  });

  for (final lang in ['vi', 'en']) {
    testWidgets('Expired timer shows due and blocks cancellation ($lang)', (
      tester,
    ) async {
      int canceled = 0;
      Widget frame(int ms) => MaterialApp(
        theme: AppTheme.lightTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TimerTile(
            target: ms,
            state: 'active',
            name: 'Đèn',
            description: 'Tắt',
            createdAt: '12:00',
            shared: false,
            author: '',
            onCancel: () => canceled++,
          ),
        ),
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      final due = find.text(lang == 'vi' ? 'Đã đến hạn' : 'Time reached');
      await tester.pumpWidget(frame(now + 30000));
      await tester.pumpAndSettle();
      expect(due, findsNothing);
      expect(find.byType(OutlinedButton), findsOneWidget);
      await tester.pumpWidget(frame(now - 1000));
      await tester.pumpAndSettle();
      expect(due, findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(canceled, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  }
}
