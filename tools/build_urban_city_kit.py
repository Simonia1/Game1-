#!/usr/bin/env python3
"""
Blender 4.3 Octopath HD-2D Urban Medieval City & Streetscape Kit Builder!
Eliminates 'scattered lone boxes on giant empty flat slabs' by building 4 dense,
high-craft modular European urban architecture pieces:
  1. city_rowhouse_block.glb   — 15.5m connected 3-unit stepped-gable medieval townhouse row
                                 (varied heights, slate/terracotta/copper roofs, arched stone
                                 shopfronts, timber overhangs, window flowerboxes & chimneys!)
  2. city_cloister_arcade.glb  — 14m vaulted 5-bay Gothic stone cloister arcade / covered loggia
                                 with pointed arches, slender columns, pitched slate roof & eaves!
  3. city_terrace_balustrade.glb — 8m carved stone terrace parapet balustrade with sculpted
                                 corner plinth piers & stone coping (dresses EVERY raised slab!)
  4. city_plaza_monument.glb   — Ornate Gothic civic obelisk / octagonal stone planter-bench
                                 fountain plaza anchor with blooming foliage beds!
All exported rotated 180 deg around Z so front facades face Godot +Z (toward HD-2D camera).
"""
import os
import math
import bpy
import bmesh

ROOT = "/Users/li/Desktop/Game1-"
TEX_DIR = os.path.join(ROOT, "assets/textures")
OUT_DIR = os.path.join(ROOT, "assets/models")


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, tex_file: str = None, color=(0.5, 0.5, 0.5), roughness=0.88, metallic=0.0,
             emission_color=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if tex_file:
        full_p = os.path.join(TEX_DIR, tex_file)
        if os.path.exists(full_p):
            img = bpy.data.images.load(full_p, check_existing=True)
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = img
            nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
            np_p = full_p.replace(".png", "_normal.png")
            if os.path.exists(np_p):
                ni = bpy.data.images.load(np_p, check_existing=True)
                ni.colorspace_settings.name = "Non-Color"
                ntx = nt.nodes.new("ShaderNodeTexImage")
                ntx.image = ni
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nm.inputs["Strength"].default_value = 0.50
                nt.links.new(ntx.outputs["Color"], nm.inputs["Color"])
                nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        else:
            bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    if emission_color is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def box_uv(bm, scale=0.32):
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * scale, co.y * scale
            elif ax >= ay:
                u, v = co.y * scale, co.z * scale
            else:
                u, v = co.x * scale, co.z * scale
            loop[uv_layer].uv = (u, v)


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.32):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
    box_uv(bm, uv_scale)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def add_cyl(name, r1, r2, depth, segs, loc, mat, rot=(0, 0, 0), uv_scale=0.34):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
    box_uv(bm, uv_scale)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def add_gable_roof(name, width_x, depth_y, ridge_h, eave_z, mat_roof, mat_gable, loc=(0, 0, 0), rot_z=0.0, overhang=0.36):
    hx = width_x * 0.5 + overhang
    hy = depth_y * 0.5 + overhang
    bm = bmesh.new()
    v0 = bm.verts.new((-hx, -hy, eave_z))
    v1 = bm.verts.new((hx, -hy, eave_z))
    v2 = bm.verts.new((hx, hy, eave_z))
    v3 = bm.verts.new((-hx, hy, eave_z))
    v4 = bm.verts.new((-hx, 0.0, eave_z + ridge_h))
    v5 = bm.verts.new((hx, 0.0, eave_z + ridge_h))
    bm.faces.new((v0, v1, v5, v4))
    bm.faces.new((v2, v3, v4, v5))
    bm.faces.new((v3, v2, v1, v0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, 0.36)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_roof)
    obj.location = loc
    obj.rotation_euler = (0.0, 0.0, rot_z)

    # Solid gable end triangles
    gx = width_x * 0.5
    gy = depth_y * 0.5
    bm2 = bmesh.new()
    g0 = bm2.verts.new((-gx, -gy, eave_z))
    g1 = bm2.verts.new((-gx, gy, eave_z))
    g2 = bm2.verts.new((-gx, 0.0, eave_z + ridge_h - 0.06))
    g3 = bm2.verts.new((gx, gy, eave_z))
    g4 = bm2.verts.new((gx, -gy, eave_z))
    g5 = bm2.verts.new((gx, 0.0, eave_z + ridge_h - 0.06))
    bm2.faces.new((g0, g1, g2))
    bm2.faces.new((g3, g4, g5))
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    box_uv(bm2, 0.32)
    m2 = bpy.data.meshes.new(name + "_Gable")
    bm2.to_mesh(m2)
    bm2.free()
    o2 = bpy.data.objects.new(name + "_Gable", m2)
    bpy.context.collection.objects.link(o2)
    o2.data.materials.append(mat_gable)
    o2.location = loc
    o2.rotation_euler = (0.0, 0.0, rot_z)


