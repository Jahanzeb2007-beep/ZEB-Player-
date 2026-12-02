# ZEB Player - PROGRESS (re-upload this zip in a new chat to continue)

## Owner Info (7 taps)
- [x] O1a owner_info_validation.dart  - received, reviewed OK (saved in lib/features/owner_info/)
- [x] O1b owner_info_page.dart        - received, reviewed, 4 small fixes applied (retry label, LTR numbers, keyboard learning off)
- [x] O1c test/owner_info_validation_test.dart - received, expectations checked by hand against the validator; import changed to package:zeb_player/...
- [x] O3  DONE by Claude: 7 taps wired (home_screen.dart -> VaultAccess.unlock -> OwnerInfoPage); en/ur/hi text (security_labels.dart + test); FLAG_SECURE (MainActivity.kt 'secure' + core/security/secure_screen.dart) on Owner Info page and PIN screens
- [x] Copyright line: set in lib/features/owner_info/owner_info_config.dart (kOwnerCopyrightLine)

## STAGE ORDER (owner decision): 1) Owner Info 100%  2) PIN Vault 100%  3) Recovery/Restore 100%  -> then continue the app
Owner Info: DONE except the Copyright line text (owner supplies).

## PIN Vault - core fixes done by Claude (PV1)
- [x] schema v2: pin_attempts table + DbPinAttemptStore (lock survives app restart); VaultAccess now uses it
- [x] VaultAuth.hasRecoveryKey(), changePin(old,new)
- [x] VaultKeyStore throws VaultKeyMissingException instead of silently making a new key when the vault file exists
- [x] AppDatabases.openVault no longer remembers a failed open
- [x] test/vault_auth_test.dart
- [x] PV2: Forgot-PIN screen (Recovery Key reset, integrated into PIN gate) + reusable Change-PIN screen; lockout schedule corrected to 5m / 15m / 30m / 60m
  - Change-PIN screen is implemented as a reusable route but is not yet linked from Settings UI.
- [x] PV3: opt-in biometric unlock in PIN gate (native Android biometric channel; fingerprint on Android 6-8, BiometricPrompt on Android 9+); PIN fallback remains available. No Settings toggle yet.
- [x] PV4 App Lock: opt-in app-wide lock, PIN/biometric re-authentication on cold start and after backgrounding; setting changes are re-read before app background. Child Lock + Protected settings remain not started.
- [x] PV5: Child Lock + Protected Settings (delivered in PV5 ZIP)
- [x] PV6: Hide / Unhide videos using verified app-private copy, Android-version-aware MediaStore deletion consent, SQLCipher vault index and restore integrity checks (delivered in PV6 ZIP)
- [x] PV7: Vault media encryption implemented (AES-256-GCM, separate secure-storage key, PV6 plaintext migration on restore); still needs full encrypted backup/key recovery UI, orphan-file reconciliation UI, VaultKeyMissingException recovery UI and device/build validation

## PIN Vault (security stage)
- [x] O2a lib/features/security/pin_rules.dart - received, reviewed OK (PinPolicy, PinAttemptLimiter, stores)
- [x] O2b lib/features/security/pin_gate.dart - received, reviewed, 4 fixes applied (back blocked on Recovery Key screen; setPin failure returns to Create; failed attempt counted BEFORE slow verify; cleanup)
- [x] O2c test/pin_rules_test.dart - received, all expectations hand-checked against pin_rules.dart
- KNOWN LIMIT (fix later in DB store): lockout uses wall-clock time, so moving the phone clock forward skips a lock. Fix: store elapsedRealtime + boot id.
- NOTE for gate review: register the failed attempt BEFORE slow verify finishes, or at least guard against app kill during verify.
- TODO later: showPinGate uses InMemoryPinAttemptStore by default -> add DB-backed store (lockout must survive app restart).
- TODO later: FLAG_SECURE on the Recovery Key screen; clipboard copy of the key is readable by other apps on old Android (consider removing Copy or auto-clearing).
- TODO later: if app is killed on the Recovery Key screen the key is lost -> add 'make a new Recovery Key' after PIN login.
- TODO later: _initialize() error path shows Enter PIN even if hasPin() failed -> add Retry.


## App Lock (PV4 incremental patch)
- `AppLockGuard` blocks the app behind the existing Vault PIN gate when App Lock is enabled. The gate also offers the previously enrolled biometric shortcut; PIN remains the fallback.
- App Lock can be enabled/disabled in Settings > Security. Both changes require a successful Vault unlock.
- The preference stores only an enabled/disabled flag; no PIN, biometric data, or credential is stored in SharedPreferences.
- A lock is applied on cold start and when returning after the app was backgrounded. System biometric prompt interruptions are ignored while the PIN gate is active.
- Child Lock and protected-settings restrictions are not included in this patch.
- Verification: static source review and archive integrity only; Flutter/Dart SDK and Android build tools were not available, so no analyzer, unit test, or APK build was run.


## PV5 — Child Lock and Protected Settings
- Added Vault-authenticated Child Lock exit; removed gesture-only unlock.
- Protected the Settings screen behind Vault authentication, with retry on cancellation/failure.
- Reuses existing PIN/biometric gate; no PIN material stored in preferences.
- Not device/build verified: Flutter analyze, unit tests, and APK build remain pending.


