#!/usr/bin/env python3
"""
Generates painterly HD-2D deferred Decal textures (for Godot 4 native Decal nodes)
and soft billowing chimney smoke / golden sunbeam FX textures:
  - decal_moss_ring.png      (organic mossy damp patches around fountains, bridge footings & walls)
  - decal_fallen_leaves.png  (warm scattered autumn oak/alder leaves breaking up cobble tiling)
  - decal_grime_stain.png    (soft weathered earth/soot wear around crates, stalls & quarry tracks)
  - particle_smoke_puff.png  (soft organic puff for rising chimney smoke & quarry steam)
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(TEX_DIR, exist_ok=True)


def make_radial_falloff(n: int) -> np.ndarray:
    y, x = np.mgrid[0:n, 0:n] / float(n) - 0.5
    r = np.sqrt(x * x + y * y) * 2.0
    return np.clip(1.0 - r * r, 0.0, 1.0)


def fbm(n: int, seed: int, freqs=(3, 6, 12)) -> np.ndarray:
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n] / float(n)
    acc = np.zeros((n, n), dtype=np.float32)
    amp = 0.5
    for f in freqs:
        p1, p2 = rng.uniform(0, math.tau, 2)
        acc += amp * np.sin(x * math.tau * f + p1) * np.cos(y * math.tau * f + p2)
        amp *= 0.5
    return (acc - acc.min()) / max(1e-5, acc.max() - acc.min())


def build_moss_decal():
    n = 256
    rad = make_radial_falloff(n)
    f = fbm(n, 2101)
    mask = np.clip((rad * 0.85 + f * 0.45 - 0.42) * 2.4, 0.0, 1.0) * rad
    rgba = np.zeros((n, n, 4), dtype=np.uint8)
    rgba[..., 0] = np.clip(46 + f * 32, 0, 255)
    rgba[..., 1] = np.clip(68 + f * 44, 0, 255)
    rgba[..., 2] = np.clip(32 + f * 22, 0, 255)
    rgba[..., 3] = np.clip(mask * 195, 0, 255)
    Image.fromarray(rgba, mode="RGBA").filter(ImageFilter.GaussianBlur(1.2)).save(
        os.path.join(TEX_DIR, "decal_moss_ring.png")
    )


def build_fallen_leaves_decal():
    n = 256
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    draw = ImageDraw.Draw(im)
    rng = np.random.default_rng(2202)
    colors = [
        (178, 92, 42, 235),
        (196, 128, 48, 230),
        (146, 66, 36, 235),
        (158, 114, 46, 225),
        (114, 72, 38, 220),
    ]
    for _ in range(95):
        ang = rng.uniform(0, math.tau)
        dist = math.sqrt(rng.uniform(0.0, 1.0)) * (n * 0.42)
        cx = int(n * 0.5 + math.cos(ang) * dist)
        cy = int(n * 0.5 + math.sin(ang) * dist)
        rx = int(rng.integers(4, 9))
        ry = int(rng.integers(2, 5))
        col = colors[int(rng.integers(0, len(colors)))]
        draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=col)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    im.save(os.path.join(TEX_DIR, "decal_fallen_leaves.png"))


def build_grime_stain_decal():
    n = 256
    rad = make_radial_falloff(n)
    f = fbm(n, 2303)
    mask = np.clip((rad * 0.9 + f * 0.35 - 0.36) * 2.1, 0.0, 1.0) * rad
    rgba = np.zeros((n, n, 4), dtype=np.uint8)
    rgba[..., 0] = np.clip(48 + f * 24, 0, 255)
    rgba[..., 1] = np.clip(42 + f * 20, 0, 255)
    rgba[..., 2] = np.clip(34 + f * 16, 0, 255)
    rgba[..., 3] = np.clip(mask * 165, 0, 255)
    Image.fromarray(rgba, mode="RGBA").filter(ImageFilter.GaussianBlur(1.5)).save(
        os.path.join(TEX_DIR, "decal_grime_stain.png")
    )


def build_smoke_puff():
    n = 128
    rad = make_radial_falloff(n)
    f = fbm(n, 2404, (2, 4, 8))
    a = np.clip(np.power(rad, 1.45) * (0.72 + f * 0.48), 0.0, 1.0)
    rgba = np.zeros((n, n, 4), dtype=np.uint8)
    rgba[..., 0] = np.clip(222 + f * 24, 0, 255)
    rgba[..., 1] = np.clip(218 + f * 22, 0, 255)
    rgba[..., 2] = np.clip(214 + f * 22, 0, 255)
    rgba[..., 3] = np.clip(a * 175, 0, 255)
    Image.fromarray(rgba, mode="RGBA").filter(ImageFilter.GaussianBlur(2.0)).save(
        os.path.join(TEX_DIR, "particle_smoke_puff.png")
    )


def main():
    build_moss_decal()
    build_fallen_leaves_decal()
    build_grime_stain_decal()
    build_smoke_puff()
    print("Built all diorama Decal & Chimney Smoke FX textures!")


if __name__ == "__main__":
    main()
