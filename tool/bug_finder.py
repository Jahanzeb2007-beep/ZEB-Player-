#!/usr/bin/env python3
"""ZEB Player - BUG FINDER. One English report with EVERY problem found, where it is, why it matters, how to fix it.

Sources (all merged into ONE report):
  1. Dart analyzer in strict mode  (--analyze <file from: dart analyze --format=machine>)
  2. The app's own tests           (--tests   <file from: flutter test --machine>)
  3. Our own code scanner          (built in: leaks, silent errors, secrets, cleartext, risky calls ...)
Usage: python3 tool/bug_finder.py --analyze a.txt --tests t.jsonl --out bug_report
Writes: BUG_REPORT.md (the one report), findings.json (for the fixer), score.txt. Exit code is always 0.
Honest limit: a scanner finds KNOWN kinds of problems. "No findings" is a good sign, not a guarantee."""
import argparse, collections, datetime, json, os, re, sys

ap = argparse.ArgumentParser()
ap.add_argument("--analyze", default="")
ap.add_argument("--tests", default="")
ap.add_argument("--out", default="bug_report")
ap.add_argument("--root", default=".")
a = ap.parse_args()
os.makedirs(a.out, exist_ok=True)
SEV = ["CRITICAL", "HIGH", "MEDIUM", "LOW", "INFO"]
findings = []  # dict: sev, cat, file, line, col, rule, msg, why, fix

def add(sev, cat, file, line, col, rule, msg, why="", fix=""):
    findings.append(dict(sev=sev, cat=cat, file=file, line=int(line or 0), col=int(col or 0), rule=rule, msg=msg.strip(), why=why, fix=fix))