## PV6 — Hide / Unhide Videos
- [x] Library lock action protected by Vault PIN/biometric gate.
- [x] Copy to app-private `filesDir/hidden_media`, verify byte count + SHA-256 before source removal.
- [x] Android 5–9 legacy write permission (maxSdkVersion 28); Android 10 RecoverableSecurityException consent; Android 11+ MediaStore.createDeleteRequest.
- [x] Encrypted SQLCipher index stores source URI, private path, name, size and checksum.
- [x] Private Vault list and restore to `Movies/ZEB Player`, with size/hash verification before publish.
- [ ] Encrypt media payload bytes at rest; PV6 app-private storage is sandboxed but the payload itself is not individually encrypted.
- [ ] Recovery scan for orphaned files after process death during system consent.
- [ ] Flutter analyze, generated-code check, Kotlin compile, tests, APK build and device validation (toolchain unavailable in this environment).


## PV7 — Vault Media Encryption
- [x] Encrypt newly hidden media with streaming AES-256-GCM before source deletion consent is requested.
- [x] Store a separate random media key in Android Keystore-backed Flutter secure storage; do not reuse the SQLCipher database key.
- [x] Decrypt to temporary storage and verify size + SHA-256 before restoring to Gallery.
- [x] Upgrade PV6 plaintext vault payloads in place on first restore after verifying their stored hash and size.
- [x] Fail closed if the media key is missing during restore; never silently replace it.
- [x] PV8 orphan-file recovery scan and re-index action (see PV8 section).
- [x] PV9 portable encrypted media backup/restore service API; password-protected key manifest and integrity-verified media copies.
- [ ] User-facing folder picker/password UI and VaultKeyMissingException restore flow.
- [ ] Flutter/Dart analysis, Kotlin compile, APK and Android 5–14 device tests (toolchain unavailable here).

## PV8 — Vault Recovery / Integrity Repair
- Added a recovery scan for encrypted `.zebenc` files in the private Vault directory that have no matching database row.
- Native Android code authenticates/decrypts each candidate with AES-256-GCM into a temporary cache file and calculates plaintext size + SHA-256 before reporting it.
- Flutter re-indexes only authenticated candidates; invalid, truncated, or unauthenticated files are ignored. Existing indexed files are excluded to avoid duplicate rows.
- Added a recovery action to the Private Vault screen.
- Not implemented in PV8: portable encrypted backup export/import, recovery-key rotation, and automatic cleanup of stale cache files after process death. These require a separately designed backup format and user-selected destination flow.


## PV9 — Portable Encrypted Vault Media Backup
- Added `VaultMediaBackupService` for password-protected media-only backup folders. Large `.zebenc` payloads are copied as files rather than read fully into memory.
- `manifest.zebvm` protects the media key and index metadata using PBKDF2-HMAC-SHA256 (250,000 iterations by default) and AES-256-GCM; media payloads remain individually AES-256-GCM encrypted.
- Export authenticates each source file before copying. Restore authenticates every backup payload before key installation, file copy, or database changes.
- A different pre-existing device media key is never overwritten; import can update stale media paths in a restored database and skips already-valid matching entries.
- Added native `verifyVaultFile` method for decrypt/tag/hash/size verification and safe media-key install-if-absent-or-identical logic.
- PV9 provides the backup/restore service API, not a completed folder-picker/password UI. The caller must provide a user-selected folder and password. The existing `BackupService` must separately back up Databases 2/3.
- Build/analyzer/device tests remain pending because Flutter/Dart and Android build toolchains are unavailable in this environment.

## PV10 — Portable Backup / Restore UI
- Added a Vault menu to create a password-confirmed encrypted media backup and restore an existing backup folder.
- Restore lists only backup folders containing `manifest.zebvm` and delegates cryptographic verification/key installation to the PV9 service.
- Backup files are stored in app-specific external storage under `ZEBVaultBackups`; the exact path is shown after export.
- Important limitation: no Android SAF folder picker/share sheet yet; Android 11+ file-manager access to `Android/data` may be restricted. The user must transfer the complete folder into the app backup directory before restore.
- Media-only backup: SQLCipher Databases 2/3, PIN/recovery metadata and settings are not included. No separate recovery phrase/key rotation is implemented.
- Flutter analyze/format, Kotlin/Gradle compile, APK build and device tests remain pending; only source-level checks and ZIP integrity can be performed here.

## PV11 — SAF Export, Recovery Phrase, Database 2/3 Backup
- Added Android SAF folder picker and recursive folder import/export via DocumentsContract.
- Portable Vault backup export includes encrypted Database 2 + Database 3 backup (`zeb_databases_2_3.zebdb`) using the existing BackupService.
- Added a separate high-entropy recovery phrase envelope for SQLCipher and media keys, plus phrase rotation and recovery from an exported backup folder.
- Phrase rotation re-wraps the existing keys; it does not rotate the underlying media or SQLCipher keys.
- Database restore remains a separate controlled operation; this stage exports the DB backup but does not automatically replace live DB files.
- Validation: source-level review and ZIP integrity check only. Flutter/Dart/Android build and device tests remain outstanding.


