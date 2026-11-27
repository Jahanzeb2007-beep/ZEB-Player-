#!/usr/bin/env python3
"""
ZEB Player branding generator.

Draws the ZEB logo (a bold Z with a play-button accent) and writes:
  * Android launcher icons (legacy, round, adaptive foreground, monochrome)
  * Native splash images (pre-Android 12 and Android 12+)
  * Play Store icon (512x512) and feature graphic (1024x500)
  * assets/branding/zeb_logo_1024.png

Geometry is identical to lib/core/branding/zeb_logo.dart and
assets/branding/zeb_logo.svg. Run:  python3 tool/generate_branding.py
Requires: pillow, numpy
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android_overrides/app/src/main/res"
ASSETS = ROOT / "assets/branding"

BG1, BG2 = (0x1A, 0x14, 0x64), (0x5B, 0x2E, 0xE0)      # squircle gradient
Z_TOP, Z_BOTTOM = (255, 255, 255), (0xD9, 0xD2, 0xFF)   # Z gradient
P1, P2 = (0x2C, 0xE6, 0xC8), (0x18, 0xB7, 0xFF)         # play accent gradient
Z_PTS = [(262, 268), (762, 268), (762, 364), (430, 660), (762, 660),
         (762, 756), (262, 756), (262, 660), (594, 364), (262, 364)]
PLAY_PTS = [(292, 430), (292, 560), (396, 495)]


def _diag(S, c1, c2):
    y, x = np.mgrid[0:S, 0:S].astype(np.float32)
    t = ((x + y) / (2 * (S - 1)))[..., None]
    arr = np.array(c1, np.float32) * (1 - t) + np.array(c2, np.float32) * t
    return Image.fromarray(arr.astype(np.uint8), "RGB").convert("RGBA")


def _vert(S, c1, c2, y0, y1):
    y = np.arange(S, dtype=np.float32)
    t = np.clip((y - y0) / max(y1 - y0, 1), 0, 1)[:, None, None]
    row = np.array(c1, np.float32) * (1 - t) + np.array(c2, np.float32) * t
    arr = np.broadcast_to(row, (S, S, 3))
    return Image.fromarray(arr.astype(np.uint8), "RGB").convert("RGBA")


def _layer(fill, mask):
    layer = fill.copy()
    layer.putalpha(mask)
    return layer


def render(size, *, background=True, scale=1.0, mono=False, circle=False):
    ss = 4 if size <= 512 else 2
    S = size * ss
    k = S / 1024

    def T(p):
        return (((p[0] - 512) * scale + 512) * k, ((p[1] - 512) * scale + 512) * k)

    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    if background:
        m = Image.new("L", (S, S), 0)
        d = ImageDraw.Draw(m)
        if circle:
            d.ellipse([0, 0, S - 1, S - 1], fill=255)
        else:
            d.rounded_rectangle([0, 0, S - 1, S - 1], radius=int(232 * k), fill=255)
        img = Image.alpha_composite(img, _layer(_diag(S, BG1, BG2), m))

    zm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(zm).polygon([T(p) for p in Z_PTS], fill=255)
    zfill = (Image.new("RGBA", (S, S), (255, 255, 255, 255)) if mono
             else _vert(S, Z_TOP, Z_BOTTOM, T((0, 268))[1], T((0, 756))[1]))
    img = Image.alpha_composite(img, _layer(zfill, zm))

    pm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(pm).polygon([T(p) for p in PLAY_PTS], fill=255)
    pfill = (Image.new("RGBA", (S, S), (255, 255, 255, 255)) if mono
             else _diag(S, P1, P2))
    img = Image.alpha_composite(img, _layer(pfill, pm))
    return img.resize((size, size), Image.LANCZOS)


DENS = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}


def save(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)


def main():
    # Legacy launcher icons (48dp) + round
    for name, d in DENS.items():
        px = int(48 * d)
        save(render(px), RES / f"mipmap-{name}/ic_launcher.png")
        save(render(px, circle=True), RES / f"mipmap-{name}/ic_launcher_round.png")
        # Adaptive layers (108dp). Z scaled to stay inside the 66dp safe zone.
        px = int(108 * d)
        save(render(px, background=False, scale=0.82), RES / f"mipmap-{name}/ic_launcher_foreground.png")
        save(render(px, background=False, scale=0.82, mono=True), RES / f"mipmap-{name}/ic_launcher_monochrome.png")
        # Native splash: pre-Android 12 (288dp canvas) and Android 12+ icon (smaller, circle-safe)
        px = int(288 * d)
        save(render(px, background=False, scale=1.0), RES / f"drawable-{name}/splash_logo.png")
        save(render(px, background=False, scale=0.75), RES / f"drawable-{name}/splash_icon.png")

    ASSETS.mkdir(parents=True, exist_ok=True)
    save(render(1024), ASSETS / "zeb_logo_1024.png")
    save(render(512), ASSETS / "play_store_icon_512.png")

    # Feature graphic 1024x500 (Play Store listing)
    W, H = 1024, 500
    fg = _diag(1024, BG1, (0x0E, 0x0B, 0x3D)).crop((0, 0, W, H))
    mark = render(300)
    fg.alpha_composite(mark, (90, 100))
    try:
        bold = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 92)
        reg = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 34)
        dr = ImageDraw.Draw(fg)
        dr.text((430, 150), "ZEB Player", font=bold, fill=(255, 255, 255, 255))
        dr.text((434, 270), "Play everything. Privately.", font=reg, fill=(0xD9, 0xD2, 0xFF, 255))
    except OSError:
        pass
    save(fg.convert("RGB"), ASSETS / "play_store_feature_graphic_1024x500.png")
    print("Branding generated.")


if __name__ == "__main__":
    main()
