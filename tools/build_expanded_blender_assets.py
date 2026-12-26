#!/usr/bin/env python3
"""
Blender 4.3 headless generator for Expanded Aldervale modular 3D HD-2D assets:
- Underground Vaulted Stone Sewer modules (straight, corner, T-junction, iron gate)
- Brass Gas Conduit & Shutoff Valve (Orin's underground marsh-gas piping)
- Surface-to-Underground entrances (Cellar Trapdoor Hatch, Graveyard Dry Well)
- Expanded Town landmarks (River Smuggler Barge, Pilgrim Tent, Graveyard Stones,
  Priory Belltower, Wide Stone Terrace Stairway, Wine Barrel Rack, Wooden Dock Pier)
All meshes use crisp box/planar UVs mapped to pixel-art textures with matte PBR roughness.
Run with:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/build_expanded_blender_assets.py
"""

import math
import os
import bpy
import bmesh
from mathutils import Vector

TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
OUT_DIR = "/Users/li/Desktop/Game1-/assets/models"
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, tex_file: str = None, color=(0.5, 0.5, 0.5, 1.0), emission_col=None, emission_strength=0.0, roughness=0.92):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Specular IOR Level"].default_value = 0.08
    if tex_file:
        full_p = os.path.join(TEX_DIR, tex_file)
        if os.path.exists(full_p):
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(full_p, check_existing=True)
            tex.interpolation = "Closest"
            links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            bsdf.inputs["Base Color"].default_value = color
    else:
        bsdf.inputs["Base Color"].default_value = color

    if emission_col is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission_col
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def box_uv_project(obj, scale=0.45):
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            v = loop.vert.co
            if az >= ax and az >= ay:
                u, w = v.x * scale, v.y * scale
            elif ax >= ay and ax >= az:
                u, w = v.y * scale, v.z * scale
            else:
                u, w = v.x * scale, v.z * scale
            loop[uv_layer].uv = (u, w)
    bm.to_mesh(me)
    bm.free()


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.45):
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
    box_uv_project(obj, uv_scale)
    return obj


def add_cyl(name, radius, depth, loc, mat, rot=(0, 0, 0), segs=12, uv_scale=0.5, radius2=None):
    r2 = radius if radius2 is None else radius2
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=radius, radius2=r2, depth=depth)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    box_uv_project(obj, uv_scale)
    return obj


def export_glb(filename: str):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_materials="EXPORT",
        export_yup=True,
    )
    print(f"Exported {path}")


def build_sewer_tunnel_straight():
    """6m long open-top vaulted stone sewer channel with stone walkways on both sides & arch ribs."""
    clear_scene()
    stone = make_mat("SewerStone", "stone_brick.png", (0.28, 0.30, 0.32, 1.0))
    floor_m = make_mat("SewerFloor", "sanctum_floor.png", (0.22, 0.25, 0.24, 1.0))
    iron = make_mat("DarkIron", None, (0.14, 0.14, 0.16, 1.0), roughness=0.75)

    # Walkways left & right (canal gap in center X: -1.1..+1.1, walkways X: -3.2..-1.1 and +1.1..+3.2)
    add_box("WalkL", (2.1, 6.0, 0.6), (-2.15, 0.0, -0.3), floor_m, uv_scale=0.28)
    add_box("WalkR", (2.1, 6.0, 0.6), (2.15, 0.0, -0.3), floor_m, uv_scale=0.28)
    # Recessed canal floor below water
    add_box("CanalBed", (2.4, 6.0, 0.3), (0.0, 0.0, -0.75), stone, uv_scale=0.35)
    # Low stone curbs along canal
    add_box("CurbL", (0.25, 6.0, 0.18), (-1.15, 0.0, 0.09), stone)
    add_box("CurbR", (0.25, 6.0, 0.18), (1.15, 0.0, 0.09), stone)
    # Thick side stone walls (height 3.2m, open top for angled HD-2D camera!)
    add_box("WallL", (0.7, 6.0, 3.2), (-3.55, 0.0, 1.6), stone, uv_scale=0.35)
    add_box("WallR", (0.7, 6.0, 3.2), (3.55, 0.0, 1.6), stone, uv_scale=0.35)
    # Stone buttress pilasters & partial overhead arch stubs for moody gothic sewer feel
    for y in (-2.5, 0.5, 2.5):
        add_box(f"PilL_{y}", (0.45, 0.55, 3.3), (-3.1, y, 1.65), stone)
        add_box(f"PilR_{y}", (0.45, 0.55, 3.3), (3.1, y, 1.65), stone)
        add_box(f"ArchStubL_{y}", (1.1, 0.45, 0.45), (-2.75, y, 3.15), stone, rot=(0, math.radians(-25), 0))
        add_box(f"ArchStubR_{y}", (1.1, 0.45, 0.45), (2.75, y, 3.15), stone, rot=(0, math.radians(25), 0))
    # Iron wall rings
    for y in (-1.5, 1.5):
        add_cyl(f"RingL_{y}", 0.12, 0.14, (-3.15, y, 1.5), iron, rot=(0, math.radians(90), 0), segs=8)
    export_glb("sewer_tunnel_straight.glb")


