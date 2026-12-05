#!/usr/bin/env python3
"""ZEB Player - static wiring audit (no phone, no emulator, no Flutter needed).

Answers, from the code itself: "is this only written in code, or is it really connected?"
Writes build/audit/static.json and build/audit/static.md. Exit code is always 0 (the workflow
reads the JSON); a check that cannot be sure says WARN, never a fake PASS.
"""
import json, os, re, sys
from collections import defaultdict

ROOT = os.getcwd()
LIB = os.path.join(ROOT, "lib")
KT_DIRS = [os.path.join(ROOT, "android_overrides"),
           os.path.join(ROOT, "zeb_adaptive", "kotlin")]   # copied into the app by tool/prepare_android.py
OUT = os.path.join(ROOT, "build", "audit")
os.makedirs(OUT, exist_ok=True)

def read(p):
    try:
        return open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        return ""

def walk(base, exts):
    for d, _, fs in os.walk(base):
        if "/.git" in d or "/build" in d:
            continue
        for f in fs:
            if f.endswith(exts):
                yield os.path.join(d, f)

dart = {os.path.relpath(p, ROOT): read(p) for p in walk(LIB, (".dart",))}
kt = {}
for b in KT_DIRS:
    for p in walk(b, (".kt",)):
        kt[os.path.relpath(p, ROOT)] = read(p)
manifest_paths = [p for b in KT_DIRS for p in walk(b, ("AndroidManifest.xml",))]
manifest = "\n".join(read(p) for p in manifest_paths)

def strip_comments(s):
    """Remove // and /* */ comments but leave string contents alone (Kotlin has "audio/*")."""
    out, i, n = [], 0, len(s)
    while i < n:
        c = s[i]
        if s.startswith('"""', i) or s.startswith("'''", i):
            q = s[i:i+3]; j = s.find(q, i + 3); j = n if j < 0 else j + 3
            out.append(s[i:j]); i = j
        elif c in "\"'":
            j = i + 1
            while j < n and s[j] != c and s[j] != "\n":
                j += 2 if s[j] == "\\" else 1
            out.append(s[i:j+1]); i = j + 1
        elif s.startswith("//", i):
            j = s.find("\n", i); i = n if j < 0 else j
        elif s.startswith("/*", i):
            j = s.find("*/", i + 2); i = n if j < 0 else j + 2
        else:
            out.append(c); i += 1
    return "".join(out)

dart_nc = {k: strip_comments(v) for k, v in dart.items()}
kt_nc = {k: strip_comments(v) for k, v in kt.items()}

icon = {"PASS": "✅", "WARN": "⚠️", "FAIL": "❌"}
checks = []   # {area, name, status(PASS|FAIL|WARN), detail}
def add(area, name, status, detail=""):
    checks.append({"area": area, "name": name, "status": status, "detail": detail})

# ---------------------------------------------------------------- 3. orphan files
imp_re = re.compile(r"""(?:import|export|part)\s+['"]([^'"]+)['"]""")
def resolve(frm, target):
    if target.startswith("dart:") or (target.startswith("package:") and not target.startswith("package:zeb_player/")):
        return None
    if target.startswith("package:zeb_player/"):
        return os.path.normpath("lib/" + target[len("package:zeb_player/"):])
    return os.path.normpath(os.path.join(os.path.dirname(frm), target))
graph = {f: {r for t in imp_re.findall(s) if (r := resolve(f, t)) in dart} for f, s in dart.items()}
seen, stack = set(), ["lib/main.dart"]
while stack:
    n = stack.pop()
    if n in seen or n not in dart: continue
    seen.add(n); stack.extend(graph.get(n, ()))
orphans = sorted(f for f in dart if f not in seen and not f.endswith((".g.dart", ".freezed.dart")))

