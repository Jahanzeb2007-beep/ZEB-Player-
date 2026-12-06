// =============================================================================
// ZEB Music Module — MusicEngineRouter (Pure Dart, Section 5 compliant)
// =============================================================================

import 'package:zeb_player/engines/audio_fx.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/core/music_host.dart';
import '../models/music_models.dart';

class MusicEngineRouter {
  static const Set<String> _media3NativeExtensions = <String>{
    'mp3',
    'm4a',
    'aac',
    'flac',
    'ogg',
    'opus',
    'wav',
    'amr',
    'mid',
    'midi',
  };

  static const Set<String> _ffmpegNeededExtensions = <String>{
    'ape',
    'dsf',
    'dff',
    'wv',
    'tta',
    'mpc',
    'wma',
    'ac3',
    'eac3',
    'dts',
    'truehd',
    'alac',
    'mod',
    'xm',
    'it',
    's3m',
  };

  /// Pure routing function matching Section 5:
  /// - Internet radio / user-pasted stream URL -> libvlc -> ffmpeg -> mpv -> media3 -> system
  /// - AudioFx.active (EQ/Bass/Preamp/Limiter/Virtualizer/AutoLevel/Denoise) -> ffmpeg -> mpv (unless platform AudioEffect session active)
  /// - Formats Media3 cannot decode (APE/DSF/WV/TTA/MPC/WMA/AC3/DTS/TrueHD/some ALAC) -> zebff -> ffmpeg -> mpv -> libvlc -> system
  /// - Normal local audio -> media3 -> zebff -> ffmpeg -> mpv -> libvlc -> system
  /// - Low RAM (<= 2GB) / battery saver / hot phone -> prefers media3 first unless format/AudioFx requires software engine, and degrades Crossfade to Gapless.
  static MusicEngineDecision plan({
    required SongItem song,
    required AudioFx fx,
    required Set<EngineKind> availableEngines,
    required PowerSnapshot power,
    DecodePref decodePref = DecodePref.auto,
    bool isNetworkStream = false,
    bool crossfadeRequested = false,
    bool platformAudioEffectSupported = false,
    EngineKind? rememberedGood,
    Set<EngineKind> knownBad = const <EngineKind>{},
  }) {
    final String ext = song.extension;
    final bool needsFfmpegCodec =
        _ffmpegNeededExtensions.contains(ext) ||
        (ext == 'm4a' &&
            song.codec.toLowerCase() == 'alac' &&
            power.isLowRam == false &&
            false);

    bool crossfadeDegraded = false;
    String? degradationNotice;
    if (crossfadeRequested && power.isConstrained) {
      crossfadeDegraded = true;
      degradationNotice =
          'Crossfade switched to gapless playback to protect battery and memory on this device.';
    }

    List<EngineKind> baseOrder;
    String reason;

    if (isNetworkStream) {
      baseOrder = <EngineKind>[
        EngineKind.libvlc,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.media3,
        EngineKind.system,
      ];
      reason =
          'User-started stream: libVLC network/live-stream engine selected first.';
    } else if (fx.active) {
      if (platformAudioEffectSupported &&
          _media3NativeExtensions.contains(ext) &&
          !fx.denoise &&
          !fx.autoLevel &&
          !fx.trimSilence &&
          !fx.mono &&
          !fx.swapChannels &&
          fx.balance.abs() < 0.02 &&
          decodePref != DecodePref.preferSoftware) {
        baseOrder = <EngineKind>[
          EngineKind.media3,
          EngineKind.ffmpeg,
          EngineKind.mpv,
          EngineKind.zebff,
          EngineKind.system,
        ];
        reason =
            'Light EQ routed to Media3 hardware path with Android platform AudioEffect session.';
      } else {
        baseOrder = <EngineKind>[
          EngineKind.ffmpeg,
          EngineKind.mpv,
          if (!needsFfmpegCodec) EngineKind.media3,
          EngineKind.zebff,
          EngineKind.libvlc,
          EngineKind.system,
        ];
        reason =
            'Audio Studio effects active: libmpv/FFmpeg engine required for DSP filter chain.';
      }
    } else if (needsFfmpegCodec || !_media3NativeExtensions.contains(ext)) {
      baseOrder = <EngineKind>[
        EngineKind.zebff,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.libvlc,
        EngineKind.media3,
        EngineKind.system,
      ];
      reason =
          '${ext.toUpperCase()} is outside Android Media3 native decoders; routing to ZEB FFmpeg/libmpv.';
    } else {
      baseOrder = <EngineKind>[
        EngineKind.media3,
        EngineKind.zebff,
        EngineKind.ffmpeg,
        EngineKind.mpv,
        EngineKind.libvlc,
        EngineKind.system,
      ];
      reason = power.isConstrained
          ? '${ext.toUpperCase()}: Media3 hardware/offload prioritized for low RAM / battery saver.'
          : '${ext.toUpperCase()}: Media3 hardware/offload decoding selected for lowest power and native gapless.';
    }

    // Apply user DecodePref override last (except when AudioFx strictly forces libmpv)
    if (!fx.active && !isNetworkStream) {
      if (decodePref == DecodePref.preferSoftware) {
        baseOrder = <EngineKind>[
          EngineKind.mpv,
          EngineKind.ffmpeg,
          EngineKind.zebff,
          EngineKind.libvlc,
          EngineKind.media3,
          EngineKind.system,
        ];
        reason =
            'User preference: Software decoding (libmpv/FFmpeg) prioritized.';
      } else if (decodePref == DecodePref.preferHardware && !needsFfmpegCodec) {
        baseOrder = <EngineKind>[
          EngineKind.media3,
          EngineKind.zebff,
          EngineKind.ffmpeg,
          EngineKind.mpv,
          EngineKind.libvlc,
          EngineKind.system,
        ];
        reason = 'User preference: Hardware decoding (Media3) prioritized.';
      }
    }

    // Filter to available engines and remove knownBad unless all fail
    final List<EngineKind> filtered = baseOrder
        .where(
          (EngineKind k) =>
              availableEngines.contains(k) && !knownBad.contains(k),
        )
        .toList();

    // A normal local song always starts on the instant Android decoder: an old "libmpv/libVLC
    // worked" memory must not put a slower engine in front of it.
    final bool ignoreMemory =
        !fx.active &&
        !isNetworkStream &&
        !needsFfmpegCodec &&
        _media3NativeExtensions.contains(ext) &&
        decodePref != DecodePref.preferSoftware &&
        (rememberedGood == EngineKind.ffmpeg ||
            rememberedGood == EngineKind.mpv ||
            rememberedGood == EngineKind.libvlc);

    if (rememberedGood != null &&
        !ignoreMemory &&
        availableEngines.contains(rememberedGood) &&
        !knownBad.contains(rememberedGood) &&
        (!fx.active ||
            rememberedGood == EngineKind.ffmpeg ||
            rememberedGood == EngineKind.mpv)) {
      filtered.remove(rememberedGood);
      filtered.insert(0, rememberedGood);
    }

    if (filtered.isEmpty) {
      final List<EngineKind> fallback = baseOrder
          .where(availableEngines.contains)
          .toList();
      return MusicEngineDecision(
        order: fallback.isNotEmpty ? fallback : <EngineKind>[EngineKind.system],
        reason: reason,
        crossfadeDegradedToGapless: crossfadeDegraded,
        degradationNotice: degradationNotice,
      );
    }

    return MusicEngineDecision(
      order: filtered,
      reason: reason,
      crossfadeDegradedToGapless: crossfadeDegraded,
      degradationNotice: degradationNotice,
    );
  }
}
