// ZEB Player - a pretend DLNA/UPnP TV that runs on localhost and acts out one TvProfile.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'tv_profiles.dart';

class MockTv {
  MockTv(this.profile);

  final TvProfile profile;
  HttpServer? _srv;
  String state = 'STOPPED';
  String uri = '';
  String didl = '';
  bool gotStopBeforeUri = false;
  int posSec = 0;
  final List<String> actions = <String>[];
  final List<String> problems = <String>[];

  int get port => _srv!.port;
  String get base => 'http://127.0.0.1:$port';
  String get avControl => profile.has('absoluteControlUrl')
      ? '$base/ctl/AVT'
      : profile.has('relativeControlUrl')
      ? 'ctl/AVT'
      : '/ctl/AVT';

  Future<void> start() async {
    _srv = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _srv!.listen(_handle, onError: (_) {});
  }

  Future<void> stop() async {
    try {
      await _srv?.close(force: true);
    } on Object catch (caught) {
      stderr.writeln('cleanup ignored: $caught');
    }
  }

  String get descriptionXml =>
      '<?xml version="1.0"?><root xmlns="urn:schemas-upnp-org:device-1-0"><device>'
      '<deviceType>urn:schemas-upnp-org:device:MediaRenderer:1</deviceType>'
      '<friendlyName>${profile.brand} ${profile.tier}</friendlyName><serviceList>'
      '<service><serviceType>urn:schemas-upnp-org:service:AVTransport:1</serviceType>'
      '<controlURL>$avControl</controlURL></service>'
      '${profile.has('noRenderingControl') ? '' : '<service><serviceType>urn:schemas-upnp-org:service:RenderingControl:1</serviceType><controlURL>/ctl/RC</controlURL></service>'}'
      '</serviceList></device></root>';

  Future<void> _handle(HttpRequest r) async {
    if (profile.delayMs > 0)
      await Future<void>.delayed(Duration(milliseconds: profile.delayMs));
    final HttpResponse res = r.response;
    try {
      if (r.method == 'GET' &&
          (r.uri.path == '/' || r.uri.path.endsWith('desc.xml'))) {
        res.headers.contentType = ContentType('text', 'xml', charset: 'utf-8');
        res.write(descriptionXml);
        await res.close();
        return;
      }
      if (r.method != 'POST') {
        res.statusCode = 404;
        await res.close();
        return;
      }
      final String body = await utf8.decoder.bind(r).join();
      final String action = (r.headers.value('soapaction') ?? '')
          .replaceAll('"', '')
          .split('#')
          .last;
      if (!(r.headers.contentType?.mimeType ?? '').contains('xml'))
        problems.add('Content-Type was not xml for $action');
      if (!(r.headers.value('soapaction') ?? '').startsWith('"'))
        problems.add('SOAPAction was not quoted for $action');
      actions.add(action);

      if (r.uri.path.endsWith('/RC')) {
        res.headers.contentType = ContentType('text', 'xml', charset: 'utf-8');
        res.write(
          _envelope(
            'RenderingControl',
            action,
            '<CurrentVolume>30</CurrentVolume>',
          ),
        );
        await res.close();
        return;
      }
      String inner = '';
      switch (action) {
        case 'Stop':
          state = 'STOPPED';
          gotStopBeforeUri = true;
          break;
        case 'SetAVTransportURI':
          if (profile.has('stopBeforeSetUri') && !gotStopBeforeUri)
            return _fault(res, 701, 'Transition not available');
          uri = _tag(body, 'CurrentURI');
          didl = _unescape(_tag(body, 'CurrentURIMetaData'));
          final String mime =
              RegExp(
                r'protocolInfo="http-get:\*:([^:]+):',
              ).firstMatch(didl)?.group(1) ??
              '';
          if (uri.isEmpty) return _fault(res, 402, 'Invalid args');
          if (!didl.contains('<DIDL-Lite')) problems.add('DIDL-Lite missing');
          if (profile.has('strictMime') && !_mimeOk(mime))
            return _fault(res, 714, 'Illegal MIME-type');
          break;
        case 'Play':
          if (uri.isEmpty) return _fault(res, 701, 'No media');
          state = 'PLAYING';
          break;
        case 'Pause':
          state = 'PAUSED_PLAYBACK';
          break;
        case 'Seek':
          if (profile.has('noOptionalAction'))
            return _fault(res, 401, 'Invalid Action');
          final String t = _tag(body, 'Target');
          if (!RegExp(r'^\d+:\d\d:\d\d').hasMatch(t))
            problems.add('Seek target "$t" is not H:MM:SS');
          posSec = 0;
          break;
        case 'GetTransportInfo':
          inner =
              '<CurrentTransportState>$state</CurrentTransportState><CurrentTransportStatus>OK</CurrentTransportStatus><CurrentSpeed>1</CurrentSpeed>';
          break;
        case 'GetPositionInfo':
          inner = profile.has('relTimeNotImplemented')
              ? '<RelTime>NOT_IMPLEMENTED</RelTime><TrackDuration>NOT_IMPLEMENTED</TrackDuration>'
              : '<RelTime>0:00:0${posSec % 10}</RelTime><TrackDuration>0:10:00</TrackDuration>';
          break;
        default:
          return _fault(res, 401, 'Invalid Action');
      }
      res.headers.contentType = ContentType('text', 'xml', charset: 'utf-8');
      res.write(_envelope('AVTransport', action, inner));
      await res.close();
    } on Object catch (_) {
      try {
        await res.close();
      } on Object catch (caught) {
        stderr.writeln('cleanup ignored: $caught');
      }
    }
  }

  bool _mimeOk(String mime) {
    final String m = mime.toLowerCase();
    if (m.startsWith('audio/')) return true;
    if (m.contains('mp4') || m.contains('mpegurl')) return true;
    if (m.contains('matroska')) return profile.containers.contains('mkv');
    if (m.contains('webm')) return profile.containers.contains('webm');
    return false;
  }

  String _envelope(String service, String action, String inner) {
    final bool p = profile.has('prefixedReply');
    final bool up = profile.has('upperCaseTags');
    final String tag = up
        ? '${action}Response'.toUpperCase()
        : '${action}Response';
    return '<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>'
        '<${p ? 'u:' : ''}$tag xmlns${p ? ':u' : ''}="urn:schemas-upnp-org:service:$service:1">$inner</${p ? 'u:' : ''}$tag>'
        '</s:Body></s:Envelope>';
  }

  Future<void> _fault(HttpResponse res, int code, String text) async {
    res.statusCode = 500;
    res.headers.contentType = ContentType('text', 'xml', charset: 'utf-8');
    res.write(
      '<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body><s:Fault>'
      '<faultcode>s:Client</faultcode><faultstring>UPnPError</faultstring><detail><UPnPError><errorCode>$code</errorCode>'
      '<errorDescription>$text</errorDescription></UPnPError></detail></s:Fault></s:Body></s:Envelope>',
    );
    await res.close();
  }

  static String _tag(String xml, String name) =>
      RegExp(
        '<$name[^>]*>(.*?)</$name>',
        dotAll: true,
      ).firstMatch(xml)?.group(1)?.trim() ??
      '';

  static String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}
