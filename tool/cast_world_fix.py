#!/usr/bin/env python3
"""ZEB Player - CAST WORLD FIXER: safe, exact-text fixes for problems the cast world checks found.
Only changes a file when the exact expected code is there (otherwise it says "skipped").
Usage: python3 tool/cast_world_fix.py [--dry-run]   -> prints what it changed / skipped (one line each).
Never loosens a rule and never removes a feature."""
import sys

DRY = "--dry-run" in sys.argv
changed, skipped = [], []

# 1) DLNA TVs (many Samsung / LG / Sony / Philips) ask for these headers; without them seeking or playing can fail.
path = "lib/features/cast/cast_media_server.dart"
try:
    s = open(path, encoding="utf-8").read()
    anchor = "      res.headers.set('Content-Type', type);\n"
    add = ("      // DLNA TVs ask for these two headers (getcontentFeatures.dlna.org); several refuse to seek without them.\n"
           "      res.headers.set('transferMode.dlna.org', 'Streaming', preserveHeaderCase: true);\n"
           "      res.headers.set('contentFeatures.dlna.org',\n"
           "          'DLNA.ORG_OP=01;DLNA.ORG_CI=0;DLNA.ORG_FLAGS=01700000000000000000000000000000', preserveHeaderCase: true);\n")
    if "contentFeatures.dlna.org" in s:
        skipped.append(f"{path}: DLNA headers already present")
    elif s.count(anchor) != 1:
        skipped.append(f"{path}: Content-Type line not found exactly once - add the DLNA headers by hand")
    else:
        if not DRY:
            open(path, "w", encoding="utf-8").write(s.replace(anchor, anchor + add))
        changed.append(f"{path}: added DLNA transferMode / contentFeatures headers to media downloads")
except OSError:
    skipped.append(f"{path}: file not found")

for c in changed:
    print("CHANGED:", c)
for k in skipped:
    print("SKIPPED:", k)
print(f"cast_world_fix: {len(changed)} changed, {len(skipped)} skipped" + (" (dry run)" if DRY else ""))
