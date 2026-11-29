# M1 — Cleanup and Stability Notes

## Scope and preserved components

M1 is a cleanup/stability pass over the supplied PV2–PV13 project plus the attached PV13 change archive. It does not modify Vault, PIN, biometric, recovery-key, or encrypted-backup implementation files. It does not remove or replace Media3, libVLC, media_kit/FFmpeg, mpv, zebff, GStreamer, or Android system playback. No engine licensing/build choice was changed.

The stale `lib/features/settings/engine_tile.dart` was checked for imports/references (none found) and deleted. The player’s `Reel 9:16` aspect-ratio display mode remains intact. Clip-export references were removed from the requested docs/read-me/public-site assets and other public-site HTML pages where the same cancelled feature was still advertised.

## Stability utilities

- `lib/core/stability/lru_cache.dart`: insertion-ordered LRU with a strict entry cap.
- `lib/core/stability/stability_runtime.dart`: bounded cache registry and memory-pressure handler.
- `lib/core/stability/engine_guard.dart`: local-only engine exception guard and once-per-attempt engine tracker.
- `lib/core/stability/isolate_work.dart`: isolate helpers for JSON and subtitle parsing.
- `lib/core/stability/playback_tuning_constants.dart`: central tuning values and documented legacy-media thresholds.

### Cache call-sites

- Metadata: `AutoEngine.analyze` stores/reuses `VideoProfile` entries in `StabilityCaches.metadata` (64 entries, 512 KiB estimated weight).
- Subtitles: `PlayerScreen._parseSubtitleCached` stores parsed subtitle lists in `StabilityCaches.subtitles` (12 entries, 4 MiB estimated weight); files over 64 KiB use `compute`.
- Thumbnails: `StabilityCaches.thumbnails` is bounded (48 entries, 8 MiB weight ceiling) and cleared under pressure, but the supplied project has no thumbnail generation/rendering call-site (only a nullable database path column). I did not invent a thumbnail pipeline or claim it is actively used.

Library video-map normalization and smart-playlist key-list processing are moved to `compute` for large results. Malformed subtitle input returns an empty list; malformed off-thread JSON returns null.

## Memory pressure

`MainActivity.onTrimMemory` and `onLowMemory` send `memoryPressure` over the existing `zeb/system` channel. Dart clears registered bounded caches and applies the low-memory tuning profile. These Android callbacks are available from API 14 onward and are safe for the project’s minSdk 21. No permission was added. The existing `deviceState` method and other system-channel method names remain unchanged.

## Engine disposal and fault isolation review

- Media3: controller disposal is idempotent; late initialization checks the disposed flag before starting playback.
- libVLC: stop is guarded and controller disposal is idempotent.
- media_kit/FFmpeg and mpv: retune timer is cancelled, the `p.stream.error` subscription is cancelled, and Player disposal is idempotent; asynchronous setup checks disposal before opening media.
- Native zebff/system/GStreamer: close stops the polling loop, invokes native dispose once, and a late create result is immediately disposed if closure already began.
- Player screen: all three timers are cancelled, remote handler is detached, current engine is detached and disposed once, engine calls are guarded, and fallback attempts are tracked so an engine is not retried in the same playback attempt.
- Main app: Flutter framework errors and uncaught asynchronous Dart-zone errors are reported locally with `debugPrint`; no remote logging is used.

The guard handles Dart/plugin exceptions. It cannot recover from a native process crash such as SIGSEGV inside a decoder shared library; that requires testing and/or process isolation outside this app architecture.

## Legacy CAM/TS/AVI tuning

Legacy extensions include AVI, FLV, MPG, MPEG, VOB, 3GP, TS, M2TS and MTS. They use the existing AutoEngine chain. The existing mpv path keeps regenerated timestamps, audio-clock sync and frame dropping; libVLC retains its file cache and relaxed clock settings. PowerTuner now also chooses lower frame pacing under severe thermal or battery-saver/low-battery pressure and reduces cache/readahead for low-RAM or memory-pressure states. Hardware decoding remains preferred when compatible; software engines remain fallback choices.

The position-stall watchdog detects repeated playback stalls and advances to the next suitable engine, marking the failed engine bad. A successful next engine is remembered for the file through the existing AutoEngine learning store. The current common engine interface does not expose a reliable audio-only underrun counter, so an audio dropout while video position continues cannot be distinguished from a sound-track-specific issue in code alone. This limitation is explicit rather than inventing a false audio telemetry signal. The native `ZebFfPlayer` Media3 path and Android `SystemPlayer` retain their platform-default load-control buffers; the Dart-facing interface has no safe runtime buffer setter for those implementations, so I did not alter their playback construction or guess unverified values. Their behavior needs device validation.

## Tests added

- `test/stability_lru_test.dart`
- `test/engine_guard_test.dart`
- `test/stability_parsing_test.dart`
- Updated `test/power_tuner_test.dart`

These were authored but not executed because Flutter/Dart are unavailable in this environment.

## Manual review and real-device requirements

Manually reviewed changed Dart imports, declarations, delimiters, channel names, method names, engine disposal paths, JSON/XML syntax and the modified public-site feature assets. Confirmed that `zeb/system` retains its existing `deviceState` handler and adds only the Dart-side `memoryPressure` callback name. No new permission or network/analytics path was added.

Not confirmed without a real Android build/device: Kotlin compile against the project’s generated Flutter/Android toolchain; Flutter analyzer/test results; behavior of decoder options across all bundled media_kit/libVLC versions; real low-memory callback timing; thermal/battery behavior; A/V sync on CAM/TS/AVI/FLV/MPEG/3GP samples; actual audible underrun detection; engine fallback timing; and leak behavior under repeated engine switching/backgrounding. No tuning value should be considered validated until device tests are run.
