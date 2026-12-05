#!/usr/bin/env python3
"""ZEB Player - streaming SECURITY rules + repo audit (no Flutter needed).

Two jobs in one file:

  1. RULES (used by tool/streaming_world.py and by the tests): the very same rules as
     lib/features/streaming/stream_security.dart, written in Python so the GitHub check can
     run them without a phone.
       vet_url()          - is this link allowed at all?            (strict = catalogue channels)
       vet_redirect()     - may a redirect from A go to B?
       sniff_response()   - do the first bytes look like a program / script / archive?
       inspect_playlist() - is an HLS/DASH playlist clean (every link inside it checked)?

  2. AUDIT (`python3 tool/streaming_security.py --out security_report`): checks that
       * every bundled channel passes the strict rules,
       * a red-team list of 60+ bad links / files / playlists is ALL blocked and a list of good
         ones is ALL allowed,
       * the app source still has the security gate wired in (nobody removed it) and has none of
         the dangerous code patterns (accepting bad certificates, running programs, opening
         stream links in a browser, writing stream bytes to disk),
       * the Android manifest settings are reported.
     It writes SECURITY_REPORT.md + security.json and exits 1 if anything FAILS.

Honest limit (also shown in the report): no software can promise "100% virus free". What this
file does is close the ways a *stream* can bring something bad into the phone: only https links
to real domain names, no redirects to other kinds of links, no programs/scripts/archives disguised
as video, no playlists that point at such things. What it cannot see is a bug inside the video
decoder itself; that is why the player libraries must be kept up to date.
"""
import argparse, datetime, ipaddress, json, os, re, sys
from urllib.parse import urlsplit, urljoin

# ------------------------------------------------------------------ rule data
ALLOWED_SCHEMES_STANDARD = {"http", "https", "rtsp", "rtsps", "rtmp", "rtmps", "rtmpt", "rtp", "udp", "srt", "mms"}

# Programs, installers, scripts and archives: never a video, never allowed in a stream link.
DANGEROUS_EXT = (
    ".apk", ".xapk", ".apks", ".aab", ".exe", ".msi", ".dll", ".so", ".dex", ".jar", ".bat", ".cmd",
    ".sh", ".ps1", ".vbs", ".scr", ".com", ".zip", ".rar", ".7z", ".tar", ".dmg", ".iso", ".pkg",
    ".deb", ".rpm", ".js", ".wasm", ".lnk", ".jse", ".hta", ".reg", ".apkm",
)
# Extra, only for the catalogue (strict): a live channel link is never a web page or a document.
STRICT_EXTRA_EXT = (
    ".html", ".htm", ".php", ".asp", ".aspx", ".jsp", ".cgi", ".json", ".txt", ".pdf", ".doc", ".docx",
    ".xls", ".xlsx", ".ppt", ".pptx", ".svg", ".swf",
)
BLOCKED_MIME = (
    "application/x-msdownload", "application/vnd.android.package-archive", "application/x-sh",
    "application/java-archive", "application/zip", "application/x-zip-compressed", "application/x-executable",
    "application/x-dosexec", "application/x-apple-diskimage", "application/x-msi", "application/x-rar-compressed",
    "application/x-7z-compressed", "application/x-tar", "application/javascript", "text/javascript",
    "application/x-javascript", "application/x-shockwave-flash", "application/x-bat", "application/x-csh",
    "application/vnd.microsoft.portable-executable", "application/x-msdos-program", "application/pdf",
)
# First bytes of programs / scripts / archives (a "video" that starts like this is not a video).
BAD_MAGIC = (
    (b"MZ", "Windows program"), (b"\x7fELF", "Linux/Android program"), (b"PK\x03\x04", "zip/apk/jar archive"),
    (b"PK\x05\x06", "zip archive"), (b"dex\n", "Android dex code"), (b"#!", "script"),
    (b"Rar!", "rar archive"), (b"7z\xbc\xaf\x27\x1c", "7z archive"), (b"%PDF", "pdf document"),
    (b"\xca\xfe\xba\xbe", "java class / fat binary"), (b"\xcf\xfa\xed\xfe", "Mac program"),
    (b"\xfe\xed\xfa", "Mac program"), (b"\xd0\xcf\x11\xe0", "old Office document"),
)
BAD_TEXT_START = ("<script", "<?php", "<html", "<!doctype html", "<iframe", "javascript:", "powershell", "@echo off")
LOCAL_SUFFIXES = (".local", ".localhost", ".internal", ".lan", ".home", ".corp", ".intranet", ".home.arpa", ".localdomain")
DARK_SUFFIXES = (".onion", ".i2p", ".loki", ".exit")
BAD_WORDS = ["porn", "xvideo", "xnxx", "xhamster", "hentai", "redtube", "youporn", "brazzers", "chaturbate",
             "stripchat", "bongacams", "livejasmin", "spankbang", "eporner", "onlyfans", "camgirl", "pornhub", "xxnx"]
