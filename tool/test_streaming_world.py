"""Offline tests for tool/streaming_world.py (no internet). Run: python3 -m unittest discover -s tool -p 'test_streaming_world.py'"""
import json, os, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(__file__))
# The tests call the tools' main(); never let them write fake reports into the real GitHub run summary.
os.environ.pop("GITHUB_STEP_SUMMARY", None)
import streaming_world as w

ALLOW = ["dw.com", "aljazeera.com"]
DENY = ["rt.com"]


def ch(id, country="DE", web="https://www.dw.com/en", **kw):
    d = {"id": id, "name": id, "country": country, "website": web, "categories": ["news"], "is_nsfw": False, "closed": None}
    d.update(kw)
    return d


def st(channel, url="https://x.example.net/live.m3u8", **kw):
    d = {"channel": channel, "url": url, "quality": "720p"}
    d.update(kw)
    return d


def index(channels, streams, blocklist=()):
    return {"channels": channels, "streams": streams, "blocklist": [{"channel": b} for b in blocklist],
            "countries": [{"name": "Germany", "code": "DE"}, {"name": "Qatar", "code": "QA"}, {"name": "Tuvalu", "code": "TV"}]}


class Selection(unittest.TestCase):
    def run_sel(self, channels, streams, blocklist=()):
        return w.select_candidates(index(channels, streams, blocklist), ALLOW, DENY)

    def test_good_channel_passes(self):
        per, c = self.run_sel([ch("A")], [st("A")])
        self.assertEqual([x["id"] for x in c], ["A"])
        self.assertEqual(per["DE"]["official"], 1)

    def test_every_country_is_listed_even_with_zero(self):
        per, c = self.run_sel([ch("A")], [st("A")])
        self.assertEqual(set(per), {"DE", "QA", "TV"})
        self.assertEqual(per["TV"]["total"], 0)

    def test_closed_adult_blocklisted_denied_are_dropped(self):
        chans = [ch("closed", closed="2020-01-01"), ch("adult", is_nsfw=True), ch("xxxcat", categories=["xxx"]),
                 ch("blk"), ch("rt", web="https://www.rt.com/x")]
        sts = [st(x["id"]) for x in chans]
        per, c = self.run_sel(chans, sts, blocklist=["blk"])
        self.assertEqual(c, [])
        d = per["DE"]["dropped"]
        for why in ("closed", "adult", "on blocklist (takedown/legal)", "banned/sanctioned publisher"):
            self.assertIn(why, d)

    def test_not_on_official_list_is_dropped(self):
        per, c = self.run_sel([ch("N", web="https://random-iptv.example.com")], [st("N")])
        self.assertEqual(c, [])
        self.assertEqual(per["DE"]["clean"], 1)
        self.assertEqual(per["DE"]["official"], 0)

    def test_lookalike_domain_is_not_official(self):
        per, c = self.run_sel([ch("F", web="https://notdw.com"), ch("G", web="https://dw.com.evil.io")], [st("F"), st("G")])
        self.assertEqual(c, [])

    def test_plain_http_site_is_dropped(self):
        per, c = self.run_sel([ch("H", web="http://www.dw.com")], [st("H")])
        self.assertEqual(c, [])

    def test_streams_needing_headers_or_http_are_skipped(self):
        per, c = self.run_sel([ch("A")], [st("A", referrer="https://x"), st("A", url="http://x/live.m3u8"), st("A", user_agent="Foo")])
        self.assertEqual(c, [])
        self.assertIn("no plain https stream", per["DE"]["dropped"])

    def test_unsafe_stream_url_is_skipped(self):
        per, c = self.run_sel([ch("A")], [st("A", url="https://cdn.example.com/xxx/live.m3u8")])
        self.assertEqual(c, [])

    def test_best_quality_first(self):
        per, c = self.run_sel([ch("A")], [st("A", url="https://a.example.net/360.m3u8", quality="360p"), st("A", url="https://a.example.net/1080.m3u8", quality="1080p")])
        self.assertEqual(c[0]["streams"][0], "https://a.example.net/1080.m3u8")

    def test_security_gate_drops_ip_port_and_program_streams(self):
        per, c = self.run_sel([ch("A")], [st("A", url="https://8.8.8.8/a.m3u8"), st("A", url="https://x.example.net:8443/a.m3u8"),
                                         st("A", url="https://x.example.net/update.apk"), st("A", url="https://x.example.net/page.html")])
        self.assertEqual(c, [])

    def test_essex_style_names_are_not_blocked(self):
        self.assertFalse(w.unsafe_link("https://www.essex.example.org/live.m3u8"))
        self.assertTrue(w.unsafe_link("https://cdn.example.com/xxx/live.m3u8"))
        self.assertTrue(w.unsafe_link("http://abcdefghijklmnop.onion/x"))

    def test_review_list_shows_clean_unlisted_sites(self):
        idx = index([ch("N", country="QA", web="https://random.example.com"), ch("A")], [])
        r = w.review_domains(idx, ALLOW, DENY)
        self.assertEqual(r[0][0], ("QA", "random.example.com"))


