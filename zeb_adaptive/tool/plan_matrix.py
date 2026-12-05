#!/usr/bin/env python3
"""Decides which emulators the CI starts. Prints  matrix=<json>  for GitHub Actions.

Every Android version from 5.0 (API 21) to the newest is covered; each one runs with a different
hardware profile (RAM / CPU cores) so all RAM sizes and core counts are exercised too.
Emulator RAM is capped at 4 GB because the CI machine itself has little memory; bigger RAM sizes are
covered by the synthetic hardware catalog job (zeb_catalog).
"""
import json
import os
import sys

depth = (sys.argv[1] if len(sys.argv) > 1 else "full").lower()

# (RAM MB, cores, java heap MB)
PROFILES = [(1024, 2, 192), (1536, 2, 256), (2048, 2, 256), (3072, 4, 384), (4096, 4, 512)]
ALL_API = list(range(21, 38))  # Android 5.0 ... Android 17


def target(api: int) -> str:
    return "default" if api <= 29 else "google_apis"


cells = []
if depth == "quick":
    apis = [21, 24, 28, 31, 34, 37]
    for i, api in enumerate(apis):
        ram, cores, heap = PROFILES[i % len(PROFILES)]
        cells.append((api, ram, cores, heap))
else:
    for i, api in enumerate(ALL_API):
        ram, cores, heap = PROFILES[i % len(PROFILES)]
        cells.append((api, ram, cores, heap))
    # extra cells: the hardest combinations (old Android + smallest RAM, new Android + smallest/largest RAM)
    cells += [(21, 1024, 2, 192), (23, 1024, 2, 192), (30, 1024, 2, 192), (34, 4096, 4, 512), (37, 1536, 2, 256), (37, 4096, 4, 512)]

seen, include = set(), []
for api, ram, cores, heap in cells:
    key = (api, ram, cores)
    if key in seen:
        continue
    seen.add(key)
    include.append({"api": api, "sdk": "37.0" if api == 37 else str(api), "target": target(api), "ram": ram, "cores": cores, "heap": heap,
                    "name": f"api{api}-{ram}mb-{cores}c"})

matrix = json.dumps({"include": include}, separators=(",", ":"))
print(f"{len(include)} emulator cells ({depth})", file=sys.stderr)
out = os.environ.get("GITHUB_OUTPUT")
line = f"matrix={matrix}\n"
if out:
    with open(out, "a", encoding="utf-8") as f:
        f.write(line)
else:
    print(line)
