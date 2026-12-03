import 'dart:io';
import 'cast_v2_models.dart';
import 'tv_session.dart';

class RokuEcpSession implements TvSession {
  RokuEcpSession(this.device,
      {HttpClient? client, this.timeout = const Duration(seconds: 4)})
      : _client = client ?? HttpClient();
  @override
  final TvDevice device;
  final HttpClient _client;
  final Duration timeout;
  Uri get _base => Uri(scheme: 'http', host: device.host ?? '', port: 8060);
  @override
  TvProtocol get protocol => TvProtocol.roku;
  @override
  Set<TvCapability> get capabilities => {
        TvCapability.play,
        TvCapability.pause,
        TvCapability.volume,
        TvCapability.mute
      };
  Future<TvResult<void>> _request(String path, {bool get = false}) async {
    try {
      final q = get
          ? await _client.getUrl(_base.resolve(path)).timeout(timeout)
          : await _client.postUrl(_base.resolve(path)).timeout(timeout);
      final r = await q.close().timeout(timeout);
      await r.drain<void>();
      return r.statusCode < 400
          ? const TvResult.success(null)
          : TvResult.failure(TvError('http', 'Roku status ${r.statusCode}'));
    } on Object catch (e) {
      return TvResult.failure(
          TvError('roku_network', 'Roku request failed', cause: e));
    }
  }

  @override
  Future<TvResult<void>> connect() => _request('/query/device-info', get: true);
  Future<TvResult<void>> launchVideo(String url) =>
      _request('/launch/2213?contentID=${Uri.encodeComponent(url)}');
  @override
  Future<TvResult<void>> play() => _request('/keypress/Play');
  @override
  Future<TvResult<void>> pause() => _request('/keypress/Play');
  @override
  Future<TvResult<void>> stop() => _request('/keypress/Back');
  @override
  Future<TvResult<void>> seek(Duration d) async => const TvResult.failure(
      TvError('limited', 'Roku ECP does not expose reliable exact seek'));
  @override
  Future<TvResult<void>> setVolume(double v) =>
      _request(v > 0.5 ? '/keypress/VolumeUp' : '/keypress/VolumeDown');
  @override
  Future<TvResult<void>> setMuted(bool v) => _request('/keypress/VolumeMute');
  @override
  Future<TvResult<TvPosition>> getPosition() async => const TvResult.failure(
      TvError('limited', 'Generic Roku playback position unavailable'));
  @override
  Future<void> dispose() async => _client.close(force: true);
}
