#!/usr/bin/env python3
"""
Generates:
1. Organic, irregular rounded HD-2D ground textures (NO boxy square tiles!):
   - assets/textures/cobble_organic.png
   - assets/textures/dirt_path.png
   - assets/textures/grass_natural.png
2. World-space 1024x1024 RGBA organic terrain splatmap (360m x 320m covering the full
   expanded 216m x 180m playable Aldervale + 72m natural forest/cliff/river surround!):
   - assets/textures/aldervale_terrain_mask.png
3. Clean 1:1 structural layout guide images in scratch/ so Nano Banana (image-generator)
   can paint authentic hand-inked 16th-century parchment cartography with ZERO AI gloss
   and 100% coordinate accuracy!
"""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "/Users/li/Desktop/Game1-"
TEX_DIR = os.path.join(ROOT, "assets/textures")
SCRATCH = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f/scratch"
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(SCRATCH, exist_ok=True)


def tileable_noise(size, scale, seed=0):
    rng = np.random.default_rng(seed)
    grid = rng.random((scale, scale), dtype=np.float32)
    ys = np.linspace(0, scale, size, endpoint=False)
    xs = np.linspace(0, scale, size, endpoint=False)
    y0 = np.floor(ys).astype(int) % scale
    x0 = np.floor(xs).astype(int) % scale
    y1 = (y0 + 1) % scale
    x1 = (x0 + 1) % scale
    fy = ys - np.floor(ys)
    fx = xs - np.floor(xs)
    fy = fy * fy * (3 - 2 * fy)
    fx = fx * fx * (3 - 2 * fx)
    v00 = grid[y0[:, None], x0[None, :]]
    v10 = grid[y0[:, None], x1[None, :]]
    v01 = grid[y1[:, None], x0[None, :]]
    v11 = grid[y1[:, None], x1[None, :]]
    top = v00 * (1 - fx[None, :]) + v10 * fx[None, :]
    bot = v01 * (1 - fx[None, :]) + v11 * fx[None, :]
    return top * (1 - fy[:, None]) + bot * fy[:, None]


def generate_cobble_organic():
    """Seamless 128x128 pixel-crisp irregular rounded riverstones & worn flagstones (NOT square bricks!)."""
    S = 128
    rng = random.Random(7701)
    # Generate periodic Voronoi seed points for organic rounded stones of varied sizes
    n_pts = 44
    pts = []
    cols = []
    palette = [
        (146, 138, 122),
        (134, 126, 112),
        (158, 148, 130),
        (124, 118, 108),
        (142, 130, 112),
        (118, 114, 102),
        (152, 142, 124),
    ]
    # Jittered grid so stones look hand-laid yet organically varied & rounded
    gx, gy = 7, 6
    for j in range(gy):
        for i in range(gx):
            px = ((i + 0.15 + rng.random() * 0.70) / gx) * S
            py = ((j + 0.15 + rng.random() * 0.70) / gy) * S
            pts.append((px, py))
            cols.append(rng.choice(palette))

    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    d1 = np.full((S, S), 1e9, dtype=np.float32)
    d2 = np.full((S, S), 1e9, dtype=np.float32)
    idx = np.zeros((S, S), dtype=np.int32)

    for k, (px, py) in enumerate(pts):
        dx = np.abs(xx - px)
        dx = np.minimum(dx, S - dx)
        dy = np.abs(yy - py)
        dy = np.minimum(dy, S - dy)
        # Slightly organic aspect metric so stones are rounded ovals/polygons, never rigid squares
        dist = np.sqrt(dx * dx + dy * dy * 1.12)
        mask1 = dist < d1
        d2 = np.where(mask1, d1, np.minimum(d2, dist))
        idx = np.where(mask1, k, idx)
        d1 = np.where(mask1, dist, d1)

    edge = d2 - d1
    n_fine = tileable_noise(S, 32, seed=11)
    n_moss = tileable_noise(S, 8, seed=22)

    img = np.zeros((S, S, 3), dtype=np.float32)
    for k, c in enumerate(cols):
        m = idx == k
        img[m] = c

    # Rounded bevel highlight on upper-left of each stone, soft shadow on bottom-right
    bevel = np.clip((edge - 1.2) / 3.8, 0.0, 1.0)
    stone_var = (n_fine - 0.5) * 26.0
    img = img * (0.80 + 0.24 * bevel[:, :, None]) + stone_var[:, :, None]

    # Earthy dark soil & subtle moss mortar between rounded stones
    mortar = np.clip(1.0 - (edge - 0.9) / 1.4, 0.0, 1.0)
    soil_col = np.array([72.0, 64.0, 50.0])
    moss_col = np.array([62.0, 82.0, 48.0])
    moss_w = np.clip((n_moss - 0.52) * 2.6, 0.0, 1.0)[:, :, None]
    gap_col = soil_col * (1.0 - moss_w) + moss_col * moss_w
    out = img * (1.0 - mortar[:, :, None]) + gap_col * mortar[:, :, None]

    out = np.clip(out, 0, 255).astype(np.uint8)
    Image.fromarray(out).save(os.path.join(TEX_DIR, "cobble_organic.png"))
    # Also update cobblestone.png for terraces/walkways so terraces match the organic stone look!
    Image.fromarray(out).save(os.path.join(TEX_DIR, "cobblestone.png"))
    print("Saved organic rounded cobble_organic.png & cobblestone.png (128x128)")


