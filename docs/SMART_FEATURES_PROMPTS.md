# ZEB Player - 4 Smart Features - ChatGPT Prompt Pack

HOW TO USE
1. For EACH prompt below (P1 ... P11): open a NEW ChatGPT chat.
2. Paste the whole "COMMON HEADER" first, then paste that one prompt.
3. Attach the files named under "ATTACH" (copy them from your project / the ZIP).
4. ChatGPT returns the listed files. Send me those files. I review, fix and wire them.
5. Go in order P1 -> P11. Do not skip. When all are done I build the final complete ZIP.

---

# COMMON HEADER (paste first, every time)

You are a senior Flutter (Dart) + Kotlin engineer. You are helping finish "ZEB Player", an existing Android video/audio player app (Flutter UI + native Kotlin, minSdk 21 / Android 5.0 up to the newest Android). I am not a programmer. Another AI (Claude) will review your files and connect them to the app, so follow these rules exactly.

OUTPUT RULES
1. Return ONLY the files listed in the prompt. Each file complete, in its own code block, with the exact path as a heading. No "rest of code here", no snippets, no extra files, no edits to any other file.
2. Never rename anything in the INTERFACE CONTRACT below. Files from other prompts depend on those exact names.
3. Do not add pub.dev packages or Gradle libraries unless the prompt explicitly allows one. Allowed already: Flutter SDK, shared_preferences.
4. Dart: null-safe, must pass `flutter analyze` with no errors. Kotlin: must compile on minSdk 21 (guard newer APIs with Build.VERSION.SDK_INT).
5. Comments in simple English. Every user-visible text goes in one place (a `Map` or a const class in that file) so it can be translated later. English is required; Urdu and Hindi are optional.
6. After the files add "ASSUMPTIONS & RISKS" (max 10 lines): everything you had to guess.
7. You cannot run the code. Do not claim it was tested.

PRODUCT RULES (all 4 features)
- 100% on-device. No internet, no API, no cloud, no analytics.
- No camera frame and no audio sample is ever saved, logged or sent. Process, then discard immediately.
- Every feature is OFF by default and has its own switch in Settings.
- A permission is requested only when the user turns that feature ON, after an English explanation screen. Example text: "ZEB Player uses the microphone only inside the app, only while a video is playing, to detect snoring or breathing. Nothing is recorded, saved or sent anywhere. All processing is on your phone."
- If the user denies a permission: the feature stays OFF, the app works normally, no repeated nagging.
- Camera and microphone are never active when the app is in the background, when the video is paused, or while casting to a TV.
- Must run on cheap low-end phones: low sampling rate, small buffers, no busy loops, no heat.
- Battery Saver ON: the feature still works, only lighter (slower sampling). Exception: Edge Glow has its own setting "Turn off in Battery saver" (default ON).
- Sleep detection can be wrong, so the app must ALWAYS ask before pausing.

EXISTING APP FACTS
- Native channels already exist: `zeb/system` (methods: getVolume, setVolume as double 0..1, getBrightness, batteryInfo -> map with bool `powerSave`, keepOn, sdk), `zeb/media` (method `thumb` {uri,w,h} -> JPEG bytes).
- Native extra features are written as a self-contained Kotlin class created in MainActivity like `CastNative(this, engine)`. Follow the same pattern: `class X(private val activity: Activity, flutterEngine: FlutterEngine)` that registers its own channels in `init`. Put it in package `com.zeb.player`.
- The player screen already has: touch time `_touched`, `engine.position`, `engine.playing`, `engine.setPlaying(bool)`, a periodic tick, and a separate old "sleep timer" (leave it alone).
- Audio effects are done by an `AudioFx` object, applied only by engines that have `supportsAudioFx` (mpv / FFmpeg engines). The Media3 engine cannot apply audio filters.

INTERFACE CONTRACT (exact names; folder for Dart: `lib/features/smart/`)
Native channels:
- MethodChannel `zeb/smart`:
  - `permissionStatus` {kind: "mic"|"camera"} -> bool
  - `requestPermission` {kind} -> bool (completes after the system dialog)
  - `startSensors` {motion: bool, mic: bool, camera: bool, sampleMs: int}
  - `stopSensors` -> null
  - `captureEdges` {left:int, top:int, right:int, bottom:int} (video rectangle in window pixels) -> List<int> of 16 ARGB colors (top 4 left->right, right 4 top->bottom, bottom 4 left->right, left 4 top->bottom), or null if capture is not possible