## PV12 — Biometric Native Bridge, Security Settings, Change PIN
- Fixed the unescaped apostrophe in the Private Vault explanatory text (`Android’s folder picker`).
- Restored the `zeb/biometric` MethodChannel in `MainActivity.kt` with `isAvailable` and `authenticate` Boolean results.
- Android 9+ uses the platform `android.hardware.biometrics.BiometricPrompt`; Android 6–8.1 uses `FingerprintManager`; Android 5 reports unavailable without invoking unsupported APIs.
- Added a legacy fingerprint dialog with the exact fallback action text `Use PIN instead`; the Android 9+ prompt uses the same negative-button text.
- Pending biometric authentication is completed with `false` and its cancellation signal/dialog is closed from `onPause`, `onStop`, and `onDestroy`.
- Added the `Biometric Unlock` Settings toggle. It is omitted when native availability is false; enabling first passes `VaultAccess.unlock`, then calls `BiometricVaultAuth.enable`; disabling calls `disable`.
- Added `Change PIN` in Settings > Security. Opening it first passes `VaultAccess.unlock`, then opens the existing `ChangePinScreen` with the unlocked VaultAuth.
- Kept `biometric_vault_auth.dart`, `ChangePinScreen`, App Lock, player Child Lock, and the existing Vault-protected Settings gate unchanged.
- Manifest: retained `USE_BIOMETRIC` and added `USE_FINGERPRINT` capped at API 27 for the legacy API 23–27 FingerprintManager path. No runtime permissions, network permissions, analytics, or other new permissions were added.
- Validation: manual source review, quote/bracket/import/method-channel checks, and ZIP integrity check only. Flutter/Dart analysis, Kotlin/Gradle compilation, APK build, and device tests were not run because the build toolchain is unavailable in this environment.

## PV13 — Recovery and Security Hardening
- Added a `VaultKeyMissingException` recovery decision screen: Recovery Phrase, encrypted backup folder through Android SAF, or Cancel. The phrase path restores only the stored SQLCipher/media key material and reopens the existing Vault; it does not create a fresh key or replace live database files.
- SAF folder recovery imports the `vault_recovery.zebr` envelope and verifies the supplied Recovery Phrase. If the folder instead contains `zeb_databases_2_3.zebdb`, database replacement is a separate explicit confirmation with a prominent data-loss warning and backup password. If both files exist, the database replacement remains optional and separate from phrase-based key recovery.
- Database restore now preserves the pre-restore User/Vault database files and WAL/SHM sidecars in a timestamped `pre_restore_*` directory before replacing the live copies.
- PIN lockouts now persist native `SystemClock.elapsedRealtime()` plus a boot identifier. Same-boot countdowns use monotonic elapsed time; a boot change restarts the full remaining policy lock, so wall-clock changes cannot shorten it. Legacy timestamp-only locks are conservatively re-applied for the full policy duration on upgrade.
- Added Vault schema version 3 migration columns for monotonic lock metadata and updated `test/pin_rules_test.dart` for wall-clock tampering, legacy lock migration, monotonic countdown, and reboot behavior.
- Removed the Recovery Key clipboard Copy action. The PIN/recovery gate already holds `FLAG_SECURE`; the replacement-key screen also acquires `FLAG_SECURE` and displays the key without a copy action.
- Added Settings > Security > New Recovery Key. It requires a fresh Vault unlock, replaces the stored Recovery Key verifier (invalidating the old key), and allows a new key to be generated if the app was terminated while an earlier key was displayed.
- Changed PIN initialization failures to remain on an error state with a Retry button instead of presenting Enter PIN.
- No new Android permissions, network access, or analytics were added.
- Validation: manual source review and archive integrity checks only. Flutter/Dart analysis, Drift code generation, Kotlin/Gradle compilation, APK build, and device testing remain outstanding because the required build toolchains are unavailable in this environment.

## M1 — Cleanup and Stability Architecture
- Confirmed `engine_tile.dart` had no imports/references, then removed the stale file. The existing player settings UI remains the sole settings implementation.
- Removed all clip-export references from README, Part 3/4A notes, roadmap, Part 4B read-me, and the public-site text/JSON/feed/HTML assets. Kept the player’s `Reel 9:16` display mode unchanged.
- Added `lib/core/stability/` utilities: entry- and byte-bounded LRU cache, local engine-call guard and once-per-playback attempt tracker, isolate helpers, shared cache registry, and centralized playback tuning constants.
- Wired the bounded metadata cache to AutoEngine profile analysis and the bounded subtitle cache to subtitle loading. Subtitle files above 64 KiB are parsed with `compute`; library list normalization and smart-playlist result processing also use `compute`. A thumbnail-generation/display pipeline does not exist in the supplied project, so the bounded thumbnail cache is exposed and cleared on pressure but has no honest production call-site yet.
- Added Android `onTrimMemory`/`onLowMemory` forwarding through the existing `zeb/system` channel using the new Dart method name `memoryPressure`. Dart clears all registered bounded caches and forces the next playback tuning decision into the low-memory profile. The callback/API is available on Android 5 (API 21); no permission was added.
- Audited `PlayerScreen` and all engine implementations. Added idempotent engine disposal, cancellation of the media_kit error stream subscription and retune timer, guarded asynchronous engine creation/open, guarded engine operations, once-only fallback tracking, and cleanup of the native polling loop. Existing Media3, libVLC, media_kit/FFmpeg, mpv, zebff, and Android system engines remain in place.
- Added Flutter error handling and a guarded application zone with local-only diagnostics. Engine exceptions are caught and routed into the existing AutoEngine fallback chain; no remote logging or analytics were added.
- Extended power decisions for RAM, available memory, battery level, Battery Saver and thermal state. Hardware-first ordering remains in place where codec requirements permit it; software engines remain fallback choices. Centralized cache sizes, sync/stall thresholds and polling intervals in `playback_tuning_constants.dart`.
- Legacy AVI/FLV/MPEG/TS/3GP containers now enter the existing legacy preference chain (including TS extensions). Per-file AutoEngine learning preferences are capped at 128 tracked files with least-recently-used cleanup. The player’s repeated-position-stall watchdog marks a failing engine bad and tries each next engine at most once; a subsequently successful engine is remembered per file by the existing AutoEngine learning store. Native ZebFfPlayer/Android SystemPlayer retain their platform-default buffer controls because the supplied Dart/native interface exposes no safe runtime buffer setter; this is recorded for device testing rather than changing engine construction blindly.
- Added tests for bounded LRU behavior, guard/fallback attempt tracking, malformed subtitle/JSON parsing and power/frame-pacing decisions.
- No Vault/PIN/biometric/backup files were changed by M1. No playback engine, engine licensing/build decision, Android permission, network feature or analytics integration was added or removed.
- Validation: source-level manual review only. Flutter/Dart and Kotlin/Gradle compilers are unavailable here, so no compile, test run, APK build or device test was possible. Real audio-only underrun detection is limited by the current engine API: the supplied engines expose playback position/state but no common audio-underrun counter. The implemented watchdog detects repeated playback stalls; audio-only dropouts while video continues need device-level instrumentation/validation.