BAD_TOKENS = {"xxx", "sex", "sexy", "nude", "nudes", "nsfw", "erotic", "erotica", "escort", "escorts", "milf",
              "topless", "onion", "tor2web", "darknet", "darkweb", "deepweb"}

MAX_URL_LEN = 2048
MAX_REDIRECTS = 4
MAX_PLAYLIST_BYTES = 2_000_000
MAX_PLAYLIST_LINES = 50_000
MAX_PLAYLIST_HOSTS_STRICT = 8


# ------------------------------------------------------------------ helpers
def _ext_of(path):
    p = (path or "").lower().split(";")[0]
    base = p.rsplit("/", 1)[-1]
    return ("." + base.rsplit(".", 1)[-1]) if "." in base else ""


def _ip_of(host):
    h = (host or "").strip("[]")
    try:
        return ipaddress.ip_address(h)
    except ValueError:
        pass
    # 0x7f.1 / 2130706433 / 017700000001 style tricks: treat a purely numeric-ish host as an IP attempt
    if re.fullmatch(r"(0x[0-9a-f]+|\d+)(\.(0x[0-9a-f]+|\d+)){0,3}", h.lower()):
        return "numeric-trick"
    return None


def _adult_or_dark(parts):
    host = (parts.hostname or "").lower()
    if host.endswith(DARK_SUFFIXES):
        return "dark web address"
    low = (host + parts.path).lower()
    if any(w in low for w in BAD_WORDS):
        return "adult word in link"
    tokens = {t for t in re.split(r"[^a-z0-9]+", low) if t}
    if tokens & BAD_TOKENS:
        return "adult/dark word in link"
    return None


def vet_url(url, strict=False, allow_loopback=False):
    """(ok, reason). strict=True is for the catalogue (every channel the app lists on its own)."""
    if not isinstance(url, str) or not url.strip():
        return False, "empty link"
    if len(url) > MAX_URL_LEN:
        return False, "link too long"
    if any(ord(c) < 33 or ord(c) == 127 for c in url):
        return False, "spaces or control characters in link"
    try:
        p = urlsplit(url)
        port = p.port
    except ValueError:
        return False, "malformed link"
    scheme = (p.scheme or "").lower()
    host = (p.hostname or "").lower()
    if strict and scheme != "https":
        return False, "catalogue links must be https"
    if scheme not in ALLOWED_SCHEMES_STANDARD:
        return False, f"scheme '{scheme}' not allowed"
    if p.username is not None or p.password is not None or "@" in (p.netloc or ""):
        return False, "login/@ trick in link"
    if not host:
        return False, "no host"
    if host == "localhost" or host.endswith(LOCAL_SUFFIXES):
        return False, "local-network name"
    ip = _ip_of(host)
    if ip == "numeric-trick":
        return False, "disguised IP address"
    if ip is not None:
        if strict:
            return False, "catalogue links must use a domain name, not an IP"
        if (ip.is_loopback and not allow_loopback) or ip.is_link_local or ip.is_unspecified or ip.is_multicast or ip.is_reserved:
            return False, "loopback/link-local address"
    elif strict:
        if "." not in host:
            return False, "host is not a real domain"
        if any(label.startswith("xn--") for label in host.split(".")):
            return False, "look-alike (punycode) domain"
        if port not in (None, 443):
            return False, "unusual port"
    why = _adult_or_dark(p)
    if why:
        return False, why
    ext = _ext_of(p.path)
    if ext in DANGEROUS_EXT:
        return False, f"program/archive file ({ext})"
    if strict and ext in STRICT_EXTRA_EXT:
        return False, f"web page/document ({ext})"
    q = (p.query or "").lower()
    if re.search(r"(^|[=&])(javascript|data|file|content|intent):", q):
        return False, "dangerous scheme inside the link"
    return True, "ok"


def vet_redirect(from_url, to_url, strict=False):
    """A redirect may never go from https to http, and the new place must pass the same rules."""
    fs = (urlsplit(from_url).scheme or "").lower()
    ts = (urlsplit(to_url).scheme or "").lower()
    if fs == "https" and ts != "https":
        return False, "redirect downgrades https"
    # Loopback is refused unless the link already started on that same host (public -> 127.0.0.1 stays blocked).
    same_host = (urlsplit(from_url).hostname or "").lower() == (urlsplit(to_url).hostname or "").lower()
    return vet_url(to_url, strict=strict, allow_loopback=same_host and not strict)


