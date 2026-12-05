/// DIDL-Lite metadata for a DLNA / UPnP TV (the TV shows the title from it).
/// Used by `dlna_session.dart` (`DlnaSession.didl`) when a video is sent to a DLNA TV.
class DidlItem {
  const DidlItem({
    required this.id,
    required this.title,
    required this.url,
    this.mimeType = 'video/mp4',
    this.parentId = '0',
    this.isAudio = false,
  });

  final String id, title, url, mimeType;

  /// UPnP `parentID` of the item. The phone's DLNA session sends "-1".
  final String parentId;

  /// `object.item.audioItem` instead of `object.item.videoItem`.
  final bool isAudio;
}

class DlnaDidl {
  /// XML escape for text and attribute values (same five characters as `DlnaSession.esc`).
  static String _e(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String item(DidlItem m) =>
      '<DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">'  // zeb-ignore: XML namespace name, not a web request
      '<item id="${_e(m.id)}" parentID="${_e(m.parentId)}" restricted="1"><dc:title>${_e(m.title)}</dc:title>'
      '<upnp:class>object.item.${m.isAudio ? 'audioItem' : 'videoItem'}</upnp:class>'
      '<res protocolInfo="http-get:*:${_e(m.mimeType)}:*">${_e(m.url)}</res></item></DIDL-Lite>';
}
