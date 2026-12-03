#!/usr/bin/env python3
"""ZEB Player - builds the STREAMING CHECK summary + the one final verdict from the files the workflow wrote.

Usage: python3 tool/streaming_check_report.py [streaming_report]
Writes STREAMING_REPORT.md and verdict.txt (OK / NOT OK) into that folder, appends the report to the
GitHub step summary, and exits 1 when anything is wrong.

Every check must be green for the verdict to be OK. A check that did not run counts as NOT green.
"""
import json, os, re, sys

STRICT_PATHS = ("lib/features/streaming/", "test/features/streaming/", "tool/streaming_", "tool/test_streaming_", "tool/security_samples", "tool/compliance_samples")
SEV = re.compile(r"^\s*(error|warning|info)\b", re.I)
PATH = re.compile(r"([\w./\\-]+\.dart):(\d+):(\d+)")


def read(rep, name, default=""):
    try:
        with open(os.path.join(rep, name), encoding="utf-8", errors="replace") as f:
            return f.read()
    except FileNotFoundError:
        return default


def code(rep, name):
    return read(rep, name, "missing").strip()


def parse_analyzer(text):
    """(strict_findings, other_errors, ran). strict = any severity inside the streaming files; other = errors elsewhere."""
    strict, other = [], []
    for line in text.splitlines():
        m = SEV.match(line)
        if not m:
            continue
        sev = m.group(1).lower()
        p = PATH.search(line)
        path = p.group(1).replace("\\", "/") if p else ""
        if any(s in path for s in STRICT_PATHS):
            strict.append((sev, line.strip()))
        elif sev == "error":
            other.append((sev, line.strip()))
    return strict, other, "Analyzing" in text


def parse_tests(raw):
    suites, tests = {}, {}
    for line in raw.splitlines():
        try:
            e = json.loads(line)
        except Exception:
            continue
        t = e.get("type")
        if t == "suite":
            suites[e["suite"]["id"]] = e["suite"].get("path", "")
        elif t == "testStart":
            tt = e["test"]
            tests[tt["id"]] = {"name": tt["name"], "suite": tt.get("suiteID"), "result": None, "error": ""}
        elif t == "testDone":
            r = tests.get(e["testID"])
            if r is not None:
                r["result"] = e.get("result")
                r["hidden"] = e.get("hidden", False)
        elif t == "error":
            r = tests.get(e["testID"])
            if r is not None:
                r["error"] = (e.get("error") or "")[:300].replace("\n", " ")
    shown = [r for r in tests.values() if (not r.get("hidden") or r["name"].startswith("loading "))]
    shown = [r for r in shown if r["name"] != "" and r["result"] is not None]
    shown = [r for r in shown if not r["name"].startswith("loading ") or r["result"] != "success"]
    return suites, shown


def parse_coverage(lcov):
    """{file: (hit, found)} for lib/features/streaming."""
    out, cur = {}, None
    for line in lcov.splitlines():
        if line.startswith("SF:"):
            cur = line[3:].replace("\\", "/")
            if "lib/features/streaming/" not in cur:
                cur = None
            else:
                out[cur] = [0, 0]
        elif cur and line.startswith("LH:"):
            out[cur][0] = int(line[3:] or 0)
        elif cur and line.startswith("LF:"):
            out[cur][1] = int(line[3:] or 0)
    return {k: tuple(v) for k, v in out.items()}


