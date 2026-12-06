import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/stability/ignored_error.dart';
import '../../engines/player_engine.dart' show Video;
import '../cast/dlna_discovery.dart' show DlnaDiscovery;
import '../player/player_screen.dart';

/// A DLNA / UPnP media server on the Wi-Fi (a PC with Plex / Jellyfin / Windows Media sharing,
/// a NAS, a router with a USB disk, another phone ...).
class DlnaServer {
  const DlnaServer({
    required this.id,
    required this.name,
    required this.controlUrl,
    required this.serviceType,
  });
  final String id;
  final String name;

  /// Where the "Browse" request is sent (ContentDirectory service).
  final String controlUrl;

  /// e.g. urn:schemas-upnp-org:service:ContentDirectory:1
  final String serviceType;
}

/// One thing inside a server: a folder, a video or a song.
class DlnaEntry {
  const DlnaEntry({
    required this.id,
    required this.title,
    required this.isFolder,
    this.url = '',
    this.mime = '',
    this.size = 0,
    this.durationMs = 0,
    this.isAudio = false,
  });
  final String id;
  final String title;
  final bool isFolder;
  final String url;
  final String mime;
  final int size;
  final int durationMs;
  final bool isAudio;

  bool get playable => !isFolder && url.isNotEmpty;
}

/// Pure-Dart UPnP ContentDirectory client (no plugin). Reading only: ZEB never changes anything
/// on the server, it just lists the folders and plays a file straight from the server.
class DlnaBrowser {
  DlnaBrowser._();

  // ------------------------------------------------------------ pieces (testable)

  static String searchMessage() =>
      'M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: "ssdp:discover"\r\nMX: 2\r\n'
      'ST: urn:schemas-upnp-org:device:MediaServer:1\r\n\r\n';

  static String _tag(String xml, String name) {
    final m = RegExp(
      '<$name[^>]*>(.*?)</$name>',
      dotAll: true,
      caseSensitive: false,
    ).firstMatch(xml);
    return m == null ? '' : unescape(m.group(1)!.trim());
  }

  static String unescape(String s) {
    String t = s.trim();
    if (t.startsWith('<![CDATA[') && t.endsWith(']]>')) {
      return t.substring(9, t.length - 3);
    }
    t = t
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&amp;', '&');
    return t;
  }

  /// A device description -> a server, or null when it has no ContentDirectory service.
  static DlnaServer? parseDescription(String xml, String location) {
    final Uri base = Uri.parse(location);
    final String urlBase = _tag(xml, 'URLBase');
    final Uri root = urlBase.isNotEmpty ? (Uri.tryParse(urlBase) ?? base) : base;
    String control = '', type = '';
    for (final m in RegExp(
      '<service>(.*?)</service>',
      dotAll: true,
      caseSensitive: false,
    ).allMatches(xml)) {
      final String block = m.group(1)!;
      final String st = _tag(block, 'serviceType');
      if (!st.contains('ContentDirectory')) continue;
      final String c = _tag(block, 'controlURL');
      if (c.isEmpty) continue;
      control = root.resolve(c).toString();
      type = st;
      break;
    }
    if (control.isEmpty) return null;
    final String name = _tag(xml, 'friendlyName');
    final String udn = _tag(xml, 'UDN');
    return DlnaServer(
      id: udn.isNotEmpty ? udn : base.host,
      name: name.isNotEmpty ? name : base.host,
      controlUrl: control,
      serviceType: type,
    );
  }

  static String browseEnvelope(
    String serviceType,
    String objectId,
    int start,
    int count,
  ) {
    final String id = objectId
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    return '<?xml version="1.0" encoding="utf-8"?>'
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
        's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body>'
        '<u:Browse xmlns:u="$serviceType">'
        '<ObjectID>$id</ObjectID>'
        '<BrowseFlag>BrowseDirectChildren</BrowseFlag>'
        '<Filter>*</Filter>'
        '<StartingIndex>$start</StartingIndex>'
        '<RequestedCount>$count</RequestedCount>'
        '<SortCriteria></SortCriteria>'
        '</u:Browse></s:Body></s:Envelope>';
  }

