#!/usr/bin/env python3
"""
Generate authentic, 100% OPAQUE handcrafted 16-bit/32-bit JRPG pixel-art UI assets
(zero translucent glass, zero thin vector CSS lines).
All assets are crafted at native pixel-art resolution and rendered in Godot with
TEXTURE_FILTER_NEAREST at 2x integer scale for crisp HD-2D pixel cohesion.
"""

import math
import os
import random
from PIL import Image

OUT_DIR = "/Users/li/Desktop/Game1-/assets/ui"
os.makedirs(OUT_DIR, exist_ok=True)


def clamp(v, lo=0, hi=255):
    return max(lo, min(hi, int(v)))


def draw_9slice_frame(
    size: int,
    fill_a: tuple,
    fill_b: tuple,
    outer_ink: tuple,
    rim_hi: tuple,
    rim_mid: tuple,
    rim_lo: tuple,
    inner_dk: tuple,
    rivet_hi: tuple,
    rivet_lo: tuple,
    corner_style: str = "ornate",
    seed: int = 11,
) -> Image.Image:
    """Create a 100% opaque pixel-art 9-slice RPG window texture."""
    rng = random.Random(seed)
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()

    # 1. Cut 1px outer corners for authentic beveled pixel silhouette (still crisp, not rounded!)
    def in_frame(x, y):
        if (x == 0 or x == size - 1) and (y == 0 or y == size - 1):
            return False
        return True

    # 2. Fill 100% opaque richly dithered interior
    for y in range(size):
        for x in range(size):
            if not in_frame(x, y):
                continue
            # Subtle woven / parchment / carved stone pixel grain
            checker = ((x + y) % 2 == 0)
            base = fill_a if checker else fill_b
            # Subtle vignette toward edges inside interior
            d_edge = min(x, y, size - 1 - x, size - 1 - y)
            if d_edge < 6:
                shade = -6 * (6 - d_edge) // 3
            else:
                shade = rng.randint(-3, 3)
            px[x, y] = (
                clamp(base[0] + shade),
                clamp(base[1] + shade),
                clamp(base[2] + shade),
                255,
            )

    # 3. Outer dark pixel ink outline (1px)
    for x in range(1, size - 1):
        px[x, 0] = (*outer_ink, 255)
        px[x, size - 1] = (*outer_ink, 255)
    for y in range(1, size - 1):
        px[0, y] = (*outer_ink, 255)
        px[size - 1, y] = (*outer_ink, 255)
    # Diagonal pixel corner caps
    for cx, cy in [(1, 1), (size - 2, 1), (1, size - 2), (size - 2, size - 2)]:
        px[cx, cy] = (*outer_ink, 255)

    # 4. Chunky 3px beveled hammered-brass / carved-iron border
    # Layer 1 (outer bevel: top/left bright highlight, bottom/right deep shadow)
    for x in range(2, size - 2):
        px[x, 1] = (*rim_hi, 255)
        px[x, size - 2] = (*rim_lo, 255)
    for y in range(2, size - 2):
        px[1, y] = (*rim_hi, 255)
        px[size - 2, y] = (*rim_lo, 255)

    # Layer 2 (mid bronze body with subtle hammered pixel texture)
    for x in range(2, size - 2):
        c1 = rim_mid if (x % 3 != 0) else rim_hi
        c2 = rim_mid if (x % 3 != 0) else rim_lo
        px[x, 2] = (*c1, 255)
        px[x, size - 3] = (*c2, 255)
    for y in range(2, size - 2):
        c1 = rim_mid if (y % 3 != 0) else rim_hi
        c2 = rim_mid if (y % 3 != 0) else rim_lo
        px[2, y] = (*c1, 255)
        px[size - 3, y] = (*c2, 255)

    # Layer 3 (inner recessed shadow bevel separating metal frame from solid panel)
    for x in range(3, size - 3):
        px[x, 3] = (*inner_dk, 255)
        px[x, size - 4] = (*rim_lo, 255)
    for y in range(3, size - 3):
        px[3, y] = (*inner_dk, 255)
        px[size - 4, y] = (*rim_lo, 255)

    # Layer 4 (innermost dark ink line)
    for x in range(4, size - 4):
        px[x, 4] = (*outer_ink, 255)
        px[x, size - 5] = (*inner_dk, 255)
    for y in range(4, size - 4):
        px[4, y] = (*outer_ink, 255)
        px[size - 5, y] = (*inner_dk, 255)

    # 5. Handcrafted pixel-art corner brackets & hammered rivets
    corners = [
        (1, 1, 1, 1),
        (size - 2, 1, -1, 1),
        (1, size - 2, 1, -1),
        (size - 2, size - 2, -1, -1),
    ]
    for ox, oy, dx, dy in corners:
        # L-shaped thicker brass corner plate
        for k in range(1, 7):
            px[ox + dx * k, oy + dy * 1] = (*(rim_hi if dy > 0 else rim_mid), 255)
            px[ox + dx * 1, oy + dy * k] = (*(rim_hi if dx > 0 else rim_mid), 255)
            px[ox + dx * k, oy + dy * 2] = (*rim_mid, 255)
            px[ox + dx * 2, oy + dy * k] = (*rim_mid, 255)
        # Corner square clasp & shiny pixel rivet
        for i in range(1, 5):
            for j in range(1, 5):
                px[ox + dx * i, oy + dy * j] = (*rim_mid, 255)
        px[ox + dx * 2, oy + dy * 2] = (*rivet_hi, 255)
        px[ox + dx * 3, oy + dy * 2] = (*rim_hi, 255)
        px[ox + dx * 2, oy + dy * 3] = (*rim_hi, 255)
        px[ox + dx * 3, oy + dy * 3] = (*rivet_lo, 255)
        px[ox + dx * 4, oy + dy * 4] = (*outer_ink, 255)

        if corner_style == "ornate":
            # Tiny inward pixel-art filigree step
            px[ox + dx * 5, oy + dy * 3] = (*rim_lo, 255)
            px[ox + dx * 3, oy + dy * 5] = (*rim_lo, 255)
            px[ox + dx * 4, oy + dy * 5] = (*rim_hi, 255)
            px[ox + dx * 5, oy + dy * 4] = (*rim_hi, 255)
            px[ox + dx * 5, oy + dy * 5] = (*rivet_hi, 255)
            px[ox + dx * 6, oy + dy * 5] = (*outer_ink, 255)
            px[ox + dx * 5, oy + dy * 6] = (*outer_ink, 255)

    return im


