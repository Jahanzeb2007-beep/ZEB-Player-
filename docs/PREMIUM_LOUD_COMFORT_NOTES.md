# Premium UI + Loud & clean sound + Eye Comfort + Rotation (this build)

Subtitle features are removed in this package (the files in DELETE_LIST were deleted, nothing refers to them).

## 1. Build errors fixed
- music_home.dart: `SmartRuleSet isn't a type` -> import of smart_playlist_evaluator.dart added.
- now_playing_screen.dart: `CastDevice isn't a type` -> import of music_cast_adapter.dart (exports CastDevice) added.

## 2. Rotation (lib/features/player/zeb_auto_rotate.dart + MainActivity.kt)
- Film opened: upright. Turning the phone sideways does nothing by itself.
- Screen button pressed: landscape at once. The two landscape sides then follow the phone by themselves
  (handsfree on the other side needs no button). Turning the phone upright does NOT leave landscape.
- Screen button pressed again: back to upright (reel side).
- Player lock pressed: rotation is frozen until unlocked. The old "App Auto Rotate" menu item was removed.

## 3. Eye Comfort (lib/features/comfort/eye_comfort.dart + AmbientLightNative.kt) - automatic, no button
Four shades follow the room light sensor (clock if the phone has no sensor): daylight (none), indoor (light warm),
evening (warm amber), night (deep amber). One flat colour layer, fades in 1.6 s, light sensor read only while a film is open.
Hidden switch: SharedPreferences bool `eye_comfort` (default true).

## 4. Loud AND clean (Auto Loud, default ON; lib/engines/auto_loud.dart, ZebLoudness.kt)
- Extra gain by phone volume: +12 dB at low volume falling to +8 dB at full volume, always BEFORE a peak limiter.
- Native engines (ZEB Media3+FFmpeg "zebff", system player): Android DynamicsProcessing (gain + limiter, Android 9+)
  or LoudnessEnhancer (older). Engines with libmpv filters: volume + alimiter filter (as before).
- Video: ZEB's own engine (same hardware decoder as Media3) is tried right before plain Media3 (ZebEngine._ownNativeFirst).
- Music: same (MusicPlayerController._loudOrder), not while Crossfade is on (native engines play one song at a time).
- Native engines now also obey setVolume (mute / sleep fade).

## 5. Premium UI (light, one-shot animations; lib/core/theme/zeb_motion.dart)
App-open fade + tiny zoom, smooth page transitions, rounded sheets/dialogs/menus, folder cards and video rows
reveal softly (first items only) and press-scale on folder cards, player bar fades in and out.