def sniff_response(mime, head):
    """(ok, reason) from the content type and the first bytes."""
    m = (mime or "").split(";")[0].strip().lower()
    if m in BLOCKED_MIME:
        return False, f"content type {m}"
    b = bytes(head or b"")
    for magic, what in BAD_MAGIC:
        if b.startswith(magic):
            return False, f"file starts like a {what}"
    text = b[:512].decode("latin-1", "ignore").lstrip("\ufeff \t\r\n").lower()
    if any(text.startswith(s) for s in BAD_TEXT_START):
        return False, "file is a web page or script"
    return True, "ok"


_URI_ATTR = re.compile(r'URI="([^"]*)"', re.I)


def _playlist_links(text):
    for raw in text.splitlines():
        line = raw.strip()
        if not line:
            continue
        if line.startswith("#"):
            for m in _URI_ATTR.finditer(line):
                yield m.group(1)
        else:
            yield line


def inspect_playlist(text, base_url, strict=False):
    """(ok, reason). Checks an HLS (.m3u8) or DASH (.mpd) playlist and EVERY link inside it."""
    if text is None:
        return False, "no playlist"
    if len(text.encode("utf-8", "ignore")) > MAX_PLAYLIST_BYTES:
        return False, "playlist too big"
    if "\x00" in text:
        return False, "binary data in playlist"
    t = text.lstrip("\ufeff \t\r\n")
    low = t[:512].lower()
    if low.startswith("<?xml") or low.startswith("<mpd"):
        if re.search(r"<script|javascript:|<iframe", t, re.I):
            return False, "script inside DASH manifest"
        for m in re.finditer(r"<BaseURL[^>]*>([^<]+)</BaseURL>", t, re.I):
            ok, why = vet_url(urljoin(base_url, m.group(1).strip()), strict=strict)
            if not ok:
                return False, f"manifest link: {why}"
        return True, "ok"
    if not t.startswith("#EXTM3U"):
        return False, "not a playlist"
    if len(t.splitlines()) > MAX_PLAYLIST_LINES:
        return False, "playlist has too many lines"
    hosts = set()
    for link in _playlist_links(t):
        full = urljoin(base_url, link)
        ok, why = vet_url(full, strict=strict) if strict else vet_url(full, strict=False)
        if not ok:
            return False, f"playlist link: {why}"
        if strict and (urlsplit(base_url).scheme == "https") and urlsplit(full).scheme != "https":
            return False, "playlist link downgrades to http"
        hosts.add((urlsplit(full).hostname or "").lower())
    if strict and len(hosts) > MAX_PLAYLIST_HOSTS_STRICT:
        return False, "playlist uses too many different servers"
    return True, "ok"


