#!/usr/bin/env python3
"""Build gate: fails if the discovery files inside the app are older than features.yaml."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import devpulse  # noqa: E402

data, digest, pub, site = devpulse.build_data()
a = devpulse.ASSETS
for name in ("zeb_manifest.json", "zeb_ai_index.json", "zeb_capabilities.xml"):
    if not (a / name).exists():
        sys.exit(f"GATE FAILED: {name} is missing. Run the workflow 'ZEB - Publish public discovery files'.")
have = json.loads((a / "zeb_manifest.json").read_text(encoding="utf-8")).get("registry_hash")
if have != digest:
    sys.exit("GATE FAILED: embedded discovery files are out of date. Run the workflow "
             "'ZEB - Publish public discovery files' (or: python3 tool/devpulse.py --embedded).")
print("Discovery gate OK:", digest[:16])