# ---------------------------------------------------------------- 1. channels
dart_channels = defaultdict(set)   # channel -> methods called from Dart
channel_files = defaultdict(set)
var_re = re.compile(r"(?:static\s+)?(?:const|final)\s+(?:MethodChannel\s+)?(\w+)\s*=\s*(?:const\s+)?MethodChannel\(\s*'([^']+)'")
for f, s in dart_nc.items():
    vars_ = {m.group(1): m.group(2) for m in var_re.finditer(s)}
    inline = re.finditer(r"MethodChannel\(\s*'([^']+)'\s*\)\s*\.invokeMethod(?:<[^>]*>)?\(\s*'(\w+)'", s)
    for m in inline:
        dart_channels[m.group(1)].add(m.group(2))
    for v, ch in vars_.items():
        dart_channels[ch]  # make sure channel is known even with no calls
        for m in re.finditer(r"\b%s\s*\.invokeMethod(?:<[^>]*>)?\(\s*'(\w+)'" % re.escape(v), s):
            dart_channels[ch].add(m.group(1))
    if len(vars_) == 1:   # a method call through some helper in a single-channel file
        ch = next(iter(vars_.values()))
        for m in re.finditer(r"\binvokeMethod(?:<[^>]*>)?\(\s*'(\w+)'", s):
            dart_channels[ch].add(m.group(1))
    for m in re.finditer(r"EventChannel\(\s*'([^']+)'", s):
        dart_channels[m.group(1)]
    for m in re.finditer(r"(?:Method|Event)Channel\(\s*'([^']+)'", s):
        channel_files[m.group(1)].add(f)

kt_all = "\n".join(kt_nc.values())
kt_handlers = {}
for f, s in kt_nc.items():
    for m in re.finditer(r"MethodChannel\([^)]*?\"(zeb/[\w/]+)\"", s):
        kt_handlers.setdefault(m.group(1), set()).add(f)
for ch in sorted(dart_channels):
    reg = ch in kt_all
    only_orphans = channel_files[ch] and all(f in orphans for f in channel_files[ch])
    if not reg:
        add("Native bridge", f"channel {ch}", "WARN" if only_orphans else "FAIL",
            "no Kotlin code registers it; only code the app never uses calls it (Cast v2 is not wired yet)" if only_orphans
            else "Dart uses this channel but no Kotlin code registers it")
        continue
    methods = sorted(dart_channels[ch])
    missing = [m for m in methods if not re.search(r'"%s"' % re.escape(m), kt_all)]
    if missing:
        add("Native bridge", f"channel {ch}", "FAIL", "Dart calls methods Kotlin does not handle: " + ", ".join(missing))
    else:
        add("Native bridge", f"channel {ch}", "PASS", f"{len(methods)} method(s) called, all have a Kotlin handler")
# Kotlin handlers that Dart never calls (written but unused)
for ch in sorted(kt_handlers):
    if ch not in dart_channels:
        add("Native bridge", f"channel {ch} (Kotlin side)", "WARN", "Kotlin registers it but Dart never uses it")

# ---------------------------------------------------------------- 2. settings keys
consts = {}
for f, s in dart_nc.items():
    for m in re.finditer(r"(?:static\s+)?const\s+(?:String\s+)?(\w+)\s*=\s*'([^']+)'", s):
        consts.setdefault(m.group(1), m.group(2))
for m in re.finditer(r"(?:static\s+)?const\s+String\s+(\w+)\s*=\s*\n?\s*'([^']+)'", "\n".join(dart_nc.values())):
    consts.setdefault(m.group(1), m.group(2))
reads, writes = defaultdict(set), defaultdict(set)
dyn_write_files = set()
arg = r"\(\s*(?:[A-Za-z_]\w*\.)*([A-Za-z_]\w*|'[^']+')"
for f, s in dart_nc.items():
    for kind, store in (("get", reads), ("set", writes), ("remove", writes)):
        for m in re.finditer(r"\.%s(?:Bool|String|Int|Double|StringList)?%s" % (kind, arg), s):
            if kind == "get" and not re.search(r"\.get(Bool|String|Int|Double|StringList)\s*\(", s[m.start():m.end()+1]):
                continue
            tok = m.group(1)
            if kind != "get" and tok in ("key", "k", "name", "id", "prefKey", "pref"):
                dyn_write_files.add(f)   # generic variable name = shared helper, key given by the caller
                continue
            key = tok.strip("'") if tok.startswith("'") else consts.get(tok)
            if key:
                store[key].add(f)
            elif kind != "get" and not tok.startswith("'"):
                dyn_write_files.add(f)   # key comes from a variable (shared helper)
