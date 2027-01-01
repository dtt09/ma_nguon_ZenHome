import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('zenhome/self_update');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final digest = 'ab' * 32;
  const path = '/cache/zenhome_update_1.9.2.apk';
  final calls = <MethodCall>[];
  String? response;

  setUp(() {
    calls.clear();
    response = 'success';
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return response;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<String> install() => AppUpdateService.installApkFile(
    path,
    expectedBuild: 230,
    expectedHash: digest,
  );

  test(
    'a single request pins the expected package build and SHA-256',
    () async {
      expect(await install(), 'success');
      expect(calls.single.method, 'installSelfUpdate');
      expect(calls.single.arguments, {
        'path': path,
        'build': 230,
        'sha256': digest,
      });
    },
  );

  test('malformed hashes or builds never reach the installer', () async {
    for (final hash in [null, '', 'aa', 'g' * 64]) {
      expect(
        await AppUpdateService.installApkFile(
          path,
          expectedBuild: 230,
          expectedHash: hash,
        ),
        'invalid',
      );
    }
    expect(
      await AppUpdateService.installApkFile(
        path,
        expectedBuild: 0,
        expectedHash: digest,
      ),
      'invalid',
    );
    expect(calls, isEmpty);
  });

  test(
    'denied, cancelled or unknown results do not retry or claim success',
    () async {
      for (final code in [
        'permission',
        'blocked',
        'cancelled',
        'storage',
        'invalid',
        'timeout',
        null,
      ]) {
        calls.clear();
        response = code;
        final status = await install();
        expect(status, code ?? 'failed');
        expect(calls, hasLength(1));
        expect(AppUpdateService.installMessage(status, isVi: true), isNotEmpty);
      }
    },
  );

  test(
    'a platform error is reported without opening another APK handler',
    () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'unexpected'),
      );
      expect(await install(), 'failed');
    },
  );
}
