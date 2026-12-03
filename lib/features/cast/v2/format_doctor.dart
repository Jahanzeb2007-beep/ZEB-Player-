import 'cast_v2_models.dart';

class FormatDoctor {
  const FormatDoctor();
  DoctorReport diagnose(MediaFacts f,
      {bool tvSupportsContainer = true,
      bool tvSupportsVideo = true,
      bool tvSupportsAudio = true,
      bool tvCapabilitiesKnown = false}) {
    final c = (f.videoCodec ?? '').toLowerCase(),
        a = (f.audioCodec ?? '').toLowerCase();
    if (!tvSupportsVideo ||
        (!tvCapabilitiesKnown &&
            (c == 'av1' || (c.contains('hevc') && (f.bitDepth ?? 8) > 8))))
      return const DoctorReport(
          verdict: DoctorVerdict.bad,
          path: FormatPath.incompatible,
          reason:
              'The TV may not decode this video codec or bit depth. Choose another device or convert the video.');
    if (!tvSupportsContainer)
      return const DoctorReport(
          verdict: DoctorVerdict.risky,
          path: FormatPath.remux,
          reason:
              'Video may be compatible; remux the container without re-encoding.');
    if (!tvSupportsAudio ||
        {'ac3', 'e-ac3', 'eac3', 'dts', 'truehd', 'flac', 'opus'}.contains(a))
      return const DoctorReport(
          verdict: DoctorVerdict.risky,
          path: FormatPath.audioTranscode,
          reason: 'Audio may need AAC conversion while copying the video.',
          warnings: [
            'Audio conversion support depends on native encoder availability.'
          ]);
    return const DoctorReport(
        verdict: DoctorVerdict.good,
        path: FormatPath.directServe,
        reason:
            'Reported facts look suitable for direct serving; actual TV support is not guaranteed.');
  }
}
