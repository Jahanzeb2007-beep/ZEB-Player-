# Google Cast Part 3 — audio tracks and playback speed

## Added files
- `lib/features/cast/v2/google_cast_audio_speed.dart`
- `test/features/cast/v2/google_cast_audio_speed_test.dart`

## Included
- Cast `AUDIO` track metadata model.
- Audio track selection through `EDIT_TRACKS_INFO`.
- Playback speed changes through `SET_PLAYBACK_RATE`.
- Basic fake-transport unit tests.

## Integration requirements
- Include `GoogleCastAudioTrack.toJson()` entries in the media `tracks` array
  of the original `LOAD` request. Track IDs must be unique across all track
  types in the media item.
- When selecting audio, pass all track IDs that should remain active, not only
  the audio ID. This avoids unintentionally disabling an active subtitle track.
- Before showing speed controls, read `MediaStatus.supportedMediaCommands` and
  check the `PLAYBACK_RATE` bit (1 << 13). Receivers may not support speed
  changes. A rejected request must be shown as unsupported, not silently
  treated as success.
- Read the receiver's `playbackRate` from status to update the UI.

## Limits / not verified
- This part does not alter the Part 1 LOAD builder to automatically add audio
  track metadata. The caller must include tracks in LOAD.
- Audio track availability depends on the receiver's media parser and source
  format. This helper cannot discover tracks from a file.
- No real Cast receiver was available. Flutter tests and analyzer were not run.
