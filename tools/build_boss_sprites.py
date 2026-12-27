#!/usr/bin/env python3
"""
Creates high-craft HD-2D pixel-art sprite sheets for ALDERVALE's 5-Boss Ladder:
  1. boss_gavin.png  (256x64, 4 frames of 64x64) — Nimble Alchemist Oil-Bomb Boss (Port)
  2. boss_hal.png    (256x64, 4 frames of 64x64) — Heavy Quarry Foreman Pickaxe Boss (Quarry)
  3. boss_marco.png  (256x64, 4 frames of 64x64) — Rapid Silver-Stiletto Assassin Boss (City)
  4. boss_valentin_p1.png (256x64, 4 frames of 64x64) — Grand Financial Priest Valentin (Final Boss P1)
  5. boss_valentin_abomination.png (640x160, 4 frames of 160x160) — Towering White-Crust Gothic
     Crystalline Abomination Final Boss (Phase 2 Mutation!) matching boss_aurelion.png scale!
"""
import os
import math
import numpy as np
from PIL import Image

ROOT = "/Users/li/Desktop/Game1-"
SPR_DIR = os.path.join(ROOT, "assets/sprites")


def add_outline(canvas: np.ndarray, col=(34, 24, 26, 255)) -> np.ndarray:
    h, w, _ = canvas.shape
    a = canvas[:, :, 3] > 25
    out = canvas.copy()
    for y in range(h):
        for x in range(w):
            if not a[y, x]:
                for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                    if 0 <= ny < h and 0 <= nx < w and a[ny, nx]:
                        out[y, x] = col
                        break
    return out


def make_animated_humanoid_boss(src_sheet: str, frame_idx: int, out_name: str, weapon_kind: str, aura_rgb: tuple):
    """Derives crisp 4-frame 64x64 animated Boss sprite from our handcrafted 56x56 HD-2D NPC sheet
    with battle stance bob, properly hand-held outlined weapon, and subtle boss aura pixels!"""
    sheet = Image.open(os.path.join(SPR_DIR, src_sheet)).convert("RGBA")
    base56 = sheet.crop((frame_idx * 56, 0, (frame_idx + 1) * 56, 56))
    out = Image.new("RGBA", (256, 64), (0, 0, 0, 0))
    for f in range(4):
        cell = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        bob = -2 if f in (1, 3) else 0
        dx = 3 + (1 if f == 1 else (-1 if f == 3 else 0))
        dy = 7 + bob
        cell.paste(base56, (dx, dy), base56)
        arr = np.array(cell)

        # Draw weapon layer separately so we can give it a crisp 1px dark pixel outline
        # and anchor it directly to the character's right hand/shoulder (NO floating sticks!).
        wep = np.zeros((64, 64, 4), dtype=np.uint8)
        if weapon_kind == "oil_bombs":
            # Glowing amber alchemical oil flask held in front of his left side / staff hand
            cx, cy = dx + 38, dy + 28
            for y in range(cy - 3, cy + 4):
                for x in range(cx - 3, cx + 4):
                    if (x - cx) ** 2 + (y - cy) ** 2 <= 9:
                        wep[y, x] = [255, 186, 72, 255] if (x - cx) ** 2 + (y - cy) ** 2 <= 4 else [196, 86, 32, 255]
            wep[cy - 5:cy - 2, cx - 1:cx + 2] = [255, 240, 160, 255] if f % 2 == 0 else [255, 152, 46, 255]
        elif weapon_kind == "heavy_pick":
            # Heavy iron war-pick slung diagonally across his back & right shoulder (anchored!)
            tilt = 1 if f in (1, 3) else 0
            for k in range(26):
                px = dx + 36 + k // 4 + tilt
                py = dy + 38 - k
                if 2 <= px < 62 and 2 <= py < 62:
                    wep[py, px:px + 2] = [110, 74, 42, 255]
            hx, hy = dx + 42 + tilt, dy + 13
            for kx in range(-10, 10):
                px = hx + kx
                py = hy + abs(kx) // 3
                if 2 <= px < 62 and 2 <= py < 61:
                    wep[py:py + 2, px] = [210, 218, 228, 255] if kx >= 0 else [136, 146, 158, 255]
        elif weapon_kind == "silver_stiletto":
            # Three-edged silver assassin stiletto held cleanly in his right hand angled down-right
            hx, hy = dx + 36, dy + 35
            for k in range(15):
                px = hx + k
                py = hy - k // 2 + (1 if f in (1, 3) else 0)
                if 2 <= px < 62 and 2 <= py < 62:
                    wep[py:py + 2, px] = [238, 244, 255, 255] if k > 4 else [168, 178, 196, 255]
            # Brass crossguard right at hand
            wep[hy - 2:hy + 3, hx - 1:hx + 2] = [212, 168, 68, 255]
        elif weapon_kind == "gilded_crosier":
            # Ornate golden cathedral crosier held upright directly against his right hand!
            sx = dx + 37
            for y in range(dy + 4, dy + 49):
                if 2 <= y < 62:
                    wep[y, sx:sx + 2] = [236, 194, 84, 255]
                    wep[y, sx + 2] = [164, 118, 42, 255]
            # Crooked golden bishop hook + trapped glowing cyan crystal core atop staff
            cy = dy + 6
            for y in range(cy - 4, cy + 5):
                for x in range(sx - 3, sx + 6):
                    d2 = (x - (sx + 1)) ** 2 + (y - cy) ** 2
                    if d2 <= 16:
                        wep[y, x] = [232, 252, 255, 255] if d2 <= 5 else [96, 224, 248, 255]

        wep_out = add_outline(wep, (30, 20, 22, 255))
        mask = wep_out[:, :, 3] > 0
        arr[mask] = wep_out[mask]

        # Subtle pixel-art aura motes drifting near shoulders/feet
        for m_i in range(4):
            ang = f * (math.pi / 2.0) + m_i * 1.55
            mx = int(32 + math.cos(ang) * 20)
            my = int(36 + math.sin(ang) * 16)
            if 1 <= mx < 62 and 1 <= my < 62 and arr[my, mx, 3] == 0:
                arr[my:my + 2, mx:mx + 2] = [aura_rgb[0], aura_rgb[1], aura_rgb[2], 215]

        out.paste(Image.fromarray(arr), (f * 64, 0))
    out.save(os.path.join(SPR_DIR, out_name))
    print(f"Built humanoid boss sprite: {out_name}")


