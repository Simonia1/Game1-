#!/usr/bin/env python3
"""Generate crisp, tileable HD-2D pixel-art textures (with matte roughness & warm emission maps)."""

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(OUT_DIR, exist_ok=True)


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(v)))


def jitter(rgb, amt, rng):
    return tuple(clamp(c + rng.randint(-amt, amt)) for c in rgb)


def save_tex(img, name):
    path = os.path.join(OUT_DIR, name)
    img.save(path)
    print(f"Saved {path} ({img.size})")


def make_cobblestone():
    rng = random.Random(101)
    size = 128
    img = Image.new("RGB", (size, size), (42, 40, 46))
    px = img.load()
    rows = 8
    row_h = size // rows
    base_stones = [
        (92, 88, 96),
        (106, 100, 106),
        (82, 80, 90),
        (114, 104, 102),
        (88, 92, 96),
    ]
    for r in range(rows):
        y0 = r * row_h
        offset = (r % 2) * 10 + rng.randint(-2, 2)
        x = -offset
        while x < size + 24:
            w = rng.randint(16, 26)
            col = rng.choice(base_stones)
            for yy in range(y0 + 1, y0 + row_h - 1):
                for xx in range(x + 1, x + w - 1):
                    tx = xx % size
                    ty = yy % size
                    # Top bevel highlight, bottom bevel shadow
                    if yy == y0 + 1:
                        c = tuple(clamp(v + 18) for v in col)
                    elif yy == y0 + row_h - 2:
                        c = tuple(clamp(v - 22) for v in col)
                    elif xx == x + 1:
                        c = tuple(clamp(v + 10) for v in col)
                    elif xx == x + w - 2:
                        c = tuple(clamp(v - 16) for v in col)
                    else:
                        c = jitter(col, 6, rng)
                    px[tx, ty] = c
            x += w
    # Subtle moss specks in cracks
    for _ in range(90):
        mx = rng.randrange(size)
        my = rng.randrange(size)
        if sum(px[mx, my]) < 160:
            px[mx, my] = jitter((58, 86, 54), 10, rng)
    save_tex(img, "cobblestone.png")


def make_twilight_grass():
    rng = random.Random(202)
    size = 128
    img = Image.new("RGB", (size, size), (44, 72, 54))
    px = img.load()
    palette = [(38, 64, 48), (46, 76, 56), (56, 88, 62), (34, 56, 44), (66, 98, 66)]
    for y in range(size):
        for x in range(size):
            n = math.sin(x * 0.25) * math.cos(y * 0.25)
            base = palette[2] if n > 0.3 else (palette[0] if n < -0.3 else palette[1])
            px[x, y] = jitter(base, 5, rng)
    # Pixel grass tufts
    for _ in range(260):
        gx = rng.randrange(size)
        gy = rng.randrange(size)
        blade_col = rng.choice([(74, 112, 72), (88, 126, 78), (32, 52, 40)])
        for dy in range(rng.randint(2, 4)):
            px[gx, (gy - dy) % size] = blade_col
        if rng.random() < 0.35:
            px[(gx + 1) % size, (gy - 1) % size] = (96, 134, 84)
    # Tiny warm golden/lavender fantasy wildflowers
    for _ in range(28):
        fx = rng.randrange(size)
        fy = rng.randrange(size)
        fcol = rng.choice([(235, 198, 92), (186, 224, 240), (222, 146, 178)])
        px[fx, fy] = fcol
        px[(fx + 1) % size, fy] = tuple(clamp(c - 25) for c in fcol)
    save_tex(img, "grass_twilight.png")


def make_wood_planks():
    rng = random.Random(303)
    size = 128
    img = Image.new("RGB", (size, size), (42, 28, 20))
    px = img.load()
    planks = 8
    ph = size // planks
    bases = [(112, 76, 48), (98, 66, 42), (122, 84, 54), (88, 58, 38)]
    for p in range(planks):
        y0 = p * ph
        col = bases[p % len(bases)]
        seam_x = (p * 37 + 19) % size
        for y in range(y0 + 1, y0 + ph - 1):
            for x in range(size):
                if x == seam_x:
                    px[x, y] = (38, 24, 16)
                    continue
                grain = int(math.sin((x + p * 13) * 0.18 + math.sin(y * 0.7)) * 7)
                c = tuple(clamp(v + grain) for v in col)
                if y == y0 + 1:
                    c = tuple(clamp(v + 14) for v in c)
                elif y == y0 + ph - 2:
                    c = tuple(clamp(v - 16) for v in c)
                px[x, y] = jitter(c, 3, rng)
        # Nails
        for nx in [(seam_x + 3) % size, (seam_x - 3) % size]:
            px[nx, y0 + 4] = (46, 42, 48)
            px[nx, y0 + ph - 5] = (46, 42, 48)
    save_tex(img, "wood_planks.png")