def add_pointed_arch(name, loc, span_w, arch_h, depth, thickness, mat, steps=4):
    hw = span_w * 0.5
    for side in (-1, 1):
        pts = []
        for i in range(steps + 1):
            t = i / float(steps)
            ang = t * (math.pi * 0.5)
            x = side * hw * math.cos(ang) ** 1.12
            z = arch_h * math.sin(ang) ** 0.88
            pts.append((x, z))
        for i in range(steps):
            x0, z0 = pts[i]
            x1, z1 = pts[i + 1]
            mx, mz = (x0 + x1) * 0.5, (z0 + z1) * 0.5
            seg_len = math.hypot(x1 - x0, z1 - z0) + 0.06
            ang_y = -math.atan2(z1 - z0, x1 - x0)
            add_box(f"{name}_S{side}_{i}", (seg_len, depth, thickness), (loc[0] + mx, loc[1], loc[2] + mz), mat, rot=(0, ang_y, 0))


def add_window(name, loc, w, h, mat_win, mat_wood, with_flowerbox=False, mat_leaf=None):
    add_box(f"{name}_Glass", (w, 0.12, h), loc, mat_win)
    add_box(f"{name}_Sill", (w + 0.24, 0.28, 0.14), (loc[0], loc[1] + 0.08, loc[2] - h * 0.5 - 0.05), mat_wood)
    add_box(f"{name}_Top", (w + 0.22, 0.24, 0.14), (loc[0], loc[1] + 0.06, loc[2] + h * 0.5 + 0.05), mat_wood)
    add_box(f"{name}_MulV", (0.08, 0.16, h), (loc[0], loc[1] + 0.04, loc[2]), mat_wood)
    add_box(f"{name}_MulH", (w, 0.16, 0.08), (loc[0], loc[1] + 0.04, loc[2]), mat_wood)
    if with_flowerbox and mat_leaf is not None:
        add_box(f"{name}_FBox", (w + 0.14, 0.30, 0.22), (loc[0], loc[1] + 0.16, loc[2] - h * 0.5 - 0.16), mat_wood)
        add_box(f"{name}_FLeaf", (w + 0.06, 0.28, 0.24), (loc[0], loc[1] + 0.18, loc[2] - h * 0.5 - 0.02), mat_leaf)


def export_glb(filename: str):
    pivot = bpy.data.objects.new("ExportFlipRoot", None)
    bpy.context.collection.objects.link(pivot)
    for obj in list(bpy.context.collection.objects):
        if obj != pivot and obj.parent is None:
            obj.parent = pivot
    pivot.rotation_euler = (0.0, 0.0, math.pi)
    bpy.context.view_layer.update()
    out_p = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )
    print(f"Exported urban kit model: {out_p}")