def build_sewer_tunnel_ew():
    """6m East-West open-front vaulted stone sewer (tall gothic North wall, low cutaway South curb for HD-2D camera!)."""
    clear_scene()
    stone = make_mat("SewerStone", "stone_brick.png", (0.28, 0.30, 0.32, 1.0))
    floor_m = make_mat("SewerFloor", "sanctum_floor.png", (0.22, 0.25, 0.24, 1.0))
    iron = make_mat("DarkIron", None, (0.14, 0.14, 0.16, 1.0), roughness=0.75)

    # Walkways North (+Y in Blender -> -Z in Godot) & South (-Y in Blender -> +Z in Godot)
    add_box("WalkN", (6.0, 2.2, 0.6), (0.0, 2.15, -0.3), floor_m, uv_scale=0.28)
    add_box("WalkS", (6.0, 2.2, 0.6), (0.0, -2.15, -0.3), floor_m, uv_scale=0.28)
    add_box("CanalBed", (6.0, 2.4, 0.3), (0.0, 0.0, -0.75), stone, uv_scale=0.35)
    add_box("CurbN", (6.0, 0.25, 0.18), (0.0, 1.12, 0.09), stone)
    add_box("CurbS", (6.0, 0.25, 0.18), (0.0, -1.12, 0.09), stone)
    # Tall dramatic gothic North back wall (Blender +Y -> Godot -Z)
    add_box("WallN", (6.0, 0.7, 3.4), (0.0, 3.55, 1.7), stone, uv_scale=0.35)
    # Low cutaway South foreground curb (Blender -Y -> Godot +Z) so HD-2D camera sees cleanly inside!
    add_box("CutawayS", (6.0, 0.6, 0.45), (0.0, -3.45, 0.22), stone, uv_scale=0.35)
    for x in (-2.5, 0.5, 2.5):
        add_box(f"PilN_{x}", (0.55, 0.45, 3.5), (x, 3.1, 1.75), stone)
        add_box(f"ArchStubN_{x}", (0.45, 1.15, 0.45), (x, 2.7, 3.3), stone, rot=(math.radians(22), 0, 0))
    for x in (-1.5, 1.5):
        add_cyl(f"RingN_{x}", 0.12, 0.14, (x, 3.15, 1.6), iron, rot=(math.radians(90), 0, 0), segs=8)
    export_glb("sewer_tunnel_ew.glb")


