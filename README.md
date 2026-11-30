# ZEB Player

A free, private, offline-first Android media player (Flutter).
No ads, no accounts, no analytics. Package name: `com.zeb.player`.

**Status: Part 4B** (3 Drift databases, 96 languages, on top of 4A) (ZebEngine router, auto engine, own FFmpeg engine, power tuning,
Audio Studio, subtitles, gestures). IjkPlayer and Vitamio were removed in 4A.
See `docs/PART4B_NOTES.md`, `docs/PART4A_NOTES.md` and `docs/ROADMAP.md`.

## Build on GitHub (no Android Studio needed)

1. Create a new repository on GitHub, for example `zeb-player`.
2. Upload **all** files from this project, including the hidden `.github` folder
   (it holds the build workflow). The `android/` folder does not exist on purpose;
   the build creates it.
3. Open the repository, tab **Actions**. The workflow **ZEB Player - Android build**
   starts by itself on every upload to `main`.
4. When it finishes, open the run and download **ZEB-Player-debug-apk** under
   *Artifacts*. Unzip it and install `app-debug.apk` on your phone.

If the run fails, open the failed step, copy the red error text and send it to me.

## Signed release for Google Play

Google Play needs an AAB signed with your own key. The key never goes into the
repository.

1. Create a keystore (needs a computer, or Termux on Android with `pkg install openjdk-17`):
   ```
   keytool -genkeypair -v -keystore zeb-release.jks -alias zeb \
     -keyalg RSA -keysize 2048 -validity 10000
   ```
   Choose strong passwords and **back up the .jks file and passwords** somewhere safe
   (not in the repository). Without them you cannot update the app.
2. Convert it to text: `base64 -w0 zeb-release.jks` (Windows PowerShell:
   `[Convert]::ToBase64String([IO.File]::ReadAllBytes("zeb-release.jks"))`).
3. In the repository: **Settings > Secrets and variables > Actions > New repository secret**.
   Add four secrets:
   - `ZEB_KEYSTORE_BASE64` = the long text from step 2
   - `ZEB_KEYSTORE_PASSWORD` = keystore password
   - `ZEB_KEY_ALIAS` = `zeb` (the alias you used)
   - `ZEB_KEY_PASSWORD` = key password
4. Run it: **Actions > ZEB Player - Android build > Run workflow**, or push a tag
   such as `v1.0.0`. Download **ZEB-Player-release-aab** (upload to Play Console)
   and **ZEB-Player-release-apk** (direct install).

Each release uses the GitHub run number as the Android versionCode, so every new
build is accepted by Play as an update. Change the visible version in `pubspec.yaml`
(`version: 1.0.1+1`).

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

