#!/usr/bin/env python3
"""
Prepares the Android side of ZEB Player.

1. Runs `flutter create` (Android only) if android/ does not exist yet.
2. Copies everything from android_overrides/ into android/
   (manifest, icons, splash, MainActivity, ProGuard rules).
3. Patches android/app/build.gradle.kts: application id, minSdk, ABIs,
   release signing from environment variables, R8 shrinking.
4. Tunes android/gradle.properties for large native libraries.
5. Adds Media3 Transformer (clip export) and, with --extras on (default), the
   optional IjkPlayer / Vitamio engines. Use `--extras off` for a safe fallback.

6. With --ffext on (default) and a built third_party/zebffmpeg (see
   tool/build_ffmpeg_ext.sh), adds ZEB's own FFmpeg audio decoders (AC3, E-AC3,
   DTS, TrueHD ...) as a Gradle module. `--ffext off` skips just that module.

Safe to run repeatedly. Used by GitHub Actions and for local builds:
    python3 tool/prepare_android.py
Never edit android/ by hand; edit android_overrides/ or this script.
"""
import re
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
OVERRIDES = ROOT / "android_overrides"

APP_ID = "com.zeb.player"
MIN_SDK = 21          # May need to rise if a plugin requires more (the build will say so).
ABIS = ["armeabi-v7a", "arm64-v8a"]
MARKER = "// ZEB-PATCHED"
DEPS_BEGIN = "// ZEB-DEPS-BEGIN"
DEPS_END = "// ZEB-DEPS-END"
FF_BEGIN = "// ZEB-FF-BEGIN"
FF_END = "// ZEB-FF-END"
FFMPEG_DIR = ROOT / "third_party" / "zebffmpeg"
COMPILE_SDK = 36          # media_kit / screen_brightness plugins need SDK 36
NDK_VERSION = "27.0.12077973"   # plugins (media_kit, vlc, video_player ...) need NDK 27
IJK_VERSION = "0.8.8"
VITAMIO_ON = "--vitamio" in sys.argv and sys.argv[sys.argv.index("--vitamio") + 1].lower() in ("on", "1", "yes")
MEDIA3 = "1.8.0"   # clip export (Transformer); pinned so all media3 modules match


def fail(msg):
    print(f"\nERROR: {msg}", file=sys.stderr)
    sys.exit(1)


def ensure_scaffold():
    if (ANDROID / "app").exists():
        print("android/ already exists - keeping it.")
        return
    flutter = shutil.which("flutter")
    if not flutter:
        fail("Flutter is not on PATH. Install Flutter first (or run this in GitHub Actions).")
    cmd = [flutter, "create", "--platforms=android", "--org", "com.zeb",
           "--project-name", "zeb_player", "."]
    print("+", " ".join(cmd))
    subprocess.run(cmd, cwd=ROOT, check=True)


def copy_overrides():
    src = OVERRIDES / "app" / "src" / "main"
    dst = ANDROID / "app" / "src" / "main"
    if not src.exists():
        fail("android_overrides/ is missing.")
    shutil.copytree(src, dst, dirs_exist_ok=True)

    keep = (dst / "kotlin" / "com" / "zeb" / "player" / "MainActivity.kt").resolve()
    for sub in ("kotlin", "java"):
        base = dst / sub
        if base.exists():
            for p in base.rglob("MainActivity.*"):
                if p.resolve() != keep:
                    p.unlink()
                    print("removed generated", p.relative_to(ROOT))

    shutil.copy2(OVERRIDES / "app" / "proguard-rules.pro",
                 ANDROID / "app" / "proguard-rules.pro")
    print("android_overrides copied.")


HEADER = f'''{MARKER}
// Release signing comes ONLY from environment variables (GitHub Secrets).
// Nothing secret is stored in the source code.
val zebKeystorePath: String? = System.getenv("ZEB_KEYSTORE_PATH")
val zebSigningReady: Boolean =
    !zebKeystorePath.isNullOrBlank() &&
    File(zebKeystorePath!!).exists() &&
    !System.getenv("ZEB_KEYSTORE_PASSWORD").isNullOrBlank() &&
    !System.getenv("ZEB_KEY_ALIAS").isNullOrBlank() &&
    !System.getenv("ZEB_KEY_PASSWORD").isNullOrBlank()

'''

SIGNING_BLOCK = '''
    signingConfigs {
        if (zebSigningReady) {
            create("zebRelease") {
                storeFile = File(zebKeystorePath!!)
                storePassword = System.getenv("ZEB_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ZEB_KEY_ALIAS")
                keyPassword = System.getenv("ZEB_KEY_PASSWORD")
            }
        }
    }
'''

