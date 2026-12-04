import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Automatic Eye Comfort shades for the video player. No button, no menu: the shade follows the
/// room light by itself (phone light sensor; the clock when the phone has no light sensor).
///
///  * daylight - bright room / sun: nothing is added, the picture stays clear and bright.
///  * indoor   - normal room light: a very light warm tint (a little less blue light).
///  * evening  - dim room: warm amber tint and a softer picture.
///  * night    - dark room: deep amber tint, the strongest eye protection.
///
/// It is a single flat colour layer over the picture (no blur, no per-frame work), so it costs
/// nothing while playing. The light sensor is read only while a film is open.
enum ComfortShade { daylight, indoor, evening, night }

class ComfortLook {
  const ComfortLook(this.tint, this.alpha);

  /// Dark amber: it takes away blue light and brightness together.
  final Color tint;
  final double alpha;

  Color get color => tint.withValues(alpha: alpha);

  static ComfortLook of(ComfortShade s) => switch (s) {
        ComfortShade.daylight => const ComfortLook(Color(0xFF000000), 0.0),
        ComfortShade.indoor => const ComfortLook(Color(0xFF7A3E00), 0.07),
        ComfortShade.evening => const ComfortLook(Color(0xFF6B2F00), 0.15),
        ComfortShade.night => const ComfortLook(Color(0xFF4A1E00), 0.26),
      };
}

class EyeComfort extends ChangeNotifier with WidgetsBindingObserver {
  EyeComfort({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const prefKey = 'eye_comfort';
  static const MethodChannel _ch = MethodChannel('zeb/light');

  /// Lowest light (lux) at which each shade starts. Below [_night] it is "night".
  static const double luxDaylight = 400, luxIndoor = 60, luxEvening = 6;

  final DateTime Function() _clock;
  ComfortShade _shade = ComfortShade.indoor;
  bool _on = true, _sensor = false, _started = false, _disposed = false;
  Timer? _clockTimer;

  ComfortShade get shade => _shade;
  bool get enabled => _on;

  /// The shade for a light reading, with a dead zone around each limit so the shade does not
  /// flicker when the light sits right on a border. Pure: unit-tested.
  static ComfortShade shadeForLux(double lux, ComfortShade previous) {
    if (lux.isNaN || lux < 0) return previous;
    double limit(ComfortShade s) => switch (s) {
          ComfortShade.daylight => luxDaylight,
          ComfortShade.indoor => luxIndoor,
          ComfortShade.evening => luxEvening,
          ComfortShade.night => 0,
        };
    final raw = lux >= luxDaylight
        ? ComfortShade.daylight
        : lux >= luxIndoor
            ? ComfortShade.indoor
            : lux >= luxEvening
                ? ComfortShade.evening
                : ComfortShade.night;
    if (raw == previous) return previous;
    if (raw.index < previous.index) {
      // Brighter room: must be clearly above the limit of the brighter shade.
      return lux >= limit(raw) * 1.25 ? raw : previous;
    }
    // Darker room: must be clearly below the limit of the shade we are leaving.
    return lux <= limit(previous) * 0.8 ? raw : previous;
  }

  /// The shade for the time of day (phones without a light sensor). Pure: unit-tested.
  static ComfortShade shadeForHour(int hour) {
    if (hour >= 7 && hour < 17) return ComfortShade.daylight;
    if (hour >= 17 && hour < 19) return ComfortShade.indoor;
    if (hour >= 19 && hour < 22) return ComfortShade.evening;
    return ComfortShade.night;
  }

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    try {
      _on = (await SharedPreferences.getInstance()).getBool(prefKey) ?? true;
    } on Object catch (_) {
      _on = true;
    }
    if (!_on) {
      _set(ComfortShade.daylight);
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'lux' && call.arguments is num) {
        _sensor = true;
        _clockTimer?.cancel();
        _set(shadeForLux((call.arguments as num).toDouble(), _shade));
      }
    });
    bool ok = false;
    try {
      ok = await _ch.invokeMethod<bool>('start') ?? false;
    } on Object catch (_) {
      ok = false;
    }
    if (_disposed) return;
    // Until the first light value arrives (and for phones with no sensor) the clock decides.
    _set(shadeForHour(_clock().hour));
    if (!ok) _useClock();
  }

  void _useClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (!_sensor) _set(shadeForHour(_clock().hour));
    });
  }

  void _set(ComfortShade s) {
    if (_disposed || s == _shade) return;
    _shade = s;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_started || !_on || _disposed) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_ch.invokeMethod<bool>('start').catchError((Object _) => false));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _clockTimer?.cancel();
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
      _ch.setMethodCallHandler(null);
      unawaited(_ch.invokeMethod<void>('stop').catchError((Object _) {}));
    }
    super.dispose();
  }
}

/// The colour layer. It never takes touches and fades smoothly between shades.
class EyeComfortOverlay extends StatelessWidget {
  const EyeComfortOverlay({super.key, required this.comfort});

  final EyeComfort comfort;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: comfort,
      builder: (context, _) {
        final target = ComfortLook.of(comfort.shade).color;
        return IgnorePointer(
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: target),
            duration: const Duration(milliseconds: 1600),
            curve: Curves.easeInOutCubic,
            builder: (context, c, _) => c == null || c.a == 0
                ? const SizedBox.expand()
                : ColoredBox(color: c, child: const SizedBox.expand()),
          ),
        );
      },
    );
  }
}
