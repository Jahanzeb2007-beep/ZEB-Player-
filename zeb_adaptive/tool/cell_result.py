#!/usr/bin/env python3
"""Turns the logs of one emulator cell into cell-<name>.json for the summary table."""
import json
import re
import sys
from pathlib import Path

name, api, ram, cores, out_dir = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), Path(sys.argv[5])
ws = Path(".")


def read(p):
    f = ws / p
    return f.read_text(errors="replace") if f.exists() else ""


gradle_exit_txt = read("gradle-exit.txt").strip()
gradle_out = read("gradle-out.txt")
logcat = read("zeb-logcat.txt")

cell = {"name": name, "api": api, "ram_cfg": ram, "cores_cfg": cores, "ran": False, "passed": False,
        "tests": 0, "failures": 0, "result": {}, "agree": "", "gov": "", "selftest": "", "note": ""}

if gradle_exit_txt == "":
    cell["note"] = "emulator or build did not start"
else:
    cell["ran"] = True
    cell["passed"] = gradle_exit_txt == "0"
    m = re.search(r"(\d+) tests? completed, (\d+) failed", gradle_out)
    if m:
        cell["tests"], cell["failures"] = int(m.group(1)), int(m.group(2))
    elif cell["passed"]:
        cell["tests"] = 7
    if not cell["passed"]:
        fails = re.findall(r"^(.*(?:FAILED|AssertionError|Exception).*)$", gradle_out, re.M)
        cell["note"] = (fails[0][:200] if fails else "see gradle-out.txt in the artifact")

r = re.search(r"ZEBRESULT (.*)", logcat)
if r:
    cell["result"] = dict(kv.split("=", 1) for kv in r.group(1).split() if "=" in kv)
a = re.search(r"ZEBAGREE (.*)", logcat)
if a:
    cell["agree"] = a.group(1).strip()
g = re.search(r"ZEBGOV (.*)", logcat)
if g:
    cell["gov"] = g.group(1).strip()
s = re.search(r"ZEBSELFTEST (.*)", logcat)
if s:
    cell["selftest"] = s.group(1).strip()

out_dir.mkdir(parents=True, exist_ok=True)
(out_dir / f"cell-{name}.json").write_text(json.dumps(cell, indent=1))
print(json.dumps(cell, indent=1))
