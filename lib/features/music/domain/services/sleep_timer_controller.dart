// =============================================================================
// ZEB Music Module — Sleep Timer State Machine (Minutes / N Songs / Fade-out)
// =============================================================================

enum SleepTimerMode { off, duration, songCount }

class SleepTimerSnapshot {
  final SleepTimerMode mode;
  final Duration remainingTime;
  final int remainingSongs;
  final bool fadeOutLastSong;
  final int fadeDurationSeconds;
  final bool onlyStopMusicInForeground;

  const SleepTimerSnapshot({
    this.mode = SleepTimerMode.off,
    this.remainingTime = Duration.zero,
    this.remainingSongs = 0,
    this.fadeOutLastSong = true,
    this.fadeDurationSeconds = 12,
    this.onlyStopMusicInForeground = true,
  });

  bool get isActive => mode != SleepTimerMode.off;
}

class SleepTimerController {
  SleepTimerMode _mode = SleepTimerMode.off;
  DateTime? _endsAt;
  int _remainingSongs = 0;
  bool fadeOutLastSong = true;
  int fadeDurationSeconds = 12;
  bool onlyStopMusicInForeground = true;
  final List<int> recentMinutePresets = <int>[15, 30, 45, 60];

  SleepTimerSnapshot snapshot({DateTime? now}) {
    if (_mode == SleepTimerMode.duration && _endsAt != null) {
      final DateTime clock = now ?? DateTime.now();
      final Duration rem = _endsAt!.difference(clock);
      return SleepTimerSnapshot(
        mode: _mode,
        remainingTime: rem.isNegative ? Duration.zero : rem,
        remainingSongs: 0,
        fadeOutLastSong: fadeOutLastSong,
        fadeDurationSeconds: fadeDurationSeconds,
        onlyStopMusicInForeground: onlyStopMusicInForeground,
      );
    }
    return SleepTimerSnapshot(
      mode: _mode,
      remainingTime: Duration.zero,
      remainingSongs: _remainingSongs,
      fadeOutLastSong: fadeOutLastSong,
      fadeDurationSeconds: fadeDurationSeconds,
      onlyStopMusicInForeground: onlyStopMusicInForeground,
    );
  }

  void startMinutes(int minutes, {bool fadeOut = true, DateTime? now}) {
    if (minutes <= 0) {
      cancel();
      return;
    }
    final DateTime clock = now ?? DateTime.now();
    _mode = SleepTimerMode.duration;
    _endsAt = clock.add(Duration(minutes: minutes));
    _remainingSongs = 0;
    fadeOutLastSong = fadeOut;

    recentMinutePresets.remove(minutes);
    recentMinutePresets.insert(0, minutes);
    if (recentMinutePresets.length > 5) {
      recentMinutePresets.removeLast();
    }
  }

  void startSongs(int songs, {bool fadeOut = true}) {
    if (songs <= 0) {
      cancel();
      return;
    }
    _mode = SleepTimerMode.songCount;
    _remainingSongs = songs;
    _endsAt = null;
    fadeOutLastSong = fadeOut;
  }

  void cancel() {
    _mode = SleepTimerMode.off;
    _endsAt = null;
    _remainingSongs = 0;
  }

  /// Returns volume multiplier (0.0 .. 1.0) and whether playback should stop now.
  ({bool shouldStop, double volumeMultiplier}) evaluateTick({
    Duration currentTrackRemaining = const Duration(minutes: 5),
    DateTime? now,
  }) {
    if (_mode == SleepTimerMode.off) {
      return (shouldStop: false, volumeMultiplier: 1.0);
    }

    if (_mode == SleepTimerMode.duration && _endsAt != null) {
      final Duration rem = _endsAt!.difference(now ?? DateTime.now());
      if (rem <= Duration.zero) {
        cancel();
        return (shouldStop: true, volumeMultiplier: 0.0);
      }
      if (fadeOutLastSong &&
          rem.inSeconds <= fadeDurationSeconds &&
          fadeDurationSeconds > 0) {
        final double mult =
            (rem.inMilliseconds / (fadeDurationSeconds * 1000.0)).clamp(
              0.05,
              1.0,
            );
        return (shouldStop: false, volumeMultiplier: mult);
      }
      return (shouldStop: false, volumeMultiplier: 1.0);
    }

    if (_mode == SleepTimerMode.songCount) {
      if (_remainingSongs <= 0) {
        cancel();
        return (shouldStop: true, volumeMultiplier: 0.0);
      }
      if (_remainingSongs == 1 &&
          fadeOutLastSong &&
          currentTrackRemaining.inSeconds <= fadeDurationSeconds &&
          fadeDurationSeconds > 0) {
        final double mult =
            (currentTrackRemaining.inMilliseconds /
                    (fadeDurationSeconds * 1000.0))
                .clamp(0.05, 1.0);
        return (shouldStop: false, volumeMultiplier: mult);
      }
    }

    return (shouldStop: false, volumeMultiplier: 1.0);
  }

  /// Call on every natural track completion; returns true if playback must stop now.
  bool onTrackCompleted() {
    if (_mode != SleepTimerMode.songCount) return false;
    _remainingSongs--;
    if (_remainingSongs <= 0) {
      cancel();
      return true;
    }
    return false;
  }
}
