#!/usr/bin/env python3
"""
Generate crisp, tileable, organic HD-2D pixel-art textures (Octopath Traveler visual craft):
- True periodic multi-octave fractal noise (zero artificial grid/wave patterns!)
- Fine irregular warm-grey cobblestones with soft subtle mortar & moss
- Lush organic twilight meadow grass with layered blades, soil mottling, & wildflower tufts
- 1024x1024 ancient mossy temple flagstone arena with delicate softly glowing astral filigree
- Pixel-art 3D grass/flower tuft cards for foreground depth
"""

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


def make_periodic_noise(size: int, seed: int, octaves=((8, 0.5), (16, 0.28), (32, 0.14), (64, 0.08))):
    """Generate seamless tileable multi-octave 2D value noise in [0, 1]."""
    rng = random.Random(seed)
    field = [[0.0] * size for _ in range(size)]
    total_w = sum(w for _, w in octaves)
    for freq, weight in octaves:
        grid = [[rng.random() for _ in range(freq)] for _ in range(freq)]
        scale = freq / float(size)
        for y in range(size):
            gy = y * scale
            y0 = int(math.floor(gy)) % freq
            y1 = (y0 + 1) % freq
            fy = gy - math.floor(gy)
            sy = fy * fy * (3.0 - 2.0 * fy)
            row_f = field[y]
            g0 = grid[y0]
            g1 = grid[y1]
            for x in range(size):
                gx = x * scale
                x0 = int(math.floor(gx)) % freq
                x1 = (x0 + 1) % freq
                fx = gx - math.floor(gx)
                sx = fx * fx * (3.0 - 2.0 * fx)
                v0 = g0[x0] * (1.0 - sx) + g0[x1] * sx
                v1 = g1[x0] * (1.0 - sx) + g1[x1] * sx
                row_f[x] += (v0 * (1.0 - sy) + v1 * sy) * (weight / total_w)
    return field


def make_cobblestone():
    """Fine, natural, irregular warm-taupe/slate Octopath-style village cobblestones (256x256)."""
    rng = random.Random(1101)
    size = 256
    noise = make_periodic_noise(size, 1102, octaves=((6, 0.45), (14, 0.30), (32, 0.25)))
    # Soft earthy warm mortar base (NOT harsh black!)
    img = Image.new("RGB", (size, size), (58, 54, 52))
    px = img.load()

    rows = 16  # Fine miniature pavers!
    row_h = size // rows
    stone_palette = [
        (118, 108, 98),
        (106, 98, 92),
        (126, 114, 100),
        (96, 92, 90),
        (114, 106, 102),
        (132, 120, 104),
    ]

    for r in range(rows):
        y0 = r * row_h
        offset = (r % 2) * 11 + rng.randint(-3, 3)
        x = -offset
        while x < size + 24:
            w = rng.randint(14, 24)
            col = rng.choice(stone_palette)
            # Subtle organic warmth variation per stone
            warm_shift = rng.randint(-6, 6)
            col = (clamp(col[0] + warm_shift), clamp(col[1] + warm_shift * 0.7), clamp(col[2] + warm_shift * 0.4))
            for yy in range(y0 + 1, y0 + row_h - 1):
                for xx in range(x + 1, x + w - 1):
                    # Slightly rounded corners for hand-laid medieval cobbles
                    in_corner = (yy in (y0 + 1, y0 + row_h - 2)) and (xx in (x + 1, x + w - 2))
                    if in_corner:
                        continue
                    tx = xx % size
                    ty = yy % size
                    n_mod = int((noise[ty][tx] - 0.5) * 26)
                    c = (clamp(col[0] + n_mod), clamp(col[1] + n_mod), clamp(col[2] + n_mod))
                    if yy == y0 + 1:
                        c = tuple(clamp(v + 12) for v in c)
                    elif yy == y0 + row_h - 2:
                        c = tuple(clamp(v - 14) for v in c)
                    elif xx == x + 1:
                        c = tuple(clamp(v + 7) for v in c)
                    elif xx == x + w - 2:
                        c = tuple(clamp(v - 10) for v in c)
                    px[tx, ty] = jitter(c, 4, rng)
            x += w

    # Subtle weathered dirt & tiny moss specks tucked in mortar seams
    for y in range(size):
        for x in range(size):
            r_c, g_c, b_c = px[x, y]
            if r_c < 70 and noise[y][x] > 0.60 and rng.random() < 0.45:
                px[x, y] = jitter((64, 82, 54), 7, rng)
            elif rng.random() < 0.02:
                # Subtle worn sand grit speck
                px[x, y] = tuple(clamp(v + rng.randint(-10, 10)) for v in px[x, y])

    save_tex(img, "cobblestone.png")


