#!/usr/bin/env python3
"""
Process Round 2 Chrome Gemini outputs:
1. boss_anim_raw.png -> assets/sprites/boss_anim.png (2x4 = 8 frames, 160x160 per cell)
2. Razor-sharp 100% seamless HD-2D pixel-art ground tiles (preserving native seamless
   wrapping with zero ghosting; only cleanly patching the tiny bottom-right Gemini star):
   - tex_grass_raw.png -> assets/textures/grass_twilight.png (256x256)
   - tex_cobble_raw.png -> assets/textures/cobblestone.png (256x256)
   - tex_ruin_floor_raw.png -> assets/textures/sanctum_floor.png (256x256)
"""

import os
import numpy as np
from PIL import Image
from process_chrome_sprites import (
    erase_gemini_corner_star,
    remove_magenta_clean,
    crisp_pixel_resize,
    find_grid_cells,
)

RAW_DIR = "/Users/li/Desktop/Game1-/assets/raw_sprites"
SPRITE_DIR = "/Users/li/Desktop/Game1-/assets/sprites"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"


def clean_seamless_pixel_tile(raw_name: str, out_name: str, size: int = 256, max_colors: int = 44, darken: float = 1.0):
    raw_path = os.path.join(RAW_DIR, raw_name)
    if not os.path.exists(raw_path):
        print(f"SKIP missing {raw_path}")
        return
    im = Image.open(raw_path).convert("RGB")
    arr = np.array(im, dtype=np.float32)
    h, w, _ = arr.shape

    # Cleanly patch ONLY the tiny Gemini star watermark around (w-115..w-45, h-115..h-45)
    # using a nearby interior patch with soft feather mask so borders stay 100% untouched & seamless!
    y0, y1 = int(h * 0.84), int(h * 0.94)
    x0, x1 = int(w * 0.84), int(w * 0.94)
    ph, pw = y1 - y0, x1 - x0
    src_patch = arr[y0 - int(h * 0.32):y1 - int(h * 0.32), x0 - int(w * 0.32):x1 - int(w * 0.32)]
    yy = np.linspace(-1, 1, ph)[:, None]
    xx = np.linspace(-1, 1, pw)[None, :]
    rad = np.sqrt(xx * xx + yy * yy)
    alpha = np.clip((0.95 - rad) / 0.45, 0.0, 1.0)[:, :, None]
    arr[y0:y1, x0:x1] = arr[y0:y1, x0:x1] * (1.0 - alpha) + src_patch * alpha

    if darken != 1.0:
        arr = np.clip(arr * darken, 0, 255)

    cleaned = Image.fromarray(arr.astype(np.uint8), "RGB")
    # Crisp pixel-art downsample (NEAREST preserves exact hard square pixels from the 1024px pixel art!)
    small = cleaned.resize((size, size), Image.Resampling.NEAREST)
    quant = small.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out_path = os.path.join(TEX_DIR, out_name)
    quant.save(out_path)
    print(f"Saved razor-sharp seamless ground tile {out_path} ({quant.size})")


def process_boss_anim():
    raw_path = os.path.join(RAW_DIR, "boss_anim_raw.png")
    if not os.path.exists(raw_path):
        print(f"SKIP missing {raw_path}")
        return
    im = erase_gemini_corner_star(Image.open(raw_path), box_w=175, box_h=160)
    clean = remove_magenta_clean(im)
    cells = find_grid_cells(clean, rows=2, cols=4)

    cell = 160
    heights = [sp.height for row in cells for sp in row if sp is not None]
    ref_h = float(np.median(heights)) if heights else 200.0

    out = Image.new("RGBA", (cell * 4, cell * 2), (0, 0, 0, 0))
    for r in range(2):
        for c in range(4):
            sp = cells[r][c]
            if sp is None:
                continue
            scale = 136.0 / max(1.0, ref_h)
            nw = max(16, int(round(sp.width * scale)))
            nh = max(16, int(round(sp.height * scale)))
            if nw > cell - 4 or nh > cell - 4:
                fit = min((cell - 4) / nw, (cell - 4) / nh)
                nw = max(16, int(round(nw * fit)))
                nh = max(16, int(round(nh * fit)))
            px_sp = crisp_pixel_resize(sp, nw, nh, max_colors=48)
            ox = c * cell + (cell - nw) // 2
            oy = (r + 1) * cell - nh - 2
            out.paste(px_sp, (ox, oy), px_sp)

    out_path = os.path.join(SPRITE_DIR, "boss_anim.png")
    out.save(out_path)
    print(f"Saved animated boss sheet {out_path} ({out.size}, 2x4 @ 160x160)")


def main():
    process_boss_anim()
    clean_seamless_pixel_tile("tex_grass_raw.png", "grass_twilight.png", size=192, max_colors=32, darken=0.88)
    clean_seamless_pixel_tile("tex_cobble_raw.png", "cobblestone.png", size=192, max_colors=38, darken=0.92)
    clean_seamless_pixel_tile("tex_ruin_floor_raw.png", "sanctum_floor.png", size=192, max_colors=38, darken=0.90)


if __name__ == "__main__":
    main()
