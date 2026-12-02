"""Offline tests for tool/streaming_world.py (no internet). Run: python3 -m unittest discover -s tool -p 'test_streaming_world.py'"""
import json, os, sys, tempfile, unittest
sys.path.insert(0, os.path.dirname(__file__))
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
        per, c = self.run_sel([ch("A")], [st("A", url="https://a/360.m3u8", quality="360p"), st("A", url="https://a/1080.m3u8", quality="1080p")])
        self.assertEqual(c[0]["streams"][0], "https://a/1080.m3u8")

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
            {"id": "ok", "name": "OK", "country": "DE", "countryName": "Germany", "website": "https://dw.com", "categories": ["news"], "streams": ["https://a/1.m3u8"]},
            {"id": "dead", "name": "Dead", "country": "DE", "countryName": "Germany", "website": "https://dw.com", "categories": [], "streams": ["https://a/dead.m3u8"]},
            {"id": "gone", "name": "Gone", "country": "QA", "countryName": "Qatar", "website": "https://aljazeera.com/gone", "categories": [], "streams": ["https://a/1.m3u8"]},
            {"id": "second", "name": "Second", "country": "QA", "countryName": "Qatar", "website": "https://aljazeera.com", "categories": [], "streams": ["https://a/dead.m3u8", "https://a/2.m3u8"]},
        ]

    def test_live_and_proof_checks(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        ps = lambda u: ("dead" not in u, "x")
        pp = lambda u: ("bad", "HTTP 404") if "gone" in u else ("ok", "200")
        shipped, rejected = w.verify(self.cands(), per, probe_s=ps, probe_p=pp, workers=2)
        self.assertEqual({e["id"] for e in shipped}, {"w-ok", "w-second"})
        self.assertEqual({r[0] for r in rejected}, {"Dead", "Gone"})
        second = next(e for e in shipped if e["id"] == "w-second")
        self.assertEqual(second["url"], "https://a/2.m3u8")

    def test_output_matches_the_app_rules(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        shipped, _ = w.verify(self.cands()[:1], per, probe_s=lambda u: (True, ""), probe_p=lambda u: ("ok", "200"))
        e = shipped[0]
        self.assertIs(e["licensed"], True)
        self.assertRegex(e["country"], r"^[A-Z]{2}$")
        self.assertTrue(e["proof"].startswith("https://"))
        self.assertTrue(e["url"].startswith("https://"))

    def test_already_known_stream_is_not_duplicated(self):
        per, _ = w.select_candidates(index([], []), ALLOW, DENY)
        shipped, _ = w.verify(self.cands()[:1], per, probe_s=lambda u: (True, ""), probe_p=lambda u: ("ok", "200"))
        self.assertEqual(w.drop_already_known(shipped, {"https://a/1.m3u8"}, per), [])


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
