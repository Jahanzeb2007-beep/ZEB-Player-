import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/google_cast_device_discovery.dart';

class FakeDiscoveryTransport implements GoogleCastDiscoveryTransport {
  final controller =
      StreamController<List<GoogleCastDiscoveredDevice>>.broadcast();
  int starts = 0;
  int stops = 0;
  bool failStart = false;

  @override
  Stream<List<GoogleCastDiscoveredDevice>> get deviceUpdates =>
      controller.stream;

  @override
  Future<void> startDiscovery() async {
    starts++;
    if (failStart) throw StateError('start failed');
  }

  @override
  Future<void> stopDiscovery() async {
    stops++;
  }

  Future<void> dispose() => controller.close();
}

void main() {
  group('GoogleCastDeviceDiscovery', () {
    late FakeDiscoveryTransport transport;
    late GoogleCastDeviceDiscovery discovery;

    setUp(() {
      transport = FakeDiscoveryTransport();
      discovery = GoogleCastDeviceDiscovery(transport);
    });

    tearDown(() async {
      await discovery.dispose();
      await transport.dispose();
    });

    test('starts discovery only once while active', () async {
      await discovery.start();
      await discovery.start();
      expect(transport.starts, 1);
      expect(discovery.isDiscovering, isTrue);
    });

    test('stops active discovery', () async {
      await discovery.start();
      await discovery.stop();
      expect(transport.stops, 1);
      expect(discovery.isDiscovering, isFalse);
    });

    test('filters invalid devices, de-duplicates and sorts by name',
        () async {
      transport.controller.add(const [
        GoogleCastDiscoveredDevice(id: '2', name: 'Zeta TV'),
        GoogleCastDiscoveredDevice(id: '', name: 'Invalid'),
        GoogleCastDiscoveredDevice(id: '1', name: 'Alpha TV'),
        GoogleCastDiscoveredDevice(id: '2', name: 'Beta TV'),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(discovery.devices.map((d) => d.id), ['1', '2']);
      expect(discovery.devices.last.name, 'Beta TV');
    });

    test('failed start resets discovering flag and rethrows', () async {
      transport.failStart = true;
      await expectLater(discovery.start(), throwsStateError);
      expect(discovery.isDiscovering, isFalse);
    });

    test('rejects start after disposal', () async {
      await discovery.dispose();
      await expectLater(discovery.start(), throwsStateError);
    });
  });
}