def build_sewer_grate_gate():
    """Heavy wrought-iron portcullis gate (used for one-way underground shortcut doors)."""
    clear_scene()
    stone = make_mat("GateStone", "stone_brick.png")
    iron = make_mat("GateIron", None, (0.16, 0.15, 0.17, 1.0), roughness=0.7)
    brass = make_mat("GateLock", None, (0.68, 0.52, 0.24, 1.0), roughness=0.55)

    # Stone arch frame
    add_box("PostL", (0.55, 0.65, 3.1), (-1.7, 0.0, 1.55), stone)
    add_box("PostR", (0.55, 0.65, 3.1), (1.7, 0.0, 1.55), stone)
    add_box("Lintel", (4.0, 0.7, 0.55), (0.0, 0.0, 3.1), stone)
    # Iron bars
    for i in range(-4, 5):
        add_cyl(f"Bar_{i}", 0.055, 2.85, (i * 0.34, 0.0, 1.42), iron, segs=8)
    for z in (0.6, 1.6, 2.55):
        add_box(f"Cross_{z}", (3.0, 0.14, 0.14), (0.0, 0.0, z), iron)
    # Padlock latch box
    add_box("Latch", (0.34, 0.24, 0.42), (1.25, 0.12, 1.35), brass)
    export_glb("sewer_grate_gate.glb")


def build_gas_valve_pipe():
    """Orin's hammered-brass subterranean marsh-gas pipe & shutoff wheel valve."""
    clear_scene()
    brass = make_mat("BrassPipe", None, (0.62, 0.46, 0.22, 1.0), roughness=0.62)
    iron = make_mat("ValveIron", None, (0.20, 0.18, 0.17, 1.0), roughness=0.72)
    glow = make_mat("GasGlow", None, (0.35, 0.92, 1.0, 1.0), emission_col=(0.30, 0.90, 1.0, 1.0), emission_strength=3.2)

    add_box("BasePlinth", (1.2, 1.0, 0.4), (0.0, 0.0, 0.2), iron)
    add_cyl("MainPipe", 0.24, 2.4, (0.0, 0.0, 1.4), brass, segs=12)
    add_cyl("SidePipe", 0.16, 1.4, (0.6, 0.0, 1.4), brass, rot=(0, math.radians(90), 0), segs=10)
    # Glowing pressure sight-glass
    add_cyl("SightGlass", 0.27, 0.45, (0.0, 0.0, 1.85), glow, segs=10)
    # Hand wheel on front (-Y facing camera!)
    add_cyl("Stem", 0.07, 0.45, (0.0, -0.35, 1.25), iron, rot=(math.radians(90), 0, 0), segs=8)
    for a in range(0, 360, 45):
        rad = math.radians(a)
        add_box(f"WheelRim_{a}", (0.14, 0.08, 0.24), (math.cos(rad) * 0.34, -0.58, 1.25 + math.sin(rad) * 0.34), brass, rot=(0, rad, 0))
    add_box("Spoke1", (0.68, 0.06, 0.07), (0.0, -0.58, 1.25), iron)
    add_box("Spoke2", (0.07, 0.06, 0.68), (0.0, -0.58, 1.25), iron)
    export_glb("gas_valve_pipe.glb")


def build_cellar_hatch():
    """Slanted weathered wooden cellar trapdoor framed in stone (surface entry to underground)."""
    clear_scene()
    stone = make_mat("HatchStone", "stone_brick.png")
    wood = make_mat("HatchWood", "wood_planks.png")
    iron = make_mat("HatchIron", None, (0.16, 0.15, 0.16, 1.0))

    add_box("StoneRim", (2.4, 2.2, 0.55), (0.0, 0.0, 0.27), stone)
    add_box("DarkHole", (1.8, 1.6, 0.1), (0.0, 0.0, 0.52), iron)
    # Half-open angled wooden cellar doors!
    add_box("DoorL", (0.92, 1.65, 0.12), (-0.75, 0.0, 0.85), wood, rot=(0, math.radians(-52), 0))
    add_box("DoorR", (0.92, 1.65, 0.12), (0.48, 0.0, 0.64), wood, rot=(0, math.radians(14), 0))
    add_box("IronStrap", (0.85, 0.14, 0.15), (0.48, 0.4, 0.66), iron, rot=(0, math.radians(14), 0))
    export_glb("cellar_hatch.glb")


