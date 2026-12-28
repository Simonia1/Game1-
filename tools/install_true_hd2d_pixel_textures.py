#!/usr/bin/env python3
"""
Installs 16 hand-pixeled 16-bit SNES / Octopath Traveler HD-2D seamless pixel-art textures
from the 4 curated Nano Banana 2x2 pixel-art atlases into assets/textures/, generates crisp
matching tangent-space normal maps, derives cohesive regional variants, and syncs ALL
extracted 3D model textures in assets/models/ so EVERY ground slab, house, cathedral,
cliff, bridge, and prop across all 6 zones locks into ONE unified 32px/m HD-2D pixel style!
"""
import os
import glob
import math
import shutil
import numpy as np
from PIL import Image, ImageFilter

ART_DIR = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
MOD_DIR = "/Users/li/Desktop/Game1-/assets/models"

ATLASES = {
    "ground": os.path.join(ART_DIR, "medieval_terrain_tiles_2x2_1798432662019.jpg"),
    "wall": os.path.join(ART_DIR, "medieval_wall_textures_2x2_pixel_art_1798432661824.jpg"),
    "roof": os.path.join(ART_DIR, "medieval_roof_timber_2x2_pixel_art_1798432661803.jpg"),
    "stone": os.path.join(ART_DIR, "hd2d_medieval_textures_atlas_2x2_v2_1798432680443.jpg"),
}


def slice_quadrant(img: Image.Image, row: int, col: int, target_px: int = 128) -> np.ndarray:
    """Slices quadrant with small border inset to avoid neighbor bleed, then locks cleanly to pixel grid."""
    w, h = img.size
    hw, hh = w // 2, h // 2
    inset = max(4, int(hw * 0.015))
    x0 = col * hw + inset
    y0 = row * hh + inset
    x1 = (col + 1) * hw - inset
    y1 = (row + 1) * hh - inset
    crop = img.crop((x0, y0, x1, y1)).convert("RGB")
    # Downsample cleanly to crisp 128x128 pixel art (matches ~32px/m over 4m tile!)
    small = crop.resize((target_px, target_px), Image.Resampling.BOX)
    # Crisp micro-sharpen to remove any JPEG ringing and snap pixel edges cleanly
    small = small.filter(ImageFilter.UnsharpMask(radius=0.8, percent=115, threshold=2))
    # Subtle 48-color median-cut palette quantization locks every tile to crisp 16-bit pixel art!
    quant = small.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    arr = np.array(quant, dtype=np.float32)
    return arr


