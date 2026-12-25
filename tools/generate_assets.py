"""TWIND asset generator.

Covers in assets/photos/ are kept only as legacy source art: the Flutter UI now
draws flat vector covers (_CoverPatternPainter) and does not bundle that folder.
Branding files written to assets/branding/ use the TWIND mark: a forward-leaning
orange "W" ribbon on a dark graphite tile. Branding is produced by
tools/generate_branding.py and called from here.
Run: python tools/generate_assets.py
"""
from __future__ import annotations

import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PHOTOS = os.path.join(ROOT, "assets", "photos")

W, H = 1080, 1350


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def smooth_noise_1d(n: int, octaves: int = 5, seed: int = 0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    out = np.zeros(n, dtype=np.float64)
    amp = 1.0
    total = 0.0
    for o in range(octaves):
        pts = 2 ** (o + 2) + 1
        xs = np.linspace(0, n - 1, pts)
        ys = rng.random(pts)
        out += amp * np.interp(np.arange(n), xs, ys)
        total += amp
        amp *= 0.55
    return out / total


def vertical_gradient(w, h, top, bottom, curve=1.0) -> np.ndarray:
    t = np.linspace(0, 1, h) ** curve
    arr = np.zeros((h, w, 3), dtype=np.float64)
    for c in range(3):
        arr[:, :, c] = top[c] + (bottom[c] - top[c]) * t[:, None]
    return arr


def add_radial_glow(arr, cx, cy, radius, color, strength=1.0, aspect=1.0):
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt(((xx - cx) / aspect) ** 2 + (yy - cy) ** 2)
    g = np.clip(1 - d / radius, 0, 1) ** 2 * strength
    for c in range(3):
        arr[:, :, c] = np.clip(arr[:, :, c] + color[c] * g, 0, 255)
    return arr


def grain_and_vignette(arr, seed, grain=5.0, vignette=0.42):
    h, w, _ = arr.shape
    rng = np.random.default_rng(seed)
    arr = arr + rng.normal(0, grain, (h, w, 1))
    yy, xx = np.mgrid[0:h, 0:w]
    nx = (xx - w / 2) / (w / 2)
    ny = (yy - h / 2) / (h / 2)
    v = np.clip(1 - vignette * (nx ** 2 + ny ** 2) / 2, 0, 1)
    arr = arr * v[:, :, None]
    return np.clip(arr, 0, 255).astype(np.uint8)


def draw_ridge(draw, w, h, horizon, color, seed, rough=1.0, base=0.0):
    n = 220
    noise = smooth_noise_1d(n, 5, seed)
    pts = []
    for i in range(n):
        x = int(i * (w - 1) / (n - 1))
        y = int(horizon + (noise[i] - 0.5) * 260 * rough + base)
        pts.append((x, y))
    pts += [(w, h), (0, h)]
    draw.polygon(pts, fill=color)


def draw_pines(draw, w, h, horizon, color, seed, count=26):
    rng = random.Random(seed)
    for _ in range(count):
        x = rng.randint(-30, w + 30)
        height = rng.randint(int(h * 0.10), int(h * 0.30))
        width = height * rng.uniform(0.18, 0.28)
        base_y = horizon + rng.randint(-20, 110)
        for layer in range(3):
            lh = height * (1 - layer * 0.24)
            ly = base_y - height * 0.42 * layer
            draw.polygon(
                [(x, ly - lh), (x - width * (1 - layer * 0.2), ly), (x + width * (1 - layer * 0.2), ly)],
                fill=color,
            )
        draw.rectangle([x - width * 0.06, base_y - 10, x + width * 0.06, base_y + 26], fill=color)


def draw_road(draw, w, h, horizon, vx, color, dash_color=None):
    bottom_l = int(w * -0.10)
    bottom_r = int(w * 1.10)
    top_l = vx - 6
    top_r = vx + 6
    draw.polygon(
        [(bottom_l, h), (bottom_r, h), (top_r, horizon), (top_l, horizon)],
        fill=color,
    )
    if dash_color:
        for i in range(14):
            t0 = (i / 14) ** 2.1
            t1 = ((i + 0.45) / 14) ** 2.1
            y0 = horizon + (h - horizon) * t0
            y1 = horizon + (h - horizon) * t1
            x0 = vx + (w * 0.5 - vx) * t0
            x1 = vx + (w * 0.5 - vx) * t1
            width0 = 2 + 10 * t0
            width1 = 2 + 10 * t1
            draw.polygon(
                [(x0 - width0, y0), (x0 + width0, y0), (x1 + width1, y1), (x1 - width1, y1)],
                fill=dash_color,
            )


def draw_rider(draw, x, y, scale, color):
    """Simplified motorcycle + rider silhouette."""
    # wheels
    r = 46 * scale
    draw.ellipse([x - 120 * scale, y - r, x - 120 * scale + 2 * r, y + r], outline=color, width=int(10 * scale))
    draw.ellipse([x + 80 * scale, y - r, x + 80 * scale + 2 * r, y + r], outline=color, width=int(10 * scale))
    # frame / body
    draw.polygon(
        [
            (x - 92 * scale, y - 18 * scale),
            (x - 30 * scale, y - 46 * scale),
            (x + 52 * scale, y - 44 * scale),
            (x + 96 * scale, y - 16 * scale),
            (x + 44 * scale, y - 4 * scale),
            (x - 52 * scale, y + 2 * scale),
        ],
        fill=color,
    )
    draw.polygon([(x - 42 * scale, y - 46 * scale), (x + 10 * scale, y - 108 * scale), (x + 42 * scale, y - 44 * scale)], fill=color)
    # rider
    draw.line([(x - 6 * scale, y - 104 * scale), (x - 46 * scale, y - 150 * scale)], fill=color, width=int(20 * scale))
    draw.line([(x - 46 * scale, y - 150 * scale), (x + 6 * scale, y - 186 * scale)], fill=color, width=int(18 * scale))
    draw.line([(x + 2 * scale, y - 182 * scale), (x + 58 * scale, y - 168 * scale)], fill=color, width=int(12 * scale))
    draw.ellipse([x - 26 * scale, y - 222 * scale, x + 30 * scale, y - 166 * scale], fill=color)


def city_scene(w, h, palette, seed, stars=False):
    top, bottom, glow, ridge_col = palette["top"], palette["bottom"], palette["glow"], palette["ridge"]
    arr = vertical_gradient(w, h, top, bottom, curve=0.8)
    horizon = int(h * 0.66)
    if stars:
        rng = np.random.default_rng(seed)
        for _ in range(180):
            sx, sy = rng.integers(0, w), rng.integers(0, horizon - 120)
            b = rng.uniform(90, 220)
            arr[sy:sy + 2, sx:sx + 2] = np.clip(arr[sy:sy + 2, sx:sx + 2] + b, 0, 255)
    arr = add_radial_glow(arr, w * 0.72, horizon - 40, w * 0.9, glow, 0.75)
    arr = add_radial_glow(arr, w * 0.5, h * 1.05, w * 0.8, palette.get("floor_glow", (0, 0, 0)), 0.4)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    draw_ridge(d, w, h, horizon - 90, ridge_col, seed, rough=0.8)
    rng = random.Random(seed + 4)
    x = -20
    while x < w + 20:
        bw = rng.randint(40, 110)
        bh = rng.randint(80, 380)
        col = lerp(ridge_col, (4, 5, 8), rng.uniform(0.25, 0.7))
        d.rectangle([x, horizon - bh, x + bw, h], fill=col)
        for wy in range(horizon - bh + 16, h - 20, 26):
            for wx in range(x + 10, x + bw - 8, 20):
                if rng.random() < 0.33:
                    wc = (255, 176, 92) if rng.random() < 0.7 else (179, 152, 255)
                    d.rectangle([wx, wy, wx + 7, wy + 11], fill=lerp(col, wc, rng.uniform(0.35, 0.9)))
        x += bw + rng.randint(4, 22)
    d.rectangle([0, horizon, w, h], fill=lerp(ridge_col, (2, 3, 5), 0.75))
    draw_road(d, w, h, horizon + 24, int(w * 0.58), (10, 11, 15), palette.get("dash"))
    return img


def landscape_scene(w, h, palette, seed, kind):
    top, bottom, glow = palette["top"], palette["bottom"], palette["glow"]
    arr = vertical_gradient(w, h, top, bottom, curve=palette.get("curve", 0.9))
    horizon = int(h * palette.get("horizon", 0.62))
    if palette.get("stars"):
        rng = np.random.default_rng(seed)
        for _ in range(200):
            sx, sy = rng.integers(0, w), rng.integers(0, horizon - 80)
            arr[sy:sy + 2, sx:sx + 2] = np.clip(arr[sy:sy + 2, sx:sx + 2] + rng.uniform(80, 220), 0, 255)
    sun_x = w * palette.get("sun_x", 0.68)
    sun_y = horizon - h * palette.get("sun_y", 0.06)
    arr = add_radial_glow(arr, sun_x, sun_y, w * 0.55, glow, 0.9)
    arr = add_radial_glow(arr, sun_x, sun_y, w * 0.13, palette.get("sun", (255, 220, 180)), 0.9)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)

    if kind == "mountains":
        draw_ridge(d, w, h, horizon - 170, palette["ridge_far"], seed + 1, rough=1.1)
        draw_ridge(d, w, h, horizon - 90, palette["ridge_mid"], seed + 2, rough=0.9)
        draw_ridge(d, w, h, horizon, palette["ridge"], seed + 3, rough=0.55)
        # soft ground mist above the foreground
    elif kind == "coast":
        d.rectangle([0, horizon, w, h], fill=palette["water"])
        for i in range(70):
            y = horizon + int((h - horizon) * (i / 70) ** 1.4)
            alpha = 0.10 + 0.5 * (i / 70)
            col = lerp(palette["water"], palette.get("water_hi", (255, 255, 255)), alpha)
            wobble = int(math.sin(i * 0.9 + seed) * 18)
            d.line([(0, y), (w, y + wobble)], fill=col, width=2)
        draw_ridge(d, w, h, horizon + 20, palette["ridge"], seed + 5, rough=0.7)
        d.polygon([(0, h), (0, horizon + 80), (w * 0.30, horizon + 30), (w * 0.42, h)], fill=palette["cliff"])
    elif kind == "desert":
        draw_ridge(d, w, h, horizon - 80, palette["ridge_far"], seed + 1, rough=0.5)
        draw_ridge(d, w, h, horizon + 10, palette["ridge"], seed + 2, rough=0.35)
        for i in range(3):
            mx = int(w * (0.15 + i * 0.3))
            mh = int(h * (0.12 + 0.05 * i))
            d.polygon(
                [(mx - 130, horizon + 20), (mx - 90, horizon + 20 - mh), (mx - 40, horizon + 20 - mh * 0.7),
                 (mx + 10, horizon + 20 - mh * 0.95), (mx + 110, horizon + 20)],
                fill=lerp(palette["ridge"], (0, 0, 0), 0.15 + i * 0.08),
            )
        draw_road(d, w, h, horizon + 40, int(w * 0.55), (18, 14, 12), palette.get("dash"))
    elif kind == "forest":
        draw_ridge(d, w, h, horizon - 60, palette["ridge_far"], seed + 1, rough=0.8)
        draw_pines(d, w, h, horizon - 10, palette["ridge_mid"], seed + 2, 18)
        draw_pines(d, w, h, horizon + 60, palette["ridge"], seed + 3, 22)
        fog = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        fd = ImageDraw.Draw(fog)
        fd.rectangle([0, horizon - 130, w, horizon + 90], fill=palette.get("fog", (150, 180, 170, 40)))
        img = Image.alpha_composite(img.convert("RGBA"), fog.filter(ImageFilter.GaussianBlur(26))).convert("RGB")
        d = ImageDraw.Draw(img)

    # foreground road / ground
    if kind in ("mountains", "coast", "forest"):
        d.rectangle([0, h - 180, w, h], fill=palette.get("fore", (8, 9, 12)))
        draw_road(d, w, h, h - 175, int(w * 0.54), palette.get("road", (9, 10, 13)), palette.get("dash"))

    if palette.get("rider"):
        draw_rider(d, w * 0.30, h * 0.90, 0.85, palette.get("rider_col", (6, 6, 8)))
    return img