def build_valentin_abomination():
    """
    Hand-sculpted 160x160 x 4-frame towering Gothic Crystalline Abomination Final Boss!
    (640x160 RGBA — same colossal HD-2D scale as Boss Aurelion!)
    Features:
      - Tattered crimson-and-gold cathedral robes torn open at the ribcage
      - Towering jagged white-crust crystal wings & spine shards pulsing with eerie pale-cyan mineral glow
      - Halo of shattered gilded cathedral relics & levitating crystal spikes
      - Expressive 4-frame breathing/levitating/wing-flare animation!
    """
    sheet = Image.new("RGBA", (640, 160), (0, 0, 0, 0))
    OUT = (28, 18, 24, 255)
    ROBE_D = (74, 16, 24, 255)
    ROBE_M = (118, 26, 36, 255)
    ROBE_L = (162, 42, 52, 255)
    GOLD_D = (156, 114, 42, 255)
    GOLD_L = (238, 198, 96, 255)
    CRYS_D = (114, 152, 168, 255)
    CRYS_M = (182, 218, 228, 255)
    CRYS_L = (234, 248, 252, 255)
    CORE_G = (112, 244, 255, 255)
    FLESH_D = (72, 66, 76, 255)
    FLESH_M = (114, 106, 116, 255)

    def draw_poly_crystal(arr, x0, y0, tip_x, tip_y, half_w, col_l, col_r):
        h, w, _ = arr.shape
        dx, dy = tip_x - x0, tip_y - y0
        ln = max(1.0, math.hypot(dx, dy))
        ux, uy = dx / ln, dy / ln
        px, py = -uy, ux
        steps = int(ln * 1.4)
        for s in range(steps + 1):
            t = s / max(1, steps)
            cx = x0 + dx * t
            cy = y0 + dy * t
            cur_w = half_w * (1.0 - t * 0.92) * (1.0 + 0.25 * math.sin(t * math.pi))
            for off in range(-int(cur_w) - 1, int(cur_w) + 2):
                xx = int(round(cx + px * off))
                yy = int(round(cy + py * off))
                if 2 <= xx < w - 2 and 2 <= yy < h - 2 and abs(off) <= cur_w:
                    arr[yy, xx] = col_l if off <= 0 else col_r

    def draw_ellipse(arr, cx, cy, rx, ry, col):
        h, w, _ = arr.shape
        for y in range(max(2, int(cy - ry - 1)), min(h - 2, int(cy + ry + 2))):
            for x in range(max(2, int(cx - rx - 1)), min(w - 2, int(cx + rx + 2))):
                if ((x - cx) / max(0.1, rx)) ** 2 + ((y - cy) / max(0.1, ry)) ** 2 <= 1.0:
                    arr[y, x] = col

    for f in range(4):
        arr = np.zeros((160, 160, 4), dtype=np.uint8)
        hover = int(round(math.sin(f * math.pi * 0.5) * 4.0))
        wing_spread = int(round(math.cos(f * math.pi * 0.5) * 6.0))
        cx = 80
        cy = 76 + hover

        # 1. Shattered Gilded Cathedral Halo Ring behind head
        for k in range(36):
            a = k * math.tau / 36.0 + f * 0.12
            if k % 5 == 0:
                continue  # broken shards!
            hx = int(cx + math.cos(a) * 32)
            hy = int((cy - 28) + math.sin(a) * 26)
            arr[hy - 1:hy + 2, hx - 1:hx + 2] = GOLD_L if k % 2 == 0 else GOLD_D

        # 2. Towering Asymmetric White-Crust Crystalline Wings bursting from back!
        wing_specs = [
            # Left wing crystal spires
            (cx - 12, cy - 8, cx - 64 - wing_spread, cy - 52, 9),
            (cx - 14, cy + 0, cx - 72 - wing_spread, cy - 22, 8),
            (cx - 12, cy + 8, cx - 60 - wing_spread, cy + 12, 7),
            (cx - 8,  cy - 18, cx - 42, cy - 64 - hover // 2, 7),
            # Right wing crystal spires
            (cx + 12, cy - 8, cx + 64 + wing_spread, cy - 52, 9),
            (cx + 14, cy + 0, cx + 72 + wing_spread, cy - 22, 8),
            (cx + 12, cy + 8, cx + 60 + wing_spread, cy + 12, 7),
            (cx + 8,  cy - 18, cx + 42, cy - 64 - hover // 2, 7),
        ]
        for x0, y0, tx, ty, hw in wing_specs:
            draw_poly_crystal(arr, x0, y0, tx, ty, hw, CRYS_L, CRYS_D)
            # Inner cyan-white mineral vein
            draw_poly_crystal(arr, x0, y0, (x0 + tx) * 0.72 + x0 * 0.28, (y0 + ty) * 0.72 + y0 * 0.28, hw * 0.35, CORE_G, CRYS_M)

        # 3. Tattered Billowing Crimson & Gold Cathedral Robe Lower Body (hovering tendrils!)
        for y in range(cy + 8, min(154, cy + 72)):
            t = (y - (cy + 8)) / 64.0
            half = int(18 + t * 22)
            sway = int(math.sin(y * 0.14 + f * 1.4) * 3.0)
            for x in range(cx - half + sway, cx + half + sway + 1):
                if 2 <= x < 158:
                    # Ragged hem cutouts near bottom
                    if t > 0.72 and ((x + f * 3) % 9 < 3):
                        continue
                    rel = (x - (cx + sway)) / max(1.0, float(half))
                    if abs(rel) < 0.16:
                        arr[y, x] = GOLD_L if (y % 4 != 0) else GOLD_D
                    elif rel < -0.25:
                        arr[y, x] = ROBE_L
                    elif rel > 0.30:
                        arr[y, x] = ROBE_D
                    else:
                        arr[y, x] = ROBE_M

        # 4. Mutated Broad Torso & Split Crystalline Ribcage Core!
        draw_ellipse(arr, cx, cy - 2, 22, 20, ROBE_M)
        draw_ellipse(arr, cx - 5, cy - 4, 12, 14, ROBE_L)
        draw_ellipse(arr, cx + 8, cy, 10, 14, ROBE_D)
        # Golden shoulder mantle / torn clerical pallium
        draw_ellipse(arr, cx - 18, cy - 12, 10, 7, GOLD_L)
        draw_ellipse(arr, cx + 18, cy - 12, 10, 7, GOLD_D)
        # Exposed White-Crust Glowing Crystal Heart inside Chest!
        draw_ellipse(arr, cx, cy - 2, 9, 12, FLESH_D)
        draw_ellipse(arr, cx, cy - 2, 6, 9, CORE_G)
        draw_ellipse(arr, cx - 1, cy - 3, 3, 5, CRYS_L)
        # Bone-white crystal ribs curving over chest
        for ry in (-8, -3, 2, 7):
            draw_poly_crystal(arr, cx - 12, cy + ry, cx - 3, cy + ry + 2, 2.2, CRYS_L, CRYS_M)
            draw_poly_crystal(arr, cx + 12, cy + ry, cx + 3, cy + ry + 2, 2.2, CRYS_L, CRYS_M)

        # 5. Elongated Clawed Crystal Arms reaching outward!
        draw_poly_crystal(arr, cx - 20, cy - 8, cx - 44, cy + 16 + hover, 5.5, ROBE_L, ROBE_D)
        draw_poly_crystal(arr, cx - 42, cy + 14 + hover, cx - 54, cy + 28 + hover, 4.0, CRYS_L, CRYS_D)
        draw_poly_crystal(arr, cx + 20, cy - 8, cx + 44, cy + 16 - hover, 5.5, ROBE_M, ROBE_D)
        draw_poly_crystal(arr, cx + 42, cy + 14 - hover, cx + 54, cy + 28 - hover, 4.0, CRYS_L, CRYS_D)

        # 6. Crowned Mutated Head: Split Crimson Mitre fused with Jagged White Crystal Horns!
        head_y = cy - 28
        draw_ellipse(arr, cx, head_y, 11, 13, FLESH_M)
        draw_ellipse(arr, cx + 3, head_y + 2, 7, 10, FLESH_D)
        # Jagged white-crust crystal crown erupting through the torn mitre
        draw_poly_crystal(arr, cx - 6, head_y - 6, cx - 16, head_y - 34, 5.5, CRYS_L, CRYS_D)
        draw_poly_crystal(arr, cx + 6, head_y - 6, cx + 16, head_y - 34, 5.5, CRYS_L, CRYS_D)
        draw_poly_crystal(arr, cx, head_y - 10, cx, head_y - 38, 4.5, CORE_G, CRYS_L)
        # Torn crimson mitre rim
        for x in range(cx - 10, cx + 11):
            arr[head_y - 10:head_y - 6, x] = GOLD_L if x % 3 == 0 else ROBE_L
        # Eerie glowing cyan-white eyes burning through pale stone-crusted face
        arr[head_y - 2:head_y + 1, cx - 6:cx - 2] = CORE_G
        arr[head_y - 2:head_y + 1, cx + 3:cx + 7] = CORE_G
        arr[head_y - 1, cx - 5:cx - 3] = CRYS_L
        arr[head_y - 1, cx + 4:cx + 6] = CRYS_L

        # 7. Crisp dark gothic pixel outline
        outlined = add_outline(arr, OUT)
        sheet.paste(Image.fromarray(outlined), (f * 160, 0))

    sheet.save(os.path.join(SPR_DIR, "boss_valentin_abomination.png"))
    print("Built towering 640x160 Final Boss Abomination sprite: boss_valentin_abomination.png")


def main():
    make_animated_humanoid_boss("npcs_port_quarry.png", 1, "boss_gavin.png", "oil_bombs", (255, 148, 52))
    make_animated_humanoid_boss("npcs_port_quarry.png", 2, "boss_hal.png", "heavy_pick", (184, 212, 224))
    make_animated_humanoid_boss("npcs_church.png", 1, "boss_marco.png", "silver_stiletto", (224, 68, 86))
    make_animated_humanoid_boss("npcs_cathedral.png", 0, "boss_valentin_p1.png", "gilded_crosier", (245, 198, 88))
    if not os.path.exists(os.path.join(SPR_DIR, "boss_valentin_abomination.png")):
        build_valentin_abomination()


if __name__ == "__main__":
    main()
