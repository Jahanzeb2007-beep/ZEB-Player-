# ZEB Music Module — Physical Device Test Plan

Test on **two target tiers**:
- **Tier A (Low-end):** Android 5.0–8.1, `<= 2 GB RAM`, `armeabi-v7a`
- **Tier B (Modern):** Android 14/15, `arm64-v8a`, Scoped Storage enforced

## Test Cases

1. **50,000-Song Library Scrolling & Memory Pressure (Tier A + B)**
   - Scan a folder with 10,000–50,000 tracks. Verify UI stays responsive during scan and Cancel stops immediately.
   - Fling scroll Songs list (`itemExtent: 68`); confirm zero frame drops and stable RAM (`ArtworkThumbnailCache` 12 MB cap).
2. **Scoped Storage Tag Write & 30-Day Undo (Tier B)**
   - Edit title/artist/lyrics of an MP3 on Android 14/15. Verify Android system "Allow ZEB Player to modify this file?" dialog appears.
   - Deny once: verify file is untouched and readable error appears.
   - Allow once: verify tag persists after re-scan; open Tag Change History -> tap Undo -> verify original tags return.
3. **Engine Routing & Silent Fallback (Tier A + B)**
   - Play MP3 (check Song Info -> `media3`).
   - Enable 5-band EQ -> verify automatic switch to `ffmpeg` or `mpv` and audible EQ change.
   - Play `.ape` or `.dsf` -> verify `zebff`/`ffmpeg` plays cleanly.
4. **Gapless & Crossfade Degradation (Tier A + B)**
   - Enable Crossfade (5s) on Tier B -> verify smooth overlap between different albums and gapless skip on consecutive same-album tracks.
   - Turn Battery Saver ON or test on Tier A (`<= 2 GB RAM`) -> verify notice that Crossfade degraded to Gapless while playback continues uninterrupted.
5. **Bluetooth Per-Device EQ & Headset Multi-Tap (Tier B)**
   - Connect Bluetooth headphones A -> set Bass Boost -> disconnect -> connect headphones B -> verify separate EQ profile is stored per device.
   - Single/double/triple click wired/BT play button -> verify mapped actions.
6. **Sleep Timer Fade-Out & Foreground Safety**
   - Set 1-minute sleep timer with fade-out ON while app is open -> verify gradual volume drop in last 12s and playback stops without closing the app.
7. **Background Service Compatibility (Video vs Music)**
   - Play a video in ZEB Player -> verify notification shows only Play/Pause & Stop.
   - Play a song in ZEB Music -> verify MediaStyle notification with Previous/Play-Pause/Next/Favorite/Stop & lock-screen controls.
8. **Backup ZIP & Checksum Verification**
   - Create Backup ZIP -> tap Verify & Preview -> verify checksum is valid and counts match queues/playlists/bookmarks/EQ.
9. **Home-Screen Widget & Android Auto**
   - Add ZEB Music widget to launcher -> verify Play/Pause/Next update title and state.
   - Connect to Android Auto Desktop Head Unit (DHU) -> browse All Songs and Playlists via `MusicBrowserService`.
8. **Headphone Unplug Auto-Pause (Tier A + B)**
   - Play a song on wired headphones -> unplug -> playback must pause within ~1 s. Repeat with Bluetooth (switch BT off / walk out of range).
   - Turn "Pause on Headset Disconnect" OFF -> unplug -> music continues on the speaker. Restart the app and confirm the switch kept its value.
   - Turn "Auto-resume on Headset Connect" ON -> unplug (paused) -> plug in again -> resumes. A song you paused yourself must NOT resume.
9. **Playlist Import / Export (Tier B)**
   - Tools -> Organize & Rules -> "Import playlist": pick a `.m3u8`, a `.m3u` and a `.pls` file. Check the matched / not-found counts and that the playlist appears.
   - Export a playlist as M3U8 and as PLS with the Save dialog, then re-import the saved file and confirm the same songs appear.
10. **System Equalizer Button**
    - Equalizer screen -> tap the header icon and the "Open system equalizer" card. Verify the phone's EQ opens; on a device without one, verify the friendly message.
11. **Karaoke Lyrics**
    - Play a song with a synced `.lrc` (and one Urdu RTL file): active line stays centred, colour sweep follows the singing, tapping a line seeks, manual scroll pauses auto-follow for ~4 s, A+/A- changes text size, "Karaoke" chip toggles the sweep.
12. **Widget Sizes**
    - Long-press the home screen -> Widgets -> ZEB Music. Add all four sizes. Verify title, artist, play/pause, next/previous, favorite (large) and artwork (square/large) update when the song changes.

