#!/usr/bin/env python3
"""
High-Craft HD-2D Sprite & Portrait Kit Builder for ALDERVALE:
  Derives Ada, Vael, and Orin's 4x4 walk sheets (192x192) & 4x2 combat sheets (256x96)
  directly from our handcrafted Octopath-style pixel anatomy (lyra_walk.png & lyra_combat.png)
  via targeted HSV cluster remapping + hair/silhouette sculpting, so every frame has authentic
  flowing 16-bit shading, striding boots, and zero boxy artifacts!

  Also derives the 6 canonical regional NPCs (colin, gavin, hal, valentin, cassius, nun)
  from our handcrafted 56x56 NPC sprites & 64x64 pixel-art portraits so all 22 characters
  share one cohesive, hand-shaded HD-2D art direction.
"""
import os
import shutil
import colorsys
import numpy as np
from PIL import Image

ROOT = "/Users/li/Desktop/Game1-"
SPR_DIR = os.path.join(ROOT, "assets/sprites")
PORT_DIR = os.path.join(ROOT, "assets/portraits")
UI_DIR = os.path.join(ROOT, "assets/ui")
REG_DIR = os.path.join(ROOT, "docs/region_maps")


def rgb_to_hsv_arr(rgb: np.ndarray):
    arr = rgb.astype(np.float32) / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    maxc = np.maximum(np.maximum(r, g), b)
    minc = np.minimum(np.minimum(r, g), b)
    v = maxc
    deltac = maxc - minc
    s = np.where(maxc > 1e-5, deltac / np.maximum(maxc, 1e-5), 0.0)
    h = np.zeros_like(maxc)
    mask = deltac > 1e-5
    rm = mask & (maxc == r)
    gm = mask & (maxc == g)
    bm = mask & (maxc == b)
    h[rm] = ((g[rm] - b[rm]) / deltac[rm]) % 6.0
    h[gm] = ((b[gm] - r[gm]) / deltac[gm]) + 2.0
    h[bm] = ((r[bm] - g[bm]) / deltac[bm]) + 4.0
    h = (h / 6.0) % 1.0
    return h, s, v


def hsv_to_rgb_arr(h, s, v):
    h6 = (h % 1.0) * 6.0
    i = np.floor(h6).astype(np.int32)
    f = h6 - i
    p = v * (1.0 - s)
    q = v * (1.0 - s * f)
    t = v * (1.0 - s * (1.0 - f))
    i = i % 6
    r = np.choose(i, [v, q, p, p, t, v])
    g = np.choose(i, [t, v, v, q, p, p])
    b = np.choose(i, [p, p, t, v, v, q])
    return np.clip(np.stack([r, g, b], axis=-1) * 255.0, 0, 255).astype(np.uint8)


