# ZEB Firewall

## What is inside
| Part | Language | File | Job |
|------|----------|------|-----|
| Address rules | Rust | `native/zebfw/rust/src/lib.rs` | May this web address be opened? (scheme, `name@host` tricks, localhost, cloud-metadata, home-network, disguised IPs, dangerous ports) |
| Phone probe + file scanner | C | `android_overrides/app/src/main/cpp/zebfw/zebfw.c` | Reads Android version, CPU cores, RAM, battery, ABI -> "phone class" (low / mid / high); recognises programs and scripts by their first bytes |
| Brain | Dart | `lib/core/security/zeb_firewall.dart` | Three kinds of checking, the guard under every Dart web client |
| Twins | Dart | `zeb_firewall_rules.dart` | Same rules in Dart. Used if a native library is missing, and as the reference for the self-test |
| Loader | Dart | `zeb_firewall_native.dart` | Loads the two libraries safely (each one optional) |

## The three kinds of checking
1. **Light watch** - tiny, always on while the app is open (every 15-30 min by phone class).
2. **Deep scan** - once every 24 h, with or without internet. Full self-test + first bytes of files in the
   app's cache/temp folder. Report only: nothing is moved or deleted. Skipped when battery <= 15 %.
3. **Net check** - when the app opens web connections: stronger check at that moment, at most once per 5-20 min.

Every check also compares the native engine with the Dart reference. If they ever disagree, the app silently
switches to the Dart rules, so a wrong library can never break playback.

## Adapting to every phone
The C probe reads the phone (Android 5 to 15+, 32/64-bit, RAM, cores) and sets the phone class. A small phone
gets small steps (fewer files, longer gaps), a strong phone gets more. If the probe or a library is missing,
sensible middle values are used.

## Honest limits
* It sees web connections made through `dart:io` (casting, link checks, playlists). The video decoders
  (libVLC, mpv, ExoPlayer) open their own sockets; those links are checked by `StreamSecurity` first.
* It is not a VPN-style network firewall, and it is not an antivirus.
* A **hardware firewall** is a physical device (router / network box). No app code can be one. Keep the
  firewall of your home router switched on; that is the hardware layer.
* The Rust library is built and tested by GitHub (`ZEB FIREWALL build`), not on the phone.