def save_2x(im: Image.Image, name: str) -> None:
    """Save at exact 2x nearest-neighbor integer scale so every pixel block is chunky & crisp on 1280x720."""
    big = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
    big.save(os.path.join(OUT_DIR, name))


def make_panel_textures():
    # 1. Main Dark Walnut & Hammered Brass RPG Frame (for status plaque & dialogue)
    # 100% OPAQUE warm dark umber-slate tapestry (like Octopath/Chrono Trigger, zero translucent glass!)
    main_panel = draw_9slice_frame(
        48,
        fill_a=(36, 31, 28),
        fill_b=(31, 26, 24),
        outer_ink=(14, 11, 10),
        rim_hi=(232, 200, 126),
        rim_mid=(168, 128, 68),
        rim_lo=(96, 68, 34),
        inner_dk=(54, 42, 30),
        rivet_hi=(255, 238, 178),
        rivet_lo=(74, 50, 24),
        corner_style="ornate",
        seed=101,
    )
    save_2x(main_panel, "panel_brass.png")

    # 2. Warm Aged Parchment Nameplate / Tab Frame (100% OPAQUE antique vellum!)
    parchment_tab = draw_9slice_frame(
        36,
        fill_a=(218, 198, 156),
        fill_b=(208, 188, 146),
        outer_ink=(22, 16, 12),
        rim_hi=(236, 204, 134),
        rim_mid=(166, 124, 66),
        rim_lo=(98, 68, 36),
        inner_dk=(150, 124, 84),
        rivet_hi=(255, 240, 186),
        rivet_lo=(84, 58, 28),
        corner_style="simple",
        seed=202,
    )
    save_2x(parchment_tab, "panel_parchment.png")

    # 3. Heavy Carved Obsidian & Bronze Boss Frame (100% OPAQUE dark slate iron!)
    boss_panel = draw_9slice_frame(
        48,
        fill_a=(28, 24, 30),
        fill_b=(23, 20, 26),
        outer_ink=(10, 8, 12),
        rim_hi=(212, 166, 98),
        rim_mid=(140, 96, 54),
        rim_lo=(76, 48, 28),
        inner_dk=(44, 34, 40),
        rivet_hi=(246, 212, 140),
        rivet_lo=(62, 38, 22),
        corner_style="ornate",
        seed=303,
    )
    save_2x(boss_panel, "panel_boss.png")

    # 4. Solid Pixel-Art Button States (normal / hover / pressed)
    btn_norm = draw_9slice_frame(
        36,
        fill_a=(46, 38, 32),
        fill_b=(41, 33, 28),
        outer_ink=(14, 10, 8),
        rim_hi=(222, 186, 112),
        rim_mid=(156, 118, 62),
        rim_lo=(88, 62, 32),
        inner_dk=(62, 48, 34),
        rivet_hi=(252, 232, 166),
        rivet_lo=(72, 48, 22),
        corner_style="simple",
        seed=401,
    )
    save_2x(btn_norm, "btn_normal.png")

    btn_hover = draw_9slice_frame(
        36,
        fill_a=(72, 56, 40),
        fill_b=(64, 49, 35),
        outer_ink=(14, 10, 8),
        rim_hi=(255, 232, 152),
        rim_mid=(206, 160, 82),
        rim_lo=(122, 86, 40),
        inner_dk=(92, 68, 42),
        rivet_hi=(255, 248, 210),
        rivet_lo=(102, 70, 30),
        corner_style="simple",
        seed=402,
    )
    save_2x(btn_hover, "btn_hover.png")

    # 5. Recessed Pixel Portrait Frame (32x32)
    port_frame = draw_9slice_frame(
        32,
        fill_a=(24, 22, 32),
        fill_b=(20, 18, 28),
        outer_ink=(12, 9, 8),
        rim_hi=(224, 190, 116),
        rim_mid=(152, 116, 62),
        rim_lo=(82, 58, 30),
        inner_dk=(34, 28, 38),
        rivet_hi=(252, 234, 170),
        rivet_lo=(68, 46, 22),
        corner_style="simple",
        seed=501,
    )
    save_2x(port_frame, "portrait_frame.png")

    # 6. Tiny Solid Pixel Keycap Plaque (20x20 9-slice for bottom-left key hints)
    keycap = draw_9slice_frame(
        20,
        fill_a=(44, 39, 34),
        fill_b=(38, 33, 29),
        outer_ink=(12, 10, 9),
        rim_hi=(192, 168, 122),
        rim_mid=(126, 104, 68),
        rim_lo=(72, 56, 36),
        inner_dk=(52, 44, 36),
        rivet_hi=(216, 194, 146),
        rivet_lo=(66, 50, 32),
        corner_style="simple",
        seed=601,
    )
    save_2x(keycap, "keycap_frame.png")


