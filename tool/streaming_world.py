#!/usr/bin/env python3
"""ZEB Player - world channel puller (no Flutter needed).

What it does
  1. Downloads the public iptv-org index (channels, streams, blocklist, countries).
  2. HYGIENE: drops closed channels, adult (is_nsfw / xxx), anything on the iptv-org blocklist
     (takedown / legal requests), streams that need special headers, non-https streams, and
     anything the link-safety words block.
  3. OFFICIAL ONLY: keeps a channel only if its website belongs to a broadcaster listed in
     assets/streaming/official_broadcasters.json ("allow"), and not in its "deny" list
     (sanctioned / propaganda / banned outlets).
  4. LIVE CHECK: the stream must really answer as a playlist/video from this server, and the
     broadcaster's own page (the "proof") must not be gone (404/410/no DNS).
  5. Writes world_channels.json in the SAME format the app reads (licensed + proof + own country),
     and a per-country report for EVERY country in the world.

Honest limit: a script cannot decide copyright by itself. "Official" here means: a human put the
broadcaster on the allow list, and everything else is filtered/verified by code.

Usage:  python3 tool/streaming_world.py --out world_report [--offline DIR]
"""
import argparse, concurrent.futures as cf, datetime, json, os, re, sys, urllib.request, urllib.error

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import streaming_security as sec  # the same security rules the app uses
import streaming_compliance as comp  # the three-question gate: licence + public + legal

API = "https://iptv-org.github.io/api/"
UA = "Mozilla/5.0 (compatible; ZEBPlayerWorldCheck/1.0)"

# Same idea as lib/features/streaming/link_safety.dart (kept small on purpose).
BAD_WORDS = ["porn", "xvideo", "xnxx", "xhamster", "hentai", "redtube", "youporn", "brazzers", "chaturbate",
             "stripchat", "bongacams", "livejasmin", "spankbang", "eporner", "onlyfans", "camgirl", "pornhub"]
BAD_TOKENS = {"xxx", "sex", "sexy", "nude", "nudes", "nsfw", "erotic", "erotica", "escort", "escorts", "milf", "topless",
              "onion", "tor2web", "darknet", "darkweb", "deepweb"}


# ------------------------------------------------------------------ small helpers
def host_of(url):
    m = re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*://([^/:?#]+)", url or "")
    return m.group(1).lower() if m else ""


def host_matches(host, domain):
    host, domain = host.lower().strip("."), domain.lower().strip(".")
    return bool(host) and (host == domain or host.endswith("." + domain))


def matches_any(host, domains):
    return any(host_matches(host, d) for d in domains)


def unsafe_link(url):
    low = (url or "").lower()
    host = host_of(low)
    if host.endswith((".onion", ".i2p", ".loki", ".exit")):
        return True
    if any(w in low for w in BAD_WORDS):
        return True
    tokens = {t for t in re.split(r"[^a-z0-9]+", host + re.sub(r"^[a-z]+://[^/]+", "", low)) if t}
    return bool(tokens & BAD_TOKENS)


def _only_web(url):
    """Only http/https may be opened: never file:// or ftp:// (this is why the urllib calls below are safe)."""
    if not str(url).lower().startswith(("http://", "https://")):
        raise ValueError("blocked non-web URL")
    return url


def fetch(url, timeout=30):
    req = urllib.request.Request(_only_web(url), headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=timeout) as r:  # nosemgrep: python.lang.security.audit.dynamic-urllib-use-detected.dynamic-urllib-use-detected
        return r.read()


def load_index(offline_dir):
    out = {}
    for name in ("channels", "streams", "blocklist", "countries"):
        if offline_dir:
            with open(os.path.join(offline_dir, name + ".json"), encoding="utf-8") as f:
                out[name] = json.load(f)
        else:
            out[name] = json.loads(fetch(API + name + ".json", 120).decode("utf-8"))
    return out


