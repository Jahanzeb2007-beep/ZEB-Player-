# PART 6 — Advanced Cast notes

This archive contains new files only. It does not edit or package any existing project file.

## WIRING REQUIRED

Implement adapters without changing the abstract contracts in this archive:
```dart
abstract class NoiseLevelSource { Stream<double> get levels; }
abstract class TvVolumeOutput { Future<void> setVolume(double volume); }
abstract class SleepSignalSource { Stream<bool> get asleep; }
abstract class SleepCastActions {
 Future<void> fadeVolume();
 Future<void> pause();
 Future<void> offerResume(Duration position);
}
```
- Adapt `NoiseAdaptiveController` to `NoiseLevelSource.levels` (dB stream), and the current TV volume API to `TvVolumeOutput.setVolume`. Ask for microphone permission only after room-aware volume is enabled.
- Adapt `SleepDetector` to `SleepSignalSource.asleep`; call `SleepSmartCast.onSleepDetected(currentPosition)` on sleep and `onAwake()` on wake/touch. Dispose subscriptions and timer.
- Adapt the existing `CastController` as `TvSession` and `TvSessionFactory`; retain the existing Cast v2 engine.
- Map `VideoProfile` fields into `MediaFacts`: container, video codec/profile/level, bit depth, width/height/fps, audio codec/channels, subtitle formats, size bytes, and network/local flag. Exact source field names depend on the host project.
- Supply TV IP to `BrowserLinkServer.allowedTvIp`; show `uri.toString()` in the existing QR widget. Stop server when the session ends. Do not log the token.
- Place `CastV2Panel` in a sheet with builder-owned context; do not retain context over await.
- Construct factories in Cast → DLNA → Roku → browser-link order. Persist selected successful protocol and quirks with `TvQuirkStore`.

## Method channels

- MethodChannel: `zeb/cast_remux`
  - `remux`, `audioToAac`: `{src: String, dst: String}`; response `{ok: bool, path?: String, jobId?: String, error?: String}`.
  - `cancel`: `{jobId: String}`; response `{ok: bool}`.
- EventChannel: `zeb/cast_remux/events`
  - event `{jobId: String, progress: double}`.
- Register `CastRemuxNative` from `MainActivity.configureFlutterEngine` with `MethodChannel` name `zeb/cast_remux`, `EventChannel` name `zeb/cast_remux/events`, and app cache directory. No MainActivity edit is included.

## Manifest permissions to review

- `android.permission.INTERNET` for local HTTP and network protocol calls.
- `android.permission.ACCESS_WIFI_STATE` only if host obtains Wi-Fi metadata.
- `android.permission.CHANGE_WIFI_MULTICAST_STATE` only if host acquires multicast lock for discovery.
- `android.permission.RECORD_AUDIO` only when user enables mic-dependent features; request at runtime then.
- Check target-SDK-specific nearby Wi-Fi requirements against actual APIs. No location permission is required merely for manual IP entry.

## Host hook locations

1. Create factories next to existing Cast controller; retain old Cast implementation.
2. Start/stop discovery with device-picker lifecycle.
3. Call `ProtocolSelector.connect` after device selection; store successful protocol.
4. Convert `VideoProfile` to `MediaFacts` and show doctor verdict before playback.
5. Start browser server only after TV IP confirmation; show QR; close on stop/dispose.
6. Subscribe mic/sleep streams only while toggles are enabled; cancel all subscriptions on disable/dispose.
7. Add panel as self-contained sheet/route; do not keep opener context after await.
8. Add local diagnostic report copy UI; exclude personal data, media URLs and browser token.

## Honest limitations

- DLNA: SSDP M-SEARCH and manual endpoint are provided. The session currently discovers a basic AVTransport control URL and implements SetAVTransportURI-adjacent SOAP transport controls only where shown. Full service-description/SCPD parsing, RenderingControl volume/mute, GetPositionInfo/GetTransportInfo, polling, caption headers and subtitle sidecar serving are not complete.
- Roku: ECP transport is included, but the launch helper is not a complete universal Roku media-player launch workflow. Exact seek, subtitle selection, audio track selection and generic position are explicitly unsupported.
- Browser link: token path, source-IP check, HTML5 shell and control-command ingress are present. Host media route, TV-IP verification, long-poll/WebSocket, resume persistence, subtitle tracks and QR rendering require host integration.
- Native remux: compatible-track MP4 remux source is included. `audioToAac` deliberately rejects non-AAC input; it does not falsely claim to transcode. Real AAC codec pipeline, accurate progress, robust cancellation, cache policy and Android build validation remain required.
- No AirPlay or Samsung/LG private protocols.

## Verification

Generated without the source project, `pubspec.yaml`, Gradle configuration or existing app types. No Flutter analyzer, Dart tests, Kotlin compilation, Android build, fake DLNA/Roku/Cast receiver integration, or real TV test has been run. Static consistency only; verify imports, package name, API compatibility and Android registration in the host CI.
