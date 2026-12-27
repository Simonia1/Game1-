#!/usr/bin/env python3
"""
Generates 10 rich, smooth 512x512 painterly HD-2D architectural materials (+ paired soft
tangent-space normal maps) so EVERY building type & market stall across ALDERVALE has its
own distinct material identity — completely eliminating cookie-cutter matchbox houses!
"""
import os
import math
import glob
import numpy as np
from PIL import Image, ImageFilter

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(TEX_DIR, exist_ok=True)


def fbm(n: int, seed: int, freqs=(2, 4, 8, 16)) -> np.ndarray:
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n] / float(n)
    acc = np.zeros((n, n), dtype=np.float32)
    amp = 0.5
    for f in freqs:
        p1, p2, p3 = rng.uniform(0, math.tau, 3)
        acc += amp * (
            np.sin(x * math.tau * f + p1) * np.cos(y * math.tau * f + p2)
            + 0.5 * np.sin((x + y) * math.tau * f + p3)
        )
        amp *= 0.52
    return (acc - acc.min()) / max(1e-5, acc.max() - acc.min())


def seamless_blur(arr: np.ndarray, radius: float) -> np.ndarray:
    if radius <= 0.0:
        return arr
    pad = int(math.ceil(radius * 3))
    if arr.ndim == 2:
        p = np.pad(arr, ((pad, pad), (pad, pad)), mode="wrap")
        im = Image.fromarray(np.clip(p * 255.0, 0, 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(radius))
        return (np.array(im, dtype=np.float32) / 255.0)[pad:-pad, pad:-pad]
    p = np.pad(arr, ((pad, pad), (pad, pad), (0, 0)), mode="wrap")
    im = Image.fromarray(np.clip(p, 0, 255).astype(np.uint8), mode="RGB").filter(ImageFilter.GaussianBlur(radius))
    return np.array(im, dtype=np.float32)[pad:-pad, pad:-pad, :]


def save_arch_mat(name: str, rgb: np.ndarray, hmap: np.ndarray, normal_strength: float = 1.25, blur_h: float = 1.8):
    smooth = seamless_blur(np.clip(rgb, 0, 255), 0.65)
    Image.fromarray(np.clip(smooth, 0, 255).astype(np.uint8), mode="RGB").save(os.path.join(TEX_DIR, f"{name}.png"))

    hf = (hmap - hmap.min()) / max(1e-5, hmap.max() - hmap.min())
    hf = seamless_blur(hf, blur_h)
    dx = (np.roll(hf, -1, axis=1) - np.roll(hf, 1, axis=1)) * normal_strength * 4.0
    dy = (np.roll(hf, -1, axis=0) - np.roll(hf, 1, axis=0)) * normal_strength * 4.0
    nx, ny, nz = -dx, -dy, np.ones_like(hf)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrgb = np.stack([
        np.clip((nx * inv * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((ny * inv * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((nz * inv * 0.5 + 0.5) * 255.0, 0, 255),
    ], axis=-1).astype(np.uint8)
    Image.fromarray(nrgb, mode="RGB").save(os.path.join(TEX_DIR, f"{name}_normal.png"))
    print(f"Built architectural material: {name}.png")


def gen_wall_ochre_plaster():
    """Warm Tuscan/autumn ochre stucco plaster with subtle dark-oak beam framing & age patina."""
    n = 512
    f1 = fbm(n, 1101, (2, 4, 8, 16))
    f2 = fbm(n, 1102, (5, 10, 20))
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 178 + f1 * 38 + (f2 - 0.5) * 16
    rgb[..., 1] = 144 + f1 * 32 + (f2 - 0.5) * 14
    rgb[..., 2] = 96 + f1 * 24 + (f2 - 0.5) * 12
    # Subtle warm weathered plaster patches
    hmap = 0.60 + f1 * 0.20 + f2 * 0.12
    save_arch_mat("wall_ochre_plaster", rgb, hmap, 0.95, 2.5)


def gen_wall_timber_dark():
    """Weathered vertical medieval dark-oak board-and-batten timber siding (for mills, cabins, sheds)."""
    n = 512
    rng = np.random.default_rng(1201)
    noise = fbm(n, 1201, (2, 4, 8, 16))
    boards = 10
    bw = n / float(boards)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    b_idx = np.floor(xx / bw).astype(np.int32)
    dx = xx % bw
    dist_x = np.minimum(dx, bw - dx)
    mask = np.clip((dist_x - 2.0) / 4.5, 0.0, 1.0)
    grain = np.sin(xx * 0.36 + np.sin(yy * 0.03 + b_idx * 1.9) * 2.4 + noise * 4.5) * 0.5 + 0.5
    tone = rng.uniform(0.82, 1.18, size=boards)[b_idx]
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 32 * (1 - mask) + ((74 + grain * 22) * tone) * mask
    rgb[..., 1] = 24 * (1 - mask) + ((52 + grain * 16) * tone) * mask
    rgb[..., 2] = 18 * (1 - mask) + ((36 + grain * 12) * tone) * mask
    hmap = 0.15 + np.sqrt(mask) * 0.72 + grain * 0.09
    save_arch_mat("wall_timber_dark", rgb, hmap, 1.35, 1.9)


def gen_wall_red_brick():
    """Warm weathered kiln-fired medieval red-terracotta brick masonry (for Port shops & City guildhouses)."""
    n = 512
    rng = np.random.default_rng(1301)
    noise = fbm(n, 1301, (2, 4, 8, 16))
    rows, cols = 12, 6
    rh, cw = n / float(rows), n / float(cols)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r_idx = np.floor(yy / rh).astype(np.int32)
    x_sh = np.where((r_idx % 2) == 1, xx + cw * 0.5, xx) % n
    c_idx = np.floor(x_sh / cw).astype(np.int32)
    dist_y = np.minimum(yy % rh, rh - (yy % rh))
    dist_x = np.minimum(x_sh % cw, cw - (x_sh % cw))
    edge = np.minimum(dist_x, dist_y)
    mask = np.clip((edge - 2.2) / 4.2, 0.0, 1.0)
    bid = (r_idx * 17 + c_idx) % 256
    vr = rng.uniform(0.82, 1.18, size=256)[bid]
    vg = rng.uniform(0.84, 1.12, size=256)[bid]
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 136 * (1 - mask) + (146 * vr + (noise - 0.5) * 24) * mask
    rgb[..., 1] = 126 * (1 - mask) + (74 * vg + (noise - 0.5) * 18) * mask
    rgb[..., 2] = 112 * (1 - mask) + (56 * vg + (noise - 0.5) * 14) * mask
    hmap = 0.16 + np.sqrt(mask) * 0.74 + (noise - 0.5) * 0.08
    save_arch_mat("wall_red_brick", rgb, hmap, 1.35, 1.8)


def gen_wall_limestone_ashlar():
    """Dressed pale cream-ivory limestone masonry (for Priory Cloister, Orphanage, City Noble Houses)."""
    n = 512
    rng = np.random.default_rng(1401)
    noise = fbm(n, 1401, (2, 4, 8, 16))
    rows, cols = 8, 4
    rh, cw = n / float(rows), n / float(cols)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r_idx = np.floor(yy / rh).astype(np.int32)
    x_sh = np.where((r_idx % 2) == 1, xx + cw * 0.5, xx) % n
    c_idx = np.floor(x_sh / cw).astype(np.int32)
    dist_y = np.minimum(yy % rh, rh - (yy % rh))
    dist_x = np.minimum(x_sh % cw, cw - (x_sh % cw))
    mask = np.clip((np.minimum(dist_x, dist_y) - 2.0) / 5.0, 0.0, 1.0)
    bid = (r_idx * 13 + c_idx) % 128
    v = rng.uniform(0.90, 1.10, size=128)[bid]
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 96 * (1 - mask) + (174 * v + (noise - 0.5) * 18) * mask
    rgb[..., 1] = 92 * (1 - mask) + (166 * v + (noise - 0.5) * 16) * mask
    rgb[..., 2] = 84 * (1 - mask) + (148 * v + (noise - 0.5) * 14) * mask
    hmap = 0.18 + np.sqrt(mask) * 0.72 + (noise - 0.5) * 0.07
    save_arch_mat("wall_limestone_ashlar", rgb, hmap, 1.20, 2.0)


def gen_roof_thatch():
    """Golden-brown bundled medieval straw thatch roof with layered eaves."""
    n = 512
    f1 = fbm(n, 1501, (2, 4, 8, 16))
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    strands = np.sin(xx * 0.95 + np.sin(yy * 0.04) * 3.0 + f1 * 6.0) * 0.5 + 0.5
    layers = np.sin(yy * 0.14 + f1 * 2.0) * 0.5 + 0.5
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 128 + strands * 34 + layers * 22 + (f1 - 0.5) * 20
    rgb[..., 1] = 102 + strands * 28 + layers * 18 + (f1 - 0.5) * 16
    rgb[..., 2] = 54 + strands * 18 + layers * 12 + (f1 - 0.5) * 12
    hmap = 0.25 + strands * 0.40 + layers * 0.30
    save_arch_mat("roof_thatch", rgb, hmap, 1.35, 1.9)


def gen_roof_copper_green():
    """Aged oxidized verdigris standing-seam copper roof (for Cathedral City & Lampmaker's Turret)."""
    n = 512
    f1 = fbm(n, 1601, (2, 4, 8, 16))
    f2 = fbm(n, 1602, (6, 12, 24))
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    seams = 10
    sw = n / float(seams)
    dx = np.minimum(xx % sw, sw - (xx % sw))
    rib = np.clip(1.0 - dx / 4.5, 0.0, 1.0)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 56 + f1 * 30 + (f2 - 0.5) * 14 - rib * 12
    rgb[..., 1] = 112 + f1 * 44 + (f2 - 0.5) * 18 + rib * 10
    rgb[..., 2] = 98 + f1 * 38 + (f2 - 0.5) * 16 + rib * 8
    hmap = 0.45 + rib * 0.45 + (f1 - 0.5) * 0.10
    save_arch_mat("roof_copper_green", rgb, hmap, 1.25, 1.8)


def gen_roof_cedar_shingle():
    """Warm weathered hand-split reddish-brown cedar wood roof shingles (for Mills, Cabins, Docks)."""
    n = 512
    rng = np.random.default_rng(1701)
    noise = fbm(n, 1701, (2, 4, 8, 16))
    rows, cols = 10, 8
    rh, cw = n / float(rows), n / float(cols)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    r_idx = np.floor(yy / rh).astype(np.int32)
    x_sh = np.where((r_idx % 2) == 1, xx + cw * 0.5, xx) % n
    c_idx = np.floor(x_sh / cw).astype(np.int32)
    dy = (yy % rh) / rh
    dist_x = np.minimum(x_sh % cw, cw - (x_sh % cw))
    mask = np.clip((dist_x - 1.8) / 3.5, 0.0, 1.0) * np.clip((dy - 0.06) / 0.12, 0.0, 1.0)
    bid = (r_idx * 19 + c_idx) % 256
    v = rng.uniform(0.80, 1.18, size=256)[bid]
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 36 * (1 - mask) + ((104 + dy * 22) * v + (noise - 0.5) * 16) * mask
    rgb[..., 1] = 26 * (1 - mask) + ((66 + dy * 16) * v + (noise - 0.5) * 12) * mask
    rgb[..., 2] = 20 * (1 - mask) + ((46 + dy * 12) * v + (noise - 0.5) * 10) * mask
    hmap = 0.15 + dy * 0.72 * mask
    save_arch_mat("roof_cedar_shingle", rgb, hmap, 1.35, 1.8)


def gen_awning_variants():
    """3 distinct rich fabric canopies for Port Fish Stalls, Herbalist Stalls, and City Relic Stalls!"""
    n = 512
    f = fbm(n, 1801, (3, 6, 12))
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    stripe = ((np.floor(xx / 42.666) % 2) == 0).astype(np.float32)
    weave = np.sin(xx * 0.8) * np.sin(yy * 0.8) * 5.0
    folds = np.sin(xx * 0.145) * 0.5 + 0.5

    specs = [
        ("awning_blue_gold", (36, 68, 114), (218, 206, 178)),      # Harbor Fish & Sea-Salt Stall
        ("awning_green_linen", (48, 92, 62), (214, 204, 176)),     # Apothecary & Herb Spice Stall
        ("awning_burgundy_velvet", (118, 34, 46), (216, 182, 108)), # City Silk, Books & Relic Stall
    ]
    for name, c1, c2 in specs:
        rgb = np.zeros((n, n, 3), dtype=np.float32)
        for ch in range(3):
            base = c1[ch] * stripe + c2[ch] * (1.0 - stripe)
            rgb[..., ch] = base + (f - 0.5) * 16.0 + weave + (folds - 0.5) * 14.0
        hmap = 0.45 + folds * 0.45
        save_arch_mat(name, rgb, hmap, 0.90, 2.2)


def main():
    gen_wall_ochre_plaster()
    gen_wall_timber_dark()
    gen_wall_red_brick()
    gen_wall_limestone_ashlar()
    gen_roof_thatch()
    gen_roof_copper_green()
    gen_roof_cedar_shingle()
    gen_awning_variants()
    print("ALL 10 BESPOKE ARCHITECTURAL TEXTURE SETS GENERATED!")


if __name__ == "__main__":
    main()
