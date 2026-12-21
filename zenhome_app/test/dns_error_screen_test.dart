import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zenhome_app/core/theme/app_theme.dart';
import 'package:zenhome_app/core/widgets/dns_error_screen.dart';
import 'package:zenhome_app/features/auth/ui/login_screen.dart';
import 'package:zenhome_app/l10n/app_localizations.dart';

class _GoogleNetworkFailure extends GoogleSignInPlatform {
  @override
  Future<void> initWithParams(SignInInitParameters params) async {}
  @override
  Future<void> signOut() async {}
  @override
  Future<GoogleSignInUserData?> signIn() async =>
      throw PlatformException(code: 'network_error');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('zenhome/network_diagnostics');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Map<String, Object?> network;
  late List<String> lookups;
  late bool resolves;
  late int settings;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    network = {'hasNetwork': true, 'validated': true, 'privateDnsActive': true};
    lookups = [];
    settings = 0;
    resolves = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getNetworkStatus') return network;
      if (call.method == 'openNetworkSettings') settings++;
      return true;
    });
    DnsErrorScreen.lookup = (name) async {
      lookups.add(name);
      return resolves ? [InternetAddress.loopbackIPv4] : [];
    };
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    DnsErrorScreen.lookup = InternetAddress.lookup;
  });

  Widget app(Widget child) => ProviderScope(
    child: MaterialApp(
      locale: const Locale('vi'),
      theme: AppTheme.getLightTheme(AppThemePreset.emeraldZen),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    ),
  );

  testWidgets(
    'Google login diagnoses a failed lookup and retains the typed account',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1000);
      addTearDown(tester.view.reset);
      final previous = GoogleSignInPlatform.instance;
      GoogleSignInPlatform.instance = _GoogleNetworkFailure();
      addTearDown(() => GoogleSignInPlatform.instance = previous);
      await tester.pumpWidget(app(const LoginScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'owner@example.test',
      );
      await tester.ensureVisible(find.text('Google'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Google'));
      await tester.pumpAndSettle();
      expect(find.byType(DnsErrorScreen), findsOneWidget);
      expect(lookups, contains('accounts.google.com'));
      await tester.tap(find.text('Mở cài đặt mạng'));
      await tester.pumpAndSettle();
      expect(settings, 1);
      resolves = true;
      await tester.tap(find.text('Kiểm tra lại kết nối'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Đã tìm được địa chỉ máy chủ'),
        findsOneWidget,
      );
      await tester.tap(find.text('Quay lại'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'owner@example.test',
      );
    },
  );

  testWidgets(
    'DNS checks skip offline, SoftAP, IP URLs and unrelated authentication errors',
    (tester) async {
      await tester.pumpWidget(app(const Placeholder()));
      final context = tester.element(find.byType(Placeholder));
      final error = FirebaseAuthException(code: 'network-request-failed');
      for (final other in [
        FirebaseAuthException(code: 'wrong-password'),
        PlatformException(code: 'sign_in_canceled'),
        HttpException('503'),
      ]) {
        expect(await DnsErrorScreen.handle(context, other), isFalse);
      }
      expect(
        await DnsErrorScreen.handle(context, error, hosts: ['192.168.4.1']),
        isFalse,
      );
      network['hasNetwork'] = false;
      expect(await DnsErrorScreen.handle(context, error), isFalse);
      network = {'hasNetwork': true, 'isHubAp': true, 'validated': false};
      expect(await DnsErrorScreen.handle(context, error), isFalse);
      expect(lookups, isEmpty);
      network = {
        'hasNetwork': true,
        'privateDnsActive': true,
        'validated': true,
      };
      resolves = true;
      expect(await DnsErrorScreen.handle(context, error), isFalse);
      expect(find.byType(DnsErrorScreen), findsNothing);
    },
  );

  testWidgets('concurrent failures open one dismissible diagnostic', (
    tester,
  ) async {
    await tester.pumpWidget(app(const Placeholder()));
    final context = tester.element(find.byType(Placeholder));
    final first = DnsErrorScreen.handle(
      context,
      const SocketException('lookup'),
    );
    final second = DnsErrorScreen.handle(
      context,
      const SocketException('lookup'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DnsErrorScreen), findsOneWidget);
    expect(lookups.length, 1);
    await tester.tap(find.text('Quay lại'));
    await tester.pumpAndSettle();
    expect(await first, isTrue);
    expect(await second, isTrue);
  });
}
