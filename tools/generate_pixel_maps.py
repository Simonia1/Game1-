#!/usr/bin/env python3
"""
Authentic 16-bit / 32-bit HD-2D Pixel-Art Cartography Renderer (Zero AI watercolor gloss!)
Native 342x192 pixel canvas -> 2x NEAREST integer upscale -> 684x384 crisp pixel-art maps
matching our 2x nearest-neighbor OctopathFrame brass UI seamlessly!

100% 1:1 coordinate synced to actual playable 3D Godot geometry:
  1. map_aldervale.png : 168m x 140m (X: -84..+84, Z: -74..+66) with all 11 districts,
     3 height tiers, skybridge catwalk, NW watchtower, walled graveyard, NE priory,
     east drawbridge, far-east plank bridge, south archway & orchard!
  2. map_sewer.png     : 88m x 76m (X: -44..+44, Z: -40..+36) with Far-West Smuggler Vault,
     Tavern Cellar, Central Collapsed Cistern Hall (pool + wooden walkways!), East Bypass Gallery,
     Under-River Tunnel, Graveyard Well, North Crypt & Priory Murder Wine Cellar! (Text-free!)
  3. map_province.png  : 5-Region Greywater Basin classic JRPG pixel-art overworld parchment map!
"""

import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw

OUT_DIR = "/Users/li/Desktop/Game1-/assets/ui"
DOC_DIR = "/Users/li/Desktop/Game1-/docs"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(DOC_DIR, exist_ok=True)

NW, NH = 342, 192  # Native crisp 16-bit pixel canvas (2x -> 684x384!)

# Strict 16-bit Antique Parchment & Sepia Ink Indexed Palette (Tactics Ogre / Octopath vibe)
PARCH_HI   = (224, 206, 168)
PARCH_MID  = (208, 188, 148)
PARCH_LO   = (186, 164, 124)
PARCH_DARK = (156, 134, 98)

GRASS_HI   = (146, 158, 102)
GRASS_MID  = (120, 134, 82)
GRASS_LO   = (92, 106, 66)

ROAD_HI    = (200, 182, 146)
ROAD_LO    = (174, 154, 118)
STONE_HI   = (164, 154, 136)
STONE_MID  = (132, 122, 106)
STONE_LO   = (94, 86, 74)

WOOD_HI    = (148, 102, 62)
WOOD_LO    = (102, 66, 38)
ROOF_RED   = (154, 68, 50)
ROOF_RED_D = (112, 46, 34)
ROOF_BLU   = (74, 88, 104)
ROOF_BLU_D = (50, 60, 74)
WALL_CREAM = (224, 212, 182)

WATER_HI   = (122, 160, 168)
WATER_MID  = (82, 122, 136)
WATER_DEEP = (56, 88, 104)
WATER_FOAM = (188, 208, 204)

PINE_HI    = (86, 114, 66)
PINE_LO    = (54, 78, 46)
AUT_HI     = (186, 118, 52)
AUT_LO     = (134, 74, 34)

INK_DARK   = (38, 26, 18)
INK_MID    = (74, 54, 38)

# Subterranean Blueprint Palette (Dark Slate Vellum)
SUB_BG_HI  = (68, 66, 62)
SUB_BG_LO  = (50, 48, 46)
SUB_FL_HI  = (182, 170, 144)
SUB_FL_LO  = (156, 144, 120)
SUB_WALL   = (96, 86, 74)

BAYER4 = np.array([
    [0,  8,  2, 10],
    [12, 4, 14,  6],
    [3, 11,  1,  9],
    [15, 7, 13,  5],
], dtype=np.float32) / 16.0


