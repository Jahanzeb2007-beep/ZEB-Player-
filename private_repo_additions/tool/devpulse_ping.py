#!/usr/bin/env python3
"""Tells IndexNow-supporting search engines (Bing, Yandex, Naver, Seznam, Yep, ...) that the
public pages changed. Runs in GitHub Actions after the public repo is updated.
Google does not use IndexNow: it learns from the sitemap submitted in Search Console."""
import json
import sys
import urllib.request
from pathlib import Path

import yaml

raw = yaml.safe_load((Path(__file__).resolve().parent.parent / "public_meta" / "features.yaml").read_text(encoding="utf-8"))
pub = raw["publishing"]
site = pub["site_url"].rstrip("/") + "/"
key = pub["indexnow_key"]
host = site.split("/")[2]
urls = [site + p for p in ("", "features.html", "updates.html", "schema.json", "llms.txt", "sitemap.xml")]
body = json.dumps({"host": host, "key": key, "keyLocation": f"{site}{key}.txt", "urlList": urls}).encode()
req = urllib.request.Request("https://api.indexnow.org/indexnow", data=body, method="POST",
                             headers={"Content-Type": "application/json; charset=utf-8"})
try:
    with urllib.request.urlopen(req, timeout=30) as r:  # nosemgrep: python.lang.security.audit.dynamic-urllib-use-detected.dynamic-urllib-use-detected
        print("IndexNow response:", r.status)
except Exception as exc:  # never fail the build because of a ping
    print("::warning::IndexNow ping failed:", exc)
    sys.exit(0)
