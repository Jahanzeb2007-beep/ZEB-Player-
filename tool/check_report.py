#!/usr/bin/env python3
"""Shared report builder for the ZEB check workflows (music / media / cast).

Reads  <out>/analyze.log, <out>/tests.tsv (file<TAB>exit code<TAB>log) and
build/audit/static.json (optional). Writes <out>/REPORT.md and <out>/REPORT.html and
appends the markdown to $GITHUB_STEP_SUMMARY. Writes <out>/verdict.txt = PASS or FAIL.
Never fails by itself; the workflow reads verdict.txt at the very end.
"""
import argparse, html, json, os, re

ap = argparse.ArgumentParser()
ap.add_argument("--title", required=True)
ap.add_argument("--out", required=True)
ap.add_argument("--keywords", default="", help="comma list: audit checks mentioning these belong to this area")
ap.add_argument("--libdir", default="", help="lib folder whose files are matched to test names (for 'not connected')")
ap.add_argument("--tv", action="store_true", help="draw the report as a TV screen")
a = ap.parse_args()
OUT = a.out


def read(p):
    try:
        return open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        return ""


# ---------------------------------------------------------------- analyzer
analyze = read(f"{OUT}/analyze.log")
pat = re.compile(r"^\s*(error|warning|info)\s+[\u2022-]\s+(.*?)\s+[\u2022-]\s+(\S+?):(\d+):(\d+)\s+[\u2022-]\s+(\S+)\s*$", re.M)
issues = [dict(sev=m[0], msg=m[1], file=m[2], line=m[3], code=m[5]) for m in pat.findall(analyze)]
errs = [i for i in issues if i["sev"] == "error"]
warns = [i for i in issues if i["sev"] == "warning"]
infos = [i for i in issues if i["sev"] == "info"]

# ---------------------------------------------------------------- tests
tests = []
for line in read(f"{OUT}/tests.tsv").splitlines():
    parts = line.split("\t")
    if len(parts) != 3:
        continue
    f, code, log = parts
    text = read(log)
    failed_names = list(dict.fromkeys(re.findall(r"^\d\d:\d\d \+\d+(?: ~\d+)? -\d+: (.*?) \[E\]", text, re.M)))
    load_fail = bool("Failed to load" in text or re.search(r"^\S+\.dart:\d+:\d+: Error:", text, re.M))
    reasons = []
    for l in text.splitlines():
        s = l.strip()
        if re.match(r"(Expected:|Actual:|Which:|Bad state|Null check|type '.*' is not|.*Exception:|.*Error:)", s) and s not in reasons:
            reasons.append(s)
        if len(reasons) >= 6:
            break
    last = re.findall(r"\+(\d+)(?: ~(\d+))?(?: -(\d+))?:", text)
    passed = int(last[-1][0]) if last else 0
    failed = int(last[-1][2] or 0) if last else 0
    tests.append(dict(file=f, ok=(code == "0"), passed=passed, failed=failed, names=failed_names,
                      load_fail=load_fail, reasons=reasons))
t_bad = [t for t in tests if not t["ok"]]

# ---------------------------------------------------------------- audit
try:
    checks = json.load(open("build/audit/static.json", encoding="utf-8"))["checks"]
except Exception:
    checks = []
kw = [k.strip().lower() for k in a.keywords.split(",") if k.strip()]
mine = [c for c in checks if any(k in (c["name"] + " " + c["detail"]).lower() for k in kw)] if kw else []
orphans = [c for c in mine if c["area"] == "Connected to the app" and c["status"] == "FAIL"
           and (not a.libdir or a.libdir in c["name"])]
other_bad = [c for c in mine if c["status"] != "PASS" and c not in orphans]
orphan_files = {os.path.basename(c["name"].strip("` ")).replace(".dart", "") for c in orphans}


def stem(path):
    return os.path.basename(path).replace("_test.dart", "").replace(".dart", "")


def tile_status(t):
    if not t["ok"]:
        return "fail"
    # a test file with a sibling lib file that the app never uses -> works, but not wired in
    if stem(t["file"]) in orphan_files:
        return "orphan"
    return "ok"


# ---------------------------------------------------------------- verdict
real = len(errs) + len(t_bad)
verdict = "PASS" if real == 0 else "FAIL"
open(f"{OUT}/verdict.txt", "w").write(verdict + "\n")

# ---------------------------------------------------------------- markdown
L = [f"# {a.title}\n"]
L.append("| Category | Count | मतलब |")
L.append("|---|---|---|")
L.append(f"| A. असली errors (analyzer error + फेल/न चलने वाले tests) | **{real}** | ज़रूर ठीक करें |")
L.append(f"| B. Warnings | **{len(warns)}** | ठीक करने लायक, crash नहीं |")
L.append(f"| C. Hints | {len(infos)} | छोटे सुझाव |")
L.append(f"| D. ऐप से जुड़ी नहीं | **{len(orphans)}** | bug नहीं, wiring बाकी |")
L.append(f"| E. दूसरे checks | {len(other_bad)} | नीचे देखें |")
L.append(f"| Tests | {sum(t['passed'] for t in tests)} पास / {sum(t['failed'] for t in tests)} फेल | {len(tests)} फाइलें |\n")
L.append("**नतीजा: " + ("✅ कोई error नहीं मिला" if real == 0 else "❌ गड़बड़ मिली, नीचे list देखें") + "**\n")

