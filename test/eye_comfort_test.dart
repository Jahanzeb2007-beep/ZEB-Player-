import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/comfort/eye_comfort.dart';

void main() {
  group('EyeComfort.shadeForLux', () {
    test('picks the shade for the room light', () {
      // Start from the neighbouring shade and use values clearly past the dead zone.
      expect(
        EyeComfort.shadeForLux(5000, ComfortShade.daylight),
        ComfortShade.daylight,
      );
      expect(
        EyeComfort.shadeForLux(150, ComfortShade.indoor),
        ComfortShade.indoor,
      );
      expect(
        EyeComfort.shadeForLux(20, ComfortShade.evening),
        ComfortShade.evening,
      );
      expect(EyeComfort.shadeForLux(1, ComfortShade.night), ComfortShade.night);
    });
    test('follows a big change in one step', () {
      expect(
        EyeComfort.shadeForLux(2000, ComfortShade.night),
        ComfortShade.daylight,
      );
      expect(
        EyeComfort.shadeForLux(0.5, ComfortShade.daylight),
        ComfortShade.night,
      );
    });
    test('does not flicker on a border', () {
      // Just under / over the daylight limit (400 lux) changes nothing.
      expect(
        EyeComfort.shadeForLux(390, ComfortShade.daylight),
        ComfortShade.daylight,
      );
      expect(
        EyeComfort.shadeForLux(410, ComfortShade.indoor),
        ComfortShade.indoor,
      );
      // Clearly past it does.
      expect(
        EyeComfort.shadeForLux(300, ComfortShade.daylight),
        ComfortShade.indoor,
      );
      expect(
        EyeComfort.shadeForLux(520, ComfortShade.indoor),
        ComfortShade.daylight,
      );
    });
    test('a broken reading changes nothing', () {
      expect(
        EyeComfort.shadeForLux(double.nan, ComfortShade.evening),
        ComfortShade.evening,
      );
      expect(
        EyeComfort.shadeForLux(-5, ComfortShade.night),
        ComfortShade.night,
      );
    });
  });

  group('EyeComfort.shadeForHour', () {
    test('day, evening and night', () {
      expect(EyeComfort.shadeForHour(12), ComfortShade.daylight);
      expect(EyeComfort.shadeForHour(18), ComfortShade.indoor);
      expect(EyeComfort.shadeForHour(21), ComfortShade.evening);
      expect(EyeComfort.shadeForHour(2), ComfortShade.night);
      expect(EyeComfort.shadeForHour(6), ComfortShade.night);
    });
  });

  test('every shade has a look and darker shades are stronger', () {
    var last = -1.0;
    for (final s in ComfortShade.values) {
      final a = ComfortLook.of(s).alpha;
      expect(a >= last, isTrue);
      last = a;
    }
    expect(ComfortLook.of(ComfortShade.daylight).alpha, 0);
  });
}