# ------------------------------------------------------------------ the filtering (pure, testable)
def select_candidates(index, allow_domains, deny_domains):
    """Returns (per_country, candidates).

    per_country[code] = {name, total, clean, official, ...}  (every country of the world is present)
    candidates = channels that passed hygiene AND are official, each with its stream urls (best first).
    """
    countries = {c["code"].upper(): c["name"] for c in index["countries"] if len(str(c.get("code", ""))) == 2}
    blocked = {b.get("channel") for b in index["blocklist"] if b.get("channel")}
    streams_by = {}
    for s in index["streams"]:
        ch = s.get("channel")
        if ch:
            streams_by.setdefault(ch, []).append(s)

    per = {code: {"name": name, "total": 0, "clean": 0, "official": 0, "live": 0, "shipped": 0,
                  "dropped": {}} for code, name in countries.items()}

    def drop(code, why):
        d = per[code]["dropped"]
        d[why] = d.get(why, 0) + 1

    candidates = []
    for ch in index["channels"]:
        code = str(ch.get("country") or "").upper()
        if code not in per:
            continue
        per[code]["total"] += 1
        cid = ch.get("id")
        web = ch.get("website") or ""
        whost = host_of(web)
        # ---- hygiene
        if ch.get("closed"):
            drop(code, "closed"); continue
        if ch.get("is_nsfw") or "xxx" in (ch.get("categories") or []):
            drop(code, "adult"); continue
        if cid in blocked:
            drop(code, "on blocklist (takedown/legal)"); continue
        if matches_any(whost, deny_domains):
            drop(code, "banned/sanctioned publisher"); continue
        if unsafe_link(web) or not sec.vet_url(web, strict=True)[0]:
            drop(code, "unsafe website"); continue
        per[code]["clean"] += 1
        # ---- official only
        if not web.startswith("https://") or not matches_any(whost, allow_domains):
            drop(code, "not on the official-broadcaster list"); continue
        per[code]["official"] += 1
        good = []
        for s in streams_by.get(cid, []):
            u = s.get("url") or ""
            if not u.startswith("https://"):
                continue
            if s.get("referrer") or s.get("user_agent"):
                continue  # needs special headers: the app cannot promise it plays
            if matches_any(host_of(u), deny_domains) or unsafe_link(u):
                continue
            if not sec.vet_url(u, strict=True)[0]:
                continue  # IP address, odd port, program/page file, look-alike domain ...
            good.append(s)
        if not good:
            drop(code, "no plain https stream"); continue
        order = {"2160p": 0, "1080p": 1, "720p": 2, "576p": 3, "480p": 4, "360p": 5}
        good.sort(key=lambda s: order.get(str(s.get("quality") or ""), 9))
        candidates.append({"id": cid, "name": ch.get("name") or cid, "country": code,
                           "countryName": countries[code], "website": web, "categories": ch.get("categories") or [],
                           "streams": [s["url"] for s in good][:4]})
    return per, candidates


def review_domains(index, allow_domains, deny_domains, limit=300):
    """Websites that are clean but NOT on the allow list yet: the human 'research' list."""
    blocked = {b.get("channel") for b in index["blocklist"] if b.get("channel")}
    count = {}
    for ch in index["channels"]:
        web = ch.get("website") or ""
        h = host_of(web)
        if not web.startswith("https://") or ch.get("closed") or ch.get("is_nsfw") or ch.get("id") in blocked:
            continue
        if matches_any(h, allow_domains) or matches_any(h, deny_domains) or unsafe_link(web):
            continue
        key = (str(ch.get("country") or "").upper(), h.removeprefix("www."))
        count[key] = count.get(key, 0) + 1
    return sorted(count.items(), key=lambda kv: -kv[1])[:limit]


# ------------------------------------------------------------------ live checks (network)
class _SafeRedirect(urllib.request.HTTPRedirectHandler):
    """Every redirect is vetted: never https -> http, never to a program/IP/odd place, at most 4 hops."""
    max_redirections = sec.MAX_REDIRECTS

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        ok, why = sec.vet_redirect(req.full_url, newurl, strict=True)
        if not ok:
            raise urllib.error.URLError("security: " + why)
        return super().redirect_request(req, fp, code, msg, headers, newurl)


_OPENER = urllib.request.build_opener(_SafeRedirect)
PLAYLIST_READ = 262144


def probe_stream(url, timeout=10):
    """(ok, why). A real playlist or video must come back, and it must pass the SECURITY gate:
    safe redirects only, no program/archive/script bytes, and (for playlists) every link inside is clean."""
    ok, why = sec.vet_url(url, strict=True)
    if not ok:
        return False, "security: " + why
    try:
        req = urllib.request.Request(_only_web(url), headers={"User-Agent": UA})
        with _OPENER.open(req, timeout=timeout) as r:  # nosemgrep: python.lang.security.audit.dynamic-urllib-use-detected.dynamic-urllib-use-detected
            ctype = (r.headers.get("Content-Type") or "").lower()
            final = r.geturl()
            head = r.read(PLAYLIST_READ)
        ok, why = sec.vet_url(final, strict=True)
        if not ok:
            return False, "security: final address: " + why
        ok, why = sec.sniff_response(ctype, head[:4096])
        if not ok:
            return False, "security: " + why
        is_playlist = b"#EXTM3U" in head[:2048] or b"<MPD" in head[:2048]
        if is_playlist:
            if len(head) >= PLAYLIST_READ:  # cut in the middle of a line: drop the half line
                head = head[: head.rfind(b"\n") + 1] or head
            ok, why = sec.inspect_playlist(head.decode("utf-8", "ignore"), final, strict=True)
            if not ok:
                return False, "security: " + why
            return True, "ok"
        if "mpegurl" in ctype or ctype.startswith("video/"):
            return True, "ok"
        return False, "not a video/playlist"
    except urllib.error.HTTPError as e:
        return False, f"HTTP {e.code}"
    except urllib.error.URLError as e:
        if str(e.reason).startswith("security:"):
            return False, str(e.reason)
        return False, type(e.reason).__name__ if not isinstance(e.reason, str) else e.reason
    except Exception as e:  # DNS, timeout, TLS ...
        return False, type(e).__name__


