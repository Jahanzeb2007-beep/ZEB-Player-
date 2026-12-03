#!/usr/bin/env python3
"""Checks every <dir>/<abi>/libzeb_brain.so: exports the 5 C functions and is 16 KB aligned (64-bit)."""
import re
import subprocess
import sys
from pathlib import Path

NEEDED = ["zeb_brain_decide", "zeb_brain_reset", "zeb_brain_db_info", "zeb_brain_selftest", "zeb_brain_version"]
root = Path(sys.argv[1] if len(sys.argv) > 1 else "rust/jniLibs")
libs = sorted(root.glob("*/libzeb_brain.so"))
if not libs:
    print(f"no libzeb_brain.so found under {root}")
    sys.exit(1)

bad = 0
for lib in libs:
    abi = lib.parent.name
    syms = subprocess.run(["readelf", "--dyn-syms", "-W", str(lib)], capture_output=True, text=True).stdout
    missing = [n for n in NEEDED if not re.search(r"\b" + n + r"\b", syms)]
    prog = subprocess.run(["readelf", "-lW", str(lib)], capture_output=True, text=True).stdout
    aligns = [int(m.group(1), 16) for m in re.finditer(r"^\s*LOAD\s.*\s(0x[0-9a-fA-F]+)\s*$", prog, re.M)]
    is64 = abi in ("arm64-v8a", "x86_64")
    min_align = min(aligns) if aligns else 0
    ok_align = (min_align >= 0x4000) if is64 else True
    size_kb = lib.stat().st_size // 1024
    status = "ok" if not missing and ok_align else "FAIL"
    print(f"{abi:12s} {size_kb:5d} KB  exports={'ok' if not missing else 'MISSING ' + ','.join(missing)}  "
          f"alignment={hex(min_align)}{'' if ok_align else ' (needs 0x4000)'}  {status}")
    if status != "ok":
        bad += 1
sys.exit(1 if bad else 0)