for k in sorted(set(reads) | set(writes)):
    if re.search(r"[A-Z].*-|\$|^SOAP|[ :]|\.dlna\.org$|^[a-z0-9]{20,}$", k):   # HTTP headers (contentFeatures.dlna.org ...), alphabets, map keys: not settings
        continue
    r, w = k in reads, k in writes
    if r and not w:
        lit = "'%s'" % k
        if any(lit in dart_nc[f] for f in dyn_write_files):
            w = True   # saved through a helper like sw(title, 'key', ...) -> setBool(key, v)
    if r and w:
        add("Settings storage", f"setting '{k}'", "PASS", "saved and read back")
    elif w and not r:
        add("Settings storage", f"setting '{k}'", "WARN" if re.search(r"_bad$|_tmp$|_flag$", k) else "FAIL",
            "SAVED but never READ - changing it does nothing")
    else:
        add("Settings storage", f"setting '{k}'", "WARN", "read but never saved from the app (always default)")

_tests_text = "\n".join(read(p) for p in walk(os.path.join(ROOT, "test"), (".dart",)))
for f in orphans:
    tested = os.path.basename(f) in _tests_text
    add("Connected to the app", f, "FAIL",
        "code + test exist, but the app never uses it (cannot run for the user)" if tested
        else "file exists, no test, and the app never uses it (dead code)")
add("Connected to the app", "all Dart files reachable from main.dart", "PASS" if not orphans else "FAIL",
    f"{len(seen)} of {len(dart)} files are connected; {len(orphans)} orphan(s)")


# ---------------------------------------------------------------- 4. stubs / unfinished
stub_pat = re.compile(r"(?://|/\*|#)\s*TODO\b|\bFIXME\b|UnimplementedError|NotImplementedError|not implemented|\bplaceholders? in this build|is supplied by", re.I)
for src in (dart, kt):
    for f, s in src.items():
        for i, line in enumerate(s.splitlines(), 1):
            if stub_pat.search(line):
                add("Unfinished code", f"{f}:{i}", "WARN", line.strip()[:140])

# ---------------------------------------------------------------- 5. manifest <-> Kotlin
comp = re.findall(r'<(?:service|receiver|activity|provider)[^>]*android:name="([^"]+)"', manifest)
kt_classes = set()
for s in kt_nc.values():
    kt_classes |= set(re.findall(r"\bclass\s+(\w+)", s))
for c in sorted(set(comp)):
    short = c.split(".")[-1]
    if short in ("MainActivity",) or c.startswith(("androidx.", "io.flutter.", "com.google.", "com.ryanheise")):
        continue
    add("Android setup", f"manifest component {short}", "PASS" if short in kt_classes else "FAIL",
        "" if short in kt_classes else "declared in AndroidManifest.xml but no Kotlin class with this name")
def _implementers(src):
    """class/object names with the interfaces/superclasses they declare (skips constructor params)."""
    res = []
    for m in re.finditer(r"\b(?:class|object)\s+(\w+)", src):
        i = m.end()
        while i < len(src) and src[i] in " \t\n": i += 1
        if i < len(src) and src[i] == "(":      # skip balanced constructor parentheses
            d = 0
            while i < len(src):
                d += src[i] == "("; d -= src[i] == ")"
                i += 1
                if d == 0: break
        j = i
        while j < len(src) and src[j] in " \t\n": j += 1
        if j < len(src) and src[j] == ":":
            k = j + 1; depth = 0
            while k < len(src) and not (src[k] == "{" and depth == 0) and not (src[k] == "\n" and depth == 0 and src[k-1:k+1] != ",\n" and src[j:k].strip().endswith(")") is False and False):
                depth += src[k] == "("; depth -= src[k] == ")"
                k += 1
            res.append((m.group(1), src[j+1:k]))
    return res
_impls = _implementers(kt_all)
for iface in re.findall(r"\binterface\s+(\w+)", kt_all):
    ok = any(re.search(r"\b%s\b" % iface, sup) for _, sup in _impls) or re.search(r"object\s*:\s*%s\b" % iface, kt_all)
    if not ok:
        add("Android setup", f"Kotlin interface {iface}", "FAIL",
            "interface exists but NO class implements it, so the feature behind it (e.g. camera for Sleep-Smart) can never run")
_abstract = set(re.findall(r"(?:abstract|open)\s+class\s+(\w+)", kt_all))
for cls, s in {c: s for s in kt_nc.values() for c in re.findall(r"class\s+(\w+)\s*(?:\([^)]*\))?\s*:\s*[^{]*(?:Service|BroadcastReceiver|AppWidgetProvider)\b", s)}.items():
    if cls not in manifest and cls not in _abstract:
        add("Android setup", f"Kotlin component {cls}", "FAIL", "Service/Receiver/Widget class is NOT declared in AndroidManifest.xml, Android will never start it")