def make_pixel_parchment(seed: int = 10, dark: bool = False) -> Image.Image:
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:NH, 0:NW].astype(np.float32)
    # Low-frequency smooth paper variation
    gh, gw = 16, 26
    g = rng.uniform(0.0, 1.0, (gh, gw)).astype(np.float32)
    n_img = Image.fromarray((g * 255).astype(np.uint8)).resize((NW, NH), Image.Resampling.BILINEAR)
    val = np.asarray(n_img, dtype=np.float32) / 255.0

    # Gentle edge vignette
    nx = (xx - NW * 0.5) / (NW * 0.5)
    ny = (yy - NH * 0.5) / (NH * 0.5)
    vig = np.clip(nx * nx * 0.45 + ny * ny * 0.55, 0.0, 1.0)
    tone = np.clip(val * 0.55 + (1.0 - vig) * 0.55, 0.0, 1.0)

    # Bayer 4x4 ordered dithering into 4 crisp palette tones!
    bayer = np.tile(BAYER4, (NH // 4 + 1, NW // 4 + 1))[:NH, :NW]
    pal = [SUB_BG_LO, SUB_BG_HI, (78, 74, 68), (86, 82, 74)] if dark else [PARCH_DARK, PARCH_LO, PARCH_MID, PARCH_HI]
    idx = np.clip((tone * 3.0 + (bayer - 0.5) * 0.75).astype(np.int32), 0, 3)

    arr = np.zeros((NH, NW, 3), dtype=np.uint8)
    for i, col in enumerate(pal):
        arr[idx == i] = col

    img = Image.fromarray(arr, mode="RGB")
    draw = ImageDraw.Draw(img)

    # Crisp 1px pixel-art cartographic double border with corner rivets
    b_col = INK_DARK if not dark else (28, 24, 20)
    b_in  = INK_MID if not dark else (112, 102, 88)
    draw.rectangle([2, 2, NW - 3, NH - 3], outline=b_col)
    draw.rectangle([4, 4, NW - 5, NH - 5], outline=b_in)
    for x in range(12, NW - 10, 16):
        draw.point((x, 3), fill=b_in)
        draw.point((x, NH - 4), fill=b_in)
    for y in range(12, NH - 10, 16):
        draw.point((3, y), fill=b_in)
        draw.point((NW - 4, y), fill=b_in)
    return img


def dither_fill_rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col_a, col_b, ratio: float = 0.5) -> None:
    px = img.load()
    x0, x1 = max(5, min(x0, x1)), min(NW - 6, max(x0, x1))
    y0, y1 = max(5, min(y0, y1)), min(NH - 6, max(y0, y1))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = col_a if BAYER4[y & 3, x & 3] < ratio else col_b


def draw_pixel_compass(draw: ImageDraw.ImageDraw, cx: int, cy: int, light: bool = False) -> None:
    fg = INK_DARK if not light else (210, 196, 166)
    mid = INK_MID if not light else (142, 130, 110)
    hi = WALL_CREAM if not light else (164, 150, 124)
    draw.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], outline=mid)
    # Diagonals
    for dx, dy in [(-6, -6), (6, -6), (-6, 6), (6, 6)]:
        draw.line([(cx, cy), (cx + dx, cy + dy)], fill=mid)
    # Cardinal star spikes (split shaded!)
    for dx, dy in [(0, -1), (1, 0), (0, 1), (-1, 0)]:
        tip = (cx + dx * 13, cy + dy * 13)
        l = (cx - dy * 3, cy + dx * 3)
        r = (cx + dy * 3, cy - dx * 3)
        draw.polygon([(cx, cy), tip, l], fill=fg)
        draw.polygon([(cx, cy), tip, r], fill=hi, outline=fg)
    draw.rectangle([cx - 1, cy - 1, cx + 1, cy + 1], fill=ROOF_RED)


def stamp_tree(draw: ImageDraw.ImageDraw, x: int, y: int, autumn: bool = False) -> None:
    hi = AUT_HI if autumn else PINE_HI
    lo = AUT_LO if autumn else PINE_LO
    # Crisp 7x8 pixel RPG tree icon
    draw.line([(x, y + 1), (x, y + 3)], fill=WOOD_LO)
    draw.rectangle([x - 3, y - 3, x + 3, y + 1], fill=lo, outline=INK_DARK)
    draw.rectangle([x - 2, y - 4, x + 2, y - 1], fill=hi)
    draw.point((x - 1, y - 3), fill=PARCH_HI if autumn else GRASS_HI)