def build_stone_well():
    """Ancient mossy graveyard dry well with wooden winch (underground shortcut exit!)."""
    clear_scene()
    stone = make_mat("WellStone", "stone_brick.png")
    wood = make_mat("WellWood", "wood_planks.png")
    roof = make_mat("WellRoof", "roof_slate.png")
    dark = make_mat("WellHole", None, (0.04, 0.04, 0.05, 1.0))

    add_cyl("WellWall", 1.15, 1.05, (0.0, 0.0, 0.52), stone, segs=12)
    add_cyl("WellRim", 1.26, 0.18, (0.0, 0.0, 1.05), stone, segs=12)
    add_cyl("WellInterior", 0.86, 0.12, (0.0, 0.0, 1.09), dark, segs=10)
    # Posts & peaked shingled cap
    add_box("PostL", (0.18, 0.18, 1.75), (-1.05, 0.0, 1.85), wood)
    add_box("PostR", (0.18, 0.18, 1.75), (1.05, 0.0, 1.85), wood)
    add_cyl("Winch", 0.10, 2.2, (0.0, 0.0, 1.85), wood, rot=(0, math.radians(90), 0), segs=8)
    add_box("RoofL", (2.5, 1.25, 0.16), (0.0, -0.45, 2.95), roof, rot=(math.radians(34), 0, 0))
    add_box("RoofR", (2.5, 1.25, 0.16), (0.0, 0.45, 2.95), roof, rot=(math.radians(-34), 0, 0))
    export_glb("stone_well.glb")


def build_river_barge():
    """Roderick's weathered wooden river smuggler barge with crates and warm bow lantern."""
    clear_scene()
    wood = make_mat("BargeWood", "wood_planks.png")
    dark_w = make_mat("BargeTrim", None, (0.24, 0.16, 0.11, 1.0))
    cloth = make_mat("CargoCloth", None, (0.38, 0.34, 0.28, 1.0))
    glow = make_mat("BowLantern", None, (1.0, 0.86, 0.45, 1.0), emission_col=(1.0, 0.78, 0.34, 1.0), emission_strength=3.5)

    # Flat hull
    add_box("HullBase", (4.6, 2.0, 0.42), (0.0, 0.0, 0.22), dark_w)
    add_box("Deck", (4.2, 1.75, 0.12), (0.0, 0.0, 0.46), wood)
    # Gunwales
    add_box("SideN", (4.7, 0.16, 0.48), (0.0, 0.96, 0.56), wood)
    add_box("SideS", (4.7, 0.16, 0.48), (0.0, -0.96, 0.56), wood)
    add_box("Bow", (0.85, 1.85, 0.48), (2.45, 0.0, 0.62), dark_w, rot=(0, math.radians(-18), 0))
    add_box("Stern", (0.7, 1.9, 0.52), (-2.35, 0.0, 0.58), dark_w, rot=(0, math.radians(15), 0))
    # Smuggled crates & tarpaulin
    add_box("Crate1", (0.85, 0.75, 0.70), (-0.8, 0.2, 0.85), wood)
    add_box("Crate2", (0.72, 0.68, 0.55), (-0.1, -0.25, 0.78), cloth)
    add_cyl("Barrel", 0.30, 0.76, (-1.55, -0.2, 0.88), dark_w, segs=10)
    # Bow lantern pole
    add_cyl("LanternPost", 0.06, 1.5, (2.2, 0.0, 1.25), dark_w, segs=8)
    add_box("LanternBulb", (0.26, 0.26, 0.34), (2.2, 0.0, 1.98), glow)
    export_glb("river_barge.glb")


def build_pilgrim_tent():
    """Patchwork dark-canvas refugee/flagellant camp tent."""
    clear_scene()
    canvas = make_mat("TentCanvas", None, (0.42, 0.37, 0.30, 1.0))
    patch = make_mat("TentPatch", None, (0.30, 0.24, 0.20, 1.0))
    wood = make_mat("TentWood", "wood_planks.png")

    add_box("SlopeL", (3.2, 2.35, 0.14), (0.0, -0.78, 1.18), canvas, rot=(math.radians(48), 0, 0))
    add_box("SlopeR", (3.2, 2.35, 0.14), (0.0, 0.78, 1.18), patch, rot=(math.radians(-48), 0, 0))
    add_box("BackWall", (0.14, 2.7, 1.55), (-1.55, 0.0, 0.78), patch)
    add_cyl("RidgePole", 0.08, 3.6, (0.0, 0.0, 2.02), wood, rot=(0, math.radians(90), 0), segs=8)
    add_cyl("PostF", 0.08, 2.1, (1.62, 0.0, 1.05), wood, segs=8)
    add_cyl("PostB", 0.08, 2.1, (-1.62, 0.0, 1.05), wood, segs=8)
    export_glb("pilgrim_tent.glb")


