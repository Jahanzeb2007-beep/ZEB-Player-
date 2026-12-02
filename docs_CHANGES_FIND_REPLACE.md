# Step 1 – exact FIND / REPLACE blocks

## 1. `lib/features/cast/dlna_session.dart`  (dlna_didl.dart)

FIND
```dart
import 'cast_models.dart';
```
REPLACE
```dart
import 'cast_models.dart';
import 'v2/dlna_didl.dart';
```

FIND
```dart
  static String didl(String url, String contentType, String title) =>
      '<DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" '
      'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">'
      '<item id="0" parentID="-1" restricted="1"><dc:title>${esc(title)}</dc:title>'
      '<upnp:class>object.item.${contentType.startsWith('audio') ? 'audioItem' : 'videoItem'}</upnp:class>'
      '<res protocolInfo="http-get:*:${esc(contentType)}:*">${esc(url)}</res></item></DIDL-Lite>';
```
REPLACE
```dart
  static String didl(String url, String contentType, String title) => DlnaDidl.item(DidlItem(
        id: '0',
        parentId: '-1',
        title: title,
        url: url,
        mimeType: contentType,
        isAudio: contentType.startsWith('audio'),
      ));
```

`lib/features/cast/v2/dlna_didl.dart` – whole file replaced (adds `parentId`, `isAudio`; escaping now identical to `DlnaSession.esc`, so the XML is byte-identical to before).

## 2. `lib/features/cast/cast_ui.dart`  (cast_v2_text.dart + cast_v2_panel.dart)

FIND
```dart
import 'cast_text2.dart';
```
REPLACE
```dart
import 'cast_text2.dart';
import 'v2/cast_tv_adapter.dart';
import 'v2/cast_v2_panel.dart';
import 'v2/cast_v2_text.dart';
```

FIND
```dart
  String get l => _lang(context);
```
REPLACE
```dart
  String get l => _lang(context);

  /// Name of the TV in the status lines. The "TV browser" entry has no real name, so it
  /// gets the translated Cast v2 label.
  String get _tvName {
    final d = c.device;
    if (d == null) return '';
    if (d.browser) {
      final tag = castV2String('browser_link', language: l);
      return d.host.isEmpty ? tag : '$tag (${d.host})';
    }
    return d.name;
  }
```

FIND
```dart
    final name = c.device?.name ?? '';
    if (c.reconnecting)
```
REPLACE
```dart
    final name = _tvName;
    if (c.reconnecting)
```

FIND
```dart
      CastPhase.connecting => (color: Colors.orange, text: CastText.stConnecting(l, name)),
```
REPLACE
```dart
      CastPhase.connecting => (
          color: Colors.orange,
          text: name.isEmpty ? castV2String('connecting', language: l) : CastText.stConnecting(l, name)
        ),
```

FIND
```dart
    if (c.reconnecting) return CastText.stReconnecting(l, c.device?.name ?? '');
```
REPLACE
```dart
    if (c.reconnecting) return CastText.stReconnecting(l, _tvName);
```

FIND
```dart
        Padding(padding: const EdgeInsets.only(top: 6), child: Text(CastText.noneFound(l), style: const TextStyle(fontWeight: FontWeight.w600))),
```
REPLACE
```dart
        CastV2Panel(devices: c.devices.map(castDeviceToTv).toList(), language: l, showTitle: false),
```

## 3. Whole-file changes (small files, replaced fully)
- `lib/features/cast/v2/cast_v2_text.dart` – new key `no_tv` (en/ur/hi).
- `lib/features/cast/v2/cast_v2_panel.dart` – `showTitle` option; empty text via `castV2String('no_tv')` (translated).
- `lib/features/cast/v2/cast_tv_adapter.dart` – NEW: `castDeviceToTv(CastDevice) -> TvDevice`.
- `test/features/cast/v2/cast_wiring_test.dart` – NEW tests for all of the above.
