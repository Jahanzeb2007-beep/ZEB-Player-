#!/usr/bin/env python3
"""
Prepares the Android side of ZEB Player.

1. Runs `flutter create` (Android only) if android/ does not exist yet.
2. Copies everything from android_overrides/ into android/
   (manifest, icons, splash, MainActivity, ProGuard rules).
3. Patches android/app/build.gradle.kts: application id, minSdk, ABIs,
   release signing from environment variables, R8 shrinking.
4. Tunes android/gradle.properties for large native libraries.

Safe to run repeatedly. Used by GitHub Actions and for local builds:
    python3 tool/prepare_android.py
Never edit android/ by hand; edit android_overrides/ or this script.
"""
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
ABIS = ["armeabi-v7a", "arm64-v8a"]
MARKER = "// ZEB-PATCHED"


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
    sub(r'^android\s*\{', lambda m: HEADER + "android {" + SIGNING_BLOCK, re.M)
    sub(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)', RELEASE_LINES)

    kts.write_text(text, encoding="utf-8")
    print(f"build.gradle.kts patched (applicationId={APP_ID}, minSdk={MIN_SDK}, ABIs={ABIS}).")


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
    ensure_scaffold()
    copy_overrides()
    patch_gradle()
    patch_gradle_properties()
    print("\nAndroid project is ready. Next: flutter pub get && flutter build apk --debug")


if __name__ == "__main__":
    main()
