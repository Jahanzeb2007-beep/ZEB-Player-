import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/services/cue_parser.dart';

void main() {
  test('Parses CUE sheet tracks and computes track end offsets', () {
    const String cue = '''
REM GENRE Qawwali
REM DATE 1995
PERFORMER "Nusrat"
TITLE "Shahen-Shah"
FILE "album.flac" WAVE
  TRACK 01 AUDIO
    TITLE "Track One"
    INDEX 01 00:00:00
  TRACK 02 AUDIO
    TITLE "Track Two"
    INDEX 01 04:10:00
''';
    final CueSheetData parsed = CueParser.parse(cue);
    expect(parsed.albumTitle, 'Shahen-Shah');
    expect(parsed.year, 1995);
    expect(parsed.tracks.length, 2);
    expect(parsed.tracks[0].end, const Duration(minutes: 4, seconds: 10));
  });
}
