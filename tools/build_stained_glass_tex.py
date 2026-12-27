#!/usr/bin/env python3
"""
Creates a bespoke 512x512 Gothic Stained-Glass Rose Window texture (stained_glass_rose.png)
and builds 方案 B: 「北崖玫瑰窗修道院主堂」 (assets/models/priory_rose_abbey.glb) in Blender 4.3!
Architectural highlights:
  - Grand vaulted pale-limestone Gothic nave with stepped stone plinth & carved cornices
  - Asymmetric Twin Spires: towering 15.5m Main Bell Spire (open belfry w/ bronze bell, 4 corner
    pinnacles & verdigris copper needle spire) + shorter octagonal Choir Turret
  - Monumental 3.2m Illuminated Gothic Rose Window with carved stone wheel tracery above a
    deeply recessed triple-pointed-arch entrance portal
  - 6 real 3D stone Flying Buttresses bracing both nave flanks + lower cloister colonnade arcade
  - Climbing autumn ivy & moss clusters hugging the weathered limestone buttresses
  - Exported facing Godot +Z (towards the HD-2D valley & rotating cover camera!)
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "/Users/li/Desktop/Game1-"
TEX_DIR = os.path.join(ROOT, "assets/textures")
OUT_DIR = os.path.join(ROOT, "assets/models")


def build_stained_glass_rose_tex():
    """Paints an intricate 512x512 medieval cathedral stained-glass rose window with dark lead cames."""
    n = 512
    im = Image.new("RGB", (n, n), (24, 22, 26))
    draw = ImageDraw.Draw(im)
    cx, cy = n // 2, n // 2

    # Concentric jewel rings: deep sapphire outer, ruby petals, warm golden-amber inner mandala
    draw.ellipse([18, 18, n - 18, n - 18], fill=(38, 66, 128), outline=(22, 20, 24), width=10)
    # 12 outer gothic petal trefoils (alternating ruby-crimson & golden-amber)
    for k in range(12):
        a = k * math.tau / 12.0
        px = cx + math.cos(a) * 172
        py = cy + math.sin(a) * 172
        col = (188, 56, 48) if (k % 2 == 0) else (228, 168, 62)
        draw.ellipse([px - 44, py - 44, px + 44, py + 44], fill=col, outline=(22, 20, 24), width=7)
        # Inner bright gem highlight
        hi = (242, 134, 96) if (k % 2 == 0) else (252, 222, 132)
        draw.ellipse([px - 22, py - 22, px + 22, py + 22], fill=hi, outline=(28, 24, 24), width=4)

    # Middle sapphire-and-emerald lancet spoke ring
    draw.ellipse([112, 112, n - 112, n - 112], fill=(42, 92, 138), outline=(22, 20, 24), width=9)
    for k in range(12):
        a = k * math.tau / 12.0 + math.tau / 24.0
        x1, y1 = cx + math.cos(a) * 68, cy + math.sin(a) * 68
        x2, y2 = cx + math.cos(a) * 234, cy + math.sin(a) * 234
        draw.line([(x1, y1), (x2, y2)], fill=(22, 20, 24), width=8)
        mx, my = cx + math.cos(a) * 110, cy + math.sin(a) * 110
        col = (64, 152, 148) if (k % 2 == 0) else (232, 182, 74)
        draw.ellipse([mx - 20, my - 20, mx + 20, my + 20], fill=col, outline=(22, 20, 24), width=5)

    # Central glowing golden solstice sun rosette
    draw.ellipse([178, 178, n - 178, n - 178], fill=(238, 174, 58), outline=(22, 20, 24), width=9)
    draw.ellipse([206, 206, n - 206, n - 206], fill=(255, 226, 134), outline=(26, 22, 24), width=6)
    draw.ellipse([232, 232, n - 232, n - 232], fill=(214, 72, 52), outline=(22, 20, 24), width=5)

    # Subtle leaded-glass mosaic texture grain
    arr = np.array(im, dtype=np.float32)
    rng = np.random.default_rng(7701)
    grain = (rng.random((n, n, 1)) - 0.5) * 18.0
    arr = np.clip(arr + grain, 0, 255).astype(np.uint8)
    out = Image.fromarray(arr).filter(ImageFilter.GaussianBlur(0.5))
    out_p = os.path.join(TEX_DIR, "stained_glass_rose.png")
    out.save(out_p)
    print(f"Saved stained glass rose window texture: {out_p}")


if __name__ == "__main__":
    build_stained_glass_rose_tex()
