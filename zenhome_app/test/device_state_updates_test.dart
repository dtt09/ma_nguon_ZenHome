import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zenhome_app/core/providers/mqtt_provider.dart';

void main() {
  test('a device snapshot publishes once and unchanged readings stay quiet', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final snapshots = <Map<String, bool>>[];
    container.listen(globalDeviceStatesProvider, (_, next) => snapshots.add(next));
    final notifier = container.read(globalDeviceStatesProvider.notifier);
    notifier.updateStates({'light': false, 'fan': true});
    notifier.updateState('light', false);
    notifier.updateStates({'fan': true});
    expect(snapshots, [{'light': false, 'fan': true}]);
    notifier.updateStates({'fan': false, 'socket': false});
    expect(snapshots.last, {'light': false, 'fan': false, 'socket': false});
    expect(snapshots.length, 2);
  });
}
