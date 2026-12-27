#!/usr/bin/env python3
"""
Silky-Smooth Painterly Octopath HD-2D 512x512 Texture + Soft Normal Map Suite.
Eliminates harsh 64x64 Bayer checkerboard noise & blocky normal stair-stepping!
Generates seamless 512x512 smooth painterly stylized textures (grass, moss, dirt,
coastal sand, limestone dust, rounded cobblestones, ashlar stone brick, cathedral
flagstone, oak wood planks, cliff rock) + softly filtered 512x512 tangent-space
normal maps, preserves all 4-channel RGBA terrain splatmaps, and enables GPU
mipmaps (`mipmaps/generate=true`) on all 3D world material .import files.
"""
import os
import glob
import math
import numpy as np
from PIL import Image, ImageFilter

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(TEX_DIR, exist_ok=True)


def _periodic_value_noise(n: int, freq: int, rng: np.random.Generator) -> np.ndarray:
    """True 2D periodic tileable value noise with quintic C2 interpolation — ZERO diagonal stripes!"""
    grid = rng.uniform(0.0, 1.0, (freq, freq)).astype(np.float32)
    coords = np.linspace(0.0, float(freq), n, endpoint=False, dtype=np.float32)
    ix = np.floor(coords).astype(np.int32)
    fx = coords - ix
    ux = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
    ix0 = ix % freq
    ix1 = (ix0 + 1) % freq

    c00 = grid[np.ix_(ix0, ix0)]
    c10 = grid[np.ix_(ix0, ix1)]
    c01 = grid[np.ix_(ix1, ix0)]
    c11 = grid[np.ix_(ix1, ix1)]

    top = c00 * (1.0 - ux[None, :]) + c10 * ux[None, :]
    bot = c01 * (1.0 - ux[None, :]) + c11 * ux[None, :]
    return top * (1.0 - ux[:, None]) + bot * ux[:, None]


def fbm_seamless(n: int, seed: int, freqs=(4, 8, 16, 32)) -> np.ndarray:
    """True multi-octave isotropic periodic FBM noise (100% tileable, zero plaid/directional banding!)."""
    rng = np.random.default_rng(seed)
    acc = np.zeros((n, n), dtype=np.float32)
    amp = 1.0
    total_amp = 0.0
    for f in freqs:
        acc += amp * _periodic_value_noise(n, max(2, int(f)), rng)
        total_amp += amp
        amp *= 0.50
    acc /= max(1e-5, total_amp)
    lo, hi = np.percentile(acc, 2), np.percentile(acc, 98)
    return np.clip((acc - lo) / max(1e-5, hi - lo), 0.0, 1.0)


def seamless_blur(arr: np.ndarray, radius: float) -> np.ndarray:
    """Wrap-padded Gaussian blur so blurred textures remain 100% seamless at tile edges."""
    if radius <= 0.0:
        return arr
    pad = int(math.ceil(radius * 3))
    if arr.ndim == 2:
        padded = np.pad(arr, ((pad, pad), (pad, pad)), mode="wrap")
        im = Image.fromarray(np.clip(padded * 255.0, 0, 255).astype(np.uint8), mode="L")
        im = im.filter(ImageFilter.GaussianBlur(radius))
        out = np.array(im, dtype=np.float32) / 255.0
        return out[pad:-pad, pad:-pad]
    padded = np.pad(arr, ((pad, pad), (pad, pad), (0, 0)), mode="wrap")
    im = Image.fromarray(np.clip(padded, 0, 255).astype(np.uint8), mode="RGB")
    im = im.filter(ImageFilter.GaussianBlur(radius))
    out = np.array(im, dtype=np.float32)
    return out[pad:-pad, pad:-pad, :]


