Chromecast / "Cast to TV" (Part 5). Pure Dart, no Google Play services, works on Android 5+.

- `cast_models.dart`      types (device, status, errors)
- `cast_proto.dart`       Cast v2 message format (protobuf by hand) + frame reader
- `cast_discovery.dart`   finds TVs on the Wi-Fi (mDNS `_googlecast._tcp`) + phone Wi-Fi address
- `cast_session.dart`     one connection to one TV (TLS 8009): connect, launch receiver, load, play, pause, seek, volume, subtitles, heartbeat
- `cast_media_server.dart` small HTTP server on the phone (Range + CORS, only the TV's address) + WebVTT conversion
- `cast_controller.dart`  owns everything: scan, connect, send video, controls, auto-reconnect
- `cast_compat.dart`      tells the owner before casting if the format may not play
- `cast_text.dart`        English / Urdu / Hindi text
- `cast_ui.dart`          `CastButton` and the Cast sheet (TV list, connection status, controls)

Native side: `android_overrides/.../CastNative.kt` (multicast lock + system permission dialog).
Read docs/PART5_CAST_NOTES.md first.
