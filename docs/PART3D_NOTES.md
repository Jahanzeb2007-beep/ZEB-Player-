# Part 3D - ZebEngine, language onboarding, notification buttons, dual subtitles

Base for this ZIP: Part 3C (`zeb_player_part3c_fixes`). No Flutter/Android SDK was
available while writing this part, so nothing here was compiled or run. The real
test is the same as every part: build it on GitHub Actions and try it on a phone.

## What ZebEngine actually is
`lib/engines/zeb_engine.dart` is the single class the rest of the app now talks to
for playback (`PlayerScreen` no longer imports `AutoEngine` directly). It is a
**router**, not a reimplementation:
* It still uses Media3, libVLC, media_kit (FFmpeg/mpv) and `zebff` underneath -
  nothing was rewritten from scratch.
* It adds one real thing on top of `AutoEngine`: on a device with 2 GB RAM or
  less (read once via a new `totalRamMb` native call, cached in
  SharedPreferences), it moves Media3 - the lightest engine, since it uses the
  phone's own hardware decoder - to the front of the engine order, unless the
  file actually needs a software engine (soft audio codecs, Audio Studio
  effects). `AutoEngine`'s own learned-engine and per-video memory are
  untouched.
* This was built this way on purpose instead of a from-scratch "ZebEngine"
  decoder: a real competitor to FFmpeg/ExoPlayer/libVLC is years of codec work,
  and claiming otherwise would just mean an app that silently plays fewer
  formats than Part 2/3 already did. See the owner conversation in this
  project's chat history for the fuller explanation of what was turned down
  and why (obfuscation/"unbreakable" claims, from-scratch decoders, the
  VPN-block / ISP-bypass pair, P2P mesh streaming, lip-sync vision analysis).

## New features
| Item | Where |
|------|-------|
| First-launch language picker (9 languages: English, Urdu, Hindi, Arabic, Persian, Pashto, Punjabi, Bengali, Sindhi; RTL for ur/ar/fa/ps/sd) | `lib/features/onboarding/language_onboarding_screen.dart`, wired in after the splash screen, once, via a `language_onboarded` flag in `SettingsController` |
| Notification Play/Pause/Stop buttons during background playback | `PlaybackService.kt` (buttons), `MainActivity.kt` (`zeb/remote` channel forwards taps to Dart), `player_screen.dart` (handles them) |
| Dual subtitles (a second track, e.g. a translation, shown smaller above the main line) | `player_screen.dart` (`cues2`, `subs2On`), subtitle sheet has a second "Load second subtitle track" button; reuses the existing `parseSubtitles` (SRT/VTT/ASS) with no new dependency |
| Device RAM read once at startup | `MainActivity.kt` (`totalRamMb`), `main.dart` (caches it, fails silently on older builds) |

## What this is not
* Not the Zeb-AudioCore/Zeb-VideoCore "from scratch, zero-dependency C++20"
  engines, not LLVM obfuscation/"unbreakable" stealth, not post-quantum
  signatures, not a VPN-detection kill-switch, not an ISP/DNS-level
  geo-block bypass, not P2P mesh streaming, not vision-based lip-sync. These
  were discussed and turned down for this project; see chat history.
* `minSdk` stays 21 as requested. No existing feature or file structure from
  Part 3C was removed; everything in the table above is additive.
* The universal language list is 9 languages today, not "every language in
  the world" - more are added the same way (one entry in
  `lib/core/l10n/app_strings.dart`) when asked for.