def save_smooth_pbr(name: str, rgb: np.ndarray, hmap: np.ndarray, normal_strength: float = 1.25, blur_h: float = 1.8):
    # Subtle soft painterly polish on albedo (zero noisy pixel chatter!)
    smooth_rgb = seamless_blur(np.clip(rgb, 0, 255), 0.7)
    Image.fromarray(np.clip(smooth_rgb, 0, 255).astype(np.uint8), mode="RGB").save(
        os.path.join(TEX_DIR, f"{name}.png")
    )

    # Smooth height map -> silky beveled tangent-space normal map (zero stair-stepping!)
    hf = hmap.astype(np.float32)
    hf = (hf - hf.min()) / max(1e-5, hf.max() - hf.min())
    hf = seamless_blur(hf, blur_h)
    dx = (np.roll(hf, -1, axis=1) - np.roll(hf, 1, axis=1)) * normal_strength * 4.0
    dy = (np.roll(hf, -1, axis=0) - np.roll(hf, 1, axis=0)) * normal_strength * 4.0
    nx = -dx
    ny = -dy
    nz = np.ones_like(hf)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrgb = np.stack([
        np.clip((nx * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((ny * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((nz * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
    ], axis=-1).astype(np.uint8)
    Image.fromarray(nrgb, mode="RGB").save(os.path.join(TEX_DIR, f"{name}_normal.png"))
    print(f"Built smooth 512x512 HD-2D material: {name}.png + {name}_normal.png")


def gen_grass_suite():
    n = 512
    # Organic multi-scale highland meadow: warm olive-sage, clover pockets & soft sunlit earth dapples!
    f_macro = fbm_seamless(n, 101, (3, 6, 12, 24))
    f_med = fbm_seamless(n, 102, (8, 16, 32, 64))
    f_warm = fbm_seamless(n, 103, (4, 9, 18))
    mix_v = f_macro * 0.52 + f_med * 0.48

    rgb = np.zeros((n, n, 3), dtype=np.float32)
    warm_w = np.clip((f_warm - 0.52) * 2.2, 0.0, 1.0)
    rgb[..., 0] = (64.0 + mix_v * 34.0) * (1.0 - warm_w * 0.35) + (112.0 + mix_v * 26.0) * (warm_w * 0.35)
    rgb[..., 1] = (86.0 + mix_v * 38.0) * (1.0 - warm_w * 0.25) + (108.0 + mix_v * 24.0) * (warm_w * 0.25)
    rgb[..., 2] = (46.0 + mix_v * 18.0) * (1.0 - warm_w * 0.35) + (56.0 + mix_v * 14.0) * (warm_w * 0.35)

    # Organic painterly multi-directional grass tufts, clover & subtle wildflower specks!
    rng = np.random.default_rng(109)
    hmap = mix_v * 0.50 + 0.30
    for _ in range(3000):
        px, py = int(rng.integers(0, n)), int(rng.integers(0, n))
        ln = int(rng.integers(4, 10))
        ang = float(rng.uniform(-0.85, 0.85))
        shade = float(rng.uniform(0.84, 1.18))
        is_warm = rng.random() < 0.24
        col = np.array(
            [118.0 * shade, 114.0 * shade, 60.0 * shade] if is_warm else [76.0 * shade, 108.0 * shade, 52.0 * shade],
            dtype=np.float32,
        )
        for k in range(ln):
            t = k / float(ln)
            xx = int(round(px + math.sin(ang) * k * 0.7)) % n
            yy = int(round(py - math.cos(ang) * k)) % n
            blend = 0.42 * (1.0 - t * 0.45)
            rgb[yy, xx] = rgb[yy, xx] * (1.0 - blend) + col * blend
            hmap[yy, xx] = min(1.0, hmap[yy, xx] + 0.12 * (1.0 - t * 0.5))

    # Tiny delicate cream/pale-gold clover & wildflower specks scattered organically
    for _ in range(110):
        fx, fy = int(rng.integers(0, n)), int(rng.integers(0, n))
        fcol = np.array([196.0, 188.0, 146.0] if rng.random() < 0.68 else [182.0, 152.0, 104.0], dtype=np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if abs(dx) + abs(dy) <= 1:
                    w = 0.45 if (dx == 0 and dy == 0) else 0.18
                    rgb[(fy + dy) % n, (fx + dx) % n] = rgb[(fy + dy) % n, (fx + dx) % n] * (1.0 - w) + fcol * w

    save_smooth_pbr("grass_natural", rgb, hmap, normal_strength=0.85, blur_h=2.0)

    rgb_tw = rgb.copy()
    rgb_tw[..., 0] *= 0.88
    rgb_tw[..., 1] *= 0.94
    rgb_tw[..., 2] *= 1.02
    save_smooth_pbr("grass_twilight", rgb_tw, hmap, normal_strength=0.85, blur_h=2.0)


def gen_earth_and_sand():
    n = 512
    # 1. Warm packed dirt path
    f1 = fbm_seamless(n, 202, (2, 4, 8, 16))
    f2 = fbm_seamless(n, 203, (5, 10, 20))
    m = f1 * 0.62 + f2 * 0.38
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 82 + m * 56
    rgb[..., 1] = 66 + m * 46
    rgb[..., 2] = 48 + m * 34
    hmap = m * 0.65 + 0.20
    # Smooth buried river pebbles
    rng = np.random.default_rng(202)
    yy_g, xx_g = np.mgrid[0:n, 0:n]
    for _ in range(140):
        cx, cy = int(rng.integers(0, n)), int(rng.integers(0, n))
        r = float(rng.uniform(3.0, 7.0))
        dx = np.minimum(np.abs(xx_g - cx), n - np.abs(xx_g - cx))
        dy = np.minimum(np.abs(yy_g - cy), n - np.abs(yy_g - cy))
        d = np.sqrt(dx * dx + dy * dy)
        w = np.clip(1.0 - d / r, 0.0, 1.0)
        tone = float(rng.uniform(0.86, 1.18))
        rgb[..., 0] = rgb[..., 0] * (1.0 - w * 0.5) + (128 * tone) * (w * 0.5)
        rgb[..., 1] = rgb[..., 1] * (1.0 - w * 0.5) + (110 * tone) * (w * 0.5)
        rgb[..., 2] = rgb[..., 2] * (1.0 - w * 0.5) + (88 * tone) * (w * 0.5)
        hmap = np.maximum(hmap, 0.45 + w * 0.42)
    save_smooth_pbr("dirt_path", rgb, hmap, normal_strength=1.05, blur_h=2.4)

    # 2. Smooth warm coastal sand / shingle
    fs = fbm_seamless(n, 303, (2, 4, 8, 16))
    fs2 = fbm_seamless(n, 304, (4, 8, 16))
    ms = fs * 0.65 + fs2 * 0.35
    rgb_s = np.zeros((n, n, 3), dtype=np.float32)
    rgb_s[..., 0] = 104 + ms * 48
    rgb_s[..., 1] = 92 + ms * 44
    rgb_s[..., 2] = 72 + ms * 34
    save_smooth_pbr("sand_coastal", rgb_s, ms, normal_strength=0.90, blur_h=2.8)

    # 3. Smooth highland white-stone quarry dust & soft crushed limestone
    fq = fbm_seamless(n, 404, (2, 4, 8, 16))
    fq2 = fbm_seamless(n, 405, (6, 12, 24))
    mq = fq * 0.60 + fq2 * 0.40
    rgb_q = np.zeros((n, n, 3), dtype=np.float32)
    rgb_q[..., 0] = 92 + mq * 56
    rgb_q[..., 1] = 90 + mq * 54
    rgb_q[..., 2] = 84 + mq * 50
    save_smooth_pbr("limestone_dust", rgb_q, mq, normal_strength=1.10, blur_h=2.5)


def gen_smooth_cobble(name: str, seed: int, num_stones: int = 56, mossy: bool = True):
    """Silky, painterly rounded cobblestones with smooth mortar transitions (no noisy jitter!)."""
    n = 512
    rng = np.random.default_rng(seed)
    pts = rng.uniform(0, n, (num_stones, 2))
    # Lloyd-relax slightly for pleasant, natural rounded paving distribution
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
    # Smooth domed height profile per stone!
    stone_mask = np.clip((edge - 3.5) / 8.5, 0.0, 1.0)
    stone_dome = np.sqrt(stone_mask)
    noise = fbm_seamless(n, seed + 17, (3, 6, 12, 24))

    # Subtle per-stone natural warm slate variation
    tone_r = rng.uniform(86, 126, size=num_stones)
    tone_g = tone_r * rng.uniform(0.92, 0.98, size=num_stones)
    tone_b = tone_r * rng.uniform(0.84, 0.92, size=num_stones)

    sr = tone_r[owner] + (noise - 0.5) * 20.0
    sg = tone_g[owner] + (noise - 0.5) * 18.0
    sb = tone_b[owner] + (noise - 0.5) * 16.0

    # Mortar color (warm dark earth + soft moss pockets)
    moss_w = np.clip((noise - 0.52) * 3.0, 0.0, 1.0) if mossy else np.zeros((n, n), dtype=np.float32)
    mr = 48.0 * (1.0 - moss_w) + 56.0 * moss_w
    mg = 44.0 * (1.0 - moss_w) + 76.0 * moss_w
    mb = 38.0 * (1.0 - moss_w) + 42.0 * moss_w

    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = mr * (1.0 - stone_mask) + sr * stone_mask
    rgb[..., 1] = mg * (1.0 - stone_mask) + sg * stone_mask
    rgb[..., 2] = mb * (1.0 - stone_mask) + sb * stone_mask

    hmap = 0.10 + stone_dome * 0.78 + (noise - 0.5) * 0.08
    save_smooth_pbr(name, rgb, hmap, normal_strength=1.35, blur_h=2.2)


def gen_smooth_masonry(name: str, seed: int, rows: int, cols: int, base_rgb: tuple, moss_amount: float = 0.15):
    """Smooth painterly medieval stone brick & cathedral flagstone with soft chamfered mortar."""
    n = 512
    rng = np.random.default_rng(seed)
    noise = fbm_seamless(n, seed + 21, (2, 4, 8, 16))
    rh = n / float(rows)
    cw = n / float(cols)

    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    row_idx = np.floor(yy / rh).astype(np.int32)
    x_shift = np.where((row_idx % 2) == 1, xx + cw * 0.5, xx) % n
    col_idx = np.floor(x_shift / cw).astype(np.int32)

    dy = (yy % rh)
    dx = (x_shift % cw)
    dist_y = np.minimum(dy, rh - dy)
    dist_x = np.minimum(dx, cw - dx)
    edge = np.minimum(dist_x, dist_y)
    # Soft chamfered bevel into mortar seam
    stone_mask = np.clip((edge - 2.5) / 6.5, 0.0, 1.0)
    bevel = np.sqrt(stone_mask)

    block_id = (row_idx * (cols + 2) + col_idx) % 256
    block_var = rng.uniform(0.86, 1.14, size=256)[block_id]

    sr = base_rgb[0] * block_var + (noise - 0.5) * 18.0
    sg = base_rgb[1] * block_var + (noise - 0.5) * 16.0
    sb = base_rgb[2] * block_var + (noise - 0.5) * 14.0

    moss_w = np.clip((noise - (1.0 - moss_amount * 2.2)) * 3.5, 0.0, 1.0) if moss_amount > 0 else np.zeros((n, n))
    mr = 46.0 * (1.0 - moss_w) + 54.0 * moss_w
    mg = 44.0 * (1.0 - moss_w) + 74.0 * moss_w
    mb = 40.0 * (1.0 - moss_w) + 42.0 * moss_w

    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = mr * (1.0 - stone_mask) + sr * stone_mask
    rgb[..., 1] = mg * (1.0 - stone_mask) + sg * stone_mask
    rgb[..., 2] = mb * (1.0 - stone_mask) + sb * stone_mask

    hmap = 0.12 + bevel * 0.76 + (noise - 0.5) * 0.06
    save_smooth_pbr(name, rgb, hmap, normal_strength=1.30, blur_h=2.0)


def gen_smooth_wood_planks():
    n = 512
    rng = np.random.default_rng(606)
    noise = fbm_seamless(n, 606, (2, 4, 8, 16))
    planks = 8
    ph = n / float(planks)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    p_idx = np.floor(yy / ph).astype(np.int32)
    dy = yy % ph
    dist_y = np.minimum(dy, ph - dy)

    seam_xs = rng.uniform(80, n - 80, size=planks)[p_idx]
    dist_x = np.abs(xx - seam_xs)
    dist_x = np.minimum(dist_x, n - dist_x)
    edge = np.minimum(dist_y, dist_x)
    plank_mask = np.clip((edge - 2.0) / 5.0, 0.0, 1.0)

    # Smooth organic wood grain waves running horizontally along each plank
    grain = np.sin(yy * 0.34 + np.sin(xx * 0.025 + p_idx * 1.7) * 2.2 + noise * 4.5) * 0.5 + 0.5
    p_tone = rng.uniform(0.84, 1.16, size=planks)[p_idx]

    sr = (92.0 + grain * 26.0) * p_tone + (noise - 0.5) * 12.0
    sg = (66.0 + grain * 20.0) * p_tone + (noise - 0.5) * 10.0
    sb = (44.0 + grain * 14.0) * p_tone + (noise - 0.5) * 8.0

    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 38.0 * (1.0 - plank_mask) + sr * plank_mask
    rgb[..., 1] = 26.0 * (1.0 - plank_mask) + sg * plank_mask
    rgb[..., 2] = 18.0 * (1.0 - plank_mask) + sb * plank_mask
    hmap = 0.14 + np.sqrt(plank_mask) * 0.74 + grain * 0.08
    save_smooth_pbr("wood_planks", rgb, hmap, normal_strength=1.20, blur_h=2.0)


def gen_smooth_rock():
    n = 512
    f1 = fbm_seamless(n, 707, (2, 4, 8, 16))
    f2 = fbm_seamless(n, 708, (3, 6, 12))
    ridge = 1.0 - np.abs(f1 * 2.0 - 1.0)
    hmap = np.clip(ridge * 0.60 + f2 * 0.40, 0.0, 1.0)
    rgb = np.zeros((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 60 + hmap * 62
    rgb[..., 1] = 58 + hmap * 60
    rgb[..., 2] = 54 + hmap * 54
    moss = np.clip((0.38 - hmap) * 3.0, 0.0, 1.0) * np.clip((f2 - 0.45) * 2.5, 0.0, 1.0)
    rgb[..., 0] = rgb[..., 0] * (1.0 - moss * 0.6) + 58 * (moss * 0.6)
    rgb[..., 1] = rgb[..., 1] * (1.0 - moss * 0.6) + 78 * (moss * 0.6)
    rgb[..., 2] = rgb[..., 2] * (1.0 - moss * 0.6) + 46 * (moss * 0.6)
    save_smooth_pbr("rock_natural", rgb, hmap, normal_strength=1.45, blur_h=2.6)


def enable_mipmaps_on_3d_textures():
    """Enables GPU mipmap generation on all 3D tiled material textures so oblique 3D surfaces
    render silky-smooth with zero perspective pixel shimmering!"""
    skip_tokens = ("_mask.png", "grass_tuft.png")
    updated = 0
    for imp in glob.glob(os.path.join(TEX_DIR, "*.png.import")):
        if any(tok in imp for tok in skip_tokens):
            continue
        with open(imp, "r", encoding="utf-8") as f:
            txt = f.read()
        if "mipmaps/generate=false" in txt:
            txt = txt.replace("mipmaps/generate=false", "mipmaps/generate=true")
            with open(imp, "w", encoding="utf-8") as f:
                f.write(txt)
            updated += 1
    print(f"Enabled mipmaps/generate=true on {updated} 3D material .import files!")


def main():
    gen_grass_suite()
    gen_earth_and_sand()
    gen_smooth_cobble("cobble_organic", 505, num_stones=56, mossy=True)
    gen_smooth_cobble("cobblestone", 505, num_stones=56, mossy=True)
    gen_smooth_masonry("stone_brick", 808, rows=6, cols=4, base_rgb=(110, 104, 94), moss_amount=0.18)
    gen_smooth_masonry("city_flagstone", 909, rows=5, cols=3, base_rgb=(104, 100, 94), moss_amount=0.06)
    gen_smooth_masonry("sanctum_floor", 910, rows=4, cols=4, base_rgb=(84, 86, 94), moss_amount=0.05)
    gen_smooth_wood_planks()
    gen_smooth_rock()
    enable_mipmaps_on_3d_textures()
    print("SMOOTH 512x512 HD-2D MATERIAL SUITE COMPLETE!")


if __name__ == "__main__":
    main()