def make_twilight_grass():
    """Organic 256x256 HD-2D twilight meadow grass using multi-octave periodic noise (ZERO grid look!)."""
    rng = random.Random(2202)
    size = 256
    macro = make_periodic_noise(size, 2203, octaves=((4, 0.50), (8, 0.30), (16, 0.20)))
    detail = make_periodic_noise(size, 2204, octaves=((16, 0.45), (32, 0.35), (64, 0.20)))

    img = Image.new("RGB", (size, size), (48, 70, 46))
    px = img.load()

    # Rich natural earthy-olive & twilight-moss palette (no garish neon, no repeating dots)
    for y in range(size):
        for x in range(size):
            m = macro[y][x]
            d = detail[y][x]
            v = m * 0.68 + d * 0.32
            if v < 0.32:
                # Shaded mossy earth pocket
                base = (44, 58, 40)
            elif v < 0.48:
                # Deep twilight grass
                base = (48, 72, 46)
            elif v < 0.64:
                # Lush olive meadow
                base = (58, 86, 52)
            elif v < 0.78:
                # Soft moonlit sage grass
                base = (70, 98, 58)
            else:
                # Warm golden-olive dry grass tips
                base = (84, 108, 62)
            px[x, y] = jitter(base, 4, rng)

    # Fine hand-drawn diagonal/upright pixel grass blades (organic clumps!)
    for _ in range(1100):
        gx = rng.randrange(size)
        gy = rng.randrange(size)
        m = macro[gy][gx]
        if m < 0.36:
            blade_col = rng.choice([(36, 54, 34), (44, 66, 40)])
        else:
            blade_col = rng.choice([(76, 110, 62), (92, 124, 68), (64, 94, 54), (104, 128, 72)])
        h = rng.randint(2, 5)
        lean = rng.choice([-1, 0, 0, 1])
        for dy in range(h):
            tx = (gx + (lean if dy >= h - 1 else 0)) % size
            ty = (gy - dy) % size
            # Tip brighter than root
            boost = 10 if dy == h - 1 else (-6 if dy == 0 else 0)
            px[tx, ty] = tuple(clamp(c + boost) for c in blade_col)

    # Small natural clover/pebble clusters & subtle warm fallen autumn leaves (sparse & tasteful!)
    for _ in range(36):
        cx = rng.randrange(size)
        cy = rng.randrange(size)
        col = rng.choice([(146, 92, 48), (176, 124, 58), (124, 116, 102)])
        px[cx, cy] = col
        px[(cx + 1) % size, cy] = tuple(clamp(c - 18) for c in col)

    for _ in range(26):
        fx = rng.randrange(size)
        fy = rng.randrange(size)
        if macro[fy][fx] > 0.46:
            fcol = rng.choice([(226, 198, 104), (214, 224, 232), (212, 160, 178)])
            px[fx, fy] = fcol
            px[(fx + 1) % size, (fy + 1) % size] = (54, 82, 48)

    save_tex(img, "grass_twilight.png")


