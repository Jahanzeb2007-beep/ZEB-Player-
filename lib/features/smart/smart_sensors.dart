import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Base class for native smart sensor events.
abstract class SmartEvent {
  const SmartEvent();
}

/// Accelerometer event.
class MotionEvent extends SmartEvent {
  const MotionEvent({
    required this.still,
    required this.level,
  });

  final bool still;
  final double level;
}

/// Microphone loudness event.
/// This contains a relative loudness value, never audio samples.
class MicEvent extends SmartEvent {
  const MicEvent({
    required this.db,
  });

  final double db;
}

/// Front camera eye detection event.
class EyesEvent extends SmartEvent {
  const EyesEvent({
    required this.face,
    required this.closed,
  });

  final bool face;
  final double closed;
}

class _SensorRequest {
  const _SensorRequest({
    required this.motion,
    required this.mic,
    required this.camera,
  });

  final bool motion;
  final bool mic;
  final bool camera;
}

/// Coordinates native sensors shared by multiple feature owners.
///
/// Each owner can request its own combination of sensors.
/// Native sensors stop when the last owner releases them.
class SmartSensors with WidgetsBindingObserver {
  SmartSensors._() {
    WidgetsBinding.instance.addObserver(this);
    _listenToNativeEvents();
  }

  static final SmartSensors instance = SmartSensors._();

  static const MethodChannel _methodChannel = MethodChannel('zeb/smart');

  static const EventChannel _eventChannel =
      EventChannel('zeb/smart_events');

  static const MethodChannel _systemChannel =
      MethodChannel('zeb/system');

  final StreamController<SmartEvent> _eventsController =
      StreamController<SmartEvent>.broadcast();

  final StreamController<void> _backgroundController =
      StreamController<void>.broadcast();

  final Map<String, _SensorRequest> _owners = {};

  StreamSubscription<dynamic>? _nativeSubscription;

  Future<void> _pendingOperation = Future<void>.value();

  bool _nativeStarted = false;
  bool _disposed = false;

  bool _lastMotion = false;
  bool _lastMic = false;
  bool _lastCamera = false;
  int _lastSampleMs = 0;

  /// Parsed motion, microphone and camera events.
  Stream<SmartEvent> get events => _eventsController.stream;

  /// Emitted when the application goes into the background.
  ///
  /// All active owners are cleared and native sensors are stopped.
  /// Owners must explicitly acquire sensors again after resuming.
  Stream<void> get wentToBackground => _backgroundController.stream;

  void _listenToNativeEvents() {
    try {
      _nativeSubscription = _eventChannel
          .receiveBroadcastStream()
          .listen(
        _handleNativeEvent,
        onError: (Object error) {
          if (error is MissingPluginException) {
            return;
          }

          // Sensor failures must not interrupt video playback.
        },
      );
    } on MissingPluginException {
      // The native implementation may not be installed yet.
    } on PlatformException {
      // Keep the player working without smart sensors.
    }
  }

  void _handleNativeEvent(dynamic event) {
    if (_disposed || event is! Map) return;

    try {
      final String? type = event['t'] as String?;

      switch (type) {
        case 'motion':
          final bool still = event['still'] == true;
          final double level = _readDouble(event['level']);

          _eventsController.add(
            MotionEvent(
              still: still,
              level: level.isFinite ? level.clamp(0.0, 1000000.0) : 0.0,
            ),
          );
          break;

        case 'mic':
          final double db = _readDouble(event['db']);

          _eventsController.add(
            MicEvent(
              db: db.isFinite ? db.clamp(0.0, 90.0) : 0.0,
            ),
          );
          break;

        case 'eyes':
          final bool face = event['face'] == true;
          final double closed = _readDouble(event['closed']);

          _eventsController.add(
            EyesEvent(
              face: face,
              closed: closed.isFinite ? closed.clamp(0.0, 1.0) : 0.0,
            ),
          );
          break;
      }
    } on Object catch (_) {
      // Ignore malformed native events.
    }
  }

