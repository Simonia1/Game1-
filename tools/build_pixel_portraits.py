#!/usr/bin/env python3
"""
Builds a 100% cohesive set of 16 native 48x48 16-bit JRPG pixel-art bust portraits
matching the exact chunky pixel style, dark slate-navy vignette backdrop, and warm
palette of the original handcrafted pixel sprites & UI (ZERO smooth AI realism!).
"""
import os
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = "/Users/li/Desktop/Game1-"
BRAIN = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f"
OLD_PORT = "/tmp/old_portraits"
OUT_PORT = os.path.join(ROOT, "assets/portraits")
OUT_SPR = os.path.join(ROOT, "assets/sprites")
os.makedirs(OUT_PORT, exist_ok=True)


def make_jrpg_bg(size=48):
    """Subtle dark twilight-indigo checked/vignette pixel backdrop matching lyra_portrait.png."""
    bg = np.zeros((size, size, 3), dtype=np.uint8)
    for y in range(size):
        for x in range(size):
            # Subtle 8x8 antique tile checker + slight radial darkening
            chk = ((x // 8) + (y // 8)) % 2
            dx = (x - size * 0.5) / (size * 0.5)
            dy = (y - size * 0.5) / (size * 0.5)
            d = min(1.0, (dx * dx + dy * dy) ** 0.5)
            base = np.array([34, 38, 58], dtype=np.float32) if chk == 0 else np.array([27, 30, 48], dtype=np.float32)
            base *= (1.05 - 0.24 * d)
            bg[y, x] = np.clip(base, 0, 255).astype(np.uint8)
    return bg


def clean_magenta_and_unify_bg(src_path, dst_path):
    """Cleans residual magenta chroma-key pixels from original 48x48 pixel portraits."""
    im = Image.open(src_path).convert("RGBA")
    arr = np.array(im, dtype=np.float32)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    # Detect magenta / purple halo pixels (high R & B, low G)
    is_mag = (r > 110) & (b > 110) & (g < 85) & ((r + b) > g * 3.0)
    # Also detect dark navy original background pixels on outer border to harmonize subtly
    bg = make_jrpg_bg(im.size[0]).astype(np.float32)
    # Replace magenta pixels with crisp dark sepia outline or background
    out = arr[:, :, :3].copy()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            if is_mag[y, x] or a[y, x] < 128:
                out[y, x] = bg[y, x]
            else:
                # Subtle magenta despill on adjacent edge pixels
                if r[y, x] > g[y, x] + 35 and b[y, x] > g[y, x] + 35:
                    out[y, x] = np.array([32.0, 24.0, 26.0])
    res = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    res.save(dst_path)
    return res


def pixelize_bust_to_48(crop_img, dark_vignette=False):
    """
    Converts a high-res illustrated bust into an authentic 48x48 16-bit JRPG pixel-art portrait:
    - Tightly frames head & shoulders
    - Extracts clean character mask via edge-barrier flood-fill (stops cleanly at the ink silhouette!)
    - Applies warm 16-bit saturation & cel-smoothing before pixelization
    - Quantizes strictly to a crisp 18-color character palette (ZERO smooth AI gradients!)
    - Adds a clean 1-pixel dark ink silhouette outline on our dark JRPG portrait backdrop
    """
    w, h = crop_img.size
    tight = crop_img.crop((int(w * 0.08), int(h * 0.04), int(w * 0.92), int(h * 0.94)))
    work = tight.resize((192, 192), Image.Resampling.LANCZOS).convert("RGB")
    arr = np.array(work, dtype=np.float32)

    H, W = 192, 192
    luma = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    # Sobel/gradient magnitude to detect the crisp dark hand-inked character outline!
    gx = np.abs(np.diff(luma, axis=1, prepend=luma[:, :1]))
    gy = np.abs(np.diff(luma, axis=0, prepend=luma[:1, :]))
    grad = gx + gy
    # True ink outline barrier: dark ink line OR strong contrast edge
    is_barrier = (luma < 92.0) | (grad > 44.0)

    # For dark-vignette plates (Agnes/Roderick/Toby/Keller), the outer corners are dark parchment (~65-115)
    # smoothly fading into bright parchment (~175-220) before hitting the crisp dark ink outline (<80)
    if dark_vignette:
        # Only stop at true dark ink line (luma < 72) or very strong gradient (> 42)
        is_barrier = (luma < 74.0) | (grad > 38.0)

    # Flood-fill background strictly from top/left/right margins (never entering below bottom shoulder line!)
    is_bg = np.zeros((H, W), dtype=bool)
    from collections import deque
    q = deque()
    for x in range(W):
        if not is_barrier[0, x]:
            is_bg[0, x] = True
            q.append((0, x))
        if not is_barrier[1, x] and not is_bg[1, x]:
            is_bg[1, x] = True
            q.append((1, x))
    for y in range(int(H * 0.78)):
        for x in (0, 1, W - 2, W - 1):
            if not is_barrier[y, x] and not is_bg[y, x]:
                is_bg[y, x] = True
                q.append((y, x))

    # For dark_vignette, also seed just inside the bright parchment zone near top-left/top-right
    if dark_vignette:
        for (sy, sx) in [(18, 18), (18, W - 19), (42, 14), (42, W - 15), (12, W // 2)]:
            if not is_barrier[sy, sx] and not is_bg[sy, sx]:
                is_bg[sy, sx] = True
                q.append((sy, sx))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < H and 0 <= nx < W and not is_bg[ny, nx] and not is_barrier[ny, nx]:
                # Prevent flood-fill from leaking across bottom chest edge
                if ny > int(H * 0.88) and (W * 0.18 < nx < W * 0.82):
                    continue
                is_bg[ny, nx] = True
                q.append((ny, nx))

    fg_mask_192 = (~is_bg).astype(np.uint8) * 255
    # Close tiny pinholes inside clothing/skin, then softly erode 1px outer parchment fringe
    fg_pil = Image.fromarray(fg_mask_192).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(7))
    fg_48 = np.array(fg_pil.resize((48, 48), Image.Resampling.BILINEAR)) > 118

    # Warm JRPG color lift & cel-flattening (kills muted AI-sketch look!)
    boosted = ImageEnhance.Color(work).enhance(1.36)
    boosted = ImageEnhance.Contrast(boosted).enhance(1.16)
    boosted = boosted.filter(ImageFilter.MedianFilter(size=3))
    small = boosted.resize((48, 48), Image.Resampling.LANCZOS)

    # Quantize character pixels strictly to 18 crisp 16-bit colors (NO dithering noise!)
    q_im = small.quantize(colors=18, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_arr = np.array(q_im, dtype=np.uint8)

    # Compose onto dark twilight-navy JRPG backdrop with crisp 1px dark sepia pixel outline!
    bg = make_jrpg_bg(48)
    out = bg.copy()
    outline_col = np.array([20, 15, 16], dtype=np.uint8)

    for y in range(48):
        for x in range(48):
            if not fg_48[y, x]:
                adj = False
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= ny < 48 and 0 <= nx < 48 and fg_48[ny, nx]:
                        adj = True
                        break
                if adj:
                    out[y, x] = outline_col
            else:
                out[y, x] = q_arr[y, x]

    return Image.fromarray(out)


def main():
    saved = {}

    # 1. Restore & clean the 4 authentic 48x48 handcrafted pixel-art protagonist portraits!
    protags = [
        ("lyra", "lyra_portrait.png"),
        ("ada", "sera_portrait.png"),
        ("vael", "vael_portrait.png"),
        ("orin", "orin_portrait.png"),
    ]
    for pid, fname in protags:
        src = os.path.join(OLD_PORT, fname)
        dst_p = os.path.join(OUT_PORT, f"{pid}.png")
        dst_s = os.path.join(OUT_SPR, fname)
        im = clean_magenta_and_unify_bg(src, dst_p)
        im.save(dst_s)
        saved[pid] = im
        print(f"Cleaned & restored 48x48 pixel portrait: {pid}.png")

    # 2. Convert the 12 NPC busts into matching crisp 48x48 16-bit JRPG pixel-art portraits!
    plates = [
        ("npc_portraits_2x2_grid_1798341543549.jpg", ["martha", "greg", "baldo", "marco"], 36, False),
        ("npc_portraits_grid_2x2_dark_sepia_1798341562371.jpg", ["agnes", "roderick", "toby", "keller"], 20, True),
        ("medieval_rpg_npc_portraits_2x2_1798341548586.jpg", ["yuri", "buck", "hawk", "sparrow"], 20, False),
    ]
    for fname, names, pad, dv in plates:
        im = Image.open(os.path.join(BRAIN, fname)).convert("RGB")
        w, h = im.size
        hw, hh = w // 2, h // 2
        boxes = [
            (pad, pad, hw - pad, hh - pad),
            (hw + pad, pad, w - pad, hh - pad),
            (pad, hh + pad, hw - pad, h - pad),
            (hw + pad, hh + pad, w - pad, h - pad),
        ]
        for name, box in zip(names, boxes):
            p48 = pixelize_bust_to_48(im.crop(box), dark_vignette=dv)
            p48.save(os.path.join(OUT_PORT, f"{name}.png"))
            saved[name] = p48
            print(f"Built 48x48 16-bit pixel portrait: {name}.png")

    # Save a 4x4 contact sheet upscaled 3x NEAREST for immediate visual QA!
    order = [
        "lyra", "ada", "vael", "orin",
        "martha", "greg", "baldo", "marco",
        "agnes", "roderick", "toby", "keller",
        "yuri", "buck", "hawk", "sparrow",
    ]
    cell = 48 * 3
    sheet = Image.new("RGB", (cell * 4 + 20, cell * 4 + 20), (22, 18, 16))
    for i, name in enumerate(order):
        r, c = i // 4, i % 4
        tile = saved[name].resize((cell, cell), Image.Resampling.NEAREST)
        sheet.paste(tile, (4 + c * (cell + 4), 4 + r * (cell + 4)))
    sheet.save(os.path.join(ROOT, "docs/portraits_pixel_sheet.png"))
    print("Saved 4x4 16-bit pixel portrait sheet -> docs/portraits_pixel_sheet.png")


if __name__ == "__main__":
    main()
