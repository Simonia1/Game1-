#!/usr/bin/env python3
"""
Process Chrome Gemini / Nano Banana raw sprite sheets into authentic, crunchy,
foot-aligned 16-bit/32-bit HD-2D pixel-art sprite sheets for Godot 4.
- Cleans Gemini bottom-right corner sparkle watermark cleanly
- Removes solid magenta (#FF00FF) background cleanly (border + interior holes)
- Defringes magenta edge bleed & enforces crisp binary alpha (zero smooth halo)
- Quantizes to crisp retro pixel resolution & limited palette (zero "too smooth" AI look!)
- Generates 4-frame subtle breathing + glow pulse for the giant Boss sprite.
"""

import os
import numpy as np
from PIL import Image

RAW_DIR = "/Users/li/Desktop/Game1-/assets/raw_sprites"
OUT_DIR = "/Users/li/Desktop/Game1-/assets/sprites"
os.makedirs(OUT_DIR, exist_ok=True)


def erase_gemini_corner_star(im: Image.Image, bg_color=(255, 0, 255, 255), box_w=135, box_h=135) -> Image.Image:
    """Erase the detached Gemini sparkle watermark in the bottom-right corner on magenta sheets."""
    im = im.convert("RGBA").copy()
    arr = np.array(im)
    h, w, _ = arr.shape
    y0, x0 = max(0, h - box_h), max(0, w - box_w)
    sub = arr[y0:h, x0:w]
    # Only erase light pink/lavender/white watermark pixels in that corner (not dark outlines/boots)
    r, g, b = sub[:, :, 0].astype(int), sub[:, :, 1].astype(int), sub[:, :, 2].astype(int)
    wm = (r > 180) & (b > 180) & (g > 70)
    sub[wm] = bg_color
    arr[y0:h, x0:w] = sub
    return Image.fromarray(arr, "RGBA")


def remove_magenta_clean(img: Image.Image) -> Image.Image:
    """Remove all solid magenta background (including interior loops) and defringe edges."""
    arr = np.array(img.convert("RGBA"), dtype=np.int32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]

    mag_score = (r + b) - 2 * g
    is_mag = (r > 165) & (b > 165) & (g < 135) & (mag_score > 195) & (np.abs(r - b) < 80)
    arr[is_mag, 3] = 0

    # 2-pass edge defringe: remove semi-magenta pixels bordering transparency
    for _ in range(2):
        alpha = arr[:, :, 3]
        trans = alpha == 0
        near_trans = np.zeros_like(trans)
        near_trans[1:, :] |= trans[:-1, :]
        near_trans[:-1, :] |= trans[1:, :]
        near_trans[:, 1:] |= trans[:, :-1]
        near_trans[:, :-1] |= trans[:, 1:]

        r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
        fringe = near_trans & (~trans) & (
            ((r + b - 2 * g) > 100) & (r > 95) & (b > 95) & (g < 135)
        )
        arr[fringe, 3] = 0

    # Neutralize any remaining slight pink halo pixels into crisp dark ink outline
    alpha = arr[:, :, 3]
    trans = alpha == 0
    near_trans = np.zeros_like(trans)
    near_trans[1:, :] |= trans[:-1, :]
    near_trans[:-1, :] |= trans[1:, :]
    near_trans[:, 1:] |= trans[:, :-1]
    near_trans[:, :-1] |= trans[:, 1:]
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    slight_pink = near_trans & (~trans) & ((r + b - 2 * g) > 65) & (g < 115)
    arr[slight_pink, 0] = np.minimum(arr[slight_pink, 0], 40)
    arr[slight_pink, 1] = np.minimum(arr[slight_pink, 1], 30)
    arr[slight_pink, 2] = np.minimum(arr[slight_pink, 2], 42)

    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def crisp_pixel_resize(sprite: Image.Image, target_w: int, target_h: int, max_colors: int = 44) -> Image.Image:
    """
    Downsample cleanly to crunchy retro pixel art with hard binary alpha and limited
    indexed palette (guarantees authentic pixel texture, never overly smooth!).
    """
    small = sprite.resize((target_w, target_h), Image.Resampling.BOX)
    arr = np.array(small, dtype=np.uint8)
    alpha = arr[:, :, 3]
    opaque = alpha >= 145
    arr[~opaque] = [0, 0, 0, 0]
    arr[opaque, 3] = 255

    # Remove tiny stray 1px isolated dust specs
    h, w = opaque.shape
    neigh = np.zeros((h, w), dtype=np.int32)
    neigh[1:, :] += opaque[:-1, :]
    neigh[:-1, :] += opaque[1:, :]
    neigh[:, 1:] += opaque[:, :-1]
    neigh[:, :-1] += opaque[:, 1:]
    arr[opaque & (neigh == 0)] = [0, 0, 0, 0]

    out_im = Image.fromarray(arr, "RGBA")
    rgb = out_im.convert("RGB").quantize(
        colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE
    ).convert("RGB")
    rgb_arr = np.array(rgb, dtype=np.uint8)
    final_arr = np.dstack([rgb_arr, arr[:, :, 3]])
    return Image.fromarray(final_arr, "RGBA")