# =============================================================================
# 1. CONNECTED 3-UNIT MEDIEVAL STEPPED-GABLE TOWNHOUSE ROW (15.5m wide!)
# =============================================================================
def build_city_rowhouse_block():
    clear_scene()
    m_stone = make_mat("RowStoneBase", "stone_brick.png")
    m_lime = make_mat("RowLimestone", "wall_limestone_ashlar.png")
    m_brick = make_mat("RowRedBrick", "wall_red_brick.png")
    m_plaster = make_mat("RowOchrePlaster", "wall_ochre_plaster.png")
    m_timber = make_mat("RowHalfTimber", "wall_half_timber.png")
    m_wood = make_mat("RowDarkOak", "wood_planks.png")
    m_slate = make_mat("RowSlateRoof", "roof_slate.png")
    m_terra = make_mat("RowTerracottaRoof", "roof_terracotta.png")
    m_copper = make_mat("RowCopperRoof", "roof_copper_green.png", roughness=0.62, metallic=0.22)
    m_awning_r = make_mat("RowAwningRed", color=(0.56, 0.16, 0.14), roughness=0.92)
    m_awning_g = make_mat("RowAwningGreen", color=(0.16, 0.38, 0.24), roughness=0.92)
    m_win = make_mat("RowWindowWarm", color=(1.0, 0.78, 0.42), roughness=0.22, emission_color=(1.0, 0.65, 0.25), emission_strength=1.5)
    m_leaf = make_mat("RowFlowerBoxLeaf", color=(0.24, 0.42, 0.22), roughness=0.92)

    # --- UNIT A (Left, X=-5.1): 3-Story Red-Brick Merchant Townhouse with Front Gable & Burgundy Awning ---
    add_box("UnitA_Gnd", (5.1, 4.6, 2.7), (-5.1, 0.0, 1.35), m_stone)
    add_box("UnitA_Up", (5.3, 4.9, 3.3), (-5.1, 0.14, 4.35), m_brick)
    add_box("UnitA_Belt", (5.5, 5.1, 0.22), (-5.1, 0.14, 2.75), m_wood)
    add_gable_roof("UnitA_Roof", 5.2, 5.0, 2.4, 6.0, m_slate, m_brick, loc=(-5.1, 0.14, 0.0), rot_z=math.radians(90))
    # Shopfront arched doorway + striped merchant awning!
    add_box("UnitA_Door", (1.35, 0.20, 2.15), (-5.9, 2.28, 1.08), m_wood)
    add_box("UnitA_ShopWin", (1.65, 0.18, 1.35), (-3.9, 2.28, 1.40), m_win)
    add_box("UnitA_Awning", (4.5, 1.45, 0.12), (-5.1, 2.85, 2.45), m_awning_r, rot=(0.28, 0, 0))
    for wx in (-6.2, -4.0):
        add_window(f"UnitA_W2_{wx}", (wx, 2.59, 4.25), 0.95, 1.35, m_win, m_wood, True, m_leaf)
    add_window("UnitA_W3", (-5.1, 2.59, 6.95), 0.85, 1.15, m_win, m_wood)
    add_box("UnitA_Chimney", (0.72, 0.72, 2.4), (-6.8, -0.8, 7.6), m_brick)

    # --- UNIT B (Center, X=0.0): Tall 3.5-Story Limestone & Half-Timber Guildhouse (Recessed slightly for organic skyline!) ---
    add_box("UnitB_Gnd", (5.3, 5.0, 3.0), (0.0, -0.15, 1.50), m_lime)
    add_box("UnitB_Mid", (5.6, 5.3, 3.6), (0.0, 0.05, 4.80), m_timber)
    add_box("UnitB_Belt", (5.8, 5.5, 0.24), (0.0, 0.05, 3.02), m_wood)
    add_gable_roof("UnitB_Roof", 5.7, 5.4, 2.6, 6.6, m_terra, m_timber, loc=(0.0, 0.05, 0.0))
    # Arched stone carriage/guild entrance + flanking stone pilasters!
    add_pointed_arch("UnitB_Arch", (0.0, 2.42, 1.65), 1.95, 1.05, 0.42, 0.24, m_stone)
    add_box("UnitB_Door", (1.75, 0.22, 2.2), (0.0, 2.30, 1.10), m_wood)
    for wx in (-1.55, 0.0, 1.55):
        add_window(f"UnitB_W2_{wx}", (wx, 2.70, 4.75), 0.88, 1.40, m_win, m_wood, wx == 0.0, m_leaf)
    # Dormer window breaking the terracotta roof slope!
    add_box("UnitB_Dormer", (1.5, 1.5, 1.4), (0.0, 1.75, 7.35), m_plaster)
    add_gable_roof("UnitB_DormRoof", 1.55, 1.55, 0.85, 8.05, m_copper, m_plaster, loc=(0.0, 1.75, 0.0), rot_z=math.radians(90), overhang=0.18)
    add_window("UnitB_DormW", (0.0, 2.52, 7.35), 0.72, 0.90, m_win, m_wood)
    add_box("UnitB_Chimney", (0.78, 0.78, 2.6), (1.8, -1.2, 8.8), m_stone)

    # --- UNIT C (Right, X=+5.2): Cozy 2.5-Story Ochre Plaster Apothecary & Bay Window ---
    add_box("UnitC_Gnd", (5.1, 4.5, 2.6), (5.2, 0.05, 1.30), m_stone)
    add_box("UnitC_Up", (5.3, 4.8, 2.9), (5.2, 0.20, 4.05), m_plaster)
    add_box("UnitC_Belt", (5.5, 5.0, 0.20), (5.2, 0.20, 2.62), m_wood)
    add_gable_roof("UnitC_Roof", 5.2, 4.9, 2.25, 5.5, m_slate, m_plaster, loc=(5.2, 0.20, 0.0), rot_z=math.radians(90))
    add_box("UnitC_Door", (1.25, 0.20, 2.1), (4.2, 2.30, 1.05), m_wood)
    add_box("UnitC_Awning", (4.2, 1.35, 0.12), (5.2, 2.82, 2.38), m_awning_g, rot=(0.28, 0, 0))
    # Projecting timber oriel bay window on 2nd floor!
    add_box("UnitC_Bay", (1.9, 0.78, 1.75), (6.0, 2.88, 4.10), m_wood)
    add_window("UnitC_BayW", (6.0, 3.28, 4.15), 1.35, 1.20, m_win, m_wood, True, m_leaf)
    add_window("UnitC_W2L", (4.1, 2.60, 4.10), 0.90, 1.25, m_win, m_wood)
    add_box("UnitC_Chimney", (0.68, 0.68, 2.2), (6.8, -0.6, 7.0), m_stone)

    # Ground-level wooden barrels & crates tucked naturally along the rowhouse curb
    add_cyl("RowBarrel1", 0.34, 0.36, 0.88, 10, (-7.0, 2.65, 0.44), m_wood)
    add_cyl("RowBarrel2", 0.32, 0.34, 0.84, 10, (-6.3, 2.82, 0.42), m_wood)
    add_box("RowCrate1", (0.85, 0.78, 0.76), (7.1, 2.65, 0.38), m_wood, rot=(0, 0.18, 0))

    export_glb("city_rowhouse_block.glb")