# ------------------------------------------------------------------ red-team corpus (used by tests AND audit)
MUST_BLOCK_STRICT = [
    "http://example.com/live.m3u8",                        # not https
    "ftp://example.com/live.m3u8",
    "file:///sdcard/x.m3u8",
    "content://media/external/video/1",
    "intent://scan/#Intent;scheme=zxing;end",
    "javascript:alert(1)",
    "data:text/html;base64,PHNjcmlwdD4=",
    "https://user:pass@example.com/live.m3u8",             # login trick
    "https://example.com@evil.com/live.m3u8",              # @ trick
    "https://127.0.0.1/live.m3u8",
    "https://192.168.1.5/live.m3u8",
    "https://8.8.8.8/live.m3u8",                           # IP not allowed in catalogue
    "https://[::1]/live.m3u8",
    "https://2130706433/live.m3u8",                        # 127.0.0.1 as one number
    "https://0x7f.0.0.1/live.m3u8",
    "https://localhost/live.m3u8",
    "https://printer.local/live.m3u8",
    "https://router.lan/live.m3u8",
    "https://xn--80ak6aa92e.com/live.m3u8",                # punycode look-alike
    "https://example.com:8081/live.m3u8",                  # unusual port
    "https://example.com/app.apk",
    "https://example.com/setup.exe",
    "https://example.com/payload.dex",
    "https://example.com/archive.zip",
    "https://example.com/run.sh",
    "https://example.com/x.js",
    "https://example.com/page.html",
    "https://example.com/get.php?id=1",
    "https://example.com/doc.pdf",
    "https://abcdefgh.onion/live.m3u8",
    "https://xvideos.example.com/live.m3u8",
    "https://example.com/xxx/live.m3u8",
    "https://example.com/live.m3u8?next=javascript:alert(1)",
    "https://example.com/live .m3u8",                      # space
    "https://example.com/live\n.m3u8",                     # newline
    "https://example/live.m3u8",                           # no dot in host
    "",
    "   ",
    "https://" + "a" * 3000 + ".com/x.m3u8",
]
MUST_BLOCK_STANDARD = [
    "javascript:alert(1)", "file:///etc/passwd", "content://x", "intent://x", "data:text/plain,hi",
    "http://127.0.0.1/live.m3u8", "http://169.254.169.254/latest/meta-data/", "http://0.0.0.0/x", "http://localhost/x",
    "http://example.com/app.apk", "https://example.com/setup.exe", "https://example.com/x.zip",
    "https://u:p@example.com/x.m3u8", "http://2130706433/x.m3u8", "https://x.onion/a", "https://example.com/porn/a.m3u8",
]
MUST_ALLOW_STRICT = [
    "https://dw-live.akamaized.net/hls/live/2015525/dwstream1/index.m3u8",
    "https://abc-news-dmd-streams-1.akamaized.net/out/v1/701126012d044971b3fa89406a440133/index.m3u8",
    "https://c.mjh.nz/abc-me.m3u8",
    "https://example.com:443/live/index.m3u8?token=abc123&x=1",
    "https://sussex.example.org/essex/live.m3u8",          # "sex" inside a word is fine
]
MUST_ALLOW_STANDARD = [
    "http://192.168.1.20:8080/live/stream.m3u8",           # the person's own home server
    "http://example.com:8000/radio.mp3",
    "rtsp://camera.example.com/stream1",
    "https://example.com/live.m3u8",
]
BAD_BODIES = [
    (None, b"MZ\x90\x00\x03\x00\x00\x00"),
    (None, b"\x7fELF\x02\x01\x01"),
    (None, b"PK\x03\x04\x14\x00"),
    (None, b"dex\n035\x00"),
    (None, b"#!/bin/sh\nrm -rf /"),
    (None, b"<script>alert(1)</script>"),
    (None, b"<!DOCTYPE html><html>"),
    (None, b"%PDF-1.7"),
    ("application/vnd.android.package-archive", b"\x00\x00\x00\x00"),
    ("application/zip", b"\x00\x00\x00\x00"),
    ("application/javascript", b"var a=1"),
    ("application/x-msdownload", b"\x00"),
]
GOOD_BODIES = [
    ("application/vnd.apple.mpegurl", b"#EXTM3U\n#EXT-X-VERSION:3\n"),
    ("video/mp2t", b"\x47" + b"\x00" * 187 + b"\x47"),
    ("video/mp4", b"\x00\x00\x00\x18ftypmp42"),
    ("audio/mpeg", b"ID3\x03\x00"),
    ("application/dash+xml", b"<?xml version='1.0'?><MPD>"),
    (None, b"\x1a\x45\xdf\xa3"),
]
BAD_PLAYLISTS = [
    "#EXTM3U\n#EXTINF:10,\nhttp://example.com/seg.ts\n",                              # downgrade inside https playlist
    "#EXTM3U\n#EXTINF:10,\nhttps://example.com/evil.apk\n",
    "#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI=\"https://127.0.0.1/key\"\n#EXTINF:10,\nseg.ts\n",
    "#EXTM3U\n#EXTINF:10,\njavascript:alert(1)\n",
    "#EXTM3U\n#EXTINF:10,\nfile:///sdcard/x.ts\n",
    "#EXTM3U\n#EXTINF:10,\nhttps://user:p@example.com/seg.ts\n",
    "#EXTM3U\n#EXT-X-MAP:URI=\"https://example.com/init.exe\"\n#EXTINF:10,\nseg.ts\n",
    "<html><script>alert(1)</script></html>",
    "MZ\x90\x00",
    "#EXTM3U\n" + "\n".join(f"#EXTINF:1,\nhttps://h{i}.example.com/s.ts" for i in range(20)),   # 20 different servers
    "<?xml version='1.0'?><MPD><script>x</script></MPD>",
    "#EXTM3U\n#EXTINF:1,\nseg\x00.ts\n",
]
GOOD_PLAYLISTS = [
    "#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\nseg1.ts\n#EXTINF:6,\nseg2.ts\n",
    "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=800000\nlow/index.m3u8\n#EXT-X-STREAM-INF:BANDWIDTH=2000000\nhigh/index.m3u8\n",
    "#EXTM3U\n#EXT-X-KEY:METHOD=AES-128,URI=\"https://example.com/key.bin\"\n#EXTINF:6,\nhttps://cdn.example.com/a.ts\n",
    "<?xml version='1.0'?><MPD><Period><BaseURL>https://cdn.example.com/dash/</BaseURL></Period></MPD>",
]
PLAYLIST_BASE = "https://example.com/live/index.m3u8"