class Verify(unittest.TestCase):
    def cands(self):
        return [
            {"id": "ok", "name": "OK", "country": "DE", "countryName": "Germany", "website": "https://dw.com", "categories": ["news"], "streams": ["https://a.example.net/1.m3u8"]},
            {"id": "dead", "name": "Dead", "country": "DE", "countryName": "Germany", "website": "https://dw.com", "categories": [], "streams": ["https://a.example.net/dead.m3u8"]},
            {"id": "gone", "name": "Gone", "country": "QA", "countryName": "Qatar", "website": "https://aljazeera.com/gone", "categories": [], "streams": ["https://a.example.net/1.m3u8"]},
            {"id": "second", "name": "Second", "country": "QA", "countryName": "Qatar", "website": "https://aljazeera.com", "categories": [], "streams": ["https://a.example.net/dead.m3u8", "https://a.example.net/2.m3u8"]},
        ]

    def test_live_and_proof_checks(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        ps = lambda u: ("dead" not in u, "x")
        pp = lambda u: ("bad", "HTTP 404") if "gone" in u else ("ok", "200")
        shipped, rejected = w.verify(self.cands(), per, probe_s=ps, probe_p=pp, workers=2)
        self.assertEqual({e["id"] for e in shipped}, {"w-ok", "w-second"})
        self.assertEqual({r[0] for r in rejected}, {"Dead", "Gone"})
        second = next(e for e in shipped if e["id"] == "w-second")
        self.assertEqual(second["url"], "https://a.example.net/2.m3u8")

    def test_security_failure_reason_is_reported(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        ps = lambda u: (False, "security: file starts like a Windows program")
        shipped, rejected = w.verify(self.cands()[:1], per, probe_s=ps, probe_p=lambda u: ("ok", "200"), workers=1)
        self.assertEqual(shipped, [])
        self.assertIn("security:", rejected[0][2])

    def test_output_matches_the_app_rules(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        shipped, _ = w.verify(self.cands()[:1], per, probe_s=lambda u: (True, ""), probe_p=lambda u: ("ok", "200"))
        e = shipped[0]
        self.assertIs(e["licensed"], True)
        self.assertRegex(e["country"], r"^[A-Z]{2}$")
        self.assertTrue(e["proof"].startswith("https://"))
        self.assertTrue(e["url"].startswith("https://"))

    def test_shipped_entries_carry_the_three_answers(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        shipped, _ = w.verify(self.cands()[:1], per, probe_s=lambda u: (True, ""), probe_p=lambda u: ("ok", "200"))
        e = shipped[0]
        self.assertIs(e["licensed"], True)
        self.assertIn(e["basis"], ("official-free", "public-domain", "open-license"))
        self.assertIs(e["publicFree"], True)
        self.assertIs(e["legalClear"], True)
        self.assertEqual(w.comp.issues(e, DENY), [])

    def test_already_known_stream_is_not_duplicated(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        shipped, _ = w.verify(self.cands()[:1], per, probe_s=lambda u: (True, ""), probe_p=lambda u: ("ok", "200"))
        self.assertEqual(w.drop_already_known(shipped, {"https://a.example.net/1.m3u8"}, per), [])


class FakeResponse:
    def __init__(self, body, ctype, url):
        self._b, self.headers, self._u = body, {"Content-Type": ctype}, url
    def __enter__(self): return self
    def __exit__(self, *a): return False
    def read(self, n=-1): return self._b[:n] if n >= 0 else self._b
    def geturl(self): return self._u


class FakeOpener:
    def __init__(self, resp): self.resp = resp
    def open(self, req, timeout=0): return self.resp


class SecureProbe(unittest.TestCase):
    def probe(self, body, ctype, final="https://cdn.example.net/live/index.m3u8"):
        old = w._OPENER
        w._OPENER = FakeOpener(FakeResponse(body, ctype, final))
        try:
            return w.probe_stream("https://cdn.example.net/live/index.m3u8")
        finally:
            w._OPENER = old

    def test_clean_playlist_passes(self):
        ok, why = self.probe(b"#EXTM3U\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\nseg1.ts\n", "application/vnd.apple.mpegurl")
        self.assertTrue(ok, why)

    def test_playlist_pointing_at_a_program_is_refused(self):
        ok, why = self.probe(b"#EXTM3U\n#EXTINF:6,\nhttps://cdn.example.net/evil.apk\n", "application/vnd.apple.mpegurl")
        self.assertFalse(ok)
        self.assertTrue(why.startswith("security:"), why)

    def test_program_pretending_to_be_video_is_refused(self):
        ok, why = self.probe(b"MZ\x90\x00\x03", "video/mp4")
        self.assertFalse(ok)
        self.assertTrue(why.startswith("security:"), why)

    def test_a_redirect_that_lands_on_an_ip_is_refused(self):
        ok, why = self.probe(b"#EXTM3U\n", "application/vnd.apple.mpegurl", final="https://8.8.8.8/x.m3u8")
        self.assertFalse(ok)
        self.assertTrue(why.startswith("security:"), why)

    def test_unsafe_start_link_is_refused_without_any_request(self):
        ok, why = w.probe_stream("http://example.com/live.m3u8")
        self.assertFalse(ok)
        self.assertTrue(why.startswith("security:"), why)


class RulesFile(unittest.TestCase):
    def test_allow_list_is_clean(self):
        import re as _re
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "streaming", "official_broadcasters.json")
        with open(path, encoding="utf-8") as f:
            r = json.load(f)
        allow = [x["domain"] for x in r["allow"]]
        deny = [x["domain"] for x in r["deny"]]
        self.assertEqual(len(allow), len(set(allow)), "duplicate allow domain")
        self.assertEqual(set(allow) & set(deny), set(), "a domain is both allowed and denied")
        for d in allow:
            self.assertRegex(d, r"^[a-z0-9.-]+\.[a-z]{2,}$")


class EndToEnd(unittest.TestCase):
    def test_main_offline_writes_files(self):
        with tempfile.TemporaryDirectory() as d:
            idx = index([ch("A")], [st("A")])
            for k, v in idx.items():
                json.dump(v, open(os.path.join(d, k + ".json"), "w"))
            rules = os.path.join(d, "rules.json")
            json.dump({"allow": ALLOW, "deny": DENY}, open(rules, "w"))
            out = os.path.join(d, "out")
            self.assertEqual(w.main(["--out", out, "--offline", d, "--allow-file", rules, "--main-list", "none.json", "--no-live"]), 0)
            self.assertTrue(os.path.exists(os.path.join(out, "WORLD_REPORT.md")))
            doc = json.load(open(os.path.join(out, "world_channels.json")))
            self.assertEqual(doc["channels"], [])  # --no-live ships nothing: unverified is never shipped
            self.assertIn("Tuvalu", open(os.path.join(out, "WORLD_REPORT.md"), encoding="utf-8").read())

    def test_real_rules_file_is_valid(self):
        p = os.path.join(os.path.dirname(__file__), "..", "assets", "streaming", "official_broadcasters.json")
        r = json.load(open(p))
        self.assertTrue(r["allow"] and r["deny"])
        self.assertFalse({x["domain"] for x in r["allow"]} & {x["domain"] for x in r["deny"]})


if __name__ == "__main__":
    unittest.main()
