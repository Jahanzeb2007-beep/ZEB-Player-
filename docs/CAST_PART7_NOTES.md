# Cast Part 7 - every TV (Chromecast, DLNA, Kodi, any browser)

## What changed
- **Red error on the Cast button fixed.** The sheet started the TV search while it was still
  being built, so the controller told the screens to rebuild in the middle of a build
  (`'_dependents.isEmpty': is not true`). The search now starts after the first frame, the
  controller never notifies during a build, and the player bar stays on screen while the sheet
  is open (`onSheetOpened` / `onSheetClosed` in `player_screen.dart`, 3 lines).
- **Four ways to reach a TV**, all in one list:
  1. Chromecast / Google TV / "Chromecast built-in" (found by our own mDNS question AND by
     Android's NsdManager, merged).
  2. DLNA / UPnP (`dlna_discovery.dart`, `dlna_session.dart`): TVs and boxes with no Chromecast.
  3. Kodi / LibreELEC / OSMC (`kodi_session.dart`): found by zeroconf or typed by address.
  4. "Any TV with a web browser" (`browser_link.dart`): the TV opens a short address; the phone
     serves a small player page and controls it. Works on any TV or box that has a browser.
- **Chromecast extras**: send the phone's own offline subtitles (any language, translated too)
  as WebVTT, subtitle size / colour / background, audio track (when the TV lists tracks),
  playback speed (`SET_PLAYBACK_RATE`). Saved subtitles made by the app are picked up
  automatically when casting.
- Speed also works on the TV-browser page. Subtitles also work on Kodi and the browser page.

## Honest limits
- Nothing here was tried on a real TV in the build environment. DLNA, Kodi and the browser page
  were run against fake TVs / a fake browser; the Android part (`CastNative.kt`) was not compiled.
- "Every TV in the world" is not possible: AirPlay, Samsung / LG private protocols and TVs with
  no browser and no Chromecast / DLNA / Kodi are not covered. The browser link is the fallback.
- DLNA TVs usually accept no subtitles; Kodi needs "Allow remote control via HTTP"; the browser
  page cannot style subtitles. Speed is up to the TV.
- A TV's own decoder still decides if a file plays (same as every Cast app).

## Files
New: `browser_link.dart`, `kodi_session.dart`, `dlna_discovery.dart`, `dlna_session.dart`,
`cast_link.dart`, `cast_cues.dart`, `cast_text2.dart`, `test/dlna_cues_test.dart`.
Changed: `cast_controller.dart`, `cast_models.dart`, `cast_session.dart`, `cast_ui.dart`,
`cast_media_server.dart`, `CastNative.kt`, `player_screen.dart` (3 lines).

## Test on the phone (Vivo Y15s)
1. Open Cast: the red error must be gone and the list must fill within ~10 s.
2. Chromecast: connect, then Advanced > Send phone subtitles, change size / colour, try speed.
3. A TV with no Chromecast: "Any TV with a web browser", type the shown address in its browser.
4. Kodi: turn on HTTP control, use "Kodi / LibreELEC / OSMC (by address)".