def run_red_team():
    """Returns a list of (kind, sample, expected, got_ok) for every case that went WRONG."""
    wrong = []
    for u in MUST_BLOCK_STRICT:
        if vet_url(u, strict=True)[0]:
            wrong.append(("strict-must-block", u[:80], "blocked", "allowed"))
    for u in MUST_BLOCK_STANDARD:
        if vet_url(u, strict=False)[0]:
            wrong.append(("standard-must-block", u[:80], "blocked", "allowed"))
    for u in MUST_ALLOW_STRICT:
        if not vet_url(u, strict=True)[0]:
            wrong.append(("strict-must-allow", u[:80], "allowed", "blocked: " + vet_url(u, strict=True)[1]))
    for u in MUST_ALLOW_STANDARD:
        if not vet_url(u, strict=False)[0]:
            wrong.append(("standard-must-allow", u[:80], "allowed", "blocked: " + vet_url(u, strict=False)[1]))
    for mime, body in BAD_BODIES:
        if sniff_response(mime, body)[0]:
            wrong.append(("body-must-block", repr(body[:20]), "blocked", "allowed"))
    for mime, body in GOOD_BODIES:
        if not sniff_response(mime, body)[0]:
            wrong.append(("body-must-allow", repr(body[:20]), "allowed", "blocked: " + sniff_response(mime, body)[1]))
    for t in BAD_PLAYLISTS:
        if inspect_playlist(t, PLAYLIST_BASE, strict=True)[0]:
            wrong.append(("playlist-must-block", t[:60].replace("\n", "|"), "blocked", "allowed"))
    for t in GOOD_PLAYLISTS:
        ok, why = inspect_playlist(t, PLAYLIST_BASE, strict=True)
        if not ok:
            wrong.append(("playlist-must-allow", t[:60].replace("\n", "|"), "allowed", "blocked: " + why))
    if vet_redirect("https://a.example.com/x", "http://b.example.com/x", strict=False)[0]:
        wrong.append(("redirect-must-block", "https->http", "blocked", "allowed"))
    return wrong


def samples_as_json():
    """The red-team lists as plain data, so the Dart tests use the very same samples."""
    return {
        "note": "Generated by `python3 tool/streaming_security.py --dump-samples tool/security_samples.json`. "
                "Used by test/features/streaming/stream_security_test.dart. Do not edit by hand.",
        "playlistBase": PLAYLIST_BASE,
        "mustBlockStrict": MUST_BLOCK_STRICT,
        "mustBlockStandard": MUST_BLOCK_STANDARD,
        "mustAllowStrict": MUST_ALLOW_STRICT,
        "mustAllowStandard": MUST_ALLOW_STANDARD,
        "badBodies": [{"mime": m, "hex": b.hex()} for m, b in BAD_BODIES],
        "goodBodies": [{"mime": m, "hex": b.hex()} for m, b in GOOD_BODIES],
        "badPlaylists": BAD_PLAYLISTS,
        "goodPlaylists": GOOD_PLAYLISTS,
    }


def red_team_size():
    return (len(MUST_BLOCK_STRICT) + len(MUST_BLOCK_STANDARD) + len(MUST_ALLOW_STRICT) + len(MUST_ALLOW_STANDARD)
            + len(BAD_BODIES) + len(GOOD_BODIES) + len(BAD_PLAYLISTS) + len(GOOD_PLAYLISTS) + 1)


# ------------------------------------------------------------------ the repo audit
class Audit:
    def __init__(self):
        self.rows = []  # (status, area, item, note)  status: PASS FAIL WARN INFO

    def add(self, status, area, item, note=""):
        self.rows.append((status, area, item, note))

    @property
    def fails(self):
        return [r for r in self.rows if r[0] == "FAIL"]

    @property
    def warns(self):
        return [r for r in self.rows if r[0] == "WARN"]


def _read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return None