def remap_lyra_sheet(img: Image.Image, target_id: str, is_combat: bool = False) -> Image.Image:
    """
    Lyra's palette clusters cleanly in HSV:
      - Orange/ginger hair: hue in [0.02..0.11], sat > 0.42, val > 0.35 (upper region of each 48px cell)
      - Dark navy cloak:    hue in [0.54..0.72], sat > 0.16
      - Warm cream tunic:   sat < 0.34, val > 0.56 (lower half of each 48px cell)
      - Leather boots/belt: hue in [0.03..0.12], val <= 0.42 (lower half)
    """
    rgba = np.array(img.convert("RGBA"))
    rgb = rgba[..., :3]
    alpha = rgba[..., 3] > 20
    h, s, v = rgb_to_hsv_arr(rgb)

    H, W = rgba.shape[:2]
    cell_h = 48
    cell_w = 64 if is_combat else 48
    ys, xs = np.mgrid[0:H, 0:W]
    ly = ys % cell_h
    lx = xs % cell_w

    # Identify clusters accurately (exclude face skin pixels around ly 12..21, lx 15..33!)
    in_face = (ly >= 13) & (ly <= 21) & (lx >= 15) & (lx <= 33)
    is_skin = in_face & (s < 0.56) & (v > 0.42)
    is_hair = alpha & (~is_skin) & (ly < 25) & (h >= 0.015) & (h <= 0.115) & (s > 0.46) & (v > 0.34)
    is_hair_ribbon = alpha & (ly < 22) & (s < 0.28) & (v > 0.62)
    is_cloak = alpha & (ly >= 18) & (h >= 0.50) & (h <= 0.76) & (s > 0.15)
    is_tunic = alpha & (ly >= 22) & (ly <= 39) & (s < 0.36) & (v > 0.52)
    is_boots = alpha & (ly >= 34) & (h >= 0.02) & (h <= 0.13) & (v > 0.18) & (v < 0.55)

    nh, ns, nv = h.copy(), s.copy(), v.copy()

    if target_id == "ada":
        # 35yo slate-blue clerical auditor: espresso hair, tailored slate-blue coat & steel-blue tunic
        nh[is_hair] = 0.065
        ns[is_hair] = np.clip(s[is_hair] * 0.42, 0.14, 0.38)
        nv[is_hair] = np.clip(v[is_hair] * 0.46, 0.14, 0.46)
        # Turn hair ribbon into subtle dark hair/clasp
        nh[is_hair_ribbon] = 0.07
        ns[is_hair_ribbon] = 0.25
        nv[is_hair_ribbon] = 0.30
        # Slate-blue long clerical coat
        nh[is_cloak] = 0.575
        ns[is_cloak] = np.clip(s[is_cloak] * 0.92, 0.24, 0.52)
        nv[is_cloak] = np.clip(v[is_cloak] * 1.18, 0.18, 0.68)
        # Inner vest cool slate-grey instead of cream
        nh[is_tunic] = 0.57
        ns[is_tunic] = 0.22
        nv[is_tunic] = np.clip(v[is_tunic] * 0.72, 0.32, 0.66)
        # Dark leather boots
        nv[is_boots] = np.clip(v[is_boots] * 0.75, 0.14, 0.40)

    elif target_id == "vael":
        # Guard Vael: chestnut-brown cropped hair, steel-blue plate armor & deep indigo guard cape
        nh[is_hair] = 0.072
        ns[is_hair] = np.clip(s[is_hair] * 0.56, 0.20, 0.48)
        nv[is_hair] = np.clip(v[is_hair] * 0.58, 0.18, 0.54)
        nh[is_hair_ribbon] = 0.072
        ns[is_hair_ribbon] = 0.34
        nv[is_hair_ribbon] = 0.38
        # Deep guard navy cloak
        nh[is_cloak] = 0.61
        ns[is_cloak] = np.clip(s[is_cloak] * 1.05, 0.25, 0.58)
        nv[is_cloak] = np.clip(v[is_cloak] * 0.95, 0.16, 0.56)
        # Steel armor breastplate (cool metallic grey-blue!)
        nh[is_tunic] = 0.59
        ns[is_tunic] = 0.20
        nv[is_tunic] = np.clip(v[is_tunic] * 0.88, 0.42, 0.82)
        # Iron greaves
        nh[is_boots] = 0.60
        ns[is_boots] = 0.16
        nv[is_boots] = np.clip(v[is_boots] * 1.05, 0.22, 0.58)

    elif target_id == "orin":
        # Old Orin: silver-white hair & beard, warm copper-ochre mechanic coat & brass trim
        nh[is_hair] = 0.10
        ns[is_hair] = np.clip(s[is_hair] * 0.14, 0.02, 0.12)
        nv[is_hair] = np.clip(v[is_hair] * 1.12, 0.52, 0.92)
        # Brass goggle band on forehead
        nh[is_hair_ribbon] = 0.11
        ns[is_hair_ribbon] = 0.65
        nv[is_hair_ribbon] = 0.76
        # Warm ochre-leather workshop coat
        nh[is_cloak] = 0.078
        ns[is_cloak] = np.clip(s[is_cloak] * 1.35, 0.42, 0.74)
        nv[is_cloak] = np.clip(v[is_cloak] * 1.32, 0.24, 0.72)
        # Brown apron tunic
        nh[is_tunic] = 0.075
        ns[is_tunic] = 0.42
        nv[is_tunic] = np.clip(v[is_tunic] * 0.76, 0.34, 0.68)

    new_rgb = hsv_to_rgb_arr(nh, ns, nv)
    out = rgba.copy()
    out[..., :3] = new_rgb

    # Sculpt subtle silhouette details per protagonist (trim ponytail on side/back views for Ada/Vael/Orin)
    if not is_combat:
        for row in range(4):
            for col in range(4):
                y0, x0 = row * 48, col * 48
                cell = out[y0:y0 + 48, x0:x0 + 48]
                # For Vael & Orin, remove the high side ponytail cleanly on side rows (row 1 & 2)
                if target_id in ("vael", "orin"):
                    if row == 1:  # facing left -> ponytail extends right of x=29, y 3..23
                        cell[3:23, 29:48, 3] = 0
                    elif row == 2:  # facing right -> ponytail extends left of x=19, y 3..23
                        cell[3:23, 0:19, 3] = 0
                # For Orin on front row (row 0), add a neat silver-white beard under chin!
                if target_id == "orin" and row == 0:
                    for bx in range(21, 28):
                        for by in range(19, 23):
                            if (bx - 24) ** 2 / 14.0 + (by - 20.0) ** 2 / 7.0 <= 1.0:
                                cell[by, bx] = [218, 214, 206, 255] if by < 21 else [174, 170, 162, 255]
                # For Orin on front/side rows, add subtle brass goggles glint on brow
                if target_id == "orin" and row == 0:
                    cell[11:13, 19:23] = [196, 154, 72, 255]
                    cell[11:13, 25:29] = [196, 154, 72, 255]
                    cell[11, 20:22] = [194, 232, 242, 255]
                    cell[11, 26:28] = [194, 232, 242, 255]
    return Image.fromarray(out)


