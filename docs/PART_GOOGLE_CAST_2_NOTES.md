# Google Cast Part 2 — subtitle track controls

## Added files
- `lib/features/cast/v2/google_cast_subtitles.dart`
- `test/features/cast/v2/google_cast_subtitles_test.dart`

## Scope
Adds a Cast `EDIT_TRACKS_INFO` helper for receiver-reachable text tracks, track
selection/off, and common `TextTrackStyle` fields. It uses the transport
interface introduced in Google Cast Part 1 and does not replace the existing
Cast engine.

## Wiring required
- Obtain the active Cast `mediaSessionId` from the existing receiver status and
  construct `GoogleCastSubtitleController` with the existing
  `GoogleCastMessageTransport` adapter.
- Serve subtitle content at an HTTP(S) URL reachable by the TV. Never pass a
  device-local filesystem path as `contentId`.
- Call `setTracks` after loading media, `setActiveTrackIds([])` to disable
  captions, and `setStyle` when style changes.
- The app's existing subtitle file discovery, embedded subtitle extraction and
  AI cue source are not connected by this part.

## Protocol limits / not verified
- Standard Cast `EDIT_TRACKS_INFO` does not define a subtitle-delay property.
  Delay adjustment requires rewriting/re-serving shifted cues and reloading or
  replacing track data; this helper intentionally does not claim live delay.
- Real receiver compatibility, subtitle rendering, language selection and
  style support have not been tested on a TV.
- Flutter tests and analyzer have not been run because the project SDK/toolchain
  and full project archive are not available in this workspace.
