# ZEB Share — fast phone-to-phone transfer

Send videos, music and photos to another phone without internet, without any server and without
any API key. Works with **Wi-Fi Direct** (fastest, no router), a **hotspot**, or the **same Wi-Fi**.

## How it works (one minute)
1. Receiver opens *ZEB Share → Receive* and sees a 6-digit **PIN** (new every time).
2. Sender picks files, sees the receiver under *Phones nearby* (UDP broadcast) or taps
   *Fast direct link* (Wi-Fi Direct), enters the PIN.
3. Receiver taps *Accept*. Files are written straight into the gallery
   (`Movies/Music/Pictures/Download` → `ZEB Share`), no second copy.

## Speed design
* 4 parallel TCP streams (up to 8), 1 MiB chunks, `TCP_NODELAY`, no per-chunk round trip.
* Every stream reads the next chunk from disk while the previous one is on the wire.
* `content://` videos are read in place through `/proc/self/fd/N` — no copy, no extra space.
* Receiver writes in place (MediaStore on Android 10+), file size is reserved up front.
* Wi-Fi high-performance lock + wake lock + foreground service while a transfer runs.
* The real limit is the Wi-Fi link. Wi-Fi Direct / 5 GHz hotspot is normally the fastest.

## Reliability design
* Every chunk carries a CRC-32; a damaged chunk is re-sent automatically.
* The receiver keeps a bitmap of what it has. After a broken connection the sender asks for it and
  re-sends only the missing chunks (automatic, up to 6 retries while progress is made).
* Resume after the app was closed works for the folder sink (`FileShareSink`); on the MediaStore
  sink a retry inside one session always works, a half file is removed if the session ends.
* File names from the other phone are sanitised (`../x` → `x`), same names become `name (1).ext`.
* Receiver asks free space first and refuses early when it is not enough.

## Security
* PIN-based mutual authentication (HMAC-SHA256 over fresh nonces; the PIN never travels).
* 5 wrong PINs from one address → locked for 60 seconds. One transfer at a time.
* Receiver must tap *Accept* for every offer.
* **Not encrypted on a shared Wi-Fi.** Wi-Fi Direct and hotspots are WPA2-encrypted by Android.
  For private files use the direct link. (Planned: TLS / ChaCha20-Poly1305 in native code.)

## Files
| Path | Role |
|---|---|
| `lib/features/share/zsp_protocol.dart` | wire format, CRC-32, auth, name sanitiser |
| `lib/features/share/share_sender.dart` / `share_receiver.dart` | the two engines (pure Dart) |
| `lib/features/share/share_io.dart` | disk source/sink, resume |
| `lib/features/share/share_discovery.dart` | UDP discovery |
| `lib/features/share/share_native.dart` | bridge to Android + MediaStore sink |
| `lib/features/share/share_controller.dart`, `share_screen.dart`, `share_text.dart` | UI (EN/UR/HI) |
| `android_overrides/.../ShareNative.kt` | Wi-Fi Direct, file access, locks, foreground service |
| `test/share/*` | 34 tests (real TCP on loopback, fault injection) |
| `.github/workflows/share-check.yml` | analyzer + tests on every push |

## What the automatic tests prove — and what they cannot
Proven by tests (real sockets): byte-exact transfers incl. empty / chunk-boundary sizes, 300 small
files, wrong PIN / lock-out / decline / busy, hostile client bytes, corrupted chunk, dying data
streams, whole connection dying, resume, pause, cancel, vanished file, same-name collisions.

**Not provable on a computer:** real Wi-Fi speed, Wi-Fi Direct on your phone models, MediaStore on
every Android version, OEM battery killers. Test on real phones with the checklist below.

## Real-phone checklist (do each once; ≈15 minutes)
1. Same Wi-Fi: send 1 video (≥1 GB) A→B. Compare the file (size + play it).
2. Wi-Fi Direct: B opens *Receive → Fast direct link*, A taps *Fast direct link*, picks B, accepts the
   system invitation on B, enters PIN. Note MB/s shown.
3. Turn the screen off on both during a 2 GB transfer — it must finish.
4. Switch Wi-Fi off for 5 s mid-transfer — it must reconnect and finish.
5. Send 200 small photos. Send a file with an Urdu/Hindi name.
6. Test on Android 5–6, 10, 13/14 and 15/16 if you have them.
