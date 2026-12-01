# Google Cast Part 4 — track-aware LOAD and capability flags

## Added files
- `lib/features/cast/v2/google_cast_media_tracks.dart`
- `test/features/cast/v2/google_cast_media_tracks_test.dart`

## Included
- LOAD builder that includes audio and text track metadata.
- Active track ID validation.
- Resume start position and autoplay parameters.
- Helpers for supported media command bits, including playback-rate support.

## Integration requirements
- Call `GoogleCastTrackedMediaLoader.load` using the existing connected
  `GoogleCastMessageTransport`.
- Supply receiver-usable content URLs for text tracks and valid source track
  identifiers for audio tracks.
- The `applicationSessionId` parameter is validated for caller clarity; the
  Cast media LOAD protocol message itself is addressed by namespace and does
  not include that value.
- Use `GoogleCastMediaCommand.supports` against the receiver's
  `supportedMediaCommands` before showing optional controls.

## Limits / not verified
- This is a new LOAD path and is not wired into the app's existing player or
  media server.
- Track extraction/discovery and local subtitle HTTP serving remain external.
- No Flutter analyzer, Dart test runner or physical Cast receiver was available
  for verification.