def _load_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def audit_channel_files(root, a):
    rules = _load_json(os.path.join(root, "assets/streaming/official_broadcasters.json")) or {}
    deny = [x["domain"] if isinstance(x, dict) else x for x in rules.get("deny", [])]
    for rel in ("assets/streaming/channels.json", "assets/streaming/world_channels.json"):
        d = _load_json(os.path.join(root, rel))
        if d is None:
            a.add("FAIL" if rel.endswith("/channels.json") else "WARN", "channels", rel, "missing or not valid JSON")
            continue
        chans = d.get("channels", [])
        bad = 0
        for c in chans:
            cid = c.get("id", "?")
            problems = []
            if c.get("licensed") is not True:
                problems.append("not marked licensed")
            ok, why = vet_url(c.get("url", ""), strict=True)
            if not ok:
                problems.append("stream: " + why)
            ok, why = vet_url(c.get("proof", ""), strict=True)
            if not ok:
                problems.append("proof: " + why)
            host = (urlsplit(c.get("url", "")).hostname or "").lower()
            phost = (urlsplit(c.get("proof", "")).hostname or "").lower()
            for dd in deny:
                dd = dd.lower().strip(".")
                if host == dd or host.endswith("." + dd) or phost == dd or phost.endswith("." + dd):
                    problems.append(f"banned publisher {dd}")
            if not re.fullmatch(r"[A-Z]{2}", str(c.get("country", ""))):
                problems.append("country is not a 2-letter code")
            import streaming_compliance as comp  # lazy: it imports this module
            for gate, why2 in comp.issues(c, deny):
                problems.append(f"{gate} gate: {why2}")
            if problems:
                bad += 1
                a.add("FAIL", "channels", f"{rel} :: {cid}", "; ".join(problems))
        a.add("PASS" if bad == 0 else "FAIL", "channels", rel, f"{len(chans)} channels, {bad} break the strict rules")


# Code that must NOT appear in the streaming module (pattern, why).
FORBIDDEN_CODE = [
    (r"badCertificateCallback", "accepts bad/forged TLS certificates"),
    (r"allowLegacyUnsafeRenegotiation", "weakens TLS"),
    (r"Process\.(run|start)\s*\(", "runs programs on the phone"),
    (r"dart:ffi|DynamicLibrary\.", "loads native code"),
    (r"\b(launchUrl|launchUrlString|launch)\s*\(", "opens a link in another app/browser"),
    (r"\.writeAs(Bytes|String)(Sync)?\s*\(", "writes data to disk (stream bytes must never be saved)"),
    (r"openWrite\s*\(", "writes data to disk"),
    (r"JavaScriptMode\.unrestricted", "web view with free JavaScript"),
    (r"InstallPlugin|installApk|REQUEST_INSTALL_PACKAGES", "installs apps"),
]
# Gate wiring that MUST be present (file, pattern, why).
REQUIRED_WIRING = [
    ("lib/features/streaming/stream_security.dart", r"class StreamSecurity", "the security gate itself"),
    ("lib/features/streaming/channel_rules.dart", r"StreamSecurity\.vetUrl\(.*strict:\s*true", "every catalogue channel is vetted"),
    ("lib/features/streaming/stream_prober.dart", r"StreamSecurity\.vetRedirect", "redirects are vetted"),
    ("lib/features/streaming/stream_prober.dart", r"StreamSecurity\.vetResponse", "downloaded bytes are sniffed"),
    ("lib/features/streaming/stream_opener.dart", r"StreamSecurity\.vetPlaylist", "playlists are inspected before playing"),
    ("lib/features/streaming/stream_opener.dart", r"StreamSecurity\.vetUr[il]\(", "the link is vetted before opening"),
    ("lib/features/streaming/channels_screen.dart", r"ChannelWatcher", "broken channels are re-checked and hidden"),
    ("lib/features/streaming/channel_rules.dart", r"ChannelCompliance\.firstProblem", "the licence/public/legal gate decides what is shown"),
    ("lib/features/streaming/channel_compliance.dart", r"class ChannelCompliance", "the three-question gate itself"),
    ("lib/features/streaming/channel_catalog.dart", r"ProofPage\.stillThere", "the proof page is re-checked every round"),
    ("lib/features/streaming/channel_catalog.dart", r"ChannelRules\.isShowable\(c\.raw\)", "the gate is re-run on every re-check"),
]


