#!/usr/bin/env python3
"""
Upgrades architectural & environmental textures in assets/textures/ to rich,
matte, hand-weathered painterly medieval HD-2D quality (aged lime plaster,
mossy ashlar stonework, chipped slate shingles, aged terracotta clay tiles,
weathered hand-sawn oak timber planks).
"""
import math
import os
import random
import numpy as np
from PIL import Image

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"


def tnoise(S, scale, seed=0):
    rng = np.random.default_rng(seed)
    g = rng.random((scale, scale), dtype=np.float32)
    ys = np.linspace(0, scale, S, endpoint=False)
    xs = np.linspace(0, scale, S, endpoint=False)
    y0, x0 = np.floor(ys).astype(int) % scale, np.floor(xs).astype(int) % scale
    y1, x1 = (y0 + 1) % scale, (x0 + 1) % scale
    fy, fx = ys - np.floor(ys), xs - np.floor(xs)
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    top = g[y0[:, None], x0[None, :]] * (1 - fx[None, :]) + g[y0[:, None], x1[None, :]] * fx[None, :]
    bot = g[y1[:, None], x0[None, :]] * (1 - fx[None, :]) + g[y1[:, None], x1[None, :]] * fx[None, :]
    return top * (1 - fy[:, None]) + bot * fy[:, None]


def save_tex(arr, name):
    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    im.save(os.path.join(TEX_DIR, name))
    print(f"Upgraded {name} ({im.size})")


def make_house_wall():
    """Weathered aged cream-ivory medieval lime plaster with hand-hewn dark oak timber framing & subtle damp base."""
    S = 128
    n1 = tnoise(S, 6, 101)
    n2 = tnoise(S, 18, 102)
    n3 = tnoise(S, 48, 103)
    # Warm aged stucco plaster with damp staining near bottom
    yy = np.linspace(0, 1, S)[:, None]
    damp = np.clip((yy - 0.70) / 0.30, 0, 1)
    img = np.zeros((S, S, 3), dtype=np.float32)
    img[:, :, 0] = 216 + (n1 - 0.5) * 26 + (n2 - 0.5) * 16 + (n3 - 0.5) * 10 - damp * 32
    img[:, :, 1] = 203 + (n1 - 0.5) * 24 + (n2 - 0.5) * 14 + (n3 - 0.5) * 9 - damp * 26
    img[:, :, 2] = 176 + (n1 - 0.5) * 20 + (n2 - 0.5) * 12 + (n3 - 0.5) * 8 - damp * 24

    # Subtle weathered plaster hairline cracks
    crack = (n2 > 0.78) & (n3 < 0.25)
    img[crack] *= 0.84

    # Hand-hewn dark aged oak timber beams (horizontal sills + vertical posts + subtle diagonal brace)
    grain = tnoise(S, 32, 109)
    wood_r = 76 + (grain - 0.5) * 24
    wood_g = 54 + (grain - 0.5) * 18
    wood_b = 38 + (grain - 0.5) * 14

    beam = np.zeros((S, S), dtype=bool)
    beam[0:10, :] = True
    beam[S - 10:S, :] = True
    beam[60:68, :] = True
    beam[:, 0:9] = True
    beam[:, S - 9:S] = True
    beam[:, 60:68] = True
    # Diagonal Tudor braces in upper corners
    for y in range(10, 60):
        for x in range(9, 60):
            if abs((x - 9) - (y - 10)) < 4:
                beam[y, x] = True
        for x in range(68, S - 9):
            if abs(((S - 10) - x) - (y - 10)) < 4:
                beam[y, x] = True

    # Soft shadow drop under beams
    shadow = np.roll(beam, 2, axis=0) & (~beam)
    img[shadow] *= 0.78
    img[beam, 0] = wood_r[beam]
    img[beam, 1] = wood_g[beam]
    img[beam, 2] = wood_b[beam]
    save_tex(img, "house_wall.png")


