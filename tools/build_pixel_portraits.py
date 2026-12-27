#!/usr/bin/env python3
"""
Builds a 100% cohesive set of 16 native 64x64 32-bit/PS1-era JRPG pixel-art bust portraits
(like Tactics Ogre / Suikoden II / Fire Emblem / Triangle Strategy):
- ALL 16 characters (including all 4 protagonists!) are semi-realistic proportional busts
  (NEVER cropped chibi overworld sprites!).
- Ada is refined to look authentically ~35 years old (composed seasoned auditor poise,
  defined cheekbones & mature gaze, zero baby-face/youthfulness).
- Crisp dark ink outlines, clean 22-color pixel-art quantization (ZERO smooth AI gradients),
  and a unified dark twilight-indigo checkered JRPG studio backdrop.
"""
import os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = "/Users/li/Desktop/Game1-"
BRAIN = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f"
OUT_PORT = os.path.join(ROOT, "assets/portraits")
OUT_SPR = os.path.join(ROOT, "assets/sprites")
os.makedirs(OUT_PORT, exist_ok=True)


def make_jrpg_bg(size=64):
    """Subtle dark twilight-indigo checkered/vignette pixel backdrop matching our pixel UI."""
    bg = np.zeros((size, size, 3), dtype=np.uint8)
    for y in range(size):
        for x in range(size):
            chk = ((x // 8) + (y // 8)) % 2
            dx = (x - size * 0.5) / (size * 0.5)
            dy = (y - size * 0.5) / (size * 0.5)
            d = min(1.0, (dx * dx + dy * dy) ** 0.5)
            base = np.array([34, 38, 56], dtype=np.float32) if chk == 0 else np.array([27, 30, 46], dtype=np.float32)
            base *= (1.06 - 0.24 * d)
            bg[y, x] = np.clip(base, 0, 255).astype(np.uint8)
    return bg


def mature_ada_35yo(crop_img):
    """
    Subtly refines Ada's portrait toward a composed, seasoned ~35-year-old senior auditor:
    - Slightly less soft/rounded cheek highlights, cooler dignified skin contrast
    - Subtle cheekbone contour & mature brow/under-eye composure (zero baby-face softness)
    - Richer deep navy-slate auditor collar contrast
    """
    im = crop_img.convert("RGB")
    w, h = im.size
    arr = np.array(im, dtype=np.float32)

    # Gently sculpt cheek hollow & jawline shadow for mature 35yo bone structure
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx, ny = xx / float(w), yy / float(h)

    # Subtle cheekbone & hollow shadow on viewer-left cheek (3/4 right pose: face center ~0.55x, 0.44y)
    cheek_hollow = np.exp(-(((nx - 0.44) / 0.065) ** 2 + ((ny - 0.49) / 0.045) ** 2))
    # Subtle lower-eyelid maturity line (under both eyes ~0.54x & 0.68x, 0.415y)
    lid_l = np.exp(-(((nx - 0.54) / 0.045) ** 2 + ((ny - 0.418) / 0.011) ** 2))
    lid_r = np.exp(-(((nx - 0.675) / 0.032) ** 2 + ((ny - 0.416) / 0.010) ** 2))
    # Subtle poised nasolabial shadow
    naso = np.exp(-(((nx - 0.54) / 0.025) ** 2 + ((ny - 0.505) / 0.045) ** 2))
    # Subtle brow intensity
    brow = np.exp(-(((nx - 0.60) / 0.09) ** 2 + ((ny - 0.345) / 0.014) ** 2))

    shade = 1.0 - (cheek_hollow * 0.10 + lid_l * 0.13 + lid_r * 0.11 + naso * 0.09 + brow * 0.08)
    arr = arr * shade[:, :, None]

    # Warm dignified natural medium-ivory skin contrast (no overly pale wash or teen softness)
    arr[:, :, 0] *= 0.99
    arr[:, :, 1] *= 0.96
    arr[:, :, 2] *= 0.92
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    out = ImageEnhance.Contrast(out).enhance(1.12)
    return out


def pixelize_bust_to_64(crop_img, dark_vignette=False, is_ada=False):
    """
    Converts a semi-realistic bust into a crisp, native 64x64 32-bit JRPG pixel-art bust:
    - Edge-barrier flood-fill cleanly strips paper backdrop without touching clothing/shoulders
    - Cel-flattening + crisp 22-color palette quantization kills smooth AI shading completely
    - 1px dark sepia pixel silhouette outline on unified twilight-indigo pixel backdrop
    """
    if is_ada:
        crop_img = mature_ada_35yo(crop_img)

    w, h = crop_img.size
    tight = crop_img.crop((int(w * 0.07), int(h * 0.04), int(w * 0.93), int(h * 0.94)))
    work = tight.resize((256, 256), Image.Resampling.LANCZOS).convert("RGB")
    arr = np.array(work, dtype=np.float32)

    H, W = 256, 256
    luma = 0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]
    gx = np.abs(np.diff(luma, axis=1, prepend=luma[:, :1]))
    gy = np.abs(np.diff(luma, axis=0, prepend=luma[:1, :]))
    grad = gx + gy

    if dark_vignette:
        is_barrier = (luma < 74.0) | (grad > 38.0)
    else:
        is_barrier = (luma < 92.0) | (grad > 42.0)

    is_bg = np.zeros((H, W), dtype=bool)
    q = deque()
    for x in range(W):
        for y in (0, 1):
            if not is_barrier[y, x] and not is_bg[y, x]:
                is_bg[y, x] = True
                q.append((y, x))
    for y in range(int(H * 0.78)):
        for x in (0, 1, W - 2, W - 1):
            if not is_barrier[y, x] and not is_bg[y, x]:
                is_bg[y, x] = True
                q.append((y, x))

    if dark_vignette:
        for (sy, sx) in [(22, 22), (22, W - 23), (56, 18), (56, W - 19), (16, W // 2)]:
            if not is_barrier[sy, sx] and not is_bg[sy, sx]:
                is_bg[sy, sx] = True
                q.append((sy, sx))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < H and 0 <= nx < W and not is_bg[ny, nx] and not is_barrier[ny, nx]:
                if ny > int(H * 0.88) and (W * 0.16 < nx < W * 0.84):
                    continue
                is_bg[ny, nx] = True
                q.append((ny, nx))

    fg_mask_256 = (~is_bg).astype(np.uint8) * 255
    # Close tiny pinholes & strip 1-2px bright paper halo cleanly
    fg_pil = Image.fromarray(fg_mask_256).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(7))
    fg_64 = np.array(fg_pil.resize((64, 64), Image.Resampling.BILINEAR)) > 118

    # Flood-fill exterior background on 64x64 so ZERO interior clothing pinholes (like Orin shoulder/Agnes sleeve) ever leak!
    ext_bg = np.zeros((64, 64), dtype=bool)
    q64 = deque()
    for x in range(64):
        if not fg_64[0, x]:
            ext_bg[0, x] = True
            q64.append((0, x))
    for y in range(52):
        for x in (0, 63):
            if not fg_64[y, x] and not ext_bg[y, x]:
                ext_bg[y, x] = True
                q64.append((y, x))
    while q64:
        cy, cx = q64.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < 64 and 0 <= nx < 64 and not ext_bg[ny, nx] and not fg_64[ny, nx]:
                ext_bg[ny, nx] = True
                q64.append((ny, nx))
    fg_64 = ~ext_bg

    # Warm rich JRPG pixel-art color planes (kills muted AI digital-sketch softness!)
    boosted = ImageEnhance.Color(work).enhance(1.30)
    boosted = ImageEnhance.Contrast(boosted).enhance(1.16)
    boosted = boosted.filter(ImageFilter.MedianFilter(size=3))
    small = boosted.resize((64, 64), Image.Resampling.LANCZOS)

    # Strict 22-color crisp JRPG quantization (ZERO smooth gradient / ZERO noisy dithering!)
    q_im = small.quantize(colors=22, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_arr = np.array(q_im, dtype=np.uint8)

    bg = make_jrpg_bg(64)
    out = bg.copy()
    outline_col = np.array([18, 14, 16], dtype=np.uint8)

    for y in range(64):
        for x in range(64):
            if not fg_64[y, x]:
                adj = False
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= ny < 64 and 0 <= nx < 64 and fg_64[ny, nx]:
                        adj = True
                        break
                if adj:
                    out[y, x] = outline_col
            else:
                out[y, x] = q_arr[y, x]

    return Image.fromarray(out)


def main():
    saved = {}
    plates = [
        ("medieval_rpg_portrait_grid_v2_1798341568251.jpg", ["lyra", "ada", "vael", "orin"], 20, False),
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
            p64 = pixelize_bust_to_64(im.crop(box), dark_vignette=dv, is_ada=(name == "ada"))
            p64.save(os.path.join(OUT_PORT, f"{name}.png"))
            saved[name] = p64
            print(f"Built 64x64 semi-realistic pixel bust: {name}.png")

    # Sync the 4 protagonist icons used in HUD / Party / POV selector
    for pid, dst in [("lyra", "lyra_portrait.png"), ("ada", "sera_portrait.png"), ("vael", "vael_portrait.png"), ("orin", "orin_portrait.png")]:
        saved[pid].save(os.path.join(OUT_SPR, dst))
    print("Synced 4 protagonist 64x64 pixel busts!")

    # Save 4x4 contact sheet upscaled 2x NEAREST for immediate visual QA!
    order = [
        "lyra", "ada", "vael", "orin",
        "martha", "greg", "baldo", "marco",
        "agnes", "roderick", "toby", "keller",
        "yuri", "buck", "hawk", "sparrow",
    ]
    cell = 64 * 2
    sheet = Image.new("RGB", (cell * 4 + 20, cell * 4 + 20), (22, 18, 16))
    for i, name in enumerate(order):
        r, c = i // 4, i % 4
        tile = saved[name].resize((cell, cell), Image.Resampling.NEAREST)
        sheet.paste(tile, (4 + c * (cell + 4), 4 + r * (cell + 4)))
    sheet.save(os.path.join(ROOT, "docs/portraits_pixel_sheet.png"))
    print("Saved unified 4x4 64x64 pixel bust sheet -> docs/portraits_pixel_sheet.png")


if __name__ == "__main__":
    main()
