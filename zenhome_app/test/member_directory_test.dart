import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/features/settings/logic/member_directory.dart';
import 'package:zenhome_app/features/settings/ui/member_screen.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

class _TestConfig extends HomeConfigNotifier {
  @override
  final activeConfig = SmartConfig(
    userId: 'home',
    macAddress: 'test-hub',
    devices: [],
  );
}

Widget _app(Stream<MemberDirectory> Function() load, {double scale = 1}) {
  return ProviderScope(
    overrides: [
      homeConfigProvider.overrideWith((_) => _TestConfig()),
      memberDirectoryProvider.overrideWith((_, selected) {
        expect(selected, (id: 'home', owner: true));
        return load();
      }),
    ],
    child: MaterialApp(
      locale: const Locale('vi'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
      home: const MemberScreen(),
    ),
  );
}

void main() {
  testWidgets(
    'Roster read failure can be retried and reaches the empty state',
    (tester) async {
      final pending = StreamController<MemberDirectory>();
      addTearDown(pending.close);
      var attempts = 0;
      await tester.pumpWidget(
        _app(
          () => ++attempts == 1
              ? pending.stream
              : Stream.value(const MemberDirectory('owner', true, [], {})),
        ),
      );
      expect(find.byType(SkeletonLoader), findsOneWidget);
      pending.addError(TimeoutException('roster timed out'));
      await tester.pump();
      await tester.pump();
      expect(find.byType(SkeletonLoader), findsNothing);
      await tester.tap(find.text('Thử lại ngay'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Chưa có thành viên nào.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(attempts, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Owner sees invitations and member controls at 320 dp and large type',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          () => Stream.value(
            const MemberDirectory(
              'owner',
              true,
              ['inviting-home'],
              {
                'sentInvitations': ['invited-account'],
                'sharedWith': ['linked-member'],
              },
            ),
          ),
          scale: 2,
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'inviting-home',
        'invited-account',
        'linked-member',
      ]) {
        await tester.scrollUntilVisible(
          find.text(label),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(label), findsOneWidget);
      }
    },
  );

  testWidgets(
    'Shared member sees their invitations and has no owner controls',
    (tester) async {
      await tester.pumpWidget(
        _app(
          () => Stream.value(
            const MemberDirectory('member', false, ['inviting-home'], {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('inviting-home'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
