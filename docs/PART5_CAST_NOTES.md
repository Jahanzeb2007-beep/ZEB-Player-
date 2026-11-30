# Part 5 - Chromecast (Cast to TV)

## What it does
- **Cast button** in the player's top bar (grey = off, coloured = connected, spinner = connecting).
- Tap it: the **TV list** appears (name, model, address). Tap a TV = connect and the video starts on the TV from the same second.
- **Connection status** line (not connected / connecting / connected / reconnecting / error with a plain reason).
- Controls on the sheet: play/pause, +/-10 s, seek bar, TV volume, mute, subtitles on/off, Stop casting, Choose another TV.
- While casting, the big play button in the player controls the TV. When casting stops, the phone player continues from where the TV was.
- Works for: phone files (phone serves them to the TV over Wi-Fi), web / stream links (TV fetches them directly), subtitle file next to the video (.srt / .vtt, converted to WebVTT).
- Works with: Chromecast, Google TV Streamer, Android TV / Google TV and Android TV boxes that have "Chromecast built-in", and many smart TVs with it (Mi, TCL, Sony, Philips, Hisense ...).
- Auto-reconnect: if Wi-Fi blinks, it rejoins up to 3 times; the TV keeps playing meanwhile.
- If the router blocks discovery: "Type TV address (IP)".

## How (short)
1. mDNS question `_googlecast._tcp.local` (from a normal port, so no fight with Android's own mDNS).
2. TLS to TV port 8009, Cast v2 messages (CONNECT, heartbeat PING/PONG, LAUNCH of Google's Default Media Receiver `CC1AD845`, LOAD, PLAY, PAUSE, SEEK, SET_VOLUME, EDIT_TRACKS_INFO).
3. Phone files: `CastMediaServer` (random secret URL, answers only the TV's address, Range + CORS, stops with the cast).

## Privacy / rules kept
- Nothing runs until the owner taps Cast. No new library, no paid API, no cloud, no ads.
- Permissions asked in the system dialog when Cast is opened: Nearby devices (Android 13+), local network (newer Android, if the phone has it).
- Hidden-folder and Vault files are not in the library list, so they cannot reach the Cast button. Vault screens have no Cast button.

## Honest limits (please test on real TVs)
- A Chromecast decodes the video itself. ZEB Player cannot convert a file while casting. AVI / WMV / FLV / MPEG-2, DTS and TrueHD sound do not play; HEVC / AV1 / AC3 / HDR / 4K depend on the Chromecast model. The sheet warns BEFORE casting (`cast_compat.dart`); if the TV refuses, it says so.
- A TV box that has no Chromecast receiver (plain Android box with no "Chromecast built-in") will not show in the list. For those, DLNA/UPnP casting is the next stage (needs no receiver app on many boxes and TVs).
- The phone must stay on Wi-Fi and awake enough to serve the file. Streaming a phone file uses the phone's Wi-Fi.
- Phone-screen mirroring is not included (Android's own "Smart View / Cast screen" does that).
- Subtitle files that are not UTF-8 (e.g. old Windows Urdu encodings) may show wrong letters on the TV.
- Only Google's Default Media Receiver is used (no custom receiver app, so no Google registration needed). It shows its own basic TV screen.
- Source review only: Flutter / Dart and a real Chromecast were not available here, so analyze, `test/cast_test.dart` and the APK build were NOT run. Please send the build log or any error text.
