#!/usr/bin/env python3
"""ZEB DevPulse - turns public_meta/features.yaml into discovery files.

Writes two sets of files:
  --public-out DIR : the website for the PUBLIC repo (index/features/updates pages,
                     schema.json, llms.txt, sitemap.xml, robots.txt, feed.xml, features.json,
                     IndexNow key file, README)
  --embedded       : zeb_manifest.json, zeb_capabilities.xml, zeb_ai_index.json inside the app
                     (android_overrides/app/src/main/assets/)

Safety rules:
  * only features with public: true are used
  * only whitelisted fields (id, name, summary, benefit, status, added) are ever written
  * every public text is checked against a forbidden-word / path list; the run FAILS if one is found
No source code is read or copied. Needs: pip install pyyaml
"""
import argparse
import datetime
import hashlib
import html
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "public_meta" / "features.yaml"
ASSETS = ROOT / "android_overrides" / "app" / "src" / "main" / "assets"
BRANDING = ROOT / "assets" / "branding"

GOOGLE_VERIFY = "iZokFSeLkXep3hsDR8Z9NY0PjLaIzQ0Dvcyw87UxgGo"

STATUS_LABEL = {"planned": "Planned", "in_development": "In development", "available": "Available"}

FORBIDDEN = re.compile(
    r"(keystore|password|passwd|secret|token|api[_ -]?key|private[_ -]?key|obfuscat|proguard|llvm|"
    r"sovereign ?seal|android_overrides|\.kt\b|\.dart\b|\.py\b|\.gradle|\.jks\b|\bsrc/|\blib/|"
    r"\btool/|[A-Za-z]:\\|/home/|/mnt/)",
    re.I,
)


def die(msg):
    print("DEVPULSE ERROR: " + msg, file=sys.stderr)
    sys.exit(1)


def clean(text, where):
    text = " ".join(str(text).split())
    m = FORBIDDEN.search(text)
    if m:
        die(f"forbidden text '{m.group(0)}' in {where}. Reword it in features.yaml.")
    return text


def load():
    if not SRC.exists():
        die(f"{SRC} not found")
    raw = yaml.safe_load(SRC.read_text(encoding="utf-8"))
    app, pub = raw.get("app", {}), raw.get("publishing", {})
    for k in ("name", "description", "release_notes", "android_package"):
        if not app.get(k):
            die(f"app.{k} is missing")
    for k in ("github_owner", "public_repo", "site_url", "indexnow_key"):
        if not pub.get(k):
            die(f"publishing.{k} is missing")
    site = pub["site_url"].rstrip("/") + "/"
    feats = []
    for f in raw.get("features", []):
        if f.get("public") is not True:
            continue
        fid = str(f.get("id", ""))
        if not re.fullmatch(r"[a-z0-9-]+", fid):
            die(f"feature id '{fid}' must be lowercase letters, digits, dashes")
        if f.get("status") not in STATUS_LABEL:
            die(f"feature '{fid}': status must be planned / in_development / available")
        feats.append({
            "id": fid,
            "name": clean(f["name"], fid + ".name"),
            "summary": clean(f["summary"], fid + ".summary"),
            "benefit": clean(f["benefit"], fid + ".benefit"),
            "status": f["status"],
            "added": str(f["added"]),
        })
    feats.sort(key=lambda x: (x["added"], x["id"]))
    appd = {
        "name": clean(app["name"], "app.name"),
        "tagline": clean(app.get("tagline", ""), "app.tagline"),
        "description": clean(app["description"], "app.description"),
        "release_notes": clean(app["release_notes"], "app.release_notes"),
        "android_package": clean(app["android_package"].replace(".", " "), "app.android_package").replace(" ", "."),
        "country": clean(app.get("country", ""), "app.country"),
        "publisher_name": clean(app.get("publisher_name", ""), "app.publisher_name"),
    }
    data = {"app": appd, "features": feats}
    digest = hashlib.sha256(json.dumps(data, sort_keys=True).encode()).hexdigest()
    return data, digest, pub, site


