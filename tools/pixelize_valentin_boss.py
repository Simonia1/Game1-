#!/usr/bin/env python3
"""
Converts 4 Blender 320x320 RGBA orthographic boss renders into crisp 16-bit HD-2D
pixel art (160x160 per frame -> 640x160 sprite sheet) with subtle Bayer 4x4 dithering,
rich dark-fantasy contrast boost, and crisp 1px dark gothic ink outline.
"""
import os
import numpy as np
from PIL import Image, ImageEnhance

IN_DIR = "/tmp/valentin_boss_frames"
OUT_PATH = "/Users/li/Desktop/Game1-/assets/sprites/boss_valentin_abomination.png"

BAYER4 = (np.array([
    [0,  8,  2, 10],
    [12, 4, 14,  6],
    [3, 11,  1,  9],
    [15, 7, 13,  5],
], dtype=np.float32) / 16.0 - 0.5) * 14.0


def add_outline(arr: np.ndarray, col=(24, 16, 22, 255)) -> np.ndarray:
    h, w, _ = arr.shape
    a = arr[:, :, 3] > 120
    out = arr.copy()
    out[~a] = 0
    out[a, 3] = 255
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if not a[y, x]:
                if a[y - 1, x] or a[y + 1, x] or a[y, x - 1] or a[y, x + 1]:
                    out[y, x] = col
    return out


def pixelize_frame(path: str) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    # Downsample cleanly to crisp 160x160 sprite pixel grid
    rgb = im.convert("RGB")
    alpha = im.split()[3]
    rgb = ImageEnhance.Contrast(rgb).enhance(1.22)
    rgb = ImageEnhance.Color(rgb).enhance(1.18)
    rgb_small = rgb.resize((160, 160), Image.Resampling.BILINEAR)
    a_small = alpha.resize((160, 160), Image.Resampling.BILINEAR)

    r_arr = np.array(rgb_small, dtype=np.float32)
    a_arr = np.array(a_small, dtype=np.uint8)

    # 16-bit SNES/Octopath Bayer-dithered quantization (steps of ~18 per channel)
    bayer = np.tile(BAYER4, (40, 40))[:, :, None]
    q = np.clip(np.round((r_arr + bayer) / 16.0) * 16.0, 0, 255).astype(np.uint8)
    rgba = np.dstack([q, a_arr])
    outlined = add_outline(rgba, (26, 16, 22, 255))
    return Image.fromarray(outlined)


def main():
    sheet = Image.new("RGBA", (640, 160), (0, 0, 0, 0))
    for f in range(4):
        fp = os.path.join(IN_DIR, f"frame_{f}.png")
        frame_img = pixelize_frame(fp)
        sheet.paste(frame_img, (f * 160, 0))
    sheet.save(OUT_PATH)
    print(f"Saved 16-bit HD-2D Final Boss Abomination sheet: {OUT_PATH}")


if __name__ == "__main__":
    main()