def remap_sprite_56(src_path: str, frame_idx: int, hue_shift_rules: list) -> Image.Image:
    sheet = Image.open(src_path).convert("RGBA")
    tile = sheet.crop((frame_idx * 56, 0, (frame_idx + 1) * 56, 56))
    rgba = np.array(tile)
    rgb = rgba[..., :3]
    alpha = rgba[..., 3] > 20
    h, s, v = rgb_to_hsv_arr(rgb)
    nh, ns, nv = h.copy(), s.copy(), v.copy()
    for rule in hue_shift_rules:
        m = alpha.copy()
        if "ymin" in rule:
            ys = np.mgrid[0:56, 0:56][0]
            m &= (ys >= rule["ymin"]) & (ys <= rule.get("ymax", 55))
        if "hmin" in rule:
            m &= (h >= rule["hmin"]) & (h <= rule["hmax"])
        if "smin" in rule:
            m &= (s >= rule["smin"]) & (s <= rule.get("smax", 1.0))
        if "vmin" in rule:
            m &= (v >= rule["vmin"]) & (v <= rule.get("vmax", 1.0))
        if "set_h" in rule:
            nh[m] = rule["set_h"]
        if "mul_s" in rule:
            ns[m] = np.clip(s[m] * rule["mul_s"], 0.0, 1.0)
        if "set_s" in rule:
            ns[m] = rule["set_s"]
        if "mul_v" in rule:
            nv[m] = np.clip(v[m] * rule["mul_v"], 0.05, 0.96)
    out = rgba.copy()
    out[..., :3] = hsv_to_rgb_arr(nh, ns, nv)
    return Image.fromarray(out)


def remap_portrait_64(src_name: str, rules: list) -> Image.Image:
    im = Image.open(os.path.join(PORT_DIR, src_name)).convert("RGB")
    rgb = np.array(im)
    h, s, v = rgb_to_hsv_arr(rgb)
    nh, ns, nv = h.copy(), s.copy(), v.copy()
    ys = np.mgrid[0:64, 0:64][0]
    for rule in rules:
        m = np.ones((64, 64), dtype=bool)
        if "ymin" in rule:
            m &= (ys >= rule["ymin"]) & (ys <= rule.get("ymax", 63))
        if "hmin" in rule:
            m &= (h >= rule["hmin"]) & (h <= rule["hmax"])
        if "smin" in rule:
            m &= (s >= rule["smin"]) & (s <= rule.get("smax", 1.0))
        if "vmin" in rule:
            m &= (v >= rule["vmin"]) & (v <= rule.get("vmax", 1.0))
        if "set_h" in rule:
            nh[m] = rule["set_h"]
        if "mul_s" in rule:
            ns[m] = np.clip(s[m] * rule["mul_s"], 0.0, 1.0)
        if "mul_v" in rule:
            nv[m] = np.clip(v[m] * rule["mul_v"], 0.05, 0.96)
    return Image.fromarray(hsv_to_rgb_arr(nh, ns, nv))