def make_grass_tuft_card():
    """Crisp 48x32 transparent pixel grass & wildflower tuft card for 3D ground dressing."""
    rng = random.Random(2299)
    w, h = 48, 32
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Draw layered pixel grass blades springing from bottom center
    for _ in range(26):
        bx = rng.randint(10, 38)
        bh = rng.randint(9, 22)
        lean = rng.randint(-6, 6)
        col_root = (36, 56, 36, 255)
        col_mid = rng.choice([(54, 86, 48, 255), (68, 102, 56, 255)])
        col_tip = rng.choice([(96, 134, 72, 255), (118, 152, 82, 255)])
        for step in range(bh):
            t = step / max(1, bh - 1)
            x = int(bx + lean * (t * t))
            y = h - 2 - step
            if 1 <= x < w - 1 and 1 <= y < h - 1:
                col = col_root if t < 0.3 else (col_mid if t < 0.78 else col_tip)
                im.putpixel((x, y), col)
                if step < bh // 2:
                    im.putpixel((x + 1, y), col_root)
    # 3 tiny warm wildflowers on tips
    for fx, fy, fc in [(16, 14, (242, 206, 104, 255)), (28, 11, (226, 236, 248, 255)), (35, 16, (236, 168, 186, 255))]:
        d.rectangle([fx, fy, fx + 1, fy + 1], fill=fc)
    save_tex(im, "grass_tuft.png")


def make_wood_planks():
    rng = random.Random(303)
    size = 128
    img = Image.new("RGB", (size, size), (46, 32, 22))
    px = img.load()
    planks = 8
    ph = size // planks
    bases = [(110, 78, 52), (96, 68, 46), (118, 86, 58), (88, 62, 42)]
    for p in range(planks):
        y0 = p * ph
        col = bases[p % len(bases)]
        seam_x = (p * 37 + 19) % size
        for y in range(y0 + 1, y0 + ph - 1):
            for x in range(size):
                if x == seam_x:
                    px[x, y] = (40, 28, 20)
                    continue
                grain = int(math.sin((x + p * 13) * 0.18 + math.sin(y * 0.7)) * 6)
                c = tuple(clamp(v + grain) for v in col)
                if y == y0 + 1:
                    c = tuple(clamp(v + 12) for v in c)
                elif y == y0 + ph - 2:
                    c = tuple(clamp(v - 14) for v in c)
                px[x, y] = jitter(c, 3, rng)
        for nx in [(seam_x + 3) % size, (seam_x - 3) % size]:
            px[nx, y0 + 4] = (48, 44, 48)
            px[nx, y0 + ph - 5] = (48, 44, 48)
    save_tex(img, "wood_planks.png")


