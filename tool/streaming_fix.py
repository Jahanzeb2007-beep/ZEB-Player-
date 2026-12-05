#!/usr/bin/env python3
"""ZEB Player - streaming FIXER (no Flutter needed).

Fixes what a machine can fix SAFELY, writes down every change, and never guesses at app logic.

What it fixes (only in assets/streaming/*.json and tool/*.json):
  1. A channel that fails ANY of the three gates (licence / public / legal) or the security rules is REMOVED
     from channels.json and world_channels.json (never shown is better than shown wrongly).
  2. Duplicate channels (same id or same stream url) are removed; entries are tidied
     (country upper-case, names trimmed, a stable order).
  3. official_broadcasters.json: duplicate allow domains removed, domains written in lower case,
     and any domain that is both allowed and denied is taken OUT of the allow list.
  4. tool/security_samples.json and tool/compliance_samples.json are regenerated if they are out of date.
  5. The deny list inside the app (channel_compliance.dart) is made equal to the JSON deny list.

What it will NOT do: change player logic, loosen any rule, add a channel, or mark anything licensed.
Whatever it cannot fix stays in the report as "needs a human".

Usage: python3 tool/streaming_fix.py [--root .] [--out fix_report] [--dry-run]
Exit code: 0 = nothing left to fix by hand, 1 = a problem remains that needs a human.
"""
import argparse, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import streaming_compliance as comp
import streaming_security as sec

CHANNEL_FILES = ("assets/streaming/channels.json", "assets/streaming/world_channels.json")


def _load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def _save(path, data, dry):
    if dry:
        return
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write("\n")


def fix_allow_list(root, log, dry):
    path = os.path.join(root, "assets/streaming/official_broadcasters.json")
    d = _load(path)
    if d is None:
        log.append(("HUMAN", "official_broadcasters.json", "missing or not valid JSON: restore it from git"))
        return []
    def dom(x):
        return (x["domain"] if isinstance(x, dict) else x)
    deny = {dom(x).lower().strip() for x in d.get("deny", [])}
    seen, out = set(), []
    for x in d.get("allow", []):
        name = dom(x).lower().strip()
        if isinstance(x, dict):
            x = dict(x, domain=name)
        else:
            x = name
        if name in seen:
            log.append(("FIXED", "allow list", f"duplicate removed: {name}"))
            continue
        if name in deny:
            log.append(("FIXED", "allow list", f"{name} is also on the deny list: removed from allow"))
            continue
        if not re.fullmatch(r"[a-z0-9.-]+\.[a-z]{2,}", name):
            log.append(("FIXED", "allow list", f"badly written domain removed: {name!r}"))
            continue
        seen.add(name)
        out.append(x)
    if out != d.get("allow", []):
        d["allow"] = out
        if not dry:
            with open(path, "w", encoding="utf-8") as f:
                json.dump(d, f, ensure_ascii=False, indent=2)
                f.write("\n")
    return sorted(deny)


def fix_channel_file(root, rel, deny, log, dry):
    path = os.path.join(root, rel)
    d = _load(path)
    if d is None:
        if rel.endswith("/channels.json"):
            log.append(("HUMAN", rel, "missing or not valid JSON: restore it from git"))
        return
    kept, seen_ids, seen_urls = [], set(), set()
    changed = False
    for c in d.get("channels", []):
        c2 = dict(c)
        for k in ("id", "name", "url", "proof", "countryName"):
            if isinstance(c2.get(k), str):
                c2[k] = c2[k].strip()
        if isinstance(c2.get("country"), str):
            c2["country"] = c2["country"].strip().upper()
        if c2 != c:
            changed = True
        cid, url = c2.get("id", "?"), c2.get("url", "")
        if cid in seen_ids or url in seen_urls:
            log.append(("FIXED", rel, f"duplicate channel removed: {cid}"))
            changed = True
            continue
        bad = [f"{g}: {r}" for g, r in comp.issues(c2, deny)]
        ok, why = sec.vet_url(url, strict=True)
        if not ok:
            bad.append("security: " + why)
        if not re.fullmatch(r"[A-Z]{2}", str(c2.get("country", ""))):
            bad.append("country is not a 2-letter code")
        if not str(c2.get("name", "")).strip():
            bad.append("no name")
        if bad:
            log.append(("FIXED", rel, f"channel '{cid}' REMOVED (never shown): " + " | ".join(bad)))
            changed = True
            continue
        seen_ids.add(cid)
        seen_urls.add(url)
        kept.append(c2)
    kept.sort(key=lambda e: (str(e.get("countryName", "")), str(e.get("name", ""))))
    if changed or kept != d.get("channels", []):
        d["channels"] = kept
        _save(path, d, dry)