PALETTES = [
    dict(name="mountain_dusk", kind="mountains", top=(24, 26, 48), bottom=(255, 108, 62), glow=(255, 91, 32),
         sun=(255, 214, 170), horizon=0.64, ridge_far=(64, 52, 88), ridge_mid=(38, 30, 52), ridge=(17, 15, 22),
         snow=(232, 208, 210), fore=(10, 9, 13), dash=(255, 160, 90), rider=True),
    dict(name="coast_dawn", kind="coast", top=(30, 26, 62), bottom=(255, 154, 138), glow=(179, 152, 255),
         sun=(255, 226, 206), horizon=0.52, ridge_far=(70, 54, 96), ridge_mid=(48, 36, 66), ridge=(22, 18, 30),
         water=(52, 46, 86), water_hi=(255, 190, 170), cliff=(14, 12, 20), fore=(10, 9, 14),
         dash=(255, 170, 120), rider=True),
    dict(name="desert_gold", kind="desert", top=(38, 52, 78), bottom=(255, 186, 110), glow=(255, 150, 60),
         sun=(255, 236, 200), horizon=0.58, ridge_far=(120, 92, 84), ridge=(72, 48, 42), fore=(30, 22, 20),
         dash=(255, 220, 160), rider=True, curve=1.0),
    dict(name="forest_fog", kind="forest", top=(18, 34, 38), bottom=(96, 130, 118), glow=(73, 229, 165),
         sun=(210, 255, 235), horizon=0.58, ridge_far=(34, 62, 60), ridge_mid=(22, 46, 44), ridge=(12, 26, 25),
         fog=(150, 200, 185, 60), fore=(8, 16, 16), dash=(120, 220, 180), rider=True),
    dict(name="city_neon", kind="city", top=(16, 12, 34), bottom=(64, 28, 58), glow=(179, 120, 255),
         ridge=(24, 18, 40), floor_glow=(255, 70, 40), dash=(255, 91, 32), stars=True),
    dict(name="mountain_night", kind="mountains", top=(8, 10, 24), bottom=(34, 42, 78), glow=(120, 140, 255),
         sun=(214, 226, 255), horizon=0.66, ridge_far=(40, 48, 84), ridge_mid=(24, 30, 56), ridge=(11, 13, 24),
         snow=(196, 208, 235), fore=(6, 7, 12), dash=(179, 152, 255), stars=True, rider=True),
    dict(name="canyon_fire", kind="desert", top=(46, 26, 44), bottom=(255, 120, 74), glow=(255, 91, 32),
         sun=(255, 206, 150), horizon=0.60, ridge_far=(128, 66, 58), ridge=(82, 38, 36), fore=(26, 14, 14),
         dash=(255, 150, 100), rider=True),
    dict(name="alpine_lake", kind="mountains", top=(18, 44, 60), bottom=(150, 214, 206), glow=(73, 229, 165),
         sun=(236, 255, 245), horizon=0.62, ridge_far=(74, 116, 124), ridge_mid=(42, 78, 86), ridge=(18, 38, 44),
         snow=(228, 248, 244), fore=(8, 18, 20), dash=(150, 240, 210), rider=True),
    dict(name="highway_sunset", kind="desert", top=(36, 30, 66), bottom=(255, 148, 92), glow=(255, 91, 32),
         sun=(255, 228, 180), horizon=0.54, ridge_far=(96, 66, 82), ridge=(52, 36, 48), fore=(14, 11, 16),
         dash=(255, 214, 160), rider=True),
    dict(name="rain_city", kind="city", top=(10, 18, 28), bottom=(28, 54, 62), glow=(73, 229, 165),
         ridge=(12, 22, 30), floor_glow=(255, 91, 32), dash=(73, 229, 165)),
    dict(name="steppe_gold", kind="desert", top=(44, 56, 88), bottom=(255, 208, 140), glow=(255, 170, 70),
         sun=(255, 244, 214), horizon=0.66, ridge_far=(132, 112, 86), ridge=(84, 70, 50), fore=(26, 22, 16),
         dash=(255, 230, 180), rider=True),
    dict(name="snow_peaks", kind="mountains", top=(20, 34, 58), bottom=(198, 220, 236), glow=(179, 196, 255),
         sun=(255, 255, 255), horizon=0.68, ridge_far=(112, 134, 160), ridge_mid=(72, 92, 118), ridge=(28, 40, 56),
         snow=(240, 248, 255), fore=(10, 14, 20), dash=(220, 236, 255), rider=True),
]


