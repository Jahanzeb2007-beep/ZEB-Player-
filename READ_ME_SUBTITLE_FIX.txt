ZEB Player - subtitle fix v2: subtitles are recognized IN THE BACKGROUND, before CC is tapped

What changed for the user
  * As soon as a film plays, the app starts listening to the sound by itself (offline, no internet).
  * It finds the language of the film from the sound (Punjabi is used at once when the file name says so).
  * Recognition runs from the playhead up to about a minute ahead, and follows the playhead after a seek.
  * When the user taps English / Urdu / Hindi, the lines that are already recognized appear in the same
    moment. Nothing has to start from zero any more.
      - Hindi and Urdu are written from the first recognition pass by a local letter conversion
        (Punjabi -> Hindi / Urdu script, Hindi -> Urdu script), so they cost no extra work.
      - English uses a second "translate" pass. It also runs in the background on phones with
        5 GB RAM or more; on smaller phones it starts when English is tapped (first line in ~2 s).

v2.2 - NAME + SOUND decision (lib/features/player/language_confirm.dart, the main file)
  1. The name says "Punjabi"  -> 70 % Punjabi.
  2. The first seconds of the real sound are listened to (up to 3 short pieces, started at the playhead):
       sound agrees with the name        -> 100 %  (Punjabi / Hindi / Urdu count as agreeing, the small model mixes them up)
       sound disagrees                   -> listen again; two pieces that agree with each other beat the name
       no name at all                    -> sound alone: 1 piece = 85 %, 2 agreeing pieces = 100 %
  3. Only then are the lines for the tapped language (English / Urdu / Hindi) written.
  All of this runs in the background from the moment the film plays, before CC is tapped.

v2.1 - the 9 language files (lib/features/player/languages/)
  language_profile.dart + lang_01 ... lang_09: English | Hindi | Chinese | Korean | Spanish | Japanese |
  Tamil+Telugu | French+Turkish+Arabic+Portuguese | Urdu+Punjabi.
  If the FILE NAME (or the folder name) names one of these languages, the engine starts in that language
  at once - no detection step - and, on phones with 3 GB RAM or more, the English pass is prepared too.
  "Hindi dubbed" / "dubbed in Hindi" counts as Hindi. Two languages named (dual audio) = detected from the sound.
  "English Sub", "ESub", "Hindi Subs" are ignored (they name subtitles, not the sound).
  To add a language or a keyword: edit its lang_0X file, nothing else.

Copy these files into the repo at the SAME paths (replace the old ones), then build with GitHub Actions:
  lib/features/player/languages/  (NEW folder, 10 files)
  lib/features/player/language_confirm.dart          (NEW  - name + sound language decision)
  lib/features/player/subtitle_prefetch.dart         (NEW  - background recognition engine)
  lib/features/player/auto_subtitle_generator.dart   (changed: shared speech worker; old LiveSubtitles moved into subtitle_prefetch.dart)
  lib/features/player/subtitle_script.dart           (changed: Hindi -> Urdu script added)
  lib/features/player/player_screen.dart             (changed: starts the background recognizer with the film)
  android_overrides/app/src/main/kotlin/com/zeb/player/AutoSubtitleWavExtractor.kt  (same as before: surround downmix)

Notes
  * Background work pauses when the phone is in battery-saver mode (a tapped language still works).
  * To switch off the background English pass: SubtitlePrefetcher.kPrefetchEnglishToo = false.
  * Nothing was compiled here (no Flutter on this machine): syntax was checked only. GitHub Actions
    will run flutter analyze / test / build.
