#!/usr/bin/env python3
"""Offline tests for tool/streaming_fix.py."""
import json, os, shutil, sys, tempfile, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
# The tests call the tools' main(); never let them write fake reports into the real GitHub run summary.
os.environ.pop("GITHUB_STEP_SUMMARY", None)
import streaming_fix as fx

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def good(i="a", url="https://stream.example.net/a.m3u8"):
    return {"id": i, "name": i.upper(), "country": "PK", "countryName": "Pakistan", "url": url,
            "proof": "https://broadcaster.example.org/live", "licensed": True, "basis": "official-free",
            "publicFree": True, "legalClear": True}


class Fixer(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp()
        for rel in ("assets/streaming", "lib/features/streaming", "tool"):
            os.makedirs(os.path.join(self.d, rel))
        for rel in ("assets/streaming/official_broadcasters.json", "lib/features/streaming/channel_compliance.dart",
                    "lib/features/streaming/channel_rules.dart", "lib/features/streaming/channel_catalog.dart",
                    "lib/features/streaming/channels_screen.dart", "lib/features/streaming/stream_security.dart",
                    "lib/features/streaming/stream_prober.dart", "lib/features/streaming/stream_opener.dart",
                    "tool/security_samples.json", "tool/compliance_samples.json"):
            shutil.copy(os.path.join(REPO, rel), os.path.join(self.d, rel))
        self.addCleanup(shutil.rmtree, self.d, True)

    def write_channels(self, chans, name="channels.json"):
        with open(os.path.join(self.d, "assets/streaming", name), "w", encoding="utf-8") as f:
            json.dump({"channels": chans}, f)

    def read_channels(self, name="channels.json"):
        with open(os.path.join(self.d, "assets/streaming", name), encoding="utf-8") as f:
            return json.load(f)["channels"]

    def run_fix(self, **kw):
        out = os.path.join(self.d, "rep")
        return fx.main(["--root", self.d, "--out", out] + (["--dry-run"] if kw.get("dry") else []))

    def test_clean_repo_needs_nothing(self):
        self.write_channels([good("a"), good("b", "https://stream.example.net/b.m3u8")])
        self.write_channels([], "world_channels.json")
        self.assertEqual(self.run_fix(), 0)
        self.assertEqual(len(self.read_channels()), 2)

    def test_channel_failing_a_gate_is_removed(self):
        bad = good("bad", "https://stream.example.net/bad.m3u8"); bad["publicFree"] = False
        unknown = good("unk", "https://stream.example.net/unk.m3u8"); unknown.pop("legalClear")
        self.write_channels([good("a"), bad, unknown])
        self.write_channels([], "world_channels.json")
        self.run_fix()
        self.assertEqual([c["id"] for c in self.read_channels()], ["a"])

    def test_insecure_and_banned_channels_are_removed(self):
        http = good("h", "http://stream.example.net/h.m3u8")
        ip = good("i", "https://8.8.8.8/i.m3u8")
        rt = good("r", "https://live.rt.com/r.m3u8")
        self.write_channels([good("a"), http, ip, rt])
        self.write_channels([], "world_channels.json")
        self.run_fix()
        self.assertEqual([c["id"] for c in self.read_channels()], ["a"])

    def test_duplicates_removed_and_country_tidied(self):
        d = good("a"); d["country"] = " pk "
        self.write_channels([d, good("a"), good("b", "https://stream.example.net/a.m3u8")])
        self.write_channels([], "world_channels.json")
        self.run_fix()
        ch = self.read_channels()
        self.assertEqual(len(ch), 1)
        self.assertEqual(ch[0]["country"], "PK")

    def test_allow_list_is_cleaned_and_deny_wins(self):
        p = os.path.join(self.d, "assets/streaming/official_broadcasters.json")
        with open(p, encoding="utf-8") as f:
            r = json.load(f)
        r["allow"] += [{"domain": "DW.com"}, {"domain": "rt.com"}, {"domain": "bad domain"}]
        with open(p, "w", encoding="utf-8") as f:
            json.dump(r, f)
        self.write_channels([good("a")]); self.write_channels([], "world_channels.json")
        self.run_fix()
        with open(p, encoding="utf-8") as f:
            r2 = json.load(f)
        allow = [x["domain"] for x in r2["allow"]]
        self.assertEqual(len(allow), len(set(allow)))
        self.assertNotIn("rt.com", allow)
        self.assertNotIn("bad domain", allow)

    def test_outdated_samples_are_regenerated(self):
        p = os.path.join(self.d, "tool/security_samples.json")
        with open(p, "w", encoding="utf-8") as f:
            f.write("{}")
        self.write_channels([good("a")]); self.write_channels([], "world_channels.json")
        self.run_fix()
        with open(p, encoding="utf-8") as f:
            self.assertIn("mustBlockStrict", json.load(f))

    def test_dart_deny_list_is_synced(self):
        p = os.path.join(self.d, "lib/features/streaming/channel_compliance.dart")
        src = open(p, encoding="utf-8").read().replace("    'tass.com',\n", "")
        with open(p, "w", encoding="utf-8") as f:
            f.write(src)
        self.write_channels([good("a")]); self.write_channels([], "world_channels.json")
        self.run_fix()
        self.assertIn("'tass.com'", open(p, encoding="utf-8").read())

    def test_dry_run_changes_nothing(self):
        bad = good("bad", "https://stream.example.net/bad.m3u8"); bad["legalClear"] = False
        self.write_channels([good("a"), bad]); self.write_channels([], "world_channels.json")
        self.run_fix(dry=True)
        self.assertEqual(len(self.read_channels()), 2)


class RealRepo(unittest.TestCase):
    def test_the_real_repo_has_nothing_left_for_a_human(self):
        out = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, out, True)
        self.assertEqual(fx.main(["--root", REPO, "--out", out, "--dry-run"]), 0)


if __name__ == "__main__":
    unittest.main()
