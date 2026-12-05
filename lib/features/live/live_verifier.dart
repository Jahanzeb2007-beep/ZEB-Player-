import '../streaming/youtube_api.dart';
import 'live_channel.dart';

/// Checks every channel of the list against the official YouTube Data API before it is shown, so
/// people do not tap a stream that has ended, was deleted, cannot be embedded or is blocked in
/// their country. The list of ids still comes from live_now.json; the facts come from YouTube.
class LiveVerifier {
  LiveVerifier._();

  /// Why [info] means the channel must not be shown, or null when it is fine.
  /// [info] null means YouTube returned nothing for that id (deleted or private).
  static String? reasonToHide(YoutubeVideoInfo? info, String? country) {
    if (info == null) return 'YouTube has no public video with this id any more';
    if (info.privacyStatus == 'private') return 'video is private';
    if (!info.embeddable) return 'owner switched embedding off';
    if (!info.isLive) return 'stream is not live now (${info.liveState})';
    if (!info.visibleIn(country)) return 'blocked in this country by YouTube';
    return null;
  }

  /// [apiAnswer] null = the API could not be asked: the list is returned unchanged.
  static LiveSnapshot apply(
    LiveSnapshot snap,
    Map<String, YoutubeVideoInfo>? apiAnswer,
    String? country,
  ) {
    if (apiAnswer == null) return snap;
    final keep = <LiveChannel>[];
    final skipped = <LiveSkip>[...snap.skipped];
    for (final c in snap.channels) {
      final info = apiAnswer[c.videoId];
      final why = reasonToHide(info, country);
      if (why != null) {
        skipped.add(LiveSkip(c.name, why));
        continue;
      }
      // YouTube's own made-for-kids answer wins over the list file (it can only add the flag).
      keep.add(info != null && info.madeForKids ? c.withMadeForKids() : c);
    }
    return LiveSnapshot(
      channels: keep,
      generatedAt: snap.generatedAt,
      skipped: skipped,
    );
  }

  /// Convenience used by the live screen's loader.
  static Future<LiveSnapshot> verify(LiveSnapshot snap, String? country) async {
    final api = YoutubeApi.instance;
    if (!api.isConfigured || snap.channels.isEmpty) return snap;
    final answer = await api.videos([for (final c in snap.channels) c.videoId]);
    return apply(snap, answer, country);
  }
}