perm_use = {
    "android.permission.CAMERA": r"\bCameraX|ProcessCameraProvider|CameraManager|camera",
    "android.permission.RECORD_AUDIO": r"AudioRecord|MediaRecorder",
    "android.permission.POST_NOTIFICATIONS": r"NotificationManager|NotificationCompat",
    "android.permission.FOREGROUND_SERVICE": r"startForeground",
}
for perm, use in perm_use.items():
    if re.search(use, kt_all) and perm not in manifest:
        add("Android setup", f"permission {perm.split('.')[-1]}", "WARN", "code seems to use it but it is not in the manifest overrides (prepare_android.py may add it)")

# ---------------------------------------------------------------- 6. assets / shaders
pub = read(os.path.join(ROOT, "pubspec.yaml"))
for a in re.findall(r"^\s*-\s+((?:assets|shaders)/[^\s#]+)", pub, re.M):
    p = os.path.join(ROOT, a)
    ok = os.path.exists(p) if not a.endswith("/") else os.path.isdir(p)
    add("Assets", a, "PASS" if ok else "FAIL", "" if ok else "listed in pubspec.yaml but the file is missing, the build/app will break")

# ---------------------------------------------------------------- 6b. tests that cannot even load
for tp, ts in {os.path.relpath(p, ROOT): read(p) for p in walk(os.path.join(ROOT, "test"), (".dart",))}.items():
    bad = []
    for t in re.findall(r"import\s+'package:zeb_player/([^']+)'", ts):
        if not os.path.exists(os.path.join(ROOT, "lib", t)): bad.append(t)
    for t in re.findall(r"import\s+'(\.[^']+)'", ts):
        if not os.path.exists(os.path.normpath(os.path.join(os.path.dirname(os.path.join(ROOT, tp)), t))): bad.append(t)
    if bad:
        add("Tests can load", tp, "FAIL", "imports a file that does not exist: " + ", ".join(bad) + " (old leftover test, delete it)")
    if "sherpa_onnx" in ts and "sherpa_onnx" not in read(os.path.join(ROOT, "pubspec.yaml")):
        add("Tests can load", tp, "FAIL", "uses package sherpa_onnx that is not in pubspec.yaml")

# ---------------------------------------------------------------- 7. does every area have a real test
tests = {p: read(p) for p in walk(os.path.join(ROOT, "test"), (".dart",))}
test_text = "\n".join(tests.values())
feature_dirs = sorted({os.path.dirname(f) for f in dart if f.startswith("lib/features/") or f.startswith("lib/core/") or f.startswith("lib/engines")})
for d in feature_dirs:
    files = [f for f in dart if os.path.dirname(f) == d and not f.endswith(".g.dart")]
    hit = [f for f in files if os.path.basename(f) in test_text or f[4:] in test_text]
    pct = int(100 * len(hit) / max(1, len(files)))
    st = "PASS" if pct >= 50 else ("WARN" if hit else "FAIL")
    add("Has a test", d, st, f"{len(hit)} of {len(files)} files are used by at least one test ({pct}%)")

# ---------------------------------------------------------------- report
def build_static_report():
  global checks
  order = {"FAIL": 0, "WARN": 1, "PASS": 2}
  checks.sort(key=lambda c: (c["area"], order[c["status"]], c["name"]))
  json.dump({"checks": checks}, open(os.path.join(OUT, "static.json"), "w"), indent=1, ensure_ascii=False)
  icon = {"PASS": "✅", "WARN": "⚠️", "FAIL": "❌"}
  lines = ["## Part 1 - Is it really connected? (code scan)", ""]
  for area in sorted({c["area"] for c in checks}):
      sub = [c for c in checks if c["area"] == area]
      p = sum(c["status"] == "PASS" for c in sub)
      lines += [f"### {area}  ({p}/{len(sub)} ok)", "", "| | Item | Note |", "|---|---|---|"]
      shown = [c for c in sub if c["status"] != "PASS"] or sub[:3]
      for c in shown[:60]:
          lines.append(f"| {icon[c['status']]} | `{c['name']}` | {c['detail'].replace('|','/')} |")
      if len(shown) > 60: lines.append(f"| | ... | {len(shown)-60} more in static.json |")
      lines.append("")
  open(os.path.join(OUT, "static.md"), "w").write("\n".join(lines))
  tot = len(checks); p = sum(c["status"] == "PASS" for c in checks)
  print(f"static audit: {p}/{tot} pass, {sum(c['status']=='FAIL' for c in checks)} fail, {sum(c['status']=='WARN' for c in checks)} warn")


