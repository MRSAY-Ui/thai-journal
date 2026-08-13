#!/usr/bin/env python3
"""Generate offline paper texture assets for บันทึกใจ - Thai Journal.

Outputs into assets/textures/:
  paper-grain.png   512x512 seamless fiber grain (alpha = noise intensity).
                    Tiled by PaperPainter with ColorFilter.mode(palette.texture,
                    srcIn) so one asset serves every template palette.
  paper-vintage.png 1024x1024 aged warm paper (opaque) - available for cover /
                    future texture use.
  paper-grid.png    512x512 transparent grid-guide image fallback.
  paper-lined.png   512x512 transparent ruled-line image fallback.
  paper-dotted.png  512x512 transparent dot-matrix image fallback.

Run:  python tool/generate_textures.py
Requires: Pillow (pip install Pillow). Deterministic via fixed RNG seed.
"""
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
SEED = 20260813


def seamless_noise(size: int, intensity: int) -> Image.Image:
    """Grayscale noise tile that is seamless when repeated (wrap-blend)."""
    random.seed(SEED)  # effect_noise consumes the global RNG
    n = Image.effect_noise((size, size), intensity)
    # Wrap-blend two shifts to hide tile seams (grain is uniform anyway).
    n = Image.blend(n, ImageChops.offset(n, size // 2, 0), 0.5)
    n = Image.blend(n, ImageChops.offset(n, 0, size // 2), 0.5)
    return n


def gen_grain() -> Image.Image:
    size = 512
    n = seamless_noise(size, 36)
    # Soften for a paper-fiber look.
    n = n.filter(ImageFilter.GaussianBlur(0.6))
    # alpha = noise value, RGB = white -> ColorFilter.srcIn tints to palette.
    rgba = Image.new("RGBA", (size, size))
    rgba.putalpha(n)
    white = Image.new("RGBA", (size, size), (255, 255, 255, 255))
    rgba = Image.merge("RGBA", white.split()[:3] + (n,))
    return rgba


def gen_vintage() -> Image.Image:
    size = 768  # 1024 was 958KB; 768 keeps the aged look at ~40% of the weight
    rng = random.Random(SEED)
    base = Image.new("RGB", (size, size), (244, 236, 214))  # aged cream
    # Warm mottling: blurred blobs.
    blotch = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(blotch)
    for _ in range(26):
        x, y = rng.randint(0, size), rng.randint(0, size)
        r = rng.randint(40, 240)
        shade = rng.randint(24, 90)
        d.ellipse([x - r, y - r, x + r, y + r], fill=shade)
    blotch = blotch.filter(ImageFilter.GaussianBlur(70))
    base = Image.composite(
        Image.new("RGB", (size, size), (226, 212, 180)), base, blotch
    )
    # Fine grain.
    grain = seamless_noise(size, 26).filter(ImageFilter.GaussianBlur(0.5))
    base = Image.blend(base, Image.merge("RGB", (grain, grain, grain)), 0.12)
    # Vignette.
    vignette = Image.new("L", (size, size), 0)
    dv = ImageDraw.Draw(vignette)
    dv.ellipse([-size * 0.35, -size * 0.35, size * 1.35, size * 1.35], fill=255)
    vignette = vignette.filter(ImageFilter.GaussianBlur(160))
    dark = Image.new("RGB", (size, size), (198, 184, 152))
    base = Image.composite(base, dark, vignette)
    # A few soft stains.
    d2 = ImageDraw.Draw(base, "RGBA")
    for _ in range(7):
        x, y = rng.randint(0, size), rng.randint(0, size)
        r = rng.randint(18, 70)
        d2.ellipse([x - r, y - r, x + r, y + r], fill=(166, 138, 96, 40))
    return base.convert("RGBA")


def gen_grid() -> Image.Image:
    size, cell = 512, 68
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(0, size, cell):
        d.line([(i, 0), (i, size)], fill=(90, 90, 90, 46), width=1)
        d.line([(0, i), (size, i)], fill=(90, 90, 90, 46), width=1)
    return img


def gen_lined() -> Image.Image:
    size, spacing = 512, 64
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(spacing, size, spacing):
        d.line([(0, y), (size, y)], fill=(90, 90, 90, 52), width=1)
    # margin guide
    d.line([(56, 0), (56, size)], fill=(200, 120, 110, 60), width=1)
    return img


def gen_dotted() -> Image.Image:
    size, spacing = 512, 52
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x in range(spacing // 2, size, spacing):
        for y in range(spacing // 2, size, spacing):
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(90, 90, 90, 70))
    return img


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    specs = {
        "paper-grain.png": gen_grain,
        "paper-vintage.png": gen_vintage,
        "paper-grid.png": gen_grid,
        "paper-lined.png": gen_lined,
        "paper-dotted.png": gen_dotted,
    }
    for name, fn in specs.items():
        path = os.path.join(OUT, name)
        fn().save(path, "PNG", optimize=True)
        print(f"wrote {path} ({os.path.getsize(path)} bytes)")


if __name__ == "__main__":
    main()
