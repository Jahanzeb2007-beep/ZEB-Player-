import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/network/dlna_browser.dart';

const String _desc = '''<?xml version="1.0"?>
<root xmlns="urn:schemas-upnp-org:device-1-0">
<device>
<friendlyName>My NAS</friendlyName>
<UDN>uuid:1234</UDN>
<serviceList>
<service>
<serviceType>urn:schemas-upnp-org:service:ConnectionManager:1</serviceType>
<controlURL>/cm/control</controlURL>
</service>
<service>
<serviceType>urn:schemas-upnp-org:service:ContentDirectory:1</serviceType>
<controlURL>/cd/control</controlURL>
</service>
</serviceList>
</device>
</root>''';

const String _didl =
    '&lt;DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/"&gt;'
    '&lt;container id="64" parentID="0" childCount="3"&gt;&lt;dc:title&gt;Movies &amp;amp; Shows&lt;/dc:title&gt;'
    '&lt;upnp:class&gt;object.container.storageFolder&lt;/upnp:class&gt;&lt;/container&gt;'
    '&lt;item id="64$1" parentID="64"&gt;&lt;dc:title&gt;Film One&lt;/dc:title&gt;'
    '&lt;upnp:class&gt;object.item.videoItem&lt;/upnp:class&gt;'
    '&lt;res protocolInfo="http-get:*:video/mp4:*" size="1048576" duration="0:42:10.500"&gt;http://192.168.1.5:8200/MediaItems/12.mp4&lt;/res&gt;'
    '&lt;/item&gt;'
    '&lt;item id="64$2" parentID="64"&gt;&lt;dc:title&gt;Photo&lt;/dc:title&gt;'
    '&lt;upnp:class&gt;object.item.imageItem.photo&lt;/upnp:class&gt;'
    '&lt;res protocolInfo="http-get:*:image/jpeg:*"&gt;http://192.168.1.5:8200/p.jpg&lt;/res&gt;&lt;/item&gt;'
    '&lt;/DIDL-Lite&gt;';

void main() {
  test('server description gives the ContentDirectory control link', () {
    final s = DlnaBrowser.parseDescription(_desc, 'http://192.168.1.5:8200/desc.xml');
    expect(s, isNotNull);
    expect(s!.name, 'My NAS');
    expect(s.controlUrl, 'http://192.168.1.5:8200/cd/control');
    expect(s.serviceType, contains('ContentDirectory'));
  });

  test('a device without ContentDirectory is not a media server', () {
    expect(
      DlnaBrowser.parseDescription('<root><device></device></root>', 'http://1.2.3.4/d.xml'),
      isNull,
    );
  });

  test('browse answer: folders and videos are listed, pictures are left out', () {
    final soap = '<s:Envelope><s:Body><u:BrowseResponse><Result>$_didl</Result>'
        '<NumberReturned>3</NumberReturned><TotalMatches>3</TotalMatches>'
        '</u:BrowseResponse></s:Body></s:Envelope>';
    final list = DlnaBrowser.parseDidl(DlnaBrowser.extractResult(soap));
    expect(list.length, 2);
    expect(list[0].isFolder, isTrue);
    expect(list[0].title, 'Movies & Shows');
    expect(list[1].isFolder, isFalse);
    expect(list[1].url, 'http://192.168.1.5:8200/MediaItems/12.mp4');
    expect(list[1].size, 1048576);
    expect(list[1].durationMs, 2530500);
    expect(DlnaBrowser.numberReturned(soap), 3);
    expect(DlnaBrowser.totalMatches(soap), 3);
  });

  test('browse request names the folder and the service', () {
    final xml = DlnaBrowser.browseEnvelope(
      'urn:schemas-upnp-org:service:ContentDirectory:1',
      '64',
      0,
      200,
    );
    expect(xml, contains('<ObjectID>64</ObjectID>'));
    expect(xml, contains('BrowseDirectChildren'));
    expect(xml, contains('urn:schemas-upnp-org:service:ContentDirectory:1'));
  });

  test('duration text is read to milliseconds', () {
    expect(DlnaBrowser.parseDuration('1:00:00.000'), 3600000);
    expect(DlnaBrowser.parseDuration(null), 0);
    expect(DlnaBrowser.parseDuration('bad'), 0);
  });
}