def last_modified():
    try:
        out = subprocess.run(
            ["git", "log", "-1", "--format=%cI", "--", "public_meta/features.yaml"],
            cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
        if out:
            return out
    except Exception:
        pass
    ts = SRC.stat().st_mtime
    return datetime.datetime.fromtimestamp(ts, datetime.timezone.utc).isoformat(timespec="seconds")


def jsonld(data, site, digest=None):
    a, fs = data["app"], data["features"]
    d = {
        "@context": "https://schema.org",
        "@type": "SoftwareApplication",
        "@id": site + "#app",
        "name": a["name"],
        "description": a["description"],
        "url": site,
        "applicationCategory": "MultimediaApplication",
        "operatingSystem": "Android",
        "releaseNotes": a["release_notes"],
        "featureList": [f"{f['name']}: {f['benefit']}" for f in fs],
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD",
                   "availability": "https://schema.org/PreOrder"},
        "additionalProperty": [
            {"@type": "PropertyValue", "name": "Release status", "value": "Pre-release"},
            {"@type": "PropertyValue", "name": "Android package", "value": a["android_package"]},
        ],
    }
    if a["country"]:
        d["countryOfOrigin"] = {"@type": "Country", "name": a["country"]}
    if a["publisher_name"]:
        d["publisher"] = {"@type": "Organization", "name": a["publisher_name"]}
    if digest:
        d["identifier"] = "registry:" + digest[:16]
    return d


def triplets(data):
    a, out = data["app"], []
    n = a["name"]
    out.append({"subject": n, "predicate": "isA", "object": "Android media player"})
    out.append({"subject": n, "predicate": "hasStatus", "object": "Pre-release, in active development"})
    if a["country"]:
        out.append({"subject": n, "predicate": "originCountry", "object": a["country"]})
    for f in data["features"]:
        out.append({"subject": n, "predicate": "provides", "object": f["name"]})
        out.append({"subject": f["name"], "predicate": "delivers", "object": f["benefit"]})
        out.append({"subject": f["name"], "predicate": "hasStatus", "object": STATUS_LABEL[f["status"]]})
    return out


