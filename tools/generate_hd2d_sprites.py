#!/usr/bin/env python3
"""
Generate high-craft 32-bit HD-2D pixel-art sprite sheets, boss animation strip,
dialogue portrait, and curved-tree foliage cluster cards.
All sprites have crisp dark-indigo outlines, 4-tone hue-shifted shading,
and clean foot baselines for Sprite3D placement in Godot 4.
"""

import math
import os
import random
from PIL import Image, ImageDraw

SPRITE_DIR = "/Users/li/Desktop/Game1-/assets/sprites"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(SPRITE_DIR, exist_ok=True)
os.makedirs(TEX_DIR, exist_ok=True)

OUTLINE = (22, 18, 34, 255)


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(v)))


def add_pixel_outline(img, outline_col=OUTLINE):
    """Add crisp 1px 4-connected dark pixel-art outline around opaque pixels."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        dst[x, y] = outline_col
                        break
    return out


def ell(draw, cx, cy, rx, ry, col):
    draw.ellipse([round(cx - rx), round(cy - ry), round(cx + rx), round(cy + ry)], fill=col)


def rect(draw, x0, y0, x1, y1, col):
    xa, xb = sorted((round(x0), round(x1)))
    ya, yb = sorted((round(y0), round(y1)))
    draw.rectangle([xa, ya, xb, yb], fill=col)


def poly(draw, pts, col):
    draw.polygon([(round(x), round(y)) for x, y in pts], fill=col)


# ---------------------------------------------------------------------------
# 1. LYRA WALK SPRITE SHEET (4 rows x 4 cols, 48x48 per cell -> 192x192)
# ---------------------------------------------------------------------------
def draw_lyra_frame(direction: str, frame: int, cell_w=48, cell_h=48):
    """direction in ('down','left','right','up'), frame in 0..3."""
    im = Image.new("RGBA", (cell_w, cell_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    cx = cell_w // 2
    base_y = cell_h - 3  # foot baseline = 45

    # Walk cycle stride & bob
    bob = [0, -1, 0, -1][frame]
    stride = [0, 3, 0, -3][frame]
    arm_swing = [0, -2, 0, 2][frame]

    # Colors (hue-shifted HD-2D palette)
    cloak_dk = (28, 36, 68, 255)
    cloak_md = (42, 56, 102, 255)
    cloak_hi = (64, 84, 138, 255)
    gold_dk = (178, 132, 48, 255)
    gold_hi = (248, 214, 108, 255)
    tunic_sh = (188, 180, 168, 255)
    tunic_md = (232, 224, 206, 255)
    tunic_hi = (248, 244, 232, 255)
    boot_dk = (64, 42, 30, 255)
    boot_hi = (102, 68, 46, 255)
    skin_sh = (212, 164, 136, 255)
    skin_md = (244, 206, 178, 255)
    hair_dk = (128, 56, 28, 255)
    hair_md = (186, 94, 44, 255)
    hair_hi = (232, 146, 72, 255)
    ribbon = (204, 224, 240, 255)
    eye_col = (44, 152, 168, 255)
    lantern_glow = (255, 236, 148, 255)
    lantern_core = (255, 252, 224, 255)
    steel = (196, 212, 228, 255)

    # Legs / boots
    if direction in ("down", "up"):
        l_off = stride // 2
        r_off = -stride // 2
        rect(d, cx - 5, base_y - 8 + l_off, cx - 2, base_y + l_off, boot_dk)
        rect(d, cx - 5, base_y - 6 + l_off, cx - 3, base_y - 2 + l_off, boot_hi)
        rect(d, cx + 2, base_y - 8 + r_off, cx + 5, base_y + r_off, boot_dk)
        rect(d, cx + 3, base_y - 6 + r_off, cx + 5, base_y - 2 + r_off, boot_hi)
    else:
        facing = 1 if direction == "right" else -1
        # Back leg
        rect(d, cx - 2 - stride * facing, base_y - 8, cx + 1 - stride * facing, base_y, boot_dk)
        # Front leg
        rect(d, cx - 1 + stride * facing, base_y - 8, cx + 3 + stride * facing, base_y, boot_hi)

    # Flowing cloak back (behind body)
    cape_sway = [0, 1, 0, -1][frame]
    if direction == "down":
        poly(d, [
            (cx - 8, base_y - 22 + bob), (cx + 8, base_y - 22 + bob),
            (cx + 10 + cape_sway, base_y - 5 + bob), (cx - 10 + cape_sway, base_y - 5 + bob)
        ], cloak_dk)
        # Tunic skirt & body
        poly(d, [
            (cx - 5, base_y - 21 + bob), (cx + 5, base_y - 21 + bob),
            (cx + 7, base_y - 8 + bob), (cx - 7, base_y - 8 + bob)
        ], tunic_md)
        rect(d, cx - 3, base_y - 20 + bob, cx + 2, base_y - 10 + bob, tunic_hi)
        rect(d, cx - 7, base_y - 9 + bob, cx + 7, base_y - 8 + bob, gold_dk)
        # Shoulder cloak wrap
        poly(d, [
            (cx - 9, base_y - 23 + bob), (cx + 9, base_y - 23 + bob),
            (cx + 8, base_y - 16 + bob), (cx - 8, base_y - 16 + bob)
        ], cloak_md)
        rect(d, cx - 7, base_y - 22 + bob, cx + 7, base_y - 20 + bob, cloak_hi)
        # Gold clasp & star brooch
        rect(d, cx - 2, base_y - 21 + bob, cx + 2, base_y - 19 + bob, gold_hi)
        # Belt + glowing golden lantern at right hip
        rect(d, cx - 6, base_y - 15 + bob, cx + 6, base_y - 14 + bob, boot_dk)
        lx, ly = cx + 7, base_y - 13 + bob + (arm_swing // 2)
        rect(d, lx - 2, ly - 3, lx + 2, ly + 3, gold_dk)
        rect(d, lx - 1, ly - 2, lx + 1, ly + 2, lantern_glow)
        d.point((lx, ly), fill=lantern_core)
        # Blade hilt on left hip
        rect(d, cx - 8, base_y - 15 + bob, cx - 6, base_y - 9 + bob, steel)
        rect(d, cx - 9, base_y - 16 + bob, cx - 5, base_y - 15 + bob, gold_hi)

    elif direction == "up":
        # Full cloak seen from behind
        poly(d, [
            (cx - 9, base_y - 23 + bob), (cx + 9, base_y - 23 + bob),
            (cx + 11 + cape_sway, base_y - 6 + bob), (cx - 11 + cape_sway, base_y - 6 + bob)
        ], cloak_md)
        poly(d, [
            (cx - 5, base_y - 22 + bob), (cx + 5, base_y - 22 + bob),
            (cx + 6 + cape_sway, base_y - 7 + bob), (cx - 6 + cape_sway, base_y - 7 + bob)
        ], cloak_hi)
        # Gold star trim hem
        rect(d, cx - 10 + cape_sway, base_y - 7 + bob, cx + 10 + cape_sway, base_y - 6 + bob, gold_hi)
        # Star emblem on back of cloak
        d.point((cx, base_y - 15 + bob), fill=gold_hi)
        d.point((cx - 1, base_y - 14 + bob), fill=gold_dk)
        d.point((cx + 1, base_y - 14 + bob), fill=gold_dk)
        d.point((cx, base_y - 13 + bob), fill=gold_hi)
        # Lantern peeking on right side
        lx, ly = cx + 8, base_y - 13 + bob
        rect(d, lx - 1, ly - 2, lx + 1, ly + 2, lantern_glow)

    else:
        facing = 1 if direction == "right" else -1
        # Flowing trailing cape behind
        poly(d, [
            (cx - 2 * facing, base_y - 23 + bob),
            (cx - 10 * facing - cape_sway, base_y - 7 + bob),
            (cx - 2 * facing, base_y - 7 + bob),
            (cx + 4 * facing, base_y - 21 + bob),
        ], cloak_md)
        poly(d, [
            (cx - 4 * facing, base_y - 21 + bob),
            (cx - 9 * facing - cape_sway, base_y - 8 + bob),
            (cx - 5 * facing, base_y - 8 + bob),
        ], cloak_dk)
        # Tunic side
        rect(d, cx - 4, base_y - 21 + bob, cx + 4, base_y - 8 + bob, tunic_md)
        rect(d, cx + (1 if facing > 0 else -4), base_y - 20 + bob, cx + (4 if facing > 0 else -1), base_y - 10 + bob, tunic_hi)
        rect(d, cx - 4, base_y - 9 + bob, cx + 4, base_y - 8 + bob, gold_hi)
        # Cloak shoulder mantle
        ell(d, cx - 1 * facing, base_y - 20 + bob, 6, 4, cloak_hi)
        # Held lantern out slightly in front
        lx = cx + (7 + arm_swing // 2) * facing
        ly = base_y - 14 + bob
        rect(d, lx - 2, ly - 3, lx + 2, ly + 3, gold_dk)
        rect(d, lx - 1, ly - 2, lx + 1, ly + 2, lantern_glow)
        d.point((lx, ly), fill=lantern_core)

    # Head
    hy = base_y - 30 + bob
    # Back hair volume
    ell(d, cx, hy - 1, 7.5, 7.5, hair_dk)
    if direction == "down":
        # Flowing amber side locks
        rect(d, cx - 8, hy - 2, cx - 5, hy + 7, hair_md)
        rect(d, cx + 5, hy - 2, cx + 8, hy + 7, hair_md)
        # Face
        ell(d, cx, hy + 1, 5.5, 5.5, skin_md)
        rect(d, cx - 5, hy + 4, cx + 5, hy + 6, skin_sh)
        # Bangs
        poly(d, [(cx - 7, hy - 5), (cx + 7, hy - 5), (cx + 6, hy - 1), (cx + 2, hy - 2), (cx, hy), (cx - 3, hy - 2), (cx - 6, hy - 1)], hair_md)
        rect(d, cx - 4, hy - 6, cx + 4, hy - 4, hair_hi)
        # Silver ribbon bow on side
        rect(d, cx + 4, hy - 6, cx + 7, hy - 4, ribbon)
        # Expressive pixel eyes
        rect(d, cx - 3, hy + 1, cx - 2, hy + 3, eye_col)
        rect(d, cx + 2, hy + 1, cx + 3, hy + 3, eye_col)
        d.point((cx - 3, hy + 1), fill=(255, 255, 255, 255))
        d.point((cx + 2, hy + 1), fill=(255, 255, 255, 255))
    elif direction == "up":
        ell(d, cx, hy, 7.5, 7.5, hair_md)
        rect(d, cx - 6, hy + 1, cx + 6, hy + 7, hair_dk)
        rect(d, cx - 4, hy - 6, cx + 4, hy - 4, hair_hi)
        # Silver ribbon & ponytail
        rect(d, cx - 3, hy + 2, cx + 3, hy + 4, ribbon)
        poly(d, [(cx - 3, hy + 4), (cx + 3, hy + 4), (cx + 4, hy + 10), (cx - 4, hy + 10)], hair_md)
    else:
        facing = 1 if direction == "right" else -1
        # Ponytail trailing behind
        poly(d, [
            (cx - 4 * facing, hy - 1),
            (cx - 10 * facing, hy + 5),
            (cx - 6 * facing, hy + 8),
            (cx - 2 * facing, hy + 3),
        ], hair_md)
        rect(d, cx - 5 * facing - 1, hy - 1, cx - 5 * facing + 1, hy + 1, ribbon)
        # Face profile
        ell(d, cx + 2 * facing, hy + 1, 5, 5.5, skin_md)
        # Hair crown & bangs
        ell(d, cx - 1 * facing, hy - 2, 6.5, 5.5, hair_md)
        rect(d, cx - 3, hy - 6, cx + 3, hy - 4, hair_hi)
        rect(d, cx + 4 * facing, hy - 3, cx + 6 * facing, hy + 1, hair_md)
        # Single side eye
        ex = cx + 4 * facing
        rect(d, ex, hy + 1, ex + (1 if facing > 0 else -1), hy + 3, eye_col)
        d.point((ex, hy + 1), fill=(255, 255, 255, 255))

    im = add_pixel_outline(im)
    # Soft additive lantern aura pixel dots (after outline so it glows!)
    if direction != "up":
        px = im.load()
        lx = cx + 7 if direction == "down" else cx + (7 + arm_swing // 2) * (1 if direction == "right" else -1)
        ly = base_y - 13 + bob if direction == "down" else base_y - 14 + bob
        for dy in range(-5, 6):
            for dx in range(-5, 6):
                dist = math.hypot(dx, dy)
                nx, ny = lx + dx, ly + dy
                if 2.2 < dist < 5.2 and 0 <= nx < cell_w and 0 <= ny < cell_h and px[nx, ny][3] == 0:
                    alpha = clamp((1.0 - (dist - 2.2) / 3.0) * 110)
                    px[nx, ny] = (255, 216, 112, alpha)
    return im


def generate_lyra_walk_sheet():
    sheet = Image.new("RGBA", (48 * 4, 48 * 4), (0, 0, 0, 0))
    for r, dir_name in enumerate(["down", "left", "right", "up"]):
        for c in range(4):
            frame = draw_lyra_frame(dir_name, c)
            sheet.paste(frame, (c * 48, r * 48))
    path = os.path.join(SPRITE_DIR, "lyra_walk.png")
    sheet.save(path)
    print(f"Saved {path} ({sheet.size})")


# ---------------------------------------------------------------------------
# 2. LYRA COMBAT ACTION SHEET (2 rows x 4 cols, 64x48 per cell -> 256x96)
# ---------------------------------------------------------------------------
def generate_lyra_combat_sheet():
    cw, ch = 64, 48
    sheet = Image.new("RGBA", (cw * 4, ch * 2), (0, 0, 0, 0))

    # Row 0: 4-frame Arcane Blade Slash facing right
    for c in range(4):
        base = draw_lyra_frame("right", c, cw, ch)
        d = ImageDraw.Draw(base)
        cx, by = cw // 2, ch - 3
        if c == 0:
            # Windup: blade raised back-left with cyan shimmer
            d.line([(cx - 4, by - 22), (cx - 14, by - 34)], fill=(190, 232, 255, 255), width=2)
            d.line([(cx - 5, by - 23), (cx - 15, by - 35)], fill=(255, 255, 255, 255), width=1)
        elif c == 1:
            # Lunge: wide luminous cyan-gold crescent slash arc ahead!
            d.arc([cx - 6, by - 36, cx + 28, by - 4], start=-70, end=65, fill=(102, 232, 255, 255), width=6)
            d.arc([cx - 4, by - 34, cx + 26, by - 6], start=-65, end=60, fill=(240, 252, 255, 255), width=3)
            d.arc([cx - 8, by - 38, cx + 29, by - 2], start=-55, end=50, fill=(255, 218, 112, 210), width=2)
            d.line([(cx + 6, by - 18), (cx + 25, by - 14)], fill=(255, 255, 255, 255), width=2)
        elif c == 2:
            # Follow-through sparks & fading arc
            d.arc([cx - 2, by - 32, cx + 27, by - 5], start=-30, end=80, fill=(84, 214, 248, 175), width=3)
            for sx, sy in [(cx + 22, by - 26), (cx + 26, by - 16), (cx + 18, by - 8), (cx + 12, by - 28)]:
                rect(d, sx, sy, sx + 1, sy + 1, (255, 240, 160, 240))
        else:
            # Recovery poised blade
            d.line([(cx + 5, by - 16), (cx + 17, by - 10)], fill=(208, 224, 242, 255), width=2)
        sheet.paste(base, (c * cw, 0))

    # Row 1: 4-frame Lantern Flare Spell facing right
    for c in range(4):
        base = draw_lyra_frame("right", 0, cw, ch)
        d = ImageDraw.Draw(base)
        cx, by = cw // 2, ch - 3
        lx, ly = cx + 8, by - 28 - (2 if c in (1, 2) else 0)
        # Raised glowing lantern
        rect(d, lx - 2, ly - 3, lx + 2, ly + 3, (196, 146, 52, 255))
        rect(d, lx - 1, ly - 2, lx + 1, ly + 2, (255, 250, 210, 255))
        if c == 1:
            d.ellipse([lx - 9, ly - 9, lx + 9, ly + 9], outline=(255, 226, 120, 220), width=2)
            d.line([(lx - 12, ly), (lx + 12, ly)], fill=(255, 248, 200, 230), width=1)
            d.line([(lx, ly - 12), (lx, ly + 12)], fill=(255, 248, 200, 230), width=1)
        elif c == 2:
            d.ellipse([lx - 16, ly - 16, lx + 16, ly + 16], outline=(112, 236, 255, 230), width=2)
            d.ellipse([lx - 11, ly - 11, lx + 11, ly + 11], outline=(255, 224, 128, 240), width=2)
            for ang in range(0, 360, 45):
                rad = math.radians(ang)
                x2, y2 = lx + math.cos(rad) * 18, ly + math.sin(rad) * 18
                d.line([(lx, ly), (x2, y2)], fill=(255, 246, 192, 180), width=1)
        elif c == 3:
            for sx, sy in [(lx - 10, ly - 8), (lx + 12, ly - 4), (lx + 4, ly + 10), (lx - 8, ly + 8)]:
                rect(d, sx, sy, sx + 1, sy + 1, (140, 240, 255, 210))
        sheet.paste(base, (c * cw, ch))

    path = os.path.join(SPRITE_DIR, "lyra_combat.png")
    sheet.save(path)
    print(f"Saved {path} ({sheet.size})")


# ---------------------------------------------------------------------------
# 3. THREE VILLAGE NPCs (1x3 strip, 48x48 each -> 144x48)
# ---------------------------------------------------------------------------
def generate_npcs_sheet():
    cw, ch = 48, 48
    sheet = Image.new("RGBA", (cw * 3, ch), (0, 0, 0, 0))
    by = ch - 3

    # NPC 0: Elder Orin (Clockmaker Alchemist)
    im0 = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(im0)
    cx = cw // 2
    rect(d, cx - 5, by - 7, cx - 2, by, (66, 44, 32, 255))
    rect(d, cx + 2, by - 7, cx + 5, by, (66, 44, 32, 255))
    # Warm ochre coat + leather apron
    poly(d, [(cx - 8, by - 22), (cx + 8, by - 22), (cx + 9, by - 6), (cx - 9, by - 6)], (168, 114, 52, 255))
    rect(d, cx - 5, by - 20, cx + 5, by - 7, (112, 74, 48, 255))
    rect(d, cx - 6, by - 22, cx + 6, by - 19, (198, 144, 72, 255))
    # Glowing amber potion flask
    ell(d, cx + 8, by - 14, 3, 3.5, (255, 196, 72, 255))
    rect(d, cx + 7, by - 19, cx + 9, by - 17, (190, 215, 230, 255))
    # Head, white beard, brass goggles
    hy = by - 29
    ell(d, cx, hy, 6.5, 6.5, (238, 198, 168, 255))
    ell(d, cx, hy - 3, 7, 4, (214, 218, 224, 255))  # grey hair
    poly(d, [(cx - 5, hy + 2), (cx + 5, hy + 2), (cx + 3, hy + 10), (cx - 3, hy + 10)], (228, 232, 238, 255))  # beard
    # Brass goggles on brow
    rect(d, cx - 5, hy - 4, cx - 1, hy - 1, (212, 162, 66, 255))
    rect(d, cx + 1, hy - 4, cx + 5, hy - 1, (212, 162, 66, 255))
    rect(d, cx - 4, hy - 3, cx - 2, hy - 2, (112, 224, 238, 255))
    rect(d, cx + 2, hy - 3, cx + 4, hy - 2, (112, 224, 238, 255))
    d.point((cx - 3, hy + 1), fill=(36, 36, 46, 255))
    d.point((cx + 3, hy + 1), fill=(36, 36, 46, 255))
    sheet.paste(add_pixel_outline(im0), (0, 0))

    # NPC 1: Captain Vael (Bridge Sentinel with Halberd)
    im1 = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(im1)
    # Halberd pole & gleaming blade
    rect(d, cx + 9, by - 40, cx + 10, by, (108, 74, 48, 255))
    poly(d, [(cx + 10, by - 41), (cx + 16, by - 36), (cx + 14, by - 29), (cx + 10, by - 32)], (192, 212, 232, 255))
    # Armored boots
    rect(d, cx - 5, by - 8, cx - 1, by, (92, 102, 118, 255))
    rect(d, cx + 1, by - 8, cx + 5, by, (92, 102, 118, 255))
    # Steel-blue surcoat & silver pauldrons
    poly(d, [(cx - 8, by - 23), (cx + 8, by - 23), (cx + 7, by - 7), (cx - 7, by - 7)], (58, 92, 134, 255))
    rect(d, cx - 3, by - 22, cx + 3, by - 8, (86, 126, 174, 255))
    ell(d, cx - 8, by - 21, 4, 3.5, (176, 190, 206, 255))
    ell(d, cx + 8, by - 21, 4, 3.5, (176, 190, 206, 255))
    rect(d, cx - 7, by - 14, cx + 7, by - 13, (216, 172, 78, 255))
    # Head & plumed silver helm
    hy = by - 30
    ell(d, cx, hy, 6, 6, (236, 196, 168, 255))
    ell(d, cx, hy - 3, 7, 5, (164, 178, 196, 255))
    poly(d, [(cx - 1, hy - 11), (cx + 5, hy - 10), (cx + 3, hy - 5), (cx - 2, hy - 6)], (186, 56, 68, 255))
    d.point((cx - 2, hy + 1), fill=(32, 42, 60, 255))
    d.point((cx + 2, hy + 1), fill=(32, 42, 60, 255))
    sheet.paste(add_pixel_outline(im1), (cw, 0))

    # NPC 2: Sera (Star-Scholar in burgundy mantle with glowing star-tome)
    im2 = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d = ImageDraw.Draw(im2)
    rect(d, cx - 4, by - 6, cx - 1, by, (58, 36, 46, 255))
    rect(d, cx + 1, by - 6, cx + 4, by, (58, 36, 46, 255))
    # Burgundy & gold robe
    poly(d, [(cx - 8, by - 23), (cx + 8, by - 23), (cx + 10, by - 5), (cx - 10, by - 5)], (118, 36, 58, 255))
    poly(d, [(cx - 4, by - 22), (cx + 4, by - 22), (cx + 5, by - 6), (cx - 5, by - 6)], (152, 52, 76, 255))
    rect(d, cx - 9, by - 7, cx + 9, by - 5, (232, 188, 86, 255))
    # Open glowing astral book
    rect(d, cx - 10, by - 17, cx - 3, by - 11, (226, 214, 182, 255))
    rect(d, cx - 9, by - 16, cx - 4, by - 12, (112, 236, 255, 255))
    # Silver hair & burgundy hood
    hy = by - 30
    ell(d, cx, hy - 1, 8, 8, (108, 32, 52, 255))
    ell(d, cx, hy + 1, 5.5, 5.5, (242, 208, 186, 255))
    rect(d, cx - 6, hy - 2, cx - 4, hy + 7, (206, 214, 232, 255))
    rect(d, cx + 4, hy - 2, cx + 6, hy + 7, (206, 214, 232, 255))
    rect(d, cx - 5, hy - 5, cx + 5, hy - 2, (224, 230, 244, 255))
    d.point((cx - 2, hy + 1), fill=(86, 64, 152, 255))
    d.point((cx + 2, hy + 1), fill=(86, 64, 152, 255))
    sheet.paste(add_pixel_outline(im2), (cw * 2, 0))

    path = os.path.join(SPRITE_DIR, "npcs.png")
    sheet.save(path)
    print(f"Saved {path} ({sheet.size})")


# ---------------------------------------------------------------------------
# 4. CORRUPTED ENEMIES SHEET (2 rows x 4 cols, 56x56 each -> 224x112)
# ---------------------------------------------------------------------------
def generate_enemies_sheet():
    cw, ch = 56, 56
    sheet = Image.new("RGBA", (cw * 4, ch * 2), (0, 0, 0, 0))

    # Row 0: Hollow Stalker (Shadow wolf-beast with ivory bone mask, facing LEFT)
    for c in range(4):
        im = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        cx, by = cw // 2, ch - 4
        bob = [0, -2, -1, 1][c]
        stride = [-3, 3, 2, -2][c]
        # Shadowy tail wisps
        poly(d, [(cx + 8, by - 16 + bob), (cx + 22, by - 24 - c), (cx + 18, by - 12 + bob)], (54, 38, 86, 255))
        poly(d, [(cx + 12, by - 18 + bob), (cx + 24, by - 28 + c), (cx + 18, by - 17 + bob)], (96, 64, 148, 255))
        # Legs
        rect(d, cx - 10 + stride, by - 12, cx - 6 + stride, by, (32, 26, 52, 255))
        rect(d, cx + 4 - stride, by - 12, cx + 8 - stride, by, (32, 26, 52, 255))
        rect(d, cx - 5 - stride, by - 10, cx - 2 - stride, by, (48, 38, 76, 255))
        rect(d, cx + 9 + stride, by - 10, cx + 12 + stride, by, (48, 38, 76, 255))
        # Hunched dark-obsidian body + mane
        ell(d, cx, by - 15 + bob, 14, 8, (38, 32, 62, 255))
        ell(d, cx - 6, by - 18 + bob, 9, 8, (58, 46, 92, 255))
        # Glowing violet-cyan spine runes
        for rx in [cx - 3, cx + 2, cx + 7]:
            rect(d, rx, by - 21 + bob, rx + 2, by - 19 + bob, (112, 232, 255, 255))
        # Cracked ivory bone wolf-mask facing LEFT
        poly(d, [
            (cx - 21, by - 15 + bob), (cx - 12, by - 25 + bob),
            (cx - 5, by - 24 + bob), (cx - 7, by - 13 + bob), (cx - 18, by - 11 + bob)
        ], (232, 224, 208, 255))
        # Mask horns
        poly(d, [(cx - 10, by - 24 + bob), (cx - 5, by - 34 + bob), (cx - 4, by - 23 + bob)], (196, 186, 172, 255))
        # Piercing glowing cyan eclipse eye
        rect(d, cx - 16, by - 18 + bob, cx - 12, by - 16 + bob, (92, 248, 255, 255))
        sheet.paste(add_pixel_outline(im), (c * cw, 0))

    # Row 1: Eclipse Sentinel (Haunted floating twilight knight with halberd, facing LEFT)
    for c in range(4):
        im = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        cx, by = cw // 2 + 2, ch - 4
        hover = int(math.sin(c * math.pi / 2.0) * 3)
        # Tattered floating cloak
        poly(d, [
            (cx - 9, by - 30 + hover), (cx + 9, by - 30 + hover),
            (cx + 13, by - 6 + hover), (cx + 5, by - 11 + hover),
            (cx, by - 5 + hover), (cx - 6, by - 11 + hover), (cx - 12, by - 6 + hover)
        ], (46, 36, 78, 255))
        # Obsidian chestplate & glowing teal core
        rect(d, cx - 7, by - 30 + hover, cx + 7, by - 16 + hover, (62, 68, 92, 255))
        ell(d, cx - 1, by - 23 + hover, 3.5, 4.5, (84, 238, 246, 255))
        d.point((cx - 1, by - 23 + hover), fill=(255, 255, 255, 255))
        # Spiked pauldrons
        poly(d, [(cx - 13, by - 32 + hover), (cx - 5, by - 34 + hover), (cx - 5, by - 26 + hover)], (96, 106, 134, 255))
        poly(d, [(cx + 13, by - 32 + hover), (cx + 5, by - 34 + hover), (cx + 5, by - 26 + hover)], (96, 106, 134, 255))
        # Horned twilight helm
        ell(d, cx, by - 36 + hover, 6.5, 6.5, (52, 58, 82, 255))
        rect(d, cx - 5, by - 37 + hover, cx + 1, by - 35 + hover, (108, 242, 255, 255))  # visor glow
        poly(d, [(cx - 5, by - 40 + hover), (cx - 10, by - 49 + hover), (cx - 2, by - 42 + hover)], (184, 152, 82, 255))
        poly(d, [(cx + 4, by - 40 + hover), (cx + 9, by - 49 + hover), (cx + 2, by - 42 + hover)], (184, 152, 82, 255))
        # Sweeping amethyst-obsidian halberd on left
        swing = [-2, -6, 2, 0][c]
        d.line([(cx - 11, by - 42 + hover + swing), (cx - 11, by - 6 + hover)], fill=(122, 114, 146, 255), width=2)
        poly(d, [
            (cx - 11, by - 44 + hover + swing), (cx - 24, by - 37 + hover + swing),
            (cx - 21, by - 27 + hover + swing), (cx - 11, by - 32 + hover + swing)
        ], (166, 98, 232, 255))
        d.line([(cx - 23, by - 37 + hover + swing), (cx - 20, by - 28 + hover + swing)], fill=(228, 212, 255, 255), width=2)
        sheet.paste(add_pixel_outline(im), (c * cw, ch))

    path = os.path.join(SPRITE_DIR, "enemies.png")
    sheet.save(path)
    print(f"Saved {path} ({sheet.size})")


# ---------------------------------------------------------------------------
# 5. COLOSSAL BOSS: AURELION, THE ECLIPSE WARDEN (1x4 strip, 160x160 -> 640x160)
# ---------------------------------------------------------------------------
def draw_boss_frame(frame: int, size=160):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, by = 78, size - 5
    breath = int(math.sin(frame * math.pi / 2.0) * 2.0)
    halo_rot = frame * (math.pi / 12.0)

    # Palette: Ancient mossy-bronze, obsidian stone, turquoise starlight crystals, astral gold
    stone_dk = (34, 42, 54, 255)
    stone_md = (56, 68, 82, 255)
    stone_hi = (88, 102, 118, 255)
    moss = (64, 108, 78, 255)
    bronze_dk = (118, 86, 44, 255)
    bronze_md = (176, 134, 62, 255)
    gold_hi = (248, 218, 118, 255)
    cyan_dk = (42, 148, 174, 255)
    cyan_md = (86, 224, 242, 255)
    cyan_hi = (212, 252, 255, 255)
    banner_dk = (32, 62, 74, 255)

    # 1. Floating Golden Astrolabe Halo Ring behind shoulders
    hx, hy = cx - 4, by - 90 + breath
    for r_ring, w_ring, col in [(42, 3, bronze_md), (40, 1, gold_hi), (31, 2, cyan_dk)]:
        d.ellipse([hx - r_ring, hy - r_ring, hx + r_ring, hy + r_ring], outline=col, width=w_ring)
    # Orbiting astrolabe star nodes on ring
    for k in range(8):
        ang = halo_rot + k * (math.pi / 4.0)
        sx = hx + math.cos(ang) * 41
        sy = hy + math.sin(ang) * 41
        ell(d, sx, sy, 3.2, 3.2, gold_hi if k % 2 == 0 else cyan_md)

    # 2. Flowing Tattered Astral Banners / Mantle behind torso
    for bx_off, sway in [(-24, -2), (-8, 1), (10, 2), (24, -1)]:
        poly(d, [
            (cx + bx_off - 6, by - 66 + breath),
            (cx + bx_off + 6, by - 66 + breath),
            (cx + bx_off + 9 + sway * (frame % 2), by - 16),
            (cx + bx_off + sway, by - 24),
            (cx + bx_off - 7 + sway, by - 14),
        ], banner_dk)
        d.line([(cx + bx_off, by - 62 + breath), (cx + bx_off + sway, by - 26)], fill=bronze_md, width=2)

    # 3. Four Powerful Armored Stag-Guardian Legs & Hooves (3/4 heroic stance facing RIGHT)
    legs = [
        (cx - 32, by - 46, cx - 42, by - 22, cx - 36, by),  # far back leg
        (cx - 14, by - 44, cx - 18, by - 20, cx - 12, by),  # near back leg
        (cx + 14, by - 48, cx + 10, by - 22, cx + 16, by),  # far front leg
        (cx + 28, by - 48, cx + 38, by - 24, cx + 32, by),  # near front leg (heroic stride)
    ]
    for idx, (x0, y0, xm, ym, x1, y1) in enumerate(legs):
        col_leg = stone_dk if idx in (0, 2) else stone_md
        d.line([(x0, y0 + breath), (xm, ym)], fill=col_leg, width=10)
        d.line([(xm, ym), (x1, y1 - 4)], fill=col_leg, width=8)
        # Bronze knee guards & hooves
        ell(d, xm, ym, 5.5, 4.5, bronze_md)
        rect(d, x1 - 5, y1 - 7, x1 + 5, y1, bronze_dk)
        rect(d, x1 - 4, y1 - 3, x1 + 4, y1 - 1, gold_hi)

    # 4. Armored Mossy-Stone & Bronze Torso (majestic stag-sentinel body)
    ell(d, cx - 4, by - 58 + breath, 38, 22, stone_md)
    ell(d, cx + 16, by - 66 + breath, 24, 21, stone_hi)
    # Moss patches on flanks
    ell(d, cx - 16, by - 68 + breath, 12, 6, moss)
    ell(d, cx + 4, by - 76 + breath, 10, 5, moss)
    # Ornate bronze saddle/breastplate armor plates
    poly(d, [
        (cx - 26, by - 68 + breath), (cx + 12, by - 78 + breath),
        (cx + 28, by - 58 + breath), (cx - 18, by - 48 + breath)
    ], bronze_dk)
    poly(d, [
        (cx - 20, by - 66 + breath), (cx + 10, by - 74 + breath),
        (cx + 22, by - 60 + breath), (cx - 12, by - 52 + breath)
    ], bronze_md)
    # Glowing Turquoise Astral Rune Core on Chest
    ell(d, cx + 26, by - 64 + breath, 8, 10, cyan_dk)
    ell(d, cx + 27, by - 64 + breath, 5, 7, cyan_md)
    ell(d, cx + 27, by - 64 + breath, 2.5, 3.5, cyan_hi)
    # Shoulder armor filigree
    ell(d, cx + 18, by - 76 + breath, 13, 8, bronze_md)
    ell(d, cx + 18, by - 78 + breath, 9, 4, gold_hi)

    # 5. Regal Neck & Horned Celestial Stag Head (facing RIGHT)
    poly(d, [
        (cx + 10, by - 76 + breath), (cx + 28, by - 74 + breath),
        (cx + 38, by - 102 + breath), (cx + 22, by - 104 + breath)
    ], stone_md)
    # Glowing rune stripes along neck
    for ny in range(by - 96, by - 78, 6):
        d.line([(cx + 18, ny + breath), (cx + 31, ny + 2 + breath)], fill=cyan_md, width=2)
    # Sculpted Head & Snout
    poly(d, [
        (cx + 22, by - 108 + breath), (cx + 40, by - 108 + breath),
        (cx + 54, by - 96 + breath), (cx + 48, by - 90 + breath),
        (cx + 24, by - 94 + breath)
    ], stone_hi)
    # Gold face crown mask
    poly(d, [(cx + 26, by - 108 + breath), (cx + 42, by - 106 + breath), (cx + 48, by - 98 + breath), (cx + 30, by - 100 + breath)], bronze_md)
    # Glowing cyan eyes
    rect(d, cx + 38, by - 102 + breath, cx + 43, by - 99 + breath, cyan_hi)

    # 6. Colossal Crystalline Turquoise-and-Gold Antlers! (Signature HD-2D Boss Silhouette)
    ax, ay = cx + 28, by - 104 + breath
    antler_branches = [
        # Left/Back sweeping crown antler
        [(ax - 2, ay), (ax - 18, ay - 15), (ax - 38, ay - 22), (ax - 54, ay - 13)],
        [(ax - 18, ay - 15), (ax - 28, ay - 30), (ax - 35, ay - 37)],
        [(ax - 34, ay - 21), (ax - 45, ay - 33)],
        [(ax - 10, ay - 9), (ax - 12, ay - 28)],
        # Right/Front sweeping crown antler
        [(ax + 4, ay - 2), (ax + 16, ay - 16), (ax + 34, ay - 24), (ax + 45, ay - 18)],
        [(ax + 16, ay - 16), (ax + 22, ay - 32), (ax + 27, ay - 38)],
        [(ax + 28, ay - 22), (ax + 40, ay - 32)],
        [(ax + 8, ay - 9), (ax + 6, ay - 29)],
    ]
    for br in antler_branches:
        for i in range(len(br) - 1):
            w = 5 if i == 0 else (3 if i == 1 else 2)
            d.line([br[i], br[i + 1]], fill=bronze_md if i == 0 else cyan_dk, width=w + 2)
            d.line([br[i], br[i + 1]], fill=cyan_md if i > 0 else gold_hi, width=w)
        # Luminous crystal tip
        tx, ty = br[-1]
        ell(d, tx, ty, 3.5, 3.5, cyan_hi)
        # Hanging golden lantern charms on lower antler branches
        if len(br) >= 3:
            mx, my = br[1]
            d.line([(mx, my), (mx, my + 8)], fill=gold_hi, width=1)
            ell(d, mx, my + 10, 2.5, 3, (255, 236, 148, 255))

    im = add_pixel_outline(im)
    return im


def generate_boss_sheet():
    size = 160
    sheet = Image.new("RGBA", (size * 4, size), (0, 0, 0, 0))
    for f in range(4):
        sheet.paste(draw_boss_frame(f, size), (f * size, 0))
    path = os.path.join(SPRITE_DIR, "boss_aurelion.png")
    sheet.save(path)
    print(f"Saved {path} ({sheet.size})")


# ---------------------------------------------------------------------------
# 6. LYRA DIALOGUE PORTRAIT (64x64 pixel art)
# ---------------------------------------------------------------------------
def generate_lyra_portrait():
    size = 64
    im = Image.new("RGBA", (size, size), (22, 26, 48, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(99)
    # Starry twilight indigo gradient background
    for y in range(size):
        for x in range(size):
            r = clamp(22 + (y / size) * 18)
            g = clamp(26 + (y / size) * 20)
            b = clamp(52 + (y / size) * 26)
            im.putpixel((x, y), (r, g, b, 255))
    for _ in range(28):
        sx, sy = rng.randrange(size), rng.randrange(46)
        im.putpixel((sx, sy), rng.choice([(255, 244, 196, 255), (146, 232, 255, 255), (180, 192, 224, 255)]))

    # Shoulders & cloak
    poly(d, [(6, 63), (14, 46), (50, 46), (58, 63)], (34, 46, 86, 255))
    poly(d, [(20, 48), (44, 48), (40, 63), (24, 63)], (236, 228, 210, 255))
    poly(d, [(12, 46), (24, 46), (28, 58), (10, 63)], (50, 68, 122, 255))
    poly(d, [(52, 46), (40, 46), (36, 58), (54, 63)], (50, 68, 122, 255))
    rect(d, 29, 51, 35, 55, (246, 208, 102, 255))  # star brooch

    # Back hair & neck
    ell(d, 32, 28, 18, 19, (132, 58, 28, 255))
    rect(d, 28, 39, 36, 48, (226, 180, 152, 255))
    # Face
    ell(d, 32, 29, 12.5, 13.5, (246, 210, 182, 255))
    # Cheek warmth
    ell(d, 24, 33, 2.5, 1.5, (238, 168, 152, 255))
    ell(d, 40, 33, 2.5, 1.5, (238, 168, 152, 255))
    # Eyes (crisp anime-pixel teal-gold)
    for ex in (25, 36):
        rect(d, ex, 27, ex + 4, 32, (26, 30, 44, 255))
        rect(d, ex + 1, 28, ex + 3, 31, (54, 174, 194, 255))
        rect(d, ex + 1, 30, ex + 3, 31, (148, 236, 240, 255))
        d.point((ex + 1, 28), fill=(255, 255, 255, 255))
    # Determined slight smile
    d.line([(29, 37), (35, 37)], fill=(176, 114, 96, 255), width=1)
    # Amber bangs & flowing side locks
    poly(d, [(15, 26), (18, 12), (46, 12), (49, 26), (43, 22), (37, 25), (32, 20), (26, 25), (21, 22)], (192, 96, 44, 255))
    rect(d, 15, 24, 20, 45, (176, 84, 38, 255))
    rect(d, 44, 24, 49, 45, (176, 84, 38, 255))
    # Hair highlight band
    d.arc([19, 13, 45, 25], start=200, end=340, fill=(242, 164, 82, 255), width=2)
    # Silver hair ribbon
    poly(d, [(42, 14), (51, 12), (49, 19), (43, 18)], (216, 232, 248, 255))
    # Warm glowing tiny lantern in bottom-right corner casting rim glow
    ell(d, 54, 54, 6, 7, (255, 220, 122, 255))
    ell(d, 54, 54, 3, 4, (255, 252, 226, 255))
    # Decorative gold pixel corner accents
    d.rectangle([0, 0, size - 1, size - 1], outline=(196, 156, 78, 255), width=2)
    path = os.path.join(SPRITE_DIR, "lyra_portrait.png")
    im.save(path)
    print(f"Saved {path} ({im.size})")


# ---------------------------------------------------------------------------
# 7. CURVED-TREE PIXEL FOLIAGE CLUSTER CARDS (Octopath Tree Technique!)
# ---------------------------------------------------------------------------
def make_foliage_card(filename, palette, berry_col=None, seed=1):
    """Create a 64x64 crisp pixel-art leaf cluster tuft for curved bowl-shaped 3D cards."""
    rng = random.Random(seed)
    size = 64
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Build organic layered leaf cluster silhouette (dark bottom -> bright sunlit top!)
    # Base silhouette blobs
    blobs = []
    for _ in range(34):
        ang = rng.uniform(0, 2 * math.pi)
        rad = rng.uniform(0, 19)
        bx = 32 + math.cos(ang) * rad * 1.15
        by = 33 + math.sin(ang) * rad * 0.95
        br = rng.uniform(4.5, 8.5)
        blobs.append((bx, by, br))

    # Draw dark base leaves first
    for bx, by, br in blobs:
        ell(d, bx, by + 2, br, br * 0.85, palette[0])
    # Midtone foliage
    for bx, by, br in blobs:
        if by < 44:
            ell(d, bx, by, br * 0.9, br * 0.78, palette[1])
    # Upper-mid foliage
    for bx, by, br in blobs:
        if by < 36:
            ell(d, bx - 0.5, by - 1.2, br * 0.75, br * 0.65, palette[2])
    # Crisp pixel leaf highlights on crown
    for bx, by, br in blobs:
        if by < 29 and rng.random() < 0.75:
            ell(d, bx - 1, by - 2.5, br * 0.52, br * 0.44, palette[3])

    # Crisp pixel texture noise (discrete leaf clusters)
    px = im.load()
    for y in range(2, size - 2):
        for x in range(2, size - 2):
            if px[x, y][3] > 200 and rng.random() < 0.14:
                # Carve tiny micro-gaps near edges or add pixel leaf stipple
                dist_c = math.hypot((x - 32) / 26.0, (y - 32) / 24.0)
                if dist_c > 0.82 and rng.random() < 0.45:
                    px[x, y] = (0, 0, 0, 0)
                else:
                    idx = 3 if y < 24 else (2 if y < 34 else (1 if y < 44 else 0))
                    px[x, y] = palette[idx]

    if berry_col:
        for _ in range(10):
            bx = rng.randint(18, 46)
            by = rng.randint(18, 44)
            if px[bx, by][3] > 200:
                rect(d, bx, by, bx + 1, by + 1, berry_col)

    im = add_pixel_outline(im, outline_col=(20, 26, 28, 255))
    path = os.path.join(TEX_DIR, filename)
    im.save(path)
    print(f"Saved {path} ({im.size})")


if __name__ == "__main__":
    generate_lyra_walk_sheet()
    generate_lyra_combat_sheet()
    generate_npcs_sheet()
    generate_enemies_sheet()
    generate_boss_sheet()
    generate_lyra_portrait()

    make_foliage_card(
        "foliage_emerald.png",
        [(24, 52, 44, 255), (38, 82, 62, 255), (62, 118, 78, 255), (108, 162, 102, 255)],
        seed=11,
    )
    make_foliage_card(
        "foliage_autumn.png",
        [(98, 38, 26, 255), (156, 68, 34, 255), (212, 118, 42, 255), (248, 186, 76, 255)],
        seed=22,
    )
    make_foliage_card(
        "foliage_blossom.png",
        [(108, 52, 86, 255), (168, 92, 134, 255), (218, 146, 184, 255), (250, 206, 228, 255)],
        seed=33,
    )
    make_foliage_card(
        "foliage_bush.png",
        [(28, 56, 40, 255), (48, 90, 56, 255), (76, 126, 72, 255), (118, 166, 94, 255)],
        berry_col=(255, 214, 96, 255),
        seed=44,
    )
    print("All HD-2D sprites & foliage cards generated!")