def make_seamless(arr: np.ndarray, border: int = 10, heal_x: bool = True, heal_y: bool = True) -> np.ndarray:
    """Heals outer wrap edges smoothly across a narrow pixel band so tiling has zero hard seams."""
    h, w, _ = arr.shape
    out = arr.copy()
    rng = np.random.default_rng(42)

    if heal_x:
        # Roll horizontally by half so old seam sits in center x = w//2, blend narrow band
        shifted = np.roll(out, w // 2, axis=1)
        mid = w // 2
        for dx in range(-border, border + 1):
            t = 1.0 - abs(dx) / float(border + 1)
            # Pixel-stepped organic blend weight (keeps crisp pixels, avoids soft blur!)
            w_col = (t * t) * 0.5
            x = (mid + dx) % w
            mirror_x = (mid - dx) % w
            # Choose crisp pixel blend
            noise = rng.uniform(0.0, 1.0, (h, 1))
            use_m = (noise < w_col * 0.85).astype(np.float32)
            shifted[:, x, :] = shifted[:, x, :] * (1.0 - use_m) + shifted[:, mirror_x, :] * use_m
        out = np.roll(shifted, -(w // 2), axis=1)

    if heal_y:
        shifted = np.roll(out, h // 2, axis=0)
        mid = h // 2
        for dy in range(-border, border + 1):
            t = 1.0 - abs(dy) / float(border + 1)
            w_row = (t * t) * 0.5
            y = (mid + dy) % h
            mirror_y = (mid - dy) % h
            noise = rng.uniform(0.0, 1.0, (w, 1))
            use_m = (noise < w_row * 0.85).astype(np.float32)
            shifted[y, :, :] = shifted[y, :, :] * (1.0 - use_m) + shifted[mirror_y, :, :] * use_m
        out = np.roll(shifted, -(h // 2), axis=0)

    return out


def save_pixel_pbr(name: str, rgb: np.ndarray, normal_strength: float = 1.35):
    """Saves crisp 128x128 pixel-art albedo + pixel-consistent tangent-space normal map."""
    rgb_u8 = np.clip(rgb, 0, 255).astype(np.uint8)
    Image.fromarray(rgb_u8, mode="RGB").save(os.path.join(TEX_DIR, f"{name}.png"), optimize=True)

    # Luminance heightfield -> crisp pixel-art tangent-space normal map
    luma = (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255.0
    # Slight 1px wrap smoothing only for normal stability
    luma_s = (
        luma * 0.52
        + (np.roll(luma, 1, axis=0) + np.roll(luma, -1, axis=0) + np.roll(luma, 1, axis=1) + np.roll(luma, -1, axis=1))
        * 0.12
    )
    dx = (np.roll(luma_s, -1, axis=1) - np.roll(luma_s, 1, axis=1)) * normal_strength * 3.2
    dy = (np.roll(luma_s, -1, axis=0) - np.roll(luma_s, 1, axis=0)) * normal_strength * 3.2
    nx = -dx
    ny = -dy
    nz = np.ones_like(luma_s)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrgb = np.stack(
        [
            np.clip((nx * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
            np.clip((ny * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
            np.clip((nz * inv_len * 0.5 + 0.5) * 255.0, 0, 255),
        ],
        axis=-1,
    ).astype(np.uint8)
    Image.fromarray(nrgb, mode="RGB").save(os.path.join(TEX_DIR, f"{name}_normal.png"), optimize=True)
    print(f"Installed 128x128 true HD-2D pixel PBR: {name}.png + {name}_normal.png")


def sync_extracted_model_textures():
    """Updates ALL extracted assets/models/<model>_<texname>.png copies to the new crisp pixel art!"""
    tex_files = {
        os.path.basename(p): p
        for p in glob.glob(os.path.join(TEX_DIR, "*.png"))
        if not p.endswith("_mask.png")
    }
    # Sort longest suffix first so *_normal.png matches before *.png
    sorted_names = sorted(tex_files.keys(), key=len, reverse=True)
    synced = 0
    for mp in glob.glob(os.path.join(MOD_DIR, "*.png")):
        base = os.path.basename(mp)
        for tn in sorted_names:
            if base.endswith("_" + tn) or base == tn:
                shutil.copy2(tex_files[tn], mp)
                synced += 1
                break
    print(f"Synced {synced} extracted 3D model textures in assets/models/ to crisp HD-2D pixel art!")


def main():
    im_ground = Image.open(ATLASES["ground"])
    im_wall = Image.open(ATLASES["wall"])
    im_roof = Image.open(ATLASES["roof"])
    im_stone = Image.open(ATLASES["stone"])

    # 1. Ground Suite (Grass, Dirt, Cobble, Sand, Limestone Dust, Twilight Grass)
    grass = make_seamless(slice_quadrant(im_ground, 0, 0, 128), border=8)
    save_pixel_pbr("grass_natural", grass, normal_strength=0.90)

    grass_tw = grass.copy()
    grass_tw[..., 0] *= 0.84
    grass_tw[..., 1] *= 0.92
    grass_tw[..., 2] *= 1.04
    save_pixel_pbr("grass_twilight", grass_tw, normal_strength=0.90)

    dirt = make_seamless(slice_quadrant(im_ground, 0, 1, 128), border=8)
    save_pixel_pbr("dirt_path", dirt, normal_strength=1.05)

    cobble = make_seamless(slice_quadrant(im_ground, 1, 0, 128), border=4)
    save_pixel_pbr("cobble_organic", cobble, normal_strength=1.45)
    save_pixel_pbr("cobblestone", cobble, normal_strength=1.45)

    sand = make_seamless(slice_quadrant(im_ground, 1, 1, 128), border=8)
    save_pixel_pbr("sand_coastal", sand, normal_strength=0.85)

    lime_dust = sand.copy()
    lime_dust[..., 0] *= 0.88
    lime_dust[..., 1] *= 0.90
    lime_dust[..., 2] *= 0.94
    save_pixel_pbr("limestone_dust", lime_dust, normal_strength=0.95)

    # 2. Architectural Wall Suite (Stone Brick, Half-Timber, Red Brick, Cathedral Limestone, Ochre Plaster)
    stone_brick = make_seamless(slice_quadrant(im_wall, 0, 0, 128), border=4)
    save_pixel_pbr("stone_brick", stone_brick, normal_strength=1.40)

    half_timber = slice_quadrant(im_wall, 0, 1, 128)  # keep timber beams geometrically straight!
    save_pixel_pbr("wall_half_timber", half_timber, normal_strength=1.35)

    red_brick = make_seamless(slice_quadrant(im_wall, 1, 0, 128), border=4)
    save_pixel_pbr("wall_red_brick", red_brick, normal_strength=1.35)

    limestone = make_seamless(slice_quadrant(im_wall, 1, 1, 128), border=4)
    save_pixel_pbr("wall_limestone_ashlar", limestone, normal_strength=1.30)

    # Warm medieval ochre stucco plaster derived cleanly from crisp sand pixel grain!
    ochre = sand.copy()
    ochre[..., 0] = np.clip(ochre[..., 0] * 0.96, 0, 255)
    ochre[..., 1] = np.clip(ochre[..., 1] * 0.86, 0, 255)
    ochre[..., 2] = np.clip(ochre[..., 2] * 0.68, 0, 255)
    save_pixel_pbr("wall_ochre_plaster", ochre, normal_strength=0.90)

    # 3. Roof & Timber Suite (Terracotta, Slate, Thatch, Oak Planks)
    terra = make_seamless(slice_quadrant(im_roof, 0, 0, 128), border=3, heal_x=True, heal_y=False)
    save_pixel_pbr("roof_terracotta", terra, normal_strength=1.45)

    slate = make_seamless(slice_quadrant(im_roof, 0, 1, 128), border=3, heal_x=True, heal_y=False)
    save_pixel_pbr("roof_slate", slate, normal_strength=1.35)

    thatch = make_seamless(slice_quadrant(im_roof, 1, 0, 128), border=4, heal_x=True, heal_y=False)
    save_pixel_pbr("roof_thatch", thatch, normal_strength=1.25)

    wood = make_seamless(slice_quadrant(im_roof, 1, 1, 128), border=4, heal_x=True, heal_y=False)
    save_pixel_pbr("wood_planks", wood, normal_strength=1.30)

    # 4. Cliff, Flagstone, Copper & Foliage Suite
    cliff = make_seamless(slice_quadrant(im_stone, 0, 0, 128), border=6)
    save_pixel_pbr("rock_natural", cliff, normal_strength=1.55)

    flagstone = make_seamless(slice_quadrant(im_stone, 0, 1, 128), border=4)
    save_pixel_pbr("city_flagstone", flagstone, normal_strength=1.30)

    sanctum = flagstone.copy()
    sanctum[..., 0] *= 0.72
    sanctum[..., 1] *= 0.76
    sanctum[..., 2] *= 0.88
    save_pixel_pbr("sanctum_floor", sanctum, normal_strength=1.35)

    copper = make_seamless(slice_quadrant(im_stone, 1, 0, 128), border=3, heal_x=True, heal_y=False)
    save_pixel_pbr("roof_copper_green", copper, normal_strength=1.20)

    canopy = make_seamless(slice_quadrant(im_stone, 1, 1, 128), border=8)
    save_pixel_pbr("foliage_canopy_emerald", canopy, normal_strength=1.0)

    # Sync ALL extracted model texture copies in assets/models/!
    sync_extracted_model_textures()
    print("TRUE HD-2D 16-BIT PIXEL TEXTURE SUITE INSTALLED!")


if __name__ == "__main__":
    main()
