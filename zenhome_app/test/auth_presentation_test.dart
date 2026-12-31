import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/widgets/zen_ui/zen_ui.dart';
import 'package:zenhome_app/features/auth/logic/profile_controller.dart';
import 'package:zenhome_app/features/auth/ui/change_password_screen.dart';
import 'package:zenhome_app/features/auth/ui/forgot_password_screen.dart';
import 'package:zenhome_app/features/auth/ui/google_confirm_screen.dart';
import 'package:zenhome_app/features/auth/ui/logged_devices_screen.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';
import 'package:zenhome_app/features/auth/ui/otp_verification_screen.dart';
import 'package:zenhome_app/features/auth/ui/pin_entry.dart';
import 'package:zenhome_app/features/auth/ui/profile_screen.dart';
import 'package:zenhome_app/features/auth/ui/register_screen.dart';
import 'package:zenhome_app/features/auth/ui/reset_password_screen.dart';
import 'package:zenhome_app/features/auth/ui/update_email_phone_screen.dart';

import 'support/home_lab.dart';

const _compact = Size(320, 640);
const _example = 'Sample12!';
const _number = '+84000000000';

Future<void> _tap(WidgetTester t, Finder f) async {
  await Scrollable.ensureVisible(t.element(f), alignment: .5);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

class _Profile extends ProfileController {
  _Profile(super.ref);
  int saves = 0;
  bool succeed = false;
  @override
  Future<void> fetchUserData() async {
    state = const ProfileState(
      username: 'demo_user',
      displayName: 'Nguyễn Minh',
      email: 'demo@example.com',
      phone: _number,
      birthday: '12/04/1996',
      isGoogleLinked: true,
      isPhoneLinked: true,
    );
  }

  @override
  Future<ProfileActionResult> saveProfileChanges({
    required String newName,
    required String newBirthday,
  }) async {
    saves++;
    return ProfileActionResult(
      success: succeed,
      errorMessage: succeed ? null : 'Offline',
    );
  }
}

void main() {
  prepareHomeTests();

  testWidgets(
    'login points to the missing password and preserves the identifier',
    (t) async {
      final lab = HomeLab();
      await lab.show(t, const LoginScreen(), size: _compact, scale: 1.5);
      final account = find.byType(TextField).first;
      await t.enterText(account, 'demo@example.com');
      t.view.viewInsets = const FakeViewPadding(bottom: 252);
      await t.pump();
      await _tap(t, find.byKey(const ValueKey('login-submit')));
      expect(t.widget<TextField>(account).controller!.text, 'demo@example.com');
      expect(
        t.widget<TextField>(find.byType(TextField).last).decoration!.errorText,
        isNotEmpty,
      );
      await lab.close(t);
    },
  );

  testWidgets(
    'registration checks fields and only previews a masked password',
    (t) async {
      final lab = HomeLab();
      await lab.show(
        t,
        const RegisterScreen(),
        size: const Size(360, 640),
        scale: 1.5,
      );
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(5));
      t.view.viewInsets = const FakeViewPadding(bottom: 250);
      for (final pair in [
        'demo_user',
        'Nguyễn Minh',
        'zenhome.example@gmail.com',
        'weak',
        'other',
      ].asMap().entries) {
        await t.enterText(fields.at(pair.key), pair.value);
      }
      await _tap(t, find.text('Tiếp tục'));
      expect(find.text('Mật khẩu nhập lại chưa khớp.'), findsOneWidget);
      await t.enterText(fields.at(4), 'weak');
      await _tap(t, find.text('Tiếp tục'));
      expect(find.textContaining('Mật khẩu cần ít nhất 8'), findsOneWidget);
      await t.enterText(fields.at(3), _example);
      await t.enterText(fields.at(4), _example);
      await _tap(t, find.text('Tiếp tục'));
      expect(find.byType(AppSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppSheet),
          matching: find.text(_example),
        ),
        findsNothing,
      );
      expect(find.text('••••••••'), findsOneWidget);
      await _tap(t, find.text('Sửa lại'));
      expect(t.widget<TextField>(fields.at(3)).controller!.text, _example);
      await lab.close(t);
    },
  );

  testWidgets(
    'invalid recovery identifier is rejected locally with large text',
    (t) async {
      final lab = HomeLab();
      await lab.show(t, const ForgotPasswordScreen(), size: _compact, scale: 2);
      await t.enterText(find.byType(TextField), 'not-a-number');
      await _tap(t, find.text('Tiếp tục'));
      expect(
        find.text('Nhập email hoặc số điện thoại hợp lệ.'),
        findsOneWidget,
      );
      await lab.close(t);
    },
  );

  testWidgets('the six digit field does not reset as the resend clock ticks', (
    t,
  ) async {
    final lab = HomeLab();
    await lab.show(
      t,
      const OtpVerificationScreen(
        verificationId: 'example',
        phoneNumber: _number,
      ),
      size: _compact,
      scale: 2,
    );
    t.view.viewInsets = const FakeViewPadding(bottom: 250);
    final initial = t.widget<PinEntry>(find.byType(PinEntry));
    initial.controller.text = '12345';
    await t.pump(const Duration(seconds: 2));
    expect(
      t.widget<PinEntry>(find.byType(PinEntry)).controller,
      same(initial.controller),
    );
    expect(
      t.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
    expect(
      t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Gửi lại'))
          .onPressed,
      isNull,
    );
    await t.pump(const Duration(minutes: 5));
    expect(find.textContaining('Mã đã hết hạn'), findsOneWidget);
    expect(
      t
          .widget<TextButton>(find.widgetWithText(TextButton, 'Gửi lại'))
          .onPressed,
      isNotNull,
    );
    await lab.close(t);
  });

  for (final page in <String, Widget>{
    'new phone': const UpdateEmailPhoneScreen(isPhone: true),
    'new email': const UpdateEmailPhoneScreen(isPhone: false),
    'change password': const ChangePasswordScreen(),
    'reset password': const ResetPasswordScreen(
      phoneNumber: _number,
      uid: 'demo',
    ),
    'phone registration': const RegisterScreen(initialTab: 1),
  }.entries) {
    testWidgets('${page.key} stays reachable over the keyboard at 200%', (
      t,
    ) async {
      final lab = HomeLab();
      await lab.show(t, page.value, size: _compact, scale: 2, dark: true);
      t.view.viewInsets = const FakeViewPadding(bottom: 268);
      await t.pump();
      await _tap(t, find.byType(PrimaryButton).last);
      expect(
        t.widget<TextField>(find.byType(TextField).first).decoration!.errorText,
        isNotEmpty,
      );
      await lab.close(t);
    });
  }

  testWidgets('Google confirmation returns the explicit decision', (t) async {
    final lab = HomeLab();
    await lab.show(t, const SizedBox(), size: _compact, scale: 2);
    final navigator = t.state<NavigatorState>(find.byType(Navigator));
    for (final choice in [false, true]) {
      final result = navigator.push<bool>(
        MaterialPageRoute(
          builder: (_) => const GoogleConfirmScreen(email: 'minh@example.com'),
        ),
      );
      await t.pumpAndSettle();
      await _tap(t, find.text(choice ? 'Tạo tài khoản' : 'Hủy'));
      expect(await result, choice);
    }
    await lab.close(t);
  });

  testWidgets(
    'profile masks contacts and preserves edits after a failed save on back',
    (t) async {
      final lab = HomeLab();
      await lab.show(t, const SizedBox(), size: _compact, scale: 1.6);
      late _Profile profile;
      final navigator = t.state<NavigatorState>(find.byType(Navigator));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ProviderScope(
            overrides: [
              profileControllerProvider.overrideWith(
                (ref) => profile = _Profile(ref),
              ),
            ],
            child: const ProfileScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('demo@example.com'), findsNothing);
      expect(find.text(_number), findsNothing);
      await _tap(t, find.byTooltip('Hiện thông tin nhạy cảm'));
      expect(find.text('demo@example.com'), findsOneWidget);
      expect(find.text(_number), findsOneWidget);
      await t.enterText(find.byType(TextField).first, 'Minh Anh');
      await t.pumpAndSettle();
      await navigator.maybePop();
      await t.pumpAndSettle();
      final save = find.descendant(
        of: find.byType(AppSheet),
        matching: find.text('Lưu'),
      );
      await _tap(t, save);
      expect(profile.saves, 1);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(
        t.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Minh Anh',
      );
      profile.succeed = true;
      await navigator.maybePop();
      await t.pumpAndSettle();
      await _tap(t, save);
      expect(profile.saves, 2);
      expect(find.byType(ProfileScreen), findsNothing);
      await lab.close(t);
    },
  );

  testWidgets('the last deletion step requires the exact account identifier', (
    t,
  ) async {
    final lab = HomeLab();
    await lab.show(
      t,
      const Align(
        alignment: Alignment.bottomCenter,
        child: AccountDeletionConfirmation(username: 'demo_user'),
      ),
      size: _compact,
      scale: 2,
    );
    final button = find.byKey(const ValueKey('account-delete-confirm'));
    for (final value in [
      '',
      'demo',
      'DEMO_USER',
      'demo_user_',
      ' demo_user ',
    ]) {
      await t.enterText(find.byType(TextField), value);
      await t.pump();
      expect(
        t.widget<DestructiveButton>(button).onPressed != null,
        value.trim() == 'demo_user',
      );
    }
    await lab.close(t);
  });

  testWidgets(
    'session actions respect device trust, ownership and the 30 day limit',
    (t) async {
      final lab = HomeLab();
      var revoked = 0;
      var requests = 0;
      Future<void> show({
        bool current = false,
        bool trusted = false,
        bool requested = false,
        int days = 1,
        bool active = true,
      }) async {
        await lab.show(
          t,
          SingleChildScrollView(
            child: SessionDeviceCard(
              data: {
                'deviceName': 'Máy mẫu',
                'os': 'Android',
                'isActive': active,
                'isTrusted': current && trusted,
                'lastAccess': Timestamp.fromDate(
                  DateTime.now().subtract(Duration(days: days)),
                ),
              },
              isCurrentDevice: current,
              isCurrentDeviceTrusted: trusted,
              requested: requested,
              onRevoke: () => revoked++,
              onRequestTrust: () => requests++,
            ),
          ),
          size: _compact,
          scale: 2,
        );
      }

      await show();
      expect(find.byType(DestructiveButton), findsNothing);
      await show(current: true);
      await _tap(t, find.byType(PrimaryButton));
      expect(requests, 1);
      await show(current: true, requested: true);
      expect(
        t.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
        isNull,
      );
      await show(current: true, trusted: true);
      expect(find.byType(DestructiveButton), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);
      await show(trusted: true, days: 31);
      expect(find.byType(DestructiveButton), findsNothing);
      await show(trusted: true, active: false);
      expect(find.byType(DestructiveButton), findsNothing);
      await show(trusted: true, days: 30);
      await _tap(t, find.byType(DestructiveButton));
      expect(revoked, 1);
      await lab.close(t);
    },
  );
}