  /// The DIDL-Lite text inside a Browse answer ('' when there is none).
  static String extractResult(String soap) {
    final m = RegExp(
      '<Result[^>]*>(.*?)</Result>',
      dotAll: true,
      caseSensitive: false,
    ).firstMatch(soap);
    return m == null ? '' : unescape(m.group(1)!);
  }

  static int numberReturned(String soap) =>
      int.tryParse(_tag(soap, 'NumberReturned')) ?? 0;
  static int totalMatches(String soap) =>
      int.tryParse(_tag(soap, 'TotalMatches')) ?? 0;

  static String? _attr(String attrs, String name) {
    final m = RegExp('(?:^|\\s)$name="([^"]*)"').firstMatch(attrs);
    return m == null ? null : unescape(m.group(1)!);
  }

  /// "0:42:10.000" -> milliseconds.
  static int parseDuration(String? d) {
    if (d == null || d.isEmpty) return 0;
    final List<String> p = d.split(':');
    if (p.length != 3) return 0;
    final int h = int.tryParse(p[0]) ?? 0;
    final int m = int.tryParse(p[1]) ?? 0;
    final double s = double.tryParse(p[2]) ?? 0;
    return ((h * 3600 + m * 60 + s) * 1000).round();
  }

  /// Folders and playable files from a DIDL-Lite document. Pictures are left out.
  static List<DlnaEntry> parseDidl(String didl) {
    final List<DlnaEntry> out = <DlnaEntry>[];
    for (final m in RegExp(
      r'<container\b([^>]*)>(.*?)</container>',
      dotAll: true,
      caseSensitive: false,
    ).allMatches(didl)) {
      final String id = _attr(m.group(1)!, 'id') ?? '';
      if (id.isEmpty) continue;
      final String title = _tag(m.group(2)!, 'dc:title');
      out.add(DlnaEntry(id: id, title: title.isEmpty ? id : title, isFolder: true));
    }
    for (final m in RegExp(
      r'<item\b([^>]*)>(.*?)</item>',
      dotAll: true,
      caseSensitive: false,
    ).allMatches(didl)) {
      final String id = _attr(m.group(1)!, 'id') ?? '';
      final String body = m.group(2)!;
      if (id.isEmpty) continue;
      final String cls = _tag(body, 'upnp:class').toLowerCase();
      if (cls.contains('imageitem') || cls.contains('photo')) continue;
      String url = '', mime = '', dur = '';
      int size = 0;
      bool picked = false;
      for (final r in RegExp(
        r'<res\b([^>]*)>(.*?)</res>',
        dotAll: true,
        caseSensitive: false,
      ).allMatches(body)) {
        final String attrs = r.group(1)!;
        final String proto = _attr(attrs, 'protocolInfo') ?? '';
        final String u = unescape(r.group(2)!);
        if (!u.startsWith('http')) continue;
        final bool media =
            proto.contains(':video/') ||
            proto.contains(':audio/') ||
            proto.contains('application/');
        if (picked && !media) continue;
        if (url.isEmpty || (media && !picked)) {
          url = u;
          final List<String> pp = proto.split(':');
          mime = pp.length >= 3 ? pp[2] : '';
          size = int.tryParse(_attr(attrs, 'size') ?? '') ?? 0;
          dur = _attr(attrs, 'duration') ?? '';
          picked = media;
        }
      }
      if (url.isEmpty) continue;
      final bool audio = cls.contains('audioitem') || mime.startsWith('audio/');
      final String title = _tag(body, 'dc:title');
      out.add(
        DlnaEntry(
          id: id,
          title: title.isEmpty ? id : title,
          isFolder: false,
          url: url,
          mime: mime,
          size: size,
          durationMs: parseDuration(dur),
          isAudio: audio,
        ),
      );
    }
    return out;
  }

  // ------------------------------------------------------------ network