RELEASE_LINES = '''signingConfig = if (zebSigningReady) signingConfigs.getByName("zebRelease") else null
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )'''


def patch_gradle():
    kts = ANDROID / "app" / "build.gradle.kts"
    if not kts.exists():
        fail("android/app/build.gradle.kts not found. ZEB Player needs a recent Flutter "
             "(3.29 or newer), which generates Kotlin-DSL Gradle files.")
    text = kts.read_text(encoding="utf-8")
    if MARKER in text:
        print("build.gradle.kts already patched.")
        return

    def sub(pattern, repl, flags=0):
        nonlocal text
        new, n = re.subn(pattern, lambda m: repl(m) if callable(repl) else repl,
                         text, count=1, flags=flags)
        if n == 0:
            fail(f"Could not patch build.gradle.kts (pattern not found: {pattern}). "
                 "Flutter's template may have changed - send me this error.")
        text = new

    sub(r'namespace\s*=\s*"[^"]*"', f'namespace = "{APP_ID}"')
    sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{APP_ID}"')
    sub(r'minSdk\s*=\s*[^\n]+', f'minSdk = {MIN_SDK}')
    abis = ", ".join(f'"{a}"' for a in ABIS)
    sub(r'defaultConfig\s*\{',
        lambda m: m.group(0) + f"\n        ndk {{ abiFilters += listOf({abis}) }}")
    sub(r'^android\s*\{', lambda m: HEADER + "android {" + SIGNING_BLOCK
        + "\n    lint { checkReleaseBuilds = false; abortOnError = false }\n", re.M)
    sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)', RELEASE_LINES)

    kts.write_text(text, encoding="utf-8")
    print(f"build.gradle.kts patched (applicationId={APP_ID}, minSdk={MIN_SDK}, ABIs={ABIS}).")


def maven_has(group_path: str, artifact: str, version: str) -> bool:
    """True if this artifact can be downloaded from Google Maven or Maven Central.
    IjkPlayer 0.8.8 lived on JCenter, which is closed, so it is usually NOT there.
    A missing optional library must never break the whole build."""
    rel = f"{group_path}/{artifact}/{version}/{artifact}-{version}.pom"
    for base in ("https://repo.maven.apache.org/maven2/", "https://dl.google.com/dl/android/maven2/"):
        try:
            req = urllib.request.Request(base + rel, method="HEAD")
            with urllib.request.urlopen(req, timeout=15) as r:
                if r.status == 200:
                    return True
        except (urllib.error.URLError, OSError, ValueError):
            continue
    return False


def ijk_mode():
    """'local' = .aar files in third_party/ijk/, 'maven' = downloadable, 'off' = not available."""
    local = ROOT / "third_party" / "ijk"
    if local.exists() and list(local.glob("*.aar")):
        return "local"
    if maven_has("tv/danmaku/ijk/media", "ijkplayer-java", IJK_VERSION):
        return "maven"
    return "off"


def patch_sdk_ndk():
    """Always runs (even when build.gradle.kts was patched before). Raises compileSdk and
    the NDK version to what the plugins ask for. Both are backward compatible."""
    kts = ANDROID / "app" / "build.gradle.kts"
    text = kts.read_text(encoding="utf-8")
    orig = text
    text = re.sub(r'compileSdk\s*=\s*[^\n]+', f'compileSdk = {COMPILE_SDK}', text, count=1)
    if re.search(r'ndkVersion\s*=', text):
        text = re.sub(r'ndkVersion\s*=\s*[^\n]+', f'ndkVersion = "{NDK_VERSION}"', text, count=1)
    else:
        text = re.sub(r'(compileSdk\s*=\s*[^\n]+)', lambda m: m.group(1) + f'\n    ndkVersion = "{NDK_VERSION}"', text, count=1)
    if text != orig:
        kts.write_text(text, encoding="utf-8")
    print(f"compileSdk = {COMPILE_SDK}, ndkVersion = {NDK_VERSION}.")


