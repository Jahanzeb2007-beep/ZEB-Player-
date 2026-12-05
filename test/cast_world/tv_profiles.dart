// ZEB Player - virtual TV profiles for the CAST WORLD checks.
// Each profile describes one imaginary TV: brand, class (low/mid/high), what it can play and how
// badly it behaves (slow, picky XML, no position info ...). No real TV is needed.
// ~180 profiles are built from the brand list x class x quirk mix, deterministically.

class TvProfile {
  const TvProfile({
    required this.id,
    required this.brand,
    required this.tier,
    required this.containers,
    required this.videoCodecs,
    required this.audioCodecs,
    required this.maxHeight,
    required this.maxBitDepth,
    required this.quirks,
    required this.delayMs,
  });

  final String id, brand, tier;
  final Set<String> containers, videoCodecs, audioCodecs;
  final int maxHeight, maxBitDepth, delayMs;
  final Set<String> quirks;

  bool has(String q) => quirks.contains(q);
  bool get isTranscodeCapableTv => tier != 'low';
  @override
  String toString() => id;
}

/// All quirks a profile can carry (the mock TV in mock_tv.dart acts them out).
const List<String> allQuirks = <String>[
  'relativeControlUrl', // controlURL like "ctl/AVT" (no leading slash)
  'absoluteControlUrl', // controlURL is a full http:// URL
  'prefixedReply', // SOAP reply tags use s:/u: prefixes
  'upperCaseTags', // reply tags in different case
  'relTimeNotImplemented', // GetPositionInfo says NOT_IMPLEMENTED
  'noOptionalAction', // Seek answers HTTP 500 (error 401 Invalid Action)
  'stopBeforeSetUri', // SetAVTransportURI fails unless Stop came first
  'strictMime', // refuses a MIME type it does not know (UPnP 714)
  'slow', // every answer takes a while
  'noRenderingControl', // no volume service at all
  'closeConnection', // answers then closes the socket (HTTP/1.0 style)
];

const List<String> _brands = <String>[
  'Samsung',
  'LG',
  'Sony',
  'Panasonic',
  'Philips',
  'Sharp',
  'Toshiba',
  'Hisense',
  'TCL',
  'Xiaomi',
  'Realme',
  'OnePlus',
  'Vizio',
  'Hitachi',
  'JVC',
  'Skyworth',
  'Haier',
  'Changhong',
  'Konka',
  'Sanyo',
  'Funai',
  'Loewe',
  'Grundig',
  'Blaupunkt',
  'Telefunken',
  'Metz',
  'Thomson',
  'Nokia TV',
  'Motorola TV',
  'Vu',
  'Kodak',
  'Coocaa',
  'Itel',
  'Infinix',
  'Daewoo',
  'Walton',
  'Singer',
  'Nobel',
  'Orient',
  'Eco Star',
  'Haier Pakistan',
  'Dawlance',
  'PEL',
  'Sceptre',
  'Insignia',
  'Element',
  'Westinghouse',
  'RCA',
  'Roku TV',
  'Amazon Fire TV',
  'Mi Box',
  'Nvidia Shield',
  'Chromecast with Google TV',
  'Chromecast Ultra',
  'Apple TV (DLNA bridge)',
  'Kodi box',
  'Generic Android box',
  'Generic Chinese box',
  'Old DLNA TV',
];

const Map<String, List<String>> _tiers = <String, List<String>>{
  'low': <String>['h264', 'mpeg4'],
  'mid': <String>['h264', 'hevc', 'mpeg4'],
  'high': <String>['h264', 'hevc', 'vp9', 'av1', 'mpeg4'],
};

List<TvProfile> buildProfiles() {
  final List<TvProfile> out = <TvProfile>[];
  int n = 0;
  for (final String brand in _brands) {
    for (final String tier in <String>['low', 'mid', 'high']) {
      // every (brand, tier) pair becomes one TV: about 180 virtual TVs.
      n++;
      final Set<String> q = <String>{};
      // deterministic spread of quirks from the counter
      for (int i = 0; i < allQuirks.length; i++) {
        if (((n * 7 + i * 13) % 5) == 0) q.add(allQuirks[i]);
      }
      if (tier == 'low') q.add('stopBeforeSetUri');
      if (q.contains('relativeControlUrl') && q.contains('absoluteControlUrl'))
        q.remove('absoluteControlUrl');
      out.add(
        TvProfile(
          id: '${brand.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}-$tier',
          brand: brand,
          tier: tier,
          containers: <String>{
            'mp4',
            'mp3',
            if (tier != 'low') ...<String>['mkv', 'hls'],
            if (tier == 'high') ...<String>['webm', 'dash'],
          },
          videoCodecs: _tiers[tier]!.toSet(),
          audioCodecs: <String>{
            'aac',
            'mp3',
            if (tier != 'low') 'ac3',
            if (tier == 'high') ...<String>['eac3', 'opus', 'flac'],
          },
          maxHeight: tier == 'low'
              ? 720
              : tier == 'mid'
              ? 1080
              : 2160,
          maxBitDepth: tier == 'high' ? 10 : 8,
          quirks: q,
          delayMs: q.contains('slow') ? 250 : 0,
        ),
      );
    }
  }
  return out;
}