- EventChannel `zeb/smart_events`, each event is a Map:
  - {"t":"motion","still":bool,"level":double}   level = recent accelerometer variance in m/s^2
  - {"t":"mic","db":double}                       approx 0..90 (relative loudness, not a recording)
  - {"t":"eyes","face":bool,"closed":double}     closed = 0..1 probability both eyes closed
Dart (all in `lib/features/smart/`):
- `smart_settings.dart`: `class SmartKeys` (string constants, all prefs keys start with `sm_`), `class SmartSettings extends ChangeNotifier` with `static final SmartSettings instance`, `Future<void> load()`, `Future<void> setValue(String key, Object value)`, and getters with defaults:
  sleepOn=false, sleepSensitivity=1 (0 low, 1 normal, 2 high), sleepWaitMin=10, sleepUseMotion=true, sleepUseTouch=true, sleepUseCamera=false, sleepUseMic=false,
  noiseOn=false, noiseStrength=50 (0..100), noiseManual=false, noiseManualLevel=0 (0..100),
  replayOn=false, replayTriggerCount=2 (2..5),
  glowOn=false, glowIntensity=60 (0..100), glowThickness=40 (0..100), glowOffInBatterySaver=true.
- `smart_permission_gate.dart`: `enum SmartFeature { sleepMic, sleepCamera, noiseMic }`, `class SmartPermissionGate { static Future<bool> ensure(BuildContext context, SmartFeature feature); }` shows the English explanation screen first, then asks the system permission through `zeb/smart`.
- `smart_sensors.dart`: events `MotionEvent`, `MicEvent`, `EyesEvent` (+ base `SmartEvent`), and `class SmartSensors { static final SmartSensors instance; Stream<SmartEvent> get events; Future<void> acquire(String owner,{bool motion=false,bool mic=false,bool camera=false}); Future<void> release(String owner); Future<void> releaseAll(); }`. Several owners share one native recorder (reference counted).
- `sleep_detector.dart`: `class SleepConfig`, `class SleepDetector { SleepDetector(SleepConfig c); void onTouch(DateTime now); void onMotion(MotionEvent e, DateTime now); void onMic(MicEvent e, DateTime now); void onEyes(EyesEvent e, DateTime now); double score(DateTime now); bool shouldWarn(DateTime now); bool looksAwake(DateTime now); void reset(); }`
- `awake_position_store.dart`: `class AwakePositionStore { static Future<void> save(String videoKey, Duration p); static Future<Duration?> load(String videoKey); static Future<void> clear(String videoKey); }`
- `sleep_smart_controller.dart`: `enum SleepPhase { idle, warning, fading, paused }`, `class SleepSmartController extends ChangeNotifier` (ctor takes callbacks: `Duration Function() position`, `bool Function() isPlaying`, `Future<void> Function() pause`, `Future<double> Function() getVolume`, `Future<void> Function(double) setVolume`, `DateTime Function() lastTouch`, `String videoKey`), methods `Future<void> start()`, `Future<void> stop()`, `void onTick()`, `void onUserTouched()`, `SleepPhase get phase`, `int get secondsLeft`.
- `sleep_smart_ui.dart`: `class SleepWarningOverlay` (widget), `Future<bool> askResumeFromAwake(BuildContext c, Duration p)`.
- `noise_adaptive_controller.dart`: `class NoiseAdaptiveController extends ChangeNotifier` (ctor callbacks: `AudioFx Function() currentFx`, `Future<void> Function(AudioFx) applyFx`, `bool Function() engineSupportsFx`), methods `Future<void> start()`, `Future<void> stop()`, getters `double ambientDb`, `int boostPercent`, `bool get limitedBySpeaker`.
- `replay_tracker.dart`: `class ReplayMoment { String id; String videoKey; String videoName; String videoUri; int startMs; int endMs; String title; int createdMs; }`, `class ReplayTracker { ReplayTracker({required int triggerCount, required void Function(ReplayMoment) onMoment}); void onSeek(Duration from, Duration to); void onPosition(Duration p); void reset(); }`
- `replay_store.dart`: `class ReplayStore { static Future<List<ReplayMoment>> list(); static Future<List<ReplayMoment>> forVideo(String videoKey); static Future<void> add(ReplayMoment m); static Future<void> rename(String id, String title); static Future<void> delete(String id); static Future<void> clearAll(); }` (stored as JSON text in shared_preferences, key `sm_replay_json`, max 500 items, oldest dropped).
- `replay_scenes_screen.dart`: `class ReplayScenesScreen extends StatefulWidget` (list "My Replayed Scenes", thumbnail, rename, delete; tap = callback `onOpen(ReplayMoment)`).
- `replay_markers.dart`: `class ReplayMarkersBar extends StatelessWidget` (draws small markers on a seekbar: params `List<ReplayMoment> moments`, `Duration duration`).
- `edge_color_sampler.dart`: `class EdgeColorSampler { static Future<List<Color>?> sample(Rect videoRectPx); }`
- `edge_glow_overlay.dart`: `class EdgeGlowOverlay extends StatefulWidget` (params: `Rect videoRect` in logical px, `bool playing`, `double intensity`, `double thickness`, `bool lowPower`).
- `smart_settings_page.dart`: `class SmartSettingsPage extends StatelessWidget`.