def build_grave_cluster():
    """Crooked mossy medieval tombstones & wooden cross."""
    clear_scene()
    stone = make_mat("GraveStone", "ruin_stone.png")
    wood = make_mat("GraveWood", "wood_planks.png")

    add_box("Tomb1", (0.78, 0.22, 1.25), (-0.75, 0.1, 0.60), stone, rot=(math.radians(4), math.radians(-8), math.radians(10)))
    add_box("Tomb1Cap", (0.58, 0.22, 0.26), (-0.78, 0.1, 1.28), stone, rot=(math.radians(4), math.radians(-8), math.radians(10)))
    add_box("Tomb2", (0.64, 0.20, 0.95), (0.72, -0.25, 0.45), stone, rot=(math.radians(-6), math.radians(7), math.radians(-14)))
    add_box("CrossV", (0.14, 0.12, 1.35), (0.05, 0.45, 0.66), wood, rot=(0, math.radians(6), math.radians(-5)))
    add_box("CrossH", (0.72, 0.12, 0.14), (0.05, 0.45, 1.02), wood, rot=(0, math.radians(6), math.radians(-5)))
    export_glb("grave_cluster.glb")


def build_chapel_belltower():
    """Tall weathered stone Northwood Priory Belltower (overlooking the stone bridge!)."""
    clear_scene()
    stone = make_mat("TowerStone", "stone_brick.png")
    roof = make_mat("TowerRoof", "roof_slate.png")
    wood = make_mat("TowerWood", "wood_planks.png")
    brass = make_mat("BellBrass", None, (0.66, 0.52, 0.26, 1.0), roughness=0.55)
    win = make_mat("TowerGlow", "window_warm.png", (1.0, 0.80, 0.42, 1.0), emission_col=(1.0, 0.72, 0.30, 1.0), emission_strength=2.2)

    # Solid lower stone tower base
    add_box("Base", (4.6, 4.6, 5.2), (0.0, 0.0, 2.6), stone, uv_scale=0.35)
    add_box("Ledge", (5.0, 5.0, 0.35), (0.0, 0.0, 5.3), stone)
    # Open belfry pillars
    for sx in (-1.75, 1.75):
        for sy in (-1.75, 1.75):
            add_box(f"BelfryP_{sx}_{sy}", (0.65, 0.65, 2.6), (sx, sy, 6.75), stone)
    # Hanging bronze bell inside belfry!
    add_cyl("Bell", 0.65, 0.95, (0.0, 0.0, 6.95), brass, segs=12)
    add_box("BellBeam", (3.6, 0.28, 0.28), (0.0, 0.0, 7.65), wood)
    # Steep slate spire roof (pure bmesh cone)
    add_cyl("Spire", 3.55, 3.8, (0.0, 0.0, 9.85), roof, rot=(0, 0, math.radians(45)), segs=4, uv_scale=0.4, radius2=0.18)
    # Warm arched door & narrow slit window on south face (-Y)
    add_box("Door", (1.45, 0.22, 2.2), (0.0, -2.32, 1.1), wood)
    add_box("Window", (0.75, 0.18, 1.35), (0.0, -2.32, 3.6), win)
    export_glb("chapel_belltower.glb")