def build(rep):
    py_ok = code(rep, "py_tests.code") == "0" and code(rep, "compliance_samples.code") == "0"
    py_tail = [l for l in read(rep, "py_tests.log").splitlines() if l.startswith(("Ran ", "OK", "FAILED"))]
    py_fail = [l.strip() for l in read(rep, "py_tests.log").splitlines() if l.startswith(("FAIL:", "ERROR:"))]

    sec_ok = code(rep, "security.code") == "0"
    sec_rows = []
    try:
        sec_rows = json.load(open(os.path.join(rep, "security", "security.json"), encoding="utf-8"))["rows"]
    except Exception:
        pass
    sec_fail = [r for r in sec_rows if r["status"] == "FAIL"]
    sec_warn = [r for r in sec_rows if r["status"] == "WARN"]
    sec_pass = [r for r in sec_rows if r["status"] == "PASS"]
    sec_ok = sec_ok and bool(sec_rows) and not sec_fail

    fix_fixed = read(rep, "fix/fixed_count.txt", "?").strip()
    fix_human = read(rep, "fix/human_count.txt", "?").strip()
    fix_ok = fix_fixed == "0" and fix_human == "0"

    az = read(rep, "analyze.log")
    strict, other, az_ran = parse_analyzer(az)
    az_ok = az_ran and not strict and not other

    suites, shown = parse_tests(read(rep, "tests.json"))
    t_pass = sum(1 for r in shown if r["result"] == "success")
    t_fail = [r for r in shown if r["result"] != "success"]
    tests_ok = code(rep, "tests.code") == "0" and not t_fail and len(shown) > 0
    cov = parse_coverage(read(rep, "lcov.info"))

    sc = read(rep, "selfcheck.md")
    sc_pass = len(re.findall(r"^\| PASS ", sc, flags=re.M))
    sc_fail = len(re.findall(r"^\| \*\*FAIL\*\* ", sc, flags=re.M))
    sc_ok = code(rep, "selfcheck.code") == "0" and sc_fail == 0 and sc_pass > 0

    ch = read(rep, "channels.md")
    ch_ok = code(rep, "channels.code") == "0"
    ch_head = (re.search(r"^## Channel list check: (.*)$", ch, flags=re.M) or [None, "did not run"])[1]

    gates = read(rep, "gates.md")
    g_head = gates.splitlines()[0] if gates else "did not run"
    g_ok = bool(gates) and "0 छिपे रहेंगे" in g_head

    checks = [
        ("0a. Python tests (छँटाई, सिक्योरिटी, तीन गेट, fixer)", py_ok, " | ".join(py_tail) or "did not run"),
        ("0b. Security + कानूनी जाँच", sec_ok, f"{len(sec_pass)} पास, {len(sec_fail)} फेल, {len(sec_warn)} चेतावनी"),
        ("0c. Fixer dry-run (अपने आप ठीक होने लायक कुछ बचा?)", fix_ok, f"{fix_fixed} ठीक होने लायक, {fix_human} हाथ से"),
        ("1. Analyzer (error + warning + info)", az_ok, f"स्ट्रीमिंग फाइलों में {len(strict)} नुक्ते, बाकी जुड़ी फाइलों में {len(other)} error"),
        ("2. Unit tests", tests_ok, f"{t_pass} पास, {len(t_fail)} फेल"),
        ("3. Self-check (हर फंक्शन असल में चला)", sc_ok, f"{sc_pass} पास, {sc_fail} फेल"),
        ("4. Channel list (नियम + अभी चल रहे हैं)", ch_ok, ch_head),
        ("4b. तीन गेट (लाइसेंस / पब्लिक-ओपन / कानूनी)", g_ok, g_head),
    ]
    overall = all(ok for _, ok, _ in checks)
    mark = lambda ok: "✅ ठीक" if ok else "❌ गड़बड़"

    out = ["# ZEB Player - स्ट्रीमिंग की जाँच", ""]
    out.append("## आख़िरी फ़ैसला: " + ("✅ **OK** — स्ट्रीमिंग में कोई गड़बड़ नहीं मिली" if overall else
               "❌ **NOT OK** — नीचे देखिए कहाँ गड़बड़ है. जो अपने आप ठीक हो सकता है उसके लिए Actions > \"ZEB Player - STREAMING FIXER\" चलाइए"))
    out += ["", "| जाँच | नतीजा | ब्योरा |", "|---|---|---|"]
    out += [f"| {n} | {mark(ok)} | {d.replace('|', '/')} |" for n, ok, d in checks]
    out.append("")
    if py_fail:
        out += ["## फेल हुए Python tests", ""] + [f"- `{l}`" for l in py_fail[:40]] + [""]
    if sec_fail:
        out += ["## Security / कानूनी जाँच के FAIL", ""] + [f"- **{r['area']}**: {r['item']} — {r['note']}" for r in sec_fail[:60]] + [""]
    if sec_warn:
        out += ["## चेतावनियाँ", ""] + [f"- **{r['area']}**: {r['item']} — {r['note']}" for r in sec_warn[:20]] + [""]
    if not fix_ok:
        out += ["## Fixer क्या ठीक करेगा", "", read(rep, "fix/FIX_REPORT.md", "_(रिपोर्ट नहीं मिली)_"), ""]
    if strict or other:
        out += ["## Analyzer के नुक्ते", ""]
        out += [f"- `{l.replace('`', chr(39))}`" for _, l in (strict + other)[:60]] + [""]
    if t_fail:
        out += ["## फेल हुए Flutter tests", ""]
        for r in t_fail:
            out.append(f"- **{os.path.basename(suites.get(r['suite'], ''))}**: {r['name']}  \n  `{r['error']}`")
        out.append("")
    out += ["## 4b. हर चैनल के तीन गेट", "", gates or "_नहीं चला_", ""]
    if cov:
        hit = sum(h for h, _ in cov.values()); found = sum(f for _, f in cov.values())
        out += ["## Coverage (टेस्ट ने कितना कोड छुआ, सिर्फ़ जानकारी)", "",
                f"कुल: **{(100 * hit // found) if found else 0}%** ({hit}/{found} लाइनें)", "", "| फाइल | % |", "|---|---|"]
        for k in sorted(cov):
            h, f = cov[k]
            out.append(f"| {os.path.basename(k)} | {(100 * h // f) if f else 100}% |")
        out.append("")
    out += ["## 3. Self-check: हर फंक्शन का हाल", "",
            sc.replace("## Streaming self-check", "**Streaming self-check**", 1) if sc else "_नहीं चला (selfcheck.err देखिए)_", ""]
    out += ["## 2. हर Flutter unit test", "", "| नतीजा | फाइल | test |", "|---|---|---|"]
    for r in sorted(shown, key=lambda r: (suites.get(r["suite"], ""), r["name"])):
        out.append(f"| {'PASS' if r['result'] == 'success' else '**FAIL**'} | {os.path.basename(suites.get(r['suite'], ''))} | {r['name'].replace('|', '/')} |")
    out += ["", "## 4. Channel list", "", ch or "_नहीं चला (channels.err देखिए)_", ""]
    out += ["## ईमानदार सीमा", "",
            "यह जाँच बताती है कि नियम सही चल रहे हैं और कोई ज्ञात गड़बड़ नहीं. यह '100% वायरस-मुक्त' या 'कानूनी तौर पर 100% सुरक्षित' की "
            "गारंटी नहीं है: कोई स्क्रिप्ट कॉपीराइट का फ़ैसला नहीं कर सकती. 'लाइसेंस' का मतलब है कि किसी इंसान ने broadcaster को "
            "official_broadcasters.json में रखा है और बाकी सब (stream, proof page, blocklist, सिक्योरिटी) मशीन ने जाँचा. "
            "ऐप को स्टोर पर डालने से पहले किसी वकील से यह सूची एक बार ज़रूर दिखवाइए.", ""]
    return "\n".join(out), overall


def main(argv=None):
    rep = (argv or sys.argv[1:] or ["streaming_report"])[0]
    os.makedirs(rep, exist_ok=True)
    md, overall = build(rep)
    with open(os.path.join(rep, "STREAMING_REPORT.md"), "w", encoding="utf-8") as f:
        f.write(md)
    with open(os.path.join(rep, "verdict.txt"), "w", encoding="utf-8") as f:
        f.write("OK" if overall else "NOT OK")
    summ = os.environ.get("GITHUB_STEP_SUMMARY")
    if summ:
        with open(summ, "a", encoding="utf-8") as f:
            f.write(md + "\n")
    print("\n".join(md.splitlines()[:14]))
    return 0 if overall else 1


if __name__ == "__main__":
    sys.exit(main())