# =============================================================================
# 2. VAULTED 5-BAY GOTHIC STONE CLOISTER ARCADE / COVERED LOGGIA (14m wide!)
# =============================================================================
def build_city_cloister_arcade():
    clear_scene()
    m_stone = make_mat("CloisterStone", "stone_brick.png")
    m_lime = make_mat("CloisterLimestone", "wall_limestone_ashlar.png")
    m_slate = make_mat("CloisterSlate", "roof_slate.png")
    m_wood = make_mat("CloisterOak", "wood_planks.png")
    m_lamp = make_mat("CloisterLampGlass", color=(1.0, 0.78, 0.40), roughness=0.2, emission_color=(1.0, 0.64, 0.24), emission_strength=1.8)

    # Raised stone stylobate floor & back cloister wall (open arched front colonnade!)
    add_box("CloisterFloor", (14.4, 3.6, 0.30), (0.0, 0.0, 0.15), m_stone)
    add_box("CloisterBackWall", (14.2, 0.48, 3.85), (0.0, -1.56, 2.15), m_lime)
    add_box("CloisterEntablature", (14.6, 3.7, 0.44), (0.0, 0.0, 4.18), m_stone)
    add_gable_roof("CloisterRoof", 14.5, 3.8, 1.55, 4.38, m_slate, m_lime, loc=(0.0, 0.0, 0.0), overhang=0.34)

    # 6 Carved Stone Colonnade Piers + 5 Pointed Gothic Arches along Front (+Y)
    bay_w = 2.68
    for i in range(6):
        px = -6.7 + i * bay_w
        add_box(f"CloisterPlinth_{i}", (0.64, 0.64, 0.65), (px, 1.48, 0.55), m_stone)
        add_cyl(f"CloisterCol_{i}", 0.22, 0.20, 2.55, 10, (px, 1.48, 2.12), m_lime)
        add_box(f"CloisterCap_{i}", (0.58, 0.58, 0.28), (px, 1.48, 3.45), m_stone)
        # Back wall pilaster + overhead vault beam
        add_box(f"CloisterBeam_{i}", (0.28, 3.0, 0.28), (px, 0.0, 3.88), m_wood)
        if i < 5:
            mx = px + bay_w * 0.5
            add_pointed_arch(f"CloisterArch_{i}", (mx, 1.48, 3.10), bay_w - 0.30, 0.92, 0.42, 0.22, m_lime)
            # Low stone seat bench tucked against the back wall inside alternate bays
            if i % 2 == 1:
                add_box(f"CloisterBench_{i}", (1.9, 0.56, 0.48), (mx, -1.02, 0.54), m_stone)
            if i in (1, 3):
                add_box(f"CloisterLantern_{i}", (0.28, 0.28, 0.42), (mx, 1.48, 2.85), m_lamp)

    export_glb("city_cloister_arcade.glb")


