import 'stream_security.dart';

/// The three questions every channel must pass before the app ever shows it.
/// If even ONE of them fails, the channel is hidden. No exceptions, no "probably fine".
///
///  1. LICENCE  - the right to show it is documented: `licensed == true`, a `basis`
///                (official free stream / public domain / open licence) and an https proof page.
///  2. PUBLIC   - it is open to everyone: free, no login, no payment, no DRM, and a clean,
///                plain https link (the strict rules of [StreamSecurity]).
///  3. LEGAL    - no legal problem is known: `legalClear == true`, not on a takedown/block list,
///                not a banned or sanctioned publisher, not closed, not adult.
///
/// Missing information counts as a failure (fail closed): a channel that does not SAY it is
/// licensed / public / legally clear is not shown. Pure Dart, so the app, the unit tests and the
/// GitHub checks all use the very same rules. Twin of tool/streaming_compliance.py.
class ComplianceIssue {
  const ComplianceIssue(this.gate, this.reason);

  /// 'licence', 'public' or 'legal'.
  final String gate;
  final String reason;

  @override
  String toString() => '$gate: $reason';
}

class ChannelCompliance {
  ChannelCompliance._();

  /// Why a channel may be shown. Anything else is not a reason.
  static const allowedBasis = {
    'official-free',
    'public-domain',
    'open-license',
  };

  /// Publishers that are sanctioned / banned / terror-designated in many countries.
  /// MUST equal the "deny" list of assets/streaming/official_broadcasters.json
  /// (the STREAMING CHECK compares the two and fails if they differ).
  static const denyDomains = <String>[
    'rt.com',
    'rttv.com',
    'sputniknews.com',
    'presstv.ir',
    'irib.ir',
    'almanar.com.lb',
    'almasirah.com.ye',
    'cgtn.com',
    'tass.com',
  ];

  static bool _hostIsDenied(String host) {
    final h = host.toLowerCase();
    return denyDomains.any((d) => h == d || h.endsWith('.$d'));
  }

  static ComplianceIssue? _licence(Map<String, dynamic> m) {
    if (m['licensed'] != true)
      return const ComplianceIssue('licence', 'not marked licensed');
    final basis = '${m['basis'] ?? ''}';
    if (!allowedBasis.contains(basis))
      return const ComplianceIssue(
        'licence',
        'no valid basis (official-free / public-domain / open-license)',
      );
    final proof = Uri.tryParse('${m['proof'] ?? ''}');
    if (proof == null || proof.scheme != 'https' || proof.host.isEmpty)
      return const ComplianceIssue('licence', 'no https proof page');
    final v = StreamSecurity.vetUrl('${m['proof']}', strict: true);
    if (!v.allowed)
      return ComplianceIssue('licence', 'proof link refused: ${v.reason}');
    return null;
  }

  static ComplianceIssue? _public(Map<String, dynamic> m) {
    if (m['publicFree'] != true)
      return const ComplianceIssue(
        'public',
        'not confirmed free and open to everyone',
      );
    if (m['requiresLogin'] == true)
      return const ComplianceIssue('public', 'needs a login');
    if (m['paid'] == true)
      return const ComplianceIssue('public', 'paid / subscription');
    if (m['drm'] == true)
      return const ComplianceIssue('public', 'DRM protected');
    final v = StreamSecurity.vetUrl('${m['url'] ?? ''}', strict: true);
    if (!v.allowed)
      return ComplianceIssue('public', 'stream link refused: ${v.reason}');
    return null;
  }

  static ComplianceIssue? _legal(Map<String, dynamic> m) {
    if (m['legalClear'] != true)
      return const ComplianceIssue('legal', 'not confirmed legally clear');
    for (final k in const [
      'blocked',
      'takedown',
      'closed',
      'adult',
      'sanctioned',
      'legalIssue',
    ]) {
      if (m[k] == true) return ComplianceIssue('legal', 'flagged: $k');
    }
    for (final k in const ['url', 'proof']) {
      final host = (Uri.tryParse('${m[k] ?? ''}')?.host ?? '').toLowerCase();
      if (host.isNotEmpty && _hostIsDenied(host))
        return ComplianceIssue('legal', 'banned/sanctioned publisher ($host)');
    }
    return null;
  }

  /// Every gate that FAILS (an empty list = all three clear). All three are always evaluated,
  /// so a report can show every problem of a channel at once.
  static List<ComplianceIssue> issues(Map<String, dynamic> m) => [
    _licence(m),
    _public(m),
    _legal(m),
  ].whereType<ComplianceIssue>().toList();

  /// true only when licence, public AND legal are all clear.
  static bool isClear(Map<String, dynamic> m) => issues(m).isEmpty;

  /// A one-line reason for the first failing gate, or null when clear.
  static String? firstProblem(Map<String, dynamic> m) {
    final i = issues(m);
    return i.isEmpty ? null : i.first.toString();
  }
}
