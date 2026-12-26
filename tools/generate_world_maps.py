#!/usr/bin/env python3
"""
Generate authentic hand-drawn antique parchment cartography maps for Godot [M] Map Menu:
  1. assets/ui/map_aldervale.png  (684x384, exact 1:1 mapping for X:-48..+48, Z:-43..+39)
  2. assets/ui/map_sewer.png      (684x384, exact 1:1 mapping for X:-28..+28, Z:-32..+20)
  3. assets/ui/map_province.png   (684x384, full 5-region Greywater Basin cartography)
Style: Octopath / Pentiment / Witcher hand-inked parchment with watercolor washes,
crosshatching, illustrated miniature architecture, mountain peaks, forests & compass rose.
"""

import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = "/Users/li/Desktop/Game1-/assets/ui"
os.makedirs(OUT_DIR, exist_ok=True)
W, H = 684, 384

# Palette (aged ink & muted watercolor)
INK = (44, 31, 21, 255)
INK_SOFT = (86, 65, 46, 220)
INK_FAINT = (118, 95, 70, 140)
ROOF_RED = (146, 66, 48, 255)
ROOF_SLATE = (74, 82, 92, 255)
WALL_CREAM = (214, 198, 165, 255)
WALL_SHADE = (166, 148, 118, 255)
WOOD = (122, 86, 52, 255)
WATER_DEEP = (76, 114, 128, 255)
WATER_MID = (104, 142, 152, 255)
WATER_EDGE = (144, 170, 168, 255)
ROAD_FILL = (206, 186, 145, 255)
TERRACE_FILL = (182, 160, 122, 255)
TREE_PINE = (72, 102, 68, 255)
TREE_PINE_HI = (98, 128, 84, 255)
TREE_AUTUMN = (164, 106, 54, 255)
TREE_AUTUMN_HI = (196, 138, 72, 255)
GRASS_WASH = (162, 174, 124, 110)
MTN_LIGHT = (196, 178, 144, 255)
MTN_SHADE = (126, 108, 84, 255)