## M2 - Player, language and library fixes
- [x] Screen button: one tap enlarge / original (long-press = old options)
- [x] Language picker only until first choice; player/library text in 17 languages (ui_strings.dart)
- [x] Child lock: nothing shown; tap shows only a centre lock icon; tap icon unlocks
- [x] Library by folders (all storage volumes), permission asked only when not granted, tabs kept alive
- [x] Thumbnails (native `thumb` channel, max 3 at once, bounded cache), clean titles, length + size
- See docs/M2_NOTES.md. Not compiled/tested here (no toolchain).

## M3 - Privacy policy, authorship record, Vault wiring
- [x] Privacy Policy screen (en/ur/hi) in Settings
- [x] Authorship record (obfuscated + checksummed) on the Owner Info page; copyright line set
- [x] Vault: hidden long-press entry on brand, "Hide in Vault" on video long-press
- [x] 41 more UI texts in 17 languages; Dart obfuscation for release builds
- Not compiled/tested here. See docs/M2_NOTES.md (M3 section).

## M4 - Vault flow (gallery-locker style)
- [x] Long-press video > Hide in Vault; PIN created on first hide (PIN > Recovery Key > biometric offer)
- [x] Settings > Private Vault (PIN) lists hidden videos; Settings opens without PIN
- [x] Calculator disguise removed
- Not compiled/tested here.

## S1 — Subtitles: ON / OFF only (owner decision)
Scope is deliberately tiny. Subtitles do exactly this and nothing else:
- [x] ONE YouTube-style CC button in the player top bar: tap = Subtitles ON, tap again = OFF (HUD shows "Subtitles on/off"). The choice is remembered (`subs_on`).
- [x] OFF also hides the subtitle track that is already inside the video file (`setEmbeddedSubtitles(false)`, applied again after every engine switch).
- [x] A subtitle file already on the phone next to the video (movie.srt / .vtt / .ass / .ssa, same name) is found automatically and shown when ON. It only gets switched ON or OFF.
- [x] `activeSubtitleText()` in `subtitles.dart` + unit test: ON shows the line, OFF shows nothing.
- REMOVED on purpose: subtitle sheet (long-press and the "Subtitles" menu item), "Load subtitle file" picker, dual/second subtitle track, delay slider, colour picker.
- NOT added on purpose (owner said only ON/OFF): online subtitle search, translation (no API), moving subtitle position, pinch/finger resizing. Text size and dark background stay in Settings > Player as before.
- Only add more subtitle features if the owner asks.
- Validation: source review only. Flutter/Dart and Android build tools are not available here, so analyze, tests and APK build were not run.

## S2 — Battery-saver guide (task 8, owner decision)
Rule: the app must keep working when Battery saver is ON. Every feature, every screen, and later the MP3 / audio player and streaming too. Only the load gets lighter (smaller buffers, 30 fps); nothing is switched off.
- [x] Settings > Player > "Battery saver & background play" opens `battery_guide.dart`: status (saver on/off, app battery restriction), 3 buttons (battery settings, Autostart / App launch, App info) and step-by-step path for Xiaomi/Redmi/POCO, Huawei/Honor, Oppo/Realme/OnePlus, Vivo/iQOO, Samsung, Tecno/Infinix/itel and stock Android. Phone brand is detected automatically. Text: English, Urdu (RTL), Hindi.
- [x] Native `zeb/system`: `batteryInfo`, `openBatterySettings`, `openAutostart` (tries known Xiaomi/Huawei/Oppo/Vivo/Samsung/Transsion screens one by one), `openAppSettings`. No new permission: it only opens system screens (not REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, which Google Play restricts).
- [x] `PlaybackService` now holds a partial wake lock (max 6 h, released when the service stops) while background play is on, so Battery saver / Doze does not cut the sound.
- [x] Tests: `test/battery_guide_test.dart` (brand detection, text for every brand/language, tuning stays valid with saver ON).
- For the future MP3 / audio player: it MUST use the same `PlaybackService` (foreground notification + wake lock) and the same PowerTuner, must not disable any feature on Battery saver, and the same guide applies to it. Do not make a second, separate background mechanism.
- Honest limit: Xiaomi/Huawei/etc. battery managers are the phone maker's own switches. The app cannot turn them off silently; the guide shows the exact path and opens the screen. Needs checking on real phones.
- Validation: source review only. Flutter/Dart and Android build tools are not available here, so analyze, tests and APK build were not run.