def make_roof_slate():
    """Overlapping weathered blue-grey hand-split slate roof shingles with lichen & moss flecks."""
    S = 128
    rng = random.Random(202)
    n1 = tnoise(S, 8, 201)
    n2 = tnoise(S, 32, 202)
    img = np.zeros((S, S, 3), dtype=np.float32)

    row_h = 16
    tile_w = 16
    for row in range(S // row_h):
        y0 = row * row_h
        offset = (row % 2) * (tile_w // 2)
        for col in range(-1, S // tile_w + 2):
            x0 = col * tile_w + offset
            tone = rng.uniform(-14, 14)
            blue_shift = rng.uniform(-6, 8)
            base_r = 72 + tone
            base_g = 84 + tone + blue_shift * 0.4
            base_b = 100 + tone + blue_shift
            for dy in range(row_h):
                y = (y0 + dy) % S
                # Slight bevel darkening toward bottom overlap edge
                shade = 1.04 - (dy / float(row_h)) * 0.22
                for dx in range(tile_w):
                    x = (x0 + dx) % S
                    if dx == 0 or dy == row_h - 1:
                        img[y, x] = (34, 40, 48)
                    elif dy == row_h - 2:
                        img[y, x] = (46, 54, 64)
                    else:
                        img[y, x] = (base_r * shade, base_g * shade, base_b * shade)

    img += (n2[:, :, None] - 0.5) * 18.0
    moss = (n1 > 0.74) & (n2 > 0.42)
    img[moss, 0] = img[moss, 0] * 0.65 + 22
    img[moss, 1] = img[moss, 1] * 0.72 + 34
    img[moss, 2] = img[moss, 2] * 0.58 + 14
    save_tex(img, "roof_slate.png")


def make_roof_terracotta():
    """Weathered warm burnt-sienna & ochre clay roof tiles with soot weathering & subtle moss."""
    S = 128
    rng = random.Random(303)
    n1 = tnoise(S, 8, 301)
    n2 = tnoise(S, 32, 302)
    img = np.zeros((S, S, 3), dtype=np.float32)

    row_h = 16
    tile_w = 16
    for row in range(S // row_h):
        y0 = row * row_h
        offset = (row % 2) * (tile_w // 2)
        for col in range(-1, S // tile_w + 2):
            x0 = col * tile_w + offset
            tone = rng.uniform(-16, 16)
            base_r = 152 + tone
            base_g = 84 + tone * 0.7
            base_b = 58 + tone * 0.5
            for dy in range(row_h):
                y = (y0 + dy) % S
                for dx in range(tile_w):
                    x = (x0 + dx) % S
                    # Curved clay barrel tile shading across width + lip shadow at bottom
                    arch = math.sin((dx / float(tile_w)) * math.pi)
                    shade = 0.76 + 0.30 * arch - (dy / float(row_h)) * 0.14
                    if dy == row_h - 1:
                        img[y, x] = (62, 34, 24)
                    elif dx == 0:
                        img[y, x] = (78, 42, 30)
                    else:
                        img[y, x] = (base_r * shade, base_g * shade, base_b * shade)

    img += (n2[:, :, None] - 0.5) * 18.0
    moss = (n1 > 0.76) & (n2 > 0.45)
    img[moss, 0] = img[moss, 0] * 0.60 + 24
    img[moss, 1] = img[moss, 1] * 0.72 + 34
    img[moss, 2] = img[moss, 2] * 0.56 + 16
    save_tex(img, "roof_terracotta.png")


def make_stone_brick():
    """Hand-laid weathered medieval ashlar limestone masonry with varied block widths & mossy mortar."""
    S = 128
    rng = random.Random(404)
    n1 = tnoise(S, 8, 401)
    n2 = tnoise(S, 32, 402)
    img = np.zeros((S, S, 3), dtype=np.float32)

    row_heights = [20, 22, 20, 22, 22, 22]
    y_cur = 0
    for r_idx, rh in enumerate(row_heights):
        x_cur = (r_idx * 13) % 32
        # Partition row into varied medieval stone lengths
        widths = []
        rem = S
        while rem > 0:
            w = rng.choice([24, 28, 32, 36])
            if rem - w < 18:
                w = rem
            widths.append(w)
            rem -= w
        for bw in widths:
            tone = rng.uniform(-16, 16)
            warm = rng.uniform(-6, 8)
            br = 126 + tone + warm
            bg = 122 + tone + warm * 0.5
            bb = 112 + tone
            for dy in range(rh):
                y = (y_cur + dy) % S
                for dx in range(bw):
                    x = (x_cur + dx) % S
                    if dy <= 1 or dx <= 1:
                        img[y, x] = (58, 55, 48)
                    elif dy == 2 or dx == 2:
                        img[y, x] = (br * 1.08, bg * 1.08, bb * 1.06)
                    elif dy == rh - 1 or dx == bw - 1:
                        img[y, x] = (br * 0.80, bg * 0.80, bb * 0.78)
                    else:
                        img[y, x] = (br, bg, bb)
            x_cur = (x_cur + bw) % S
        y_cur += rh

    img += (n2[:, :, None] - 0.5) * 20.0
    moss = (n1 > 0.71) & (n2 > 0.35)
    img[moss, 0] = img[moss, 0] * 0.68 + 20
    img[moss, 1] = img[moss, 1] * 0.78 + 30
    img[moss, 2] = img[moss, 2] * 0.62 + 12
    save_tex(img, "stone_brick.png")


def make_wood_planks():
    """Weathered hand-sawn aged oak planks with wood grain, plank seams & subtle iron nails."""
    S = 128
    rng = random.Random(505)
    grain_x = tnoise(S, 16, 501)
    grain_fine = tnoise(S, 48, 502)
    img = np.zeros((S, S, 3), dtype=np.float32)

    plank_h = 16
    for p in range(S // plank_h):
        y0 = p * plank_h
        tone = rng.uniform(-15, 15)
        seam_x = rng.randrange(12, S - 12)
        for dy in range(plank_h):
            y = y0 + dy
            for x in range(S):
                g = (grain_x[y, (x // 3) % S] - 0.5) * 20 + (grain_fine[y, x] - 0.5) * 14
                if dy == 0 or dy == plank_h - 1 or x == seam_x:
                    img[y, x] = (46, 32, 20)
                else:
                    img[y, x] = (118 + tone + g, 86 + tone * 0.8 + g * 0.8, 56 + tone * 0.6 + g * 0.6)
        # Subtle dark iron nail dots flanking plank joint
        for nx in ((seam_x - 3) % S, (seam_x + 3) % S):
            for ny in (y0 + 4, y0 + plank_h - 5):
                img[ny, nx] = (34, 30, 28)
                img[ny, (nx + 1) % S] = (44, 40, 38)

    save_tex(img, "wood_planks.png")


if __name__ == "__main__":
    make_house_wall()
    make_roof_slate()
    make_roof_terracotta()
    make_stone_brick()
    make_wood_planks()
    print("ALL 5 MEDIEVAL ARCHITECTURAL TEXTURES UPGRADED!")