def probe_proof(url, timeout=12):
    """(status, why). status: ok | note | bad.  404/410/no DNS = bad. 403/429/5xx = note (site refuses robots)."""
    try:
        req = urllib.request.Request(_only_web(url), headers={"User-Agent": UA})
        with urllib.request.urlopen(req, timeout=timeout) as r:  # nosemgrep: python.lang.security.audit.dynamic-urllib-use-detected.dynamic-urllib-use-detected
            return "ok", str(r.status)
    except urllib.error.HTTPError as e:
        if e.code in (404, 410):
            return "bad", f"HTTP {e.code}"
        return "note", f"HTTP {e.code}"
    except Exception as e:
        return "bad", type(e).__name__


def verify(candidates, per, probe_s=probe_stream, probe_p=probe_proof, workers=24):
    """Adds live results. Returns (shipped_entries, rejected[(name,country,why)])."""
    def one(c):
        pst, pwhy = probe_p(c["website"])
        if pst == "bad":
            return c, None, f"proof page: {pwhy}", pst
        reasons = []
        for u in c["streams"]:
            ok, why = probe_s(u)
            if ok:
                return c, u, "", pst
            reasons.append(why)
        sec_why = next((r for r in reasons if isinstance(r, str) and r.startswith("security:")), "")
        return c, None, sec_why or "stream did not answer", pst

    shipped, rejected = [], []
    with cf.ThreadPoolExecutor(max_workers=workers) as ex:
        for c, url, why, pst in ex.map(one, candidates):
            if url is None:
                rejected.append((c["name"], c["country"], why))
                continue
            per[c["country"]]["live"] += 1
            shipped.append(comp.stamp({
                "id": "w-" + c["id"], "name": c["name"], "country": c["country"], "countryName": c["countryName"],
                "category": (c["categories"][0].capitalize() if c["categories"] else ""),
                "url": url, "proof": c["website"],
                "verifiedAt": datetime.date.today().isoformat(), "source": "iptv-org + official_broadcasters.json",
            }))
    return shipped, rejected


def drop_already_known(shipped, known_urls, per):
    out = []
    for e in shipped:
        if e["url"] in known_urls:
            continue
        out.append(e)
        per[e["country"]]["shipped"] += 1
    return out