## S3 — First-run pages (owner decision, same order idea as VLC)
Shown once, on the very first launch, in this order (every page has SKIP / NEXT):
1. Welcome to ZEB Player!  2. Language (96 languages; SKIP = phone language)  3. Permission level (none / media / all files)  4. "Allow access to manage all files" (always asked; OK opens the phone settings by itself)  5. "New external storage detected" YES / NO (asked when an SD card is inserted)  6. Theme (system / light / dark) -> Done -> Home.
- [x] `lib/features/onboarding/onboarding_flow.dart` (steps), `onboarding_text.dart` (en / ur / hi, other languages show English on these pages), `storage_choices.dart` (SD card answers).
- [x] Native `zeb/system`: `storageAccess`, `requestMedia`, `openAllFilesAccess`, `externalVolumes`. Manifest: `MANAGE_EXTERNAL_STORAGE` added (optional; the user may say no).
- [x] SD card: YES keeps its videos in the library, NO hides that card's videos from the library (checked in `library_screen.dart`). A card inserted later triggers the same YES / NO dialog once, on Home.
- [x] Privacy policy text updated for the new optional permission.
- [x] Tests: `test/onboarding_test.dart`.
- Only for new installs / cleared app data: anyone who already finished the old language page will not see these pages again.
- Google Play: `MANAGE_EXTERNAL_STORAGE` needs a declaration in Play Console and is often refused for video players. If Google refuses, remove that one permission line and the app still plays everything through MediaStore.
- Validation: source review only. Flutter/Dart and Android build tools are not available here, so analyze, tests and APK build were not run.


## M4 task 7 — Gesture Studio (user chooses what each gesture does)
Before: every gesture was only ON / OFF with a fixed job. Now:
- [x] New `lib/features/player/gesture_actions.dart`: 6 slots (swipe left/right, swipe up/down on the left half, swipe up/down on the right half, double-tap left / centre / right). Each slot gets one action chosen by the user.
- [x] Swipe actions: Off, Seek, Brightness, Volume, Playback speed. Double-tap actions: Off, Play/Pause, Back 10 s, Forward 10 s, Back 30 s, Forward 30 s, Mute/Unmute.
- [x] Settings > Player > Gesture Studio: one dropdown per slot + "Reset gestures". Pinch-to-zoom keeps its ON/OFF switch.
- [x] `player_screen.dart` reads the chosen actions (`GestureMap`) instead of the fixed on/off flags.
- [x] Old choices are kept: an old OFF (g_seek / g_bright / g_vol / g_dtap) becomes "Off" for that slot; defaults behave exactly as before.
- [x] Text in English, Urdu, Hindi (other languages show English). Tests: `test/gesture_actions_test.dart`.
- Stored in SharedPreferences (`ga_<slot>`), device only. The unused `GesturePresets` table is untouched (reserved for future named presets).
- Validation: source review only. Flutter/Dart not available here, so analyze, tests and APK build were not run.

## M4 task 6 — HW / SW decoding switch (simple button)
Owner asked for one easy Hardware / Software button. It was not in Settings before (engines are chosen automatically; there is no engine list on purpose).
- [x] Settings > Player > "Video decoding": three buttons **Auto | HW | SW** with a one-line explanation and "applies from the next video". Auto (default) = exactly the old behaviour.
- [x] New `lib/engines/decode_mode.dart` (`DecodeMode`, `DecodePref`, texts en / ur / hi). Stored as `decode_mode` in SharedPreferences, device only.
- [x] HW: Media3 first (zebff first when the audio is AC3 / DTS so the sound is kept), software-profile mpv last. FFmpeg engine runs with `hwdec=auto-safe`, libVLC with `HwAcc.full`.
- [x] SW: mpv first, then FFmpeg and libVLC forced to CPU (`hwdec=no`, `HwAcc.disabled`), Media3 / zebff last.
- [x] `ZebEngine.plan` applies the choice AFTER the learned per-file memory, so the owner's choice wins over what was remembered.
- [x] It is a preference, not a lock: no engine is removed (all three mandatory engines stay) and the player still falls back to the next engine if the preferred one fails. Live streams (RTSP / RTMP ...) go to libVLC first.
- Honest limit: Media3 (video_player) and zebff cannot be forced to software, so in SW mode they are simply tried last.
- Tests: `test/decode_mode_test.dart`.
- Validation: source review only. Flutter/Dart not available here, so analyze, tests and APK build were not run. `HwAcc` comes from flutter_vlc_player 7.x; if the build says it is unknown, tell Claude.

