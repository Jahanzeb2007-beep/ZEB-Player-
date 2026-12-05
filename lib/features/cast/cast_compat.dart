import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart' show Video;

enum CastFit { good, risky, bad }

enum CastNote { container, video, audio, hdr, size, remoteNote }

/// Tells the owner BEFORE casting whether a Chromecast is likely to play this file.
/// A Chromecast decodes the video itself; the phone only sends the file. ZEB Player cannot
/// convert a file on the fly, so an unsupported format is reported, not hidden.
class CastCompat {
  const CastCompat(this.fit, this.notes);
  final CastFit fit;
  final List<CastNote> notes;

  static const _badExt = {
    'avi',
    'wmv',
    'flv',
    'mpg',
    'mpeg',
    'vob',
    'rm',
    'rmvb',
    'asf',
    'divx',
  };
  static const _riskyExt = {'ts', 'm2ts', 'mts', '3gp', 'mov'};

  static CastCompat check(Video v, VideoProfile p) {
    final notes = <CastNote>[];
    var bad = false, risky = false;
    final name = (v.path.isNotEmpty ? v.path : v.name).toLowerCase();
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1);
    if (_badExt.contains(ext)) {
      bad = true;
      notes.add(CastNote.container);
    } else if (_riskyExt.contains(ext)) {
      risky = true;
      notes.add(CastNote.container);
    }
    final vm = p.videoMime.toLowerCase();
    if (vm.contains('mp4v') ||
        vm.contains('h263') ||
        vm.contains('wmv') ||
        vm.contains('vc1') ||
        vm.contains('mpeg2') ||
        vm.contains('x-flv')) {
      bad = true;
      notes.add(CastNote.video);
    } else if (vm.contains('hevc') ||
        vm.contains('av01') ||
        vm.contains('av1')) {
      risky = true; // only some Chromecasts / Google TV models decode these
      notes.add(CastNote.video);
    }
    final am = p.audioMime.toLowerCase();
    if (am.contains('dts') ||
        am.contains('true-hd') ||
        am.contains('truehd') ||
        am.contains('vnd.dts')) {
      bad = true;
      notes.add(CastNote.audio);
    } else if (am.contains('ac3') ||
        am.contains('eac3') ||
        am.contains('ac-3')) {
      risky = true;
      notes.add(CastNote.audio);
    }
    if (p.hdr.toUpperCase() != 'SDR' && p.hdr.isNotEmpty) {
      risky = true;
      notes.add(CastNote.hdr);
    }
    if (p.width > 1920 || p.height > 1920) {
      risky = true;
      notes.add(CastNote.size);
    }
    return CastCompat(
      bad ? CastFit.bad : (risky ? CastFit.risky : CastFit.good),
      notes,
    );
  }
}
