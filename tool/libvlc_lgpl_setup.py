#!/usr/bin/env python3
"""Puts ZEB's LGPL-only libVLC in place of VideoLAN's `libvlc-all` (which contains GPL parts).

Used by tool/prepare_android.py. The AAR is built by .github/workflows/zeb-libvlc-lgpl.yml and
downloaded from the public repo's release. Without it, debug builds still work but RELEASE builds
stop with an error, so a GPL libVLC can never be shipped by mistake.
"""
import hashlib
import re
import shutil
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RELEASE_TAG = "libvlc-lgpl-3.7.0-zeb1"   # change when the libVLC build changes
BASE_URL = f"https://github.com/Jahanzeb2007-beep/zeb-player-info/releases/download/{RELEASE_TAG}"
VERSION = "3.7.0"
REPO_DIR = ROOT / "third_party" / "libvlc-lgpl" / "maven"
ART_DIR = REPO_DIR / "com" / "zeb" / "vendor" / "libvlc-lgpl" / VERSION
AAR = ART_DIR / f"libvlc-lgpl-{VERSION}.aar"
PIN = ROOT / "tool" / "libvlc_lgpl" / "AAR.sha256"   # optional: exact checksum you trust
BEGIN = "// ZEB-VLC-BEGIN"
END = "// ZEB-VLC-END"

POM = f"""<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0">
  <modelVersion>4.0.0</modelVersion>
  <groupId>com.zeb.vendor</groupId>
  <artifactId>libvlc-lgpl</artifactId>
  <version>{VERSION}</version>
  <packaging>aar</packaging>
  <dependencies>
    <dependency><groupId>androidx.annotation</groupId><artifactId>annotation</artifactId><version>1.7.1</version><scope>runtime</scope></dependency>
    <dependency><groupId>androidx.legacy</groupId><artifactId>legacy-support-v4</artifactId><version>1.0.0</version><scope>runtime</scope></dependency>
  </dependencies>
</project>
"""

ROOT_BLOCK = f"""{BEGIN}
allprojects {{
    repositories {{
        maven {{ url = uri(rootProject.file("../third_party/libvlc-lgpl/maven")) }}
    }}
    configurations.configureEach {{
        resolutionStrategy.dependencySubstitution {{
            substitute(module("org.videolan.android:libvlc-all"))
                .using(module("com.zeb.vendor:libvlc-lgpl:{VERSION}"))
                .because("ZEB Player ships only the LGPL build of libVLC")
        }}
    }}
}}
{END}
"""

APP_GUARD = f"""{BEGIN}
gradle.taskGraph.whenReady {{
    val release = Regex("(assemble|bundle|package)[A-Za-z0-9]*Release(Bundle)?")
    if (allTasks.any {{ it.project.path == ":app" && release.matches(it.name) }}) {{
        throw GradleException(
            "RELEASE BLOCKED: the LGPL libVLC is missing. Run the workflow 'ZEB libVLC (LGPL build)' " +
            "once, then build again. VideoLAN's libvlc-all contains GPL parts and must not be shipped.")
    }}
}}
{END}
"""


def _sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def _download(name: str, target: Path) -> None:
    with urllib.request.urlopen(f"{BASE_URL}/{name}", timeout=120) as r, target.open("wb") as f:
        shutil.copyfileobj(r, f)


def expected_from_sums(text: str, name: str) -> str:
    for line in text.splitlines():
        parts = line.split()
        if len(parts) == 2 and parts[1].lstrip("*") == name:
            return parts[0].lower()
    raise ValueError(f"{name} is not listed in SHA256SUMS")


def fetch() -> bool:
    """True when a checked LGPL AAR is in place."""
    ART_DIR.mkdir(parents=True, exist_ok=True)
    pin = PIN.read_text(encoding="utf-8").split()[0].lower() if PIN.exists() else ""
    if not AAR.exists():
        part = ART_DIR / "download.part"
        sums = ART_DIR / "SHA256SUMS"
        try:
            _download("SHA256SUMS", sums)
            _download("libvlc-lgpl.aar", part)
            if _sha256(part) != expected_from_sums(sums.read_text(encoding="utf-8"), "libvlc-lgpl.aar"):
                raise ValueError("checksum mismatch")
            part.replace(AAR)
        except (OSError, ValueError) as e:
            part.unlink(missing_ok=True)
            print(f"WARNING: LGPL libVLC not available ({e}). RELEASE builds will be blocked.")
            return False
    if pin and _sha256(AAR) != pin:
        AAR.unlink()
        raise SystemExit("ERROR: the LGPL libVLC does not match tool/libvlc_lgpl/AAR.sha256")
    (ART_DIR / f"libvlc-lgpl-{VERSION}.pom").write_text(POM, encoding="utf-8")
    return True


def _replace_block(path: Path, block: str) -> None:
    text = path.read_text(encoding="utf-8")
    text = re.sub(re.escape(BEGIN) + r".*?" + re.escape(END) + r"\n?", "", text, flags=re.S)
    if block:
        text = text.rstrip() + "\n\n" + block
    path.write_text(text, encoding="utf-8")


def apply(android: Path, ready: bool) -> None:
    root_gradle = android / "build.gradle.kts"
    app_gradle = android / "app" / "build.gradle.kts"
    if not root_gradle.exists() or not app_gradle.exists():
        raise SystemExit("ERROR: android/*.gradle.kts not found - cannot set up the LGPL libVLC.")
    _replace_block(root_gradle, ROOT_BLOCK if ready else "")
    _replace_block(app_gradle, "" if ready else APP_GUARD)
    print("libVLC: LGPL build in use." if ready else "libVLC: LGPL build MISSING (release blocked).")
