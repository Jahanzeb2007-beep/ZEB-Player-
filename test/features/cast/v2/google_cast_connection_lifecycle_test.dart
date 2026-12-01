import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/google_cast_connection_lifecycle.dart';

class FakeTransport implements GoogleCastConnectionTransport {
  final events = StreamController<GoogleCastConnectionEvent>.broadcast();
  final attempts = <String>[];
  int disconnectCalls = 0;
  bool failConnect = false;

  @override
  Stream<GoogleCastConnectionEvent> get connectionEvents => events.stream;

  @override
  Future<void> connect(String deviceId) async {
    attempts.add(deviceId);
    if (failConnect) throw StateError('connect failed');
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
  }

  Future<void> dispose() => events.close();
}

void main() {
  group('GoogleCastConnectionLifecycle', () {
    late FakeTransport transport;
    late GoogleCastConnectionLifecycle lifecycle;

    setUp(() {
      transport = FakeTransport();
      lifecycle = GoogleCastConnectionLifecycle(
        transport: transport,
        retryDelay: const Duration(milliseconds: 10),
        maxReconnectAttempts: 2,
      );
    });

    tearDown(() async {
      await lifecycle.dispose();
      await transport.dispose();
    });

    test('connect records device and enters connecting state', () async {
      await lifecycle.connect('living-room-tv');
      expect(transport.attempts, ['living-room-tv']);
      expect(lifecycle.state, GoogleCastConnectionState.connecting);
    });

    test('connected event updates state and resets retry count', () async {
      await lifecycle.connect('tv-1');
      transport.events.add(const GoogleCastConnectionEvent(true));
      await Future<void>.delayed(Duration.zero);
      expect(lifecycle.state, GoogleCastConnectionState.connected);
      expect(lifecycle.reconnectAttempts, 0);
    });

    test('disconnect clears selected device and resets state', () async {
      await lifecycle.connect('tv-1');
      await lifecycle.disconnect();
      expect(transport.disconnectCalls, 1);
      expect(lifecycle.state, GoogleCastConnectionState.disconnected);
    });

    test('rejects an empty device id', () {
      expect(() => lifecycle.connect(' '), throwsArgumentError);
    });

    test('connect failure moves lifecycle to failed and rethrows', () async {
      transport.failConnect = true;
      await expectLater(lifecycle.connect('tv-1'), throwsStateError);
      expect(lifecycle.state, GoogleCastConnectionState.failed);
    });
  });
}