  static Future<String?> _get(String url) async {
    final HttpClient c = HttpClient()
      ..connectionTimeout = const Duration(seconds: 4);
    try {
      final HttpClientRequest req = await c
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 4));
      final HttpClientResponse res = await req.close().timeout(
        const Duration(seconds: 4),
      );
      if (res.statusCode != 200) return null;
      final List<int> bytes = await res
          .fold<List<int>>(<int>[], (List<int> a, List<int> b) => a..addAll(b))
          .timeout(const Duration(seconds: 6));
      return utf8.decode(bytes, allowMalformed: true);
    } on Object catch (_) {
      return null;
    } finally {
      c.close(force: true);
    }
  }

  static Future<String?> _soap(DlnaServer s, String body) async {
    final HttpClient c = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final HttpClientRequest req = await c
          .postUrl(Uri.parse(s.controlUrl))
          .timeout(const Duration(seconds: 6));
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'text/xml; charset="utf-8"',
      );
      req.headers.set(
        'SOAPACTION',
        '"${s.serviceType}#Browse"',
        preserveHeaderCase: true,
      );
      req.add(utf8.encode(body));
      final HttpClientResponse res = await req.close().timeout(
        const Duration(seconds: 10),
      );
      final List<int> bytes = await res
          .fold<List<int>>(<int>[], (List<int> a, List<int> b) => a..addAll(b))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return utf8.decode(bytes, allowMalformed: true);
    } on Object catch (_) {
      return null;
    } finally {
      c.close(force: true);
    }
  }

  /// The children of [objectId] ('0' = the top of the server). Null when the server did not answer.
  static Future<List<DlnaEntry>?> browse(
    DlnaServer s,
    String objectId,
  ) async {
    const int page = 200;
    final List<DlnaEntry> all = <DlnaEntry>[];
    int start = 0;
    while (start < 2000) {
      final String? soap = await _soap(
        s,
        browseEnvelope(s.serviceType, objectId, start, page),
      );
      if (soap == null) return all.isEmpty ? null : all;
      all.addAll(parseDidl(extractResult(soap)));
      final int got = numberReturned(soap);
      final int total = totalMatches(soap);
      start += got;
      if (got <= 0) break;
      if (total > 0 && start >= total) break;
      if (total == 0 && got < page) break;
    }
    return all;
  }

  static Future<DlnaServer?> describe(String location) async {
    final String? xml = await _get(location);
    if (xml == null) return null;
    return parseDescription(xml, location);
  }
}

/// Looks for media servers on the Wi-Fi for a few seconds (SSDP), then stops by itself.
class DlnaServerFinder {
  RawDatagramSocket? _sock;
  Timer? _resend, _stopTimer;
  final Set<String> _locations = <String>{};
  final Map<String, DlnaServer> _found = <String, DlnaServer>{};
  final StreamController<List<DlnaServer>> _ctl =
      StreamController<List<DlnaServer>>.broadcast();

  Stream<List<DlnaServer>> get stream => _ctl.stream;
  List<DlnaServer> get servers => _found.values.toList();

  Future<void> start({
    Duration duration = const Duration(seconds: 8),
    VoidCallback? onDone,
  }) async {
    await stop();
    _locations.clear();
    _found.clear();
    try {
      final RawDatagramSocket s = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );
      _sock = s;
      s.multicastHops = 2;
      s.listen((RawSocketEvent ev) {
        if (ev != RawSocketEvent.read) return;
        Datagram? d;
        while ((d = s.receive()) != null) {
          final String? loc = DlnaDiscovery.parseLocation(
            utf8.decode(d!.data, allowMalformed: true),
          );
          if (loc != null && _locations.add(loc)) unawaited(_describe(loc));
        }
      }, onError: (_) {});
      void ask() {
        try {
          s.send(
            utf8.encode(DlnaBrowser.searchMessage()),
            InternetAddress('239.255.255.250'),
            1900,
          );
        } on Object catch (caught) {
          ignoredError('dlna_browser.ask', caught);
        }
      }

      ask();
      _resend = Timer.periodic(const Duration(seconds: 2), (_) => ask());
    } on Object catch (caught) {
      ignoredError('dlna_browser.start', caught);
    }
    _stopTimer = Timer(duration, () async {
      await stop();
      onDone?.call();
    });
  }

  Future<void> _describe(String location) async {
    final DlnaServer? d = await DlnaBrowser.describe(location);
    if (d == null) return;
    _found[d.id] = d;
    if (!_ctl.isClosed) _ctl.add(servers);
  }

  Future<void> stop() async {
    _resend?.cancel();
    _resend = null;
    _stopTimer?.cancel();
    _stopTimer = null;
    _sock?.close();
    _sock = null;
  }

  Future<void> dispose() async {
    await stop();
    await _ctl.close();
  }
}

