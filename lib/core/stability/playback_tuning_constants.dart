/// Central playback tuning values. Adjust only after measurements on real devices.
class PlaybackTuningConstants {
  PlaybackTuningConstants._();

  // Adaptive demux/readahead buffers (MiB / seconds).
  static const int normalDemuxMb = 64;
  static const int lowRamDemuxMb = 24;
  static const int highRamDemuxMb = 128;
  static const int pressureDemuxMb = 16;
  static const int minDemuxMb = 16;
  static const int maxDemuxMb = 128;
  static const int normalReadaheadSeconds = 20;
  static const int lowRamReadaheadSeconds = 10;
  static const int highRamReadaheadSeconds = 30;
  static const int pressureReadaheadSeconds = 8;

  // Audio / libVLC cache.
  static const double normalAudioBufferSeconds =
      1.0; // 0.5 s was too small: weak phones crackled when the CPU was busy
  static const int normalVlcCachingMs = 1500;
  static const int lowRamVlcCachingMs = 1000;
  static const int highRamVlcCachingMs = 2000;
  static const int pressureVlcCachingMs = 800;

  // Legacy CAM/TS/AVI timestamp and stall watchdog thresholds.
  static const int mpvAutoSyncMs = 30;
  static const int legacyVlcClockJitterMs = 0;
  static const int legacyVlcClockSyncMode = 0;
  static const int playerTickMs = 500;
  static const int startupWaitTicks =
      8; // 8 x 500 ms = 4 s (was 12 s) before the next engine is tried
  static const int softStallTicks =
      5; // 2.5 s frozen: quiet nudge (seek to the same place + play)
  static const int repeatedStallTicks = 10; // 5 s frozen: second nudge
  static const int hardStallTicks =
      16; // 8 s frozen: reopen at the same place (was 15 s)
  static const int audioUnderrunStallTicks = 10;
  static const int mpvRetuneSeconds = 30;
  static const int nativeStatePollMs = 400;

  // Device-pressure decision thresholds.
  static const int lowRamDeviceMb = 2048;
  static const int highRamDeviceMb = 6144;
  static const int lowBatteryPercent = 15;
  static const int tightAvailableRamMb = 300;
  static const int moderateThermalStatus = 2;
  static const int severeThermalStatus = 3;
  static const int constrainedDecoderThreads = 2;
  static const double constrainedBufferMultiplier = 0.5;
  static const double constrainedReadaheadMultiplier = 0.6;
  static const int legacySkipLoopFilter = 4;
}