## M4 task 4 — Audio Studio: loud AND clean
Owner wanted: boost up to 400 %, separate limiter / bass boost / virtualizer, and sound that stays clear for quiet films / songs, in a noisy room, and on Bluetooth / hands-free.
- [x] Volume boost now 100..400 % (was 200). The gain is done INSIDE the filter chain and a peak limiter (`alimiter`) is always the last filter, so 400 % does not crack. mpv's own volume stays at 100 so nothing is amplified after the limiter. A warning shows above 200 %.
- [x] Separate controls: **Clear-loud limiter** (on by default), **Bass boost 0-100** (separate from the Bass profile), **Virtualizer 0-100**, **Smart level** (`dynaudnorm`: lifts quiet films / songs, tames loud parts), **Reduce hiss** (`afftdn`), new profile **Noisy room** (rumble cut + speech-band lift + strong compression).
- [x] One shared panel `lib/features/audio/audio_studio_panel.dart` used by Settings > Player AND the player's audio sheet (en / ur / hi text).
- [x] Same sound on speaker, earphones, Bluetooth and hands-free: everything is processed inside the app before the sound leaves it.
- [x] No new library or licence: only libavfilter filters already inside the LGPL libmpv/FFmpeg build (see docs/LICENSES.md). Code stays private.
- [x] Bug fix found on the way: "this engine worked before" memory could put Media3 before FFmpeg / mpv even when Audio Studio was on, so the effects were not heard. Effects engines now always come first when an effect is on. The HW / SW choice also keeps Audio Studio on FFmpeg / mpv.
- Old saved Audio Studio settings still load unchanged. Default (everything off) behaves exactly as before.
- NOT done, needs an owner decision: automatic volume that follows the noise in the room needs the MICROPHONE (RECORD_AUDIO permission + privacy-policy text). The "Noisy room" profile and Smart level help without any permission. Ask Claude if the mic version is wanted.
- Honest limits: loudness is limited by the phone speaker / earphones and Bluetooth chip; the limiter stops distortion but cannot make a tiny speaker physically louder. 400 % can hurt hearing on earphones. More filters = more CPU on weak phones.
- Tests: `test/audio_fx_clean_test.dart`. Validation: source review only. Flutter/Dart not available here, so analyze, tests and APK build were not run. Filter names were checked by hand against FFmpeg's documented options; if the device log says a filter option is unknown, tell Claude.

## Part 5 - Chromecast (Cast to TV) - first build
- [x] `lib/features/cast/` was an empty README; now: Cast button, TV list, connection status, Cast sheet with controls (see docs/PART5_CAST_NOTES.md).
- [x] Pure-Dart Cast v2 client (mDNS discovery, TLS session, Default Media Receiver), phone file server with Range, subtitles (.srt/.vtt -> WebVTT), auto-reconnect, manual IP, format warning before casting, en / ur / hi text.
- [x] Native `CastNative.kt` (multicast lock + permission dialog), hooked into MainActivity; manifest gets ACCESS_LOCAL_NETWORK (optional, newer Android).
- [x] `player_screen.dart`: Cast button in the top bar; big play button controls the TV while casting; phone continues from the TV position afterwards.
- [x] Tests: `test/cast_test.dart` (protocol, DNS parsing, Range, subtitles, server allow-list).
- NOT yet: DLNA / UPnP casting for TVs and boxes without Chromecast, cast from the Library list or from streams screen, mini remote outside the player, audio (MP3) casting UI.
- Validation: source review only. Flutter/Dart and a real TV were not available here.

## MERGE (30 Nov 2026) - M4 + Part 5 (Cast) in one project
- [x] ZEB-Player-M4-gesture-decoding-audio.zip (321 files) + zeb_player_part5_cast.zip (19 files) merged. Part 5 files were a delta on M4 (checked by diff), so nothing was lost.
- Part 5 changed these shared files (already merged): player_screen.dart, MainActivity.kt, AndroidManifest.xml, PROGRESS.md, docs/PERMISSIONS.md, docs/ROADMAP.md, lib/features/cast/README.md.

## SMART FEATURES (4 features, files written by ChatGPT from docs/SMART_FEATURES_PROMPTS.md, reviewed + wired by Claude)
Sleep-Smart Playback, Noise-Adaptive Audio, Replay-Loop Learning, Mood-Sync Edge Glow. All OFF by default, on-device only, nothing recorded.
- [x] P1 smart_settings.dart - OK, 1 fix (clamp().toInt())
- [x] P1 smart_text.dart - FIXED (was not valid Dart); flat en/ur/hi keys, SmartText.of()
- [x] P1 smart_permission_gate.dart - FIXED (text keys, no surfaceContainerHighest, scrollable)
- [ ] P2 SmartSensorsNative.kt + smart_sensors.dart
- [ ] P3 SmartCameraNative.kt + docs/SMART_ANDROID_NOTES.md
- [ ] P4 sleep_detector.dart + test + awake_position_store.dart
- [ ] P5 sleep_smart_controller.dart + sleep_smart_ui.dart
- [ ] P6 noise_adaptive_controller.dart + panel + test
- [ ] P7 replay_tracker.dart + test + replay_store.dart
- [ ] P8 replay_scenes_screen.dart + replay_markers.dart
- [ ] P9 EdgeColorNative.kt + edge_color_sampler.dart
- [ ] P10 edge_glow_overlay.dart + shaders/edge_glow.frag + docs
- [ ] P11 smart_settings_page.dart + privacy text
- [ ] Claude wiring (after files arrive): player_screen.dart hooks, MainActivity.kt (SmartSensorsNative, thumb timeMs), AndroidManifest (CAMERA, RECORD_AUDIO), pubspec (shader asset), Gradle (ML Kit), PERMISSIONS.md, privacy_policy.dart, settings_screen.dart link, tests.

