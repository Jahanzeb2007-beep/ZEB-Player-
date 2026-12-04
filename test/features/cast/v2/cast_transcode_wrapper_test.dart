import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_transcode_wrapper.dart';

class FakeTranscodePlatform implements TranscodePlatform {
  FakeTranscodePlatform({
    this.response,
    this.error,
    Stream<Object?>? eventStream,
  }) : _eventStream = eventStream ?? const Stream<Object?>.empty();

  Map<Object?, Object?>? response;
  Exception? error;
  final Stream<Object?> _eventStream;
  String? lastMethod;
  Map<String, Object?>? lastArgs;

  @override
  Stream<Object?> get events => _eventStream;

  @override
  Future<Map<Object?, Object?>> invoke(
    String method,
    Map<String, Object?> args,
  ) async {
    lastMethod = method;
    lastArgs = args;

    if (error != null) throw error!;
    return response ?? {};
  }
}

void main() {
  group('CastTranscodeWrapper', () {
    test('transcode returns the native output path', () async {
      final platform = FakeTranscodePlatform(
        response: {'ok': true, 'path': '/output/video.mp4'},
      );
      final wrapper = CastTranscodeWrapper(platform);

      final path = await wrapper.transcode('/input/video.mkv', '/output.mp4');

      expect(path, '/output/video.mp4');
      expect(platform.lastMethod, 'transcode');
      expect(platform.lastArgs, {
        'src': '/input/video.mkv',
        'dst': '/output.mp4',
        'maxHeight': 1080,
        'videoBitrate': 6000000,
      });
    });

    test('transcode uses destination when native path is absent', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(response: {'ok': true}),
      );

      expect(
        await wrapper.transcode('/input.mp4', '/output.mp4'),
        '/output.mp4',
      );
    });

    test('transcode throws native error when ok is false', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(
          response: {'ok': false, 'error': 'Unsupported input'},
        ),
      );

      await expectLater(
        wrapper.transcode('/input.mp4', '/output.mp4'),
        throwsA(
          isA<TranscodeException>().having(
            (error) => error.message,
            'message',
            'Unsupported input',
          ),
        ),
      );
    });

    test('transcode maps PlatformException to TranscodeException', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(
          error: PlatformException(
            code: 'TRANSCODE_FAILED',
            message: 'Codec failure',
          ),
        ),
      );

      await expectLater(
        wrapper.transcode('/input.mp4', '/output.mp4'),
        throwsA(
          isA<TranscodeException>().having(
            (error) => error.message,
            'message',
            'Codec failure',
          ),
        ),
      );
    });

    test('capabilities parses native values', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(
          response: {
            'ok': true,
            'h264Encoder': true,
            'hardware': true,
            'maxEncodeHeight': 2160,
          },
        ),
      );

      final capabilities = await wrapper.capabilities();

      expect(capabilities.h264Encoder, isTrue);
      expect(capabilities.hardware, isTrue);
      expect(capabilities.maxEncodeHeight, 2160);
    });

    test('capabilities returns none on an exception', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(
          error: PlatformException(code: 'UNAVAILABLE'),
        ),
      );

      final capabilities = await wrapper.capabilities();

      expect(capabilities.h264Encoder, isFalse);
      expect(capabilities.hardware, isFalse);
      expect(capabilities.maxEncodeHeight, 0);
    });

    test('capabilities returns none when native reports failure', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(response: {'ok': false}),
      );

      final capabilities = await wrapper.capabilities();

      expect(capabilities.h264Encoder, isFalse);
      expect(capabilities.hardware, isFalse);
      expect(capabilities.maxEncodeHeight, 0);
    });

    test('progress parses job ID and numeric progress', () async {
      final events = Stream<Object?>.fromIterable([
        {'jobId': 'job-123', 'progress': 0.45},
      ]);
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(eventStream: events),
      );

      final progress = await wrapper.progress.toList();

      expect(progress, hasLength(1));
      expect(progress.single.jobId, 'job-123');
      expect(progress.single.progress, 0.45);
    });

    test('cancel invokes native cancel with the job ID', () async {
      final platform = FakeTranscodePlatform(response: {'ok': true});
      final wrapper = CastTranscodeWrapper(platform);

      await wrapper.cancel('job-456');

      expect(platform.lastMethod, 'cancel');
      expect(platform.lastArgs, {'jobId': 'job-456'});
    });

    test('cancel maps PlatformException to TranscodeException', () async {
      final wrapper = CastTranscodeWrapper(
        FakeTranscodePlatform(
          error: PlatformException(
            code: 'CANCEL_FAILED',
            message: 'Could not cancel',
          ),
        ),
      );

      await expectLater(
        wrapper.cancel('job-789'),
        throwsA(isA<TranscodeException>()),
      );
    });
  });
}