def make_bar_textures():
    """Chunky pixel-art gauge trough & shaded fills (100% opaque, crisp pixel shading)."""
    w, h = 24, 10
    bg = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = bg.load()
    for y in range(h):
        for x in range(w):
            if y == 0 or y == h - 1 or x == 0 or x == w - 1:
                px[x, y] = (14, 11, 10, 255)
            elif y == 1 or x == 1:
                px[x, y] = (74, 58, 40, 255)
            elif y == h - 2 or x == w - 2:
                px[x, y] = (138, 108, 66, 255)
            elif y == 2:
                px[x, y] = (20, 17, 16, 255)
            else:
                px[x, y] = (32, 27, 25, 255)
    save_2x(bg, "bar_trough.png")

    def make_fill(name, hi, mid, lo, notch):
        im = Image.new("RGBA", (16, 6), (0, 0, 0, 255))
        p = im.load()
        for y in range(6):
            for x in range(16):
                if y == 0:
                    c = hi
                elif y == 1:
                    c = hi if (x % 2 == 0) else mid
                elif y <= 3:
                    c = mid
                elif y == 4:
                    c = lo if (x % 2 == 0) else mid
                else:
                    c = lo
                if x == 15:
                    c = notch
                p[x, y] = (*c, 255)
        save_2x(im, name)

    make_fill("bar_hp_fill.png", (152, 232, 134), (74, 174, 86), (40, 112, 56), (26, 74, 38))
    make_fill("bar_sp_fill.png", (156, 232, 248), (68, 166, 208), (36, 104, 146), (24, 68, 98))
    make_fill("bar_boss_p1.png", (246, 138, 112), (196, 62, 54), (128, 30, 32), (82, 18, 22))
    make_fill("bar_boss_p2.png", (255, 234, 142), (222, 152, 48), (150, 88, 24), (96, 54, 16))


