#!/usr/bin/env python3
"""
Slices and prepares the 4 master Octopath Traveler II 16-bit architectural building facades
(with matching tangent-space normal maps & warm windowpane emission masks!) plus the 4
clean alpha-keyed 16-bit pixel-art tree & flowering bush sprites for 2.5D HD-2D placement!
"""
import os
import numpy as np
from PIL import Image, ImageFilter

ART_DIR = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"

FACADE_SHEET_1 = os.path.join(ART_DIR, "merchant_tavern_facade_sheet_1798433833244.jpg")
FACADE_SHEET_2 = os.path.join(ART_DIR, "medieval_facade_atlas_16bit_v2_1798433878595.jpg")
TREE_SHEET = os.path.join(ART_DIR, "medieval_trees_spritesheet_1798433832263.jpg")


def save_facade_pbr(name: str, crop_img: Image.Image, target_w: int = 192, target_h: int = 256):
    """Downsamples orthographic pixel-art facade to crisp 16-bit grid + normal map + warm window emission mask."""
    small = crop_img.convert("RGB").resize((target_w, target_h), Image.Resampling.BOX)
    small = small.filter(ImageFilter.UnsharpMask(radius=0.7, percent=110, threshold=2))
    quant = small.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    quant.save(os.path.join(TEX_DIR, f"{name}.png"), optimize=True)

    rgb = np.array(quant, dtype=np.float32)
    # 1. Crisp tangent-space normal map from pixel shading depth
    luma = (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255.0
    dx = (np.roll(luma, -1, axis=1) - np.roll(luma, 1, axis=1)) * 3.8
    dy = (np.roll(luma, -1, axis=0) - np.roll(luma, 1, axis=0)) * 3.8
    nx, ny, nz = -dx, -dy, np.ones_like(luma)
    inv_l = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nrgb = np.stack([
        np.clip((nx * inv_l * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((ny * inv_l * 0.5 + 0.5) * 255.0, 0, 255),
        np.clip((nz * inv_l * 0.5 + 0.5) * 255.0, 0, 255),
    ], axis=-1).astype(np.uint8)
    Image.fromarray(nrgb, mode="RGB").save(os.path.join(TEX_DIR, f"{name}_normal.png"), optimize=True)

    # 2. Automatic warm amber windowpane emission mask (isolates bright warm glowing leaded glass!)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    is_warm_glass = (r > 188.0) & (g > 135.0) & (b < 138.0) & ((r - b) > 65.0) & ((g - b) > 25.0)
    em = np.zeros_like(rgb)
    em[is_warm_glass, 0] = np.clip(r[is_warm_glass] * 1.15, 0, 255)
    em[is_warm_glass, 1] = np.clip(g[is_warm_glass] * 1.05, 0, 255)
    em[is_warm_glass, 2] = np.clip(b[is_warm_glass] * 0.75, 0, 255)
    Image.fromarray(em.astype(np.uint8), mode="RGB").save(os.path.join(TEX_DIR, f"{name}_emissive.png"), optimize=True)
    print(f"Installed Octopath facade: {name}.png + _normal.png + _emissive.png ({target_w}x{target_h})")


def extract_tree_sprite(img: Image.Image, row: int, col: int, out_name: str, target_h: int = 128):
    """Chroma-keys pure #FF00FF magenta cleanly with zero pink fringe and tight bottom-root alignment."""
    w, h = img.size
    hw, hh = w // 2, h // 2
    crop = img.crop((col * hw + 6, row * hh + 6, (col + 1) * hw - 6, (row + 1) * hh - 6)).convert("RGBA")
    arr = np.array(crop, dtype=np.float32)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]

    # Magenta key detection: high R & B, low G
    magenta_score = np.minimum(r, b) - g
    is_bg = (magenta_score > 48.0) & (r > 110.0) & (b > 110.0)
    alpha = np.where(is_bg, 0.0, 255.0)

    # Despill 1px halo pixels bordering magenta so ZERO pink rim remains!
    border_mask = (magenta_score > 16.0) & (~is_bg)
    arr[border_mask, 0] = np.minimum(arr[border_mask, 0], arr[border_mask, 1] * 1.05 + 18.0)
    arr[border_mask, 2] = np.minimum(arr[border_mask, 2], arr[border_mask, 1] * 1.05 + 18.0)
    arr[..., 3] = alpha

    # Tight bounding box crop around non-transparent tree pixels
    ys, xs = np.where(alpha > 128)
    y0, y1 = max(0, int(ys.min()) - 2), min(arr.shape[0], int(ys.max()) + 3)
    x0, x1 = max(0, int(xs.min()) - 4), min(arr.shape[1], int(xs.max()) + 5)
    trimmed = Image.fromarray(arr[y0:y1, x0:x1].astype(np.uint8), mode="RGBA")

    # Scale cleanly preserving aspect ratio to crisp pixel-art target height
    tw = max(48, int(round(trimmed.width * (target_h / float(trimmed.height)))))
    # Downsample RGB & alpha cleanly with hard alpha cutoff (crisp pixel edges!)
    resized = trimmed.resize((tw, target_h), Image.Resampling.BOX)
    ra = np.array(resized, dtype=np.uint8)
    ra[..., 3] = np.where(ra[..., 3] > 115, 255, 0)
    # Place on square/clean canvas anchored flush at bottom center (y = target_h - 1)!
    cw = max(tw, target_h)
    canvas = Image.new("RGBA", (cw, target_h), (0, 0, 0, 0))
    canvas.paste(Image.fromarray(ra, mode="RGBA"), ((cw - tw) // 2, 0))
    canvas.save(os.path.join(TEX_DIR, f"{out_name}.png"), optimize=True)
    print(f"Installed crisp Octopath pixel tree sprite: {out_name}.png ({cw}x{target_h})")


def main():
    s1 = Image.open(FACADE_SHEET_1)
    w1, h1 = s1.size
    save_facade_pbr("facade_red_merchant", s1.crop((4, 4, w1 // 2 - 4, h1 - 4)), 192, 256)
    save_facade_pbr("facade_tavern", s1.crop((w1 // 2 + 4, 4, w1 - 4, h1 - 4)), 192, 256)

    s2 = Image.open(FACADE_SHEET_2)
    w2, h2 = s2.size
    save_facade_pbr("facade_apothecary", s2.crop((4, 4, w2 // 2 - 4, h2 - 4)), 192, 256)
    save_facade_pbr("facade_gothic_manor", s2.crop((w2 // 2 + 4, 4, w2 - 4, h2 - 4)), 192, 256)

    st = Image.open(TREE_SHEET)
    extract_tree_sprite(st, 0, 0, "sprite_tree_oak", 128)
    extract_tree_sprite(st, 0, 1, "sprite_tree_autumn", 128)
    extract_tree_sprite(st, 1, 0, "sprite_tree_pine", 128)
    extract_tree_sprite(st, 1, 1, "sprite_bush_flower", 84)
    print("ALL OCTOPATH II FACADES & PIXEL TREE SPRITES READY!")


if __name__ == "__main__":
    main()