build_static_report()

# ================================================================ FULL MODE (used by the workflow)
if "--full" in sys.argv:
    import subprocess, time, shlex
    def sh(cmd, timeout=1500):
        try:
            # No shell: the command is split into a list, so nothing in a file name can be run as a command.
            r = subprocess.run(shlex.split(cmd), capture_output=True, text=True, timeout=timeout)
            return r.returncode, (r.stdout or "") + (r.stderr or "")
        except subprocess.TimeoutExpired:
            return 124, "timeout"

    label_map = [
        ("sleep_detector", "Sleep-Smart Playback"), ("sleep_smart", "Sleep-Smart Playback"),
        ("sleep_timer", "Sleep timer"), ("noise_adaptive", "Noise-Adaptive Audio"),
        ("replay", "Replay-Loop Learning"), ("owner_info", "Owner Info"),
        ("pin_rules", "PIN / Vault"), ("vault", "PIN / Vault"), ("onboarding", "Welcome screens"),
        ("strings", "Texts / languages"), ("cast", "Cast / TV"), ("dlna", "Cast / TV"),
        ("roku", "Cast / TV"), ("audio_fx", "Audio effects"), ("auto_loud", "Audio effects"),
        ("auto_engine", "Audio effects"), ("video_", "Video picture"), ("eye_comfort", "Video picture"),
        ("gesture", "Gestures / keys"), ("media_key", "Gestures / keys"), ("music", "Music player"),
        ("power", "Stability / power"), ("battery", "Stability / power"), ("stability", "Stability / power"),
        ("splash", "Splash screen"), ("library", "Library"),
        ("crash", "Stability / power"), ("engine", "Stability / power"), ("decode", "Stability / power"),
    ]
    def feat(path):
        for k, v in label_map:
            if k in path: return v
        return "Other"

    unit = []
    test_files = sorted(p for p in tests if p.endswith("_test.dart") and not p.endswith("app_crawler_test.dart"))   # helpers (mock_tv.dart ...) are not tests
    for f in test_files:
        rel = os.path.relpath(f, ROOT)
        # the 180-TV cast tests are huge (cast_world_media_test = ~1240 tests, ~36 min); the normal 25 min cap marked it FAIL
        code, out = sh(f"flutter test {rel} --reporter expanded", 3000 if "cast_world" in rel else 1500)
        nums = re.findall(r"\+(\d+)(?: ~(\d+))?(?: -(\d+))?: ", out)
        ok = int(nums[-1][0]) if nums else 0
        skipped = int(nums[-1][1] or 0) if nums else 0
        bad = int(nums[-1][2] or 0) if nums else 0
        if code != 0 and bad == 0: bad = 1   # could not even load / compile
        unit.append({"file": rel, "feature": feat(rel), "passed": ok, "failed": bad, "skipped": skipped,
                     "tail": "" if code == 0 else "\n".join(out.strip().splitlines()[-25:])})
        print(("OK   " if code == 0 else "FAIL ") + rel, flush=True)

    code, cout = sh("flutter test test/audit/app_crawler_test.dart --reporter expanded", 1800)
    print(cout[-3000:])
    crawl = []
    cp = os.path.join(OUT, "crawler.json")
    if os.path.exists(cp):
        crawl = json.load(open(cp)).get("results", [])
    crawler_broke = (not crawl)

    # -------- score
    st = [c for c in checks if c["area"] not in ("Has a test", "Unfinished code")]
    s_pass = sum(c["status"] == "PASS" for c in st); s_fail = sum(c["status"] == "FAIL" for c in st)
    t_pass = sum(u["passed"] for u in unit); t_fail = sum(u["failed"] for u in unit)
    c_pass = sum(r["status"] == "PASS" for r in crawl); c_fail = sum(r["status"] == "FAIL" for r in crawl)
    c_phone = sum(r["status"] == "WARN" for r in crawl)
    pct = lambda a, b: (100.0 * a / (a + b)) if (a + b) else 0.0
    sp, up, cpc = pct(s_pass, s_fail), pct(t_pass, t_fail), pct(c_pass, c_fail)
    final = 0.30 * sp + 0.40 * up + (0.30 * cpc if not crawler_broke else 0)
    if crawler_broke: final = final / 0.70
    # native parts that only a real phone can prove
    phone = []
    for ch in sorted(dart_channels):
        phone.append((ch, len(dart_channels[ch])))

    L = []
    L.append("# ZEB Player - final check report\n")
    verdict = "READY for a phone test" if final >= 80 and s_fail == 0 and t_fail == 0 else ("CLOSE - fix the red items first" if final >= 60 else "NOT READY - real problems found")
    L.append(f"## Score without a phone: **{final:.0f}%**  -  {verdict}\n")
    L.append("| Part | What it proves | Result |\n|---|---|---|")
    L.append(f"| 1. Connected in code (30%) | not just written, but wired: native bridge, saved settings, files used, Android setup | {sp:.0f}%  ({s_pass} ok / {s_fail} problems) |")
    L.append(f"| 2. Logic really runs (40%) | every feature's own test is executed | {up:.0f}%  ({t_pass} checks passed / {t_fail} failed) |")
    if crawler_broke:
        L.append("| 3. Screens and switches (30%) | every settings page opened, every switch/slider used, saved and checked | could not run, see log (not counted) |")
    else:
        L.append(f"| 3. Screens and switches (30%) | every settings page opened, every switch/slider used, saved and checked | {cpc:.0f}%  ({c_pass} ok / {c_fail} problems / {c_phone} need phone) |")
    L.append("")
    L.append("> Honest limit: this proves what software alone can prove. Camera, microphone, light/motion sensors, audio output, video decoding, Cast/TV and Edge Glow need a real phone. They are listed in Part 4 and are NEVER counted as working here.\n")

    L.append(open(os.path.join(OUT, "static.md")).read())
    L.append("## Part 2 - feature tick list (logic tests)\n")
    L.append("| | Feature | Test file | Passed | Failed |\n|---|---|---|---|---|")
    for u in sorted(unit, key=lambda u: (u["failed"] == 0, u["feature"], u["file"])):
        L.append(f"| {'✅' if u['failed']==0 and u['passed']>0 else ('⚠️' if u['failed']==0 else '❌')} | {u['feature']} | `{u['file']}` | {u['passed']} | {u['failed']} |")
    L.append("")
    for u in unit:
        if u["tail"]:
            L.append(f"<details><summary>❌ {u['file']} - error</summary>\n\n```\n{u['tail']}\n```\n</details>\n")

    L.append("## Part 3 - settings and screens used one by one\n")
    if crawler_broke:
        L.append("The screen walker did not produce a result. Last lines of its log:\n\n```\n" + cout[-1500:] + "\n```\n")
    else:
        L.append("| | Page | Control | What happened |\n|---|---|---|---|")
        for r in sorted(crawl, key=lambda r: ({"FAIL": 0, "WARN": 1, "PASS": 2}[r["status"]], r["page"])):
            L.append(f"| {icon[r['status']]} | {r['page']} | {r['name']} | {r['detail']} |")
    L.append("")


    L.append("## Part 4 - needs a real phone (not counted)\n")
    L.append("| Native channel | Methods Dart calls |\n|---|---|")
    for ch, n in phone: L.append(f"| `{ch}` | {n} |")
    L.append("\nTest these on the phone: Sleep-Smart (motion/touch/camera/mic), Noise-Adaptive (microphone), Edge Glow (Android 10+ message below 10), Cast/TV, audio effects, hardware video decoding, permissions dialogs.\n")
    report = "\n".join(L)
    open(os.path.join(OUT, "FINAL_REPORT.md"), "w").write(report)
    summ = os.environ.get("GITHUB_STEP_SUMMARY")
    if summ: open(summ, "a").write(report)
    json.dump({"score": final, "static": sp, "unit": up, "crawler": cpc, "unit_failed": t_fail, "static_failed": s_fail},
              open(os.path.join(OUT, "score.json"), "w"))
    print(f"FINAL SCORE {final:.0f}%")
    sys.exit(0 if (t_fail == 0) else 1)
