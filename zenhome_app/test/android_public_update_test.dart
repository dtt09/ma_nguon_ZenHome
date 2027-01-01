import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/models/app_version_info.dart';
import 'package:zenhome_app/core/services/app_update_service.dart';
import 'package:zenhome_app/features/auth/logic/login_logic_mixin.dart';

void main() {
  const url =
      'https://github.com/dtt09/ma_nguon_ZenHome/releases/download/android-1.9.3-238/ZenHome_Release.apk';
  test('The Android rollout is optional for public and LAN builds', () {
    final info = AppVersionInfo.fromJson({
      'latestVersion': '1.9.3',
      'latestBuildNumber': 238,
      'minBuildNumber': 1,
      'isForceUpdate': false,
      'downloadUrl': url,
      'directApkUrl': url,
    });
    for (final build in [1, 211, 212, 217, 237]) {
      expect(info.hasUpdate(build), isTrue);
      expect(info.isMustUpdate(build), isFalse);
    }
    expect(info.hasUpdate(238), isFalse);
    expect(info.hasUpdate(239), isFalse);
  });
  test(
    'Pinned public assets do not need LAN discovery or a Firebase session',
    () async {
      expect(await AppUpdateService.resolveDownloadUrl(' $url '), url);
      expect(AppUpdateService.isSecureUrl(url), isTrue);
      expect(
        AppUpdateService.isSecureUrl(url.replaceFirst('https:', 'http:')),
        isFalse,
      );
    },
  );
  test('Account aliases only use the configured, active HTTPS origin', () {
    for (final url in <String?>[
      null,
      '',
      'http://zenhome.id.vn',
      'http://192.168.1.11:5000',
      'https://other.invalid',
      'https://zenhome.id.vn:8888',
      'https://zenhome.id.vn/a',
      'https://user@zenhome.id.vn',
      'https://zenhome.id.vn/?a=1',
      'https://zenhome.id.vn/#ref',
    ]) {
      expect(loginOrigin(url, ''), isNull);
    }
    expect(
      loginOrigin('https://zenhome.id.vn/', '')?.origin,
      'https://zenhome.id.vn',
    );
    expect(loginOrigin('https://127.0.0.1:15443', ''), isNull);
    expect(
      loginOrigin('https://127.0.0.1:15443', 'https://127.0.0.1:15443')?.port,
      15443,
    );
    expect(
      loginOrigin('https://zenhome.id.vn/', 'http://other.invalid'),
      isNull,
    );
  });
}
