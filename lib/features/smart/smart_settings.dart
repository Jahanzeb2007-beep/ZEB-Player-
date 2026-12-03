import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SmartKeys {
  SmartKeys._();

  static const String sleepOn = 'sm_sleep_on';
  static const String sleepSensitivity = 'sm_sleep_sensitivity';
  static const String sleepWaitMin = 'sm_sleep_wait_min';
  static const String sleepUseMotion = 'sm_sleep_use_motion';
  static const String sleepUseTouch = 'sm_sleep_use_touch';
  static const String sleepUseCamera = 'sm_sleep_use_camera';
  static const String sleepUseMic = 'sm_sleep_use_mic';

  static const String noiseOn = 'sm_noise_on';
  static const String noiseStrength = 'sm_noise_strength';
  static const String noiseManual = 'sm_noise_manual';
  static const String noiseManualLevel = 'sm_noise_manual_level';

  static const String replayOn = 'sm_replay_on';
  static const String replayTriggerCount = 'sm_replay_trigger_count';

  static const String glowOn = 'sm_glow_on';
  static const String glowIntensity = 'sm_glow_intensity';
  static const String glowThickness = 'sm_glow_thickness';
  static const String glowOffInBatterySaver =
      'sm_glow_off_in_battery_saver';

  static const Set<String> all = {
    sleepOn,
    sleepSensitivity,
    sleepWaitMin,
    sleepUseMotion,
    sleepUseTouch,
    sleepUseCamera,
    sleepUseMic,
    noiseOn,
    noiseStrength,
    noiseManual,
    noiseManualLevel,
    replayOn,
    replayTriggerCount,
    glowOn,
    glowIntensity,
    glowThickness,
    glowOffInBatterySaver,
  };
}

class SmartSettings extends ChangeNotifier {
  SmartSettings._();

  static final SmartSettings instance = SmartSettings._();

  bool _loaded = false;

  bool _sleepOn = false;
  int _sleepSensitivity = 1;
  int _sleepWaitMin = 10;
  bool _sleepUseMotion = true;
  bool _sleepUseTouch = true;
  bool _sleepUseCamera = false;
  bool _sleepUseMic = false;

  bool _noiseOn = false;
  int _noiseStrength = 50;
  bool _noiseManual = false;
  int _noiseManualLevel = 0;

  bool _replayOn = false;
  int _replayTriggerCount = 2;

  bool _glowOn = false;
  int _glowIntensity = 60;
  int _glowThickness = 40;
  bool _glowOffInBatterySaver = true;

  bool get isLoaded => _loaded;

  bool get sleepOn => _sleepOn;
  int get sleepSensitivity => _sleepSensitivity;
  int get sleepWaitMin => _sleepWaitMin;
  bool get sleepUseMotion => _sleepUseMotion;
  bool get sleepUseTouch => _sleepUseTouch;
  bool get sleepUseCamera => _sleepUseCamera;
  bool get sleepUseMic => _sleepUseMic;

  bool get noiseOn => _noiseOn;
  int get noiseStrength => _noiseStrength;
  bool get noiseManual => _noiseManual;
  int get noiseManualLevel => _noiseManualLevel;

  bool get replayOn => _replayOn;
  int get replayTriggerCount => _replayTriggerCount;

  bool get glowOn => _glowOn;
  int get glowIntensity => _glowIntensity;
  int get glowThickness => _glowThickness;
  bool get glowOffInBatterySaver => _glowOffInBatterySaver;

  static const Map<String, Object> _defaults = {
    SmartKeys.sleepOn: false,
    SmartKeys.sleepSensitivity: 1,
    SmartKeys.sleepWaitMin: 10,
    SmartKeys.sleepUseMotion: true,
    SmartKeys.sleepUseTouch: true,
    SmartKeys.sleepUseCamera: false,
    SmartKeys.sleepUseMic: false,
    SmartKeys.noiseOn: false,
    SmartKeys.noiseStrength: 50,
    SmartKeys.noiseManual: false,
    SmartKeys.noiseManualLevel: 0,
    SmartKeys.replayOn: false,
    SmartKeys.replayTriggerCount: 2,
    SmartKeys.glowOn: false,
    SmartKeys.glowIntensity: 60,
    SmartKeys.glowThickness: 40,
    SmartKeys.glowOffInBatterySaver: true,
  };