---

# P1 - Settings + Permission gate (3 files)

FILES
1. `lib/features/smart/smart_settings.dart`
2. `lib/features/smart/smart_permission_gate.dart`
3. `lib/features/smart/smart_text.dart` (all English texts for the 4 features: switch names, short explanations, the 3 permission explanation screens, honest-limit notes; plus matching Urdu and Hindi maps, may be marked "TODO translate" if unsure)

REQUIREMENTS
- Implement exactly the contract. Values are clamped to their ranges on load and on set. Corrupt or missing prefs fall back to defaults.
- Permission explanation screen: full-screen page, big title, 3 short bullet lines (what is used / only while video plays / nothing saved or sent), buttons "Not now" and "Continue". "Continue" calls `zeb/smart` `requestPermission`. "Not now" or denied returns false. If the system says "don't ask again", show one plain message that the user can enable it in phone Settings (do not loop).
- The explanation screen for sleepMic/noiseMic uses the microphone text; sleepCamera uses a camera text: "ZEB Player uses the front camera only inside the app, only while a video is playing, to see if your eyes are closed. No picture is taken, saved or sent. Everything is processed on your phone and discarded instantly."
- Texts must be honest: Noise-Adaptive Audio note: "This cannot perfectly separate voices from music. It boosts the voice range and compresses sound. On the phone speaker the app also hears its own sound, so it works best with headphones."

ATTACH: nothing.

---

# P2 - Native motion + microphone level + Dart sensor wrapper (2 files)

FILES
1. `android_overrides/app/src/main/kotlin/com/zeb/player/SmartSensorsNative.kt`
2. `lib/features/smart/smart_sensors.dart`