# ------------------------------------------------------------------ knowledge: analyzer codes
K = {
 "use_build_context_synchronously": ("The screen may already be closed after an await; using its context can crash or show nothing.", "After every await, check `if (!context.mounted) return;` (or `mounted` in a State) before using context."),
 "unawaited_futures": ("A started async job is not awaited, so its errors are lost and order is not guaranteed.", "Add `await`, or wrap in `unawaited(...)` (dart:async) when running it in the background is intended and errors are handled inside."),
 "discarded_futures": ("A Future is ignored inside a normal function; if it fails nobody notices.", "Make the function async and await it, or use `unawaited(...)` on purpose."),
 "cancel_subscriptions": ("A stream listener is never cancelled: memory leak and callbacks after the screen is gone.", "Keep the StreamSubscription in a field and call `.cancel()` in dispose()."),
 "close_sinks": ("A StreamController/Sink is never closed: memory leak.", "Call `.close()` in dispose()."),
 "empty_catches": ("An error is swallowed silently, so real problems stay hidden.", "At least log it (`debugPrint`/ZebLog) or handle it; do not leave `catch (_) {}` empty for important code."),
 "avoid_catches_without_on_clauses": ("Catching every error type also hides programming mistakes.", "Catch the specific exception type (`on FormatException catch (e)`), and let unknown errors reach the crash catcher."),
 "avoid_print": ("print() is slow and leaks information in release builds.", "Use debugPrint or the app's log helper, guarded by kDebugMode."),
 "avoid_dynamic_calls": ("Calling a method on a `dynamic` value skips type checks, so it can crash at run time.", "Give the value a real type (cast with `as` after checking `is`)."),
 "always_declare_return_types": ("A function has no declared return type; callers may get `dynamic`.", "Write the return type before the function name."),
 "prefer_const_constructors": ("A widget is rebuilt every time although it never changes (wasted CPU/battery).", "Add `const` before the constructor."),
 "prefer_const_literals_to_create_immutables": ("Same as above for lists/maps given to widgets.", "Add `const` before the literal."),
 "use_key_in_widget_constructors": ("Widgets without keys can lose state when lists reorder.", "Add `{super.key}` to the constructor."),
 "sort_child_properties_last": ("Readability: `child:` should be the last argument.", "Move `child:`/`children:` to the end."),
 "unrelated_type_equality_checks": ("Two values of different types are compared; the result is always false.", "Compare values of the same type."),
 "hash_and_equals": ("operator == is overridden without hashCode; Sets/Maps misbehave.", "Override both together."),
 "only_throw_errors": ("Throwing a non-Error/Exception object breaks error handling.", "Throw an Exception/Error subclass."),
 "control_flow_in_finally": ("return/break inside `finally` hides exceptions.", "Move the control flow out of finally."),
 "throw_in_finally": ("A throw inside `finally` replaces the original error.", "Do not throw in finally."),
 "strict_raw_type": ("A generic type has no type argument (e.g. `List` instead of `List<String>`), so it becomes dynamic.", "Write the type argument."),
 "argument_type_not_assignable": ("A value of the wrong type is passed; this does not compile or fails at run time.", "Pass the right type or convert it."),
 "invalid_assignment": ("A value of the wrong type is assigned.", "Convert it or change the variable type."),
 "undefined_identifier": ("A name is used that does not exist (typo, missing import, deleted code).", "Fix the name or add the import."),
 "undefined_method": ("A method is called that does not exist on that type.", "Fix the name/type or add the method."),
 "undefined_getter": ("A property is used that does not exist.", "Fix the name/type."),
 "uri_does_not_exist": ("An import points to a file/package that is missing; the build fails.", "Fix the path or add the package to pubspec.yaml and run `flutter pub get`."),
 "unused_import": ("An import is not used (dead code, slower builds).", "Delete it (`dart fix --apply` does this)."),
 "unused_local_variable": ("A variable is created but never used (often a forgotten step).", "Delete it or use it."),
 "unused_element": ("A private function/field is never used.", "Delete it or use it."),
 "unused_field": ("A private field is never read.", "Delete it or use it."),
 "dead_code": ("Code can never run.", "Delete it or fix the condition above it."),
 "deprecated_member_use": ("Uses an API that will be removed; it will break on a newer Flutter.", "Switch to the replacement named in the message."),
 "deprecated_member_use_from_same_package": ("Uses an old API of this same app.", "Switch to the newer one."),
 "invalid_null_aware_operator": ("`?.` on a value that is never null.", "Use `.`"),
 "unnecessary_null_comparison": ("A null check on a value that can never be null.", "Remove the check."),
 "unnecessary_non_null_assertion": ("`!` on a value that is never null.", "Remove the `!`."),
 "override_on_non_overriding_member": ("@override on something that overrides nothing.", "Remove it or fix the name."),
 "missing_return": ("A function may end without returning a value; returns null/crashes.", "Return a value on every path."),
 "non_exhaustive_switch_statement": ("A switch does not handle every case.", "Add the missing cases or a default."),
 "avoid_slow_async_io": ("Slow async file checks.", "Use the sync versions only off the UI isolate or cache the result."),
 "null_check_on_nullable_type_parameter": ("`!` on a generic nullable can throw.", "Check for null explicitly."),
}

SEVMAP = {"ERROR": "HIGH", "WARNING": "MEDIUM", "INFO": "LOW"}
CRIT = {"use_build_context_synchronously", "undefined_identifier", "undefined_method", "uri_does_not_exist", "missing_return"}

def _cert_callback_accepts(rest):
    """rest = the text right after 'badCertificateCallback ='. True only if that callback ACCEPTS certificates.
    Reads the whole callback (matching braces, or up to the ';' of an arrow function), so a callback such as
    'noteBad(); return true;' is found too, and one that only counts and returns false is not."""
    arrow = re.search(r"=>", rest)
    brace = rest.find("{")
    if arrow and (brace < 0 or arrow.start() < brace):
        semi = rest.find(";", arrow.end())
        body = rest[arrow.end():semi] if semi >= 0 else rest[arrow.end():]
        return bool(re.match(r"\s*true\b", body))
    if brace < 0:
        return False
    depth = 0
    body = rest[brace:brace + 4000]
    for k in range(brace, min(len(rest), brace + 4000)):
        if rest[k] == "{":
            depth += 1
        elif rest[k] == "}":
            depth -= 1
            if depth == 0:
                body = rest[brace:k + 1]
                break
    return bool(re.search(r"\breturn\s+true\b", body))


def rel(p):
    p = os.path.normpath(p).replace("\\", "/")
    r = os.path.abspath(a.root).replace("\\", "/") + "/"
    ap_ = os.path.abspath(p).replace("\\", "/")
    return ap_[len(r):] if ap_.startswith(r) else p