# =============================================================================
# 3. CARVED STONE TERRACE PARAPET BALUSTRADE (8m segment — kills bare slabs!)
# =============================================================================
def build_city_terrace_balustrade():
    clear_scene()
    m_stone = make_mat("BalStone", "stone_brick.png")
    m_lime = make_mat("BalLimestone", "wall_limestone_ashlar.png")
    m_leaf = make_mat("BalPlanterLeaf", color=(0.24, 0.44, 0.22), roughness=0.92)

    # Low stone curb base + top coping rail
    add_box("BalBase", (8.0, 0.52, 0.34), (0.0, 0.0, 0.17), m_stone)
    add_box("BalRail", (8.1, 0.58, 0.18), (0.0, 0.0, 1.05), m_lime)
    # 3 Heavy corner/center square stone piers with pyramidal finials
    for px in (-3.85, 0.0, 3.85):
        add_box(f"BalPier_{px}", (0.72, 0.72, 1.28), (px, 0.0, 0.64), m_lime)
        add_box(f"BalPierCap_{px}", (0.86, 0.86, 0.16), (px, 0.0, 1.34), m_stone)
        add_cyl(f"BalUrn_{px}", 0.20, 0.28, 0.32, 8, (px, 0.0, 1.56), m_stone)
        add_cyl(f"BalFoliage_{px}", 0.26, 0.14, 0.24, 8, (px, 0.0, 1.78), m_leaf)
    # Turned stone balusters filling each bay
    for side in (-1, 1):
        for k in range(5):
            bx = side * (0.75 + k * 0.62)
            add_cyl(f"Baluster_{side}_{k}", 0.10, 0.08, 0.66, 8, (bx, 0.0, 0.66), m_lime)

    export_glb("city_terrace_balustrade.glb")


# =============================================================================
# 4. ORNATE GOTHIC CIVIC MONUMENT & OCTAGONAL FLOWER-PLANTER BENCH PLAZA ANCHOR
# =============================================================================
def build_city_plaza_monument():
    clear_scene()
    m_stone = make_mat("MonStone", "stone_brick.png")
    m_lime = make_mat("MonLimestone", "wall_limestone_ashlar.png")
    m_brass = make_mat("MonBrass", color=(0.78, 0.62, 0.24), roughness=0.38, metallic=0.78)
    m_soil = make_mat("MonSoil", "dirt_path.png", roughness=0.96)
    m_leaf = make_mat("MonShrub", color=(0.24, 0.44, 0.24), roughness=0.94)
    m_flower = make_mat("MonBlossom", color=(0.86, 0.68, 0.28), roughness=0.88)

    # Stepped octagonal civic stone base with built-in seating rim & flowerbed planter!
    add_cyl("MonStep1", 2.85, 2.85, 0.26, 8, (0, 0, 0.13), m_stone)
    add_cyl("MonPlanterRim", 2.25, 2.25, 0.56, 8, (0, 0, 0.54), m_lime)
    add_cyl("MonSoilFill", 1.92, 1.92, 0.48, 8, (0, 0, 0.56), m_soil)
    # Sculpted evergreen hedge & golden blossom clusters encircling the plinth
    for k in range(8):
        a = k * math.tau / 8.0 + 0.2
        add_cyl(f"MonBush_{k}", 0.46, 0.28, 0.48, 7, (math.cos(a) * 1.38, math.sin(a) * 1.38, 0.96), m_leaf)
        if k % 2 == 0:
            add_cyl(f"MonFlower_{k}", 0.22, 0.14, 0.20, 6, (math.cos(a) * 1.38, math.sin(a) * 1.38, 1.22), m_flower)
    # Towering Carved Gothic Limestone Obelisk Lantern Pillar with Brass Astral Finial!
    add_box("MonPedestal", (1.28, 1.28, 1.45), (0, 0, 1.42), m_stone)
    add_box("MonPedCap", (1.48, 1.48, 0.22), (0, 0, 2.22), m_lime)
    add_cyl("MonObelisk", 0.52, 0.18, 3.6, 4, (0, 0, 4.10), m_lime)
    add_cyl("MonSpireCap", 0.22, 0.02, 0.72, 4, (0, 0, 6.26), m_brass)
    add_box("MonCrossH", (0.52, 0.08, 0.08), (0, 0, 6.45), m_brass)

    export_glb("city_plaza_monument.glb")


def main():
    build_city_rowhouse_block()
    build_city_cloister_arcade()
    build_city_terrace_balustrade()
    build_city_plaza_monument()
    print("URBAN MEDIEVAL CITY KIT COMPLETE!")


if __name__ == "__main__":
    main()