def stamp_house(draw: ImageDraw.ImageDraw, cx: int, cy: int, w: int = 9, h: int = 6, red: bool = True) -> None:
    rc = ROOF_RED if red else ROOF_BLU
    rd = ROOF_RED_D if red else ROOF_BLU_D
    x0, y0 = cx - w // 2, cy - h // 2
    x1, y1 = cx + w // 2, cy + h // 2
    # Shadow + cream wall + pitched roof
    draw.rectangle([x0 + 1, y0 + 2, x1 + 1, y1 + 1], fill=PARCH_DARK)
    draw.rectangle([x0, y0 + 2, x1, y1], fill=WALL_CREAM, outline=INK_DARK)
    draw.polygon([(x0 - 1, y0 + 2), (cx, y0 - 2), (x1 + 1, y0 + 2)], fill=rc, outline=INK_DARK)
    draw.line([(cx, y0 - 1), (x1, y0 + 2)], fill=rd)
    draw.point((cx, y0 + 4), fill=INK_DARK)


def stamp_tower(draw: ImageDraw.ImageDraw, cx: int, cy: int, spire: bool = False) -> None:
    # Crisp pixel Watchtower or Priory Belltower
    draw.rectangle([cx - 4, cy - 4, cx + 5, cy + 5], fill=PARCH_DARK)
    draw.rectangle([cx - 5, cy - 6, cx + 4, cy + 4], fill=STONE_HI, outline=INK_DARK)
    draw.rectangle([cx + 1, cy - 6, cx + 4, cy + 4], fill=STONE_MID)
    if spire:
        draw.polygon([(cx - 6, cy - 6), (cx - 1, cy - 15), (cx + 5, cy - 6)], fill=ROOF_BLU, outline=INK_DARK)
        draw.line([(cx - 1, cy - 15), (cx - 1, cy - 18)], fill=INK_DARK)
        draw.line([(cx - 3, cy - 17), (cx + 1, cy - 17)], fill=INK_DARK)
    else:
        draw.rectangle([cx - 6, cy - 9, cx + 5, cy - 6], fill=WOOD_HI, outline=INK_DARK)
        draw.polygon([(cx - 6, cy - 9), (cx, cy - 14), (cx + 5, cy - 9)], fill=ROOF_BLU, outline=INK_DARK)


def stamp_archway(draw: ImageDraw.ImageDraw, cx: int, cy: int, vertical: bool = False) -> None:
    if vertical:
        draw.rectangle([cx - 2, cy - 4, cx + 2, cy + 4], fill=STONE_HI, outline=INK_DARK)
        draw.rectangle([cx - 1, cy - 2, cx + 1, cy + 2], fill=ROAD_HI)
    else:
        draw.rectangle([cx - 5, cy - 2, cx + 5, cy + 2], fill=STONE_HI, outline=INK_DARK)
        draw.rectangle([cx - 2, cy - 1, cx + 2, cy + 2], fill=ROAD_HI)


def stamp_mountain(draw: ImageDraw.ImageDraw, cx: int, cy: int, w: int, h: int, seed_v: int = 1) -> None:
    # Organic hand-drawn jagged 16-bit pixel mountain ridge (NOT a straight triangle!)
    rng = random.Random(seed_v)
    left_pts = []
    right_pts = []
    ridge_pts = []
    steps = 6
    for i in range(steps + 1):
        t = i / float(steps)
        y = int(cy - h * (1.0 - t))
        jitter_l = rng.randint(-2, 2) if 0 < i < steps else 0
        jitter_r = rng.randint(-2, 2) if 0 < i < steps else 0
        jitter_m = rng.randint(-2, 2) if 0 < i < steps else 0
        lx = int(cx - (w * 0.52) * (t ** 0.88)) + jitter_l
        rx = int(cx + (w * 0.52) * (t ** 0.88)) + jitter_r
        mx = int(cx + (t * 2.5)) + jitter_m
        left_pts.append((lx, y))
        right_pts.append((rx, y))
        ridge_pts.append((mx, y))
    # Lit western slope + shaded eastern slope
    draw.polygon(left_pts + list(reversed(ridge_pts)), fill=PARCH_HI, outline=INK_DARK)
    draw.polygon(ridge_pts + list(reversed(right_pts)), fill=STONE_MID, outline=INK_DARK)
    # Subtle crag shadow spur on shaded slope
    for i in range(2, steps):
        draw.line([ridge_pts[i], (ridge_pts[i][0] + 4, ridge_pts[i][1] + 2)], fill=STONE_LO)
    # Jagged chalk/snow peak cap
    draw.polygon([left_pts[0], left_pts[2], (ridge_pts[2][0] - 1, ridge_pts[2][1] - 1), right_pts[1]], fill=WALL_CREAM)