## Merged build (2026-11-30): M5 + P5 + Auto Rotate + Multilingual Offline Subtitles + Noise/Quality filter
- Merged: P5 Video Library/Playback, App Auto Rotate, Multilingual smart offline subtitles (WAV extractor + sherpa-onnx Whisper tiny), subtitle noise reduction + heuristic quality filter.
- Not merged on purpose: Auto-Subtitle-Audio (PCM bridge) and Sherpa (Whisper files in assets) patches - older, replaced by the WAV-extractor line.
- Fixes: native subtitle extraction always replies (cancel no longer hangs Dart); progress dialog cannot pop the player route; sherpa_onnx constraint ^1.13.6; removed unused enableSegmentTimestamps.
- Still open: Owner copyright line (kOwnerCopyrightLine), Vault backup folder-picker/password UI, VaultKeyMissingException restore flow.
- NOT verified: flutter analyze, tests, Kotlin compile, APK build, device tests (no toolchain where this was merged).


## FINAL MERGE (30 Nov 2026) - everything received so far in one project
- Base: ZEB-Player-COMPLETE-Merged-All-Patches (M5 + P5 library + Auto Rotate + multilingual offline subtitles + noise/quality filter + Cast + M4 Gesture/Decoding/Audio). All 14 patch ZIPs were compared file-by-file; every one is already contained or superseded (older versions of auto_subtitle_generator, MainActivity, player_screen, pubspec were NOT used on purpose). Release build uses --obfuscate with symbols uploaded.
- Fixed in this pass: `lib/features/library/video_library_hub.dart` line 210 had `,` instead of `;` after a `return` (Dart syntax error that would have failed the build).
- Static checks done here: all 133 Dart files parse without syntax errors; all local imports resolve (except the 3 Drift `.g.dart` files, which CI generates with build_runner); Kotlin/Java brackets balanced; all XML, JSON and YAML files are well-formed.
- `Pasted_text.txt` (VideoEnhancePanel with isSupported/onApply) is an OLDER API of lib/features/enhance/video_enhance_panel.dart (supported/onSave) that player_screen already uses. Not applied, to avoid breaking the wiring.
- STILL NOT DONE (needs files or owner decision): Smart Features P2-P11 (sensors/camera/noise/replay/edge-glow; ChatGPT prompts only, no code received; needs CAMERA + RECORD_AUDIO which conflict with the strict permissions spec -> owner must decide), online subtitle search / delay / colour / position (removed by owner decision S1), vault backup password UI polish, DLNA cast.
- STILL NOT VERIFIED: flutter analyze, tests, Kotlin compile, APK build, device tests. First GitHub Actions run is the real test; send the red error text to continue.

## v6 (30 Nov 2026)
- v5 libVLC component screen/catalog removed (owner does not want per-library jobs shown). Added only an English "About ZEB Player" section to the Privacy Policy. GPL stays forbidden; libVLC GPL check still open (see docs/LICENSES.md). Not built/tested here.

## v7 FINAL local-video pass (30 Nov 2026)
- Statistics screen (lib/features/library/stats_screen.dart; chart icon in the Library search row): watch time per day / 7 / 30 days, videos played / finished, bookmarks, favorites. Data = daily_stats, resume, bookmarks, favorites tables.
- Subtitle settings sheet in the player menu (delay per video, colour, position). The CC / subtitles ON-OFF buttons are unchanged. Saved in shared_preferences.
- Urdu + Hindi for the player menu, Video Collections screen, Statistics and the subtitle sheet (lib/features/player/player_text.dart). Still English only: inner Audio Studio / Advanced Video / Media info sheets.
- Found already built (older notes were stale): Playlists / Bookmarks / Favorites / Continue / Watched / History screens (video_library_hub.dart), Vault backup password dialog, folder picker, recovery phrase and VaultKeyMissingException recovery (vault_media_screen.dart, vault_access.dart).
- NOT verified: flutter analyze, tests, APK build, device tests (no toolchain here).

## v8 Smart features, first two (1 Dec 2026)
- Added in Settings > Advanced > "Smart Features" (each with its own ON/OFF switch, both OFF by default):
  1. Replay-Loop Learning (no permission). Detects scenes you rewind to repeatedly (works from play position, so it is the same on Media3, libVLC, FFmpeg/media_kit and the others). "My Replayed Scenes" list with thumbnails, rename, delete, open at the scene.
  2. Sleep-Smart Playback (touch + phone-still, no permission). Optional microphone signal: the permission explanation screen and system dialog appear only when that option is switched ON; if denied, the rest keeps working. Always asks "Are you awake?" (30 s, volume fades) before pausing; offers to resume from the last awake position.
- NOT added yet (still to do): Noise-Adaptive Audio (needs an engine with audio filters, Media3 cannot) and Mood-Sync Edge Glow (PixelCopy, Android 8+ only). Camera eye detection is not wired (needs the ML Kit Gradle library).
- Bugs fixed in the received P2-P11 files: awake_position_store missing dart:async; sleep controller used three acquire() calls that replaced each other (now one call); SleepPhase.paused never returned to idle; the awake position was overwritten by the sleeping position at pause time; volume was restored before the pause (sound jump); notifyListeners after dispose; replay lead-in added twice (start 28 s instead of 29 s); sensitivity test timing; mic permission revoked in phone Settings now falls back to motion + touch; native sensors are stopped from onStop (an onPause stop silently killed the sensors when a permission dialog appeared).
- Wiring: MainActivity (SmartSensorsNative, permission code 7421, onStop, thumbnail at timeMs), AndroidManifest RECORD_AUDIO, privacy policy and PERMISSIONS.md text, player_screen hooks (_smartOnTick, touch Listener, overlay).
- NOT verified: flutter analyze, tests, Kotlin compile, APK build, device tests (no Flutter/Kotlin toolchain here). Only Dart syntax was parsed. First GitHub Actions run is the real test.