def make_stone_brick():
    rng = random.Random(404)
    size = 128
    noise = make_periodic_noise(size, 405, octaves=((8, 0.5), (16, 0.3), (32, 0.2)))
    img = Image.new("RGB", (size, size), (48, 48, 54))
    px = img.load()
    rows = 8
    rh = size // rows
    cols = 4
    bw = size // cols
    tones = [(104, 100, 104), (92, 90, 96), (114, 108, 108), (84, 86, 92)]
    for r in range(rows):
        y0 = r * rh
        off = (r % 2) * (bw // 2)
        for c_idx in range(cols + 1):
            x0 = c_idx * bw - off
            col = rng.choice(tones)
            for y in range(y0 + 1, y0 + rh - 1):
                for x in range(x0 + 1, x0 + bw - 1):
                    tx, ty = x % size, y % size
                    nm = int((noise[ty][tx] - 0.5) * 20)
                    val = (clamp(col[0] + nm), clamp(col[1] + nm), clamp(col[2] + nm))
                    if y == y0 + 1:
                        val = tuple(clamp(v + 12) for v in val)
                    elif y == y0 + rh - 2:
                        val = tuple(clamp(v - 14) for v in val)
                    px[tx, ty] = jitter(val, 4, rng)
    for _ in range(130):
        mx = rng.randrange(size)
        my = rng.randint(size - 38, size - 1)
        px[mx, my] = jitter((58, 82, 54), 8, rng)
    save_tex(img, "stone_brick.png")


def make_plaster_timber():
    rng = random.Random(505)
    size = 128
    img = Image.new("RGB", (size, size), (206, 192, 166))
    px = img.load()
    for y in range(size):
        eave_shade = -38 if y < 14 else (-18 if y < 24 else 0)
        for x in range(size):
            n = int(math.sin(x * 0.3) * math.cos(y * 0.3) * 5)
            base = (204 + eave_shade + n, 188 + eave_shade + n, 162 + eave_shade + n)
            px[x, y] = jitter(base, 4, rng)
    draw = ImageDraw.Draw(img)
    beam = (62, 42, 30)
    beam_hi = (84, 58, 40)
    for y0, h in [(0, 10), (58, 10), (118, 10)]:
        draw.rectangle([0, y0, size - 1, y0 + h - 1], fill=beam)
        draw.line([0, y0 + 1, size - 1, y0 + 1], fill=beam_hi)
    for x0 in [0, 60, 118]:
        draw.rectangle([x0, 0, x0 + 9, size - 1], fill=beam)
        draw.line([x0 + 1, 0, x0 + 1, size - 1], fill=beam_hi)
    draw.line([9, 58, 59, 10], fill=beam, width=6)
    draw.line([117, 58, 69, 10], fill=beam, width=6)
    save_tex(img, "house_wall.png")


def make_roof_shingles():
    rng = random.Random(606)
    size = 128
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
    size = 64
    albedo = Image.new("RGB", (size, size), (56, 38, 26))
    emis = Image.new("RGB", (size, size), (0, 0, 0))
    da = ImageDraw.Draw(albedo)
    de = ImageDraw.Draw(emis)
    for y in range(8, 56):
        t = (y - 8) / 48.0
        r = clamp(255)
        g = clamp(228 - t * 55)
        b = clamp(148 - t * 75)
        for x in range(8, 56):
            d = math.hypot((x - 32) / 24.0, (y - 36) / 24.0)
            boost = max(0.0, 1.0 - d) * 30
            col = (clamp(r), clamp(g + boost), clamp(b + boost * 0.7))
            albedo.putpixel((x, y), col)
            emis.putpixel((x, y), col)
    frame = (54, 36, 24)
    frame_hi = (78, 54, 36)
    for box in [
        [0, 0, 63, 7], [0, 56, 63, 63], [0, 0, 7, 63], [56, 0, 63, 63],
        [29, 6, 34, 57], [6, 29, 57, 34]
    ]:
        da.rectangle(box, fill=frame)
        de.rectangle(box, fill=(0, 0, 0))
    da.rectangle([2, 56, 61, 61], fill=frame_hi)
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
    """
    1024x1024 weathered warm-olive mossy ancient temple flagstone arena with
    delicate, crisp, softly glowing astral geometric filigree (matching the video's
    refined temple stonework instead of thick neon stripes!).
    """
    rng = random.Random(808)
    size = 1024
    # Generate 256px organic weathering & moss noise and upscale with crisp pixel feel (4x)
    small_n = make_periodic_noise(256, 809, octaves=((6, 0.45), (14, 0.35), (32, 0.20)))
    albedo = Image.new("RGB", (size, size), (68, 72, 68))
    emis = Image.new("RGB", (size, size), (0, 0, 0))
    px = albedo.load()
    epx = emis.load()
    cx, cy = size // 2, size // 2

    # Pre-assign per-block subtle warm/cool ancient sandstone tones
    block_tones = {}
    for ring in range(28):
        segs = max(8, ring * 6)
        for s in range(segs + 2):
            block_tones[(ring, s)] = rng.choice([
                (94, 96, 88), (84, 88, 84), (104, 102, 92),
                (76, 82, 82), (96, 94, 84), (88, 92, 90)
            ])

    # Work at 2px pixel-art texel grid inside 1024x1024 so every stone block looks crisp & finely detailed!
    step = 2
    for y in range(0, size, step):
        ny = (y >> 2) & 255
        for x in range(0, size, step):
            nx = (x >> 2) & 255
            dx = (x + 1) - cx
            dy = (y + 1) - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)

            # Fine concentric temple masonry blocks (22px ring width -> ~22 concentric rings!)
            ring_w = 22.0
            ring_idx = int(r // ring_w)
            seg_count = max(8, ring_idx * 6)
            seg_pos = ((ang + math.pi) / (2.0 * math.pi)) * seg_count + (ring_idx % 2) * 0.5
            seg_idx = int(math.floor(seg_pos)) % seg_count

            r_frac = (r % ring_w) / ring_w
            s_frac = seg_pos - math.floor(seg_pos)
            on_seam = (r_frac < 0.08 or r_frac > 0.94) or ((s_frac < 0.04 or s_frac > 0.96) and r > 24.0)

            n_val = small_n[ny][nx]
            if on_seam:
                # Mossy ancient masonry seam
                if n_val > 0.58 and r > 180:
                    col = (54, 72, 52)
                else:
                    col = (44, 48, 50)
            else:
                base = block_tones.get((ring_idx, seg_idx), (90, 92, 86))
                n_mod = int((n_val - 0.5) * 26)
                # Edge moss creeping inward near outer perimeter
                moss_t = max(0.0, (r - 320.0) / 180.0) * max(0.0, n_val - 0.44) * 1.4
                r_c = clamp(base[0] + n_mod - moss_t * 32)
                g_c = clamp(base[1] + n_mod + moss_t * 14)
                b_c = clamp(base[2] + n_mod - moss_t * 28)
                # Subtle top bevel on inner ring edge
                if r_frac < 0.14:
                    r_c, g_c, b_c = clamp(r_c + 10), clamp(g_c + 10), clamp(b_c + 9)
                col = (r_c, g_c, b_c)

            # Delicate, refined engraved Astral Magic Circle in the center (subtle & intricate!)
            em_col = (0, 0, 0)
            ring_thin = (
                abs(r - 110.0) < 2.1 or abs(r - 122.0) < 1.6 or
                abs(r - 236.0) < 2.4 or abs(r - 252.0) < 1.6 or
                abs(r - 360.0) < 2.0
            )
            # Outer tick rune dashes between r=236 and r=252
            rune_tick = (238.0 < r < 250.0) and (abs(math.sin(ang * 24.0)) > 0.92)
            # Crisp inner 8-pointed star filigree inside r=236
            star_line = False
            if 34.0 < r < 236.0:
                for k in range(4):
                    a = k * (math.pi / 4.0)
                    dist_l = abs(dx * math.sin(a) - dy * math.cos(a))
                    if dist_l < 1.6:
                        star_line = True
                        break
            # Inner sacred hexagram/octagon chord ring
            chord = False
            if 122.0 < r < 236.0:
                ang8 = ((ang + math.pi) % (math.pi / 4.0)) - (math.pi / 8.0)
                if abs(r * math.cos(ang8) - 186.0) < 1.8:
                    chord = True

            if ring_thin or rune_tick or star_line or chord:
                if abs(r - 236.0) < 4.0 or rune_tick or chord:
                    # Soft luminous golden-ivory filigree
                    col = (236, 214, 152)
                    em_col = (140, 120, 72)
                else:
                    # Delicate ethereal pale-cyan filigree
                    col = (164, 232, 240)
                    em_col = (72, 138, 156)

            for dy2 in range(step):
                for dx2 in range(step):
                    px[x + dx2, y + dy2] = col
                    epx[x + dx2, y + dy2] = em_col

    save_tex(albedo, "sanctum_floor.png")
    save_tex(emis, "sanctum_floor_emission.png")


def make_ruin_stone():
    rng = random.Random(909)
    size = 128
    noise = make_periodic_noise(size, 910, octaves=((8, 0.5), (16, 0.3), (32, 0.2)))
    img = Image.new("RGB", (size, size), (56, 60, 64))
    px = img.load()
    for y in range(size):
        for x in range(size):
            band = 8 if (y % 32) < 2 else (-14 if (y % 32) > 30 else 0)
            nm = int((noise[y][x] - 0.5) * 20)
            col = (78 + band + nm, 82 + band + nm, 88 + band + nm)
            px[x, y] = jitter(col, 4, rng)
    for x in range(0, size, 8):
        for dy in range(58, 70):
            if (x // 8 + dy) % 3 != 0:
                px[x + 2, dy] = (92, 198, 214)
                px[x + 3, dy] = (62, 152, 174)
    save_tex(img, "ruin_stone.png")


if __name__ == "__main__":
    make_cobblestone()
    make_twilight_grass()
    make_grass_tuft_card()
    make_wood_planks()
    make_stone_brick()
    make_plaster_timber()
    make_roof_shingles()
    make_warm_window()
    make_awning_stripe()
    make_tree_bark()
    make_sanctum_floor()
    make_ruin_stone()
    print("All upgraded organic HD-2D textures generated successfully!")