def make_parchment(w: int, h: int, seed: int = 101, dark_mode: bool = False) -> Image.Image:
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Multi-octave smooth noise for authentic paper fiber & tea staining
    noise = np.zeros((h, w), dtype=np.float32)
    for freq, amp in [(8, 0.45), (20, 0.28), (48, 0.16), (110, 0.11)]:
        gh = max(2, h // freq + 2)
        gw = max(2, w // freq + 2)
        grid = rng.uniform(-1.0, 1.0, (gh, gw)).astype(np.float32)
        im_n = Image.fromarray(((grid + 1.0) * 127.5).astype(np.uint8)).resize((w, h), Image.Resampling.BILINEAR)
        noise += (np.asarray(im_n, dtype=np.float32) / 127.5 - 1.0) * amp

    # Vignette darkening along map edges
    nx = (xx - w * 0.5) / (w * 0.5)
    ny = (yy - h * 0.5) / (h * 0.5)
    vig = np.clip(nx * nx * 0.65 + ny * ny * 0.75, 0.0, 1.4)

    if dark_mode:
        # Subterranean architectural vellum / slate parchment
        r = 162 - vig * 34 + noise * 14
        g = 154 - vig * 32 + noise * 13
        b = 136 - vig * 28 + noise * 12
    else:
        # Warm hand-aged antique parchment
        r = 228 - vig * 34 + noise * 15
        g = 212 - vig * 36 + noise * 14
        b = 176 - vig * 38 + noise * 13

    # Fine paper fiber grain
    grain = rng.normal(0.0, 2.8, (h, w)).astype(np.float32)
    arr = np.stack([
        np.clip(r + grain, 0, 255),
        np.clip(g + grain, 0, 255),
        np.clip(b + grain, 0, 255),
        np.full((h, w), 255, dtype=np.float32),
    ], axis=-1).astype(np.uint8)

    img = Image.fromarray(arr, mode="RGBA")
    draw = ImageDraw.Draw(img, "RGBA")

    # Subtle rhumb / cartographic latitude-longitude hairlines
    for x in range(86, w, 114):
        draw.line([(x, 10), (x, h - 10)], fill=(120, 96, 68, 34), width=1)
    for y in range(64, h, 96):
        draw.line([(10, y), (w - 10, y)], fill=(120, 96, 68, 34), width=1)

    # Double hand-inked cartographic frame with tick marks
    draw.rectangle([4, 4, w - 5, h - 5], outline=INK_SOFT, width=2)
    draw.rectangle([9, 9, w - 10, h - 10], outline=INK_FAINT, width=1)
    for x in range(24, w - 20, 28):
        draw.line([(x, 4), (x, 9)], fill=INK_SOFT, width=1)
        draw.line([(x, h - 10), (x, h - 5)], fill=INK_SOFT, width=1)
    for y in range(24, h - 20, 28):
        draw.line([(4, y), (9, y)], fill=INK_SOFT, width=1)
        draw.line([(w - 10, y), (w - 5, y)], fill=INK_SOFT, width=1)

    return img


def draw_compass_rose(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int = 24) -> None:
    # Outer engraved ring
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=INK_SOFT, width=1)
    draw.ellipse([cx - r + 3, cy - r + 3, cx + r - 3, cy + r - 3], outline=INK_FAINT, width=1)
    # 4 minor diagonal points
    for ang in [45, 135, 225, 315]:
        rad = math.radians(ang)
        px = cx + int(math.cos(rad) * (r * 0.68))
        py = cy + int(math.sin(rad) * (r * 0.68))
        draw.line([(cx, cy), (px, py)], fill=INK_SOFT, width=1)
    # 4 cardinal star points (split light/dark like real copperplate maps!)
    dirs = [(0, -1), (1, 0), (0, 1), (-1, 0)]
    for dx, dy in dirs:
        tip = (cx + dx * (r + 5), cy + dy * (r + 5))
        left = (cx - dy * 5, cy + dx * 5)
        right = (cx + dy * 5, cy - dx * 5)
        draw.polygon([(cx, cy), tip, left], fill=INK, outline=INK)
        draw.polygon([(cx, cy), tip, right], fill=WALL_CREAM, outline=INK)
    # Tiny N arrow tip accent
    draw.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=ROOF_RED, outline=INK)


