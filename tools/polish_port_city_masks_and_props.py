#!/usr/bin/env python3
"""
1. Creates crisp 16-bit pixel-art blossom tree sprite (sprite_tree_blossom.png) from sprite_tree_oak.png
   so ZERO lumpy 3D sphere trees remain anywhere in Aldervale!
2. Paints authentic cobblestone avenues into port_terrain_mask.png (West River Gate Avenue)
   and city_terrain_mask.png (West Gate Pilgrim High Street) so players spawn on rich Octopath cobblestones.
3. Calibrates sand_coastal.png to a warm weathered coastal ochre-sand tone (no chalky bright glare!).
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "/Users/li/Desktop/Game1-"
TEX_DIR = os.path.join(ROOT, "assets/textures")


def build_blossom_tree_sprite():
    src = os.path.join(TEX_DIR, "sprite_tree_oak.png")
    dst = os.path.join(TEX_DIR, "sprite_tree_blossom.png")
    im = Image.open(src).convert("RGBA")
    arr = np.array(im, dtype=np.float32)
    r, g, b, a = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2], arr[:, :, 3]
    # Identify foliage pixels (green-dominant) vs dark bark trunk
    is_leaf = (a > 128) & ((g > r * 0.92) | ((g > 60) & (g > b * 1.12)))
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    t = np.clip((lum - 28.0) / 145.0, 0.0, 1.0)
    # Antique Japanese/European spring blossom palette: deep plum-rose shadow -> dusty coral -> soft cream-pink highlight
    nr = np.clip(92.0 + t * 148.0, 0, 245)
    ng = np.clip(48.0 + (t ** 1.35) * 142.0, 0, 210)
    nb = np.clip(66.0 + (t ** 1.25) * 140.0, 0, 216)
    out = arr.copy()
    out[is_leaf, 0] = nr[is_leaf]
    out[is_leaf, 1] = ng[is_leaf]
    out[is_leaf, 2] = nb[is_leaf]
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(dst)
    print(f"Saved {dst} ({im.size})")


def world_to_px(x, z, w, h, wmin_x=-180.0, wmin_z=-160.0, wsize_x=360.0, wsize_z=320.0):
    u = (x - wmin_x) / wsize_x
    v = (z - wmin_z) / wsize_z
    return int(round(u * (w - 1))), int(round(v * (h - 1)))


def paint_cobble_rect(mask_path, rects):
    im = Image.open(mask_path).convert("RGBA")
    w, h = im.size
    arr = np.array(im, dtype=np.uint8)
    # R channel = cobblestone, G channel = dirt/sand, B = moss, A = wet silt
    cobble_layer = Image.fromarray(arr[:, :, 0], "L")
    dirt_layer = Image.fromarray(arr[:, :, 1], "L")
    dc = ImageDraw.Draw(cobble_layer)
    dd = ImageDraw.Draw(dirt_layer)
    for (x0, z0, x1, z1, radius) in rects:
        p0 = world_to_px(x0, z0, w, h)
        p1 = world_to_px(x1, z1, w, h)
        box = [min(p0[0], p1[0]), min(p0[1], p1[1]), max(p0[0], p1[0]), max(p0[1], p1[1])]
        dc.rounded_rectangle(box, radius=radius, fill=242)
        dd.rounded_rectangle(box, radius=radius, fill=48)
    cobble_layer = cobble_layer.filter(ImageFilter.GaussianBlur(radius=2.2))
    dirt_layer = dirt_layer.filter(ImageFilter.GaussianBlur(radius=2.2))
    arr[:, :, 0] = np.maximum(arr[:, :, 0], np.array(cobble_layer, dtype=np.uint8))
    arr[:, :, 1] = np.minimum(arr[:, :, 1], np.array(dirt_layer, dtype=np.uint8))
    Image.fromarray(arr, "RGBA").save(mask_path)
    print(f"Upgraded cobblestone avenue paving in {mask_path}")


def tone_coastal_sand():
    p = os.path.join(TEX_DIR, "sand_coastal.png")
    if not os.path.exists(p):
        return
    im = Image.open(p).convert("RGB")
    arr = np.array(im, dtype=np.float32)
    # Only darken if currently overly bright (mean > 155)
    if arr.mean() > 152.0:
        arr[:, :, 0] *= 0.78
        arr[:, :, 1] *= 0.74
        arr[:, :, 2] *= 0.66
        Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").save(p)
        print(f"Calibrated warm coastal ochre sand in {p} (new mean={arr.mean():.1f})")
    else:
        print(f"Sand {p} already calibrated (mean={arr.mean():.1f})")


def main():
    build_blossom_tree_sprite()
    # Greywater Port: West River Gate Entry Avenue & Wharf Plaza -> crisp cobblestone!
    paint_cobble_rect(
        os.path.join(TEX_DIR, "port_terrain_mask.png"),
        [
            (-96.0, -30.5, -52.0, -10.5, 14),   # West River Gate Entry Plaza & Rowhouse Avenue
            (-58.0, -24.0, 48.0, -7.0, 12),     # Harbor Quay Promenade along North Docks
        ],
    )
    # St. Thomas Cathedral City: West Gate Pilgrim High Street -> crisp flagstone/cobblestone!
    paint_cobble_rect(
        os.path.join(TEX_DIR, "city_terrain_mask.png"),
        [
            (-104.0, 9.5, -52.0, 26.5, 14),     # Pilgrim Suburb High Street outside West Gate
            (-58.0, 7.5, -10.0, 34.0, 16),      # Lower Merchant Quarter & Fountain Plaza
        ],
    )
    tone_coastal_sand()


if __name__ == "__main__":
    main()
