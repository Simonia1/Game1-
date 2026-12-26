#!/usr/bin/env python3
"""
Blender 4.3 headless 3D asset generator for HD-2D Fantasy Action-Adventure.
Follows the Octopath Traveler HD-2D visual pipeline:
  - Real 3D low-poly architecture & props wrapped in crisp pixel-art textures
  - Matte ground/stone/wood materials (roughness >= 0.88, never glossy plastic)
  - Dark roof eave undersides & warm glowing emissive windows
  - Curved bowl-shaped staggered foliage cards for 3D pixel-art trees
Exports clean .glb files to /Users/li/Desktop/Game1-/assets/models/
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
MODEL_DIR = "/Users/li/Desktop/Game1-/assets/models"
os.makedirs(MODEL_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pixel_material(name, tex_file=None, color=(0.5, 0.5, 0.5, 1.0),
                        roughness=0.92, metallic=0.0, emission_file=None,
                        emission_color=None, emission_strength=0.0,
                        alpha_clip=False):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    # Reduce specular highlight to keep HD-2D matte look
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.12
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if tex_file:
        img = bpy.data.images.load(os.path.join(TEX_DIR, tex_file), check_existing=True)
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = img
        tex.interpolation = "Closest"  # Crisp nearest-neighbor pixel art!
        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if alpha_clip:
            links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
            mat.blend_method = "CLIP" if hasattr(mat, "blend_method") else "OPAQUE"
    else:
        bsdf.inputs["Base Color"].default_value = color

    if emission_file:
        eimg = bpy.data.images.load(os.path.join(TEX_DIR, emission_file), check_existing=True)
        etex = nodes.new("ShaderNodeTexImage")
        etex.image = eimg
        etex.interpolation = "Closest"
        links.new(etex.outputs["Color"], bsdf.inputs["Emission Color"])
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    elif emission_color is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    return mat


def box_uv_project(obj, scale=0.5):
    """Deterministic world-space cubic UV projection for crisp uniform pixel density."""
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay and ax >= az:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)
    bm.to_mesh(mesh)
    bm.free()


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.5, unit_uv=False):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    if unit_uv:
        # Map 0..1 on every face (ideal for windows & signs)
        bm2 = bmesh.new()
        bm2.from_mesh(mesh)
        uv = bm2.loops.layers.uv.verify()
        for f in bm2.faces:
            coords = [(0, 0), (1, 0), (1, 1), (0, 1)]
            for i, loop in enumerate(f.loops):
                loop[uv].uv = coords[i % 4]
        bm2.to_mesh(mesh)
        bm2.free()
    else:
        box_uv_project(obj, scale=uv_scale)
    return obj


def add_cyl(name, radius1, radius2, depth, segs, loc, mat, rot=(0, 0, 0), uv_scale=0.5):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs,
        radius1=radius1, radius2=radius2, depth=depth
    )
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    box_uv_project(obj, scale=uv_scale)
    return obj


def add_pitched_roof(name, width, depth, height, overhang, z_base, mat_roof, mat_eave):
    """Pitched medieval roof with dark overhanging eave underside (video tip: 屋檐底暗一些!)."""
    hw = width * 0.5 + overhang
    hd = depth * 0.5 + overhang
    bm = bmesh.new()
    # Two sloped roof slabs + gable infill
    # Left slope (x negative -> ridge at x=0)
    verts = [
        bm.verts.new((-hw, -hd, z_base)),
        bm.verts.new((0.0, -hd, z_base + height)),
        bm.verts.new((hw, -hd, z_base)),
        bm.verts.new((-hw, hd, z_base)),
        bm.verts.new((0.0, hd, z_base + height)),
        bm.verts.new((hw, hd, z_base)),
    ]
    # Roof slope faces (material 0 = roof tiles)
    f1 = bm.faces.new((verts[0], verts[3], verts[4], verts[1]))
    f2 = bm.faces.new((verts[1], verts[4], verts[5], verts[2]))
    f1.material_index = 0
    f2.material_index = 0
    # Gable triangles (material 1 = dark eave/wood)
    f3 = bm.faces.new((verts[0], verts[1], verts[2]))
    f4 = bm.faces.new((verts[5], verts[4], verts[3]))
    # Bottom eave underside (material 1 = dark eave!)
    f5 = bm.faces.new((verts[2], verts[5], verts[3], verts[0]))
    for f in (f3, f4, f5):
        f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_roof)
    obj.data.materials.append(mat_eave)
    box_uv_project(obj, scale=0.45)
    return obj


def export_glb(filename):
    path = os.path.join(MODEL_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_texcoords=True,
        export_normals=True,
        export_materials="EXPORT",
        export_yup=True,
    )
    print(f"Exported {path}")


# ---------------------------------------------------------------------------
# 1. HALF-TIMBERED FANTASY HOUSES (Cottage & Tavern)
# ---------------------------------------------------------------------------
def build_house(filename, roof_tex="roof_slate.png", width=5.6, depth=4.4, stories=2):
    clear_scene()
    m_stone = make_pixel_material("Stone", "stone_brick.png", roughness=0.95)
    m_wall = make_pixel_material("Wall", "house_wall.png", roughness=0.92)
    m_roof = make_pixel_material("Roof", roof_tex, roughness=0.88)
    m_eave = make_pixel_material("DarkEave", color=(0.09, 0.06, 0.05, 1.0), roughness=0.96)
    m_wood = make_pixel_material("DarkWood", "wood_planks.png", roughness=0.92)
    m_win = make_pixel_material(
        "WarmWindow", "window_warm.png", roughness=0.4,
        emission_file="window_warm_emission.png", emission_strength=3.2
    )
    m_door = make_pixel_material("Door", color=(0.24, 0.14, 0.09, 1.0), roughness=0.9)

    # Stone foundation plinth
    add_box("Foundation", (width + 0.25, depth + 0.25, 0.8), (0, 0, 0.4), m_stone, uv_scale=0.5)
    # Main timber-framed body
    body_h = 2.6 * stories
    add_box("Body", (width, depth, body_h), (0, 0, 0.8 + body_h * 0.5), m_wall, uv_scale=0.38)
    # Corner dark timber posts
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(f"Post_{sx}_{sy}", (0.28, 0.28, body_h + 0.1),
                    (sx * (width * 0.5), sy * (depth * 0.5), 0.8 + body_h * 0.5), m_eave)
    # Mid-floor overhang timber beam belt
    add_box("Belt", (width + 0.24, depth + 0.24, 0.22), (0, 0, 3.45), m_eave)

    # Pitched roof with deep dark eave overhang
    z_roof = 0.8 + body_h
    add_pitched_roof("Roof", width, depth, 2.5, 0.55, z_roof, m_roof, m_eave)
    # Roof ridge beam
    add_box("Ridge", (0.22, depth + 1.15, 0.24), (0, 0, z_roof + 2.52), m_eave)

    # Dormer window on front slope (+Y is front? Let's put front on +Y so in Godot +Z faces camera!)
    # Note: Blender +Y becomes Godot -Z; Blender -Y becomes Godot +Z (towards camera!).
    # So build the heroic front facade facing -Y (which faces +Z in Godot)!
    front_y = -depth * 0.5

    # Front timber porch canopy + recessed arched-feel door
    add_box("DoorFrame", (1.35, 0.22, 2.15), (0, front_y - 0.06, 1.85), m_eave)
    add_box("Door", (1.05, 0.16, 1.95), (0, front_y - 0.08, 1.78), m_door)
    add_box("PorchSteps", (1.8, 0.7, 0.35), (0, front_y - 0.42, 0.18), m_stone)
    add_box("PorchRoof", (1.9, 0.9, 0.18), (0, front_y - 0.48, 3.05), m_roof, rot=(0.28, 0, 0))
    add_box("PorchEave", (1.85, 0.82, 0.08), (0, front_y - 0.48, 2.95), m_eave, rot=(0.28, 0, 0))

    # Warm glowing windows on ground & second floor (front -Y and sides ±X)
    win_positions = [
        (-width * 0.31, front_y - 0.05, 2.1),
        (width * 0.31, front_y - 0.05, 2.1),
    ]
    if stories >= 2:
        win_positions += [
            (-width * 0.30, front_y - 0.05, 4.6),
            (0.0, front_y - 0.05, 4.6),
            (width * 0.30, front_y - 0.05, 4.6),
        ]
    for i, (wx, wy, wz) in enumerate(win_positions):
        add_box(f"Win_{i}", (1.05, 0.14, 1.15), (wx, wy, wz), m_win, unit_uv=True)
        # Window flowerbox sill
        add_box(f"Sill_{i}", (1.22, 0.30, 0.18), (wx, wy - 0.12, wz - 0.62), m_wood)

    # Side glowing windows (±X)
    for sx in (-1, 1):
        add_box(f"SideWin_{sx}", (0.14, 1.05, 1.15), (sx * (width * 0.5 + 0.05), 0.0, 2.2), m_win, unit_uv=True)
        if stories >= 2:
            add_box(f"SideWin2_{sx}", (0.14, 1.05, 1.15), (sx * (width * 0.5 + 0.05), 0.0, 4.6), m_win, unit_uv=True)

    # Stone chimney rising out of roof
    add_box("Chimney", (0.85, 0.85, 3.2), (width * 0.3, depth * 0.2, z_roof + 1.4), m_stone, uv_scale=0.6)
    add_box("ChimneyCap", (1.02, 1.02, 0.2), (width * 0.3, depth * 0.2, z_roof + 3.05), m_eave)

    # Hanging lantern bracket beside door
    add_box("Bracket", (0.45, 0.10, 0.10), (0.95, front_y - 0.28, 2.75), m_eave)
    m_lglass = make_pixel_material("LanternGlow", color=(1.0, 0.82, 0.38, 1.0),
                                   emission_color=(1.0, 0.78, 0.34), emission_strength=4.5)
    add_box("DoorLantern", (0.24, 0.24, 0.34), (1.05, front_y - 0.38, 2.50), m_lglass)

    export_glb(filename)


# ---------------------------------------------------------------------------
# 2. ARCHED STONE BRIDGE (Signature HD-2D River Crossing!)
# ---------------------------------------------------------------------------
def build_stone_bridge():
    clear_scene()
    m_stone = make_pixel_material("BridgeStone", "stone_brick.png", roughness=0.95)
    m_cobble = make_pixel_material("BridgeDeck", "cobblestone.png", roughness=0.94)
    m_dark = make_pixel_material("BridgeTrim", color=(0.14, 0.15, 0.18, 1.0), roughness=0.92)
    m_glow = make_pixel_material("BridgeLantern", color=(1.0, 0.85, 0.45, 1.0),
                                 emission_color=(1.0, 0.78, 0.34), emission_strength=4.5)

    span = 9.0
    width = 3.6
    segs = 14
    for i in range(segs):
        t0 = i / segs
        t1 = (i + 1) / segs
        tm = (t0 + t1) * 0.5
        x = (tm - 0.5) * span
        seg_w = span / segs + 0.06
        arch_z = math.sin(tm * math.pi) * 0.72
        slope = math.cos(tm * math.pi) * 0.24
        # Cobblestone walking deck slab
        add_box(f"Deck_{i}", (seg_w, width, 0.35), (x, 0, arch_z + 0.22), m_cobble, rot=(0, -slope, 0), uv_scale=0.5)
        # Supporting arch masonry piers near ends
        if tm < 0.22 or tm > 0.78:
            add_box(f"Pier_{i}", (seg_w, width - 0.2, 1.8), (x, 0, arch_z - 0.8), m_stone, uv_scale=0.5)
        # Left & Right stone parapet walls
        for sy in (-1, 1):
            add_box(f"Wall_{i}_{sy}", (seg_w, 0.32, 0.78),
                    (x, sy * (width * 0.5 - 0.16), arch_z + 0.72), m_stone, rot=(0, -slope, 0), uv_scale=0.55)

    # 4 Corner stone lantern pillars
    for sx in (-1, 1):
        for sy in (-1, 1):
            px = sx * (span * 0.48)
            py = sy * (width * 0.5 - 0.16)
            add_box(f"Pillar_{sx}_{sy}", (0.48, 0.48, 1.45), (px, py, 0.75), m_stone)
            add_box(f"Cap_{sx}_{sy}", (0.58, 0.58, 0.16), (px, py, 1.52), m_dark)
            add_box(f"Lamp_{sx}_{sy}", (0.30, 0.30, 0.38), (px, py, 1.78), m_glow)
            add_box(f"LampTop_{sx}_{sy}", (0.42, 0.42, 0.12), (px, py, 2.02), m_dark)

    export_glb("stone_bridge.glb")


# ---------------------------------------------------------------------------
# 3. 3D MARKET STALL (Directly answering the video's 2D-vs-3D stall lesson!)
# ---------------------------------------------------------------------------
def build_market_stall():
    clear_scene()
    m_wood = make_pixel_material("StallWood", "wood_planks.png", roughness=0.92)
    m_dark = make_pixel_material("StallDark", color=(0.18, 0.12, 0.08, 1.0), roughness=0.94)
    m_awning = make_pixel_material("Awning", "awning_stripe.png", roughness=0.92)
    m_bread = make_pixel_material("Bread", color=(0.76, 0.50, 0.24, 1.0), roughness=0.90)
    m_potion = make_pixel_material("Potion", color=(0.24, 0.86, 0.94, 1.0),
                                   emission_color=(0.22, 0.84, 0.95), emission_strength=2.2)

    # Wooden counter table
    add_box("Counter", (2.6, 1.2, 0.95), (0, 0, 0.48), m_wood, uv_scale=0.6)
    add_box("CounterTop", (2.78, 1.35, 0.12), (0, 0, 0.98), m_dark)
    # 4 corner timber posts
    for sx in (-1, 1):
        add_box(f"FPost_{sx}", (0.16, 0.16, 2.45), (sx * 1.22, -0.52, 1.22), m_dark)
        add_box(f"BPost_{sx}", (0.16, 0.16, 2.75), (sx * 1.22, 0.52, 1.38), m_dark)
    # Sloped striped 3D awning roof!
    add_box("Awning", (2.95, 1.85, 0.12), (0, -0.05, 2.55), m_awning, rot=(0.24, 0, 0), uv_scale=0.7)
    add_box("AwningValance", (2.95, 0.08, 0.28), (0, -0.92, 2.24), m_awning, uv_scale=0.7)

    # 3D goods on counter (crates, loaves, glowing astral potions)
    add_box("CrateL", (0.68, 0.52, 0.34), (-0.78, -0.1, 1.18), m_wood, rot=(0.22, 0, 0))
    for i in range(3):
        add_cyl(f"Loaf_{i}", 0.11, 0.09, 0.22, 8, (-0.95 + i * 0.18, -0.1, 1.34), m_bread, rot=(math.pi * 0.5, 0, 0.2))
    add_box("CrateR", (0.68, 0.52, 0.34), (0.72, -0.1, 1.18), m_wood, rot=(0.22, 0, 0))
    for i in range(3):
        add_cyl(f"Flask_{i}", 0.08, 0.04, 0.26, 8, (0.52 + i * 0.20, -0.1, 1.38), m_potion)
    export_glb("market_stall.glb")


# ---------------------------------------------------------------------------
# 4. TOWN PLAZA FOUNTAIN & WATERWHEEL
# ---------------------------------------------------------------------------
def build_fountain():
    clear_scene()
    m_stone = make_pixel_material("FountainStone", "stone_brick.png", roughness=0.92)
    m_water = make_pixel_material("FountainWater", color=(0.22, 0.68, 0.84, 1.0), roughness=0.25,
                                  emission_color=(0.18, 0.66, 0.86), emission_strength=1.4)
    add_cyl("OuterBase", 2.05, 1.95, 0.55, 8, (0, 0, 0.28), m_stone, uv_scale=0.5)
    add_cyl("WaterPool", 1.72, 1.72, 0.12, 8, (0, 0, 0.52), m_water)
    add_cyl("Pedestal", 0.42, 0.30, 1.55, 8, (0, 0, 1.05), m_stone, uv_scale=0.7)
    add_cyl("MidBowl", 0.95, 0.35, 0.28, 8, (0, 0, 1.55), m_stone, uv_scale=0.7)
    add_cyl("MidWater", 0.80, 0.80, 0.08, 8, (0, 0, 1.68), m_water)
    add_cyl("Spire", 0.22, 0.06, 0.85, 8, (0, 0, 2.08), m_stone)
    add_cyl("CrystalOrb", 0.18, 0.18, 0.24, 8, (0, 0, 2.55), m_water)
    export_glb("fountain.glb")


def build_waterwheel():
    clear_scene()
    m_wood = make_pixel_material("WheelWood", "wood_planks.png", roughness=0.92)
    m_dark = make_pixel_material("WheelIron", color=(0.16, 0.14, 0.13, 1.0), roughness=0.85)
    # Hub along X axis (so it spins around X or Y)
    add_cyl("Hub", 0.32, 0.32, 0.95, 10, (0, 0, 0), m_dark, rot=(0, math.pi * 0.5, 0))
    radius = 1.85
    for k in range(12):
        ang = k * (2 * math.pi / 12.0)
        sy = math.cos(ang) * radius
        sz = math.sin(ang) * radius
        # Spoke
        if k % 2 == 0:
            add_box(f"Spoke_{k}", (0.14, radius * 2.0, 0.14), (0, 0, 0), m_wood, rot=(ang, 0, 0))
        # Rim segment & paddle
        add_box(f"RimL_{k}", (0.12, 1.02, 0.16), (-0.36, sy * 0.96, sz * 0.96), m_dark, rot=(ang + math.pi * 0.5, 0, 0))
        add_box(f"RimR_{k}", (0.12, 1.02, 0.16), (0.36, sy * 0.96, sz * 0.96), m_dark, rot=(ang + math.pi * 0.5, 0, 0))
        add_box(f"Paddle_{k}", (0.78, 0.34, 0.08), (0, sy, sz), m_wood, rot=(ang, 0, 0))
    export_glb("waterwheel.glb")


# ---------------------------------------------------------------------------
# 5. STREET LANTERN, ASTRAL BRAZIER, MOON-GATE PORTAL & RUIN PILLARS
# ---------------------------------------------------------------------------
def build_street_lantern():
    clear_scene()
    m_iron = make_pixel_material("Iron", color=(0.12, 0.13, 0.16, 1.0), roughness=0.82, metallic=0.3)
    m_glow = make_pixel_material("LanternFlame", color=(1.0, 0.88, 0.50, 1.0),
                                 emission_color=(1.0, 0.78, 0.32), emission_strength=5.5)
    add_cyl("Base", 0.24, 0.16, 0.45, 6, (0, 0, 0.22), m_iron)
    add_cyl("Pole", 0.08, 0.06, 2.75, 6, (0, 0, 1.65), m_iron)
    add_box("Arm", (0.55, 0.08, 0.08), (0.24, 0, 2.95), m_iron)
    add_box("Cap", (0.34, 0.34, 0.10), (0.45, 0, 2.86), m_iron)
    add_box("Glass", (0.24, 0.24, 0.38), (0.45, 0, 2.62), m_glow)
    add_box("Bottom", (0.28, 0.28, 0.08), (0.45, 0, 2.40), m_iron)
    export_glb("street_lantern.glb")


def build_astral_brazier():
    clear_scene()
    m_stone = make_pixel_material("BrazierStone", "ruin_stone.png", roughness=0.92)
    m_bronze = make_pixel_material("Bronze", color=(0.56, 0.42, 0.22, 1.0), roughness=0.7, metallic=0.35)
    add_cyl("Plinth", 0.62, 0.50, 0.35, 8, (0, 0, 0.18), m_stone, uv_scale=0.8)
    add_cyl("Column", 0.32, 0.28, 0.95, 8, (0, 0, 0.78), m_stone, uv_scale=0.8)
    add_cyl("Bowl", 0.26, 0.56, 0.38, 8, (0, 0, 1.38), m_bronze)
    export_glb("astral_brazier.glb")


def build_moon_gate():
    """Grand ancient Moon-Gate Portal arch with mossy stone & glowing cyan crystal rune ring."""
    clear_scene()
    m_ruin = make_pixel_material("RuinStone", "ruin_stone.png", roughness=0.93)
    m_rune = make_pixel_material("PortalRune", color=(0.35, 0.95, 1.0, 1.0),
                                 emission_color=(0.28, 0.90, 1.0), emission_strength=4.8)
    m_step = make_pixel_material("Steps", "stone_brick.png", roughness=0.95)

    # Stepped dais
    add_box("Step1", (6.2, 3.2, 0.35), (0, 0, 0.18), m_step, uv_scale=0.5)
    add_box("Step2", (5.2, 2.4, 0.35), (0, 0, 0.52), m_step, uv_scale=0.5)

    # Circular stone arch ring made of 16 carved wedge stones
    rad = 2.35
    cz = 2.85
    for k in range(15):
        ang = -0.18 * math.pi + (k / 14.0) * (1.36 * math.pi)
        x = math.cos(ang) * rad
        z = cz + math.sin(ang) * rad
        add_box(f"ArchStone_{k}", (0.78, 1.05, 0.72), (x, 0, z), m_ruin, rot=(0, -ang, 0), uv_scale=0.5)
        if k % 2 == 0:
            rx = math.cos(ang) * (rad - 0.34)
            rz = cz + math.sin(ang) * (rad - 0.34)
            add_box(f"ArchRune_{k}", (0.20, 0.92, 0.22), (rx, 0, rz), m_rune, rot=(0, -ang, 0))

    # Flanking pillars
    for sx in (-1, 1):
        add_box(f"BasePillar_{sx}", (1.05, 1.15, 2.2), (sx * 2.35, 0, 1.55), m_ruin, uv_scale=0.5)
    # Floating crystal diamond in center!
    add_cyl("CrystalTop", 0.36, 0.02, 0.72, 4, (0, 0, cz + 0.36), m_rune)
    add_cyl("CrystalBot", 0.02, 0.36, 0.72, 4, (0, 0, cz - 0.36), m_rune)
    export_glb("moon_gate.glb")


def build_ruin_pillar():
    clear_scene()
    m_ruin = make_pixel_material("RuinStone", "ruin_stone.png", roughness=0.93)
    m_rune = make_pixel_material("PillarRune", color=(0.35, 0.92, 1.0, 1.0),
                                 emission_color=(0.24, 0.86, 0.98), emission_strength=3.2)
    add_box("Base", (1.35, 1.35, 0.45), (0, 0, 0.22), m_ruin, uv_scale=0.6)
    add_cyl("Shaft", 0.46, 0.42, 4.4, 8, (0, 0, 2.6), m_ruin, uv_scale=0.5)
    add_cyl("RuneBand", 0.48, 0.48, 0.26, 8, (0, 0, 2.7), m_rune)
    add_box("Capital", (1.28, 1.28, 0.38), (0, 0, 4.95), m_ruin, uv_scale=0.6)
    export_glb("ruin_pillar.glb")


# ---------------------------------------------------------------------------
# 6. OCTOPATH-STYLE CURVED-LEAF 3D TREES! (Video Breakthrough Technique!)
# ---------------------------------------------------------------------------
def add_curved_leaf_card(name, center, rot_euler, size, mat, curve_depth=0.22):
    """Create a 3x3 subdivided quad bent smoothly into a bowl shape (微弯成碗状)."""
    bm = bmesh.new()
    segs = 2
    verts = []
    for iy in range(segs + 1):
        row = []
        v = iy / segs
        for ix in range(segs + 1):
            u = ix / segs
            px = (u - 0.5) * size
            py = (v - 0.5) * size
            # Bowl curvature: center bulges outward (+Z in local card space), edges curve back!
            r2 = ((u - 0.5) * 2.0) ** 2 + ((v - 0.5) * 2.0) ** 2
            pz = (1.0 - min(1.0, r2 * 0.5)) * curve_depth
            row.append(bm.verts.new((px, py, pz)))
        verts.append(row)

    uv_layer = bm.loops.layers.uv.verify()
    for iy in range(segs):
        for ix in range(segs):
            v00 = verts[iy][ix]
            v10 = verts[iy][ix + 1]
            v11 = verts[iy + 1][ix + 1]
            v01 = verts[iy + 1][ix]
            f = bm.faces.new((v00, v10, v11, v01))
            uvs = [
                (ix / segs, iy / segs),
                ((ix + 1) / segs, iy / segs),
                ((ix + 1) / segs, (iy + 1) / segs),
                (ix / segs, (iy + 1) / segs),
            ]
            for loop, uv in zip(f.loops, uvs):
                loop[uv_layer].uv = uv

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = center
    obj.rotation_euler = rot_euler
    obj.data.materials.append(mat)
    return obj


def build_hd2d_tree(filename, foliage_tex, seed=1, scale=1.0):
    """Build true 3D trunk + branches + 24 staggered curved bowl-shaped foliage cards."""
    clear_scene()
    rng = random.Random(seed)
    m_bark = make_pixel_material("Bark", "bark.png", roughness=0.95)
    m_leaf = make_pixel_material("LeafCluster", foliage_tex, roughness=0.92, alpha_clip=True)

    # Tapered trunk + flared roots
    add_cyl("Trunk", 0.36 * scale, 0.18 * scale, 2.7 * scale, 7, (0, 0, 1.35 * scale), m_bark, uv_scale=0.9)
    for r_i in range(4):
        ang = r_i * (math.pi * 0.5) + 0.3
        add_cyl(
            f"Root_{r_i}", 0.16 * scale, 0.06 * scale, 0.85 * scale, 5,
            (math.cos(ang) * 0.28 * scale, math.sin(ang) * 0.28 * scale, 0.25 * scale),
            m_bark, rot=(math.sin(ang) * 0.75, -math.cos(ang) * 0.75, 0)
        )

    # 5 organic diverging branches
    branch_tips = []
    for b_i in range(5):
        ang = b_i * (2 * math.pi / 5.0) + rng.uniform(-0.2, 0.2)
        tilt = rng.uniform(0.45, 0.72)
        blen = rng.uniform(1.15, 1.55) * scale
        bz = rng.uniform(2.1, 2.55) * scale
        bx = math.cos(ang) * (blen * 0.45)
        by = math.sin(ang) * (blen * 0.45)
        add_cyl(
            f"Branch_{b_i}", 0.13 * scale, 0.06 * scale, blen, 5,
            (bx, by, bz + 0.35 * scale), m_bark,
            rot=(math.sin(ang) * tilt, -math.cos(ang) * tilt, 0)
        )
        branch_tips.append(Vector((math.cos(ang) * blen * 0.82, math.sin(ang) * blen * 0.82, bz + 0.85 * scale)))
    # Top crown tip
    branch_tips.append(Vector((0, 0, 3.85 * scale)))

    # Place staggered curved bowl-shaped pixel foliage cards around every branch tip!
    # Tilted slightly upward & outward so from the 3/4 HD-2D camera they overlap with lush depth!
    card_idx = 0
    for tip in branch_tips:
        n_cards = 4 if tip.z < 3.6 * scale else 5
        for k in range(n_cards):
            ang = k * (2 * math.pi / n_cards) + rng.uniform(-0.35, 0.35)
            off = Vector((math.cos(ang) * 0.55 * scale, math.sin(ang) * 0.55 * scale, rng.uniform(-0.22, 0.35) * scale))
            pos = tip + off
            # Face somewhat toward the 3/4 camera (-Y/+Z in Blender) with organic variation
            rx = math.radians(rng.uniform(42, 72))
            ry = math.radians(rng.uniform(-22, 22))
            rz = math.radians(rng.uniform(-35, 35))
            csize = rng.uniform(1.45, 1.95) * scale
            add_curved_leaf_card(f"LeafCard_{card_idx}", pos, (rx, ry, rz), csize, m_leaf, curve_depth=0.28 * scale)
            # Also add a cross-angled card so side/orbit views never look thin!
            add_curved_leaf_card(
                f"LeafCardBack_{card_idx}", pos + Vector((0, 0.12 * scale, -0.06 * scale)),
                (rx, ry, rz + math.pi * 0.48), csize * 0.92, m_leaf, curve_depth=0.24 * scale
            )
            card_idx += 1

    export_glb(filename)


def build_bush_cluster():
    clear_scene()
    rng = random.Random(55)
    m_bush = make_pixel_material("BushCluster", "foliage_bush.png", roughness=0.92, alpha_clip=True)
    for i in range(6):
        ang = i * (2 * math.pi / 6.0)
        pos = Vector((math.cos(ang) * 0.32, math.sin(ang) * 0.32, 0.48 + rng.uniform(-0.08, 0.14)))
        add_curved_leaf_card(
            f"Bush_{i}", pos,
            (math.radians(rng.uniform(55, 78)), 0, ang),
            rng.uniform(0.95, 1.22), m_bush, curve_depth=0.20
        )
    export_glb("bush_cluster.glb")


if __name__ == "__main__":
    build_house("house_cottage.glb", roof_tex="roof_slate.png", width=5.6, depth=4.4, stories=2)
    build_house("house_tavern.glb", roof_tex="roof_terracotta.png", width=6.6, depth=4.8, stories=2)
    build_stone_bridge()
    build_market_stall()
    build_fountain()
    build_waterwheel()
    build_street_lantern()
    build_astral_brazier()
    build_moon_gate()
    build_ruin_pillar()
    build_hd2d_tree("tree_emerald.glb", "foliage_emerald.png", seed=10, scale=1.05)
    build_hd2d_tree("tree_autumn.glb", "foliage_autumn.png", seed=20, scale=1.0)
    build_hd2d_tree("tree_blossom.glb", "foliage_blossom.png", seed=30, scale=0.95)
    build_bush_cluster()
    print("ALL BLENDER HD-2D 3D MODELS BUILT SUCCESSFULLY!")
