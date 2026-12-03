#!/usr/bin/env python3
"""ZEB Player - the three-question channel gate (twin of lib/features/streaming/channel_compliance.dart).

A channel may be shown ONLY if all three are clear. One failure = hidden:
  1. LICENCE - licensed == true, a valid `basis` (official-free / public-domain / open-license), an https proof page.
  2. PUBLIC  - publicFree == true, no login, not paid, no DRM, a clean strict https stream link.
  3. LEGAL   - legalClear == true, no takedown/blocked/closed/adult/sanctioned flag, not a banned publisher.
Missing information counts as a failure (fail closed).

Used by: tool/streaming_world.py (stamps + final check), tool/streaming_security.py (audit),
         tool/streaming_fix.py (removes channels that fail). The Dart twin runs inside the app, and both
         judge the same samples in tool/compliance_samples.json (made by `--dump-samples`).
"""
import argparse, json, sys, os
from urllib.parse import urlsplit

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import streaming_security as sec

ALLOWED_BASIS = {"official-free", "public-domain", "open-license"}
LEGAL_FLAGS = ("blocked", "takedown", "closed", "adult", "sanctioned", "legalIssue")
STAMP_BASIS = "official-free"


def host_denied(host, deny_domains):
    h = (host or "").lower()
    return any(h == d.lower().strip(".") or h.endswith("." + d.lower().strip(".")) for d in deny_domains)


def _licence(m):
    if m.get("licensed") is not True:
        return ("licence", "not marked licensed")
    if str(m.get("basis") or "") not in ALLOWED_BASIS:
        return ("licence", "no valid basis (official-free / public-domain / open-license)")
    proof = urlsplit(str(m.get("proof") or ""))
    if proof.scheme != "https" or not proof.hostname:
        return ("licence", "no https proof page")
    ok, why = sec.vet_url(str(m.get("proof")), strict=True)
    if not ok:
        return ("licence", f"proof link refused: {why}")
    return None


def _public(m):
    if m.get("publicFree") is not True:
        return ("public", "not confirmed free and open to everyone")
    if m.get("requiresLogin") is True:
        return ("public", "needs a login")
    if m.get("paid") is True:
        return ("public", "paid / subscription")
    if m.get("drm") is True:
        return ("public", "DRM protected")
    ok, why = sec.vet_url(str(m.get("url") or ""), strict=True)
    if not ok:
        return ("public", f"stream link refused: {why}")
    return None


def _legal(m, deny_domains):
    if m.get("legalClear") is not True:
        return ("legal", "not confirmed legally clear")
    for k in LEGAL_FLAGS:
        if m.get(k) is True:
            return ("legal", f"flagged: {k}")
    for k in ("url", "proof"):
        host = (urlsplit(str(m.get(k) or "")).hostname or "").lower()
        if host and host_denied(host, deny_domains):
            return ("legal", f"banned/sanctioned publisher ({host})")
    return None


def issues(m, deny_domains):
    """Every gate that FAILS, as [(gate, reason)]. Empty list = all three clear."""
    return [i for i in (_licence(m), _public(m), _legal(m, deny_domains)) if i]


def is_clear(m, deny_domains):
    return not issues(m, deny_domains)


def stamp(entry, basis=STAMP_BASIS):
    """The world puller calls this AFTER a channel passed every real check (allow list, live stream,
    proof page, security). It records the three answers in the channel entry so the app can verify them."""
    out = dict(entry)
    out.update({"licensed": True, "basis": basis, "publicFree": True, "legalClear": True})
    return out


# ---------------------------------------------------------------- shared samples (Python <-> Dart)
DENY_FOR_SAMPLES = ["rt.com", "rttv.com", "sputniknews.com", "presstv.ir", "irib.ir", "almanar.com.lb",
                    "almasirah.com.ye", "cgtn.com", "tass.com"]


def _good():
    return {"id": "x-1", "name": "Channel X", "country": "PK", "countryName": "Pakistan", "category": "News",
            "url": "https://stream.example.net/live/index.m3u8", "proof": "https://broadcaster.example.org/live",
            "licensed": True, "basis": "official-free", "publicFree": True, "legalClear": True}


