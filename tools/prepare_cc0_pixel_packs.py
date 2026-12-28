#!/usr/bin/env python3
"""
Prepares 100% CC0 Public Domain assets from:
  1. Kenney Retro Fantasy Kit (CC0 1.0) — native 64x64 hand-pixeled 3D medieval kit
  2. Quaternius Medieval Village MegaKit (CC0 1.0) — real modular 3D medieval buildings
Downsamples Quaternius's 2048px hand-painted textures cleanly to crisp 256x256 HD-2D pixel-art
density (preserving every brick, mortar groove, roof tile & wood plank) into a scratch assembly
dir so exported GLBs are lightweight, razor-sharp, and match 16-bit pixel characters seamlessly!
Also records CC0 license files cleanly under assets/third_party_cc0/.
"""
import os
import shutil
from PIL import Image, ImageEnhance

ROOT = "/Users/li/Desktop/Game1-"
SCRATCH = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f/scratch/cc0_packs"
KENNEY_DIR = os.path.join(SCRATCH, "kenney")
QUAT_SRC = os.path.join(SCRATCH, "quaternius", "Medieval Village MegaKit[Standard]", "glTF")
QUAT_PX = os.path.join(SCRATCH, "quaternius_px")
LIC_DIR = os.path.join(ROOT, "assets/third_party_cc0")
TEX_DIR = os.path.join(ROOT, "assets/textures")


def pixelize_texture(src_path: str, dst_path: str, is_color: bool, is_alpha: bool):
    im = Image.open(src_path)
    # Crisp 256x256 matches 16-bit HD-2D texel scale (~1-1.5cm/px on 2-4m Quaternius modules)
    target = (128, 128) if "VineLeaf" in os.path.basename(src_path) else (256, 256)
    if is_alpha:
        im = im.convert("RGBA").resize(target, Image.Resampling.BOX)
        # Crisp alpha cutout for pixel vine leaves
        px = im.load()
        for y in range(target[1]):
            for x in range(target[0]):
                r, g, b, a = px[x, y]
                px[x, y] = (r, g, b, 255 if a > 110 else 0)
        im.save(dst_path)
        return
    if is_color:
        im = im.convert("RGB").resize(target, Image.Resampling.BOX)
        # Gentle crispness & clean 48-color palette quantization so every stone & plank reads like pixel art!
        im = ImageEnhance.Sharpness(im).enhance(1.35)
        im = im.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        im.save(dst_path)
    else:
        mode = "L" if im.mode == "L" else "RGB"
        im = im.convert(mode).resize(target, Image.Resampling.BOX)
        im.save(dst_path)


def main():
    os.makedirs(LIC_DIR, exist_ok=True)
    shutil.copyfile(os.path.join(KENNEY_DIR, "License.txt"), os.path.join(LIC_DIR, "LICENSE_KENNEY_RETRO_FANTASY_CC0.txt"))
    shutil.copyfile(
        os.path.join(SCRATCH, "quaternius", "Medieval Village MegaKit[Standard]", "License_Standard.txt"),
        os.path.join(LIC_DIR, "LICENSE_QUATERNIUS_MEDIEVAL_VILLAGE_CC0.txt"),
    )
    print("Installed CC0 license notices in assets/third_party_cc0/")

    os.makedirs(QUAT_PX, exist_ok=True)
    count_gltf = 0
    count_png = 0
    for fn in os.listdir(QUAT_SRC):
        src = os.path.join(QUAT_SRC, fn)
        dst = os.path.join(QUAT_PX, fn)
        if fn.endswith(".gltf") or fn.endswith(".bin"):
            if not os.path.exists(dst):
                shutil.copyfile(src, dst)
            count_gltf += 1
        elif fn.endswith(".png"):
            is_alpha = "VineLeaf" in fn
            is_color = ("BaseColor" in fn) and (not is_alpha)
            pixelize_texture(src, dst, is_color=is_color, is_alpha=is_alpha)
            count_png += 1
    print(f"Prepared Quaternius pixel-art staging dir: {count_gltf} gltf/bin files, {count_png} pixelated textures.")

    # Also copy Kenney's crisp 64x64 CC0 pixel-art cobblestone & wood planks as optional reference textures
    k_tex = os.path.join(KENNEY_DIR, "Models", "GLB format", "Textures")
    for src_name, dst_name in [
        ("cobblestone.png", "cc0_kenney_cobblestone.png"),
        ("planks.png", "cc0_kenney_planks.png"),
        ("roof.png", "cc0_kenney_roof.png"),
    ]:
        shutil.copyfile(os.path.join(k_tex, src_name), os.path.join(TEX_DIR, dst_name))

    # Upgrade city_flagstone.png & stone_brick.png to genuine CC0 Quaternius pixel-quantized masonry
    # so ground plazas, retaining walls & buildings share ONE 100% cohesive human-authored CC0 art style!
    for q_src, t_dst in [
        ("T_Brick_BaseColor.png", "city_flagstone.png"),
        ("T_Brick_Normal.png", "city_flagstone_normal.png"),
        ("T_UnevenBrick_BaseColor.png", "stone_brick.png"),
        ("T_UnevenBrick_Normal.png", "stone_brick_normal.png"),
        ("T_WoodTrim_BaseColor.png", "wood_planks.png"),
        ("T_WoodTrim_Normal.png", "wood_planks_normal.png"),
    ]:
        sp = os.path.join(QUAT_PX, q_src)
        dp = os.path.join(TEX_DIR, t_dst)
        if os.path.exists(sp):
            shutil.copyfile(sp, dp)
    print("Synced genuine CC0 Quaternius masonry & timber textures to assets/textures/!")


if __name__ == "__main__":
    main()