# ------------------------------------------------------------------ 1) analyzer
if a.analyze and os.path.exists(a.analyze):
    for line in open(a.analyze, encoding="utf-8", errors="replace"):
        parts = re.split(r"(?<!\\)\|", line.rstrip("\n"), maxsplit=7)
        if len(parts) < 8:
            continue
        sev, typ, code, f, ln, col, _len, msg = parts
        code_l = code.lower()
        f = rel(f)
        if f.endswith(".g.dart") or f.endswith(".freezed.dart"):
            continue
        s = "CRITICAL" if (sev == "ERROR" and code_l in CRIT) else SEVMAP.get(sev, "LOW")
        why, fix = K.get(code_l, ("", ""))
        if not why:
            link = f"https://dart.dev/lints/{code_l}" if typ == "LINT" else f"https://dart.dev/tools/diagnostic-messages#{code_l}"
            why, fix = "The Dart analyzer reports a problem here.", f"Read the message above and see {link}. Try `dart fix --apply` first."
        add(s, "Analyzer (" + typ.lower() + ")", f, ln, col, code_l, msg.replace("\\|", "|"), why, fix)

# ------------------------------------------------------------------ 2) tests
test_total = test_fail = 0
if a.tests and os.path.exists(a.tests):
    names, urls, errs, done = {}, {}, collections.defaultdict(list), {}
    for line in open(a.tests, encoding="utf-8", errors="replace"):
        try:
            e = json.loads(line)
        except ValueError:
            continue
        if not isinstance(e, dict):  # some lines are JSON lists (e.g. [{"event":"test.startedProcess"...}]), not events
            continue
        t = e.get("type")
        if t == "testStart":
            names[e["test"]["id"]] = e["test"]["name"]
            urls[e["test"]["id"]] = (e["test"].get("root_url") or e["test"].get("url") or "", e["test"].get("root_line") or e["test"].get("line") or 0)
        elif t == "error":
            errs[e["testID"]].append(str(e.get("error", ""))[:500])
        elif t == "testDone" and not e.get("hidden"):
            done[e["testID"]] = (e.get("result"), e.get("skipped"))
    for i, (res, skipped) in done.items():
        if skipped:
            continue
        test_total += 1
        if res != "success":
            test_fail += 1
            u, ln = urls.get(i, ("", 0))
            f = rel(u.replace("file://", ""))
            msg = f"Test failed: {names.get(i, i)} - " + (" | ".join(errs.get(i, [])[:2]) or res)
            add("HIGH", "Failing test", f, ln, 0, "test_failure", msg,
                "One of the app's own tests fails, so a feature does not behave the way the test expects.",
                "Open the test, read the error above (expected vs actual), fix the code or - if the test is outdated - the test.")

# ------------------------------------------------------------------ 3) own scanner
files = []
for d, _, fs in os.walk(os.path.join(a.root, "lib")):
    for f in fs:
        if f.endswith(".dart") and not f.endswith((".g.dart", ".freezed.dart")):
            files.append(os.path.join(d, f))
