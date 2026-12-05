import 'dart:convert';
import 'dart:io';
import 'cast_v2_models.dart';
import 'dlna_discovery.dart';
import 'tv_session.dart';

class DlnaSession implements TvSession {
  DlnaSession(
    this.device,
    this.endpoint, {
    HttpClient? client,
    this.timeout = const Duration(seconds: 4),
  }) : _client = client ?? HttpClient();
  @override
  final TvDevice device;
  final DlnaEndpoint endpoint;
  final HttpClient _client;
  final Duration timeout;
  Uri? _control;
  @override
  TvProtocol get protocol => TvProtocol.dlna;
  @override
  Set<TvCapability> get capabilities => {
    TvCapability.play,
    TvCapability.pause,
    TvCapability.stop,
    TvCapability.seek,
  };
  @override
  Future<TvResult<void>> connect() async {
    try {
      final q = await _client.getUrl(endpoint.location).timeout(timeout);
      final r = await q.close().timeout(timeout);
      final body = await utf8.decoder.bind(r).join().timeout(timeout);
      final m = RegExp(
        r'<controlURL>([^<]+)</controlURL>',
        caseSensitive: false,
      ).firstMatch(body);
      if (m == null)
        return const TvResult.failure(
          TvError('description', 'AVTransport control URL missing'),
        );
      _control = endpoint.location.resolve(m.group(1)!.trim());
      return const TvResult.success(null);
    } on Object catch (e) {
      return TvResult.failure(
        TvError('connect', 'DLNA connect failed', cause: e),
      );
    }
  }

  Future<TvResult<String>> _soapBody(String action, String args) async {
    final u = _control;
    if (u == null)
      return const TvResult.failure(TvError('not_connected', 'Connect first'));
    try {
      final q = await _client.postUrl(u).timeout(timeout);
      q.headers.set('Content-Type', 'text/xml; charset="utf-8"');
      q.headers.set(
        'SOAPACTION',
        '"urn:schemas-upnp-org:service:AVTransport:1#$action"',
      );
      q.write(
        '<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><u:$action xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">$args</u:$action></s:Body></s:Envelope>',
      );
      final r = await q.close().timeout(timeout);
      final text = await utf8.decoder.bind(r).join().timeout(timeout);
      return r.statusCode < 400
          ? TvResult.success(text)
          : TvResult.failure(TvError('http', 'SOAP status ${r.statusCode}'));
    } on Object catch (e) {
      return TvResult.failure(TvError('soap', 'SOAP failed', cause: e));
    }
  }

  Future<TvResult<void>> _soap(String action, String args) async {
    final u = _control;
    if (u == null)
      return const TvResult.failure(TvError('not_connected', 'Connect first'));
    try {
      final q = await _client.postUrl(u).timeout(timeout);
      q.headers.set('Content-Type', 'text/xml; charset="utf-8"');
      q.headers.set(
        'SOAPACTION',
        '"urn:schemas-upnp-org:service:AVTransport:1#$action"',
      );
      q.write(
        '<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><u:$action xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">$args</u:$action></s:Body></s:Envelope>',
      );
      final r = await q.close().timeout(timeout);
      await r.drain<void>().timeout(timeout);
      return r.statusCode < 400
          ? const TvResult.success(null)
          : TvResult.failure(TvError('http', 'SOAP status ${r.statusCode}'));
    } on Object catch (e) {
      return TvResult.failure(TvError('soap', 'SOAP failed', cause: e));
    }
  }

  @override
  Future<TvResult<void>> play() =>
      _soap('Play', '<InstanceID>0</InstanceID><Speed>1</Speed>');
  @override
  Future<TvResult<void>> pause() =>
      _soap('Pause', '<InstanceID>0</InstanceID>');
  @override
  Future<TvResult<void>> stop() => _soap('Stop', '<InstanceID>0</InstanceID>');
  @override
  Future<TvResult<void>> seek(Duration d) => _soap(
    'Seek',
    '<InstanceID>0</InstanceID><Unit>REL_TIME</Unit><Target>${DlnaTime.format(d)}</Target>',
  );
  @override
  Future<TvResult<void>> setVolume(double v) async => const TvResult.failure(
    TvError('unsupported', 'RenderingControl not yet discovered'),
  );
  @override
  Future<TvResult<void>> setMuted(bool v) async => const TvResult.failure(
    TvError('unsupported', 'RenderingControl not yet discovered'),
  );
  @override
  Future<TvResult<TvPosition>> getPosition() async {
    final info = await _soapBody(
      'GetPositionInfo',
      '<InstanceID>0</InstanceID>',
    );
    if (!info.isSuccess) return TvResult.failure(info.error);
    final text = info.value ?? '';
    final rel = DlnaTime.parse(DlnaTime.tag(text, 'RelTime'));
    if (rel == null)
      return const TvResult.failure(
        TvError('parse', 'TV did not report a playback position'),
      );
    final dur = DlnaTime.parse(DlnaTime.tag(text, 'TrackDuration'));
    var playing = false;
    final st = await _soapBody(
      'GetTransportInfo',
      '<InstanceID>0</InstanceID>',
    );
    if (st.isSuccess)
      playing =
          (DlnaTime.tag(st.value ?? '', 'CurrentTransportState') ?? '')
              .toUpperCase() ==
          'PLAYING';
    return TvResult.success(
      TvPosition(position: rel, duration: dur, isPlaying: playing),
    );
  }

  @override
  Future<void> dispose() async => _client.close(force: true);
}

class DlnaTime {
  /// Reads "H:MM:SS" or "HH:MM:SS(.fff)" from a TV. TVs send NOT_IMPLEMENTED or empty when unknown.
  static Duration? parse(String? v) {
    if (v == null) return null;
    final m = RegExp(
      r'^\s*(\d+):(\d{1,2}):(\d{1,2})(?:\.(\d+))?\s*$',
    ).firstMatch(v);
    if (m == null) return null;
    final ms = m.group(4) == null
        ? 0
        : int.parse(m.group(4)!.padRight(3, '0').substring(0, 3));
    return Duration(
      hours: int.parse(m.group(1)!),
      minutes: int.parse(m.group(2)!),
      seconds: int.parse(m.group(3)!),
      milliseconds: ms,
    );
  }

  /// Text inside <Name>...</Name> of a SOAP reply (namespace prefix allowed), or null.
  static String? tag(String xml, String name) {
    final m = RegExp(
      '<(?:[A-Za-z0-9_]+:)?$name>([^<]*)</(?:[A-Za-z0-9_]+:)?$name>',
      caseSensitive: false,
    ).firstMatch(xml);
    return m?.group(1)?.trim();
  }

  static String format(Duration d) =>
      '${d.inHours.toString().padLeft(2, '0')}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