L.append("## A. असली errors\n")
if not errs and not t_bad:
    L.append("कोई नहीं.\n")
for i in errs:
    L.append(f"- `{i['file']}:{i['line']}` - {i['msg']} ({i['code']})")
for t in t_bad:
    why = "फाइल load ही नहीं हुई (compile error)" if t["load_fail"] else f"{t['failed']} test फेल"
    L.append(f"- **TEST** `{t['file']}` - {why}")
    for n in t["names"]:
        L.append(f"  - फेल हुआ: {n}")
    for r in t["reasons"]:
        L.append(f"  - वजह: `{r[:200]}`")
L.append("")
L.append("## B. Warnings\n")
if not warns:
    L.append("कोई नहीं.\n")
for i in warns[:80]:
    L.append(f"- `{i['file']}:{i['line']}` - {i['msg']} ({i['code']})")
L.append("")
L.append("## C. Hints (गिनती)\n")
by = {}
for i in infos:
    by[i["code"]] = by.get(i["code"], 0) + 1
if not by:
    L.append("कोई नहीं.\n")
for k, v in sorted(by.items(), key=lambda kv: -kv[1])[:15]:
    L.append(f"- {k}: {v}")
L.append("")
L.append("## D. ऐप से जुड़ी नहीं\n")
if not orphans:
    L.append("सब जुड़ी हैं.\n")
for c in orphans:
    L.append(f"- `{c['name']}`")
L.append("")
L.append("## E. दूसरे checks\n")
if not other_bad:
    L.append("कोई नहीं.\n")
for c in other_bad:
    L.append(f"- [{c['status']}] {c['area']} / `{c['name']}` - {c['detail'][:200]}")
L.append("")
L.append("## हर feature का हाल (test फाइल के हिसाब से)\n")
L.append("| | Test file | पास | फेल |")
L.append("|---|---|---|---|")
icon = {"ok": "OK", "fail": "FAIL", "orphan": "OK (ऐप से जुड़ा नहीं)"}
for t in tests:
    L.append(f"| {icon[tile_status(t)]} | `{t['file']}` | {t['passed']} | {t['failed']} |")
md = "\n".join(L) + "\n"
open(f"{OUT}/REPORT.md", "w", encoding="utf-8").write(md)
sm = os.environ.get("GITHUB_STEP_SUMMARY")
if sm:
    open(sm, "a", encoding="utf-8").write(md)

# ---------------------------------------------------------------- html
colors = {"ok": "#1faa59", "fail": "#e5484d", "orphan": "#f5a524"}
tiles = []
for t in tests:
    s = tile_status(t)
    name = stem(t["file"]).replace("_", " ")
    sub = (f"{t['passed']} पास" if s != "fail" else (f"{t['failed']} फेल" if not t["load_fail"] else "load नहीं हुई"))
    if s == "orphan":
        sub += " · जुड़ी नहीं"
    tiles.append(f'<div class="tile" style="border-color:{colors[s]}"><b style="color:{colors[s]}">'
                 f'{"✔" if s == "ok" else ("●" if s == "orphan" else "✖")}</b> {html.escape(name)}'
                 f'<small>{html.escape(sub)}</small></div>')
head = ("✅ सब ठीक" if real == 0 else f"❌ {real} गड़बड़")
page = f"""<!doctype html><html lang="hi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(a.title)}</title><style>
body{{margin:0;background:#111;color:#eee;font-family:system-ui,sans-serif;padding:12px}}
h1{{font-size:18px;margin:4px 0 10px}}
.tv{{background:#000;border:10px solid #2b2b2f;border-radius:18px;padding:12px;box-shadow:0 8px 30px #000;max-width:1100px;margin:auto}}
.tv .bar{{display:flex;justify-content:space-between;font-size:13px;color:#9aa;margin-bottom:8px}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:8px}}
.tile{{border:2px solid;border-radius:10px;padding:8px;background:#16181d;font-size:13px;display:flex;flex-direction:column;gap:2px}}
small{{color:#9aa}}
.stand{{height:10px;width:30%;margin:0 auto;background:#2b2b2f;border-radius:0 0 8px 8px}}
.sum{{max-width:1100px;margin:12px auto;font-size:13px;color:#cbd}}
</style><body>
<div class="tv"><div class="bar"><span>{html.escape(a.title)}</span><span>{head}</span></div>
<div class="grid">{''.join(tiles) or '<div class="tile">कोई test नहीं चला</div>'}</div></div><div class="stand"></div>
<div class="sum">Analyzer: {len(errs)} error · {len(warns)} warning · {len(infos)} hint &nbsp;|&nbsp;
Tests: {sum(t['passed'] for t in tests)} पास / {sum(t['failed'] for t in tests)} फेल &nbsp;|&nbsp; जुड़ी नहीं: {len(orphans)}<br>
हरा = ठीक · पीला = ठीक है पर ऐप से जुड़ा नहीं · लाल = फेल</div></body></html>"""
open(f"{OUT}/REPORT.html", "w", encoding="utf-8").write(page)
print("verdict:", verdict, "| errors:", len(errs), "warnings:", len(warns), "failed test files:", len(t_bad), "orphans:", len(orphans))