def make_pixel_icons():
    """Crisp pixel-art HUD icons at 2x integer pixel scale."""
    def save_grid(name, grid, pal):
        h = len(grid)
        w = len(grid[0])
        im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = im.load()
        for y, row in enumerate(grid):
            for x, ch in enumerate(row):
                if ch in pal:
                    px[x, y] = pal[ch]
        save_2x(im, name)

    # Brazier lit flame gem (11x11)
    save_grid(
        "icon_brazier_lit.png",
        [
            ".....k.....",
            "....kyk....",
            "...kywyk...",
            "..koywyok..",
            ".koywwwyok.",
            ".kooywyook.",
            "..koyyyok..",
            "...koyok...",
            "....kok....",
            ".....k.....",
            "...........",
        ],
        {
            "k": (20, 14, 10, 255),
            "o": (212, 118, 34, 255),
            "y": (252, 208, 78, 255),
            "w": (255, 250, 214, 255),
        },
    )

    # Brazier unlit iron socket (11x11)
    save_grid(
        "icon_brazier_dim.png",
        [
            ".....k.....",
            "....kmk....",
            "...kmdmk...",
            "..kmdddmk..",
            ".kmdddddmk.",
            ".kmdllldmk.",
            "..kmdddmk..",
            "...kmdmk...",
            "....kmk....",
            ".....k.....",
            "...........",
        ],
        {
            "k": (16, 13, 12, 255),
            "m": (118, 102, 78, 255),
            "d": (46, 40, 36, 255),
            "l": (66, 58, 52, 255),
        },
    )

    # Pixel Heart Icon (11x10)
    save_grid(
        "icon_hp.png",
        [
            "..kk...kk..",
            ".khhk.krrk.",
            "khwrkrkrrrk",
            "khwrrrrrrrk",
            "krrrrrrrrdk",
            ".krrrrrrdk.",
            "..krrrrdk..",
            "...krrdk...",
            "....kdk....",
            ".....k.....",
        ],
        {
            "k": (22, 12, 12, 255),
            "w": (255, 224, 210, 255),
            "h": (244, 124, 114, 255),
            "r": (204, 54, 58, 255),
            "d": (132, 28, 38, 255),
        },
    )

    # Pixel Starlight Lantern/Star Icon (11x10)
    save_grid(
        "icon_sp.png",
        [
            ".....k.....",
            "....kck....",
            "...kcwck...",
            ".kkcwwwckk.",
            "kcwwwwwwwck",
            ".kccwwwcck.",
            "..kccwcck..",
            "...kcdck...",
            "....kdk....",
            ".....k.....",
        ],
        {
            "k": (14, 18, 26, 255),
            "w": (236, 252, 255, 255),
            "c": (106, 216, 244, 255),
            "d": (44, 126, 168, 255),
        },
    )

    # Pixel Dialogue Continue Arrow (11x7)
    save_grid(
        "icon_cursor.png",
        [
            "kkkkkkkkkkk",
            "khhhhhhhhhk",
            ".kgggggggk.",
            "..kgggggk..",
            "...kgggk...",
            "....kgk....",
            ".....k.....",
        ],
        {
            "k": (20, 14, 10, 255),
            "h": (255, 240, 174, 255),
            "g": (212, 164, 72, 255),
        },
    )

    # Pixel Boss Skull/Antler Emblem (15x13)
    save_grid(
        "icon_boss.png",
        [
            ".k...........k.",
            "kck..k...k..kck",
            ".kckkck.kckkck.",
            "..kcck...kcck..",
            "...kkbbbbbkk...",
            "..kbbgggggbbk..",
            "..kbgkgkgkgbk..",
            "..kbgckgkcgbk..",
            "...kgggggggk...",
            "....kggbggk....",
            ".....kgggk.....",
            "......kkk......",
            "...............",
        ],
        {
            "k": (14, 10, 12, 255),
            "c": (118, 238, 242, 255),
            "b": (122, 86, 48, 255),
            "g": (224, 184, 106, 255),
        },
    )


