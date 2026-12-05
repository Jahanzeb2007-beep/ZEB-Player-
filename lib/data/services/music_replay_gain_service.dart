// =============================================================================
// ZEB Music Module — ReplayGain Background Scanner & Local JSON Persistence
// =============================================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../features/music/domain/models/music_models.dart';
import 'music_channel.dart';

class ReplayGainScanProgress {
  final int done;
  final int total;
  final String currentTitle;
  final bool cancelled;

  const ReplayGainScanProgress({
    required this.done,
    required this.total,
    required this.currentTitle,
    this.cancelled = false,
  });
}

class MusicReplayGainService {
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    unawaited(MusicChannel.cancelReplayGain());
  }

  /// Scans a list of songs sequentially in native Android background decoder
  /// (MediaExtractor + MediaCodec PCM RMS loudness estimate relative to -18 LUFS/dBFS ref).
  Future<Map<String, ({double gainDb, double peak})>> scanSongs(
    List<SongItem> songs, {
    void Function(ReplayGainScanProgress)? onProgress,
  }) async {
    _cancelled = false;
    final Map<String, ({double gainDb, double peak})> out =
        <String, ({double gainDb, double peak})>{};

    for (int i = 0; i < songs.length; i++) {
      if (_cancelled) {
        onProgress?.call(
          ReplayGainScanProgress(
            done: i,
            total: songs.length,
            currentTitle: '',
            cancelled: true,
          ),
        );
        break;
      }

      final SongItem s = songs[i];
      onProgress?.call(
        ReplayGainScanProgress(
          done: i,
          total: songs.length,
          currentTitle: s.title,
        ),
      );

      final ({bool ok, double trackGainDb, double trackPeak}) res =
          await MusicChannel.computeReplayGain(path: s.path, uri: s.uri);
      if (res.ok) {
        out[s.mediaKey] = (gainDb: res.trackGainDb, peak: res.trackPeak);
      } else {
        debugPrint('ReplayGain skipped for ${s.fileName}');
      }
    }

    onProgress?.call(
      ReplayGainScanProgress(
        done: _cancelled ? out.length : songs.length,
        total: songs.length,
        currentTitle: '',
        cancelled: _cancelled,
      ),
    );

    return out;
  }
}