String _tr(BuildContext c, String en, String ur, String hi) {
  final String code = Localizations.localeOf(c).languageCode;
  return code == 'ur' ? ur : (code == 'hi' ? hi : en);
}

class _Level {
  const _Level(this.objectId, this.title);
  final String objectId;
  final String title;
}

/// "Local network" tab body: pick a DLNA / UPnP server, open its folders, tap a video to play it.
/// No Scaffold of its own (it lives inside the Network tab).
class DlnaBrowserView extends StatefulWidget {
  const DlnaBrowserView({super.key});

  @override
  State<DlnaBrowserView> createState() => _DlnaBrowserViewState();
}

class _DlnaBrowserViewState extends State<DlnaBrowserView> {
  final DlnaServerFinder _finder = DlnaServerFinder();
  StreamSubscription<List<DlnaServer>>? _sub;
  List<DlnaServer> _servers = <DlnaServer>[];
  bool _scanning = false;

  DlnaServer? _server;
  final List<_Level> _path = <_Level>[];
  List<DlnaEntry> _entries = <DlnaEntry>[];
  bool _loading = false, _failed = false;

  @override
  void initState() {
    super.initState();
    _sub = _finder.stream.listen((List<DlnaServer> v) {
      if (mounted) setState(() => _servers = v);
    });
    unawaited(_scan());
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    unawaited(_finder.dispose());
    super.dispose();
  }

  Future<void> _scan() async {
    if (mounted) setState(() => _scanning = true);
    await _finder.start(
      onDone: () {
        if (mounted) setState(() => _scanning = false);
      },
    );
  }

