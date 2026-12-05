import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';
import 'package:zeb_player/features/music/domain/services/smart_playlist_evaluator.dart';

void main() {
  final DateTime now = DateTime(2026, 5, 10, 12, 0);

  test('Evaluates lossless + rating rule and listening streaks', () {
    final List<SongItem> lib = <SongItem>[
      const SongItem(
        mediaKey: '1',
        uri: '',
        path: '',
        fileName: '',
        folderPath: '',
        folderName: '',
        title: 'FLAC Hit',
        isLossless: true,
        rating: 4.5,
      ),
      const SongItem(
        mediaKey: '2',
        uri: '',
        path: '',
        fileName: '',
        folderPath: '',
        folderName: '',
        title: 'MP3 Low',
        isLossless: false,
        rating: 2.0,
      ),
    ];

    const SmartRuleSet rule = SmartRuleSet(
      id: 'r1',
      name: 'Lossless 4+',
      conditions: <SmartRuleCondition>[
        SmartRuleCondition(field: SmartField.isLossless, op: SmartOp.isTrue),
        SmartRuleCondition(
          field: SmartField.rating,
          op: SmartOp.greaterThan,
          value: '4',
        ),
      ],
    );
    final List<SongItem> matched = SmartPlaylistEvaluator.evaluate(
      rule,
      lib,
      now: now,
    );
    expect(matched.length, 1);
    expect(matched.first.mediaKey, '1');

    final List<PlayLogEntry> logs = <PlayLogEntry>[
      PlayLogEntry(
        mediaKey: '1',
        playedAtMs: now.millisecondsSinceEpoch,
        listenedMs: 60000,
      ),
      PlayLogEntry(
        mediaKey: '1',
        playedAtMs: now
            .subtract(const Duration(days: 1))
            .millisecondsSinceEpoch,
        listenedMs: 60000,
      ),
    ];
    expect(
      SmartPlaylistEvaluator.calculateListeningStreakDays(logs, now: now),
      2,
    );
  });
}
