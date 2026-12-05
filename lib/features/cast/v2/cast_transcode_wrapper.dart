import 'dart:async';

import 'package:flutter/services.dart';

abstract class TranscodePlatform {
  Future<Map<Object?, Object?>> invoke(
    String method,
    Map<String, Object?> args,
  );

  Stream<Object?> get events;
}

class MethodChannelTranscodePlatform implements TranscodePlatform {
  MethodChannelTranscodePlatform({
    MethodChannel? channel,
    EventChannel? eventChannel,
  }) : _channel = channel ?? _defaultChannel,
       _events = eventChannel ?? _defaultEvents;

  static const MethodChannel _defaultChannel = MethodChannel(
    'zeb/cast_transcode',
  );
  static const EventChannel _defaultEvents = EventChannel(
    'zeb/cast_transcode/events',
  );

  final MethodChannel _channel;
  final EventChannel _events;

  @override
  Future<Map<Object?, Object?>> invoke(
    String method,
    Map<String, Object?> args,
  ) async {
    return await _channel.invokeMapMethod<Object?, Object?>(method, args) ?? {};
  }

  @override
  Stream<Object?> get events => _events.receiveBroadcastStream();
}

class TranscodeProgress {
  const TranscodeProgress(this.jobId, this.progress);

  final String jobId;
  final double progress;
}

class TranscodeException implements Exception {
  TranscodeException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TranscodeCapabilities {
  const TranscodeCapabilities({
    required this.h264Encoder,
    required this.hardware,
    required this.maxEncodeHeight,
  });

  const TranscodeCapabilities.none()
    : h264Encoder = false,
      hardware = false,
      maxEncodeHeight = 0;

  final bool h264Encoder;
  final bool hardware;
  final int maxEncodeHeight;
}

class CastTranscodeWrapper {
  CastTranscodeWrapper(this.platform);

  final TranscodePlatform platform;

  Stream<TranscodeProgress> get progress => platform.events.map((event) {
    final map = (event as Map).cast<Object?, Object?>();
    return TranscodeProgress(
      map['jobId'] as String? ?? '',
      (map['progress'] as num? ?? 0).toDouble(),
    );
  });

  Future<TranscodeCapabilities> capabilities() async {
    try {
      final result = await platform.invoke('capabilities', {});
      if (result['ok'] != true) return const TranscodeCapabilities.none();

      return TranscodeCapabilities(
        h264Encoder: result['h264Encoder'] == true,
        hardware: result['hardware'] == true,
        maxEncodeHeight: (result['maxEncodeHeight'] as num?)?.toInt() ?? 0,
      );
    } on Object catch (_) {
      return const TranscodeCapabilities.none();
    }
  }

  Future<String> transcode(
    String src,
    String dst, {
    int maxHeight = 1080,
    int videoBitrate = 6000000,
  }) async {
    try {
      final result = await platform
          .invoke('transcode', {
            'src': src,
            'dst': dst,
            'maxHeight': maxHeight,
            'videoBitrate': videoBitrate,
          })
          .timeout(const Duration(minutes: 60));

      if (result['ok'] != true) {
        throw TranscodeException(
          result['error'] as String? ?? 'Native transcode failed',
        );
      }

      return result['path'] as String? ?? dst;
    } on PlatformException catch (error) {
      throw TranscodeException(error.message ?? error.code);
    }
  }

  Future<void> cancel(String jobId) async {
    try {
      await platform.invoke('cancel', {'jobId': jobId});
    } on PlatformException catch (error) {
      throw TranscodeException(error.message ?? error.code);
    }
  }
}
