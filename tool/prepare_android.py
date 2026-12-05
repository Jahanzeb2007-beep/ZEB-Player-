#!/usr/bin/env python3
"""
Prepares the Android side of ZEB Player.

1. Runs `flutter create` (Android only) if android/ does not exist yet.
2. Copies everything from android_overrides/ into android/
   (manifest, icons, splash, MainActivity, ProGuard rules).
3. Patches android/app/build.gradle.kts: application id, minSdk, ABIs,
   release signing from environment variables, R8 shrinking.
4. Tunes android/gradle.properties for large native libraries.
5. Adds the Media3 playback modules. (IjkPlayer, Vitamio and the clip-export
   Transformer were removed in Part 4A. `--extras` is still accepted but does
   nothing, so older workflow files keep working.)

6. With --ffext on (default) and a built third_party/zebffmpeg (see
   tool/build_ffmpeg_ext.sh), adds ZEB's own FFmpeg audio decoders (AC3, E-AC3,
   DTS, TrueHD ...) as a Gradle module. `--ffext off` skips just that module.

(The Google ML Kit translation library was removed on 1 Dec 2026.)

Safe to run repeatedly. Used by GitHub Actions and for local builds:
    python3 tool/prepare_android.py
Never edit android/ by hand; edit android_overrides/ or this script.
"""
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
OVERRIDES = ROOT / "android_overrides"

APP_ID = "com.zeb.player"
MIN_SDK = 21          # May need to rise if a plugin requires more (the build will say so).
# ZEB_ABIS (comma separated) is only for the free emulator test build, e.g. ZEB_ABIS=x86_64. Normal builds: arm only.
ABIS = [a.strip() for a in os.environ.get("ZEB_ABIS", "armeabi-v7a,arm64-v8a").split(",") if a.strip()]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import libvlc_lgpl_setup  # noqa: E402

MARKER = "// ZEB-PATCHED"
DEPS_BEGIN = "// ZEB-DEPS-BEGIN"
DEPS_END = "// ZEB-DEPS-END"
FF_BEGIN = "// ZEB-FF-BEGIN"
FF_END = "// ZEB-FF-END"
FFMPEG_DIR = ROOT / "third_party" / "zebffmpeg"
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
    install_adaptive(dst)


def install_adaptive(dst):
    """ZEB Adaptive: one source of truth in zeb_adaptive/ (also used by its CI tests). Here the Kotlin and C++
    parts are copied into the generated Android project. The Rust part (libzeb_brain.so) comes from jniLibs;
    if it is missing the Kotlin fallback brain does the same job, so the app never depends on it."""
    base = ROOT / "zeb_adaptive"
    kt = base / "kotlin"
    cpp = base / "native"
    if not kt.exists() or not cpp.exists():
        print("zeb_adaptive/ not found: adaptive layer skipped.")
        return
    kdst = dst / "kotlin" / "com" / "zeb" / "player" / "adaptive"
    kdst.mkdir(parents=True, exist_ok=True)
    for f in kt.glob("*.kt"):
        shutil.copy2(f, kdst / f.name)
    cdst = dst / "cpp" / "adaptive"
    cdst.mkdir(parents=True, exist_ok=True)
    for pattern in ("*.cpp", "*.hpp", "CMakeLists.txt"):
        for f in cpp.glob(pattern):
            shutil.copy2(f, cdst / f.name)
    print("zeb_adaptive installed (Kotlin + C++).")


HEADER = f'''{MARKER}
// Release signing comes ONLY from environment variables (GitHub Secrets).
// Nothing secret is stored in the source code.
val zebKeystorePath: String = System.getenv("ZEB_KEYSTORE_PATH") ?: ""
val zebSigningReady: Boolean =
    zebKeystorePath.isNotBlank() &&
    File(zebKeystorePath).exists() &&
    !System.getenv("ZEB_KEYSTORE_PASSWORD").isNullOrBlank() &&
    !System.getenv("ZEB_KEY_ALIAS").isNullOrBlank() &&
    !System.getenv("ZEB_KEY_PASSWORD").isNullOrBlank()
// `flutter build apk --split-per-abi` makes Flutter set splits.abi itself, and Gradle refuses
// ndk.abiFilters at the same time ("Conflicting configuration"). So the filter is set only
// when the build is NOT split per ABI. (Plain builds keep the arm-only filter, as before.)
val zebSplitPerAbi: Boolean = project.findProperty("split-per-abi")?.toString() == "true"

'''

