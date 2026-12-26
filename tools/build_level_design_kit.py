#!/usr/bin/env python3
"""
Blender 4.3 Headless Level-Design Architectural Kit for Expanded 168m x 140m Aldervale:
  1. stone_archway.glb      - Town gate / Priory courtyard gothic stone archway
  2. stone_wall_seg.glb     - 6m medieval courtyard stone wall with crenellated coping
  3. watchtower.glb         - Northwest highland circular/square stone watchtower (9.5m tall)
  4. wooden_catwalk.glb     - Elevated timber gallery / skybridge walkway (8m span)
  5. drawbridge_winch.glb   - Medieval iron-and-oak winch mechanism + raised/lowered bridge deck
  6. loot_chest.glb         - Iron-banded oak treasure/supply chest for hidden alley rewards
Pure bmesh creation (safe in --background headless Blender 4.3 on Apple Silicon).
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

OUT_DIR = "/Users/li/Desktop/Game1-/assets/models"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"
os.makedirs(OUT_DIR, exist_ok=True)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, tex_file: str, base_color=(0.75, 0.72, 0.68, 1.0), roughness=0.92, metallic=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_path = os.path.join(TEX_DIR, tex_file) if tex_file else ""
    if tex_path and os.path.exists(tex_path):
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(tex_path)
        tex.interpolation = "Closest"
        links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = base_color
    return mat


def add_box(bm: bmesh.types.BMesh, center, size, mat_idx=0, rot_xyz=(0.0, 0.0, 0.0)):
    sx, sy, sz = size
    cx, cy, cz = center
    rot = Euler(rot_xyz, "XYZ").to_matrix().to_4x4()
    scale = Matrix.Diagonal((sx, sy, sz, 1.0))
    trans = Matrix.Translation((cx, cy, cz))
    xform = trans @ rot @ scale
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=xform)
    verts = res["verts"]
    for f in bm.faces:
        if all(v in verts for v in f.verts):
            f.material_index = mat_idx


def apply_box_uvs(bm: bmesh.types.BMesh, uv_scale=0.35):
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * uv_scale, co.y * uv_scale
            elif ax >= ay and ax >= az:
                u, v = co.y * uv_scale, co.z * uv_scale
            else:
                u, v = co.x * uv_scale, co.z * uv_scale
            loop[uv_layer].uv = (u, v)


def finalize_and_export(name: str, bm: bmesh.types.BMesh, materials, uv_scale=0.38):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    apply_box_uvs(bm, uv_scale=uv_scale)
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm.to_mesh(mesh)
    bm.free()
    for m in materials:
        mesh.materials.append(m)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    out_path = os.path.join(OUT_DIR, f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=False,
        export_materials="EXPORT",
    )
    print("Exported:", out_path)


def build_stone_archway():
    reset_scene()
    m_stone = make_mat("ArchStone", "stone_brick.png", (0.62, 0.60, 0.58, 1.0))
    m_wood = make_mat("ArchWood", "wood_planks.png", (0.42, 0.28, 0.18, 1.0))
    m_iron = make_mat("ArchIron", "", (0.18, 0.20, 0.23, 1.0), roughness=0.65, metallic=0.6)
    bm = bmesh.new()
    # Two stout stone piers (span 4.6m clear width!)
    add_box(bm, (-2.8, 0.0, 2.4), (1.3, 1.3, 4.8), 0)
    add_box(bm, (2.8, 0.0, 2.4), (1.3, 1.3, 4.8), 0)
    # Stone plinths & capitals
    add_box(bm, (-2.8, 0.0, 0.35), (1.55, 1.55, 0.7), 0)
    add_box(bm, (2.8, 0.0, 0.35), (1.55, 1.55, 0.7), 0)
    add_box(bm, (-2.8, 0.0, 4.75), (1.5, 1.5, 0.45), 0)
    add_box(bm, (2.8, 0.0, 4.75), (1.5, 1.5, 0.45), 0)
    # Arch lintel & stepped gothic gable
    add_box(bm, (0.0, 0.0, 4.85), (6.9, 1.25, 0.95), 0)
    add_box(bm, (0.0, 0.0, 5.55), (4.6, 1.10, 0.65), 0)
    add_box(bm, (0.0, 0.0, 6.05), (2.2, 0.95, 0.55), 0)
    # Wooden roof eaves & iron lantern bracket
    add_box(bm, (0.0, 0.0, 5.25), (7.2, 1.6, 0.22), 1)
    add_box(bm, (0.0, 0.0, 4.10), (0.16, 0.16, 0.65), 2)
    add_box(bm, (0.0, 0.0, 3.65), (0.42, 0.42, 0.48), 2)
    finalize_and_export("stone_archway", bm, [m_stone, m_wood, m_iron], 0.36)


def build_stone_wall_seg():
    reset_scene()
    m_stone = make_mat("WallStone", "stone_brick.png", (0.60, 0.58, 0.56, 1.0))
    bm = bmesh.new()
    # 6.0m wide x 2.3m high medieval courtyard wall with coping stones & buttresses
    add_box(bm, (0.0, 0.0, 1.10), (6.0, 0.65, 2.20), 0)
    add_box(bm, (0.0, 0.0, 2.28), (6.15, 0.80, 0.22), 0)
    # Two subtle buttress piers
    add_box(bm, (-2.85, 0.0, 1.25), (0.85, 0.92, 2.50), 0)
    add_box(bm, (2.85, 0.0, 1.25), (0.85, 0.92, 2.50), 0)
    # Low crenellations along top
    for x in [-1.8, -0.6, 0.6, 1.8]:
        add_box(bm, (x, 0.0, 2.52), (0.72, 0.72, 0.30), 0)
    finalize_and_export("stone_wall_seg", bm, [m_stone], 0.42)


def build_watchtower():
    reset_scene()
    m_stone = make_mat("TowerStone", "stone_brick.png", (0.58, 0.56, 0.54, 1.0))
    m_wood = make_mat("TowerWood", "wood_planks.png", (0.42, 0.28, 0.16, 1.0))
    m_roof = make_mat("TowerRoof", "", (0.24, 0.28, 0.36, 1.0), roughness=0.90)
    bm = bmesh.new()
    # Base battered plinth + main stone shaft (7.6m tall)
    add_box(bm, (0.0, 0.0, 1.0), (4.6, 4.6, 2.0), 0)
    add_box(bm, (0.0, 0.0, 4.4), (4.0, 4.0, 5.2), 0)
    # Timber hoardings / overhang gallery at top
    add_box(bm, (0.0, 0.0, 7.25), (4.9, 4.9, 0.55), 1)
    # 4 corner timber posts + battlement parapet
    for sx in [-2.15, 2.15]:
        for sy in [-2.15, 2.15]:
            add_box(bm, (sx, sy, 8.2), (0.38, 0.38, 1.8), 1)
    add_box(bm, (0.0, -2.25, 7.85), (4.8, 0.26, 0.95), 1)
    add_box(bm, (0.0, 2.25, 7.85), (4.8, 0.26, 0.95), 1)
    add_box(bm, (-2.25, 0.0, 7.85), (0.26, 4.8, 0.95), 1)
    add_box(bm, (2.25, 0.0, 7.85), (0.26, 4.8, 0.95), 1)
    # Stepped pyramidal slate roof cap
    add_box(bm, (0.0, 0.0, 9.25), (5.3, 5.3, 0.55), 2)
    add_box(bm, (0.0, 0.0, 9.85), (3.8, 3.8, 0.65), 2)
    add_box(bm, (0.0, 0.0, 10.45), (2.2, 2.2, 0.60), 2)
    add_box(bm, (0.0, 0.0, 10.95), (0.9, 0.9, 0.50), 2)
    finalize_and_export("watchtower", bm, [m_stone, m_wood, m_roof], 0.34)


def build_wooden_catwalk():
    reset_scene()
    m_wood = make_mat("CatwalkWood", "wood_planks.png", (0.46, 0.32, 0.20, 1.0))
    m_iron = make_mat("CatwalkIron", "", (0.22, 0.22, 0.25, 1.0), roughness=0.70, metallic=0.5)
    bm = bmesh.new()
    # 8m long x 2.8m wide elevated timber skybridge deck (at local Z = 0.0 so easy to place on Y=+1.4m!)
    add_box(bm, (0.0, 0.0, -0.14), (8.0, 2.8, 0.28), 0)
    # Heavy under-beams & stilts going down 1.5m
    add_box(bm, (0.0, -1.1, -0.40), (7.8, 0.26, 0.30), 0)
    add_box(bm, (0.0, 1.1, -0.40), (7.8, 0.26, 0.30), 0)
    for x in [-3.4, 0.0, 3.4]:
        for y in [-1.15, 1.15]:
            add_box(bm, (x, y, -0.95), (0.28, 0.28, 1.70), 0)
    # North & South timber railings
    add_box(bm, (0.0, -1.28, 0.72), (8.0, 0.14, 0.14), 0)
    add_box(bm, (0.0, 1.28, 0.72), (8.0, 0.14, 0.14), 0)
    for x in [-3.7, -1.85, 0.0, 1.85, 3.7]:
        add_box(bm, (x, -1.28, 0.38), (0.16, 0.16, 0.80), 0)
        add_box(bm, (x, 1.28, 0.38), (0.16, 0.16, 0.80), 0)
        add_box(bm, (x, -1.28, 0.78), (0.20, 0.20, 0.10), 1)
        add_box(bm, (x, 1.28, 0.78), (0.20, 0.20, 0.10), 1)
    finalize_and_export("wooden_catwalk", bm, [m_wood, m_iron], 0.45)


def build_drawbridge_winch():
    reset_scene()
    m_wood = make_mat("WinchWood", "wood_planks.png", (0.44, 0.30, 0.18, 1.0))
    m_iron = make_mat("WinchIron", "", (0.24, 0.26, 0.30, 1.0), roughness=0.55, metallic=0.72)
    m_stone = make_mat("WinchStone", "stone_brick.png", (0.58, 0.56, 0.54, 1.0))
    bm = bmesh.new()
    # Stone mounting base
    add_box(bm, (0.0, 0.0, 0.25), (1.7, 1.3, 0.50), 2)
    # Two upright timber A-frame stanchions
    add_box(bm, (-0.58, 0.0, 0.95), (0.24, 0.32, 1.30), 0)
    add_box(bm, (0.58, 0.0, 0.95), (0.24, 0.32, 1.30), 0)
    # Horizontal iron axle + chain drum + crank wheel
    add_box(bm, (0.0, 0.0, 1.28), (1.55, 0.28, 0.28), 1)
    add_box(bm, (0.0, 0.0, 1.28), (0.85, 0.46, 0.46), 0)
    # Crank handle on right side
    add_box(bm, (0.86, 0.0, 1.56), (0.12, 0.14, 0.62), 1)
    add_box(bm, (1.05, 0.0, 1.82), (0.36, 0.14, 0.14), 0)
    finalize_and_export("drawbridge_winch", bm, [m_wood, m_iron, m_stone], 0.50)


def build_loot_chest():
    reset_scene()
    m_wood = make_mat("ChestWood", "wood_planks.png", (0.48, 0.28, 0.14, 1.0))
    m_brass = make_mat("ChestBrass", "", (0.78, 0.62, 0.24, 1.0), roughness=0.42, metallic=0.80)
    bm = bmesh.new()
    # Chunky classic JRPG iron/brass-banded supply chest (1.25m wide)
    add_box(bm, (0.0, 0.0, 0.34), (1.25, 0.78, 0.68), 0)
    # Arched lid
    add_box(bm, (0.0, 0.0, 0.76), (1.30, 0.82, 0.20), 0)
    add_box(bm, (0.0, 0.0, 0.90), (1.24, 0.64, 0.14), 0)
    # Two brass reinforcing straps & central lock plate
    add_box(bm, (-0.42, 0.0, 0.56), (0.12, 0.86, 0.86), 1)
    add_box(bm, (0.42, 0.0, 0.56), (0.12, 0.86, 0.86), 1)
    add_box(bm, (0.0, -0.43, 0.62), (0.24, 0.08, 0.28), 1)
    finalize_and_export("loot_chest", bm, [m_wood, m_brass], 0.55)


if __name__ == "__main__":
    build_stone_archway()
    build_stone_wall_seg()
    build_watchtower()
    build_wooden_catwalk()
    build_drawbridge_winch()
    build_loot_chest()
    print("LEVEL_DESIGN_KIT_DONE")