# =============================================================================
# MAP 1: ALDERVALE 168m x 140m (EXACT 1:1 COORDINATES X:-84..+84, Z:-74..+66)
# =============================================================================
def build_aldervale_pixel_map() -> None:
    img = make_pixel_parchment(seed=101, dark=False)
    draw = ImageDraw.Draw(img)

    def to_px(wx: float, wz: float):
        return (int(((wx + 84.0) / 168.0) * (NW - 12)) + 6, int(((wz + 74.0) / 140.0) * (NH - 12)) + 6)

    # Dithered green valley meadows on North & South banks
    dither_fill_rect(img, *to_px(-82, -72), *to_px(82, -2), GRASS_MID, PARCH_MID, 0.38)
    dither_fill_rect(img, *to_px(-82, 5), *to_px(82, 64), GRASS_HI, PARCH_MID, 0.30)

    # Cobblestone Road Network (exact match to village_zone.gd!)
    def road(x0, z0, x1, z1):
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=ROAD_HI, outline=ROAD_LO)

    road(-3.6, -66, 3.6, 63)       # Main North-South Avenue
    road(-78, 8.8, 78, 14.0)       # Main East-West Town & Regional Highway
    road(-42, -16.4, 44, -11.6)    # North Cross Road
    road(-11, 5.0, 11, 19.5)       # Central Fountain Plaza
    road(3, 42.5, 41, 47.2)        # South Orchard Lane
    road(-46, 33.5, -2, 38.2)      # SW Pilgrim Camp Lane
    road(-58.5, 6.0, -53.5, 38.0)  # West Pier Link
    road(41.5, 4.5, 46.5, 25.0)    # East Drawbridge Approach
    road(45.5, -34.0, 50.5, -2.0)  # NE Cliff Trail
    road(63.5, -36.0, 68.5, 32.0)  # Far-East Plank Bridge Trail
    road(45.0, -24.2, 68.0, -19.8) # NE Cliff <-> Far-East Link

    # Greywater River (X:-84..+84, Z:-1.6..+4.6) with crisp 16-bit water shading & foam pixels
    r0 = to_px(-83.5, -1.6)
    r1 = to_px(83.5, 4.6)
    draw.rectangle([r0[0], r0[1], r1[0], r1[1]], fill=WATER_MID)
    draw.rectangle([r0[0], r0[1] + 2, r1[0], r1[1] - 2], fill=WATER_DEEP)
    draw.line([(r0[0], r0[1]), (r1[0], r0[1])], fill=INK_DARK)
    draw.line([(r0[0], r1[1]), (r1[0], r1[1])], fill=INK_DARK)
    rng = random.Random(17)
    for _ in range(36):
        rx = rng.randint(r0[0] + 4, r1[0] - 8)
        ry = rng.randint(r0[1] + 2, r1[1] - 2)
        draw.line([(rx, ry), (rx + rng.randint(2, 6), ry)], fill=WATER_FOAM)

    # 3-Tier Elevated Terraces (Tier 1 +1.4m & Tier 2 +2.8m with pixel retaining walls!)
    def terrace(x0, z0, x1, z1, tier2: bool = False):
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        col = STONE_HI if tier2 else ROAD_LO
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=col, outline=INK_DARK)
        # Retaining cliff shadow on south rim
        draw.rectangle([p0[0], p1[1] - 2, p1[0], p1[1]], fill=STONE_LO, outline=INK_DARK)

    terrace(-38, 8.5, -14, 25.5, False)    # West Tavern Terrace (+1.4m)
    terrace(-56, 10.0, -46, 22.0, False)   # West Smuggler Balcony (+1.4m)
    # Skybridge Catwalk connecting Tavern Terrace -> West Balcony!
    sb0, sb1 = to_px(-46, 13.5), to_px(-38, 16.5)
    draw.rectangle([sb0[0], sb0[1], sb1[0], sb1[1]], fill=WOOD_HI, outline=INK_DARK)

    terrace(-70, -46, -42, -16, False)     # NW Highland T1 (+1.4m)
    terrace(-68, -44, -52, -28, True)      # NW Watchtower Summit T2 (+2.8m!)

    terrace(16, -44, 44, -14, False)       # NE Priory Courtyard T1 (+1.4m)
    terrace(24, -42, 42, -26, True)        # NE Priory Belltower T2 (+2.8m!)

    # 4 River Crossings (Stone Bridge, West Barge Ferry, East Drawbridge, Far-East Plank Bridge!)
    for bx, col_b in [(0.0, STONE_HI), (44.0, WOOD_HI), (66.0, WOOD_LO)]:
        bp0, bp1 = to_px(bx - 2.2, -2.2), to_px(bx + 2.2, 5.2)
        draw.rectangle([bp0[0], bp0[1], bp1[0], bp1[1]], fill=col_b, outline=INK_DARK)
    # West Ferry dashed line + tiny boat
    fp0, fp1 = to_px(-56, -2.5), to_px(-56, 5.5)
    for y in range(fp0[1], fp1[1], 3):
        draw.point((fp0[0], y), fill=INK_DARK)
    draw.rectangle([fp0[0] - 2, (fp0[1] + fp1[1]) // 2 - 2, fp0[0] + 2, (fp0[1] + fp1[1]) // 2 + 2], fill=WOOD_HI, outline=INK_DARK)

    # Courtyard Walls (Graveyard, South Gate, South Orchard)
    gw0, gw1 = to_px(-36, -32), to_px(-14, -12)
    draw.line([(gw0[0], gw0[1]), (gw1[0], gw0[1])], fill=STONE_LO, width=2)
    draw.line([(gw0[0], gw0[1]), (gw0[0], gw1[1])], fill=STONE_LO, width=2)
    draw.line([(gw1[0], gw0[1]), (gw1[0], gw1[1])], fill=STONE_LO, width=2)
    sw0, sw1 = to_px(-10, 40), to_px(38, 40)
    draw.line([(sw0[0], sw0[1]), (sw1[0], sw1[1])], fill=STONE_LO, width=2)

    # 7 Stone Archways
    for ax, az, vert in [(0, 40, False), (0, -14, False), (0, -45, False), (-25, -12, False), (16, -20, True), (-70, 11.2, True), (72, 11.5, True)]:
        stamp_archway(draw, *to_px(ax, az), vert)

    # Miniature Pixel Architecture at Exact 3D Positions!
    # Central Fountain
    fx, fy = to_px(0, 12.2)
    draw.rectangle([fx - 3, fy - 3, fx + 3, fy + 3], fill=WATER_HI, outline=INK_DARK)
    draw.point((fx, fy), fill=WALL_CREAM)

    # Houses across all 11 districts
    for hx, hz, hw, hh, is_red in [
        (-8.2, 6.8, 8, 5, False), (8.5, 6.8, 8, 5, False),
        (11.5, 22.0, 8, 5, False), (-11.0, 26.5, 8, 5, False),
        (28.0, 49.0, 9, 6, True), (-11.0, 48.0, 8, 5, False),
        (-25.5, 12.2, 12, 7, True), (-32.8, 21.0, 9, 6, False), (-51.5, 12.5, 8, 5, False),
        (20.0, 14.2, 11, 7, True), (31.5, 14.5, 8, 5, False),
        (50.0, 28.0, 9, 6, False), (-31.5, -25.5, 7, 5, False),
        (38.0, -19.5, 8, 5, False), (19.5, -36.5, 8, 5, False),
        (-8.5, -6.5, 8, 5, False), (8.5, -7.0, 8, 5, False),
    ]:
        stamp_house(draw, *to_px(hx, hz), hw, hh, is_red)

    # Waterwheel icon beside East Mill
    wx, wy = to_px(16.2, 4.8)
    draw.rectangle([wx - 2, wy - 2, wx + 2, wy + 2], fill=WOOD_HI, outline=INK_DARK)

    # Pilgrim Camp Tents
    for tx, tz in [(-30, 34), (-21, 37.5), (-37, 31.5), (-35, 41.5), (-44, 36.5)]:
        px, py = to_px(tx, tz)
        draw.polygon([(px - 3, py + 2), (px, py - 2), (px + 3, py + 2)], fill=WALL_CREAM, outline=INK_DARK)

    # Graveyard Crosses
    for gx, gz in [(-20, -18), (-28, -17), (-29, -28), (-21, -26), (-25, -29)]:
        px, py = to_px(gx, gz)
        draw.line([(px, py - 2), (px, py + 2)], fill=INK_DARK)
        draw.line([(px - 1, py - 1), (px + 1, py - 1)], fill=INK_DARK)

    # Iconic Tall Landmarks: NW Watchtower & NE Priory Belltower!
    stamp_tower(draw, *to_px(-62.5, -37.5), spire=False)
    stamp_tower(draw, *to_px(34.5, -35.5), spire=True)

    # North Moon-Gate Sanctum Entrance
    mx, my = to_px(0, -65)
    draw.ellipse([mx - 4, my - 4, mx + 4, my + 4], fill=WATER_HI, outline=INK_DARK)

    # Crisp Pixel-Art Forest Clusters Framing Outer Valley & Northwood
    rng_t = random.Random(42)
    for x0, z0, x1, z1, cnt in [
        (-80, -70, -48, -50, 14), (-38, -68, -10, -38, 16), (10, -68, 42, -48, 12),
        (52, -66, 78, -26, 14), (-80, 20, -58, 58, 12), (62, 24, 80, 58, 10),
        (-28, 48, -16, 60, 6), (14, 52, 46, 62, 8),
    ]:
        pts = [(rng_t.uniform(x0, x1), rng_t.uniform(z0, z1)) for _ in range(cnt)]
        pts.sort(key=lambda p: p[1])
        for tx, tz in pts:
            stamp_tree(draw, *to_px(tx, tz), autumn=(rng_t.random() < 0.35))

    draw_pixel_compass(draw, 24, NH - 24, light=False)

    out_684 = img.resize((684, 384), Image.Resampling.NEAREST)
    out_684.save(os.path.join(OUT_DIR, "map_aldervale.png"))
    out_684.save(os.path.join(DOC_DIR, "map_aldervale_hd.png"))
    print("Saved 16-bit pixel map_aldervale.png (684x384)")


# =============================================================================
# MAP 2: EXPANDED 88m x 76m UNDERGROUND SEWER (EXACT 1:1 X:-44..+44, Z:-40..+36)
# =============================================================================
def build_sewer_pixel_map() -> None:
    img = make_pixel_parchment(seed=202, dark=True)
    draw = ImageDraw.Draw(img)

    def to_px(wx: float, wz: float):
        return (int(((wx + 44.0) / 88.0) * (NW - 12)) + 6, int(((wz + 40.0) / 76.0) * (NH - 12)) + 6)

    # Subtle diagonal bedrock hatching across underground dark vellum
    for i in range(-NH, NW + NH, 8):
        draw.line([(i, 5), (i + NH, NH - 5)], fill=(42, 40, 38))

    def room(x0, z0, x1, z1):
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        draw.rectangle([p0[0] - 2, p0[1] - 2, p1[0] + 2, p1[1] + 2], fill=SUB_WALL, outline=INK_DARK)
        dither_fill_rect(img, p0[0], p0[1], p1[0], p1[1], SUB_FL_HI, SUB_FL_LO, 0.55)

    # Exact 1:1 layout of ALL 8 chambers in our expanded 88x76 sewer_zone.gd!
    room(-41, 10, -24, 19)    # Far-West Smuggler Salt Vault (Buck + 5th Watchtower Ladder!)
    room(-24, 10, -15, 18)    # Tavern Cellar
    room(-22, 3, 36, 9)       # Main South East-West Drainage Conduit
    room(-11, -14, 11, 3)     # NEW Central Collapsed Cistern Hall (Hawk & Sparrow!)
    room(26, -22, 36, 10)     # NEW East Bypass Gallery (Pete / Orin!)
    room(-23, -22, -17, 10)   # West Under-River Tunnel -> Graveyard Dry Well
    room(-22, -23, 24, -17)   # North Crypt & Ossuary Corridor
    room(10, -29, 24, -16)    # NE Murder Wine Cellar

    # Overhead Greywater River translucent band (Z = -1.6 .. +4.6)
    ry0 = to_px(0, -1.6)[1]
    ry1 = to_px(0, 4.6)[1]
    dither_fill_rect(img, 6, ry0, NW - 7, ry1, WATER_MID, SUB_BG_HI, 0.35)
    for x in range(8, NW - 8, 6):
        draw.line([(x, ry0), (x + 2, ry0)], fill=WATER_HI)
        draw.line([(x, ry1), (x + 2, ry1)], fill=WATER_HI)

    # Glowing subterranean water channels & Central Cistern Pool!
    for x0, z0, x1, z1 in [
        (-21, 5.2, 34, 6.8), (-20.8, -16, -19.2, 6.0),
        (-5.2, -10.3, 5.2, -3.3), (30.2, -19, 31.8, 6.0),
    ]:
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=WATER_DEEP, outline=WATER_HI)

    # Wooden walkways framing the Central Cistern Pool!
    for x0, z0, x1, z1 in [
        (-8.4, -12.5, -5.2, -0.5), (5.2, -12.5, 8.4, -0.5),
        (-8.0, -3.2, 8.0, -0.5), (-8.0, -12.8, 8.0, -10.3),
    ]:
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=WOOD_HI, outline=WOOD_LO)

    # Tiny wine barrel icons in Vault, Tavern & Priory Cellars
    for bx, bz in [(-38.5, 12.2), (-31.0, 11.8), (-22.2, 16.5), (17.5, -27.2), (12.5, -27.2)]:
        px, py = to_px(bx, bz)
        draw.rectangle([px - 2, py - 1, px + 2, py + 1], fill=WOOD_LO, outline=INK_DARK)

    # Cracked 6-Skeleton Ossuary Wall zig-zag mark
    ox, oy = to_px(-8.0, -22.5)
    draw.line([(ox - 4, oy - 1), (ox - 1, oy + 2), (ox + 2, oy - 1), (ox + 5, oy + 2)], fill=INK_DARK)

    draw_pixel_compass(draw, NW - 22, NH - 22, light=True)

    out_684 = img.resize((684, 384), Image.Resampling.NEAREST)
    out_684.save(os.path.join(OUT_DIR, "map_sewer.png"))
    out_684.save(os.path.join(DOC_DIR, "map_sewer_hd.png"))
    print("Saved 16-bit pixel map_sewer.png (684x384)")


