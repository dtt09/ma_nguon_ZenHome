import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:zenhome_app/features/home/logic/home_config_provider.dart';
import 'package:zenhome_app/core/models/smart_config.dart';
import 'package:zenhome_app/core/services/hub_local_key.dart';
import 'package:zenhome_app/core/services/zenhome_crypto.dart';

void main() {
  testWidgets('Refreshing the same home updates its displayed properties and grants', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(homeConfigProvider);
    SmartConfig home(String name, List<String>? allowed) => SmartConfig(
      userId: 'shared', role: 'member', macAddress: '', devices: [], homeName: name, allowedDevices: allowed,
    );
    await notifier.setAvailableHomes([home('First', null)]);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: Consumer(
      builder: (_, ref, _) {
        final active = ref.watch(homeConfigProvider).activeConfig;
        return Text('${active.homeName} ${active.canControlDevice('lamp')}', textDirection: TextDirection.ltr);
      },
    )));
    expect(find.text('First true'), findsOneWidget);
    await notifier.setAvailableHomes([home('Second', [])]);
    await tester.pump();
    expect(find.text('Second false'), findsOneWidget);
  });
  test('HMAC SHA-256 agrees with the RFC 4231 test vector', () {
    final proof = ZenHomeCrypto.sign('0b' * 20, 'Hi There');
    expect(proof, 'b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7');
    expect(ZenHomeCrypto.matches(proof, proof), isTrue);
    expect(ZenHomeCrypto.matches(proof, null), isFalse);
    expect(ZenHomeCrypto.matches(proof, proof.replaceFirst('b', 'a')), isFalse);
  });

  test('Owner envelopes round-trip and reject altered authentication tags', () {
    final key = HubLocalKey.generate();
    expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
    const body = '{"wifi_ssid":"Tầng hai"}';
    final sealed = ZenHomeCrypto.encryptPayload(plaintext: body, keyHex: key);
    expect(ZenHomeCrypto.decryptPayload(envelope: sealed, keyHex: key), body);
    final changed = sealed.substring(0, sealed.length - 1) + (sealed.endsWith('0') ? '1' : '0');
    expect(ZenHomeCrypto.decryptPayload(envelope: changed, keyHex: key), isNull);
  });

  test('Legacy shared-home snapshots discard owner credentials on load', () {
    for (final role in ['member', 'co_owner']) {
      final config = SmartConfig.fromJson({'role': role, 'userId': 'shared',
        'adminPass': 'old-secret', 'mqttUser': 'old-user', 'mqttPass': 'old-pass'});
      expect(config.adminPass, isEmpty);
      expect(config.mqttUser, isNull);
      expect(config.mqttPass, isNull);
    }
  });
  test('Shared config verifies the home and role before using permissions', () {
    for (final role in ['owner', 'admin', null]) {
      expect(() => SmartConfig.shared('house', {'userId': 'house', 'role': role}), throwsFormatException);
    }
    expect(() => SmartConfig.shared('house', {'userId': 'other', 'role': 'member'}), throwsFormatException);
  });

  test('Co-owners obey device and home restrictions when running automation', () {
    final config = SmartConfig.shared('house', {
      'userId': 'house', 'role': 'co_owner', 'macAddress': 'AA:BB:CC:11:22:33',
      'allowedDevices': [], 'devices': [
        {'id':'lamp', 'room':'kitchen', 'pin':1, 'name':'Lamp', 'icon':'light'}
      ],
    });
    const topic = 'house/AABBCC112233/kitchen/lamp';
    expect(config.mayEditAutomation, isTrue);
    expect(config.canControlTopic(topic), isFalse);
    config.allowedDevices = ['lamp'];
    expect(config.canControlTopic(topic), isTrue);
    expect(config.canControlTopic('other/AABBCC112233/kitchen/lamp'), isFalse);
    expect(config.canControlTopic('house/AABBCC112233/hall/lamp'), isFalse);
    config.isDisabled = true;
    expect(config.canControlTopic(topic), isFalse);
    expect(config.mayEditAutomation, isFalse);
  });
}