def fix_samples(root, log, dry):
    for rel, mod in (("tool/security_samples.json", sec), ("tool/compliance_samples.json", comp)):
        path = os.path.join(root, rel)
        want = json.loads(json.dumps(mod.samples_as_json(), sort_keys=True))
        if _load(path) != want:
            log.append(("FIXED", rel, "was out of date: regenerated"))
            if not dry:
                with open(path, "w", encoding="utf-8") as f:
                    json.dump(mod.samples_as_json(), f, ensure_ascii=True, indent=1, sort_keys=True)
                    f.write("\n")


def fix_dart_deny_list(root, deny, log, dry):
    path = os.path.join(root, "lib/features/streaming/channel_compliance.dart")
    try:
        with open(path, encoding="utf-8") as fh:
            src = fh.read()
    except OSError:
        log.append(("HUMAN", "channel_compliance.dart", "file missing"))
        return
    m = re.search(r"(denyDomains\s*=\s*<String>\[)(.*?)(\])", src, re.S)
    if not m:
        log.append(("HUMAN", "channel_compliance.dart", "could not find the denyDomains list"))
        return
    have = set(re.findall(r"'([a-z0-9.-]+)'", m.group(2)))
    if have == set(deny) or not deny:
        return
    body = "\n" + "".join(f"    '{d}',\n" for d in deny) + "  "
    log.append(("FIXED", "channel_compliance.dart", "deny list made equal to official_broadcasters.json"))
    if not dry:
        with open(path, "w", encoding="utf-8") as fh:
            fh.write(src[:m.start(2)] + body + src[m.end(2):])


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out", default="fix_report")
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args(argv)
    log = []
    deny = fix_allow_list(a.root, log, a.dry_run)
    for rel in CHANNEL_FILES:
        fix_channel_file(a.root, rel, deny, log, a.dry_run)
    fix_samples(a.root, log, a.dry_run)
    fix_dart_deny_list(a.root, deny, log, a.dry_run)

    # whatever is still wrong after the fixes needs a human
    audit = sec.run_audit(a.root)
    for st, area, item, note in audit.rows:
        if st == "FAIL":
            log.append(("HUMAN", f"{area}: {item}", note))
    fixed = [l for l in log if l[0] == "FIXED"]
    human = [l for l in log if l[0] == "HUMAN"]

    os.makedirs(a.out, exist_ok=True)
    L = ["# ZEB Player - streaming FIXER report", "",
         f"## {'✅ सब ठीक: कुछ भी हाथ से करने को नहीं बचा' if not human else '❌ कुछ चीज़ें हाथ से देखनी हैं'}"
         f"  — {len(fixed)} चीज़ें अपने आप ठीक हुईं, {len(human)} बची", ""]
    if a.dry_run:
        L.append("_dry-run: कुछ लिखा नहीं गया, सिर्फ़ बताया गया._\n")
    L.append("### अपने आप ठीक हुआ\n")
    L += [f"- **{w}** — {n}" for _, w, n in fixed] or ["- कुछ नहीं बदलना पड़ा"]
    L.append("\n### हाथ से देखना है\n")
    L += [f"- **{w}** — {n}" for _, w, n in human] or ["- कुछ नहीं"]
    L.append("")
    md = "\n".join(L)
    with open(os.path.join(a.out, "FIX_REPORT.md"), "w", encoding="utf-8") as f:
        f.write(md)
    with open(os.path.join(a.out, "fixed_count.txt"), "w", encoding="utf-8") as f:
        f.write(str(len(fixed)))
    with open(os.path.join(a.out, "human_count.txt"), "w", encoding="utf-8") as f:
        f.write(str(len(human)))
    summ = os.environ.get("GITHUB_STEP_SUMMARY")
    if summ:
        with open(summ, "a", encoding="utf-8") as f:
            f.write(md)
    print(f"fixed: {len(fixed)} | needs a human: {len(human)}")
    for _, w, n in human:
        print(f"  HUMAN {w}: {n}")
    return 1 if human else 0


if __name__ == "__main__":
    sys.exit(main())
