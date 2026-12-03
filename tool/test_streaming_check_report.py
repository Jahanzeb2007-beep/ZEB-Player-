#!/usr/bin/env python3
"""Offline tests for tool/streaming_check_report.py (the final OK / NOT OK verdict)."""
import json, os, sys, tempfile, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
# The tests call the tools' main(); never let them write fake reports into the real GitHub run summary.
os.environ.pop("GITHUB_STEP_SUMMARY", None)
import streaming_check_report as r


def w(d, name, text):
    p = os.path.join(d, name)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(text)


def test_json(fail=False):
    ev = [{"type": "suite", "suite": {"id": 1, "path": "test/features/streaming/a_test.dart"}},
          {"type": "testStart", "test": {"id": 1, "name": "works", "suiteID": 1}},
          {"type": "testDone", "testID": 1, "result": "success", "hidden": False}]
    if fail:
        ev += [{"type": "testStart", "test": {"id": 2, "name": "breaks", "suiteID": 1}},
               {"type": "error", "testID": 2, "error": "boom"},
               {"type": "testDone", "testID": 2, "result": "failure", "hidden": False}]
    return "\n".join(json.dumps(e) for e in ev)


def green(d):
    w(d, "py_tests.code", "0"); w(d, "py_tests.log", "Ran 51 tests in 0.1s\nOK\n"); w(d, "compliance_samples.code", "0")
    w(d, "security.code", "0")
    w(d, "security/security.json", json.dumps({"rows": [{"status": "PASS", "area": "a", "item": "i", "note": ""}]}))
    w(d, "fix/fixed_count.txt", "0"); w(d, "fix/human_count.txt", "0")
    w(d, "analyze.log", "Analyzing x...\nNo issues found!\n")
    w(d, "tests.json", test_json()); w(d, "tests.code", "0")
    w(d, "selfcheck.md", "| PASS | a |\n"); w(d, "selfcheck.code", "0")
    w(d, "channels.md", "## Channel list check: ALL OK\n"); w(d, "channels.code", "0")
    w(d, "gates.md", "6 चैनल तीनों गेट पास करके दिखेंगे, 0 छिपे रहेंगे.\n\n| x |\n")


class Report(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp()
        green(self.d)

    def verdict(self):
        md, ok = r.build(self.d)
        return ok, md

    def test_all_green_is_ok(self):
        ok, md = self.verdict()
        self.assertTrue(ok, md)

    def test_a_check_that_did_not_run_is_not_ok(self):
        os.remove(os.path.join(self.d, "selfcheck.code"))
        self.assertFalse(self.verdict()[0])

    def test_an_info_in_a_streaming_file_is_not_ok(self):
        w(self.d, "analyze.log", "Analyzing x...\n   info • Use const • lib/features/streaming/channel_rules.dart:12:5 • prefer_const_constructors\n")
        ok, md = self.verdict()
        self.assertFalse(ok)
        self.assertIn("channel_rules.dart", md)

    def test_an_info_in_an_unrelated_file_is_ignored_but_an_error_is_not(self):
        w(self.d, "analyze.log", "Analyzing x...\n   info • x • lib/other/file.dart:1:1 • some_lint\n")
        self.assertTrue(self.verdict()[0])
        w(self.d, "analyze.log", "Analyzing x...\n  error • x • lib/engines/a.dart:1:1 • some_error\n")
        self.assertFalse(self.verdict()[0])

    def test_a_failing_flutter_test_is_not_ok(self):
        w(self.d, "tests.json", test_json(fail=True)); w(self.d, "tests.code", "1")
        ok, md = self.verdict()
        self.assertFalse(ok)
        self.assertIn("breaks", md)

    def test_a_security_fail_is_not_ok(self):
        w(self.d, "security/security.json", json.dumps({"rows": [{"status": "FAIL", "area": "wiring", "item": "gate missing", "note": "x"}]}))
        w(self.d, "security.code", "1")
        ok, md = self.verdict()
        self.assertFalse(ok)
        self.assertIn("gate missing", md)

    def test_something_the_fixer_could_fix_is_not_ok(self):
        w(self.d, "fix/fixed_count.txt", "2")
        self.assertFalse(self.verdict()[0])

    def test_a_hidden_channel_is_not_ok(self):
        w(self.d, "gates.md", "5 चैनल तीनों गेट पास करके दिखेंगे, 1 छिपे रहेंगे.\n")
        self.assertFalse(self.verdict()[0])

    def test_main_writes_files_and_exit_code(self):
        self.assertEqual(r.main([self.d]), 0)
        self.assertEqual(open(os.path.join(self.d, "verdict.txt")).read(), "OK")
        os.remove(os.path.join(self.d, "tests.code"))
        self.assertEqual(r.main([self.d]), 1)
        self.assertEqual(open(os.path.join(self.d, "verdict.txt")).read(), "NOT OK")


if __name__ == "__main__":
    unittest.main()