def draw_tree(draw: ImageDraw.ImageDraw, x: int, y: int, scale: float = 1.0, autumn: bool = False) -> None:
    r = max(3, int(6 * scale))
    # Soft drop shadow
    draw.ellipse([x - r + 2, y - r // 2 + 2, x + r + 3, y + r // 2 + 4], fill=(90, 74, 52, 70))
    # Trunk
    draw.line([(x, y), (x, y + int(4 * scale))], fill=WOOD, width=max(1, int(2 * scale)))
    c_main = TREE_AUTUMN if autumn else TREE_PINE
    c_hi = TREE_AUTUMN_HI if autumn else TREE_PINE_HI
    # Leafy canopy puffs
    draw.ellipse([x - r, y - r - 2, x + r, y + r // 2], fill=c_main, outline=INK)
    draw.ellipse([x - r + 2, y - r, x + r // 2, y - 1], fill=c_hi)


def draw_mountain(draw: ImageDraw.ImageDraw, cx: int, cy: int, w: int, h: int) -> None:
    top = (cx, cy - h)
    left = (cx - w // 2, cy)
    right = (cx + w // 2, cy)
    ridge = (cx + int(w * 0.06), cy)
    # Lit western slope + shaded eastern slope (classic Tolkien/hand-drawn cartography)
    draw.polygon([top, left, ridge], fill=MTN_LIGHT, outline=INK)
    draw.polygon([top, ridge, right], fill=MTN_SHADE, outline=INK)
    # Hatching lines on shaded slope
    for i in range(1, 5):
        t = i / 5.0
        sx = int(top[0] + (ridge[0] - top[0]) * t)
        sy = int(top[1] + (ridge[1] - top[1]) * t)
        ex = int(top[0] + (right[0] - top[0]) * t)
        ey = int(top[1] + (right[1] - top[1]) * t)
        draw.line([(sx, sy), (ex, ey)], fill=INK_SOFT, width=1)


def draw_house_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, w: int = 18, h: int = 12, roof_col=ROOF_RED) -> None:
    # Tiny hand-drawn miniature pitched-roof house
    x0, y0 = cx - w // 2, cy - h // 2
    x1, y1 = cx + w // 2, cy + h // 2
    draw.rectangle([x0 + 2, y0 + 4, x1 + 2, y1 + 3], fill=(80, 62, 42, 80))  # shadow
    draw.rectangle([x0, y0 + 3, x1, y1], fill=WALL_CREAM, outline=INK)
    draw.polygon([(x0 - 2, y0 + 4), (cx, y0 - 4), (x1 + 2, y0 + 4)], fill=roof_col, outline=INK)
    # Tiny window dot
    draw.rectangle([cx - 2, y0 + 6, cx + 1, y0 + 9], fill=INK_SOFT)


def draw_belltower_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int) -> None:
    # Tall stone priory chapel with belltower spire
    draw.rectangle([cx - 10, cy - 2, cx + 12, cy + 12], fill=(80, 62, 42, 75))
    draw.rectangle([cx - 12, cy - 4, cx + 10, cy + 10], fill=WALL_CREAM, outline=INK)
    draw.polygon([(cx - 14, cy - 4), (cx - 1, cy - 11), (cx + 12, cy - 4)], fill=ROOF_SLATE, outline=INK)
    # Belltower spire
    draw.rectangle([cx - 5, cy - 22, cx + 5, cy - 4], fill=WALL_CREAM, outline=INK)
    draw.polygon([(cx - 7, cy - 22), (cx, cy - 33), (cx + 7, cy - 22)], fill=ROOF_SLATE, outline=INK)
    draw.line([(cx, cy - 33), (cx, cy - 38)], fill=INK, width=1)
    draw.line([(cx - 3, cy - 36), (cx + 3, cy - 36)], fill=INK, width=1)


def draw_tent_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int) -> None:
    draw.polygon([(cx - 7, cy + 4), (cx, cy - 5), (cx + 7, cy + 4)], fill=(198, 174, 134, 255), outline=INK)
    draw.line([(cx, cy - 5), (cx + 1, cy + 4)], fill=INK_SOFT, width=1)


def draw_stone_bridge(draw: ImageDraw.ImageDraw, cx: int, y0: int, y1: int, half_w: int = 11) -> None:
    draw.rectangle([cx - half_w - 2, y0, cx + half_w + 2, y1], fill=(154, 138, 114, 255), outline=INK)
    # Parapet walls
    draw.rectangle([cx - half_w - 2, y0, cx - half_w + 1, y1], fill=(116, 102, 82, 255), outline=INK)
    draw.rectangle([cx + half_w - 1, y0, cx + half_w + 2, y1], fill=(116, 102, 82, 255), outline=INK)
    for y in range(y0 + 5, y1 - 2, 6):
        draw.line([(cx - half_w + 1, y), (cx + half_w - 1, y)], fill=INK_FAINT, width=1)


def draw_water_ripples(draw: ImageDraw.ImageDraw, x0: int, x1: int, y0: int, y1: int, seed: int = 7) -> None:
    rng = random.Random(seed)
    for _ in range(38):
        rx = rng.randint(x0 + 8, x1 - 18)
        ry = rng.randint(y0 + 4, y1 - 4)
        rl = rng.randint(8, 22)
        draw.line([(rx, ry), (rx + rl, ry)], fill=(214, 228, 224, 135), width=1)


def draw_terrace_block(draw: ImageDraw.ImageDraw, rect, label_hint=None) -> None:
    x0, y0, x1, y1 = rect
    # Retaining wall drop shadow & masonry hatching on south/east edge
    draw.rectangle([x0 + 3, y0 + 5, x1 + 4, y1 + 6], fill=(92, 74, 54, 110))
    draw.rectangle([x0, y0, x1, y1], fill=TERRACE_FILL, outline=INK, width=2)
    draw.rectangle([x0, y1 - 5, x1, y1], fill=WALL_SHADE, outline=INK)
    for bx in range(x0 + 8, x1 - 4, 10):
        draw.line([(bx, y1 - 5), (bx, y1)], fill=INK_SOFT, width=1)
    # Stone stair steps visual accents
    draw.rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 7], outline=INK_FAINT, width=1)


# =============================================================================
# MAP 1: ALDERVALE SURFACE (EXACT 1:1 COORDINATES X: -48..+48, Z: -43..+39)
# =============================================================================
def build_aldervale_map() -> None:
    img = make_parchment(W, H, seed=2026, dark_mode=False)
    draw = ImageDraw.Draw(img, "RGBA")

    def to_px(wx: float, wz: float):
        return (int(((wx + 48.0) / 96.0) * W), int(((wz + 43.0) / 82.0) * H))

    # Soft watercolor meadow washes
    for cx, cy, rx, ry in [(120, 310, 110, 55), (560, 290, 105, 65), (160, 85, 135, 65), (530, 85, 130, 60)]:
        draw.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=GRASS_WASH)

    # Winding stone roads & central cobblestone plaza
    def road_rect(x0, z0, x1, z1):
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=ROAD_FILL, outline=INK_FAINT)

    road_rect(-3.0, -39.0, 3.0, 34.5)      # Main North-South Road
    road_rect(-41.0, 9.8, 37.5, 13.8)      # South East-West Avenue
    road_rect(-28.0, -16.0, 22.0, -12.5)   # North Bank Graveyard-Priory Road
    road_rect(34.5, -22.0, 37.5, 22.0)     # East Bank Footpath
    road_rect(-42.5, 6.0, -39.5, 28.0)     # West Dock Link
    road_rect(-10.0, 5.2, 10.0, 17.8)      # Central Plaza

    # Greywater River (organic slightly curved hand-drawn banks around Z=-1.6..+4.6)
    top_pts = []
    bot_pts = []
    for i in range(49):
        wx = -48.0 + i * 2.0
        wobble = math.sin(wx * 0.09) * 0.45
        top_pts.append(to_px(wx, -1.6 + wobble))
        bot_pts.append(to_px(wx, 4.6 + wobble))
    poly = top_pts + list(reversed(bot_pts))
    draw.polygon(poly, fill=WATER_MID)
    # Deeper center channel
    mid_top = [(x, y + 6) for (x, y) in top_pts]
    mid_bot = [(x, y - 6) for (x, y) in bot_pts]
    draw.polygon(mid_top + list(reversed(mid_bot)), fill=WATER_DEEP)
    draw.line(top_pts, fill=INK, width=2)
    draw.line(bot_pts, fill=INK, width=2)
    draw_water_ripples(draw, 14, W - 14, top_pts[0][1], bot_pts[0][1], seed=11)

    # Bridges & West Smuggler Ferry
    bc = to_px(0.0, 1.5)
    r_top_y = to_px(0.0, -2.5)[1]
    r_bot_y = to_px(0.0, 5.5)[1]
    draw_stone_bridge(draw, bc[0], r_top_y, r_bot_y, half_w=12)

    eb = to_px(36.0, 1.5)
    draw.rectangle([eb[0] - 8, r_top_y + 2, eb[0] + 8, r_bot_y - 2], fill=WOOD, outline=INK)
    for y in range(r_top_y + 5, r_bot_y - 3, 4):
        draw.line([(eb[0] - 8, y), (eb[0] + 8, y)], fill=INK, width=1)

    # West Smuggler Pier + Dashed Ferry Crossing Line + Mini Barge
    fp0 = to_px(-41.0, 5.2)
    fp1 = to_px(-41.0, -2.8)
    for y in range(fp1[1], fp0[1], 7):
        draw.line([(fp0[0], y), (fp0[0], min(fp0[1], y + 4))], fill=INK, width=2)
    # Mini boat
    bx, by = to_px(-41.0, 1.5)
    draw.polygon([(bx - 4, by - 7), (bx + 4, by - 7), (bx + 6, by), (bx + 4, by + 7), (bx - 4, by + 7), (bx - 6, by)], fill=WOOD, outline=INK)

    # Elevated Terraces (West Tavern Terrace & NE Priory Terrace)
    wt0, wt1 = to_px(-36.0, 8.5), to_px(-14.0, 24.5)
    draw_terrace_block(draw, (wt0[0], wt0[1], wt1[0], wt1[1]))

    pt0, pt1 = to_px(14.0, -31.0), to_px(33.0, -13.0)
    draw_terrace_block(draw, (pt0[0], pt0[1], pt1[0], pt1[1]))

    # Illustrated Miniature Landmarks at Exact World Coordinates!
    # Central Fountain
    fx, fy = to_px(0.0, 11.2)
    draw.ellipse([fx - 9, fy - 7, fx + 9, fy + 7], fill=WATER_EDGE, outline=INK, width=2)
    draw.ellipse([fx - 4, fy - 3, fx + 4, fy + 3], fill=WALL_CREAM, outline=INK)

    # Plaza Houses
    draw_house_icon(draw, *to_px(-7.6, 6.8), 16, 11, ROOF_SLATE)
    draw_house_icon(draw, *to_px(8.2, 6.8), 16, 11, ROOF_SLATE)

    # West Terrace: Oak Barrel Tavern & Parish Hall
    draw_house_icon(draw, *to_px(-25.5, 12.2), 26, 14, ROOF_RED)
    draw_house_icon(draw, *to_px(-31.5, 20.0), 18, 12, ROOF_SLATE)

    # South-West Pilgrim Tents
    for tx, tz in [(-29.0, 31.0), (-20.5, 32.5), (-34.5, 28.0)]:
        draw_tent_icon(draw, *to_px(tx, tz))

    # East Mill + Waterwheel
    mx, my = to_px(18.5, 12.2)
    draw_house_icon(draw, mx, my, 24, 14, ROOF_RED)
    wx, wy = to_px(15.2, 5.2)
    draw.ellipse([wx - 6, wy - 6, wx + 6, wy + 6], fill=WOOD, outline=INK)
    draw.line([(wx - 6, wy), (wx + 6, wy)], fill=INK, width=1)
    draw.line([(wx, wy - 6), (wx, wy + 6)], fill=INK, width=1)

    # East Riverbend Midwife Agnes Cottage
    draw_house_icon(draw, *to_px(29.0, 24.0), 18, 12, (118, 128, 86, 255))

    # North-West Graveyard Crosses + Dry Well + Shack
    draw_house_icon(draw, *to_px(-34.5, -16.5), 14, 10, ROOF_SLATE)
    for gx, gz in [(-19.5, -10.0), (-26.5, -10.5), (-27.5, -18.5), (-19.0, -20.0), (-23.5, -22.5)]:
        px, py = to_px(gx, gz)
        draw.line([(px, py - 4), (px, py + 3)], fill=INK, width=1)
        draw.line([(px - 3, py - 2), (px + 3, py - 2)], fill=INK, width=1)

    # North-East Priory Belltower & Residence
    draw_belltower_icon(draw, *to_px(24.0, -22.5))
    draw_house_icon(draw, *to_px(29.5, -17.5), 16, 11, ROOF_SLATE)

    # North Moon-Gate Archway
    nx, ny = to_px(0.0, -36.5)
    draw.arc([nx - 14, ny - 10, nx + 14, ny + 12], 180, 360, fill=INK, width=3)
    draw.ellipse([nx - 5, ny - 5, nx + 5, ny + 5], fill=(112, 186, 204, 220), outline=INK)

    # Lush Hand-Drawn Forest Clusters Framing the Valley
    rng = random.Random(42)
    forest_zones = [
        (-44, -40, -16, -26, 26),  # NW woods
        (-13, -40, -5, -24, 14),   # North-left grove
        (6, -40, 14, -24, 14),     # North-right grove
        (36, -39, 45, -10, 22),    # NE woods
        (-46, 14, -39, 36, 14),    # SW fringe
        (39, 10, 46, 35, 16),      # SE woods
        (-14, 22, -6, 36, 10),     # South-left pines
        (7, 22, 22, 36, 14),       # South-right woods
    ]
    for x0, z0, x1, z1, count in forest_zones:
        pts = [(rng.uniform(x0, x1), rng.uniform(z0, z1)) for _ in range(count)]
        pts.sort(key=lambda p: p[1])
        for tx, tz in pts:
            draw_tree(draw, *to_px(tx, tz), scale=rng.uniform(0.85, 1.25), autumn=(rng.random() < 0.35))

    # Compass Rose in Bottom-Left open margin
    draw_compass_rose(draw, 54, H - 54, r=24)

    img.save(os.path.join(OUT_DIR, "map_aldervale.png"))
    print("Saved map_aldervale.png")


# =============================================================================
# MAP 2: UNDERGROUND SEWER NETWORK (EXACT 1:1 X:-28..+28, Z:-32..+20)
# =============================================================================
def build_sewer_map() -> None:
    img = make_parchment(W, H, seed=3033, dark_mode=True)
    draw = ImageDraw.Draw(img, "RGBA")

    # Crosshatch subterranean rock background
    for i in range(-H, W + H, 14):
        draw.line([(i, 12), (i + H, H - 12)], fill=(72, 64, 54, 48), width=1)

    def to_px(wx: float, wz: float):
        return (int(((wx + 28.0) / 56.0) * W), int(((wz + 32.0) / 52.0) * H))

    def chamber(x0, z0, x1, z1, fill_col=(198, 186, 158, 255)):
        p0, p1 = to_px(x0, z0), to_px(x1, z1)
        # Thick carved stone wall outline
        draw.rectangle([p0[0] - 5, p0[1] - 5, p1[0] + 5, p1[1] + 5], fill=(82, 74, 64, 255), outline=INK, width=2)
        draw.rectangle([p0[0], p0[1], p1[0], p1[1]], fill=fill_col, outline=INK, width=1)
        # Subtle stone floor grid lines
        for gx in range(p0[0] + 14, p1[0], 16):
            draw.line([(gx, p0[1]), (gx, p1[1])], fill=(138, 126, 106, 85), width=1)
        for gy in range(p0[1] + 14, p1[1], 16):
            draw.line([(p0[0], gy), (p1[0], gy)], fill=(138, 126, 106, 85), width=1)

    # Carve all interconnected underground chambers & vaulted conduits
    chamber(-24, 10, -15, 18)   # Tavern Cellar
    chamber(-22, 3, 26, 9)      # South East-West Conduit
    chamber(-23, -22, -17, 10)  # Under-River North-South Passage
    chamber(-22, -23, 21, -17)  # North Crypt & Ossuary Corridor
    chamber(10, -29, 21, -16)   # Murder Wine Cellar

    # Subterranean water drainage channels running down center of tunnels
    c1a, c1b = to_px(-20.5, 5.2), to_px(24.0, 6.8)
    draw.rectangle([c1a[0], c1a[1], c1b[0], c1b[1]], fill=WATER_DEEP, outline=INK_SOFT)
    c2a, c2b = to_px(-20.8, -15.0), to_px(-19.2, 6.0)
    draw.rectangle([c2a[0], c2a[1], c2b[0], c2b[1]], fill=WATER_DEEP, outline=INK_SOFT)

    # Ghost overlay of Greywater River flowing overhead (dashed ink lines)
    ry0 = to_px(0, -1.6)[1]
    ry1 = to_px(0, 4.6)[1]
    draw.rectangle([14, ry0, W - 14, ry1], fill=(76, 114, 128, 52))
    for x in range(18, W - 18, 14):
        draw.line([(x, ry0), (x + 8, ry0)], fill=(54, 88, 104, 150), width=1)
        draw.line([(x, ry1), (x + 8, ry1)], fill=(54, 88, 104, 150), width=1)

    # Wine Barrel icons in Tavern & Murder Wine Cellars
    for bx, bz in [(-22.2, 15.8), (17.5, -27.0), (12.5, -27.0)]:
        px, py = to_px(bx, bz)
        draw.ellipse([px - 6, py - 4, px + 6, py + 4], fill=WOOD, outline=INK)

    # Cracked Ossuary Wall mark at (-8, -22.2)
    ox, oy = to_px(-8.0, -22.5)
    draw.line([(ox - 10, oy - 2), (ox - 3, oy + 4), (ox + 4, oy - 3), (ox + 11, oy + 3)], fill=INK, width=2)

    draw_compass_rose(draw, W - 54, H - 54, r=22)
    img.save(os.path.join(OUT_DIR, "map_sewer.png"))
    print("Saved map_sewer.png")


# =============================================================================
# MAP 3: 5-REGION GREYWATER BASIN CARTOGRAPHY (ANTIQUE WORLD MAP!)
# =============================================================================
def build_province_map() -> None:
    img = make_parchment(W, H, seed=4044, dark_mode=False)
    draw = ImageDraw.Draw(img, "RGBA")

    # Eastern bay / sea wash in far right corner
    bay_poly = [(605, 180), (674, 165), (674, 374), (560, 374), (585, 300), (618, 250)]
    draw.polygon(bay_poly, fill=WATER_MID)
    draw.line([(605, 180), (618, 250), (585, 300), (560, 374)], fill=INK_SOFT, width=2)
    draw_water_ripples(draw, 580, 670, 210, 365, seed=99)

    # Soft valley terrain washes
    draw.ellipse([230, 120, 440, 290], fill=GRASS_WASH)
    draw.ellipse([260, 40, 430, 155], fill=(138, 156, 114, 110))

    # Western Mountain Range (White Stone Quarry highlands!)
    mtns = [
        (52, 130, 64, 52), (96, 122, 74, 62), (146, 132, 62, 48), (192, 126, 56, 42),
        (46, 188, 66, 54), (138, 182, 58, 44), (62, 266, 72, 56), (118, 278, 68, 52),
        (174, 286, 58, 40), (42, 326, 70, 48),
        # Northern foothills behind Priory
        (268, 66, 48, 30), (314, 58, 54, 34), (368, 62, 52, 32), (416, 68, 44, 28),
    ]
    for mx, my, mw, mh in mtns:
        draw_mountain(draw, mx, my, mw, mh)

    # Winding Greywater River from West Mountain Quarry -> Aldervale Silt Bend -> Greywater Port -> Eastern Bay
    river_spine = [
        (82, 198), (130, 206), (185, 214), (240, 210), (295, 204),
        (340, 214), (385, 222), (435, 214), (490, 210), (545, 218), (612, 232),
    ]
    # Draw wide silt bend at Aldervale (315..365)
    draw.ellipse([306, 194, 374, 232], fill=WATER_MID, outline=INK_SOFT, width=2)
    for w_px, col in [(16, INK_SOFT), (13, WATER_MID), (7, WATER_DEEP)]:
        draw.line(river_spine, fill=col, width=w_px, joint="curve")
    # Small tributary flowing down from Northwood mountains into Aldervale
    trib = [(338, 95), (344, 140), (336, 175), (340, 204)]
    draw.line(trib, fill=WATER_MID, width=5, joint="curve")

    # Dashed Ancient Trade Roads connecting all 5 regions
    def dashed_road(pts):
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            dist = math.hypot(x1 - x0, y1 - y0)
            steps = max(2, int(dist / 9))
            for s in range(0, steps, 2):
                t0 = s / steps
                t1 = min(1.0, (s + 1) / steps)
                draw.line([
                    (int(x0 + (x1 - x0) * t0), int(y0 + (y1 - y0) * t0)),
                    (int(x0 + (x1 - x0) * t1), int(y0 + (y1 - y0) * t1)),
                ], fill=INK_SOFT, width=2)

    dashed_road([(102, 208), (175, 238), (260, 236), (340, 212)])  # Quarry -> Aldervale
    dashed_road([(340, 212), (340, 102)])                          # Aldervale -> Northwood Priory
    dashed_road([(340, 212), (415, 236), (490, 210)])              # Aldervale -> Greywater Port
    dashed_road([(490, 210), (540, 168), (595, 132)])              # Greywater Port -> St. Thomas City

    # Forest Clusters around Northwood & Riverbanks
    rng = random.Random(88)
    for cx, cy, rx, ry, n in [
        (300, 128, 36, 26, 16), (382, 130, 38, 26, 16),
        (248, 170, 30, 20, 10), (430, 168, 32, 18, 10),
        (250, 275, 48, 22, 14), (440, 282, 42, 22, 12),
    ]:
        pts = [(cx + rng.uniform(-rx, rx), cy + rng.uniform(-ry, ry)) for _ in range(n)]
        pts.sort(key=lambda p: p[1])
        for tx, ty in pts:
            draw_tree(draw, int(tx), int(ty), scale=rng.uniform(0.75, 1.05), autumn=(rng.random() < 0.3))

    # --- 5 ILLUSTRATED REGIONAL LANDMARKS ---
    # 1. White Stone Quarry (102, 205) - Mine Archway & Pickaxe frame
    qx, qy = 102, 205
    draw.arc([qx - 14, qy - 16, qx + 14, qy + 8], 180, 360, fill=INK, width=3)
    draw.rectangle([qx - 10, qy - 8, qx + 10, qy + 4], fill=(56, 48, 42, 255), outline=INK)
    draw_house_icon(draw, qx + 20, qy + 6, 14, 9, ROOF_SLATE)

    # 2. Aldervale Town (340, 212) - Houses & Stone Bridge
    draw_house_icon(draw, 322, 226, 16, 10, ROOF_RED)
    draw_house_icon(draw, 356, 226, 16, 10, ROOF_RED)
    draw_house_icon(draw, 340, 196, 14, 9, ROOF_SLATE)

    # 3. Northwood & Old Priory (340, 96) - Priory Belltower
    draw_belltower_icon(draw, 340, 98)

    # 4. Greywater Port (490, 210) - Salt Warehouses, Piers & Barges
    draw_house_icon(draw, 476, 192, 18, 11, ROOF_SLATE)
    draw_house_icon(draw, 504, 192, 16, 11, ROOF_RED)
    draw_house_icon(draw, 490, 232, 18, 11, WOOD)
    draw.polygon([(476, 212), (488, 212), (492, 216), (474, 216)], fill=WOOD, outline=INK)

    # 5. St. Thomas Cathedral City (595, 130) - Fortified City Walls + Twin Cathedral Spires!
    cx, cy = 595, 130
    draw.rectangle([cx - 28, cy - 10, cx + 28, cy + 16], fill=WALL_SHADE, outline=INK, width=2)
    draw.rectangle([cx - 24, cy - 8, cx + 24, cy + 12], fill=WALL_CREAM, outline=INK)
    # Twin gothic spires
    for dx in [-10, 10]:
        draw.rectangle([cx + dx - 4, cy - 24, cx + dx + 4, cy - 8], fill=WALL_CREAM, outline=INK)
        draw.polygon([(cx + dx - 6, cy - 24), (cx + dx, cy - 38), (cx + dx + 6, cy - 24)], fill=ROOF_SLATE, outline=INK)
    draw.polygon([(cx - 12, cy - 10), (cx, cy - 26), (cx + 12, cy - 10)], fill=ROOF_RED, outline=INK)

    # Scale bar bottom-left + Compass rose top-left-ish or bottom-left
    draw_compass_rose(draw, 56, H - 56, r=24)
    # Cartographic mileage scale bar bottom-center-left
    sx, sy = 104, H - 30
    draw.rectangle([sx, sy, sx + 96, sy + 6], fill=WALL_CREAM, outline=INK)
    draw.rectangle([sx, sy, sx + 32, sy + 6], fill=INK)
    draw.rectangle([sx + 64, sy, sx + 96, sy + 6], fill=INK)

    img.save(os.path.join(OUT_DIR, "map_province.png"))
    print("Saved map_province.png")


if __name__ == "__main__":
    build_aldervale_map()
    build_sewer_map()
    build_province_map()