  double _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return 0.0;
  }

  /// Acquires the requested sensors for an owner.
  ///
  /// Reusing an owner name replaces its previous sensor request.
  Future<void> acquire(
    String owner, {
    bool motion = false,
    bool mic = false,
    bool camera = false,
  }) async {
    if (_disposed || owner.trim().isEmpty) return;

    _owners[owner] = _SensorRequest(
      motion: motion,
      mic: mic,
      camera: camera,
    );

    await _queueNativeSync();
  }

  /// Releases one owner.
  Future<void> release(String owner) async {
    if (_disposed) return;

    _owners.remove(owner);

    await _queueNativeSync();
  }

  /// Releases all owners and stops native sensors.
  Future<void> releaseAll() async {
    if (_disposed) return;

    _owners.clear();

    await _queueNativeSync();
  }

  /// Serializes native operations to avoid overlapping start/stop calls.
  Future<void> _queueNativeSync() {
    final Future<void> operation = _pendingOperation.then((_) async {
      await _syncNativeSensors();
    });

    _pendingOperation = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return _pendingOperation;
  }

  Future<void> _syncNativeSensors() async {
    if (_disposed) return;

    bool motion = false;
    bool mic = false;
    bool camera = false;

    for (final _SensorRequest request in _owners.values) {
      motion = motion || request.motion;
      mic = mic || request.mic;
      camera = camera || request.camera;
    }

    if (!motion && !mic && !camera) {
      if (!_nativeStarted) return;

      try {
        await _methodChannel.invokeMethod<void>('stopSensors');
      } on MissingPluginException {
        // Native implementation is unavailable.
      } on PlatformException {
        // Keep the player working.
      }

      _nativeStarted = false;
      _lastMotion = false;
      _lastMic = false;
      _lastCamera = false;
      _lastSampleMs = 0;
      return;
    }

    final int requestedSampleMs = await _getSampleInterval();

    if (_nativeStarted &&
        motion == _lastMotion &&
        mic == _lastMic &&
        camera == _lastCamera &&
        requestedSampleMs == _lastSampleMs) {
      return;
    }

    try {
      await _methodChannel.invokeMethod<void>(
        'startSensors',
        <String, Object>{
          'motion': motion,
          'mic': mic,
          'camera': camera,
          'sampleMs': requestedSampleMs,
        },
      );

      _nativeStarted = true;
      _lastMotion = motion;
      _lastMic = mic;
      _lastCamera = camera;
      _lastSampleMs = requestedSampleMs;
    } on MissingPluginException {
      _nativeStarted = false;
    } on PlatformException {
      _nativeStarted = false;
    }
  }

  /// Battery Saver uses a slower sampling interval to reduce power use.
  Future<int> _getSampleInterval() async {
    try {
      final Map<dynamic, dynamic>? battery =
          await _systemChannel.invokeMapMethod<dynamic, dynamic>(
        'batteryInfo',
      );

      final bool powerSave = battery?['powerSave'] == true;

      return powerSave ? 2000 : 1000;
    } on MissingPluginException {
      return 1000;
    } on PlatformException {
      return 1000;
    } on Object catch (_) {
      return 1000;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_stopForBackground());
    }
  }

  Future<void> _stopForBackground() async {
    if (_disposed) return;

    _owners.clear();

    await _queueNativeSync();

    if (!_disposed && !_backgroundController.isClosed) {
      _backgroundController.add(null);
    }
  }

  /// Permanently releases this wrapper's resources.
  ///
  /// Normally the application should use releaseAll() instead.
  Future<void> dispose() async {
    if (_disposed) return;

    _owners.clear();

    await _queueNativeSync();

    _disposed = true;

    WidgetsBinding.instance.removeObserver(this);

    await _nativeSubscription?.cancel();

    await _eventsController.close();
    await _backgroundController.close();
  }
}
