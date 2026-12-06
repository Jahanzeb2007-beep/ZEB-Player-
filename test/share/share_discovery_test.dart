import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/share/share_discovery.dart';

void main() {
  test(
      'a listener finds an advertising phone, ignores itself, and forgets it after it stops',
      () async {
    const int port = 45871;
    final ShareDiscovery listener = ShareDiscovery(discoveryPort: port);
    final ShareDiscovery adv = ShareDiscovery(discoveryPort: port);
    final ShareDiscovery self = ShareDiscovery(discoveryPort: port);
    await listener.listen(selfId: 'me');
    final Completer<List<ShareDevice>> first = Completer<List<ShareDevice>>();
    listener.devices.listen((List<ShareDevice> l) {
      if (!first.isCompleted) first.complete(l);
    });
    await self.advertise(
        id: 'me',
        name: 'Myself',
        port: 1,
        targets: <InternetAddress>[InternetAddress.loopbackIPv4]);
    await adv.advertise(
        id: 'rx-9',
        name: 'Ali\u2019s phone',
        port: 41727,
        targets: <InternetAddress>[InternetAddress.loopbackIPv4]);
    final List<ShareDevice> got =
        await first.future.timeout(const Duration(seconds: 5));
    expect(got.length, equals(1));
    expect(got.single.id, equals('rx-9'));
    expect(got.single.port, equals(41727));
    expect(got.single.address.address, equals('127.0.0.1'));
    expect(listener.current.any((ShareDevice d) => d.id == 'me'), isFalse);
    await adv.stop();
    await self.stop();
    await Future<void>.delayed(const Duration(seconds: 7));
    expect(listener.current.length, equals(0));
    await listener.stop();
  });
}