def sample_cases():
    def case(name, expect, **ch):
        m = _good()
        for k, v in ch.items():
            if v is None:
                m.pop(k, None)
            else:
                m[k] = v
        return {"name": name, "expect": sorted(expect), "channel": m}
    return [
        case("clean channel", []),
        case("public-domain basis is fine", [], basis="public-domain"),
        case("open-license basis is fine", [], basis="open-license"),
        case("licensed false", ["licence"], licensed=False),
        case("licensed missing", ["licence"], licensed=None),
        case("basis missing", ["licence"], basis=None),
        case("basis unknown", ["licence"], basis="trust-me"),
        case("proof is http", ["licence"], proof="http://broadcaster.example.org/live"),
        case("proof missing", ["licence"], proof=None),
        case("proof is an IP address", ["licence"], proof="https://8.8.8.8/live"),
        case("publicFree missing", ["public"], publicFree=None),
        case("publicFree false", ["public"], publicFree=False),
        case("needs login", ["public"], requiresLogin=True),
        case("paid", ["public"], paid=True),
        case("drm", ["public"], drm=True),
        case("stream is http", ["public"], url="http://stream.example.net/live.m3u8"),
        case("stream is an IP", ["public"], url="https://8.8.8.8/live.m3u8"),
        case("stream is an apk", ["public"], url="https://stream.example.net/app.apk"),
        case("stream missing", ["public"], url=None),
        case("legalClear missing", ["legal"], legalClear=None),
        case("legalClear false", ["legal"], legalClear=False),
        case("takedown", ["legal"], takedown=True),
        case("blocked", ["legal"], blocked=True),
        case("closed", ["legal"], closed=True),
        case("adult", ["legal"], adult=True),
        case("sanctioned", ["legal"], sanctioned=True),
        case("legalIssue", ["legal"], legalIssue=True),
        case("banned publisher stream host", ["legal"], url="https://stream.rt.com/live.m3u8"),
        case("banned publisher subdomain on proof", ["legal"], proof="https://live.cgtn.com/en"),
        case("look-alike of a banned domain is not banned", [], url="https://stream.notrt.com/live.m3u8"),
        case("licence and public both fail", ["licence", "public"], licensed=False, publicFree=False),
        case("all three fail", ["licence", "public", "legal"], licensed=False, publicFree=False, legalClear=False),
    ]


def samples_as_json():
    return {"note": "Generated by `python3 tool/streaming_compliance.py --dump-samples tool/compliance_samples.json`. "
                    "Used by test/features/streaming/channel_compliance_test.dart. Do not edit by hand.",
            "cases": sample_cases()}


def check_samples():
    """[(case name, expected, got)] for every sample the rules get WRONG."""
    wrong = []
    for c in sample_cases():
        got = sorted({g for g, _ in issues(c["channel"], DENY_FOR_SAMPLES)})
        if got != c["expect"]:
            wrong.append((c["name"], c["expect"], got))
    return wrong


def load_deny(root):
    try:
        with open(os.path.join(root, "assets/streaming/official_broadcasters.json"), encoding="utf-8") as f:
            r = json.load(f)
        return [x["domain"] if isinstance(x, dict) else x for x in r.get("deny", [])]
    except (OSError, ValueError):
        return []


def table(root):
    """(markdown, shown_count, hidden_count): one row per channel with its three answers."""
    deny = load_deny(root)
    rows, shown, hidden = [], 0, 0
    for rel in ("assets/streaming/channels.json", "assets/streaming/world_channels.json"):
        try:
            with open(os.path.join(root, rel), encoding="utf-8") as f:
                chans = json.load(f).get("channels", [])
        except (OSError, ValueError):
            continue
        for c in chans:
            bad = {g: r for g, r in issues(c, deny)}
            if bad:
                hidden += 1
            else:
                shown += 1
            mark = lambda g: "✅" if g not in bad else "❌ " + bad[g].replace("|", "/")
            rows.append(f"| {str(c.get('name', '?')).replace('|', '/')} | {c.get('country', '?')} | {mark('licence')} | "
                        f"{mark('public')} | {mark('legal')} | {'**दिखेगा**' if not bad else 'छिपा रहेगा'} |")
    head = ["| चैनल | देश | 1. लाइसेंस | 2. पब्लिक/ओपन | 3. कानूनी | ऐप में |", "|---|---|---|---|---|---|"]
    return "\n".join(head + rows), shown, hidden


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--dump-samples", default="")
    ap.add_argument("--table", default="", help="print the per-channel licence/public/legal table for this repo root")
    a = ap.parse_args(argv)
    if a.table:
        md, shown, hidden = table(a.table)
        print(f"{shown} चैनल तीनों गेट पास करके दिखेंगे, {hidden} छिपे रहेंगे.\n")
        print(md)
        return 0
    if a.dump_samples:
        with open(a.dump_samples, "w", encoding="utf-8") as f:
            json.dump(samples_as_json(), f, ensure_ascii=True, indent=1, sort_keys=True)
            f.write("\n")
        print("wrote", a.dump_samples)
        return 0
    wrong = check_samples()
    for n, e, g in wrong:
        print(f"WRONG: {n}: expected {e}, got {g}")
    print("compliance samples:", "ALL OK" if not wrong else f"{len(wrong)} wrong")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