  static const Map<String, List<int>> _ranges = {
    SmartKeys.sleepSensitivity: [0, 2],
    SmartKeys.sleepWaitMin: [1, 120],
    SmartKeys.noiseStrength: [0, 100],
    SmartKeys.noiseManualLevel: [0, 100],
    SmartKeys.replayTriggerCount: [2, 5],
    SmartKeys.glowIntensity: [0, 100],
    SmartKeys.glowThickness: [0, 100],
  };

  Future<void>? _loading;

  /// Loads the saved values once. Calls made while loading wait for the same load, so a switch
  /// tapped during start-up can never be overwritten by the older saved value.
  Future<void> load() {
    if (_loaded) return Future<void>.value();
    return _loading ??= _loadOnce();
  }

  Future<void> _loadOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      for (final key in SmartKeys.all) {
        final Object? stored = prefs.get(key);
        final Object fallback = _defaults[key]!;

        final Object value = _normalize(key, stored, fallback);

        _assign(key, value);

        // Repair invalid stored values.
        if (stored != value) {
          await _writePreference(prefs, key, value);
        }
      }

      _loaded = true;
      notifyListeners();
    } finally {
      _loading = null;
    }
  }

  Future<void> setValue(String key, Object value) async {
    if (!SmartKeys.all.contains(key)) {
      throw ArgumentError.value(key, 'key', 'Unknown smart setting');
    }

    // Wait for the first load (only if it has not finished) so it cannot overwrite this change.
    if (!_loaded) await load();

    final Object normalized = _normalize(
      key,
      value,
      _defaults[key]!,
    );

    // Change the value in memory first so the switch flips at once, then save it.
    _assign(key, normalized);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await _writePreference(prefs, key, normalized);
  }

  Object _normalize(String key, Object? value, Object fallback) {
    if (fallback is bool) {
      return value is bool ? value : fallback;
    }

    if (fallback is int) {
      final int? number = value is int
          ? value
          : value is num
              ? value.toInt()
              : null;

      if (number == null) return fallback;

      final List<int>? range = _ranges[key];

      if (range == null) return fallback;

      // FIX: clamp() returns num, so convert to int explicitly.
      return number.clamp(range[0], range[1]).toInt();
    }

    return fallback;
  }

  Future<void> _writePreference(
    SharedPreferences prefs,
    String key,
    Object value,
  ) async {
    if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    }
  }

  void _assign(String key, Object value) {
    switch (key) {
      case SmartKeys.sleepOn:
        _sleepOn = value as bool;
      case SmartKeys.sleepSensitivity:
        _sleepSensitivity = value as int;
      case SmartKeys.sleepWaitMin:
        _sleepWaitMin = value as int;
      case SmartKeys.sleepUseMotion:
        _sleepUseMotion = value as bool;
      case SmartKeys.sleepUseTouch:
        _sleepUseTouch = value as bool;
      case SmartKeys.sleepUseCamera:
        _sleepUseCamera = value as bool;
      case SmartKeys.sleepUseMic:
        _sleepUseMic = value as bool;

      case SmartKeys.noiseOn:
        _noiseOn = value as bool;
      case SmartKeys.noiseStrength:
        _noiseStrength = value as int;
      case SmartKeys.noiseManual:
        _noiseManual = value as bool;
      case SmartKeys.noiseManualLevel:
        _noiseManualLevel = value as int;

      case SmartKeys.replayOn:
        _replayOn = value as bool;
      case SmartKeys.replayTriggerCount:
        _replayTriggerCount = value as int;

      case SmartKeys.glowOn:
        _glowOn = value as bool;
      case SmartKeys.glowIntensity:
        _glowIntensity = value as int;
      case SmartKeys.glowThickness:
        _glowThickness = value as int;
      case SmartKeys.glowOffInBatterySaver:
        _glowOffInBatterySaver = value as bool;
    }
  }
}
