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
