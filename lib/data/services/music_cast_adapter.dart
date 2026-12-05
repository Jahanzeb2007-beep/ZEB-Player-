// =============================================================================
// ZEB Music - Cast adapter. All Cast calls for music live in this one file and go
// through main's real CastController (Chromecast, DLNA, Kodi, Roku, browser).
// Casting stays OFF until the user taps the Cast button.
// =============================================================================

import '../../core/music_host.dart' show MusicPower;
import '../../features/cast/cast_controller.dart';
import '../../features/cast/cast_models.dart';
import '../../features/music/domain/models/music_models.dart';
import 'music_network_gateway.dart';

export '../../features/cast/cast_models.dart' show CastDevice;

class MusicCastAdapter {
  CastController get _cast => CastController.instance;

  List<CastDevice> get devices => _cast.devices;
  CastDevice? get activeDevice => _cast.device;
  bool get isConnected => _cast.connected;

  /// Starts a scan and waits a few seconds for TVs / speakers to answer.
  Future<List<CastDevice>> discoverDevices() async {
    await MusicPower.refresh();
    await _cast.startScan();
    for (var i = 0; i < 8 && _cast.devices.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return _cast.devices;
  }

  Future<bool> connectAndCastSong({
    required CastDevice device,
    required SongItem song,
    required Duration position,
  }) async {
    MusicNetworkGateway.instance.recordLocalCastSession(device.name);
    return _cast.connectTo(
      device,
      video: song.toVideo(),
      start: position,
      subsOn: false,
    );
  }

  Future<bool> castSongOnActive({
    required SongItem song,
    Duration position = Duration.zero,
  }) async {
    if (!_cast.connected) return false;
    return _cast.loadVideo(song.toVideo(), start: position, subsOn: false);
  }

  Future<void> play() async {
    if (_cast.status.state != CastPlayerState.playing) await _cast.togglePlay();
  }

  Future<void> pause() async {
    if (_cast.status.state == CastPlayerState.playing) await _cast.togglePlay();
  }

  Future<void> seek(Duration to) => _cast.seekTo(to);
  Future<void> setVolume(double v) => _cast.setVolume(v.clamp(0.0, 1.0));
  Future<void> disconnect() => _cast.disconnect();
}