def make_compass_dial():
    """100% OPAQUE handcrafted pixel-art aged parchment & hammered brass compass dial (64x64)."""
    sz = 64
    im = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    px = im.load()
    cx = cy = sz / 2.0 - 0.5
    rng = random.Random(707)

    for y in range(sz):
        for x in range(sz):
            dx = x - cx
            dy = y - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)

            if r > 30.8:
                continue
            elif r > 29.5:
                # Crisp dark pixel outline
                px[x, y] = (18, 13, 10, 255)
            elif r > 26.2:
                # Chunky beveled hammered-brass ring bezel
                light = -dx * 0.7 - dy * 0.7
                if light > 8:
                    c = (232, 198, 122)
                elif light > -6:
                    c = (168, 128, 66)
                else:
                    c = (94, 66, 34)
                # Subtle bezel notch ticks every 22.5 deg
                deg = (math.degrees(ang) + 360.0) % 22.5
                if deg < 3.0 or deg > 19.5:
                    c = (clamp(c[0] - 28), clamp(c[1] - 24), clamp(c[2] - 18))
                px[x, y] = (*c, 255)
            elif r > 25.0:
                # Inner bezel dark ink line
                px[x, y] = (28, 20, 14, 255)
            elif r > 23.8:
                # Inner parchment shadow ring
                px[x, y] = (158, 136, 98, 255)
            else:
                # 100% OPAQUE warm aged hand-drawn fantasy parchment map background!
                checker = 4 if ((x + y) % 2 == 0) else -4
                edge_darken = int(max(0.0, (r - 16.0) * 3.2))
                noise = rng.randint(-5, 5)
                base_r = clamp(214 - edge_darken + checker + noise)
                base_g = clamp(194 - edge_darken + checker + noise)
                base_b = clamp(150 - edge_darken + checker + noise)
                # Subtle cartographic crosshair & compass rose lines
                if abs(dx) < 0.7 or abs(dy) < 0.7:
                    if (int(abs(dx + dy)) % 2) == 0:
                        base_r, base_g, base_b = clamp(base_r - 24), clamp(base_g - 22), clamp(base_b - 18)
                elif abs(r - 13.0) < 0.65:
                    base_r, base_g, base_b = clamp(base_r - 18), clamp(base_g - 16), clamp(base_b - 14)
                px[x, y] = (base_r, base_g, base_b, 255)

    # 4 cardinal brass rivets on the bezel (N=crimson jewel pin, E/S/W=gold rivets)
    rivets = [
        (31, 3, (226, 72, 62), (255, 168, 142)),   # North red-gold pin
        (31, 60, (206, 166, 88), (255, 236, 174)), # South
        (3, 31, (206, 166, 88), (255, 236, 174)),  # West
        (60, 31, (206, 166, 88), (255, 236, 174)), # East
    ]
    for rx, ry, col_m, col_h in rivets:
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                if abs(dx) + abs(dy) <= 2:
                    px[rx + dx, ry + dy] = (18, 12, 10, 255)
        for dy in range(-1, 2):
            for dx in range(-1, 2):
                px[rx + dx, ry + dy] = (*col_m, 255)
        px[rx, ry] = (*col_h, 255)

    save_2x(im, "compass_dial.png")


def make_title_emblem():
    """Handcrafted 48x24 pixel-art golden lantern & astral wing crest for Title Screen."""
    w, h = 48, 24
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    cx = w // 2

    # Horizontal ornate pixel brass divider wings
    for dx in range(5, 21):
        y = 12
        col = (228, 194, 118) if dx < 14 else (164, 126, 68)
        for sx in (-1, 1):
            x = cx + sx * dx
            px[x, y] = (*col, 255)
            px[x, y - 1] = (18, 13, 10, 255)
            px[x, y + 1] = (18, 13, 10, 255)
            if dx in (8, 13, 18):
                px[x, y - 1] = (242, 214, 142, 255)
                px[x, y - 2] = (18, 13, 10, 255)
                px[x, y + 1] = (120, 88, 44, 255)
                px[x, y + 2] = (18, 13, 10, 255)

    # Center pixel lantern diamond icon
    lantern = [
        "...kkk...",
        "..kgggk..",
        ".kgyyygk.",
        "kgywwwygk",
        "kgywwwygk",
        ".kgyyygk.",
        "..kgggk..",
        "...kkk...",
    ]
    pal = {
        "k": (18, 12, 10, 255),
        "g": (196, 146, 64, 255),
        "y": (252, 210, 88, 255),
        "w": (255, 252, 224, 255),
    }
    ox = cx - 4
    oy = 8
    for ry, row in enumerate(lantern):
        for rx, ch in enumerate(row):
            if ch in pal:
                px[ox + rx, oy + ry] = pal[ch]

    save_2x(im, "title_crest.png")


def main():
    make_panel_textures()
    make_bar_textures()
    make_pixel_icons()
    make_compass_dial()
    make_title_emblem()
    print("Generated all opaque pixel-art JRPG UI sprites in", OUT_DIR)


if __name__ == "__main__":
    main()
