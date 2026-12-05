import 'channel_compliance.dart';
import 'link_safety.dart';
import 'stream_security.dart';

/// The rules a channel must meet before ZEB Player will ever show it. Pure Dart, so the
/// app, the unit tests and the GitHub check all use the very same rules.
///
///  * licensed == true: the broadcaster itself publishes this stream for free public viewing
///    (or it is public domain). Anything else is never shown.
///  * proof: an https page of the broadcaster that shows the stream is official. No proof, no channel.
///  * country: the ISO code of the channel's OWN country. A channel is listed only under that country.
///  * the link must pass the same safety filter as every link the user pastes.
class ChannelRules {
  ChannelRules._();

  static final _iso2 = RegExp(r'^[A-Z]{2}$');

  /// null = the channel may be shown. Otherwise the reason it is hidden.
  static String? problem(Map<String, dynamic> m) {
    if ('${m['id'] ?? ''}'.trim().isEmpty) return 'no id';
    if ('${m['name'] ?? ''}'.trim().isEmpty) return 'no name';
    if (m['licensed'] != true) return 'not marked licensed';
    if (!_iso2.hasMatch('${m['country'] ?? ''}'))
      return 'country must be a 2-letter ISO code like PK';
    if ('${m['countryName'] ?? ''}'.trim().isEmpty) return 'no country name';
    final proof = Uri.tryParse('${m['proof'] ?? ''}');
    if (proof == null || proof.scheme != 'https' || proof.host.isEmpty)
      return 'no https proof page';
    final url = Uri.tryParse('${m['url'] ?? ''}');
    if (url == null || !url.hasAuthority || url.host.isEmpty)
      return 'bad stream url';
    if (!LinkSafety.check(url).allowed)
      return 'blocked by the link safety filter';
    // The built-in list is held to the strict security rules: https, a real domain name, no
    // programs/archives/pages, no look-alike domains. (Same gate StreamOpener applies again at play time.)
    final streamGate = StreamSecurity.vetUrl('${m['url']}', strict: true);
    if (!streamGate.allowed)
      return 'stream link refused by security: ${streamGate.reason}';
    final proofGate = StreamSecurity.vetUrl('${m['proof']}', strict: true);
    if (!proofGate.allowed)
      return 'proof link refused by security: ${proofGate.reason}';
    // The three-question gate: LICENCE + PUBLIC + LEGAL. One failure hides the channel.
    final gate = ChannelCompliance.firstProblem(m);
    if (gate != null) return 'compliance gate: $gate';
    return null;
  }

  static bool isShowable(Map<String, dynamic> m) => problem(m) == null;
}