def audit_deny_sync(root, a):
    """The deny list compiled into the app must equal the one in official_broadcasters.json."""
    rules = _load_json(os.path.join(root, "assets/streaming/official_broadcasters.json")) or {}
    from_json = {x["domain"] if isinstance(x, dict) else x for x in rules.get("deny", [])}
    src = _read(os.path.join(root, "lib/features/streaming/channel_compliance.dart")) or ""
    m = re.search(r"denyDomains\s*=\s*<String>\[(.*?)\]", src, re.S)
    from_dart = set(re.findall(r"'([a-z0-9.-]+)'", m.group(1))) if m else set()
    ok = bool(from_dart) and from_dart == from_json
    a.add("PASS" if ok else "FAIL", "legal", "deny list in the app = deny list in official_broadcasters.json",
          "" if ok else f"only in app: {sorted(from_dart - from_json)}; only in json: {sorted(from_json - from_dart)}")


def audit_allow_list(root, a):
    rules = _load_json(os.path.join(root, "assets/streaming/official_broadcasters.json"))
    if rules is None:
        a.add("FAIL", "legal", "official_broadcasters.json", "missing or not valid JSON")
        return
    allow = [x["domain"] if isinstance(x, dict) else x for x in rules.get("allow", [])]
    deny = [x["domain"] if isinstance(x, dict) else x for x in rules.get("deny", [])]
    dup = sorted({d for d in allow if allow.count(d) > 1})
    both = sorted(set(allow) & set(deny))
    badfmt = [d for d in allow if not re.fullmatch(r"[a-z0-9.-]+\.[a-z]{2,}", d)]
    for what, items in (("duplicate allow domains", dup), ("domain both allowed and denied", both), ("badly written domain", badfmt)):
        a.add("FAIL" if items else "PASS", "legal", what, ", ".join(items) if items else "none")


def audit_source(root, a):
    sdir = os.path.join(root, "lib/features/streaming")
    if not os.path.isdir(sdir):
        a.add("FAIL", "source", "lib/features/streaming", "folder not found")
        return
    hits = 0
    for fn in sorted(os.listdir(sdir)):
        if not fn.endswith(".dart"):
            continue
        text = _read(os.path.join(sdir, fn)) or ""
        code = "\n".join(l for l in text.splitlines() if not l.strip().startswith("//"))
        for pat, why in FORBIDDEN_CODE:
            if re.search(pat, code):
                hits += 1
                a.add("FAIL", "source", f"{fn}", f"forbidden code: {why}")
    a.add("PASS" if hits == 0 else "FAIL", "source", "dangerous code patterns", "none found" if hits == 0 else f"{hits} found")
    for rel, pat, why in REQUIRED_WIRING:
        text = _read(os.path.join(root, rel))
        ok = bool(text and re.search(pat, text))
        a.add("PASS" if ok else "FAIL", "wiring", f"{os.path.basename(rel)}: {why}", "" if ok else f"'{pat}' not found in {rel}")


def audit_manifest(root, a):
    cands = [os.path.join(root, p) for p in (
        "android_overrides/app/src/main/AndroidManifest.xml", "android/app/src/main/AndroidManifest.xml")]
    text = next((t for t in (_read(p) for p in cands) if t), None)
    if text is None:
        a.add("WARN", "android", "AndroidManifest.xml", "not found, could not check")
        return
    if 'usesCleartextTraffic="true"' in text:
        a.add("WARN", "android", "usesCleartextTraffic=true",
              "needed for http links a person pastes themselves. The built-in channel list is https-only and is enforced by "
              "StreamSecurity (strict), so channels never use cleartext.")
    else:
        a.add("PASS", "android", "cleartext traffic", "off")
    if "REQUEST_INSTALL_PACKAGES" in text:
        # Allowed ONLY for the app's own in-app update, and only while that code keeps its two locks:
        # a fixed https allow-list prefix and a SHA-256 check of the downloaded file before the installer opens.
        upd = _read(os.path.join(root, "lib/core/update/update_service.dart")) or ""
        locked = ("kZebUpdateAllowedPrefix" in upd and "'https://" in upd
                  and "_hashOk" in upd and "OpenFilex.open" in upd)
        if locked:
            a.add("PASS", "android", "REQUEST_INSTALL_PACKAGES",
                  "used only for the app's own update (https allow-list + SHA-256 check are in update_service.dart)")
        else:
            a.add("FAIL", "android", "REQUEST_INSTALL_PACKAGES",
                  "the app must not be able to install other apps (no locked self-update path found)")
    else:
        a.add("PASS", "android", "REQUEST_INSTALL_PACKAGES", "not requested")


