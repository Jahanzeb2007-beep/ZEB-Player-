import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/engines/auto_engine.dart';
import 'package:zeb_player/engines/decode_mode.dart';
import 'package:zeb_player/engines/player_engine.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final base = AutoEngine.preference(fxActive: false);

  test('auto keeps the order untouched', () {
    expect(DecodePref.apply(base, DecodeMode.auto), base);
  });

  test('hardware puts Media3 first and the software mpv profile last', () {
    final o = DecodePref.apply(base, DecodeMode.hardware);
    expect(o.first, EngineKind.media3);
    expect(o.last, EngineKind.mpv);
  });

  test('hardware with AC3 / DTS audio starts on zebff, not plain Media3', () {
    final o = DecodePref.apply(
      AutoEngine.preference(fxActive: false, softAudio: true),
      DecodeMode.hardware,
      softAudio: true,
    );
    expect(o.first, EngineKind.zebff);
    expect(o.indexOf(EngineKind.zebff), lessThan(o.indexOf(EngineKind.media3)));
  });

  test('software puts mpv / FFmpeg first and Media3 last', () {
    final o = DecodePref.apply(base, DecodeMode.software);
    expect(o.first, EngineKind.mpv);
    expect(
      o.indexOf(EngineKind.ffmpeg),
      lessThan(o.indexOf(EngineKind.libvlc)),
    );
    expect(o.last, EngineKind.media3);
  });

  test('no engine is added or removed in any mode', () {
    for (final m in DecodeMode.values) {
      final o = DecodePref.apply(base, m);
      expect(o.length, base.length);
      expect(o.toSet(), base.toSet());
    }
  });

  test('live streams keep their own order', () {
    final live = AutoEngine.preference(fxActive: false, liveStream: true);
    expect(DecodePref.apply(live, DecodeMode.software, liveStream: true), live);
  });

  test('choice is saved, read back and reset by Auto', () async {
    await DecodePref.save(DecodeMode.software);
    expect(await DecodePref.load(), DecodeMode.software);
    await DecodePref.save(DecodeMode.auto);
    expect(await DecodePref.load(), DecodeMode.auto);
  });

  test('unknown stored value falls back to auto', () {
    expect(DecodePref.parse('banana'), DecodeMode.auto);
    expect(DecodePref.parse(null), DecodeMode.auto);
  });

  test('HW+ orders engines like hardware and keeps every engine', () {
    final hw = DecodePref.apply(base, DecodeMode.hardware);
    final plus = DecodePref.apply(base, DecodeMode.hardwarePlus);
    expect(plus, hw);
    expect(DecodeMode.hardwarePlus.prefersHardware, isTrue);
    expect(DecodeMode.software.prefersHardware, isFalse);
  });

  test('HW+ is saved and read back', () async {
    await DecodePref.save(DecodeMode.hardwarePlus);
    expect(await DecodePref.load(), DecodeMode.hardwarePlus);
    await DecodePref.save(DecodeMode.auto);
  });

  test('texts exist for every mode and language', () {
    for (final l in ['en', 'ur', 'hi', 'de']) {
      expect(DecodeText.title(l), isNotEmpty);
      expect(DecodeText.note(l), isNotEmpty);
      for (final m in DecodeMode.values) {
        expect(DecodeText.label(m, l), isNotEmpty);
        expect(DecodeText.sub(m, l), isNotEmpty);
      }
    }
  });
}