REQUIREMENTS (Kotlin)
- Class `SmartSensorsNative(activity: Activity, flutterEngine: FlutterEngine)` registering MethodChannel `zeb/smart` and EventChannel `zeb/smart_events` exactly as in the contract. Methods `permissionStatus`, `requestPermission` (mic only here; camera is added in P3 by a separate class that shares this channel: so design `SmartSensorsNative` to accept an optional `CameraPart` interface `{ fun hasPermission(): Boolean; fun request(cb:(Boolean)->Unit); fun start(sampleMs:Int, emit:(Map<String,Any>)->Unit); fun stop() }` and call it if present; leave a clear TODO hook), `startSensors`, `stopSensors`. `captureEdges` also forwards to an optional `EdgePart` interface (P9), returns null if absent.
- Accelerometer: SensorManager TYPE_ACCELEROMETER at SENSOR_DELAY_NORMAL (low rate). Compute variance over a 3-second window; emit {"t":"motion","still":variance<0.02,"level":variance} once per `sampleMs` (default 1000). Unregister when stopped.
- Microphone: AudioRecord, 8000 Hz, mono, PCM16, small buffer, VOICE_RECOGNITION source (fall back to MIC). Read in a background thread, compute RMS -> approximate dB (map to 0..90), emit {"t":"mic","db":x} once per `sampleMs`. Never write samples anywhere, no file, no log. Zero the buffer after use. Stop and release on `stopSensors`, on activity `onPause`/`onStop` (expose `fun onPause()` and `fun onResume()` that MainActivity will call; on resume do NOT auto-restart: Dart restarts it).
- Runtime permission RECORD_AUDIO through `activity.requestPermissions`; expose `fun onRequestPermissionsResult(code:Int, perms:Array<String>, results:IntArray)` that MainActivity will forward. Use a request code that does not clash (use 7421).
- Thread safety: all events to Flutter on the main thread.
(Dart)
- `SmartSensors` per contract: reference-counted `acquire/release` by owner name, `startSensors` called with the union of requested sensors, `stopSensors` when no owner remains. `events` is a broadcast stream parsing the maps into `MotionEvent/MicEvent/EyesEvent`. Handle missing plugin (`MissingPluginException`) quietly. Add `didChangeAppLifecycleState` handling via `WidgetsBindingObserver`: on paused -> `releaseAll`-style stop (owners are told through a `Stream<void> get wentToBackground`).

ATTACH: `android_overrides/.../MainActivity.kt` (read only, to see the style), `lib/features/cast/` is NOT needed.

---

# P3 - Native front camera + offline face/eye detection (2 files)

FILES
1. `android_overrides/app/src/main/kotlin/com/zeb/player/SmartCameraNative.kt`
2. `docs/SMART_ANDROID_NOTES.md` (exact lines to add: AndroidManifest permission/uses-feature lines, Gradle dependency line(s), ProGuard lines if needed, Android 5-14 behavior notes)

REQUIREMENTS
- Class `SmartCameraNative(activity: Activity) : CameraPart` (the interface defined in P2; copy its exact definition at top of file as a comment so it can be matched).
- Use Camera2 (no CameraX, to avoid a new library) with the FRONT camera, lowest YUV size >= 320x240, ImageReader with 2 buffers, process ONE frame every `sampleMs` (default 2000) and drop all others immediately. Close every Image right away. No preview surface, no saving, no logging of pixels.
- Face detection: ONE new library is allowed: Google ML Kit face detection, the BUNDLED on-device model (artifact `com.google.mlkit:face-detection`, NOT the Google Play services one), so it works offline. Settings: FAST mode, classification mode ALL (needed for eye-open probability), no landmarks, no contours, no tracking. Result: {"t":"eyes","face":found,"closed":1 - min(leftEyeOpenProb,rightEyeOpenProb)}; if probabilities are null treat as unknown (face=true, closed=0).
- Rotate the image correctly for the front camera.
- Stop camera and close detector in `stop()`, and also on activity pause. Handle camera in use by another app, no front camera, permission revoked, and device that is too slow (if one frame takes > 1 s, double the sample interval automatically up to 8 s).
- The camera light will be on while active: mention this in the notes file.

ATTACH: output of P2 (`SmartSensorsNative.kt`).

---

# P4 - Sleep detector (pure Dart) + tests + awake-position store (3 files)

FILES
1. `lib/features/smart/sleep_detector.dart`
2. `test/sleep_detector_test.dart`
3. `lib/features/smart/awake_position_store.dart`