def find_grid_cells(im: Image.Image, rows: int, cols: int):
    w, h = im.size
    cw, ch = w / cols, h / rows
    cells = []
    for r in range(rows):
        row_cells = []
        for c in range(cols):
            x0, y0 = int(round(c * cw)), int(round(r * ch))
            x1, y1 = int(round((c + 1) * cw)), int(round((r + 1) * ch))
            crop = im.crop((x0, y0, x1, y1))
            bbox = crop.getbbox()
            row_cells.append(crop.crop(bbox) if bbox else None)
        cells.append(row_cells)
    return cells


def process_grid_sheet(
    raw_name: str,
    out_name: str,
    rows: int,
    cols: int,
    cell_w: int,
    cell_h: int,
    target_sprite_h: int,
    max_colors: int = 44,
    fix_bottom_right_watermark: bool = False,
    erase_corner_wm: bool = True,
    ref_mode: str = "median",
):
    raw_path = os.path.join(RAW_DIR, raw_name)
    if not os.path.exists(raw_path):
        print(f"SKIP missing {raw_path}")
        return
    im = Image.open(raw_path)
    if erase_corner_wm:
        im = erase_gemini_corner_star(im, box_w=160, box_h=150)
    clean = remove_magenta_clean(im)
    cells = find_grid_cells(clean, rows, cols)

    heights = [sp.height for row in cells for sp in row if sp is not None]
    if not heights:
        print(f"ERROR: empty sprites in {raw_path}")
        return
    ref_h = float(np.median(heights)) if ref_mode == "median" else float(min(heights))

    out = Image.new("RGBA", (cols * cell_w, rows * cell_h), (0, 0, 0, 0))
    for r in range(rows):
        for c in range(cols):
            sp = cells[r][c]
            if sp is None:
                continue
            if fix_bottom_right_watermark and r == rows - 1 and c == cols - 1 and cells[r][1] is not None:
                sp = cells[r][1].transpose(Image.Transpose.FLIP_LEFT_RIGHT)

            scale = target_sprite_h / max(1.0, ref_h)
            nw = max(4, int(round(sp.width * scale)))
            nh = max(4, int(round(sp.height * scale)))
            if nw > cell_w - 2 or nh > cell_h - 2:
                fit = min((cell_w - 2) / nw, (cell_h - 2) / nh)
                nw = max(4, int(round(nw * fit)))
                nh = max(4, int(round(nh * fit)))

            px_sp = crisp_pixel_resize(sp, nw, nh, max_colors=max_colors)
            ox = c * cell_w + (cell_w - nw) // 2
            oy = (r + 1) * cell_h - nh - 1
            out.paste(px_sp, (ox, oy), px_sp)

    out_path = os.path.join(OUT_DIR, out_name)
    out.save(out_path)
    print(f"Saved {out_path} ({out.size}, rows={rows}, cols={cols}, cell={cell_w}x{cell_h})")