SIGNING_BLOCK = '''
    signingConfigs {
        if (zebSigningReady) {
            create("zebRelease") {
                storeFile = File(zebKeystorePath)
                storePassword = System.getenv("ZEB_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ZEB_KEY_ALIAS")
                keyPassword = System.getenv("ZEB_KEY_PASSWORD")
            }
        }
    }
'''

RELEASE_LINES = '''signingConfig = if (zebSigningReady) signingConfigs.getByName("zebRelease") else signingConfigs.getByName("debug")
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
    sub(r'compileSdk\s*=\s*[^\n]+', 'compileSdk = 36')
    sub(r'ndkVersion\s*=\s*[^\n]+', 'ndkVersion = "27.0.12077973"')
    sub(r'minSdk\s*=\s*[^\n]+', f'minSdk = {MIN_SDK}')
    # Google Play: new apps and updates must target API 36 (Android 16). Flutter's template may or may
    # not have a targetSdk line, so replace it when present and add it after minSdk when not.
    text, n_target = re.subn(r'targetSdk\s*=\s*[^\n]+', 'targetSdk = 36', text, count=1)
    if n_target == 0:
        text = re.sub(r'(minSdk\s*=\s*[^\n]+)', lambda m: m.group(1) + '\n        targetSdk = 36',
                      text, count=1)
    abis = ", ".join(f'"{a}"' for a in ABIS)
    sub(r'defaultConfig\s*\{',
        lambda m: m.group(0) + f"\n        if (!zebSplitPerAbi) {{\n            ndk {{ abiFilters += listOf({abis}) }}\n        }}")
    sub(r'^android\s*\{', lambda m: HEADER + "android {" + SIGNING_BLOCK
        + "\n    lint { checkReleaseBuilds = false; abortOnError = false }\n", re.M)
    sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)', RELEASE_LINES)

    kts.write_text(text, encoding="utf-8")
    print(f"build.gradle.kts patched (applicationId={APP_ID}, minSdk={MIN_SDK}, ABIs={ABIS}).")


def patch_dependencies(extras: bool, ff: bool = False):
    """(Re)writes the dependency block: Media3 playback modules and, when ff is on,
    ZEB's own FFmpeg audio-decoder module (zebff engine). `extras` is ignored (kept
    only so old command lines still work)."""
    kts = ANDROID / "app" / "build.gradle.kts"
    text = kts.read_text(encoding="utf-8")
    text = re.sub(re.escape(DEPS_BEGIN) + r".*?" + re.escape(DEPS_END) + r"\n?", "", text, flags=re.S)
    block = [DEPS_BEGIN, "dependencies {"]
    for m in ("common", "exoplayer"):
        block.append(f'    implementation("androidx.media3:media3-{m}:{MEDIA3}")')
    # Sleep-Smart front camera eye check: offline face model INSIDE the app (no download).
    block.append('    implementation("com.google.mlkit:face-detection:16.1.6")')
    if ff:
        block.append('    implementation(project(":zebffmpeg"))')
    block.append("}")
    # Several native plugins (libVLC, media_kit, sherpa-onnx ...) can each ship libc++_shared.so:
    # keep exactly one copy so the build never stops on "2 files found with path".
    block += ["android {", "    packaging {", "        jniLibs {",
              '            pickFirsts.add("**/libc++_shared.so")', "        }", "    }",
              # ZEB Music native audio library (C11 + C++17), 16 KB aligned in its CMakeLists.txt
              "    externalNativeBuild {", "        cmake {",
              '            path = file("src/main/cpp/CMakeLists.txt")', "        }", "    }", "}"]
    # The only Kotlin compiler message left was "unknown enum constant MigrationStatus.STRICT": it comes from
    # a library's metadata (a newer JetBrains annotation), it is harmless and not in ZEB code. Real Kotlin
    # ERRORS still stop the build; only warnings are hidden.
    block += ["tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {",
              "    compilerOptions {", '        freeCompilerArgs.add("-nowarn")', "    }", "}"]
    block.append(DEPS_END)
    kts.write_text(text.rstrip() + "\n\n" + "\n".join(block) + "\n", encoding="utf-8")
    print(f"dependencies written (own FFmpeg: {'ON' if ff else 'OFF'}).")


def patch_settings(ff: bool):
    """Includes (or removes) the own-FFmpeg module in android/settings.gradle(.kts).
    """
    for name in ("settings.gradle.kts", "settings.gradle"):
        f = ANDROID / name
        if not f.exists():
            continue
        kts = name.endswith(".kts")
        text = f.read_text(encoding="utf-8")
        for begin, end in ((FF_BEGIN, FF_END),):
            text = re.sub(re.escape(begin) + r".*?" + re.escape(end) + r"\n?", "", text, flags=re.S)
        if ff:
            if kts:
                block = (f'{FF_BEGIN}\ninclude(":zebffmpeg")\n'
                         f'project(":zebffmpeg").projectDir = file("../third_party/zebffmpeg")\n' + FF_END)
            else:
                block = (f"{FF_BEGIN}\ninclude ':zebffmpeg'\n"
                         f"project(':zebffmpeg').projectDir = file('../third_party/zebffmpeg')\n" + FF_END)
            text = text.rstrip() + "\n\n" + block + "\n"
        f.write_text(text, encoding="utf-8")
        print(f"{name}: own FFmpeg module {'included' if ff else 'not included'}.")
        return
    if ff:
        fail("android/settings.gradle(.kts) not found - cannot add the native modules.")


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


# Part 4A: zip uploads only ever ADD or overwrite files, they never delete. These files were
# removed from the project (clip export, loudness, Ijk/Vitamio), so the build deletes any
# leftovers itself, before anything is copied. Safe to run repeatedly.
OBSOLETE = [
    "android_overrides/app/src/main/kotlin/com/zeb/player/ClipExporter.kt",
    "android_overrides/app/src/main/kotlin/com/zeb/player/Loudness.kt",
    "android/app/src/main/kotlin/com/zeb/player/ClipExporter.kt",
    "android/app/src/main/kotlin/com/zeb/player/Loudness.kt",
    "lib/features/clips",
    "third_party/vitamio",
    # ML Kit translation (removed 1 Dec 2026).
    "test/subtitle_translator_test.dart",
    "lib/features/player/subtitle_translator.dart",
    "android_overrides/app/src/main/kotlin/com/zeb/player/ZebTranslate.kt",
    "android/app/src/main/kotlin/com/zeb/player/ZebTranslate.kt",
]


def remove_obsolete():
    for rel in OBSOLETE:
        f = ROOT / rel
        if f.is_dir():
            shutil.rmtree(f, ignore_errors=True)
            print(f"removed obsolete folder {rel}")
        elif f.exists():
            f.unlink()
            print(f"removed obsolete file {rel}")


GENERATED = [
    "lib/data/db/library_database.g.dart",
    "lib/data/db/user_database.g.dart",
    "lib/data/db/vault_database.g.dart",
]


def run_codegen():
    """Drift generates its table/query code with build_runner. The workflow only runs
    `flutter pub get`, so this step does the generation itself (once; skipped when the
    .g.dart files already exist). Needs flutter on PATH, which the CI has."""
    if all((ROOT / g).exists() for g in GENERATED):
        print("Drift code already generated.")
        return
    flutter = shutil.which("flutter")
    if not flutter:
        print("WARNING: flutter not found, cannot generate Drift code. Run:\n"
              "  flutter pub get && dart run build_runner build --delete-conflicting-outputs")
        return
    for cmd in ([flutter, "pub", "get"],
                [flutter, "pub", "run", "build_runner", "build", "--delete-conflicting-outputs"]):
        print("running:", " ".join(cmd))
        r = subprocess.run(cmd, cwd=ROOT)
        if r.returncode != 0:
            sys.exit(f"ERROR: '{' '.join(cmd)}' failed (see the log above). "
                     "This is the Drift database code generator; send me this error.")


def main():
    remove_obsolete()
    extras = True
    if "--extras" in sys.argv:
        extras = sys.argv[sys.argv.index("--extras") + 1].lower() not in ("off", "0", "no")
    ffext = True
    if "--ffext" in sys.argv:
        ffext = sys.argv[sys.argv.index("--ffext") + 1].lower() not in ("off", "0", "no")
    ff = ffext and (FFMPEG_DIR / "READY").exists()
    ensure_scaffold()
    # `flutter create` adds a counter-app test that does not belong to this project.
    wt = ROOT / "test" / "widget_test.dart"
    if wt.exists() and "MyApp" in wt.read_text(encoding="utf-8"):
        wt.unlink()
    copy_overrides()
    patch_gradle()
    patch_settings(ff)
    patch_dependencies(extras, ff)
    patch_gradle_properties()
    libvlc_lgpl_setup.apply(ANDROID, libvlc_lgpl_setup.fetch())
    run_codegen()
    print("\nAndroid project is ready. Next: flutter pub get && flutter build apk --debug")


if __name__ == "__main__":
    main()