def run_audit(root):
    a = Audit()
    wrong = run_red_team()
    for kind, sample, exp, got in wrong:
        a.add("FAIL", "red-team", f"{kind}: {sample}", f"expected {exp}, got {got}")
    a.add("PASS" if not wrong else "FAIL", "red-team", f"{red_team_size()} bad/good samples",
          "every bad one blocked, every good one allowed" if not wrong else f"{len(wrong)} wrong")
    audit_channel_files(root, a)
    audit_deny_sync(root, a)
    audit_allow_list(root, a)
    audit_source(root, a)
    audit_manifest(root, a)
    return a


def build_report(a):
    n_pass = sum(1 for r in a.rows if r[0] == "PASS")
    L = ["# ZEB Player - streaming SECURITY check", ""]
    verdict = "FAIL" if a.fails else "PASS"
    L.append(f"## नतीजा: **{'❌ FAIL' if a.fails else '✅ PASS'}** — {n_pass} जाँच पास, {len(a.fails)} फेल, {len(a.warns)} चेतावनी")
    L.append("")
    L.append("| | क्षेत्र | जाँच | नोट |\n|---|---|---|---|")
    icon = {"PASS": "✅", "FAIL": "❌", "WARN": "⚠️", "INFO": "ℹ️"}
    order = {"FAIL": 0, "WARN": 1, "PASS": 2, "INFO": 3}
    for st, area, item, note in sorted(a.rows, key=lambda r: order[r[0]]):
        L.append(f"| {icon[st]} | {area} | {item.replace('|', '/')} | {note.replace('|', '/')} |")
    L += ["", "## यह सिस्टम क्या रोकता है", "",
          "- सिर्फ़ https और असली domain नाम (catalogue के चैनल): IP, localhost, `.local`, `user@host` जैसी चालें, punycode look-alike और अजीब port बंद.",
          "- Redirect https से http पर नहीं जा सकता, और हर नई जगह पर वही नियम फिर लगते हैं.",
          "- `.apk .exe .dex .jar .zip .sh .js` जैसी फाइलें, और जो 'वीडियो' असल में program/script/archive की तरह शुरू होती है, सब बंद.",
          "- Playlist (m3u8/mpd) के अंदर का हर link जाँचा जाता है; किसी एक भी बुरे link पर पूरी playlist बंद.",
          "- Adult और dark-web link बंद. बंद/टूटे channel ऐप से हटते हैं, और ठीक होने पर लौट आते हैं.",
          "", "## ईमानदार सीमा", "",
          "कोई भी सॉफ़्टवेयर '100% वायरस-मुक्त' की गारंटी नहीं दे सकता. यह सिस्टम stream के रास्ते से बुरी चीज़ आने के रास्ते बंद करता है; "
          "video decoder (libVLC / Media3 / mpv) के अंदर का कोई अनजान bug इसकी पहुँच से बाहर है, इसलिए इन libraries को अपडेट रखें. "
          "यूज़र को 'सुरक्षित बनाने की पूरी कोशिश' कहें, '100% गारंटी' नहीं.", ""]
    return "\n".join(L), verdict


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=".")
    ap.add_argument("--out", default="security_report")
    ap.add_argument("--dump-samples", default="", help="write the red-team samples as JSON and exit")
    args = ap.parse_args(argv)
    if args.dump_samples:
        with open(args.dump_samples, "w", encoding="utf-8") as f:
            json.dump(samples_as_json(), f, ensure_ascii=True, indent=1, sort_keys=True)
            f.write("\n")
        print("wrote", args.dump_samples)
        return 0
    os.makedirs(args.out, exist_ok=True)
    a = run_audit(args.root)
    md, verdict = build_report(a)
    with open(os.path.join(args.out, "SECURITY_REPORT.md"), "w", encoding="utf-8") as f:
        f.write(md)
    with open(os.path.join(args.out, "security.json"), "w", encoding="utf-8") as f:
        json.dump({"verdict": verdict, "generatedAt": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
                   "rows": [{"status": s, "area": ar, "item": i, "note": n} for s, ar, i, n in a.rows]},
                  f, ensure_ascii=False, indent=1)
    with open(os.path.join(args.out, "verdict.txt"), "w", encoding="utf-8") as f:
        f.write(verdict)
    summ = os.environ.get("GITHUB_STEP_SUMMARY")
    if summ:
        with open(summ, "a", encoding="utf-8") as f:
            f.write(md)
    print(f"security verdict: {verdict} | fails: {len(a.fails)} | warnings: {len(a.warns)}")
    for st, ar, i, n in a.rows:
        if st == "FAIL":
            print(f"  FAIL [{ar}] {i} - {n}")
    return 1 if a.fails else 0


if __name__ == "__main__":
    sys.exit(main())