# ------------------------------------------------------------------ report
def build_report(per, shipped, rejected, review, ran_live):
    total_countries = len(per)
    with_ch = sorted((c for c in per if per[c]["shipped"] > 0), key=lambda c: (-per[c]["shipped"], per[c]["name"]))
    L = ["# ZEB Player - दुनिया के चैनल: जाँच + गिनती", ""]
    L.append(f"## नतीजा: **{len(shipped)} चैनल** तैयार, **{len(with_ch)} देशों** के (दुनिया के {total_countries} देशों में से)")
    L.append("")
    if not ran_live:
        L.append("_Live जाँच नहीं हुई (offline मोड)._\n")
    L.append("हर चैनल यह सब पास करके आया: बंद नहीं, adult नहीं, blocklist में नहीं, banned publisher नहीं, "
             "official broadcaster की list में, https stream बिना खास header के, stream अभी सच में जवाब देता है, "
             "और broadcaster का अपना पेज (proof) मौजूद है.\n")
    L.append("## देश-वार गिनती (दुनिया का हर देश)\n")
    L.append("| देश | कोड | index में कुल | साफ़ (hygiene पास) | official | live जाँच पास | **ऐप में दिखेंगे** |")
    L.append("|---|---|---|---|---|---|---|")
    for code in with_ch:
        p = per[code]
        L.append(f"| {p['name']} | {code} | {p['total']} | {p['clean']} | {p['official']} | {p['live']} | **{p['shipped']}** |")
    zero = [c for c in per if per[c]["shipped"] == 0]
    L.append("")
    L.append(f"## जिन {len(zero)} देशों से अभी कोई चैनल नहीं\n")
    L.append("इनके चैनल इसलिए नहीं आए कि कोई official free stream allow list में नहीं है (या जाँच पास नहीं हुई). "
             "यह कमी नहीं, सावधानी है: बिना भरोसे वाला कोई चैनल नहीं दिखाया जाता.\n")
    L.append(", ".join(f"{per[c]['name']} ({c})" for c in sorted(zero, key=lambda c: per[c]["name"])) or "कोई नहीं")
    L.append("")
    L.append("## जो चैनल जाँच में गिरे (और क्यों)\n")
    if rejected:
        L.append("| चैनल | देश | वजह |\n|---|---|---|")
        for n, c, w in sorted(rejected, key=lambda x: (x[1], x[0])):
            L.append(f"| {n.replace('|', '/')} | {c} | {w} |")
    else:
        L.append("कोई नहीं.")
    L.append("")
    drops = {}
    for p in per.values():
        for k, v in p["dropped"].items():
            drops[k] = drops.get(k, 0) + v
    L.append("## पूरी दुनिया में कितने क्यों हटे\n")
    L.append("| वजह | गिनती |\n|---|---|")
    for k, v in sorted(drops.items(), key=lambda kv: -kv[1]):
        L.append(f"| {k} | {v} |")
    L.append("")
    L.append("## अगला रिसर्च: ये साफ़ वेबसाइटें अभी allow list में नहीं हैं\n")
    L.append("अगर इनमें से कोई broadcaster खुद अपना stream मुफ़्त और officially देता है, तो उसका domain "
             "`assets/streaming/official_broadcasters.json` की `allow` list में जोड़ दें; अगली बार वह देश भर जाएगा.\n")
    L.append("| देश | वेबसाइट | index में चैनल |\n|---|---|---|")
    for (code, dom), n in review[:80]:
        L.append(f"| {code} | {dom} | {n} |")
    L.append("")
    return "\n".join(L)


# ------------------------------------------------------------------ main
def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="world_report")
    ap.add_argument("--offline", default="", help="folder with channels/streams/blocklist/countries .json (tests)")
    ap.add_argument("--allow-file", default="assets/streaming/official_broadcasters.json")
    ap.add_argument("--main-list", default="assets/streaming/channels.json")
    ap.add_argument("--no-live", action="store_true", help="skip the network probes (tests)")
    a = ap.parse_args(argv)
    os.makedirs(a.out, exist_ok=True)

    rules = json.load(open(a.allow_file, encoding="utf-8"))
    allow = [x["domain"] if isinstance(x, dict) else x for x in rules["allow"]]
    deny = [x["domain"] if isinstance(x, dict) else x for x in rules["deny"]]
    index = load_index(a.offline)
    per, cands = select_candidates(index, allow, deny)
    review = review_domains(index, allow, deny)

    if a.no_live:
        shipped, rejected = [], []
    else:
        shipped, rejected = verify(cands, per)
    known = set()
    try:
        known = {c.get("url") for c in json.load(open(a.main_list, encoding="utf-8")).get("channels", [])}
    except Exception:
        pass
    shipped = drop_already_known(shipped, known, per)
    # LAST GATE: licence + public + legal must all be clear for every entry, or it is not written.
    clear = []
    for e in shipped:
        bad = comp.issues(e, deny)
        if bad:
            rejected.append((e["name"], e["country"], "compliance: " + "; ".join(f"{g}: {r}" for g, r in bad)))
            per[e["country"]]["shipped"] -= 1
        else:
            clear.append(e)
    shipped = clear
    shipped.sort(key=lambda e: (e["countryName"], e["name"]))

    doc = {"version": 1,
           "note": "Generated by tool/streaming_world.py. Every entry passed: hygiene, official-broadcaster list, live stream check, proof page check. Do not edit by hand; re-run the WORLD CHANNELS workflow.",
           "generatedAt": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
           "channels": shipped}
    with open(os.path.join(a.out, "world_channels.json"), "w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
    md = build_report(per, shipped, rejected, review, not a.no_live)
    with open(os.path.join(a.out, "WORLD_REPORT.md"), "w", encoding="utf-8") as f:
        f.write(md)
    summ = os.environ.get("GITHUB_STEP_SUMMARY")
    if summ:
        with open(summ, "a", encoding="utf-8") as f:
            f.write(md)
    print(f"channels shipped: {len(shipped)} | countries: {len({e['country'] for e in shipped})} | rejected: {len(rejected)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