  Future<void> _open(DlnaServer s, String objectId, String title) async {
    setState(() {
      _server = s;
      _loading = true;
      _failed = false;
      _entries = <DlnaEntry>[];
    });
    final List<DlnaEntry>? list = await DlnaBrowser.browse(s, objectId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (list == null) {
        _failed = true;
      } else {
        // Folders first, then files, each in name order.
        final List<DlnaEntry> sorted = List<DlnaEntry>.of(list)
          ..sort((DlnaEntry a, DlnaEntry b) {
            if (a.isFolder != b.isFolder) return a.isFolder ? -1 : 1;
            return a.title.toLowerCase().compareTo(b.title.toLowerCase());
          });
        _entries = sorted;
      }
    });
  }

  void _enterServer(DlnaServer s) {
    _path
      ..clear()
      ..add(const _Level('0', ''));
    unawaited(_open(s, '0', s.name));
  }

  void _enterFolder(DlnaEntry e) {
    final DlnaServer? s = _server;
    if (s == null) return;
    _path.add(_Level(e.id, e.title));
    unawaited(_open(s, e.id, e.title));
  }

  void _up() {
    final DlnaServer? s = _server;
    if (s == null) return;
    if (_path.length <= 1) {
      setState(() {
        _server = null;
        _path.clear();
        _entries = <DlnaEntry>[];
        _failed = false;
      });
      return;
    }
    _path.removeLast();
    unawaited(_open(s, _path.last.objectId, _path.last.title));
  }

  void _play(DlnaEntry e) {
    final List<DlnaEntry> files = <DlnaEntry>[
      for (final DlnaEntry x in _entries)
        if (x.playable) x,
    ];
    final List<Video> queue = <Video>[
      for (final DlnaEntry x in files)
        Video(<String, Object?>{
          'name': x.title,
          'uri': x.url,
          'path': '',
          'duration': x.durationMs,
          'size': x.size,
        }),
    ];
    final int i = files.indexWhere((DlnaEntry x) => x.id == e.id);
    if (i < 0) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PlayerScreen(video: queue[i], playQueue: queue, queueIndex: i),
        ),
      ),
    );
  }

  static String _size(int bytes) {
    if (bytes <= 0) return '';
    const int mb = 1024 * 1024;
    if (bytes >= 1024 * mb) {
      return '${(bytes / (1024 * mb)).toStringAsFixed(2)} GB';
    }
    return '${(bytes / mb).toStringAsFixed(bytes >= 100 * mb ? 0 : 1)} MB';
  }

  static String _len(int ms) {
    if (ms <= 0) return '';
    final Duration d = Duration(milliseconds: ms);
    final String mm = (d.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$mm:$ss' : '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final DlnaServer? s = _server;
    final TextTheme tt = Theme.of(context).textTheme;
    final String where = s == null
        ? _tr(
            context,
            'Media servers (DLNA / UPnP)',
            'میڈیا سرور (DLNA / UPnP)',
            'मीडिया सर्वर (DLNA / UPnP)',
          )
        : [
            s.name,
            for (final _Level l in _path)
              if (l.title.isNotEmpty) l.title,
          ].join('  ›  ');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 0),
          child: Row(
            children: [
              if (s != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _up,
                )
              else
                const SizedBox(width: 8),
              Expanded(
                child: Text(
                  where,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall,
                ),
              ),
              if (s == null)
                IconButton(
                  tooltip: _tr(context, 'Scan again', 'دوبارہ تلاش', 'फिर से खोजें'),
                  icon: _scanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                  onPressed: _scanning ? null : () => unawaited(_scan()),
                ),
            ],
          ),
        ),
        Expanded(child: s == null ? _serverList(context) : _entryList(context)),
      ],
    );
  }

  Widget _serverList(BuildContext context) {
    if (_servers.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(32),
        children: [
          Icon(
            Icons.dns_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(
            _scanning
                ? _tr(context, 'Searching the Wi-Fi...', 'وائی فائی میں تلاش جاری ہے...', 'वाई-फ़ाई में खोज जारी है...')
                : _tr(
                    context,
                    'No DLNA / UPnP media server found on this Wi-Fi. Turn the server on (Plex, Jellyfin, Windows Media Sharing, a NAS or a router disk), connect both to the same Wi-Fi, then scan again.',
                    'اس وائی فائی پر کوئی DLNA / UPnP میڈیا سرور نہیں ملا۔ سرور آن کریں (Plex، Jellyfin، Windows Media Sharing، NAS یا راؤٹر ڈسک)، دونوں کو ایک ہی وائی فائی سے جوڑیں، پھر دوبارہ تلاش کریں۔',
                    'इस वाई-फ़ाई पर कोई DLNA / UPnP मीडिया सर्वर नहीं मिला। सर्वर चालू करें (Plex, Jellyfin, Windows Media Sharing, NAS या राउटर डिस्क), दोनों को एक ही वाई-फ़ाई से जोड़ें, फिर दोबारा खोजें।',
                  ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    return ListView(
      children: [
        for (final DlnaServer v in _servers)
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: Text(v.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _enterServer(v),
          ),
      ],
    );
  }

  Widget _entryList(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _tr(
              context,
              'Could not read this folder. The server did not answer.',
              'یہ فولڈر نہیں کھل سکا۔ سرور نے جواب نہیں دیا۔',
              'यह फ़ोल्डर नहीं खुल सका। सर्वर ने जवाब नहीं दिया।',
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (_entries.isEmpty) {
      return Center(
        child: Text(_tr(context, 'Empty folder', 'خالی فولڈر', 'खाली फ़ोल्डर')),
      );
    }
    return ListView.builder(
      itemCount: _entries.length,
      itemBuilder: (BuildContext context, int i) {
        final DlnaEntry e = _entries[i];
        final String details = <String>[
          if (_len(e.durationMs).isNotEmpty) _len(e.durationMs),
          if (_size(e.size).isNotEmpty) _size(e.size),
        ].join('  •  ');
        return ListTile(
          leading: Icon(
            e.isFolder
                ? Icons.folder_outlined
                : (e.isAudio ? Icons.music_note_outlined : Icons.movie_outlined),
          ),
          title: Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: details.isEmpty ? null : Text(details),
          trailing: e.isFolder ? const Icon(Icons.chevron_right) : null,
          onTap: () => e.isFolder ? _enterFolder(e) : _play(e),
        );
      },
    );
  }
}