def make_cover(index: int, palette: dict) -> Image.Image:
    seed = 1000 + index * 37
    if palette["kind"] == "city":
        img = city_scene(W, H, palette, seed, stars=palette.get("stars", False))
    else:
        img = landscape_scene(W, H, palette, seed, palette["kind"])
    # light leak
    arr = np.array(img).astype(np.float64)
    arr = add_radial_glow(arr, W * 0.08, H * 0.06, W * 0.55, palette["glow"], 0.16, aspect=1.4)
    arr = grain_and_vignette(arr, seed, grain=4.2, vignette=0.55)
    out = Image.fromarray(arr)
    out = out.filter(ImageFilter.UnsharpMask(radius=1.4, percent=45, threshold=3))
    return out


def main():
    os.makedirs(PHOTOS, exist_ok=True)
    for i, palette in enumerate(PALETTES, start=1):
        img = make_cover(i, palette)
        path = os.path.join(PHOTOS, f"cover_{i:02d}.jpg")
        img.save(path, "JPEG", quality=86, optimize=True)
        print("wrote", path, os.path.getsize(path) // 1024, "KB")
    # Branding (logo, splash, Android launcher icons) lives in its own tool.
    from generate_branding import main as branding_main

    branding_main()


if __name__ == "__main__":
    main()