def main():
    lyra_walk = Image.open(os.path.join(SPR_DIR, "lyra_walk.png"))
    lyra_combat = Image.open(os.path.join(SPR_DIR, "lyra_combat.png"))
    for pid in ("ada", "vael", "orin"):
        remap_lyra_sheet(lyra_walk, pid, False).save(os.path.join(SPR_DIR, f"{pid}_walk.png"))
        remap_lyra_sheet(lyra_combat, pid, True).save(os.path.join(SPR_DIR, f"{pid}_combat.png"))
        print(f"Sculpted HD-2D walk & combat sheets for {pid}")

    # Regional NPC Sheet 1: assets/sprites/npcs_port_quarry.png -> [0] 科林, [1] 加文, [2] 哈尔
    colin_spr = remap_sprite_56(os.path.join(SPR_DIR, "npcs.png"), 0, [
        {"ymin": 25, "hmin": 0.04, "hmax": 0.14, "smin": 0.30, "set_h": 0.30, "mul_s": 0.55, "mul_v": 0.78},
    ])
    gavin_spr = remap_sprite_56(os.path.join(SPR_DIR, "npcs_fringe.png"), 0, [
        {"ymin": 20, "hmin": 0.50, "hmax": 0.75, "set_h": 0.02, "mul_s": 0.85, "mul_v": 0.85},
    ])
    hal_spr = remap_sprite_56(os.path.join(SPR_DIR, "npcs_church.png"), 2, [
        {"ymin": 20, "hmin": 0.04, "hmax": 0.16, "smin": 0.25, "set_h": 0.58, "mul_s": 0.35, "mul_v": 0.86},
    ])
    sheet_pq = Image.new("RGBA", (168, 56), (0, 0, 0, 0))
    sheet_pq.paste(colin_spr, (0, 0))
    sheet_pq.paste(gavin_spr, (56, 0))
    sheet_pq.paste(hal_spr, (112, 0))
    sheet_pq.save(os.path.join(SPR_DIR, "npcs_port_quarry.png"))

    # Regional NPC Sheet 2: assets/sprites/npcs_cathedral.png -> [0] 范伦丁, [1] 卡西乌斯, [2] 老院长修女
    valentin_spr = remap_sprite_56(os.path.join(SPR_DIR, "npcs_church.png"), 1, [
        {"ymin": 25, "smax": 0.35, "vmax": 0.32, "set_h": 0.98, "set_s": 0.58, "mul_v": 1.35},
    ])
    cassius_spr = remap_sprite_56(os.path.join(SPR_DIR, "npcs.png"), 1, [
        {"ymin": 20, "hmin": 0.50, "hmax": 0.74, "set_h": 0.11, "mul_s": 0.70, "mul_v": 0.92},
    ])
    nun_spr = remap_sprite_56(os.path.join(SPR_DIR, "npcs_town.png"), 2, [
        {"ymin": 8, "hmin": 0.14, "hmax": 0.45, "smin": 0.15, "set_h": 0.62, "mul_s": 0.22, "mul_v": 0.68},
    ])
    sheet_ct = Image.new("RGBA", (168, 56), (0, 0, 0, 0))
    sheet_ct.paste(valentin_spr, (0, 0))
    sheet_ct.paste(cassius_spr, (56, 0))
    sheet_ct.paste(nun_spr, (112, 0))
    sheet_ct.save(os.path.join(SPR_DIR, "npcs_cathedral.png"))

    # Matching 64x64 pixel-art portraits derived cleanly from our existing hand-shaded 64x64 set!
    remap_portrait_64("orin.png", [
        {"ymin": 38, "hmin": 0.04, "hmax": 0.16, "smin": 0.25, "set_h": 0.30, "mul_s": 0.55, "mul_v": 0.80},
    ]).save(os.path.join(PORT_DIR, "colin.png"))
    remap_portrait_64("keller.png", [
        {"ymin": 36, "smin": 0.12, "set_h": 0.96, "mul_s": 0.75, "mul_v": 0.95},
    ]).save(os.path.join(PORT_DIR, "gavin.png"))
    remap_portrait_64("greg.png", [
        {"ymin": 36, "hmin": 0.04, "hmax": 0.16, "smin": 0.20, "set_h": 0.58, "mul_s": 0.32, "mul_v": 0.88},
    ]).save(os.path.join(PORT_DIR, "hal.png"))
    remap_portrait_64("baldo.png", [
        {"ymin": 43, "hmin": 0.02, "hmax": 0.16, "smin": 0.15, "vmax": 0.56, "set_h": 0.98, "mul_s": 1.75, "mul_v": 1.15},
    ]).save(os.path.join(PORT_DIR, "valentin.png"))
    remap_portrait_64("vael.png", [
        {"ymin": 36, "hmin": 0.50, "hmax": 0.75, "set_h": 0.11, "mul_s": 0.78, "mul_v": 0.94},
    ]).save(os.path.join(PORT_DIR, "cassius.png"))
    remap_portrait_64("agnes.png", [
        {"ymin": 6, "hmin": 0.14, "hmax": 0.48, "smin": 0.12, "set_h": 0.62, "mul_s": 0.22, "mul_v": 0.68},
    ]).save(os.path.join(PORT_DIR, "nun.png"))

    for src_n, dst_n in [
        ("plan_greywater_port.png", "map_greywater_port.png"),
        ("plan_white_stone_quarry.png", "map_white_stone_quarry.png"),
        ("plan_st_thomas_city.png", "map_st_thomas_city.png"),
        ("plan_northwood_priory.png", "map_northwood_priory.png"),
    ]:
        src = os.path.join(REG_DIR, src_n)
        dst = os.path.join(UI_DIR, dst_n)
        if os.path.exists(src):
            shutil.copy2(src, dst)
    print("UPGRADED ALL PROTAGONIST WALK/COMBAT SHEETS, REGIONAL NPC SHEETS & 64x64 PORTRAITS!")


if __name__ == "__main__":
    main()
