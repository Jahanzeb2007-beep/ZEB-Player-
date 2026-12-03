#!/usr/bin/env python3
"""Reads every cell-*.json and writes the Android-version tick table (markdown). Exit 1 if any cell that ran failed."""
import json
import sys
from pathlib import Path

ANDROID = {21: "5.0", 22: "5.1", 23: "6", 24: "7", 25: "7.1", 26: "8", 27: "8.1", 28: "9", 29: "10", 30: "11",
           31: "12", 32: "12L", 33: "13", 34: "14", 35: "15", 36: "16", 37: "17"}
TIER = ["nano", "low", "mid", "high", "flagship"]

cells = []
for p in sorted(Path(sys.argv[1]).rglob("cell-*.json")):
    cells.append(json.loads(p.read_text()))
cells.sort(key=lambda c: (c["api"], c["ram_cfg"], c["cores_cfg"]))

lines = ["## Emulator matrix: the real app code on every Android version\n",
         "✅ all checks passed   ❌ a check failed   ⚪ not run (emulator image or boot problem, not a code failure)\n",
         "| | Android | API | RAM set | cores set | RAM seen | cores seen | engine | tier | tier now | score | bench | agree | note |",
         "|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|---|"]
failed = ran = skipped = 0
for c in cells:
    if not c["ran"]:
        icon = "⚪"; skipped += 1
    elif c["passed"]:
        icon = "✅"; ran += 1
    else:
        icon = "❌"; ran += 1; failed += 1
    r = c.get("result", {})
    tier = TIER[int(r["tier"])] if r.get("tier", "").isdigit() and int(r["tier"]) < 5 else "-"
    eff = TIER[int(r["eff"])] if r.get("eff", "").isdigit() and int(r["eff"]) < 5 else "-"
    lines.append(f"| {icon} | {ANDROID.get(c['api'], '?')} | {c['api']} | {c['ram_cfg']} MB | {c['cores_cfg']} | "
                 f"{r.get('ram', '-')} | {r.get('cores', '-')} | {r.get('source', '-')} | {tier} | {eff} | "
                 f"{r.get('score', '-')} | {r.get('bench', '-')} | {c.get('agree') or '-'} | {c.get('note', '')[:90]} |")

lines.append("")
lines.append(f"**{ran - failed} of {ran} emulator runs passed**" + (f", {skipped} could not start" if skipped else "") + ".")
covered = sorted({c["api"] for c in cells if c["ran"] and c["passed"]})
lines.append(f"Android versions verified: {', '.join(ANDROID.get(a, str(a)) for a in covered) or 'none'}")
text = "\n".join(lines) + "\n"
print(text)
Path("matrix-summary.md").write_text(text)
if ran == 0:
    print('NO emulator ran at all: nothing was verified')
sys.exit(1 if (failed or ran == 0) else 0)