# =============================================================================
# MAP 3: 5-REGION GREYWATER BASIN CLASSIC JRPG PIXEL OVERWORLD MAP
# =============================================================================
def build_province_pixel_map() -> None:
    img = make_pixel_parchment(seed=303, dark=False)
    draw = ImageDraw.Draw(img)

    # Eastern Sea Bay with dithered water depth
    bay_poly = [(296, 72), (336, 62), (336, 186), (274, 186), (290, 148), (308, 124)]
    draw.polygon(bay_poly, fill=WATER_MID)
    draw.polygon([(310, 82), (336, 72), (336, 186), (292, 186)], fill=WATER_DEEP)
    draw.line([(296, 72), (308, 124), (290, 148), (274, 186)], fill=INK_DARK)
    for wx, wy in [(312, 100), (322, 118), (302, 146), (318, 162), (294, 174)]:
        draw.line([(wx, wy), (wx + 6, wy)], fill=WATER_FOAM)

    # Organic noise-shaped dithered green valley wash (no rectangular box edges!)
    px = img.load()
    for y in range(28, 174):
        for x in range(84, 266):
            dx = (x - 176.0) / 86.0
            dy = (y - 102.0) / 64.0
            wob = math.sin(x * 0.08) * 0.14 + math.cos(y * 0.11) * 0.14
            if dx * dx + dy * dy + wob < 0.92:
                if BAYER4[y & 3, x & 3] < 0.36:
                    px[x, y] = GRASS_HI

    # Western Mountain Range (White Stone Quarry Highlands) + Northern Foothills
    m_idx = 1
    for mx, my, mw, mh in [
        (30, 56, 40, 28), (58, 52, 46, 34), (86, 58, 38, 25), (108, 56, 32, 20),
        (26, 86, 40, 29), (74, 84, 38, 25), (34, 134, 42, 29), (66, 142, 40, 27),
        (96, 146, 34, 21), (26, 166, 38, 24),
        (140, 34, 30, 17), (166, 30, 32, 19), (194, 32, 30, 17), (218, 36, 26, 14),
    ]:
        stamp_mountain(draw, mx, my, mw, mh, seed_v=m_idx * 13)
        m_idx += 1

    # Winding Greywater River from Quarry -> Aldervale Silt Bend -> Greywater Port -> Sea Bay
    spine = [(44, 102), (72, 106), (102, 110), (134, 106), (171, 108), (206, 114), (246, 112), (276, 118), (306, 124)]
    draw.ellipse([156, 98, 186, 118], fill=WATER_MID, outline=INK_DARK)  # Aldervale Silt Bend!
    draw.line(spine, fill=INK_DARK, width=7, joint="curve")
    draw.line(spine, fill=WATER_MID, width=5, joint="curve")
    draw.line(spine, fill=WATER_DEEP, width=3, joint="curve")
    # Northwood tributary
    draw.line([(186, 48), (182, 74), (172, 98)], fill=WATER_MID, width=2)

    # Dashed Ancient Trade Roads
    def dashed(pts):
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            steps = max(2, int(math.hypot(x1 - x0, y1 - y0) / 4))
            for s in range(0, steps, 2):
                px = int(x0 + (x1 - x0) * (s / steps))
                py = int(y0 + (y1 - y0) * (s / steps))
                draw.rectangle([px, py, px + 1, py + 1], fill=INK_MID)

    dashed([(48, 110), (96, 124), (171, 108)])       # Quarry -> Aldervale
    dashed([(171, 108), (186, 48)])                  # Aldervale -> Northwood Priory
    dashed([(171, 108), (214, 124), (252, 114)])     # Aldervale -> Greywater Port
    dashed([(252, 114), (274, 82), (288, 50)])       # Greywater Port -> St. Thomas City

    # Forest Clusters around Northwood & River Valley
    rng_f = random.Random(77)
    for cx, cy, rx, ry, n in [
        (146, 66, 20, 14, 11), (206, 66, 18, 14, 10),
        (124, 88, 16, 10, 7), (220, 88, 16, 10, 7),
        (134, 142, 24, 12, 9), (222, 146, 22, 12, 8),
    ]:
        pts = [(cx + rng_f.uniform(-rx, rx), cy + rng_f.uniform(-ry, ry)) for _ in range(n)]
        pts.sort(key=lambda p: p[1])
        for tx, ty in pts:
            stamp_tree(draw, int(tx), int(ty), autumn=(rng_f.random() < 0.3))

    # --- 5 CRISP PIXEL SETTLEMENT ICONS ---
    # 1. White Stone Quarry (48, 110)
    draw.rectangle([42, 104, 54, 114], fill=STONE_LO, outline=INK_DARK)
    draw.rectangle([45, 107, 51, 114], fill=INK_DARK)
    stamp_house(draw, 58, 114, 7, 5, False)

    # 2. Aldervale (171, 108)
    stamp_house(draw, 163, 114, 8, 5, True)
    stamp_house(draw, 179, 114, 8, 5, True)
    stamp_house(draw, 171, 98, 7, 5, False)

    # 3. Northwood Old Priory (186, 48)
    stamp_tower(draw, 186, 50, spire=True)

    # 4. Greywater Port (252, 114)
    stamp_house(draw, 244, 104, 9, 6, False)
    stamp_house(draw, 258, 104, 8, 5, True)
    stamp_house(draw, 252, 126, 9, 5, False)
    draw.rectangle([244, 114, 254, 117], fill=WOOD_HI, outline=INK_DARK)

    # 5. St. Thomas Cathedral City (288, 50)
    draw.rectangle([272, 44, 304, 58], fill=STONE_MID, outline=INK_DARK)
    draw.rectangle([274, 46, 302, 56], fill=WALL_CREAM, outline=INK_DARK)
    stamp_tower(draw, 282, 44, spire=True)
    stamp_tower(draw, 294, 44, spire=True)

    # Compass Rose + Mileage Scale Bar
    draw_pixel_compass(draw, 26, NH - 26, light=False)
    draw.rectangle([50, NH - 16, 104, NH - 12], fill=WALL_CREAM, outline=INK_DARK)
    draw.rectangle([50, NH - 16, 68, NH - 12], fill=INK_DARK)
    draw.rectangle([86, NH - 16, 104, NH - 12], fill=INK_DARK)

    out_684 = img.resize((684, 384), Image.Resampling.NEAREST)
    out_684.save(os.path.join(OUT_DIR, "map_province.png"))
    out_684.save(os.path.join(DOC_DIR, "map_province_hd.png"))
    print("Saved 16-bit pixel map_province.png (684x384)")


if __name__ == "__main__":
    build_aldervale_pixel_map()
    build_sewer_pixel_map()
    build_province_pixel_map()