def generate_dirt_path():
    """Seamless 128x128 natural packed earth, fine gravel & dry leaf litter."""
    S = 128
    n1 = tileable_noise(S, 8, seed=31)
    n2 = tileable_noise(S, 24, seed=32)
    n3 = tileable_noise(S, 64, seed=33)
    base = np.zeros((S, S, 3), dtype=np.float32)
    base[:, :, 0] = 128 + (n1 - 0.5) * 28 + (n2 - 0.5) * 22 + (n3 - 0.5) * 18
    base[:, :, 1] = 108 + (n1 - 0.5) * 24 + (n2 - 0.5) * 18 + (n3 - 0.5) * 15
    base[:, :, 2] = 80 + (n1 - 0.5) * 18 + (n2 - 0.5) * 14 + (n3 - 0.5) * 12

    # Scatter tiny rounded pebbles & twigs
    rng = random.Random(551)
    for _ in range(95):
        px, py = rng.randrange(S), rng.randrange(S)
        r = rng.choice([1, 1, 2])
        c = rng.choice([(156, 146, 128), (102, 92, 76), (144, 134, 114), (84, 72, 54)])
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if dx * dx + dy * dy <= r * r:
                    base[(py + dy) % S, (px + dx) % S] = c

    out = np.clip(base, 0, 255).astype(np.uint8)
    Image.fromarray(out).save(os.path.join(TEX_DIR, "dirt_path.png"))
    print("Saved dirt_path.png (128x128)")


def generate_grass_natural():
    """Seamless 128x128 lush organic valley meadow grass with moss & clover clumps."""
    S = 128
    n1 = tileable_noise(S, 6, seed=41)
    n2 = tileable_noise(S, 16, seed=42)
    n3 = tileable_noise(S, 48, seed=43)
    base = np.zeros((S, S, 3), dtype=np.float32)
    base[:, :, 0] = 66 + (n1 - 0.5) * 26 + (n2 - 0.5) * 18 + (n3 - 0.5) * 16
    base[:, :, 1] = 102 + (n1 - 0.5) * 28 + (n2 - 0.5) * 22 + (n3 - 0.5) * 20
    base[:, :, 2] = 54 + (n1 - 0.5) * 18 + (n2 - 0.5) * 14 + (n3 - 0.5) * 12

    rng = random.Random(889)
    # Little organic grass blade strokes & occasional warm autumn/clover flecks
    for _ in range(220):
        px, py = rng.randrange(S), rng.randrange(S)
        c = rng.choice([(82, 122, 62), (52, 84, 44), (96, 132, 66), (112, 118, 62), (46, 72, 40)])
        base[py, px] = c
        base[(py - 1) % S, px] = c
    for _ in range(18):
        px, py = rng.randrange(S), rng.randrange(S)
        base[py, px] = rng.choice([(178, 168, 118), (156, 136, 94)])

    out = np.clip(base, 0, 255).astype(np.uint8)
    Image.fromarray(out).save(os.path.join(TEX_DIR, "grass_natural.png"))
    Image.fromarray(out).save(os.path.join(TEX_DIR, "grass_twilight.png"))
    print("Saved grass_natural.png & grass_twilight.png (128x128)")


