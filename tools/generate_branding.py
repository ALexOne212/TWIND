"""TWIND brand assets generator.

Produces the slanted orange "W" mark on a dark graphite glass tile:
- Flutter/README branding images in assets/branding/
- Android legacy + adaptive launcher icons and splash mark
- SVG sources in assets/branding/

Run: python tools/generate_branding.py
"""
from __future__ import annotations

import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRANDING = os.path.join(ROOT, "assets", "branding")
FONTS = os.path.join(ROOT, "assets", "fonts")
ANDROID_RES = os.path.join(ROOT, "android", "app", "src", "main", "res")

# Master canvas: 1024 px art rendered at 3x for clean anti-aliasing.
BASE = 1024
SS = 3
W = BASE * SS

# W geometry in a 512-unit design box, with a forward wind lean.
RAW_POINTS = [(92.0, 150.0), (190.0, 360.0), (256.0, 232.0), (322.0, 360.0), (420.0, 150.0)]
LEAN = 0.08
STROKE_512 = 82.0


def hex_rgb(value: str) -> tuple[int, int, int]:
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def lerp_stops(stops: list[tuple[float, tuple[int, int, int]]], t: np.ndarray) -> np.ndarray:
    out = np.zeros(t.shape + (3,), dtype=np.float32)
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        part = (t >= t0) & (t <= t1)
        local = np.clip((t - t0) / max(t1 - t0, 1e-6), 0.0, 1.0)
        for ch in range(3):
            out[..., ch] = np.where(part, c0[ch] + (c1[ch] - c0[ch]) * local, out[..., ch])
    return out


def gradient_grid(stops: list[tuple[float, tuple[int, int, int]]]) -> Image.Image:
    y, x = np.mgrid[0:W, 0:W].astype(np.float32)
    u = x / (W - 1)
    v = y / (W - 1)
    t = np.clip(u * 0.42 + v * 0.58, 0.0, 1.0)
    rgb = lerp_stops(stops, t)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def mark_points(scale: float, offset: tuple[float, float]) -> list[tuple[float, float]]:
    pts = []
    for x, y in RAW_POINTS:
        x = x + (256.0 - y) * LEAN
        pts.append((x * scale + offset[0], y * scale + offset[1]))
    return pts


def draw_mark(points: list[tuple[float, float]], stroke_width: float) -> Image.Image:
    mask = Image.new("L", (W, W), 0)
    draw = ImageDraw.Draw(mask)
    radius = stroke_width / 2
    draw.line(points, fill=255, width=int(round(stroke_width)), joint="curve")
    for x, y in points:
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)
    return mask


def make_mark_layer() -> Image.Image:
    scale = (BASE / 512.0) * SS
    pts = mark_points(scale, (0.0, 0.0))
    stroke = STROKE_512 * scale
    mask = draw_mark(pts, stroke)
    orange = gradient_grid([
        (0.0, hex_rgb("FFB25F")),
        (0.45, hex_rgb("FF6A22")),
        (1.0, hex_rgb("E84510")),
    ])
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    layer.paste(orange, (0, 0), mask)
    return layer


def make_tile_background() -> Image.Image:
    y, x = np.mgrid[0:W, 0:W].astype(np.float32)
    u = x / (W - 1)
    v = y / (W - 1)
    t = np.clip(u * 0.24 + v * 0.76, 0.0, 1.0)
    base = lerp_stops([
        (0.0, hex_rgb("181B24")),
        (0.55, hex_rgb("0E1016")),
        (1.0, hex_rgb("07080C")),
    ], t)
    # Warm halo behind the mark.
    dx = (u - 0.52) / 0.46
    dy = (v - 0.52) / 0.46
    halo = np.exp(-(dx * dx + dy * dy) * 2.1)
    glow = np.array(hex_rgb("3B1B0B"), dtype=np.float32)
    rgb = base + glow[None, None, :] * halo[..., None] * 0.95
    # Subtle top-left glass sheen.
    sheen = np.clip(1.0 - (u * 0.6 + v * 0.9), 0.0, 1.0) ** 2
    rgb += sheen[..., None] * 10.0
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def rounded_mask(radius_ratio: float = 0.225) -> Image.Image:
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, W - 1, W - 1), radius=int(W * radius_ratio), fill=255
    )
    return mask


def compose_tile(mark: Image.Image, bg: Image.Image, shape: str = "rounded") -> Image.Image:
    # Soft drop shadow + faint orange glow under the mark.
    alpha = mark.getchannel("A")
    shadow = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    shadow.putalpha(alpha.filter(ImageFilter.GaussianBlur(W * 0.018)).point(lambda v: int(v * 0.55)))
    shadow = shadow.transform((W, W), Image.AFFINE, (1, 0, 0, 0, 1, -int(W * 0.014)))
    glow = Image.new("RGBA", (W, W), (255, 96, 32, 0))
    glow.putalpha(alpha.filter(ImageFilter.GaussianBlur(W * 0.03)).point(lambda v: int(v * 0.22)))
    tile = Image.alpha_composite(bg.convert("RGBA"), glow)
    tile = Image.alpha_composite(tile, shadow)
    tile = Image.alpha_composite(tile, mark)
    if shape == "rounded":
        mask = rounded_mask()
    elif shape == "circle":
        mask = Image.new("L", (W, W), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, W - 1, W - 1), fill=255)
    else:
        mask = Image.new("L", (W, W), 255)
    out = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    out.paste(tile, (0, 0), mask)
    return out


def save_png(img: Image.Image, path: str, size: int) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, "PNG", optimize=True)


def hex_to_rgb(color: str) -> tuple[int, int, int]:
    return hex_rgb(color)


