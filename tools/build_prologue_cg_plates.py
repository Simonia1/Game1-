#!/usr/bin/env python3
"""
Creates 3 evocative, painterly 16-bit HD-2D pixel-art Opening CG plates (640x360
native upscaled crisp 2x to 1280x720) for ALDERVALE's Opening Prologue sequence:
  1. assets/ui/cg_rain_bridge.png : Seven nights ago — rainstorm over Aldervale Stone Bridge,
     warm flickering tavern & bridge lanterns reflecting on dark Greywater River, shadowed figure!
  2. assets/ui/cg_cellar_seal.png : Flickering candlelit Priory cellar table with spilled red wine,
     sliced ledger page, brass cufflink & cracked red wax seal!
  3. assets/ui/cg_solstice_dusk.png : Winter dusk silhouette of St. Thomas Cathedral twin spires
     & grey mist rising over the eastern sea cliffs!
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw

UI_DIR = "/Users/li/Desktop/Game1-/assets/ui"


def dither_grad(w, h, top_col, bot_col, seed=1):
    rng = np.random.default_rng(seed)
    ys = np.linspace(0.0, 1.0, h)[:, None, None]
    arr = np.array(top_col, dtype=np.float32) * (1.0 - ys) + np.array(bot_col, dtype=np.float32) * ys
    arr = np.broadcast_to(arr, (h, w, 3)).copy()
    arr += rng.uniform(-3.5, 3.5, (h, w, 3))
    return np.clip(arr, 0, 255).astype(np.uint8)


def add_radial_glow(arr, cx, cy, radius, col, strength=0.85):
    h, w, _ = arr.shape
    ys, xs = np.mgrid[0:h, 0:w]
    d = np.sqrt((xs - cx) ** 2 + (ys - cy) ** 2)
    fall = np.clip(1.0 - d / radius, 0.0, 1.0) ** 2.1 * strength
    out = arr.astype(np.float32)
    for ch in range(3):
        out[..., ch] = np.clip(out[..., ch] + col[ch] * fall, 0, 255)
    return out.astype(np.uint8)


def add_rain_streaks(img, count=180, seed=7):
    rng = np.random.default_rng(seed)
    dr = ImageDraw.Draw(img, "RGBA")
    w, h = img.size
    for _ in range(count):
        x = int(rng.integers(0, w))
        y = int(rng.integers(0, h))
        ln = int(rng.integers(10, 26))
        a = int(rng.integers(24, 62))
        dr.line([(x, y), (x - ln // 4, y + ln)], fill=(176, 198, 220, a), width=1)


def build_cg_rain_bridge():
    W, H = 480, 270
    arr = dither_grad(W, H, (12, 16, 28), (30, 34, 48), seed=11)
    img = Image.fromarray(arr)
    dr = ImageDraw.Draw(img)

    # Distant misty pine mountain ridge silhouettes
    pts_far = [(0, 145)]
    for x in range(0, W + 20, 18):
        y = 112 + int(math.sin(x * 0.028) * 18 + math.cos(x * 0.07) * 8)
        pts_far.append((x, y))
    pts_far += [(W, 180), (0, 180)]
    dr.polygon(pts_far, fill=(20, 24, 36))

    # Priory Belltower silhouette on right hill & Oak Barrel Tavern on left terrace
    dr.rectangle([342, 62, 378, 148], fill=(16, 18, 28))
    dr.polygon([(338, 62), (360, 28), (382, 62)], fill=(14, 16, 24))
    dr.rectangle([356, 82, 364, 96], fill=(238, 174, 78))  # lit belltower lancet
    dr.rectangle([42, 92, 134, 152], fill=(20, 20, 28))
    dr.polygon([(34, 92), (88, 62), (142, 92)], fill=(16, 16, 22))
    for wx in (62, 84, 108):
        dr.rectangle([wx, 108, wx + 12, 124], fill=(246, 182, 76))

    # Greywater River surface (y=176..270)
    dr.rectangle([0, 176, W, H], fill=(14, 24, 34))
    # Stone Arched Bridge spanning center across the river!
    dr.rectangle([0, 148, W, 178], fill=(32, 30, 34))
    dr.polygon([(148, 150), (240, 134), (332, 150), (332, 178), (148, 178)], fill=(44, 42, 46))
    # Bridge arch opening revealing dark river underneath
    dr.pieslice([192, 154, 288, 220], 180, 360, fill=(14, 24, 34))
    # Bridge stone parapet & wrought-iron hanging lanterns
    dr.line([(148, 149), (240, 133), (332, 149)], fill=(78, 74, 72), width=3)
    for lx, ly in [(166, 144), (314, 144)]:
        dr.line([(lx, ly), (lx, ly - 24)], fill=(26, 24, 28), width=2)
        dr.rectangle([lx - 3, ly - 22, lx + 3, ly - 15], fill=(255, 208, 104))

    # Cloaked hooded silhouette standing near center of Stone Bridge in the rain
    dr.polygon([(233, 135), (240, 114), (247, 135)], fill=(10, 10, 14))
    dr.ellipse([236, 108, 244, 116], fill=(10, 10, 14))

    # Shimmering amber lantern reflections in dark river ripples
    rng = np.random.default_rng(19)
    for rx in (88, 166, 314, 360):
        for ry in range(182, 260, 4):
            w_r = max(2, int(14 - (ry - 182) * 0.12))
            off = int(rng.integers(-3, 4))
            dr.rectangle([rx - w_r + off, ry, rx + w_r + off, ry + 1], fill=(214, 146, 60))

    arr = np.array(img)
    arr = add_radial_glow(arr, 166, 126, 52, (255, 170, 68), 0.55)
    arr = add_radial_glow(arr, 314, 126, 52, (255, 170, 68), 0.55)
    arr = add_radial_glow(arr, 88, 116, 64, (240, 155, 64), 0.40)
    img = Image.fromarray(arr)
    add_rain_streaks(img, 240, seed=13)
    img.resize((960, 540), Image.Resampling.NEAREST).save(os.path.join(UI_DIR, "cg_rain_bridge.png"))


def build_cg_cellar_seal():
    W, H = 480, 270
    arr = dither_grad(W, H, (24, 18, 16), (44, 30, 24), seed=21)
    img = Image.fromarray(arr)
    dr = ImageDraw.Draw(img)

    # Heavy dark oak cellar table perspective
    dr.polygon([(0, 150), (480, 150), (480, 270), (0, 270)], fill=(58, 38, 26))
    for y in range(158, 270, 18):
        dr.line([(0, y), (480, y)], fill=(38, 24, 16), width=2)

    # Open aged parchment audit ledger with a raggedly sliced missing page!
    dr.polygon([(115, 128), (365, 128), (392, 232), (88, 232)], fill=(212, 194, 154))
    dr.line([(240, 128), (240, 232)], fill=(122, 102, 74), width=3)
    # Ink writing lines on left page
    for ly in range(144, 218, 10):
        dr.line([(128, ly), (224, ly)], fill=(72, 54, 38), width=2)
    # Clean knife-sliced cut gap on right page + crimson spilled wine stain
    dr.polygon([(246, 134), (350, 134), (362, 198), (246, 178)], fill=(184, 164, 126))
    dr.ellipse([282, 178, 354, 224], fill=(116, 26, 30))
    dr.ellipse([292, 186, 344, 216], fill=(146, 34, 38))
    # Cracked red wax audit seal & dropped brass guard cufflink
    dr.ellipse([190, 192, 220, 220], fill=(168, 38, 34))
    dr.ellipse([196, 198, 214, 214], fill=(134, 26, 24))
    dr.ellipse([392, 198, 412, 214], fill=(214, 172, 78))
    dr.ellipse([396, 201, 408, 211], fill=(244, 214, 122))

    # Tall melting beeswax candle on upper-left throwing warm golden light!
    dr.rectangle([62, 78, 84, 166], fill=(232, 216, 182))
    dr.ellipse([68, 52, 78, 76], fill=(255, 222, 114))
    dr.ellipse([71, 58, 75, 72], fill=(255, 250, 220))

    # Overturned silver-rimmed wine goblet on upper-right
    dr.polygon([(382, 106), (424, 120), (416, 152), (374, 138)], fill=(166, 170, 176))
    dr.ellipse([368, 108, 386, 140], fill=(92, 24, 28))

    arr = np.array(img)
    arr = add_radial_glow(arr, 73, 66, 160, (255, 172, 66), 0.65)
    arr = add_radial_glow(arr, 402, 206, 28, (255, 216, 112), 0.35)
    Image.fromarray(arr).resize((960, 540), Image.Resampling.NEAREST).save(os.path.join(UI_DIR, "cg_cellar_seal.png"))


def build_cg_solstice_dusk():
    W, H = 480, 270
    arr = dither_grad(W, H, (20, 26, 46), (138, 86, 62), seed=31)
    img = Image.fromarray(arr)
    dr = ImageDraw.Draw(img)

    # Low pale winter solstice sun dipping behind sea mist
    dr.ellipse([196, 120, 284, 208], fill=(244, 198, 126))
    # Eastern sea horizon & coastal cliffs
    dr.rectangle([0, 184, W, H], fill=(24, 34, 48))
    dr.polygon([(0, 198), (160, 166), (260, 178), (340, 146), (480, 156), (480, 270), (0, 270)], fill=(20, 22, 30))

    # Twin-spire St. Thomas Cathedral silhouette towering on the right cliff!
    dr.rectangle([324, 92, 428, 162], fill=(18, 20, 28))
    dr.rectangle([332, 58, 354, 152], fill=(16, 18, 26))
    dr.polygon([(330, 58), (343, 18), (356, 58)], fill=(14, 16, 22))
    dr.rectangle([396, 58, 418, 152], fill=(16, 18, 26))
    dr.polygon([(394, 58), (407, 18), (420, 58)], fill=(14, 16, 22))
    dr.ellipse([364, 98, 386, 120], fill=(246, 188, 88))  # glowing rose window

    # Distant lighthouse beam on left headland
    dr.rectangle([52, 134, 66, 186], fill=(18, 20, 26))
    dr.ellipse([54, 126, 64, 136], fill=(255, 226, 134))

    arr = np.array(img)
    arr = add_radial_glow(arr, 240, 162, 115, (255, 168, 88), 0.45)
    arr = add_radial_glow(arr, 375, 109, 44, (255, 188, 78), 0.50)
    arr = add_radial_glow(arr, 59, 131, 48, (255, 212, 108), 0.50)
    Image.fromarray(arr).resize((960, 540), Image.Resampling.NEAREST).save(os.path.join(UI_DIR, "cg_solstice_dusk.png"))


def main():
    build_cg_rain_bridge()
    build_cg_cellar_seal()
    build_cg_solstice_dusk()
    print("GENERATED ALL 3 ILLUSTRATED HD-2D PROLOGUE CG PLATES!")


if __name__ == "__main__":
    main()