def build_stone_stairs():
    """Wide 3D stepped stone staircase (height 1.4m, depth 3.4m, width 3.8m) for town terraces."""
    clear_scene()
    stone = make_mat("StairStone", "stone_brick.png")
    steps = 7
    total_h = 1.4
    total_d = 3.4
    for i in range(steps):
        sh = (i + 1) * (total_h / steps)
        sd = total_d / steps
        y = -total_d * 0.5 + (i + 0.5) * sd
        add_box(f"Step_{i}", (3.8, sd + 0.04, sh), (0.0, y, sh * 0.5), stone, uv_scale=0.45)
    # Side stone cheek walls
    add_box("CheekL", (0.35, total_d + 0.2, 1.65), (-2.05, 0.0, 0.82), stone)
    add_box("CheekR", (0.35, total_d + 0.2, 1.65), (2.05, 0.0, 0.82), stone)
    export_glb("stone_stairs.glb")


def build_wine_barrel_rack():
    """Cluster of medieval wine casks & wooden rack (for Tavern & Murder Cellar)."""
    clear_scene()
    wood = make_mat("BarrelWood", "wood_planks.png")
    iron = make_mat("BarrelIron", None, (0.16, 0.16, 0.18, 1.0))

    add_box("Rack", (2.2, 0.8, 0.25), (0.0, 0.0, 0.12), wood)
    for x in (-0.62, 0.0, 0.62):
        add_cyl(f"Cask_{x}", 0.34, 0.92, (x, 0.0, 0.66), wood, rot=(math.radians(90), 0, 0), segs=10)
        add_cyl(f"Hoop1_{x}", 0.355, 0.07, (x, -0.25, 0.66), iron, rot=(math.radians(90), 0, 0), segs=10)
        add_cyl(f"Hoop2_{x}", 0.355, 0.07, (x, 0.25, 0.66), iron, rot=(math.radians(90), 0, 0), segs=10)
    # Upright barrel beside rack (the murder wine barrel!)
    add_cyl("StandCask", 0.36, 0.95, (1.42, 0.15, 0.48), wood, segs=10)
    add_cyl("StandHoop", 0.375, 0.08, (1.42, 0.15, 0.72), iron, segs=10)
    export_glb("wine_barrel_rack.glb")


def build_wall_ladder():
    """Real 3D recessed stone shaft + vertical wood/iron wall ladder for climbing OUT of underground sewers!"""
    clear_scene()
    stone = make_mat("ShaftStone", "stone_brick.png")
    dark = make_mat("ShaftDark", None, (0.04, 0.04, 0.05, 1.0))
    wood = make_mat("LadderWood", "wood_planks.png")
    iron = make_mat("LadderIron", None, (0.20, 0.19, 0.21, 1.0), roughness=0.72)

    # Recessed stone shaft frame mounted flush against a North wall (facing -Y in Blender -> +Z toward camera in Godot)
    add_box("BackDark", (1.6, 0.16, 3.6), (0.0, 0.20, 1.8), dark)
    add_box("SideL", (0.36, 0.55, 3.6), (-0.95, 0.0, 1.8), stone)
    add_box("SideR", (0.36, 0.55, 3.6), (0.95, 0.0, 1.8), stone)
    add_box("TopCap", (2.3, 0.65, 0.36), (0.0, 0.0, 3.65), stone)
    # Two vertical wooden/iron ladder rails
    add_box("RailL", (0.11, 0.11, 3.55), (-0.42, -0.10, 1.78), wood)
    add_box("RailR", (0.11, 0.11, 3.55), (0.42, -0.10, 1.78), wood)
    # 8 horizontal iron rungs climbing straight up into the dark surface shaft!
    for i in range(8):
        z = 0.35 + i * 0.42
        add_cyl(f"Rung_{i}", 0.045, 0.86, (0.0, -0.10, z), iron, rot=(0, math.radians(90), 0), segs=8)
    export_glb("wall_ladder.glb")


def main():
    build_sewer_tunnel_straight()
    build_sewer_tunnel_ew()
    build_wall_ladder()
    build_sewer_grate_gate()
    build_gas_valve_pipe()
    build_cellar_hatch()
    build_stone_well()
    build_river_barge()
    build_pilgrim_tent()
    build_grave_cluster()
    build_chapel_belltower()
    build_stone_stairs()
    build_wine_barrel_rack()
    print("ALL 11 EXPANDED BLENDER 4.3 MODULAR ASSETS EXPORTED!")


if __name__ == "__main__":
    main()