def write_svgs() -> None:
    pts = mark_points(1.0, (0.0, 0.0))
    path = " ".join(
        f"{'M' if i == 0 else 'L'} {x:.1f} {y:.1f}" for i, (x, y) in enumerate(pts)
    )
    mark_svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024" role="img" aria-label="TWIND mark">
  <defs>
    <linearGradient id="twindOrange" x1="110" y1="150" x2="900" y2="800" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FFB25F"/>
      <stop offset="0.45" stop-color="#FF6A22"/>
      <stop offset="1" stop-color="#E84510"/>
    </linearGradient>
  </defs>
  <g transform="translate(9.5 27.5) scale(1.9)">
    <path d="{path}" fill="none" stroke="url(#twindOrange)" stroke-width="{STROKE_512:.0f}"
          stroke-linecap="round" stroke-linejoin="round"/>
  </g>
</svg>
'''
    with open(os.path.join(BRANDING, "twind_mark.svg"), "w", encoding="utf-8", newline="\n") as f:
        f.write(mark_svg)

    logo_svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1600 480" width="1600" height="480" role="img" aria-label="TWIND">
  <defs>
    <linearGradient id="twindOrangeW" x1="110" y1="150" x2="900" y2="800" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#FFB25F"/>
      <stop offset="0.45" stop-color="#FF6A22"/>
      <stop offset="1" stop-color="#E84510"/>
    </linearGradient>
  </defs>
  <g transform="translate(64 150) scale(0.62)">
    <path d="{path}" fill="none" stroke="url(#twindOrangeW)" stroke-width="{STROKE_512:.0f}"
          stroke-linecap="round" stroke-linejoin="round"/>
  </g>
  <text x="450" y="322" fill="#F5F6F8" font-family="Unbounded, Manrope, sans-serif"
        font-size="190" font-weight="800" letter-spacing="6">TWIND</text>
</svg>
'''
    with open(os.path.join(BRANDING, "twind_logo.svg"), "w", encoding="utf-8", newline="\n") as f:
        f.write(logo_svg)


def make_splash(icon: Image.Image) -> Image.Image:
    size = 1152
    img = Image.new("RGBA", (size, size), (11, 12, 16, 255))
    # Soft warm glow in the center.
    glow = Image.new("RGBA", (size, size), (11, 12, 16, 255))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((250, 180, 900, 830), fill=(48, 23, 12, 255))
    glow = glow.filter(ImageFilter.GaussianBlur(150))
    img = Image.alpha_composite(img, glow)
    tile = icon.resize((520, 520), Image.LANCZOS)
    img.alpha_composite(tile, ((size - 520) // 2, 150))
    draw = ImageDraw.Draw(img)
    try:
        title = ImageFont.truetype(os.path.join(FONTS, "Unbounded.ttf"), 104)
        subtitle = ImageFont.truetype(os.path.join(FONTS, "Manrope.ttf"), 34)
        draw.text((size / 2, 800), "TWIND", font=title, anchor="mm",
                  fill=(245, 246, 248, 255))
        draw.text((size / 2, 900), "Больше, чем дорога.", font=subtitle, anchor="mm",
                  fill=(255, 122, 64, 235))
    except OSError as exc:  # pragma: no cover
        print("font error", exc)
    return img


def make_adaptive_foreground(mark: Image.Image) -> Image.Image:
    """432 px transparent adaptive foreground; mark sits inside the safe zone."""
    art = 432
    # Mark natural width at 1024 master: (470.5 - 59.5) / 512 * 1024 = 822 px.
    target_width = 264.0
    scale = target_width / 822.0
    layer = Image.new("RGBA", (art, art), (0, 0, 0, 0))
    m = mark.resize((int(round(BASE * scale)), int(round(BASE * scale))), Image.LANCZOS)
    layer.alpha_composite(m, ((art - m.width) // 2, (art - m.height) // 2))
    return layer


def main() -> None:
    os.makedirs(BRANDING, exist_ok=True)
    mark = make_mark_layer()
    bg = make_tile_background()
    tile = compose_tile(mark, bg, "rounded")
    circle = compose_tile(mark, bg, "circle")
    full_bg = bg.convert("RGBA")

    # Branding assets.
    save_png(tile, os.path.join(BRANDING, "twind_icon_1024.png"), 1024)
    save_png(tile, os.path.join(BRANDING, "app_icon.png"), 512)
    save_png(tile, os.path.join(BRANDING, "app_icon_512.png"), 512)
    for size in (512, 192, 96, 48, 24):
        save_png(mark, os.path.join(BRANDING, f"twind_mark_{size}.png"), size)
    make_splash(tile).convert("RGB").save(os.path.join(BRANDING, "splash.png"), "PNG", optimize=True)
    tile.save(os.path.join(BRANDING, "app_icon.ico"), format="ICO",
              sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)])
    write_svgs()

    # Android legacy launcher icons.
    densities = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
    for density, size in densities.items():
        folder = os.path.join(ANDROID_RES, f"mipmap-{density}")
        save_png(tile, os.path.join(folder, "ic_launcher.png"), size)
        save_png(circle, os.path.join(folder, "ic_launcher_round.png"), size)

    # Android adaptive icon layers (432 px = 108 dp at xxxhdpi).
    xxxhdpi = os.path.join(ANDROID_RES, "mipmap-xxxhdpi")
    full_bg.resize((432, 432), Image.LANCZOS).save(
        os.path.join(xxxhdpi, "ic_launcher_background.png"), "PNG", optimize=True
    )
    make_adaptive_foreground(mark).save(
        os.path.join(xxxhdpi, "ic_launcher_foreground.png"), "PNG", optimize=True
    )

    # Splash mark (shown by launch_background.xml).
    save_png(tile, os.path.join(ANDROID_RES, "drawable-nodpi", "launch_logo.png"), 480)
    print("branding written")


if __name__ == "__main__":
    main()