def catmull_rom_pts(ctrl, steps=18):
    """Smooth curved spline through control points so roads curve organically!"""
    if len(ctrl) < 2:
        return ctrl
    pts = [ctrl[0]] + list(ctrl) + [ctrl[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for s in range(steps):
            t = s / float(steps)
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    out.append(ctrl[-1])
    return out


def generate_aldervale_splatmap():
    """
    1024x1024 RGBA world-space terrain mask for 360m x 320m continuous terrain:
      X in [-180, +180], Z in [-160, +160]
      R = organic rounded cobblestone streets & rounded plazas
      G = worn dirt shoulders, forest footpaths & orchard trails
      B = deep mossy forest floor & cliff understory (all 4 natural perimeter belts!)
      A = wet riverbank pebbles & silt along Greywater River
    """
    W, H = 1024, 1024

    def w2p(wx, wz):
        return ((wx + 180.0) / 360.0 * W, (wz + 160.0) / 320.0 * H)

    def draw_curved_path(draw, ctrl_world, width_m, fill=255):
        pts = [w2p(x, z) for x, z in catmull_rom_pts(ctrl_world, steps=16)]
        r_px = max(2, int(width_m * 0.5 * (W / 360.0)))
        for i in range(len(pts) - 1):
            x0, y0 = pts[i]
            x1, y1 = pts[i + 1]
            draw.line([x0, y0, x1, y1], fill=fill, width=r_px * 2)
            draw.ellipse([x0 - r_px, y0 - r_px, x0 + r_px, y0 + r_px], fill=fill)
        lx, ly = pts[-1]
        draw.ellipse([lx - r_px, ly - r_px, lx + r_px, ly + r_px], fill=fill)

    def draw_rounded_plaza(draw, cx, cz, rx_m, rz_m, rad_m=5.0, fill=255):
        x0, y0 = w2p(cx - rx_m, cz - rz_m)
        x1, y1 = w2p(cx + rx_m, cz + rz_m)
        rr = int(rad_m * (W / 360.0))
        draw.rounded_rectangle([x0, y0, x1, y1], radius=rr, fill=fill)

    r_img = Image.new("L", (W, H), 0)
    g_img = Image.new("L", (W, H), 0)
    b_img = Image.new("L", (W, H), 0)
    a_img = Image.new("L", (W, H), 0)
    dr = ImageDraw.Draw(r_img)
    dg = ImageDraw.Draw(g_img)
    db = ImageDraw.Draw(b_img)
    da = ImageDraw.Draw(a_img)

    # --- 1. MAIN COBBLESTONE PLAZAS (ROUNDED ORGANIC CORNERS!) ---
    draw_rounded_plaza(dr, 0.0, 12.2, 12.5, 8.2, rad_m=5.5, fill=255)    # Central Fountain Plaza
    draw_rounded_plaza(dr, 0.0, 40.0, 7.5, 5.0, rad_m=3.8, fill=235)     # South Town Gate Court
    draw_rounded_plaza(dr, -56.0, -8.5, 8.5, 5.5, rad_m=4.2, fill=220)   # North Cove Landing
    draw_rounded_plaza(dr, 21.0, 12.5, 9.5, 6.2, rad_m=4.5, fill=225)    # East Mill Yard
    draw_rounded_plaza(dr, -84.0, 11.2, 7.5, 5.5, rad_m=4.0, fill=210)   # West Quarry Outpost Yard
    draw_rounded_plaza(dr, 84.0, 11.5, 7.0, 5.5, rad_m=4.0, fill=210)    # East Sluice Dam Overlook

    # --- 2. CURVED COBBLESTONE TOWN ROADS (NO STRAIGHT RECTANGLES!) ---
    cobble_roads = [
        # Main North-South Highway (gentle S-curve south of plaza & north through woods)
        ([(0.0, 86.0), (-1.8, 66.0), (1.2, 46.0), (0.0, 20.0), (0.0, 4.0)], 6.6),
        ([(0.0, -2.0), (0.0, -14.0), (-1.4, -32.0), (1.4, -52.0), (0.0, -78.0), (0.0, -96.0)], 6.4),
        # East Highway curving past Mill Yard -> Drawbridge -> Far East Bridge -> East Sluice & Port Gate
        ([(9.0, 12.2), (24.0, 11.5), (44.0, 11.8), (66.0, 11.2), (86.0, 11.5), (108.0, 11.5)], 5.2),
        # West Quarry Road curving past Tavern -> West Dock -> Quarry Outpost
        ([(-10.0, 12.2), (-38.0, 11.8), (-56.0, 11.2), (-74.0, 11.2), (-96.0, 11.2), (-112.0, 11.2)], 5.0),
        # North Cross Road connecting Watchtower, Graveyard, Stone Bridge & Priory Gate
        ([(-56.0, -11.0), (-38.0, -13.2), (-18.0, -14.0), (0.0, -14.0), (14.0, -15.5), (30.0, -13.0), (48.0, -13.5)], 4.8),
        # East Drawbridge South & North approaches
        ([(44.0, 12.0), (44.0, 5.0)], 4.8),
        ([(44.0, -2.0), (45.0, -12.0), (48.0, -22.0)], 4.6),
    ]
    for ctrl, w_m in cobble_roads:
        draw_curved_path(dr, ctrl, w_m, fill=245)

    # --- 3. WORN DIRT SHOULDERS, CURVED FOOTPATHS, ORCHARD & CAMP TRAILS (G CHANNEL) ---
    # Soft dirt verge around every cobble plaza & road
    draw_rounded_plaza(dg, 0.0, 12.2, 15.0, 10.5, rad_m=6.8, fill=225)
    draw_rounded_plaza(dg, 0.0, 40.0, 10.0, 7.0, rad_m=5.0, fill=215)
    draw_rounded_plaza(dg, -32.0, 36.5, 16.0, 8.5, rad_m=6.5, fill=220)   # Pilgrim Refugee Camp dirt clearing
    draw_rounded_plaza(dg, 50.0, 27.5, 11.0, 8.0, rad_m=5.5, fill=200)    # Agnes Herbalist Cottage yard
    draw_rounded_plaza(dg, 28.0, 49.0, 12.0, 7.5, rad_m=5.5, fill=195)    # South Orchard yard
    draw_rounded_plaza(dg, -25.0, -23.0, 12.5, 10.5, rad_m=4.8, fill=200) # Graveyard earth clearing

    for ctrl, w_m in cobble_roads:
        draw_curved_path(dg, ctrl, w_m + 3.4, fill=215)

    dirt_trails = [
        # SW Pilgrim Camp winding loop back to West Pier & South Gate
        ([(0.0, 38.0), (-14.0, 35.5), (-30.0, 37.0), (-46.0, 34.0), (-56.0, 24.0), (-56.0, 6.0)], 4.6),
        # SE Orchard & Herbalist curved country lane
        ([(0.0, 46.0), (16.0, 47.0), (30.0, 45.0), (46.0, 34.0), (50.0, 26.0), (65.0, 19.0), (66.0, 5.0)], 4.4),
        # Far-East North Bank winding forest sneak trail around back of Priory
        ([(66.0, -2.0), (67.0, -14.0), (62.0, -22.0), (52.0, -22.5), (46.0, -22.0)], 4.4),
        # South Shrine & Foothill path
        ([(0.0, 62.0), (-14.0, 68.0), (-26.0, 64.0)], 4.0),
        ([(0.0, 62.0), (16.0, 66.0), (32.0, 60.0)], 4.0),
        # North Watchtower approach & Northwood forest footpath
        ([(-56.0, -10.0), (-48.0, -14.0), (-40.0, -24.0)], 4.2),
        ([(-12.0, -48.0), (-20.0, -56.0), (-34.0, -60.0)], 3.8),
        # East Dam overlook path
        ([(86.0, 11.5), (86.0, 5.0)], 4.2),
        ([(86.0, -2.0), (84.0, -12.0), (66.0, -14.0)], 4.0),
    ]
    for ctrl, w_m in dirt_trails:
        draw_curved_path(dg, ctrl, w_m, fill=235)

    # --- 4. DEEP MOSSY FOREST FLOOR & CLIFF UNDERSTORY AROUND ALL 4 BORDERS (B CHANNEL) ---
    # Fill entire map with mossy forest floor, then carve out the bright sunlit central Aldervale valley!
    db.rectangle([0, 0, W, H], fill=245)
    # Carve central sunlit valley meadow (organic ellipse + rounded pockets)
    vx0, vy0 = w2p(-94.0, -72.0)
    vx1, vy1 = w2p(94.0, 74.0)
    db.ellipse([vx0, vy0, vx1, vy1], fill=0)
    # Keep dark mossy pine understory inside deep Northwood pockets & Graveyard
    for (cx, cz, rx, rz, val) in [
        (-74, -58, 30, 22, 220),
        (72, -52, 32, 26, 220),
        (-28, -58, 22, 18, 195),
        (28, -60, 24, 18, 195),
        (-25, -24, 13, 11, 145),
        (-78, 48, 28, 24, 210),
        (76, 48, 28, 24, 210),
    ]:
        x0, y0 = w2p(cx - rx, cz - rz)
        x1, y1 = w2p(cx + rx, cz + rz)
        db.ellipse([x0, y0, x1, y1], fill=val)

    # --- 5. WET RIVERBANK PEBBLES & SILT MARGIN (A CHANNEL) ---
    # River runs Z = -1.6 .. +4.6 across entire X = -180..+180
    rx0, ry0 = w2p(-180.0, -4.4)
    rx1, ry1 = w2p(180.0, 7.6)
    da.rectangle([rx0, ry0, rx1, ry1], fill=235)

    # Soften masks gently (shader adds crisp stone-height & micro-noise breakup on top!)
    r_img = r_img.filter(ImageFilter.GaussianBlur(radius=3.5))
    g_img = g_img.filter(ImageFilter.GaussianBlur(radius=5.0))
    b_img = b_img.filter(ImageFilter.GaussianBlur(radius=14.0))
    a_img = a_img.filter(ImageFilter.GaussianBlur(radius=5.0))

    rgba = Image.merge("RGBA", (r_img, g_img, b_img, a_img))
    rgba.save(os.path.join(TEX_DIR, "aldervale_terrain_mask.png"))
    print("Saved 1024x1024 organic aldervale_terrain_mask.png")


def generate_layout_guides():
    """
    Generate super-clear 1:1 structural reference blueprints in scratch/ for Nano Banana
    so every AI-illustrated parchment map aligns 1:1 with actual 3D coordinates!
    """
    # 1) ALDERVALE 216m x 180m (X:-108..+108, Z:-94..+86) -> 16:9 (1024x576)
    W, H = 1024, 576
    img = Image.new("RGB", (W, H), (222, 208, 174))
    d = ImageDraw.Draw(img)

    def w2p(wx, wz):
        return (int((wx + 108.0) / 216.0 * (W - 40) + 20), int((wz + 94.0) / 180.0 * (H - 36) + 18))

    # Perimeter forest & canyon cliffs framing ALL 4 sides (NO floating void!)
    # Dense green forest rim
    d.rectangle([0, 0, W, H], fill=(118, 140, 96))
    x0, y0 = w2p(-94, -74)
    x1, y1 = w2p(94, 72)
    d.rounded_rectangle([x0, y0, x1, y1], radius=48, fill=(214, 198, 162))
    # West rocky canyon cliffs
    for cx, cz in [(-102, -45), (-102, -16), (-102, 34), (-102, 62), (-78, -82), (-42, -84), (36, -84), (78, -80)]:
        px, py = w2p(cx, cz)
        d.polygon([(px - 36, py + 24), (px, py - 24), (px + 36, py + 24)], fill=(154, 146, 132), outline=(72, 62, 50))

    # Greywater River running West -> East across entire width
    ry0 = w2p(0, -1.6)[1]
    ry1 = w2p(0, 4.6)[1]
    d.rectangle([0, ry0, W, ry1], fill=(86, 128, 146))
    # East Sluice Dam at X=+86
    dx, dy = w2p(86, 1.5)
    d.rectangle([dx - 5, ry0 - 6, dx + 5, ry1 + 6], fill=(112, 102, 88), outline=(45, 35, 25))

    # Organic curved roads
    def road(pts, w=12, col=(188, 168, 132)):
        p = [w2p(x, z) for x, z in pts]
        d.line(p, fill=col, width=w, joint="curve")

    road([(0, 86), (0, -94)], 18)
    road([(-108, 11.2), (108, 11.5)], 14)
    road([(-56, -11), (0, -14), (48, -13.5)], 12)
    road([(0, 38), (-30, 37), (-56, 24), (-56, 6)], 10)
    road([(0, 46), (28, 46), (50, 27), (66, 18), (66, -22), (46, -22)], 10)
    road([(44, 12), (44, -22)], 10)

    # Central rounded plaza
    px0, py0 = w2p(-11, 5)
    px1, py1 = w2p(11, 20)
    d.rounded_rectangle([px0, py0, px1, py1], radius=16, fill=(196, 178, 144), outline=(92, 76, 56), width=2)

    # 3-Tier Stone Terraces + Skybridge
    for (rx0, rz0, rx1, rz1, fill) in [
        (-38, 8.5, -14, 25.5, (176, 158, 124)),   # West Tavern Terrace
        (-56, 10, -46, 22, (176, 158, 124)),      # West Balcony
        (-70, -46, -42, -16, (172, 154, 120)),    # NW Watchtower T1
        (-68, -43, -52, -27, (158, 140, 108)),    # NW Watchtower T2
        (16, -44, 44, -14, (172, 154, 120)),      # Priory T1
        (24, -42, 42, -26, (158, 140, 108)),      # Priory T2
    ]:
        a, b = w2p(rx0, rz0)
        c, e = w2p(rx1, rz1)
        d.rectangle([a, b, c, e], fill=fill, outline=(72, 56, 40), width=2)
    # Skybridge bar
    sa, sb = w2p(-46, 13.5)
    sc, sd = w2p(-38, 16.5)
    d.rectangle([sa, sb, sc, sd], fill=(138, 96, 58), outline=(56, 38, 24))

    # 4 River Crossings (Stone Bridge, West Barge, East Drawbridge, Far-East Plank Bridge)
    for bx, col in [(0, (162, 148, 126)), (44, (148, 102, 58)), (66, (148, 102, 58))]:
        px, _ = w2p(bx, 1.5)
        d.rectangle([px - 7, ry0 - 3, px + 7, ry1 + 3], fill=col, outline=(48, 36, 24), width=2)
    fx, fy = w2p(-56, 1.5)
    d.ellipse([fx - 9, fy - 4, fx + 9, fy + 4], fill=(132, 92, 54), outline=(42, 30, 18))

    # Key Buildings (terracotta roofs for tavern/mill/cottages, slate blue for belltower/watchtower)
    for bx, bz, bw, bh, col in [
        (-25.5, 12.2, 24, 16, (166, 78, 56)),   # Tavern
        (20.0, 14.2, 24, 16, (166, 78, 56)),    # Waterwheel Mill
        (34.5, -35.5, 22, 26, (92, 108, 126)),  # Priory Belltower
        (-62.5, -37.5, 20, 26, (104, 104, 108)),# NW Watchtower
        (-32.8, 21.0, 16, 12, (120, 114, 108)), # Parish Hall
        (50.0, 28.0, 16, 12, (124, 116, 106)),  # Herbalist Cottage
        (28.0, 49.0, 16, 12, (156, 86, 62)),    # Orchard Cottage
        (-25.0, -23.0, 34, 24, (132, 134, 122)),# Graveyard compound
    ]:
        px, py = w2p(bx, bz)
        d.rectangle([px - bw // 2, py - bh // 2, px + bw // 2, py + bh // 2], fill=col, outline=(42, 32, 24), width=2)

    img.save(os.path.join(SCRATCH, "guide_aldervale_216x180.png"))

    # 2) SEWER 88m x 76m guide (X:-44..+44, Z:-40..+36)
    img2 = Image.new("RGB", (W, H), (52, 54, 58))
    d2 = ImageDraw.Draw(img2)

    def s2p(wx, wz):
        return (int((wx + 44.0) / 88.0 * (W - 40) + 20), int((wz + 40.0) / 76.0 * (H - 36) + 18))

    for (rx0, rz0, rx1, rz1) in [
        (-41, 10, -24, 19),   # Far-West Smuggler Salt Vault
        (-24, 10, -14.5, 18.5), # Tavern Cellar
        (-24, 2, 26, 10),     # South Drainage Conduit
        (-11.5, -14.5, 11.5, 2.2), # Central Cistern Hall
        (20, -22.8, 36.5, 10.2),   # East Bypass Gallery
        (-24.2, -24.5, -15.8, 4),  # West Under-River Tunnel
        (-22, -24, 10, -16),       # North Crypt Corridor
        (10, -29.5, 24.5, -15.5),  # NE Murder Wine Cellar
    ]:
        a, b = s2p(rx0, rz0)
        c, e = s2p(rx1, rz1)
        d2.rectangle([a, b, c, e], fill=(162, 152, 136), outline=(28, 28, 32), width=4)

    # Blue subterranean water canals & central cistern pool
    for (rx0, rz0, rx1, rz1) in [
        (-24, 5.2, 36, 6.8),
        (-20.8, -15, -19.2, 7),
        (-5.2, -10.3, 5.2, -3.3),
        (30.2, -19, 31.8, 7),
    ]:
        a, b = s2p(rx0, rz0)
        c, e = s2p(rx1, rz1)
        d2.rectangle([a, b, c, e], fill=(74, 122, 146))

    img2.save(os.path.join(SCRATCH, "guide_sewer.png"))
    print("Saved 1:1 structural guides in scratch/")


if __name__ == "__main__":
    generate_cobble_organic()
    generate_dirt_path()
    generate_grass_natural()
    generate_aldervale_splatmap()
    generate_layout_guides()
