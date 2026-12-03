# ZEB Firewall (V6)

## What changed in V6 (rule: never hurt the user, block only what is really dangerous)
**Fewer false blocks (these used to break normal playback):**
* Spaces inside a path or query (`.../my video.mp4`) are allowed. Control characters, and spaces or backslashes in the host part, are still refused.
* Normal logins (`rtsp://admin:pass@camera`, IPTV panels) pass. Only fake-host shapes (`good.com@evil.com`, `good.com:443@evil.com`, `a@b@evil.com`) are refused, and the real host after the last `@` is always checked in full.
* Links up to 8192 characters (long signed CDN tokens) instead of 2048.
* More real media schemes: `rtmpe`, `rtmpt`, `rtmpte`, `mmsh`, `mmst`, `rtsph`, `rtspt`, `rtspu`.
* Deep scan no longer lists a zip or an html page in the cache as a finding (normal for subtitles / cached pages). It reports program code (ELF, DEX, scripts, Windows/Apple programs) and `.apk` files.

**Stronger checks (nothing a media link ever needs):**
* An IPv4 address hidden inside IPv6 (NAT64 `64:ff9b::`, 6to4 `2002::`, `::a.b.c.d`) is judged as the IPv4 address it really is, so `[64:ff9b::7f00:1]` is localhost.
* Wildcard-DNS names that point at an address written inside them (`127.0.0.1.nip.io`, `10-0-0-5.sslip.io`, also `xip.io`) are judged by that address. Loopback aliases (`localtest.me`, `lvh.me`, `vcap.me`, `ip6-localhost`) are blocked.
* Host names with characters a real name never has (`%2e`, `*`, `:`) are refused (new code 14).
* Site-local IPv6 `fec0::/10` counts as home network.
* Database / remote-desktop / container ports are refused: 873, 1433, 1521, 2049, 2375, 2376, 3306, 5432, 5900, 6379, 9200, 11211, 27017.

**Safe upgrade:** the Rust library ABI is now 2. An old (V1) `libzebfw_rust.so` is refused at load time and the identical Dart rules are used, so the app behaves the same until the library is rebuilt by the GitHub workflow.

Both engines (Rust and Dart) were cross-checked on 73 sample addresses: identical answers.


## What is inside
| Part | Language | File | Job |
|------|----------|------|-----|
| Address rules | Rust | `native/zebfw/rust/src/lib.rs` | May this web address be opened? (scheme, fake `name@host`, localhost, cloud-metadata, home-network, disguised / hidden IPs, dangerous ports) |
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
