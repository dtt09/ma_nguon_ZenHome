import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zenhome_app/core/services/activity_client.dart';

void main() {
  test(
    'device model is short, portable, and never a phone number or serial',
    () {
      expect(clientModel('Android', '  Xiaomi   14  '), 'Android Xiaomi 14');
      expect(clientModel('iOS', 'iPhone15,3'), 'iOS iPhone15,3');
      for (final raw in [
        'name@example.org',
        'token=abc',
        'foo\nbar',
        '0123456789',
        'z' * 64,
        '',
      ]) {
        expect(clientModel('Android', raw), isNull);
      }
    },
  );

  test(
    'only authenticated ZenHome mutations carry the model, without following redirects',
    () async {
      var calls = 0;
      var requests = 0;
      final client = ActivityClient(
        MockClient((request) async {
          requests++;
          final includes = requests <= 2;
          expect(
            request.headers['X-ZenHome-Client'],
            includes ? 'Android Pixel 9' : isNull,
          );
          if (includes) expect(request.followRedirects, isFalse);
          return http.Response('', 204);
        }),
        model: () async {
          calls++;
          return 'Android Pixel 9';
        },
      );
      addTearDown(client.close);
      const headers = {'Authorization': 'Bearer test-session'};
      Uri url(String path) =>
          Uri.parse('https://demo.example.org/api/v1/$path');
      await client.post(url('devices/lamp/control'), headers: headers);
      await client.delete(url('timers/room_1'), headers: headers);
      await client.get(url('devices'), headers: headers);
      await client.post(url('auth/resolve-login'));
      await client.post(url('devices/lamp/control'));
      await client.post(url('users-other/a'), headers: headers);
      await client.put(
        url('users/home').replace(scheme: 'http'),
        headers: headers,
      );
      await client.post(
        url('users/home').replace(userInfo: 'fixture'),
        headers: headers,
      );
      expect(calls, 1);
      expect(requests, 8);
    },
  );

  test('model discovery failure never blocks the device request', () async {
    final client = ActivityClient(
      MockClient((request) async {
        expect(request.headers.containsKey('X-ZenHome-Client'), isFalse);
        return http.Response('', 202);
      }),
      model: () async => throw StateError('unavailable'),
    );
    addTearDown(client.close);
    final response = await client.post(
      Uri.parse('https://demo.example.org/api/v1/devices/lamp/control'),
      headers: {'Authorization': 'Bearer test-session'},
    );
    expect(response.statusCode, 202);
  });
}
