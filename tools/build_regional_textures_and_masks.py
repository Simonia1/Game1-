#!/usr/bin/env python3
"""
Generates seamless regional pixel-art ground textures (256x256) and 1024x1024
organic terrain splatmaps (R=dirt/sand/dust, G=cobble/flagstone, B=moss/grass_alt)
matching shaders/hd2d_terrain.gdshader for:
  - Greywater Port  (port_terrain_mask.png + sand_coastal.png)
  - White Stone Quarry (quarry_terrain_mask.png + limestone_dust.png)
  - St. Thomas Cathedral City (city_terrain_mask.png + city_flagstone.png)
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"


def make_limestone_dust(size=256):
    rng = np.random.default_rng(7101)
    base = np.zeros((size, size, 3), dtype=np.float32)
    # Earthy weathered highland limestone & slate quarry dust (rich midtone so daylight never washes out!)
    y_idx, x_idx = np.mgrid[0:size, 0:size]
    wave = np.sin(x_idx * 2 * math.pi / 64.0) * 6.0 + np.cos(y_idx * 2 * math.pi / 48.0) * 5.0
    noise = rng.normal(0.0, 9.0, (size, size))
    base[:, :, 0] = np.clip(118 + wave + noise, 76, 152)
    base[:, :, 1] = np.clip(114 + wave + noise, 74, 148)
    base[:, :, 2] = np.clip(106 + wave + noise * 0.9, 68, 140)
    # Add crisp 2x2 and 3x3 limestone pebbles & darker quarry shale crevices
    for _ in range(520):
        px = int(rng.integers(0, size - 4))
        py = int(rng.integers(0, size - 4))
        s = int(rng.integers(2, 5))
        bright = int(rng.integers(-34, 24))
        col = np.clip([116 + bright, 112 + bright, 104 + bright], 52, 166)
        base[py:py + s, px:px + s] = col
    # Pixelate slightly for HD-2D crispness
    img = Image.fromarray(base.astype(np.uint8))
    img = img.resize((128, 128), Image.Resampling.BILINEAR).resize((size, size), Image.Resampling.NEAREST)
    img.save(os.path.join(TEX_DIR, "limestone_dust.png"))


def make_sand_coastal(size=256):
    rng = np.random.default_rng(7202)
    y_idx, x_idx = np.mgrid[0:size, 0:size]
    ripple = np.sin(y_idx * 2 * math.pi / 24.0 + np.sin(x_idx * 2 * math.pi / 64.0) * 1.4) * 8.0
    noise = rng.normal(0.0, 7.0, (size, size))
    base = np.zeros((size, size, 3), dtype=np.float32)
    base[:, :, 0] = np.clip(118 + ripple + noise, 76, 152)
    base[:, :, 1] = np.clip(104 + ripple + noise, 66, 138)
    base[:, :, 2] = np.clip(82 + ripple * 0.8 + noise * 0.8, 50, 114)
    for _ in range(380):
        px = int(rng.integers(0, size - 3))
        py = int(rng.integers(0, size - 3))
        d = int(rng.integers(-26, 18))
        base[py:py + 2, px:px + 2] = np.clip([110 + d, 98 + d, 76 + d], 46, 148)
    img = Image.fromarray(base.astype(np.uint8))
    img = img.resize((128, 128), Image.Resampling.BILINEAR).resize((size, size), Image.Resampling.NEAREST)
    img.save(os.path.join(TEX_DIR, "sand_coastal.png"))


def make_city_flagstone(size=256):
    rng = np.random.default_rng(7303)
    img = Image.new("RGB", (128, 128), (64, 62, 58))
    draw = ImageDraw.Draw(img)
    # Rich weathered cathedral slate & warm limestone flagstones (Octopath midtone contrast!)
    row_h = 16
    for row in range(0, 128, row_h):
        offset = (row // row_h % 2) * 16
        x = -offset
        while x < 128:
            w = int(rng.choice([24, 32, 32]))
            tone = int(rng.integers(-14, 16))
            r = int(np.clip(92 + tone, 62, 122))
            g = int(np.clip(88 + tone, 58, 118))
            b = int(np.clip(82 + tone, 54, 112))
            draw.rectangle([x + 1, row + 1, x + w - 2, row + row_h - 2], fill=(r, g, b))
            draw.line([x + 1, row + 1, x + w - 2, row + 1], fill=(min(255, r + 14), min(255, g + 14), min(255, b + 12)))
            draw.line([x + 1, row + row_h - 1, x + w - 1, row + row_h - 1], fill=(48, 45, 42))
            draw.line([x + w - 1, row, x + w - 1, row + row_h - 1], fill=(48, 45, 42))
            x += w
    arr = np.array(img, dtype=np.int16)
    arr = np.clip(arr + rng.integers(-6, 7, arr.shape), 40, 210).astype(np.uint8)
    Image.fromarray(arr).resize((size, size), Image.Resampling.NEAREST).save(
        os.path.join(TEX_DIR, "city_flagstone.png")
    )


def world_to_mask(wx, wz, wmin_x, wmin_z, wsize_x, wsize_z, msize=1024):
    u = (wx - wmin_x) / wsize_x
    v = (wz - wmin_z) / wsize_z
    return (int(u * msize), int(v * msize))


def paint_path(draw, pts, width_px, color):
    for i in range(len(pts) - 1):
        draw.line([pts[i], pts[i + 1]], fill=color, width=width_px)
    r = width_px // 2
    for px, py in pts:
        draw.ellipse([px - r, py - r, px + r, py + r], fill=color)


def build_port_mask():
    # World span: X -180..+180 (360), Z -160..+160 (320)
    ms = 1024
    r_ch = Image.new("L", (ms, ms), 0)  # Coastal dirt/sand
    g_ch = Image.new("L", (ms, ms), 0)  # Harbor cobble plaza & quays
    b_ch = Image.new("L", (ms, ms), 0)  # Reed marsh moss
    dr, dg, db = ImageDraw.Draw(r_ch), ImageDraw.Draw(g_ch), ImageDraw.Draw(b_ch)
    to_m = lambda x, z: world_to_mask(x, z, -180.0, -160.0, 360.0, 320.0, ms)

    # North Bank Merchant Quarter cobbled market plaza & harbor quay
    p0, p1 = to_m(-72, -52), to_m(58, -4)
    dg.rounded_rectangle([p0[0], p0[1], p1[0], p1[1]], radius=36, fill=240)
    # West highway to Aldervale + NE coastal cliff road to St. Thomas Cathedral City
    paint_path(dr, [to_m(-150, -24), to_m(-96, -22), to_m(-68, -26)], 36, 225)
    paint_path(dr, [to_m(48, -32), to_m(76, -54), to_m(116, -86), to_m(145, -110)], 32, 225)
    # South Peninsula dirt track from Swing Bridge -> Smuggler Boathouse -> SE Lighthouse Cape
    paint_path(dr, [to_m(0, 14), to_m(14, 34), to_m(40, 44), to_m(66, 36)], 30, 235)
    paint_path(dr, [to_m(14, 34), to_m(-12, 52), to_m(-36, 56)], 28, 220)
    # Sandy shore along estuary & bay + mossy reed wetlands in SW
    p_s0, p_s1 = to_m(-120, 10), to_m(110, 72)
    db.ellipse([to_m(-95, 22)[0], to_m(-95, 22)[1], to_m(-18, 84)[0], to_m(-18, 84)[1]], fill=215)
    dr.ellipse([to_m(48, 20)[0], to_m(48, 20)[1], to_m(96, 62)[0], to_m(96, 62)[1]], fill=180)

    r_ch = r_ch.filter(ImageFilter.GaussianBlur(7))
    g_ch = g_ch.filter(ImageFilter.GaussianBlur(6))
    b_ch = b_ch.filter(ImageFilter.GaussianBlur(10))
    Image.merge("RGB", (r_ch, g_ch, b_ch)).save(os.path.join(TEX_DIR, "port_terrain_mask.png"))


def build_quarry_mask():
    # World span: X -180..+180 (360), Z -160..+160 (320)
    ms = 1024
    r_ch = Image.new("L", (ms, ms), 0)  # Pale white limestone dust!
    g_ch = Image.new("L", (ms, ms), 0)  # Stone mule yard & camp plaza
    b_ch = Image.new("L", (ms, ms), 0)  # Highland moss
    dr, dg, db = ImageDraw.Draw(r_ch), ImageDraw.Draw(g_ch), ImageDraw.Draw(b_ch)
    to_m = lambda x, z: world_to_mask(x, z, -180.0, -160.0, 360.0, 320.0, ms)

    # Massive terraced open-pit quarry dust basin on west/center
    q0, q1 = to_m(-86, -64), to_m(18, 32)
    dr.ellipse([q0[0], q0[1], q1[0], q1[1]], fill=245)
    # Hidden settling pond back-valley dust on NE plateau
    s0, s1 = to_m(8, -86), to_m(76, -34)
    dr.ellipse([s0[0], s0[1], s1[0], s1[1]], fill=225)
    # Mule road from East Canyon Gate -> Camp -> Pump House -> Pit
    paint_path(dr, [to_m(150, 26), to_m(88, 26), to_m(42, 34), to_m(2, 42), to_m(-36, 30)], 36, 235)
    # Stone yard around Hal's Outpost & Orin's Workshop Shed
    c0, c1 = to_m(-18, 26), to_m(52, 58)
    dg.rounded_rectangle([c0[0], c0[1], c1[0], c1[1]], radius=28, fill=220)
    # Outer pine highland moss
    db.rectangle([0, 0, ms, ms], fill=95)
    db.ellipse([q0[0], q0[1], q1[0], q1[1]], fill=0)

    r_ch = r_ch.filter(ImageFilter.GaussianBlur(8))
    g_ch = g_ch.filter(ImageFilter.GaussianBlur(7))
    b_ch = b_ch.filter(ImageFilter.GaussianBlur(10))
    Image.merge("RGB", (r_ch, g_ch, b_ch)).save(os.path.join(TEX_DIR, "quarry_terrain_mask.png"))


def build_city_mask():
    # World span: X -180..+180 (360), Z -160..+160 (320)
    ms = 1024
    r_ch = Image.new("L", (ms, ms), 0)  # Pilgrim dirt road outside West Gate
    g_ch = Image.new("L", (ms, ms), 0)  # Cathedral City paved stone streets
    b_ch = Image.new("L", (ms, ms), 0)  # Coastal meadow moss
    dr, dg, db = ImageDraw.Draw(r_ch), ImageDraw.Draw(g_ch), ImageDraw.Draw(b_ch)
    to_m = lambda x, z: world_to_mask(x, z, -180.0, -160.0, 360.0, 320.0, ms)

    # Walled City interior stone paving
    c0, c1 = to_m(-64, -68), to_m(88, 62)
    dg.rounded_rectangle([c0[0], c0[1], c1[0], c1[1]], radius=54, fill=248)
    # Pilgrim Coach Post & Highway approaching West Gate from Greywater Port
    paint_path(dr, [to_m(-155, 22), to_m(-102, 22), to_m(-66, 18)], 40, 240)
    # Subtle moss in western hills
    db.rectangle([0, 0, to_m(-66, 0)[0], ms], fill=135)

    r_ch = r_ch.filter(ImageFilter.GaussianBlur(7))
    g_ch = g_ch.filter(ImageFilter.GaussianBlur(5))
    b_ch = b_ch.filter(ImageFilter.GaussianBlur(10))
    Image.merge("RGB", (r_ch, g_ch, b_ch)).save(os.path.join(TEX_DIR, "city_terrain_mask.png"))


def main():
    make_limestone_dust()
    make_sand_coastal()
    make_city_flagstone()
    build_port_mask()
    build_quarry_mask()
    build_city_mask()
    print("Generated all 3 regional textures & 3 organic 1024x1024 splatmaps!")


if __name__ == "__main__":
    main()
