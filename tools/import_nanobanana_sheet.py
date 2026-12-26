#!/usr/bin/env python3
"""
Utility to convert a Nano Banana 3 generated pixel-art sprite sheet (with solid
magenta #FF00FF chroma key) into clean, foot-aligned RGBA frames for Godot 4.
Usage:
  python3 tools/import_nanobanana_sheet.py input.png output.png --rows 4 --cols 4 --cell 48
"""

import argparse
from collections import deque
from PIL import Image


def remove_magenta_bg(img: Image.Image, tolerance: int = 75) -> Image.Image:
    im = img.convert("RGBA")
    w, h = im.size
    px = im.load()

    def is_bg(r, g, b):
        return (abs(r - 255) + abs(g - 0) + abs(b - 255)) < tolerance * 2.2

    visited = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            r, g, b, a = px[x, y]
            if is_bg(r, g, b):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            r, g, b, a = px[x, y]
            if not visited[y][x] and is_bg(r, g, b):
                visited[y][x] = True
                q.append((x, y))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                r, g, b, a = px[nx, ny]
                if is_bg(r, g, b):
                    visited[ny][nx] = True
                    q.append((nx, ny))
    return im


def slice_and_align(im: Image.Image, rows: int, cols: int, cell: int) -> Image.Image:
    w, h = im.size
    cw, ch = w / cols, h / rows
    out = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
    for r in range(rows):
        for c in range(cols):
            crop = im.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
            bbox = crop.getbbox()
            if not bbox:
                continue
            sprite = crop.crop(bbox)
            sw, sh = sprite.size
            scale = min((cell - 4) / max(1, sw), (cell - 4) / max(1, sh))
            nw, nh = max(1, int(sw * scale)), max(1, int(sh * scale))
            sprite = sprite.resize((nw, nh), Image.Resampling.NEAREST)
            ox = c * cell + (cell - nw) // 2
            oy = (r + 1) * cell - nh - 2  # foot-aligned to baseline!
            out.paste(sprite, (ox, oy), sprite)
    return out


def main():
    p = argparse.ArgumentParser()
    p.add_argument("input")
    p.add_argument("output")
    p.add_argument("--rows", type=int, default=4)
    p.add_argument("--cols", type=int, default=4)
    p.add_argument("--cell", type=int, default=48)
    args = p.parse_args()
    clean = remove_magenta_bg(Image.open(args.input))
    aligned = slice_and_align(clean, args.rows, args.cols, args.cell)
    aligned.save(args.output)
    print(f"Exported foot-aligned sheet to {args.output} ({aligned.size})")


if __name__ == "__main__":
    main()