REQUIREMENTS
- `SleepDetector` is pure Dart (no Flutter import) so it can be unit tested. It only combines the signals the user enabled in `SleepConfig` (useMotion, useTouch, useCamera, useMic, sensitivity 0..2, waitMinutes).
- Signals (each gives 0..1 "sleepy" evidence): touch idle (time since last touch / waitMinutes, capped at 1); phone still (motion `still` true for a long time); eyes closed or no face (average of the last ~60 s of camera events; "no face" counts as 0.6); breathing/snoring (mic: slow, regular, low-level pattern; IMPORTANT: the mic also hears the phone's own speaker, so this signal is weak, weight it low and ignore it when the loudness follows big changes in the video's sound; use a rolling quiet floor, not raw dB).
- Score = weighted average over ENABLED signals only (weights: touch 0.35, motion 0.25, eyes 0.25, mic 0.15, renormalized). Threshold by sensitivity: low 0.85, normal 0.75, high 0.65.
- `shouldWarn` is true only if: score >= threshold continuously for 60 s, AND the time since last touch >= waitMinutes, AND at least 2 different enabled signals agree (if the user enabled only touch+motion, both must be sleepy). Never warn in the first 2 minutes of a video.
- `looksAwake` is true when score < 0.3 or a touch happened in the last 60 s (used to save "last awake position").
- Tests: table-driven tests for each sensitivity, only-touch+motion mode, camera-only-eyes closed, mic ignored when disabled, touch resets, first-2-minutes rule, continuous 60 s rule.
- `AwakePositionStore`: shared_preferences key `sm_awake:<videoKey>`, value milliseconds; `clear` on call; keep at most 200 videos (drop oldest).

ATTACH: output of P1 (`smart_settings.dart`), P2 (`smart_sensors.dart` for the event classes).

---

# P5 - Sleep-Smart controller + warning UI (2 files)

FILES
1. `lib/features/smart/sleep_smart_controller.dart`
2. `lib/features/smart/sleep_smart_ui.dart`

REQUIREMENTS
- Controller per contract. `start()` reads `SmartSettings`, asks `SmartSensors.acquire("sleep", motion:..., mic:..., camera:...)` only for the sensors the user enabled, builds the `SleepDetector`, listens to `events`. If mic/camera acquisition fails -> continue with the other signals, do not crash.
- `onTick()` (called by the player about every 500 ms): if playing, feed the detector; every 10 s while `looksAwake` is true save `AwakePositionStore.save(videoKey, position)`; if `shouldWarn` -> phase `warning`.
- Warning: phase `warning`, `secondsLeft` counts 30 -> 0. During the countdown lower the phone volume smoothly from the user's volume to about 10% (use `getVolume/setVolume`, remember the original). Any touch (`onUserTouched`) or `looksAwake` cancels it, restores the original volume at once, and starts a 10-minute cool-down before the next warning. At 0 -> `pause()`, phase `paused`, restore the original volume (so the next play is not silent), keep the awake position.
- If the app goes to background, or the video is paused by anyone, or casting starts: cancel the warning, restore volume, `release("sleep")`.
- UI: `SleepWarningOverlay` = centered card over the video: "Are you awake?", big countdown number, one big "I'm awake" button; high contrast, works in landscape. `askResumeFromAwake(context, position)` = dialog "Resume from where you last stayed awake? (mm:ss)" with "Resume" / "Start over", returns true for Resume.
- No frames, no audio stored; no logging of sensor values.

ATTACH: outputs of P1, P2, P4.

---

# P6 - Noise-Adaptive Audio (2 files + 1 test)

FILES
1. `lib/features/smart/noise_adaptive_controller.dart`
2. `lib/features/smart/noise_adaptive_panel.dart` (small settings widget: on/off, strength slider, manual override switch + level slider, live "Room noise: N dB, boost: N%" line, honest-limit text)
3. `test/noise_adaptive_test.dart`