## v9 Smart features, last two (1 Dec 2026) - only the changed files are in this ZIP
- Settings > Advanced > Smart Features now has all 4 switches (all OFF by default):
  3. Noise-Adaptive Audio: mic permission asked only when switched ON (not in Manual level mode). Works with every video: while it is ON the Auto engine chooses the sound-effects engine (same way as Audio Studio), so Media3-only playback is not a limit any more. The boost is temporary and never saved over the Audio Studio settings. If both effect engines fail, normal engines are used again.
  4. Mood-Sync Edge Glow: Android 10 (API 29) or newer ONLY. On older phones the switch shows "Not supported" and nothing runs. No permission. Shows in the empty space around the picture (not on a picture that fills the whole screen).
- Fixes in the received P6/P9/P10 files: EdgeColorNative no longer blocks the main thread (async answer via callback; EdgePart interface changed); logical pixels converted to window pixels (devicePixelRatio); API 29 gate on both Dart and Kotlin side; shader returns premultiplied colour; noise controller: notifyListeners after dispose, microphone restarts after the app comes back from background; glow colours are frozen while the player controls cover the picture; glow can be turned off in Battery Saver.
- Wiring: player_screen (_planFx, noise controller, glow layer), advanced_video_screen (2 new tiles), MainActivity (EdgeColorNative), SmartSensorsNative (async captureEdges), pubspec.yaml (shader), PERMISSIONS.md, privacy_policy.dart, test noise_adaptive_controller_test.dart.
- NOT verified: flutter analyze, tests, Kotlin compile, APK build, device tests (no toolchain here). Only bracket balance checked. First GitHub Actions run is the real test.


## Session 2026-12-01 (player calm-down + backbone + fixed Owner Info)
- [x] Audio Studio hidden from the player (menu + bottom bar + Settings). Settings has one "Auto Loud" switch (default ON).
- [x] Auto Loud (lib/engines/auto_loud.dart): when phone volume > 80% the gain rises smoothly to 200% behind the limiter. Never switches engine; only applied on engines that already have audio filters (libmpv). Media3 videos get no extra boost (next step if wanted: native LoudnessEnhancer, needs a device test).
- [x] Player three-dot menu: hidden Audio Studio, Advanced Video, A-B repeat, Media info (code kept, saved settings still apply).
- [x] CrashBreaker (core/stability/crash_breaker.dart): detects an app death while a video was opening (engine moved back for that file at once) or playing (2 strikes in a row). Clean close clears strikes.
- [x] Faster silent freeze recovery: nudge at 2.5 s and 5 s, reopen at the same place at 8 s (was 5 s / 15 s). UNMEASURED on real phones - test on weak devices.
- [x] ZebLog (core/stability/zeb_log.dart): offline health log, shown only in Owner Info.
- [x] Owner Info is fixed + read-only (see lib/features/owner_info/README.md). The password door was removed on 1 Dec 2026: seven taps open it.
- Not verified: no Flutter/Dart SDK was available - analyzer, unit tests and APK build still need to run in GitHub Actions.

## 1 Dec 2026 - heavy extra engine removed, offline subtitles in 3 languages (model inside the app)
- [x] The extra engine is removed everywhere (code, native module, CI steps, notices, tests). Live streams: libVLC first.
- [x] Google ML Kit translation and all runtime model downloads removed (lighter app, no Google pack).
- [x] Subtitles: only English, Urdu (Pakistani), Hindi. CC shows the 3 choices; one tap starts subtitles.
- [x] Speech model is bundled at build time (tool/fetch_speech_model.sh is now called in BOTH jobs of android-build.yml, SHA-256 checked, build stops if missing).
- [x] Model copy to private storage is native and streamed (low-RAM safe); see docs/OFFLINE_SUBTITLES_3_LANGUAGES_NOTES.md.
- [ ] Not compiled here (no Flutter/Kotlin toolchain in this environment): run the GitHub build once and send the log if anything stops.

## 1 Dec 2026 - folders, settings, Owner Info
- [x] Library folders are now colourful folder cards in a grid (one picture from inside the folder, name, video count). Videos inside a folder show a big picture with the length and the quality badge; a picture that fails is retried twice.
- [x] Settings is a clean list of groups (Player, Subtitles, Playback, Advanced, Appearance, Language, Security, About). Nothing is open on the main page. All languages are inside Language (with search). Every option reads the same preference the player uses (checked in the code; not run on a phone).
- [x] Owner Info: no password any more. Seven taps on the ZEB brand open it. The record and copyright line are sealed (SHA-256) and locked by test/owner_info_lock_test.dart.
- [ ] Not compiled here (no Flutter toolchain): run the GitHub build once and send the log if anything stops.

## Premium / Loud / Eye Comfort / Rotation (latest)
- [x] Subtitle features removed (DELETE_LIST applied), 2 build errors fixed (missing imports)
- [x] Rotation rules, Eye Comfort shades, Auto Loud for native engines + music, premium motion. See docs/PREMIUM_LOUD_COMFORT_NOTES.md
- NOT yet checked on a real phone: loudness feel on your devices, DynamicsProcessing on very cheap phones.
