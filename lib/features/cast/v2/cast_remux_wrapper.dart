import 'dart:async';
import 'package:flutter/services.dart';

abstract class RemuxPlatform {
  Future<Map<Object?, Object?>> invoke(
    String method,
    Map<String, Object?> args,
  );
  Stream<Object?> get events;
}

class MethodChannelRemuxPlatform implements RemuxPlatform {
  MethodChannelRemuxPlatform({
    MethodChannel? channel,
    EventChannel? eventChannel,
  }) : _channel = channel ?? _defaultChannel,
       _events = eventChannel ?? _defaultEvents;
  static const MethodChannel _defaultChannel = MethodChannel('zeb/cast_remux');
  static const EventChannel _defaultEvents = EventChannel(
    'zeb/cast_remux/events',
  );
  final MethodChannel _channel;
  final EventChannel _events;
  @override
  Future<Map<Object?, Object?>> invoke(
    String m,
    Map<String, Object?> a,
  ) async => (await _channel.invokeMapMethod<Object?, Object?>(m, a)) ?? {};
  @override
  Stream<Object?> get events => _events.receiveBroadcastStream();
}

class RemuxProgress {
  const RemuxProgress(this.jobId, this.progress);
  final String jobId;
  final double progress;
}

class RemuxException implements Exception {
  RemuxException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CastRemuxWrapper {
  CastRemuxWrapper(this.platform);
  final RemuxPlatform platform;
  Stream<RemuxProgress> get progress => platform.events.map((e) {
    final m = (e as Map).cast<Object?, Object?>();
    return RemuxProgress(
      m['jobId'] as String? ?? '',
      (m['progress'] as num? ?? 0).toDouble(),
    );
  });
  Future<String> remux(String s, String d) => _run('remux', s, d);
  Future<String> audioToAac(String s, String d) => _run('audioToAac', s, d);
  Future<String> _run(String m, String s, String d) async {
    try {
      final r = await platform
          .invoke(m, {'src': s, 'dst': d})
          .timeout(const Duration(minutes: 30));
      if (r['ok'] != true)
        throw RemuxException(
          r['error'] as String? ?? 'Native operation failed',
        );
      return r['path'] as String? ?? d;
    } on PlatformException catch (e) {
      throw RemuxException(e.message ?? e.code);
    }
  }

  Future<void> cancel(String id) async {
    await platform.invoke('cancel', {'jobId': id});
  }
}