def make_stone_brick():
    rng = random.Random(404)
    size = 128
    img = Image.new("RGB", (size, size), (36, 36, 44))
    px = img.load()
    rows = 8
    rh = size // rows
    cols = 4
    bw = size // cols
    tones = [(98, 96, 108), (86, 86, 98), (110, 104, 112), (78, 82, 92)]
    for r in range(rows):
        y0 = r * rh
        off = (r % 2) * (bw // 2)
        for c_idx in range(cols + 1):
            x0 = c_idx * bw - off
            col = rng.choice(tones)
            for y in range(y0 + 1, y0 + rh - 1):
                for x in range(x0 + 1, x0 + bw - 1):
                    tx, ty = x % size, y % size
                    val = col
                    if y == y0 + 1:
                        val = tuple(clamp(v + 16) for v in col)
                    elif y == y0 + rh - 2:
                        val = tuple(clamp(v - 18) for v in col)
                    px[tx, ty] = jitter(val, 5, rng)
    # Moss streaks near bottom
    for _ in range(110):
        mx = rng.randrange(size)
        my = rng.randint(size - 36, size - 1)
        px[mx, my] = jitter((54, 84, 58), 10, rng)
    save_tex(img, "stone_brick.png")


def make_plaster_timber():
    """Half-timbered medieval fantasy wall with crisp dark wood beams and warm cream plaster."""
    rng = random.Random(505)
    size = 128
    img = Image.new("RGB", (size, size), (206, 192, 166))
    px = img.load()
    # Warm textured plaster with subtle top-eave darkening (video tip: 屋檐底暗一些!)
    for y in range(size):
        eave_shade = -38 if y < 14 else (-18 if y < 24 else 0)
        for x in range(size):
            n = int(math.sin(x * 0.3) * math.cos(y * 0.3) * 5)
            base = (204 + eave_shade + n, 188 + eave_shade + n, 162 + eave_shade + n)
            px[x, y] = jitter(base, 4, rng)
    draw = ImageDraw.Draw(img)
    beam = (62, 42, 30)
    beam_hi = (84, 58, 40)
    # Horizontal top/mid/bottom timbers
    for y0, h in [(0, 10), (58, 10), (118, 10)]:
        draw.rectangle([0, y0, size - 1, y0 + h - 1], fill=beam)
        draw.line([0, y0 + 1, size - 1, y0 + 1], fill=beam_hi)
    # Vertical timbers
    for x0 in [0, 60, 118]:
        draw.rectangle([x0, 0, x0 + 9, size - 1], fill=beam)
        draw.line([x0 + 1, 0, x0 + 1, size - 1], fill=beam_hi)
    # Diagonal Tudor braces
    draw.line([9, 58, 59, 10], fill=beam, width=6)
    draw.line([117, 58, 69, 10], fill=beam, width=6)
    save_tex(img, "house_wall.png")


def make_roof_shingles():
    rng = random.Random(606)
    size = 128
    # Deep blue-slate roof tiles (Octopath coastal/mountain village feel)
    img = Image.new("RGB", (size, size), (34, 44, 62))
    px = img.load()
    rows = 12
    rh = size // rows
    tw = 16
    shades = [(46, 62, 86), (54, 72, 98), (38, 52, 74), (62, 80, 106)]
    for r in range(rows):
        y0 = r * rh
        off = (r % 2) * (tw // 2)
        for i in range(size // tw + 2):
            x0 = i * tw - off
            col = rng.choice(shades)
            for y in range(y0, min(size, y0 + rh)):
                for x in range(x0, x0 + tw - 1):
                    tx = x % size
                    if y == y0 + rh - 1:
                        px[tx, y] = (24, 30, 44)
                    elif y == y0:
                        px[tx, y] = tuple(clamp(v + 16) for v in col)
                    else:
                        px[tx, y] = jitter(col, 4, rng)
    save_tex(img, "roof_slate.png")

    # Warm terracotta shingle variant for variety
    img2 = Image.new("RGB", (size, size), (68, 36, 30))
    px2 = img2.load()
    shades2 = [(132, 68, 52), (148, 78, 56), (114, 56, 44), (156, 88, 62)]
    for r in range(rows):
        y0 = r * rh
        off = (r % 2) * (tw // 2)
        for i in range(size // tw + 2):
            x0 = i * tw - off
            col = rng.choice(shades2)
            for y in range(y0, min(size, y0 + rh)):
                for x in range(x0, x0 + tw - 1):
                    tx = x % size
                    if y == y0 + rh - 1:
                        px2[tx, y] = (54, 28, 22)
                    elif y == y0:
                        px2[tx, y] = tuple(clamp(v + 18) for v in col)
                    else:
                        px2[tx, y] = jitter(col, 4, rng)
    save_tex(img2, "roof_terracotta.png")


def make_warm_window():
    """Mullioned fantasy house window with warm glowing amber glass + matching emission map."""
    size = 64
    albedo = Image.new("RGB", (size, size), (56, 38, 26))
    emis = Image.new("RGB", (size, size), (0, 0, 0))
    da = ImageDraw.Draw(albedo)
    de = ImageDraw.Draw(emis)
    # Warm glowing panes with subtle vertical warm gradient (brighter inside)
    for y in range(8, 56):
        t = (y - 8) / 48.0
        r = clamp(255)
        g = clamp(228 - t * 55)
        b = clamp(148 - t * 75)
        for x in range(8, 56):
            # Subtle warm candle glow center
            d = math.hypot((x - 32) / 24.0, (y - 36) / 24.0)
            boost = max(0.0, 1.0 - d) * 30
            col = (clamp(r), clamp(g + boost), clamp(b + boost * 0.7))
            albedo.putpixel((x, y), col)
            emis.putpixel((x, y), col)
    # Dark wood window frame & cross mullions
    frame = (54, 36, 24)
    frame_hi = (78, 54, 36)
    for box in [
        [0, 0, 63, 7], [0, 56, 63, 63], [0, 0, 7, 63], [56, 0, 63, 63],
        [29, 6, 34, 57], [6, 29, 57, 34]
    ]:
        da.rectangle(box, fill=frame)
        de.rectangle(box, fill=(0, 0, 0))
    da.rectangle([2, 56, 61, 61], fill=frame_hi)  # sill
    save_tex(albedo, "window_warm.png")
    save_tex(emis, "window_warm_emission.png")


def make_awning_stripe():
    size = 64
    img = Image.new("RGB", (size, size), (226, 212, 186))
    draw = ImageDraw.Draw(img)
    for x in range(0, size, 16):
        draw.rectangle([x, 0, x + 7, size - 1], fill=(166, 48, 44))
        draw.line([x, 0, x, size - 1], fill=(134, 36, 34))
        draw.line([x + 8, 0, x + 8, size - 1], fill=(198, 184, 158))
    # Subtle fold shading
    px = img.load()
    for y in range(size):
        shade = -20 if y > size - 10 else 0
        for x in range(size):
            px[x, y] = tuple(clamp(c + shade) for c in px[x, y])
    save_tex(img, "awning_stripe.png")


def make_tree_bark():
    rng = random.Random(707)
    size = 64
    img = Image.new("RGB", (size, size), (72, 52, 38))
    px = img.load()
    for y in range(size):
        for x in range(size):
            ridge = int(math.sin(x * 0.7 + math.sin(y * 0.25) * 1.4) * 14)
            base = (72 + ridge, 52 + ridge * 0.8, 38 + ridge * 0.6)
            px[x, y] = jitter(base, 4, rng)
    save_tex(img, "bark.png")


def make_sanctum_floor():
    """High-detail 512x512 ancient astral sanctum circular mosaic stone with delicate glowing runes."""
    rng = random.Random(808)
    size = 512
    albedo = Image.new("RGB", (size, size), (44, 48, 60))
    emis = Image.new("RGB", (size, size), (0, 0, 0))
    px = albedo.load()
    epx = emis.load()
    cx, cy = size // 2, size // 2
    for y in range(size):
        for x in range(size):
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            ring_idx = int(r // 28)
            seg_count = max(10, ring_idx * 8)
            seg_ang = (ang + math.pi) / (2 * math.pi) * seg_count
            on_seam = (abs(r - round(r / 28.0) * 28.0) < 1.5) or (
                abs(seg_ang - round(seg_ang)) < 0.035 and r > 22
            )
            if on_seam:
                px[x, y] = (24, 28, 38)
            else:
                tone = 54 + ((ring_idx + int(seg_ang)) % 3) * 7
                px[x, y] = jitter((tone - 4, tone, tone + 12), 5, rng)

            # Delicate glowing astral magic circle rings & 8-pointed star geometry
            in_ring = (abs(r - 78) < 2.2) or (abs(r - 168) < 2.6) or (abs(r - 224) < 2.0)
            star = False
            for k in range(4):
                a = k * math.pi / 4.0
                dist_line = abs(dx * math.sin(a) - dy * math.cos(a))
                if dist_line < 1.9 and 28 < r < 168:
                    star = True
            if in_ring or star:
                col = (72, 206, 224) if abs(r - 168) > 4 else (228, 184, 92)
                px[x, y] = col
                epx[x, y] = (int(col[0] * 0.55), int(col[1] * 0.55), int(col[2] * 0.55))
    save_tex(albedo, "sanctum_floor.png")
    save_tex(emis, "sanctum_floor_emission.png")


def make_ruin_stone():
    rng = random.Random(909)
    size = 128
    img = Image.new("RGB", (size, size), (48, 54, 66))
    px = img.load()
    for y in range(size):
        for x in range(size):
            band = 8 if (y % 32) < 2 else (-14 if (y % 32) > 30 else 0)
            col = (74 + band, 80 + band, 94 + band)
            px[x, y] = jitter(col, 6, rng)
    # Carved cyan rune band in middle
    for x in range(0, size, 8):
        for dy in range(58, 70):
            if (x // 8 + dy) % 3 != 0:
                px[x + 2, dy] = (92, 198, 214)
                px[x + 3, dy] = (62, 152, 174)
    save_tex(img, "ruin_stone.png")


if __name__ == "__main__":
    make_cobblestone()
    make_twilight_grass()
    make_wood_planks()
    make_stone_brick()
    make_plaster_timber()
    make_roof_shingles()
    make_warm_window()
    make_awning_stripe()
    make_tree_bark()
    make_sanctum_floor()
    make_ruin_stone()
    print("All pixel-art textures generated successfully.")
