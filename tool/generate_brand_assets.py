"""Generate 班刻's original launcher, Android splash and browser icons.

The mark is a deliberately open clock ring with a small orbit dot. It is drawn
from primitives here; no third-party artwork or icon pack is used.
"""
from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android" / "app" / "src" / "main" / "res"
DOCS = ROOT / "docs"
WEB = ROOT / "web"
WORK = 1024

TERRA_LIGHT = (242, 138, 96)
TERRA = (226, 103, 69)
TERRA_DARK = (197, 77, 49)
CREAM = (255, 248, 237)


def gradient_square() -> Image.Image:
    y, x = np.mgrid[0:WORK, 0:WORK].astype(np.float32)
    t = np.clip((x + y) / (2 * (WORK - 1)), 0, 1)
    start = np.array(TERRA_LIGHT, dtype=np.float32)
    end = np.array(TERRA_DARK, dtype=np.float32)
    rgb = start[None, None, :] * (1 - t[..., None]) + end[None, None, :] * t[..., None]
    return Image.fromarray(rgb.astype(np.uint8), "RGB").convert("RGBA")


def draw_clock_mark(image: Image.Image) -> None:
    draw = ImageDraw.Draw(image)
    w = image.width
    cx, cy = w * 0.50, w * 0.52
    radius = w * 0.275
    ring = w * 0.082
    bbox = (cx - radius, cy - radius, cx + radius, cy + radius)
    start, end = -94, 155
    draw.arc(bbox, start=start, end=end, fill=CREAM, width=round(ring))
    # Rounded endpoints of the open ring.
    for angle in (start, end):
        rad = math.radians(angle)
        px, py = cx + radius * math.cos(rad), cy + radius * math.sin(rad)
        rr = ring / 2
        draw.ellipse((px - rr, py - rr, px + rr, py + rr), fill=CREAM)
    hand = round(w * 0.075)

    def round_line(a: tuple[float, float], b: tuple[float, float]) -> None:
        draw.line((a, b), fill=CREAM, width=hand)
        rr = hand / 2
        for px, py in (a, b):
            draw.ellipse((px - rr, py - rr, px + rr, py + rr), fill=CREAM)

    round_line((cx, cy), (cx, cy - radius * 0.64))
    round_line((cx, cy), (cx + radius * 0.48, cy + radius * 0.18))
    dot = w * 0.064
    draw.ellipse((cx - dot, cy - dot, cx + dot, cy + dot), fill=CREAM)
    orbit = w * 0.048
    ox, oy = w * 0.76, w * 0.215
    draw.ellipse((ox - orbit, oy - orbit, ox + orbit, oy + orbit), fill=CREAM)


def make_legacy_icon() -> Image.Image:
    image = gradient_square()
    draw_clock_mark(image)
    mask = Image.new("L", (WORK, WORK), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, WORK - 1, WORK - 1), radius=round(WORK * 0.30), fill=255)
    image.putalpha(mask)
    return image


def make_foreground() -> Image.Image:
    image = Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0))
    draw_clock_mark(image)
    return image


def save_resized(source: Image.Image, path: Path, size: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    source.resize((size, size), Image.Resampling.LANCZOS).save(path, optimize=True)


def main() -> None:
    legacy = make_legacy_icon()
    foreground = make_foreground()
    densities = {
        "mdpi": 1.0,
        "hdpi": 1.5,
        "xhdpi": 2.0,
        "xxhdpi": 3.0,
        "xxxhdpi": 4.0,
    }
    for density, scale in densities.items():
        folder = RES / f"mipmap-{density}"
        save_resized(legacy, folder / "ic_launcher.png", round(48 * scale))
        save_resized(foreground, folder / "ic_launcher_foreground.png", round(108 * scale))
        save_resized(legacy, folder / "ic_splash.png", round(112 * scale))
    DOCS.mkdir(parents=True, exist_ok=True)
    save_resized(legacy, DOCS / "icon.png", 512)
    # Browser/PWA artwork comes from the same original clock mark. Maskable
    # icons are full-bleed because the OS applies its own shape mask.
    maskable = gradient_square()
    draw_clock_mark(maskable)
    save_resized(legacy, WEB / "icons" / "Icon-192.png", 192)
    save_resized(legacy, WEB / "icons" / "Icon-512.png", 512)
    save_resized(maskable, WEB / "icons" / "Icon-maskable-192.png", 192)
    save_resized(maskable, WEB / "icons" / "Icon-maskable-512.png", 512)
    save_resized(maskable, WEB / "icons" / "apple-touch-icon.png", 192)
    save_resized(legacy, WEB / "favicon.png", 32)
    # A standalone image for README and store-style presentation.
    save_resized(make_legacy_icon(), ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xxxhdpi" / "ic_launcher.png", 192)
    print("Generated original 班刻 launcher, adaptive foreground, splash and web icons.")


if __name__ == "__main__":
    main()
