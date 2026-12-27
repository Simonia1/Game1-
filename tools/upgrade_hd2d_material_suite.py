#!/usr/bin/env python3
"""
Unified Octopath-style 16-bit HD-2D Texture + Normal Map + RGBA Terrain Mask Suite.
Replaces flat/rough procedural textures with crisp, warm, hand-dithered pixel-art
materials (64x64 / 96x96 native pixel grid upscaled 4x nearest-neighbor) PLUS paired
3D tangent-space Normal Maps (*_normal.png) so Godot Forward+ sunlight & lanterns catch
every cobblestone bevel, brick edge, timber plank grain, and roof shingle!

Also regenerates TRUE 4-channel RGBA terrain splatmaps matching shaders/hd2d_terrain.gdshader:
  R = cobble / flagstone roads & plazas
  G = dirt / sand / limestone dust trails
  B = mossy highland / woodland grass
  A = wet shoreline / riverbank silt ONLY (0 everywhere else!)
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(TEX_DIR, exist_ok=True)

BAYER4 = (np.array([
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
], dtype=np.float32) / 16.0) - 0.5


def tile_bayer(h, w):
    return np.tile(BAYER4, (h // 4 + 1, w // 4 + 1))[:h, :w]


def quantize_palette(rgb: np.ndarray, palette: np.ndarray, dither_strength: float = 14.0) -> np.ndarray:
    h, w, _ = rgb.shape
    d = tile_bayer(h, w)[..., None] * dither_strength
    arr = np.clip(rgb.astype(np.float32) + d, 0, 255)
    diff = arr[:, :, None, :] - palette[None, None, :, :]
    dist2 = np.sum(diff * diff, axis=-1)
    idx = np.argmin(dist2, axis=-1)
    return palette[idx].astype(np.uint8)


def save_tex_and_normal(name: str, rgb_small: np.ndarray, height_small: np.ndarray, out_size: int = 256, normal_strength: float = 2.6):
    # Save crisp nearest-neighbor upscaled albedo
    albedo = Image.fromarray(rgb_small.astype(np.uint8)).resize((out_size, out_size), Image.Resampling.NEAREST)
    albedo.save(os.path.join(TEX_DIR, f"{name}.png"))

    # Compute seamless Sobel-like tangent normal map from height field
    hf = height_small.astype(np.float32)
    hf = (hf - hf.min()) / max(1e-5, (hf.max() - hf.min()))
    dx = (np.roll(hf, -1, axis=1) - np.roll(hf, 1, axis=1)) * normal_strength
    dy = (np.roll(hf, -1, axis=0) - np.roll(hf, 1, axis=0)) * normal_strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(hf)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrgb = np.stack([
        np.clip((nx * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((ny * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((nz * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
    ], axis=-1).astype(np.uint8)
    nimg = Image.fromarray(nrgb).resize((out_size, out_size), Image.Resampling.NEAREST)
    nimg.save(os.path.join(TEX_DIR, f"{name}_normal.png"))


def fbm_tile(n: int, seed: int, freqs=(2, 4, 8, 16)) -> np.ndarray:
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n] / float(n)
    acc = np.zeros((n, n), dtype=np.float32)
    amp = 0.5
    for f in freqs:
        ph1 = rng.uniform(0, math.tau)
        ph2 = rng.uniform(0, math.tau)
        ph3 = rng.uniform(0, math.tau)
        acc += amp * (
            np.sin(x * math.tau * f + ph1) * np.cos(y * math.tau * f + ph2)
            + 0.5 * np.sin((x + y) * math.tau * f + ph3)
        )
        amp *= 0.55
    return (acc - acc.min()) / max(1e-5, acc.max() - acc.min())


def gen_grass_natural():
    n = 64
    rng = np.random.default_rng(101)
    pal = np.array([
        [44, 62, 34], [58, 80, 42], [74, 98, 50], [92, 114, 58],
        [108, 126, 66], [66, 76, 44], [126, 112, 74],
    ], dtype=np.float32)
    base = fbm_tile(n, 101)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 48 + base * 56
    rgb[..., 1] = 66 + base * 58
    rgb[..., 2] = 36 + base * 28
    hmap = base * 0.5 + 0.25
    # Crisp 16-bit grass blade tufts & tiny warm wildflowers
    for _ in range(190):
        px, py = int(rng.integers(0, n)), int(rng.integers(0, n))
        for dy in range(3):
            yy = (py - dy) % n
            xx = (px + (1 if dy == 2 and rng.random() > 0.5 else 0)) % n
            shade = 1.0 + dy * 0.14
            rgb[yy, xx] = np.clip([64 * shade, 94 * shade, 44 * shade], 0, 255)
            hmap[yy, xx] = 0.72 + dy * 0.08
    for _ in range(12):
        px, py = int(rng.integers(0, n)), int(rng.integers(0, n))
        rgb[py, px] = [144, 132, 82]
        hmap[py, px] = 0.9
    q = quantize_palette(rgb, pal, 10.0)
    save_tex_and_normal("grass_natural", q, hmap, 256, 2.0)

    # Twilight mossy grass (richer emerald-teal pine understory)
    pal_tw = np.array([
        [32, 50, 34], [44, 66, 44], [58, 84, 52], [74, 98, 60], [88, 108, 68], [46, 60, 48]
    ], dtype=np.float32)
    rgb_tw = rgb.copy()
    rgb_tw[..., 0] *= 0.76
    rgb_tw[..., 1] *= 0.86
    rgb_tw[..., 2] *= 1.08
    save_tex_and_normal("grass_twilight", quantize_palette(rgb_tw, pal_tw, 10.0), hmap, 256, 2.0)


def gen_dirt_path():
    n = 64
    rng = np.random.default_rng(202)
    pal = np.array([
        [72, 56, 42], [92, 72, 54], [112, 88, 66], [132, 106, 78], [148, 122, 92], [58, 46, 36]
    ], dtype=np.float32)
    f = fbm_tile(n, 202)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 74 + f * 66
    rgb[..., 1] = 58 + f * 56
    rgb[..., 2] = 44 + f * 42
    hmap = f * 0.5 + 0.25
    # Crisp scattered river pebbles & wagon-rut grain
    for _ in range(95):
        px, py = int(rng.integers(0, n)), int(rng.integers(0, n))
        c = rng.choice([0, 1, 2])
        if c == 0:
            rgb[py, px] = [148, 128, 102]
            rgb[(py + 1) % n, px] = [66, 52, 40]
            hmap[py, px] = 0.88
        else:
            rgb[py, px] = [62, 48, 36]
            hmap[py, px] = 0.20
    save_tex_and_normal("dirt_path", quantize_palette(rgb, pal, 11.0), hmap, 256, 2.4)


def gen_sand_coastal():
    n = 64
    rng = np.random.default_rng(303)
    pal = np.array([
        [96, 84, 64], [118, 104, 78], [138, 122, 94], [156, 138, 108],
        [78, 70, 56], [82, 90, 74],
    ], dtype=np.float32)
    f = fbm_tile(n, 303, (2, 4, 8))
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 98 + f * 52
    rgb[..., 1] = 86 + f * 48
    rgb[..., 2] = 66 + f * 38
    hmap = f * 0.45 + 0.25
    # Coastal shingle stones, dark wet grit & tiny sea-shells (NO repetitive horizontal sine stripes!)
    for _ in range(130):
        px, py = int(rng.integers(0, n)), int(rng.integers(0, n))
        w = int(rng.integers(1, 3))
        if rng.random() < 0.55:
            rgb[py, px:(px + w) % n if px + w <= n else n] = [152, 136, 108]
            rgb[(py + 1) % n, px] = [74, 66, 52]
            hmap[py, px] = 0.85
        else:
            rgb[py, px] = [76, 70, 58]
            hmap[py, px] = 0.22
    save_tex_and_normal("sand_coastal", quantize_palette(rgb, pal, 10.0), hmap, 256, 2.2)


def gen_limestone_dust():
    n = 64
    rng = np.random.default_rng(404)
    pal = np.array([
        [76, 74, 70], [96, 94, 88], [118, 115, 108], [138, 134, 124],
        [156, 152, 142], [60, 58, 56],
    ], dtype=np.float32)
    f = fbm_tile(n, 404, (2, 4, 8, 16))
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 80 + f * 66
    rgb[..., 1] = 78 + f * 64
    rgb[..., 2] = 72 + f * 58
    hmap = f * 0.4 + 0.3
    # Angular broken white-limestone quarry chips & dark shale fissures
    for _ in range(150):
        px, py = int(rng.integers(0, n)), int(rng.integers(0, n))
        s = int(rng.integers(1, 3))
        hi = rng.random() > 0.45
        for dy in range(s):
            for dx in range(s):
                yy, xx = (py + dy) % n, (px + dx) % n
                if hi:
                    rgb[yy, xx] = [152, 148, 138]
                    hmap[yy, xx] = 0.90
                else:
                    rgb[yy, xx] = [62, 60, 56]
                    hmap[yy, xx] = 0.15
        rgb[(py + s) % n, px] = [58, 56, 52]
    save_tex_and_normal("limestone_dust", quantize_palette(rgb, pal, 10.0), hmap, 256, 2.8)


def gen_cobble_voronoi(name: str, seed: int, palette: np.ndarray, num_stones: int = 36, mossy: bool = True):
    """Crisp 16-bit hand-beveled irregular cobblestones with deep mortar & top-left rim highlights!"""
    n = 64
    rng = np.random.default_rng(seed)
    pts = rng.uniform(0, n, (num_stones, 2))
    stone_tones = rng.integers(1, len(palette) - 1, size=num_stones)
    ys, xs = np.mgrid[0:n, 0:n]
    d1 = np.full((n, n), 1e9, dtype=np.float32)
    d2 = np.full((n, n), 1e9, dtype=np.float32)
    owner = np.zeros((n, n), dtype=np.int32)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(xs - px)
        dx = np.minimum(dx, n - dx)
        dy = np.abs(ys - py)
        dy = np.minimum(dy, n - dy)
        dist = np.sqrt(dx * dx + dy * dy)
        closer = dist < d1
        d2 = np.where(closer, d1, np.minimum(d2, dist))
        d1 = np.where(closer, dist, d1)
        owner = np.where(closer, i, owner)

    edge = d2 - d1
    is_mortar = edge < 1.35
    is_rim = (edge >= 1.35) & (edge < 2.35)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    hmap = np.zeros((n, n), dtype=np.float32)
    noise = fbm_tile(n, seed + 7)
    for y in range(n):
        for x in range(n):
            if is_mortar[y, x]:
                if mossy and noise[y, x] > 0.62:
                    rgb[y, x] = [56, 72, 42]
                else:
                    rgb[y, x] = palette[0]
                hmap[y, x] = 0.08
            else:
                base_col = palette[stone_tones[owner[y, x]]].copy()
                # Subtle top-left bevel highlight vs bottom-right shadow
                tl_edge = is_mortar[(y - 1) % n, x] or is_mortar[y, (x - 1) % n]
                br_edge = is_mortar[(y + 1) % n, x] or is_mortar[y, (x + 1) % n]
                if tl_edge:
                    base_col = np.clip(base_col * 1.18 + 10, 0, 255)
                    hmap[y, x] = 0.92
                elif br_edge:
                    base_col = np.clip(base_col * 0.78, 0, 255)
                    hmap[y, x] = 0.45
                else:
                    base_col = np.clip(base_col + (noise[y, x] - 0.5) * 20.0, 0, 255)
                    hmap[y, x] = 0.78 if not is_rim[y, x] else 0.65
                rgb[y, x] = base_col
    save_tex_and_normal(name, quantize_palette(rgb, palette, 8.0), hmap, 256, 3.2)


def gen_brick_and_flagstone(name: str, seed: int, palette: np.ndarray, rows: int = 6, cols: int = 4, moss_chance: float = 0.16):
    n = 64
    rng = np.random.default_rng(seed)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    hmap = np.full((n, n), 0.10, dtype=np.float32)
    rgb[:, :] = palette[0]
    rh = n // rows
    cw = n // cols
    noise = fbm_tile(n, seed + 13)
    for r in range(rows):
        y0 = r * rh
        y1 = n if r == rows - 1 else (r + 1) * rh
        off = (cw // 2) if (r % 2 == 1) else 0
        for c_i in range(cols + 1):
            x0 = (c_i * cw - off) % n
            tone = palette[int(rng.integers(1, len(palette) - 1))].copy()
            for dy in range(1, y1 - y0):
                yy = (y0 + dy) % n
                for dx in range(1, cw):
                    xx = (x0 + dx) % n
                    col = tone + (noise[yy, xx] - 0.5) * 18.0
                    h = 0.76
                    if dy == 1 or dx == 1:
                        col = col * 1.15 + 8
                        h = 0.92
                    elif dy == (y1 - y0 - 1) or dx == (cw - 1):
                        col = col * 0.78
                        h = 0.45
                    rgb[yy, xx] = np.clip(col, 0, 255)
                    hmap[yy, xx] = h
    # Subtle pixel moss flecks in mortar seams
    if moss_chance > 0.0:
        for y in range(n):
            for x in range(n):
                if hmap[y, x] < 0.25 and noise[y, x] > (1.0 - moss_chance):
                    rgb[y, x] = [62, 82, 46]
    save_tex_and_normal(name, quantize_palette(rgb, palette, 7.0), hmap, 256, 3.0)


def gen_wood_planks():
    n = 64
    rng = np.random.default_rng(606)
    pal = np.array([
        [44, 30, 20], [68, 46, 30], [88, 60, 38], [108, 76, 48], [126, 92, 60], [142, 108, 72]
    ], dtype=np.float32)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    hmap = np.full((n, n), 0.7, dtype=np.float32)
    noise = fbm_tile(n, 606, (2, 6, 12))
    plank_h = 8
    for p in range(n // plank_h):
        y0 = p * plank_h
        base_tone = pal[int(rng.integers(2, 5))]
        seam_x = int(rng.integers(12, n - 12))
        for dy in range(plank_h):
            yy = y0 + dy
            for x in range(n):
                if dy == 0 or x == seam_x:
                    rgb[yy, x] = pal[0]
                    hmap[yy, x] = 0.12
                else:
                    grain = math.sin(x * 0.22 + p * 1.7 + noise[yy, x] * 3.0) * 10.0
                    col = base_tone + grain + (noise[yy, x] - 0.5) * 14.0
                    h = 0.74
                    if dy == 1:
                        col = col * 1.14 + 6
                        h = 0.90
                    elif dy == plank_h - 1:
                        col = col * 0.80
                        h = 0.45
                    rgb[yy, x] = np.clip(col, 0, 255)
                    hmap[yy, x] = h
        # Iron nail heads near plank joint
        for nx in ((seam_x - 2) % n, (seam_x + 2) % n):
            for ny in (y0 + 2, y0 + plank_h - 3):
                rgb[ny, nx] = [38, 36, 38]
                hmap[ny, nx] = 0.95
    save_tex_and_normal("wood_planks", quantize_palette(rgb, pal, 7.0), hmap, 256, 2.8)


def gen_rock_natural():
    n = 64
    pal = np.array([
        [48, 46, 44], [68, 66, 62], [88, 86, 80], [108, 104, 96], [128, 124, 114], [58, 76, 46]
    ], dtype=np.float32)
    f1 = fbm_tile(n, 707, (2, 4, 8, 16))
    f2 = fbm_tile(n, 708, (3, 6, 12))
    ridge = 1.0 - np.abs(f1 * 2.0 - 1.0)
    hmap = np.clip(ridge * 0.65 + f2 * 0.35, 0, 1)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 52 + hmap * 74
    rgb[..., 1] = 50 + hmap * 72
    rgb[..., 2] = 46 + hmap * 66
    # Mossy crevices
    moss_m = (hmap < 0.32) & (f2 > 0.56)
    rgb[moss_m] = [60, 78, 46]
    save_tex_and_normal("rock_natural", quantize_palette(rgb, pal, 9.0), hmap, 256, 3.4)


# =============================================================================
# TRUE 4-CHANNEL RGBA TERRAIN SPLATMAPS (Matches hd2d_terrain.gdshader 100%!)
#   R = cobble / flagstone roads & plazas
#   G = dirt / sand / limestone dust trails
#   B = deep mossy forest / highland floor
#   A = wet shoreline / riverbank silt ONLY (0 elsewhere!)
# =============================================================================
def world_to_mask(wx, wz, wmin_x=-180.0, wmin_z=-160.0, wsize_x=360.0, wsize_z=320.0, msize=1024):
    return (int(((wx - wmin_x) / wsize_x) * msize), int(((wz - wmin_z) / wsize_z) * msize))


def paint_path(draw, pts, width_px, color):
    for i in range(len(pts) - 1):
        draw.line([pts[i], pts[i + 1]], fill=color, width=width_px)
    r = width_px // 2
    for px, py in pts:
        draw.ellipse([px - r, py - r, px + r, py + r], fill=color)


def build_port_mask_rgba():
    ms = 1024
    r_cobble = Image.new("L", (ms, ms), 0)
    g_dirt = Image.new("L", (ms, ms), 0)
    b_moss = Image.new("L", (ms, ms), 0)
    a_wet = Image.new("L", (ms, ms), 0)
    dr, dg, db, da = ImageDraw.Draw(r_cobble), ImageDraw.Draw(g_dirt), ImageDraw.Draw(b_moss), ImageDraw.Draw(a_wet)
    to_m = lambda x, z: world_to_mask(x, z)

    # North Merchant Harbor: rich curved cobblestone quay, market square & Lampmaker's Alley!
    p0, p1 = to_m(-68, -48), to_m(54, -6)
    dr.rounded_rectangle([p0[0], p0[1], p1[0], p1[1]], radius=42, fill=245)
    # Dirt / sandy coastal highways & south peninsula trails
    paint_path(dg, [to_m(-150, -22), to_m(-92, -22), to_m(-64, -24)], 34, 235)
    paint_path(dg, [to_m(46, -28), to_m(74, -50), to_m(112, -80), to_m(145, -108)], 32, 235)
    paint_path(dg, [to_m(0, 14), to_m(16, 32), to_m(44, 38), to_m(66, 34)], 30, 235)
    paint_path(dg, [to_m(14, 32), to_m(-12, 46), to_m(-36, 48)], 28, 225)
    # Lush coastal hillside moss in North/West/SW reed marsh
    db.rectangle([0, 0, ms, to_m(0, -50)[1]], fill=210)
    db.ellipse([to_m(-110, 20)[0], to_m(-110, 20)[1], to_m(-14, 92)[0], to_m(-14, 92)[1]], fill=220)
    # Wet shoreline silt ONLY right along estuary edge (Z=-8..-5 and Z=13..18)!
    da.rectangle([to_m(-120, -8)[0], to_m(-120, -8)[1], to_m(100, -4)[0], to_m(100, -4)[1]], fill=140)
    da.rectangle([to_m(-110, 13)[0], to_m(-110, 13)[1], to_m(90, 19)[0], to_m(90, 19)[1]], fill=170)

    r_cobble = r_cobble.filter(ImageFilter.GaussianBlur(7))
    g_dirt = g_dirt.filter(ImageFilter.GaussianBlur(7))
    b_moss = b_moss.filter(ImageFilter.GaussianBlur(10))
    a_wet = a_wet.filter(ImageFilter.GaussianBlur(6))
    Image.merge("RGBA", (r_cobble, g_dirt, b_moss, a_wet)).save(os.path.join(TEX_DIR, "port_terrain_mask.png"))


def build_quarry_mask_rgba():
    ms = 1024
    r_cobble = Image.new("L", (ms, ms), 0)
    g_dust = Image.new("L", (ms, ms), 0)
    b_moss = Image.new("L", (ms, ms), 0)
    a_wet = Image.new("L", (ms, ms), 0)
    dr, dg, db, da = ImageDraw.Draw(r_cobble), ImageDraw.Draw(g_dust), ImageDraw.Draw(b_moss), ImageDraw.Draw(a_wet)
    to_m = lambda x, z: world_to_mask(x, z)

    # Cobble stone yard around Hal's Outpost, Checkpoint & Orin's Workshop
    c0, c1 = to_m(-14, 24), to_m(52, 52)
    dr.rounded_rectangle([c0[0], c0[1], c1[0], c1[1]], radius=34, fill=215)
    # Quarry limestone dust open pit & winding mule haul road
    q0, q1 = to_m(-86, -54), to_m(20, 28)
    dg.ellipse([q0[0], q0[1], q1[0], q1[1]], fill=245)
    paint_path(dg, [to_m(150, 28), to_m(86, 28), to_m(48, 28), to_m(14, 34), to_m(-24, 36)], 36, 235)
    paint_path(dg, [to_m(14, 16), to_m(16, -6), to_m(22, -30)], 26, 225)
    # Deep alpine highland moss outside the quarry pit
    db.rectangle([0, 0, ms, ms], fill=185)
    db.ellipse([q0[0], q0[1], q1[0], q1[1]], fill=0)
    # Wet silt rim ONLY around sump pool (-44, -12)
    da.ellipse([to_m(-56, -22)[0], to_m(-56, -22)[1], to_m(-32, -2)[0], to_m(-32, -2)[1]], fill=200)

    r_cobble = r_cobble.filter(ImageFilter.GaussianBlur(7))
    g_dust = g_dust.filter(ImageFilter.GaussianBlur(8))
    b_moss = b_moss.filter(ImageFilter.GaussianBlur(10))
    a_wet = a_wet.filter(ImageFilter.GaussianBlur(6))
    Image.merge("RGBA", (r_cobble, g_dust, b_moss, a_wet)).save(os.path.join(TEX_DIR, "quarry_terrain_mask.png"))


def build_city_mask_rgba():
    ms = 1024
    r_flag = Image.new("L", (ms, ms), 0)
    g_dirt = Image.new("L", (ms, ms), 0)
    b_moss = Image.new("L", (ms, ms), 0)
    a_wet = Image.new("L", (ms, ms), 0)
    dr, dg, db, da = ImageDraw.Draw(r_flag), ImageDraw.Draw(g_dirt), ImageDraw.Draw(b_moss), ImageDraw.Draw(a_wet)
    to_m = lambda x, z: world_to_mask(x, z)

    # Walled Cathedral City interior crisp flagstones
    c0, c1 = to_m(-58, -56), to_m(90, 52)
    dr.rounded_rectangle([c0[0], c0[1], c1[0], c1[1]], radius=36, fill=250)
    # Pilgrim Coach Highway approaching West Gate
    paint_path(dg, [to_m(-155, 18), to_m(-96, 18), to_m(-60, 18)], 38, 240)
    paint_path(dg, [to_m(-86, 18), to_m(-86, 6)], 28, 220)
    # Western foothills moss
    db.rectangle([0, 0, to_m(-60, 0)[0], ms], fill=195)
    # Wet coastal rocks ONLY at southern watergate edge
    da.rectangle([to_m(10, 44)[0], to_m(10, 44)[1], to_m(42, 54)[0], to_m(42, 54)[1]], fill=165)

    r_flag = r_flag.filter(ImageFilter.GaussianBlur(5))
    g_dirt = g_dirt.filter(ImageFilter.GaussianBlur(7))
    b_moss = b_moss.filter(ImageFilter.GaussianBlur(10))
    a_wet = a_wet.filter(ImageFilter.GaussianBlur(6))
    Image.merge("RGBA", (r_flag, g_dirt, b_moss, a_wet)).save(os.path.join(TEX_DIR, "city_terrain_mask.png"))


def main():
    gen_grass_natural()
    gen_dirt_path()
    gen_sand_coastal()
    gen_limestone_dust()

    cobble_pal = np.array([
        [44, 40, 36], [76, 72, 66], [96, 90, 82], [116, 108, 96], [134, 124, 108], [62, 76, 46]
    ], dtype=np.float32)
    gen_cobble_voronoi("cobble_organic", 505, cobble_pal, num_stones=42, mossy=True)
    gen_cobble_voronoi("cobblestone", 505, cobble_pal, num_stones=42, mossy=True)

    brick_pal = np.array([
        [44, 42, 38], [84, 80, 74], [104, 98, 90], [122, 114, 104], [138, 128, 114], [62, 78, 46]
    ], dtype=np.float32)
    gen_brick_and_flagstone("stone_brick", 808, brick_pal, rows=6, cols=4, moss_chance=0.22)

    flag_pal = np.array([
        [46, 44, 42], [78, 76, 72], [96, 92, 86], [114, 108, 100], [130, 124, 112], [64, 70, 58]
    ], dtype=np.float32)
    gen_brick_and_flagstone("city_flagstone", 909, flag_pal, rows=5, cols=3, moss_chance=0.06)

    gen_wood_planks()
    gen_rock_natural()

    build_port_mask_rgba()
    build_quarry_mask_rgba()
    build_city_mask_rgba()
    print("UPGRADED ALL 16-BIT HD-2D TEXTURES, PAIRED 3D NORMAL MAPS & TRUE RGBA TERRAIN SPLATMAPS!")


if __name__ == "__main__":
    main()