def patch_dependencies(extras: bool, ff: bool = False):
    """(Re)writes the dependency block. `extras` adds the optional engines:
    IjkPlayer from Maven and Vitamio from third_party/vitamio/vitamio.aar.
    If a build with extras fails, CI calls this with --extras off and rebuilds;
    the app then runs with the other engines and the Auto engine skips the missing ones."""
    kts = ANDROID / "app" / "build.gradle.kts"
    text = kts.read_text(encoding="utf-8")
    text = re.sub(re.escape(DEPS_BEGIN) + r".*?" + re.escape(DEPS_END) + r"\n?", "", text, flags=re.S)
    block = [DEPS_BEGIN]
    vit = ROOT / "third_party" / "vitamio" / "vitamio.aar"
    # Vitamio stays OFF unless you pass `--vitamio on` (and have the .aar file).
    if not VITAMIO_ON:
        vit = ROOT / "third_party" / "vitamio" / "_disabled_"
    ijk = ijk_mode() if extras else "off"
    flat = []
    if extras and vit.exists():
        flat.append(vit.parent)
    if ijk == "local":
        flat.append(ROOT / "third_party" / "ijk")
    if flat:
        dirs = ", ".join('"' + str(d).replace("\\", "/") + '"' for d in flat)
        block.append("repositories { flatDir { dirs(" + dirs + ") } }")
    block.append("dependencies {")
    for m in ("common", "transformer", "effect", "exoplayer"):
        block.append(f'    implementation("androidx.media3:media3-{m}:{MEDIA3}")')
    if ff:
        block.append('    implementation(project(":zebffmpeg"))')
    if extras:
        if ijk == "maven":
            for a in ("java", "armv7a", "arm64"):
                block.append(f'    implementation("tv.danmaku.ijk.media:ijkplayer-{a}:{IJK_VERSION}")')
        elif ijk == "local":
            for f in sorted((ROOT / "third_party" / "ijk").glob("*.aar")):
                block.append(f'    implementation(mapOf("name" to "{f.stem}", "ext" to "aar"))')
        else:
            print("::warning::IjkPlayer is not on Maven Central any more - skipped. "
                  "Put its .aar files in third_party/ijk/ to enable it. Everything else is built normally.")
        if vit.exists():
            block.append('    implementation(mapOf("name" to "vitamio", "ext" to "aar"))')
    block.append("}")
    block.append(DEPS_END)
    kts.write_text(text.rstrip() + "\n\n" + "\n".join(block) + "\n", encoding="utf-8")
    print(f"dependencies written (optional engines: {'ON' if extras else 'OFF'}, own FFmpeg: {'ON' if ff else 'OFF'}"
          f"{', Vitamio found' if extras and vit.exists() else ''}, IjkPlayer: {ijk.upper()}).")


def patch_settings(ff: bool):
    """Includes (or removes) the own-FFmpeg module in android/settings.gradle(.kts)."""
    for name in ("settings.gradle.kts", "settings.gradle"):
        f = ANDROID / name
        if not f.exists():
            continue
        text = f.read_text(encoding="utf-8")
        text = re.sub(re.escape(FF_BEGIN) + r".*?" + re.escape(FF_END) + r"\n?", "", text, flags=re.S)
        if ff:
            if name.endswith(".kts"):
                block = (f'{FF_BEGIN}\ninclude(":zebffmpeg")\n'
                         'project(":zebffmpeg").projectDir = file("../third_party/zebffmpeg")\n' + FF_END)
            else:
                block = (f"{FF_BEGIN}\ninclude ':zebffmpeg'\n"
                         "project(':zebffmpeg').projectDir = file('../third_party/zebffmpeg')\n" + FF_END)
            text = text.rstrip() + "\n\n" + block + "\n"
        f.write_text(text, encoding="utf-8")
        print(f"{name}: own FFmpeg module {'included' if ff else 'not included'}.")
        return
    if ff:
        fail("android/settings.gradle(.kts) not found - cannot add the FFmpeg module.")


def patch_gradle_properties():
    gp = ANDROID / "gradle.properties"
    line = "org.gradle.jvmargs=-Xmx4g -XX:MaxMetaspaceSize=1g -XX:+HeapDumpOnOutOfMemoryError"
    text = gp.read_text(encoding="utf-8") if gp.exists() else ""
    if re.search(r"^org\.gradle\.jvmargs=", text, re.M):
        text = re.sub(r"^org\.gradle\.jvmargs=.*$", line, text, flags=re.M)
    else:
        text += ("\n" if text and not text.endswith("\n") else "") + line + "\n"
    if "android.useAndroidX" not in text:
        text += "android.useAndroidX=true\n"
    gp.write_text(text, encoding="utf-8")
    print("gradle.properties tuned.")


def main():
    extras = True
    if "--extras" in sys.argv:
        extras = sys.argv[sys.argv.index("--extras") + 1].lower() not in ("off", "0", "no")
    ffext = True
    if "--ffext" in sys.argv:
        ffext = sys.argv[sys.argv.index("--ffext") + 1].lower() not in ("off", "0", "no")
    ff = extras and ffext and (FFMPEG_DIR / "READY").exists()
    ensure_scaffold()
    copy_overrides()
    patch_gradle()
    patch_sdk_ndk()
    patch_settings(ff)
    patch_dependencies(extras, ff)
    patch_gradle_properties()
    print("\nAndroid project is ready. Next: flutter pub get && flutter build apk --debug")


if __name__ == "__main__":
    main()
