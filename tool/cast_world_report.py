#!/usr/bin/env python3
"""ZEB Player - turns build/cast_world/*.json into CAST_WORLD_REPORT.md (+ .html, one tile per TV).
Usage: python3 tool/cast_world_report.py --title "..." --out cast_world_report [--fail-on-warn]
Exit code 1 when any row has status 'fail' (or 'warn' with --fail-on-warn)."""
import argparse, collections, glob, html, json, os, sys

ap = argparse.ArgumentParser()
ap.add_argument("--title", default="Cast world check")
ap.add_argument("--out", default="cast_world_report")
ap.add_argument("--fail-on-warn", action="store_true")
a = ap.parse_args()
os.makedirs(a.out, exist_ok=True)

rows = []
for f in sorted(glob.glob("build/cast_world/*.json")):
    try:
        rows += json.load(open(f, encoding="utf-8"))
    except Exception as e:  # a broken file is itself a failure
        rows.append({"tv": "report", "check": f, "status": "fail", "detail": f"unreadable json: {e}"})

by_tv = collections.defaultdict(list)
for r in rows:
    by_tv[r["tv"]].append(r)
count = collections.Counter(r["status"] for r in rows)

def tv_status(rs):
    s = {r["status"] for r in rs}
    return "fail" if "fail" in s else "warn" if "warn" in s else "ok"

tvs = {t: tv_status(rs) for t, rs in by_tv.items()}
tcount = collections.Counter(tvs.values())

# group identical findings so the report stays readable
def key(r):
    c = r["check"]
    for sep in (" mp4", " mkv", " webm", " avi", " ", ):
        pass
    return (r["status"], r["check"].split(" ")[0], r["detail"][:160])

groups = collections.OrderedDict()
for r in rows:
    if r["status"] == "ok":
        continue
    groups.setdefault((r["status"], r["detail"][:200]), []).append(r)

L = [f"# {a.title}", "",
     f"- Virtual TVs / clients tested: **{len(by_tv)}**  (OK {tcount['ok']}, findings {tcount['warn']}, FAILED {tcount['fail']})",
     f"- Checks run: **{len(rows)}**  (ok {count['ok']}, warn {count['warn']}, fail {count['fail']})", "",
     "> fail = the app is wrong or crashed. warn = a finding: the app may not work on a real TV of that kind.",
     "> This is a simulation of TV behaviour on GitHub, not a real TV with a real decoder. Test a few real TVs at the end.", ""]
for status, title in (("fail", "FAILED (fix these first)"), ("warn", "FINDINGS (may break on real TVs)")):
    gs = [(k, v) for k, v in groups.items() if k[0] == status]
    if not gs:
        continue
    L += [f"## {title}", ""]
    for (st, detail), rs in sorted(gs, key=lambda kv: -len(kv[1])):
        tvset = sorted({r["tv"] for r in rs})
        L += [f"- **{rs[0]['check']}** - {detail}", f"  - on {len(tvset)} TV(s): " + ", ".join(tvset[:12]) + (" ..." if len(tvset) > 12 else "")]
    L.append("")
L += ["## Per TV", "", "| TV | result | checks | problems |", "|---|---|---|---|"]
for t in sorted(by_tv):
    rs = by_tv[t]
    bad = [r for r in rs if r["status"] != "ok"]
    L.append(f"| {t} | {tvs[t]} | {len(rs)} | {len(bad)} |")
open(os.path.join(a.out, "CAST_WORLD_REPORT.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")

colour = {"ok": "#1f9d55", "warn": "#d69e2e", "fail": "#d64545"}
H = [f"<html><meta charset='utf-8'><title>{html.escape(a.title)}</title><body style='font-family:sans-serif;background:#111;color:#eee'>",
     f"<h2>{html.escape(a.title)}</h2><div style='display:flex;flex-wrap:wrap;gap:8px'>"]
for t in sorted(by_tv):
    tip = html.escape("; ".join(f"{r['check']}: {r['detail']}" for r in by_tv[t] if r["status"] != "ok")[:600])
    H.append(f"<div title=\"{tip}\" style='width:150px;padding:8px;border-radius:8px;background:{colour[tvs[t]]};color:#000;font-size:12px'>{html.escape(t)}<br><b>{tvs[t].upper()}</b></div>")
H.append("</div></body></html>")
open(os.path.join(a.out, "CAST_WORLD_REPORT.html"), "w", encoding="utf-8").write("".join(H))

summary = os.environ.get("GITHUB_STEP_SUMMARY")
if summary:
    open(summary, "a", encoding="utf-8").write("\n".join(L[:80]) + "\n")
verdict = "FAIL" if count["fail"] or not rows or (a.fail_on_warn and count["warn"]) else "PASS"
open(os.path.join(a.out, "verdict.txt"), "w").write(verdict)
print(f"{a.title}: {verdict} | TVs {len(by_tv)} | ok {count['ok']} warn {count['warn']} fail {count['fail']}")
sys.exit(0 if verdict == "PASS" else 1)