REQUIREMENTS
- Read the ATTACHED `audio_fx.dart` carefully. Use ONLY the effect fields and filters that already exist there (speech-band lift, compression / smart level, noisy-room profile, bass, limiter, hiss reduction, etc.). Do NOT invent a new audio engine or new filters. Decide a clear mapping from "ambient noise" to those existing fields and document it in comments. The existing limiter must always stay on.
- Microphone use: only the loudness number from `SmartSensors` (`MicEvent.db`). No recording.
- Ambient estimate: the mic also hears the phone's own speaker. So keep a rolling 20-second window of dB values and use its LOW percentile (about the 10th) as the ambient floor, not the average. Smooth it (exponential, slow).
- Update at most every 2 seconds. Hysteresis of about 3 dB. Limit the change per step so there are never sudden jumps. Boost is capped (never more than the user's `noiseStrength` allows). Strength slider 0..100 scales the whole effect.
- Manual override: if `noiseManual` is true, use `noiseManualLevel` instead of the microphone and do not touch the mic at all. If the user changes Audio Studio sliders by hand, pause adaptation for 60 s.
- If `engineSupportsFx()` is false: do nothing, expose a getter so the UI can say "This video's player engine cannot change sound. Open Audio Studio to switch." Do NOT switch engines by yourself.
- `limitedBySpeaker` = true when headphones/Bluetooth are not detected (if you cannot detect it, return true and say so in ASSUMPTIONS).
- Restore the original `AudioFx` when stopped or turned off.
- The test file checks: floor estimation ignores short loud peaks, smoothing, hysteresis, strength scaling, cap, manual mode.

ATTACH: P1 and P2 outputs, `lib/engines/audio_fx.dart`, `lib/features/audio/audio_studio_panel.dart`.

---

# P7 - Replay detector + scenes store (3 files)

FILES
1. `lib/features/smart/replay_tracker.dart`
2. `test/replay_tracker_test.dart`
3. `lib/features/smart/replay_store.dart`

REQUIREMENTS
- `ReplayTracker` is pure Dart. Inputs: `onSeek(from, to)` when the user (or a double-tap/gesture) seeks, `onPosition(p)` for normal playback progress.
- A "replay" = seek backward by at least 2 s where the length of the range `[to, from]` is between 5 and 30 seconds, OR the same range (80% overlap) is watched again. When the same range has been replayed `triggerCount` times (2..5, default 2), call `onMoment` once with start/end (round to whole seconds, add 1 s of lead-in before start).
- Ignore: seeks while the user is dragging the seekbar quickly across big distances (> 60 s), forward seeks, repeated moments overlapping an existing one for the same video (merge instead of duplicating), the loop A-B function if active (the player will call `reset()`).
- `ReplayStore`: JSON in shared_preferences key `sm_replay_json`; max 500 moments, oldest dropped; `id` = microsecond timestamp string; all methods safe against corrupt JSON (fallback to empty list and keep a backup key `sm_replay_json_bad`).
- Tests: backward seek counts, 4 s and 31 s ranges are rejected, trigger count 2/3, merging, dragging ignored, store add/rename/delete/clear with corrupt JSON.

ATTACH: P1 output.

---

# P8 - Replay scenes screen + seekbar markers (2 files)

FILES
1. `lib/features/smart/replay_scenes_screen.dart`
2. `lib/features/smart/replay_markers.dart`

REQUIREMENTS
- `ReplayScenesScreen`: title "My Replayed Scenes"; list grouped by video name; each row: thumbnail (16:9), title, "mm:ss - mm:ss", created date. Tap = `onOpen(moment)`. Long-press or menu = Rename (dialog) / Delete (confirm). App bar action "Clear all" with confirm. Empty state text. Dark theme friendly, big touch targets.
- Thumbnails are NOT stored. Load them on demand with the existing channel: `MethodChannel('zeb/media').invokeMethod('thumb', {'uri': uri, 'w': 320, 'h': 180, 'timeMs': startMs})` -> JPEG bytes or null (the `timeMs` argument will be added to the native side by Claude; if it returns null show a placeholder icon). Limit to 3 loads at the same time, keep a small in-memory cache (max 60 images), cancel loads for rows that scrolled away.
- `ReplayMarkersBar`: a thin `CustomPaint` strip that sits over the seekbar; each moment = a small rounded marker at `startMs/duration`; markers closer than 6 px are drawn as one. Must not intercept touches (use `IgnorePointer`).

ATTACH: P7 outputs.

---

# P9 - Native edge-color sampler + Dart wrapper (2 files)

FILES
1. `android_overrides/app/src/main/kotlin/com/zeb/player/EdgeColorNative.kt`
2. `lib/features/smart/edge_color_sampler.dart`

REQUIREMENTS
- Important background: Flutter cannot read pixels from a video that is drawn by a native view/texture, and ZEB Player has several engines. So the colors are taken on the native side from what is really on screen, which works for every engine.
- Kotlin: `class EdgeColorNative(activity: Activity) : EdgePart` (interface defined in P2; copy its exact definition at the top as a comment). `captureEdges(left,top,right,bottom)`: use `PixelCopy.request(window, srcRect, bitmap, listener, handler)` on Android 8.0+ (API 26+) into a SMALL bitmap (about 64 px on the long side, recycle at once). If the window is secure (FLAG_SECURE) or PixelCopy fails or API < 26, return null. Compute 16 average colors from strips just INSIDE the video rectangle edges (top 4, right 4, bottom 4, left 4 as in the contract), ignore near-black pixels when the strip is mostly black (letterbox), return ARGB ints. At most one capture in flight; drop requests while busy.
- The glow is drawn outside the video rectangle, so capture never sees the glow itself (explain in a comment).
- Dart: `EdgeColorSampler.sample(Rect videoRectPx)` calls `zeb/smart captureEdges`, returns 16 `Color`s or null; never throws; if the platform says not possible 3 times in a row it returns null quickly without calling again for 30 s.

ATTACH: P2 output (`SmartSensorsNative.kt`).

---

# P10 - Edge glow GPU overlay (3 files)

FILES
1. `lib/features/smart/edge_glow_overlay.dart`
2. `shaders/edge_glow.frag`
3. `docs/EDGE_GLOW_NOTES.md` (the exact `pubspec.yaml` lines to register the shader, how it falls back)

REQUIREMENTS
- Flutter fragment shader (`FragmentProgram`) that paints a soft glow around the video rectangle using the 16 edge colors. Do not rely on uniform arrays (not supported on all Flutter versions): declare 16 separate `vec4` uniforms `c0..c15`, plus `uSize`, `uRect`, `uThickness`, `uIntensity`. Glow fades smoothly outward and is interpolated between neighbouring edge colors.
- `EdgeGlowOverlay`: samples colors every 400 ms while `playing` (every 1000 ms when `lowPower`), animates smoothly from old to new colors (about 500 ms), stops the timer when not playing or app in background. When sampling returns null, show nothing (never a fake color).
- Wrap in `RepaintBoundary` and `IgnorePointer`. If shader loading fails, use a plain `CustomPainter` fallback (blurred gradient rectangles) so the app never crashes.
- If the video fills the whole screen there is no room for the glow: draw nothing (and expose a static helper `bool hasRoom(Size screen, Rect video)`).
- Honest note in comments: on Android 7 and older, or when the screen is secure, no glow.

ATTACH: P9 outputs.

---

# P11 - Settings page for all 4 features (1 file + 1 doc)

FILES
1. `lib/features/smart/smart_settings_page.dart`
2. `docs/SMART_PRIVACY_TEXT.md` (the text to add to the in-app Privacy Policy and to `docs/PERMISSIONS.md`: camera, microphone, what is processed, nothing saved; English + Urdu + Hindi)

REQUIREMENTS
- One page "Smart features" with 4 cards (Sleep-Smart Playback, Noise-Adaptive Audio, Replay-Loop Learning, Mood-Sync Edge Glow). Each card: switch (OFF by default), one-line explanation, expandable settings:
  - Sleep: sensitivity (3 buttons), wait time (5/10/15/20/30 min), 4 sensor checkboxes (Motion, Touch, Camera, Microphone). Turning Camera or Microphone ON calls `SmartPermissionGate.ensure`; if false the checkbox stays OFF. Turning the main switch ON with camera/mic already chosen also asks. Text: "You can use motion and touch only, with no camera and no microphone."
  - Noise: strength slider, manual override switch + slider, honest-limit text. Turning ON asks the mic permission unless manual override is on.
  - Replay: trigger count (2..5), "Clear all replayed scenes" (confirm), button "Open My Replayed Scenes".
  - Glow: intensity slider, thickness slider, "Turn off in Battery saver" switch.
- Reads and writes only `SmartSettings.instance`. Dark theme friendly, big touch targets, works on small phones, RTL safe.

ATTACH: P1, P6 (`noise_adaptive_panel.dart`) and P8 (`replay_scenes_screen.dart`) outputs.
