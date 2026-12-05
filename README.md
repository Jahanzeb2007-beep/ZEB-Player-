# ZEB Player

A free, private, offline-first Android media player (Flutter).
No ads, no accounts, no analytics code of our own (Google ML Kit, used for the optional eye check, sends technical data to Google). Package name: `com.zeb.player`.

**Status: Part 4B** (3 Drift databases, 96 languages, on top of 4A) (ZebEngine router, auto engine, own FFmpeg engine, power tuning,
Audio Studio, subtitles, gestures). IjkPlayer and Vitamio were removed in 4A.
See `docs/PART4B_NOTES.md`, `docs/PART4A_NOTES.md` and `docs/ROADMAP.md`.

## Build on GitHub (no Android Studio needed)

1. Upload the project (or a zip of it) to the repository. The **Auto Unzip** workflow
   unpacks any `.zip` into the right folders by itself.
2. The workflow **ZEB Player - Android build** starts on every push to `main`.
3. When it finishes, open the run in **Actions** and download from *Artifacts*:
   - **ZEB-Player-debug-apk** (debug build)
   - **ZEB-Player-FAST-apk** (release mode, opens quickly, installs directly)
   - **ZEB-Player-release-aab** (signed, upload this to Play Console)
   - **ZEB-Player-release-apk** (signed, direct install)

If the run fails, open the failed step, copy the red error text and send it to me.

## Signing keys (already created and saved)

The release keystore `zeb-release.jks` (alias `zeb`) is already created and its four
secrets are saved in the repository under
**Settings > Secrets and variables > Actions > Secrets**:

| Secret name | What it holds |
|-------------|---------------|
| `KEYSTORE_BASE64` | the Base64 text of `zeb-release.jks` |
| `KEYSTORE_PASSWORD` | keystore password |
| `KEY_ALIAS` | `zeb` |
| `KEY_PASSWORD` | key password |

The older names with a `ZEB_` prefix (`ZEB_KEYSTORE_BASE64`, `ZEB_KEYSTORE_PASSWORD`,
`ZEB_KEY_ALIAS`, `ZEB_KEY_PASSWORD`) also work. Nothing else needs to be set up.

Rules:
- Never commit `zeb-release.jks` or the passwords to the repository.
- Keep a backup of the `.jks` file and the passwords somewhere safe. If they are lost,
  Google Play will not accept updates of this app.
- If you ever need to recreate the keys:
  `keytool -genkeypair -v -keystore zeb-release.jks -alias zeb -keyalg RSA -keysize 2048 -validity 10000`
  then `base64 -w0 zeb-release.jks` and save the result in `KEYSTORE_BASE64`.

Every release uses the GitHub run number as the Android versionCode, so each new
build is accepted by Play as an update. Change the visible version in `pubspec.yaml`
(`version: 1.0.1+1`).

## Workflow file note

Auto Unzip never touches `.github/workflows/`. To change `android-build.yml`, edit it
directly on GitHub (pencil icon) and commit.

## Build on your own computer

```
python3 tool/prepare_android.py     # creates android/ with all ZEB settings
flutter pub get
flutter build apk --debug --target-platform android-arm,android-arm64
```
Then you can also open `android/` in Android Studio. Do not edit `android/` by hand:
change `android_overrides/` or `tool/prepare_android.py` (they are re-applied on every build).

## Folder guide

| Path | Contents |
|------|----------|
| `lib/` | Dart app code (`core/` theme, languages, settings; `features/`, `engines/` modules) |
| `android_overrides/` | Manifest, icons, splash, ProGuard rules, `MainActivity.kt` |
| `tool/` | `prepare_android.py`, `generate_branding.py` (logo/icons), `check_16kb.py` |
| `assets/branding/` | Logo (SVG + PNG), Play Store icon 512 px, feature graphic |
| `.github/workflows/` | GitHub Actions build |
| `docs/` | Roadmap and permission list |

## What has and has not been tested

Written without a Flutter SDK or phone available. Verified here: Python tools run,
XML files are well-formed, the Gradle patch works on a copy of Flutter's standard
template, the 16 KB checker flags a misaligned library, logo/icons render correctly.
**Not yet verified:** that the Dart code compiles and the APK builds and runs.
The first GitHub run is that test.

## Open points

- `minSdk` is 21 for now. Chromecast and libVLC (later stages) may require a higher
  value; the build will say so and I will report it before changing it.
- `targetSdk` follows Flutter's default. Check Google Play's current required level
  before publishing.
- 16 KB alignment of libVLC/media_kit libraries is checked in stage 3.

## Battery saver rule (applies to video now and to MP3 / audio later)
The app keeps working when Battery saver is ON: every function, advanced feature and streaming inside the app, for video today and for the MP3 / audio player when it is built. Battery saver only makes the app lighter (smaller buffers, lower frame rate); it never switches a feature off. Background play uses one foreground service with a notification and a wake lock (`PlaybackService`), and the audio player must reuse it. On Xiaomi, Huawei, Oppo, Vivo, Samsung, Tecno and similar phones, the phone maker's own battery manager can still close background play; Settings > Player > "Battery saver & background play" shows the exact steps for that phone and opens the right system screen.