def process_boss_sheet():
    raw_path = os.path.join(RAW_DIR, "boss_raw.png")
    if not os.path.exists(raw_path):
        print(f"SKIP missing {raw_path}")
        return
    im = erase_gemini_corner_star(Image.open(raw_path), box_w=190, box_h=190)
    clean = remove_magenta_clean(im)
    bbox = clean.getbbox()
    if not bbox:
        print("ERROR: empty boss sprite")
        return
    sp = clean.crop(bbox)

    # Chunky 16-bit/32-bit HD-2D Boss resolution (~132px inside 160x160 cell!)
    cell = 160
    max_dim = 144
    scale = min(max_dim / sp.width, max_dim / sp.height)
    nw = max(16, int(round(sp.width * scale)))
    nh = max(16, int(round(sp.height * scale)))
    base = crisp_pixel_resize(sp, nw, nh, max_colors=48)

    # 4-frame subtle breathing & glowing turquoise/gold rune shimmer animation!
    out = Image.new("RGBA", (cell * 4, cell), (0, 0, 0, 0))
    arr0 = np.array(base, dtype=np.int32)
    for f in range(4):
        arr = arr0.copy()
        opaque = arr[:, :, 3] > 0
        glow_mask = opaque & (
            ((arr[:, :, 1] > 165) & (arr[:, :, 2] > 165))
            | ((arr[:, :, 0] > 205) & (arr[:, :, 1] > 165) & (arr[:, :, 2] < 120))
        )
        delta_b = [0, 18, 32, 14][f]
        if delta_b != 0:
            arr[glow_mask, 0] = np.clip(arr[glow_mask, 0] + delta_b, 0, 255)
            arr[glow_mask, 1] = np.clip(arr[glow_mask, 1] + delta_b, 0, 255)
            arr[glow_mask, 2] = np.clip(arr[glow_mask, 2] + delta_b, 0, 255)

        frame_im = Image.fromarray(arr.astype(np.uint8), "RGBA")
        y_bob = [0, -1, -2, -1][f]
        ox = f * cell + (cell - nw) // 2
        oy = cell - nh - 2 + y_bob
        out.paste(frame_im, (ox, oy), frame_im)

    out_path = os.path.join(OUT_DIR, "boss_aurelion.png")
    out.save(out_path)
    print(f"Saved {out_path} ({out.size}, 4-frame animated giant pixel boss)")


def process_portrait():
    raw_path = os.path.join(RAW_DIR, "lyra_portrait_raw.png")
    if not os.path.exists(raw_path):
        print(f"SKIP missing {raw_path}")
        return
    im = Image.open(raw_path).convert("RGB")
    w, h = im.size
    # Trim bottom-right corner cleanly so Gemini watermark is completely excluded!
    crop = im.crop((int(w * 0.04), int(h * 0.04), int(w * 0.88), int(h * 0.88)))
    # Crisp 48x48 NEAREST sampling preserves every razor-sharp 1px dark eye/hair outline!
    small = crop.resize((48, 48), Image.Resampling.NEAREST)
    quant = small.quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    out_path = os.path.join(OUT_DIR, "lyra_portrait.png")
    quant.save(out_path)
    print(f"Saved {out_path} ({quant.size})")


def main():
    process_grid_sheet("lyra_walk_raw.png", "lyra_walk.png", rows=4, cols=4, cell_w=48, cell_h=48, target_sprite_h=42, max_colors=40, fix_bottom_right_watermark=True, erase_corner_wm=False)
    process_grid_sheet("lyra_combat_raw.png", "lyra_combat.png", rows=2, cols=4, cell_w=64, cell_h=48, target_sprite_h=42, max_colors=44, erase_corner_wm=True)
    # Note: Captain Vael's tall halberd makes his bbox taller than Orin & Sera, so use ref_mode="min" (Orin/Sera body height) with cell_h=56 so Vael's spear fits cleanly while all 3 bodies match Lyra's exact scale!
    process_grid_sheet("npcs_raw.png", "npcs.png", rows=1, cols=3, cell_w=56, cell_h=56, target_sprite_h=42, max_colors=44, erase_corner_wm=True, ref_mode="min")
    process_grid_sheet("enemies_raw.png", "enemies.png", rows=2, cols=4, cell_w=56, cell_h=56, target_sprite_h=46, max_colors=40, erase_corner_wm=True)
    process_boss_sheet()
    process_portrait()


if __name__ == "__main__":
    main()