total_lines = 0
RULES = [
 ("MEDIUM", "Silent error", "empty_catch_block", re.compile(r"catch\s*\([^)]*\)\s*\{\s*\}"), "An error is caught and ignored without any log.", "Log it (debugPrint / ZebLog) or handle it. Ignoring is fine only for truly harmless cleanup."),
 ("LOW", "Logging", "print_call", re.compile(r"^\s*print\("), "print() in app code is slow and can leak data in release builds.", "Use debugPrint inside `if (kDebugMode)`."),
 ("MEDIUM", "Security", "cleartext_http_url", re.compile(r"""['"]http://(?!127\.0\.0\.1|localhost|10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|www\.w3\.org|purl\.org|schemas\.|\$|www\.apple|ns\.|xmlns)[^'"\s]+"""), "A plain http:// address can be read or changed by anyone on the network.", "Use https:// (TVs on the local Wi-Fi are the only normal exception)."),
 ("HIGH", "Security", "hardcoded_secret", re.compile(r"""(?i)(api[_-]?key|secret|passw(or)?d|token)\s*[:=]\s*['"][A-Za-z0-9_\-/+=]{16,}['"]"""), "A key/password looks hard-coded in the code; anyone who unpacks the APK can read it.", "Remove it, rotate the key, and keep it out of the app (or in Android Keystore at run time)."),
 ("MEDIUM", "Security", "shell_execution", re.compile(r"Process\.(run|start)\("), "Starting an external process can be abused if any part of the command comes from outside.", "Never build the command from user/network text; prefer a plugin or native API."),
 ("INFO", "Maintenance", "todo_marker", re.compile(r"//\s*(TODO|FIXME|HACK|XXX)\b"), "A note to self says something is unfinished or hacky.", "Finish it or turn it into a tracked task."),
 ("LOW", "Performance", "sync_io_in_ui", re.compile(r"\.(readAsStringSync|writeAsStringSync|readAsBytesSync|existsSync|listSync)\("), "Blocking disk access can freeze the screen for a moment (jank) on slow phones.", "Use the async version (await file.readAsString()) or run it in an isolate."),
]
RES = [  # created but never released in the same file
 ("AnimationController(", r"\.dispose\(", "AnimationController", "dispose()"),
 ("TextEditingController(", r"\.dispose\(", "TextEditingController", "dispose()"),
 ("ScrollController(", r"\.dispose\(", "ScrollController", "dispose()"),
 ("StreamController", r"\.close\(", "StreamController", "close()"),
 ("Timer.periodic(", r"\.cancel\(", "Timer.periodic", "cancel()"),
 (".listen(", r"\.cancel\(", "stream .listen()", "cancel()"),
 ("HttpClient(", r"\.close\(", "HttpClient", "close()"),
 ("RawDatagramSocket.bind(", r"\.close\(", "RawDatagramSocket", "close()"),
 ("HttpServer.bind(", r"\.close\(", "HttpServer", "close()"),
]
for p in files:
    try:
        text = open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        continue
    lines = text.split("\n")
    total_lines += len(lines)
    f = rel(p)
    if len(lines) > 1500:
        add("INFO", "Maintenance", f, 1, 0, "huge_file", f"File has {len(lines)} lines.", "Very large files hide bugs and slow every change.", "Split it into smaller files by responsibility.")
    for i, l in enumerate(lines, 1):
        for sev, cat, rule, rx, why, fix in RULES:
            if rule == "cleartext_http_url" and l.lstrip().startswith("//"):
                continue  # a comment cannot open a network connection
            if rx.search(l):
                add(sev, cat, f, i, 0, rule, l.strip()[:160], why, fix)
        # setState after an await with no `mounted` check in between
        if "await " in l and not l.strip().startswith("//"):
            for j in range(i, min(i + 6, len(lines))):
                n = lines[j]
                if "mounted" in n or "return;" in n or not n.strip() or re.match(r"^\s{0,4}\}\s*$", n):
                    break  # checked, left the function, or the method ended
                if re.search(r"(?<![A-Za-z0-9_])setState\(", n):
                    add("MEDIUM", "Crash risk", f, j + 1, 0, "setstate_after_await", "setState() after an await without a `mounted` check.",
                        "If the screen closed during the await, setState throws and can crash/log errors.", "Add `if (!mounted) return;` right after the await.")
                    break
    # HIGH: a badCertificateCallback that ACCEPTS certificates (returns true). A callback that only counts and
    # returns false keeps the safe default (bad certificates are refused), so it is NOT a problem.
    for mt in re.finditer(r"badCertificateCallback\s*=", text):
        if _cert_callback_accepts(text[mt.end():]):
            ln = text.count("\n", 0, mt.start()) + 1
            add("HIGH", "Security", f, ln, 0, "trust_all_certificates", lines[ln - 1].strip()[:160],
                "Accepting every TLS certificate lets an attacker read or change secure traffic.",
                "Remove it. If a LAN device needs it, limit it to that one host and never for internet URLs.")
    code_only = re.sub(r"(?m)^\s*//.*$|(?<=[;{}\s])//\s.*$", "", text)  # a comment is not code
    for token, rx_rel, name, how in RES:
        present = re.search((r"(?<![A-Za-z0-9_])" if token[0].isalpha() else "") + re.escape(token), code_only)
        if present and not re.search(rx_rel, code_only):
            ln = next((i for i, l in enumerate(lines, 1) if token in l), 1)
            add("MEDIUM", "Leak risk", f, ln, 0, "possible_leak", f"{name} is created here but this file never calls {how}.",
                "Un-released controllers, timers, sockets and listeners keep memory and battery busy and can fire after the screen is gone.",
                f"Keep it in a field and call {how} in dispose() / when finished. (Ignore if it is released in another file on purpose.)")