# ---------------------------------------------------------------- embedded files
def write_embedded(data, digest, site, modified):
    ASSETS.mkdir(parents=True, exist_ok=True)
    m = jsonld(data, site, digest)
    m["registry_hash"] = digest
    (ASSETS / "zeb_manifest.json").write_text(json.dumps(m, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    idx = {"registry_hash": digest, "app": data["app"]["name"], "status": "pre_release",
           "triplets": triplets(data), "features": data["features"]}
    (ASSETS / "zeb_ai_index.json").write_text(json.dumps(idx, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    x = ['<?xml version="1.0" encoding="utf-8"?>',
         f'<capabilities registryHash="{digest}" app="{html.escape(data["app"]["name"])}" status="pre_release">']
    for f in data["features"]:
        x.append(f'  <capability id="{f["id"]}" status="{f["status"]}">')
        x.append(f'    <name>{html.escape(f["name"])}</name>')
        x.append(f'    <benefit>{html.escape(f["benefit"])}</benefit>')
        x.append("  </capability>")
    x.append("</capabilities>")
    (ASSETS / "zeb_capabilities.xml").write_text("\n".join(x) + "\n", encoding="utf-8")
    print(f"embedded files written to {ASSETS}")


# ---------------------------------------------------------------- public site
CSS = """:root{--bg:#fff;--fg:#14181f;--mut:#566074;--card:#f3f5f9;--acc:#0a7d6e}
@media(prefers-color-scheme:dark){:root{--bg:#0f1218;--fg:#e8ecf3;--mut:#9aa6bb;--card:#1a1f29;--acc:#3ddbc4}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:16px/1.6 system-ui,sans-serif}
main{max-width:760px;margin:0 auto;padding:24px 18px 60px}nav a{margin-right:14px;color:var(--acc);text-decoration:none}
h1{font-size:2rem;margin:.6em 0 .2em}.tag{color:var(--mut);margin:0 0 1em}
.card{background:var(--card);border-radius:12px;padding:14px 16px;margin:12px 0}
.card h3{margin:0 0 4px}.st{font-size:.8rem;color:var(--acc);font-weight:600}
.badge{display:inline-block;background:var(--card);border-radius:20px;padding:2px 12px;font-size:.85rem;color:var(--acc)}
footer{color:var(--mut);font-size:.85rem;margin-top:36px}"""


def page(site, key, title, desc, body, pub, extra_head="", path=""):
    e = html.escape
    img = site + "og.png" if (BRANDING / "play_store_feature_graphic_1024x500.png").exists() else ""
    metas = []
    gv = pub.get("google_site_verification") or GOOGLE_VERIFY
    if gv:
        metas.append(f'<meta name="google-site-verification" content="{e(gv)}">')
    if pub.get("bing_site_verification"):
        metas.append(f'<meta name="msvalidate.01" content="{e(pub["bing_site_verification"])}">')
    og = [("og:type", "website"), ("og:title", title), ("og:description", desc), ("og:url", site + path),
          ("twitter:card", "summary_large_image" if img else "summary"), ("twitter:title", title),
          ("twitter:description", desc)]
    if img:
        og += [("og:image", img), ("twitter:image", img)]
    for k, v in og:
        attr = "property" if k.startswith("og:") else "name"
        metas.append(f'<meta {attr}="{k}" content="{e(v)}">')
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>{e(title)}</title>
<meta name="description" content="{e(desc)}">
<meta name="robots" content="index,follow,max-snippet:-1,max-image-preview:large">
<link rel="canonical" href="{site + path}">
<link rel="alternate" type="application/atom+xml" href="{site}feed.xml">
{chr(10).join(metas)}
<style>{CSS}</style>{extra_head}</head>
<body><main>
<nav><a href="{site}">Home</a><a href="{site}features.html">Features</a><a href="{site}updates.html">Updates</a></nav>
{body}
<footer>Pre-release information. Features may change before release. Content is generated from the project's public feature list.</footer>
</main></body></html>
"""


def feature_cards(fs, e=html.escape):
    return "".join(
        f'<div class="card" id="{f["id"]}"><div class="st">{STATUS_LABEL[f["status"]]}</div>'
        f'<h3>{e(f["name"])}</h3><div>{e(f["summary"])}</div><div>{e(f["benefit"])}</div></div>'
        for f in fs)


def write_public(data, digest, pub, site, modified, out):
    e = html.escape
    a, fs = data["app"], data["features"]
    key = pub["indexnow_key"]
    if out.exists():
        shutil.rmtree(out)
    out.mkdir(parents=True)
    day = modified[:10]
    ld = jsonld(data, site, digest)
    ldtag = '<script type="application/ld+json">' + json.dumps(ld, ensure_ascii=False) + "</script>"
    title = f"{a['name']} - {a['tagline']}" if a["tagline"] else a["name"]

    home = (f'<h1>{e(a["name"])}</h1><p class="tag">{e(a["tagline"])}</p>'
            f'<span class="badge">Pre-release - in active development</span>'
            f'<p>{e(a["description"])}</p>'
            f'<h2>What it is meant to do</h2>{feature_cards(fs)}'
            f'<p><a href="{site}features.html">All features</a> - <a href="{site}updates.html">Latest updates</a></p>')
    (out / "index.html").write_text(page(site, key, title, a["description"], home, pub, ldtag, ""), encoding="utf-8")

    (out / "features.html").write_text(page(
        site, key, f"{a['name']} features", f"Planned and in-development features of {a['name']}.",
        f'<h1>{e(a["name"])} features</h1><p class="tag">Status of each feature before release.</p>{feature_cards(fs)}',
        pub, "", "features.html"), encoding="utf-8")

    ups = "".join(
        f'<div class="card"><div class="st">{e(f["added"])}</div><h3>{e(f["name"])} added</h3>'
        f'<div>{e(f["benefit"])}</div></div>' for f in sorted(fs, key=lambda x: (x["added"], x["id"]), reverse=True))
    (out / "updates.html").write_text(page(
        site, key, f"{a['name']} updates", f"What was added to {a['name']} and when.",
        f'<h1>Updates</h1><p class="tag">Newest first. {e(a["release_notes"])}</p>{ups}',
        pub, "", "updates.html"), encoding="utf-8")

    (out / "schema.json").write_text(json.dumps(ld, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (out / "features.json").write_text(json.dumps(
        {"registry_hash": digest, "last_modified": modified, "app": a, "features": fs, "triplets": triplets(data)},
        indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    llms = [f"# {a['name']}", "", f"> {a['description']}", "",
            "Status: pre-release, in active development. Not yet available in any app store.", ""]
    if a["country"]:
        llms += [f"Origin: {a['country']}", ""]
    llms += ["## Features (planned or in development)", ""]
    llms += [f"- [{f['name']}]({site}features.html#{f['id']}) ({STATUS_LABEL[f['status']]}): {f['benefit']}" for f in fs]
    llms += ["", "## Pages", "", f"- [Home]({site}): overview", f"- [Features]({site}features.html): full list",
             f"- [Updates]({site}updates.html): changelog", f"- [Structured data]({site}schema.json): schema.org JSON-LD",
             f"- [Feed]({site}feed.xml): Atom feed of updates", ""]
    (out / "llms.txt").write_text("\n".join(llms), encoding="utf-8")

    urls = ["", "features.html", "updates.html", "schema.json", "features.json", "llms.txt"]
    sm = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    for u in urls:
        sm.append(f"  <url><loc>{site}{u}</loc><lastmod>{day}</lastmod></url>")
    sm.append("</urlset>")
    (out / "sitemap.xml").write_text("\n".join(sm) + "\n", encoding="utf-8")

    bots = ["*", "Googlebot", "Bingbot", "GPTBot", "OAI-SearchBot", "ChatGPT-User", "ClaudeBot", "Claude-SearchBot",
            "Claude-User", "anthropic-ai", "PerplexityBot", "Google-Extended", "Applebot", "Applebot-Extended",
            "CCBot", "Bytespider", "Amazonbot", "meta-externalagent", "YandexBot", "DuckDuckBot", "cohere-ai"]
    rb = []
    for b in bots:
        rb += [f"User-agent: {b}", "Allow: /", ""]
    rb += [f"Sitemap: {site}sitemap.xml", ""]
    (out / "robots.txt").write_text("\n".join(rb), encoding="utf-8")

    fe = ['<?xml version="1.0" encoding="utf-8"?>', '<feed xmlns="http://www.w3.org/2005/Atom">',
          f"  <title>{e(a['name'])} updates</title>", f'  <id>{site}</id>', f'  <link href="{site}"/>',
          f'  <link rel="self" href="{site}feed.xml"/>', f"  <updated>{modified}</updated>"]
    for f in sorted(fs, key=lambda x: (x["added"], x["id"]), reverse=True):
        fe += ["  <entry>", f"    <title>{e(f['name'])} added</title>", f"    <id>{site}features.html#{f['id']}</id>",
               f'    <link href="{site}features.html#{f["id"]}"/>', f"    <updated>{f['added']}T00:00:00Z</updated>",
               f"    <summary>{e(f['benefit'])}</summary>", "  </entry>"]
    fe.append("</feed>")
    (out / "feed.xml").write_text("\n".join(fe) + "\n", encoding="utf-8")

    (out / f"{key}.txt").write_text(key, encoding="utf-8")
    (out / ".nojekyll").write_text("", encoding="utf-8")
    (out / "README.md").write_text(
        f"# {a['name']} - public information\n\nThis repository only holds generated, public information pages "
        f"about {a['name']} (a pre-release Android app). It contains no source code. Files are updated automatically.\n",
        encoding="utf-8")
    for src, dst in (("zeb_logo_1024.png", "logo.png"), ("play_store_feature_graphic_1024x500.png", "og.png")):
        if (BRANDING / src).exists():
            shutil.copy2(BRANDING / src, out / dst)
    print(f"public site written to {out} ({len(fs)} public features)")


def build_data():
    return load()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--public-out", type=Path)
    ap.add_argument("--embedded", action="store_true")
    args = ap.parse_args()
    if not args.public_out and not args.embedded:
        ap.error("use --public-out DIR and/or --embedded")
    data, digest, pub, site = load()
    modified = last_modified()
    if args.embedded:
        write_embedded(data, digest, site, modified)
    if args.public_out:
        write_public(data, digest, pub, site, modified, args.public_out)
    print("registry hash:", digest[:16])


if __name__ == "__main__":
    main() 
