# M2 - Player, language and library fixes (5 issues)

1. **Screen size, one tap.** The screen button in the player now toggles: first tap enlarges the picture to
   fill the whole screen, second tap returns it to its original shape. No options sheet. (Long-press on the
   button still opens the old list: Fit / Fill / 16:9 / Stretch / Reel / TV.)
2. **Language asked only once.** The first-launch language picker is shown only until a language (or
   "System default") has been chosen. After that the app opens straight to Home. Language can be changed
   in Settings. The picker keeps all 96 languages; the player/library text (`lib/core/l10n/ui_strings.dart`)
   is translated into 17 main languages (ur, hi, ar, fa, bn, pa, es, fr, de, pt, ru, tr, id, zh, ja, ko, it);
   the rest show English until an entry is added.
3. **Child lock.** When locked nothing is shown (no "Locked - hold to unlock" text, no icon at the top).
   One tap on the screen shows only a lock icon in the middle for 3 seconds; tapping that icon unlocks.
4. **Folders + storage permission.** The Library lists folders (phone storage, SD card, USB - every volume
   MediaStore knows) with the number of videos; tapping a folder shows its videos. Android asks for access only
   when it is not granted yet; the Library is kept alive while switching tabs, so it is not reloaded.
   Search box searches all folders.
5. **Thumbnails.** Every video row shows a wide 16:9 picture taken from inside the video (system thumbnail,
   or a frame at 10 s), its length in the corner, the clean title (no ".mkv.mp4", underscores as spaces) and
   the size. Pictures are made at most 3 at a time and kept in the bounded thumbnail cache (cleared on low memory).

Files: `lib/core/l10n/ui_strings.dart`, `lib/features/library/{library_screen,video_thumb}.dart`,
`lib/features/player/player_screen.dart`, `lib/features/splash/splash_screen.dart`,
`lib/features/home/home_screen.dart`, `lib/engines/player_engine.dart` (Video model),
`android_overrides/.../MainActivity.kt` (`videos()` extra columns, `thumb` method),
`lib/core/stability/stability_runtime.dart` (thumbnail cache weight), `test/ui_strings_test.dart`.

Not verified here: Flutter/Dart and Android toolchains were not available, so no analyze, test run or
APK build was done - only a manual source review. The GitHub Actions build is the first real compile.
Texts still English only: the inner contents of the Subtitles / Audio Studio / Media info sheets and the
long-press screen-options sheet.

---

# M3 - Privacy Policy, authorship record, Vault wiring, translations

1. **Privacy Policy** (Settings > Privacy Policy): full policy written in English, Urdu and Hindi
   (`lib/core/legal/privacy_policy.dart`); other languages show English. Keep it true to app behaviour.
2. **Authorship record** (7 taps on "ZEB Player" > Vault PIN > Owner Info page): a fixed English card with
   app, package, owner name, father's name, address, masked CNIC, creation date, channel and a rights notice.
   The data is NOT readable in source: `lib/features/owner_info/authorship_record.dart` holds an XOR-scrambled,
   shuffled, checksummed blob (tampering shows "could not be verified"). Regenerate with
   `python3 tool/make_authorship.py record.json` (keep record.json out of the repo).
   Release builds are also Dart-obfuscated (`--obfuscate --split-debug-info`) and R8-minified; the
   `ZEB-Player-symbols` artifact is needed to read crash traces - keep it private.
3. **Private Vault wiring.** There is no visible Vault button. Long-press the "ZEB Player" title: Vault PIN, then the
   Private Vault. Long-press any video in the Library > "Hide in Vault" (PIN first, encrypted move,
   Android may ask to confirm deleting the original). Wrong PINs only cause a timed lock (5/15/30/60 min);
   nothing is ever wiped.
4. **Translations**: Settings, Player settings, App Lock, Vault titles/menus, Privacy tile, hide/unlock messages
   are translated in 17 languages (`lib/core/l10n/ui_strings.dart`); other languages show English.
   PIN screens / Owner Info form texts keep their existing en/ur/hi translations.

---

# M4 - Vault flow like a normal gallery locker (calculator disguise removed)

1. Long-press any video in the Library > "Hide in Vault". The first time there is no PIN yet, so the app shows
   Create PIN > Confirm PIN > Recovery Key > (phones with fingerprint/face) biometric offer. PIN always comes first.
2. The video is encrypted (AES-256-GCM) and moved into the app's private storage; the original is removed, so it
   disappears from the Library, the gallery and the file manager (Android may ask once to confirm deleting the original).
3. To see hidden videos: Settings > Private Vault > PIN (or biometric). Restore, backup, recovery phrase and key
   recovery are in that screen (unchanged).
4. Settings now opens without a PIN. Things that are private ask for the PIN when used: Private Vault, Change PIN,
   New Recovery Key, App Lock, Biometric unlock. The old hidden "long-press the title" entry was removed.
5. Calculator disguise was removed (not needed).