# ------------------------------------------------------------------ score + report
order = {s: i for i, s in enumerate(SEV)}
findings.sort(key=lambda x: (order[x["sev"]], x["file"], x["line"]))
for n, f in enumerate(findings, 1):
    f["id"] = f"Z{n:05d}"
bysev = collections.Counter(f["sev"] for f in findings)
bycat = collections.Counter(f["cat"] for f in findings)
byfile = collections.Counter(f["file"] for f in findings if f["sev"] in ("CRITICAL", "HIGH", "MEDIUM"))
kloc = max(total_lines / 1000.0, 1.0)
penalty = (bysev["CRITICAL"] * 8 + bysev["HIGH"] * 4 + bysev["MEDIUM"] * 1.0 + bysev["LOW"] * 0.1) / kloc
score = max(0, round(100 - penalty * 4))
label = "Strong" if score >= 85 else "Good" if score >= 70 else "Needs work" if score >= 50 else "Weak" if score >= 30 else "Poor"
open(os.path.join(a.out, "score.txt"), "w").write(f"{score} {label}\n")
json.dump(dict(score=score, label=label, by_severity=bysev, by_category=bycat, by_rule=collections.Counter(f["rule"] for f in findings),
               tests_total=test_total, tests_failed=test_fail, files=len(files), lines=total_lines, findings=findings),
          open(os.path.join(a.out, "findings.json"), "w"), indent=1)

R = ["# ZEB Player - BUG REPORT", "", f"Generated {datetime.date.today()} | {len(files)} Dart files | {total_lines:,} lines", "",
     f"## Quality indicator: {score}/100 - {label}", "",
     "A rough indicator from the number and weight of problems per 1000 lines (critical x8, high x4, medium x1, low x0.1). "
     "It is NOT a guarantee: a scanner only finds known kinds of problems, and 100/100 does not mean bug-free.", "",
     "## Summary", "", "| Severity | Count |", "|---|---|"] + [f"| {s} | {bysev[s]} |" for s in SEV] + [""]
R += ["| Category | Count |", "|---|---|"] + [f"| {c} | {n} |" for c, n in bycat.most_common()] + [""]
R += [f"Tests: {test_total} run, {test_fail} failed." if test_total else "Tests: not run in this report.", ""]
if byfile:
    R += ["## Files with the most serious problems (critical + high + medium)", "", "| File | Problems |", "|---|---|"] + [f"| {f} | {n} |" for f, n in byfile.most_common(30)] + [""]
R += ["## Every problem, line by line", "", "Format: ID, location, rule, the message, then WHY it matters and HOW to fix it.", ""]
cur = None
for f in findings:
    if f["sev"] != cur:
        cur = f["sev"]
        R += [f"### {cur}", ""]
    R += [f"**{f['id']}** `{f['file']}:{f['line']}` - rule `{f['rule']}` ({f['cat']})", f"- Problem: {f['msg']}",
          f"- Why: {f['why']}", f"- Fix: {f['fix']}", ""]
if not findings:
    R += ["No problems were found by these tools. That is a good sign, not a guarantee.", ""]
open(os.path.join(a.out, "BUG_REPORT.md"), "w", encoding="utf-8").write("\n".join(R))
sm = os.environ.get("GITHUB_STEP_SUMMARY")
if sm:
    open(sm, "a", encoding="utf-8").write("\n".join(R[:60]) + "\n\n(The full line-by-line report is BUG_REPORT.md in the Artifacts.)\n")
print(f"bug_finder: {len(findings)} findings | score {score} {label} | " + ", ".join(f"{s} {bysev[s]}" for s in SEV))
