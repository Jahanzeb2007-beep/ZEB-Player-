#!/usr/bin/env python3
"""Offline tests for tool/streaming_security.py (no network)."""
import os, sys, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
# The tests call the tools' main(); never let them write fake reports into the real GitHub run summary.
os.environ.pop("GITHUB_STEP_SUMMARY", None)
import streaming_security as s


class Rules(unittest.TestCase):
    def test_red_team_everything_bad_is_blocked_and_everything_good_is_allowed(self):
        self.assertEqual(s.run_red_team(), [])

    def test_catalogue_needs_https_and_a_real_domain(self):
        self.assertFalse(s.vet_url("http://example.com/a.m3u8", strict=True)[0])
        self.assertFalse(s.vet_url("https://8.8.8.8/a.m3u8", strict=True)[0])
        self.assertTrue(s.vet_url("https://example.com/a.m3u8", strict=True)[0])

    def test_users_own_home_server_still_works_but_loopback_does_not(self):
        self.assertTrue(s.vet_url("http://192.168.0.10:8080/a.m3u8")[0])
        self.assertFalse(s.vet_url("http://127.0.0.1/a.m3u8")[0])
        self.assertFalse(s.vet_url("http://169.254.169.254/latest/meta-data/")[0])

    def test_redirect_cannot_downgrade(self):
        self.assertFalse(s.vet_redirect("https://a.example.com/x", "http://b.example.com/x")[0])
        self.assertTrue(s.vet_redirect("https://a.example.com/x", "https://b.example.com/x")[0])

    def test_redirect_to_the_phone_itself_is_blocked_unless_same_host(self):
        self.assertFalse(s.vet_redirect("http://a.example.com/x", "http://127.0.0.1:8080/x")[0])
        self.assertFalse(s.vet_redirect("http://a.example.com/x", "http://169.254.1.1/x")[0])
        self.assertTrue(s.vet_redirect("http://127.0.0.1:8080/a", "http://127.0.0.1:8080/b")[0])
        self.assertFalse(s.vet_redirect("http://127.0.0.1:8080/a", "http://127.0.0.1:8080/b", strict=True)[0])

    def test_redirect_to_a_program_is_blocked(self):
        self.assertFalse(s.vet_redirect("https://a.example.com/x", "https://b.example.com/update.apk")[0])

    def test_response_sniffing(self):
        self.assertFalse(s.sniff_response(None, b"MZ\x90\x00")[0])
        self.assertFalse(s.sniff_response("application/zip", b"....")[0])
        self.assertTrue(s.sniff_response("video/mp2t", b"\x47" + b"\0" * 187 + b"\x47")[0])

    def test_playlist_one_bad_link_blocks_the_whole_playlist(self):
        good = "#EXTM3U\n#EXTINF:6,\na.ts\n#EXTINF:6,\nb.ts\n"
        bad = good + "#EXTINF:6,\nhttps://example.com/x.apk\n"
        self.assertTrue(s.inspect_playlist(good, "https://example.com/l/i.m3u8", strict=True)[0])
        self.assertFalse(s.inspect_playlist(bad, "https://example.com/l/i.m3u8", strict=True)[0])

    def test_huge_playlist_is_refused(self):
        big = "#EXTM3U\n" + ("#EXTINF:1,\na.ts\n" * 200000)
        self.assertFalse(s.inspect_playlist(big, "https://example.com/i.m3u8", strict=True)[0])

    def test_word_inside_a_word_is_not_adult(self):
        self.assertTrue(s.vet_url("https://essex.example.org/live.m3u8", strict=True)[0])


class Samples(unittest.TestCase):
    def test_samples_json_is_in_sync_with_the_python_lists(self):
        import json
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "security_samples.json")
        with open(path, encoding="utf-8") as f:
            on_disk = json.load(f)
        self.assertEqual(on_disk, json.loads(json.dumps(s.samples_as_json(), sort_keys=True)),
                         "run: python3 tool/streaming_security.py --dump-samples tool/security_samples.json")


class Compliance(unittest.TestCase):
    def test_compliance_samples_are_judged_correctly(self):
        import streaming_compliance as c
        self.assertEqual(c.check_samples(), [])

    def test_compliance_samples_json_is_in_sync(self):
        import json, streaming_compliance as c
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "compliance_samples.json")
        with open(path, encoding="utf-8") as f:
            on_disk = json.load(f)
        self.assertEqual(on_disk, json.loads(json.dumps(c.samples_as_json(), sort_keys=True)),
                         "run: python3 tool/streaming_compliance.py --dump-samples tool/compliance_samples.json")

    def test_table_for_the_real_repo_shows_every_curated_channel(self):
        import streaming_compliance as c
        root = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
        md, shown, hidden = c.table(root)
        self.assertGreaterEqual(shown, 6)
        self.assertEqual(hidden, 0)


class Audit(unittest.TestCase):
    ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

    def test_bundled_channel_files_pass(self):
        a = s.Audit()
        s.audit_channel_files(self.ROOT, a)
        self.assertEqual([r for r in a.rows if r[0] == "FAIL"], [])

    def test_audit_catches_a_bad_channel(self):
        import json, tempfile
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "assets/streaming"))
            with open(os.path.join(d, "assets/streaming/channels.json"), "w") as f:
                json.dump({"channels": [{"id": "x", "name": "X", "country": "PK", "countryName": "Pakistan", "licensed": True,
                                         "url": "http://evil.example/a.m3u8", "proof": "https://example.com/p"}]}, f)
            a = s.Audit()
            s.audit_channel_files(d, a)
            self.assertTrue(any(r[0] == "FAIL" for r in a.rows))

    def test_audit_catches_forbidden_code(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "lib/features/streaming"))
            with open(os.path.join(d, "lib/features/streaming/x.dart"), "w") as f:
                f.write("void f(){ client.badCertificateCallback = (c,h,p) => true; }\n")
            a = s.Audit()
            s.audit_source(d, a)
            self.assertTrue(any(r[0] == "FAIL" and "forbidden" in r[3] for r in a.rows))

    def test_comments_do_not_trigger_forbidden_code(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "lib/features/streaming"))
            with open(os.path.join(d, "lib/features/streaming/x.dart"), "w") as f:
                f.write("// we never use badCertificateCallback here\nvoid f(){}\n")
            a = s.Audit()
            s.audit_source(d, a)
            self.assertFalse(any(r[0] == "FAIL" and "forbidden" in r[3] for r in a.rows))


if __name__ == "__main__":
    unittest.main()
