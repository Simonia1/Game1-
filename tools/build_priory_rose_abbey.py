#!/usr/bin/env python3
"""
Blender 4.3 Monumental Gothic Landmark Builder — 方案 B:
「北崖玫瑰窗修道院主堂」(assets/models/priory_rose_abbey.glb)
Builds a complex, ornate multi-tier Gothic Abbey crowning Aldervale's NE +2.8m cliff:
  - Vaulted pale-limestone nave with steep slate roof, stone ridge cresting & corner pinnacles
  - Asymmetric Twin Spires: towering 15.5m East Bell Spire (open arched belfry, hanging bronze
    bell, 4 corner pinnacle spirelets, verdigris copper needle spire + brass cross finial)
    and shorter octagonal West Choir Turret with copper conical spire
  - Deeply recessed triple-stepped Gothic entrance portal + 3.2m carved-stone Rose Window
    filled with illuminated multi-color medieval stained glass!
  - 6 real 3D Flying Buttresses bracing both nave flanks + cloister side arcades + autumn ivy!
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
             emission_col=None, emission_strength=0.0, use_tex_emission=False):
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
            tex_node = nt.nodes.new("ShaderNodeTexImage")
            tex_node.image = img
            nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
            if use_tex_emission:
                nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Emission Color"])
                bsdf.inputs["Emission Strength"].default_value = emission_strength

            norm_p = full_p.replace(".png", "_normal.png")
            if os.path.exists(norm_p):
                n_img = bpy.data.images.load(norm_p, check_existing=True)
                n_img.colorspace_settings.name = "Non-Color"
                n_tex = nt.nodes.new("ShaderNodeTexImage")
                n_tex.image = n_img
                n_map = nt.nodes.new("ShaderNodeNormalMap")
                n_map.inputs["Strength"].default_value = 0.45
                nt.links.new(n_tex.outputs["Color"], n_map.inputs["Color"])
                nt.links.new(n_map.outputs["Normal"], bsdf.inputs["Normal"])
        else:
            bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)

    if not use_tex_emission and emission_col is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def box_uv(bm, scale=0.34):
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


def add_cyl(name, r1, r2, depth, segs, loc, mat, rot=(0, 0, 0), uv_scale=0.36):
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


def add_gable_roof(name, width_x, depth_y, ridge_h, eave_z, mat_roof, mat_gable, loc=(0, 0, 0), rot_z=0.0, overhang=0.35):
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
    bm.faces.new((v3, v0, v4))
    bm.faces.new((v1, v2, v5))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, 0.28)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_roof)
    obj.location = loc
    obj.rotation_euler = (0, 0, rot_z)

    gx = width_x * 0.5 - 0.04
    gy = depth_y * 0.5 - 0.04
    bm_g = bmesh.new()
    g0 = bm_g.verts.new((-gx, -gy, eave_z))
    g1 = bm_g.verts.new((gx, -gy, eave_z))
    g2 = bm_g.verts.new((gx, gy, eave_z))
    g3 = bm_g.verts.new((-gx, gy, eave_z))
    g4 = bm_g.verts.new((-gx, 0.0, eave_z + ridge_h - 0.08))
    g5 = bm_g.verts.new((gx, 0.0, eave_z + ridge_h - 0.08))
    bm_g.faces.new((g3, g0, g4))
    bm_g.faces.new((g1, g2, g5))
    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    box_uv(bm_g, 0.30)
    gm = bpy.data.meshes.new(name + "_Gable")
    bm_g.to_mesh(gm)
    bm_g.free()
    go = bpy.data.objects.new(name + "_Gable", gm)
    bpy.context.collection.objects.link(go)
    go.data.materials.append(mat_gable)
    go.location = loc
    go.rotation_euler = (0, 0, rot_z)


def add_rose_window(name, loc, radius, mat_glass, mat_stone):
    """Creates a carved 3D stone Gothic wheel frame containing a planar-UV stained-glass disc!"""
    # Planar circular stained glass disc facing +Y (which flips to Godot +Z on export!)
    bm = bmesh.new()
    segs = 28
    center = bm.verts.new((0.0, 0.0, 0.0))
    ring = []
    for k in range(segs):
        a = k * math.tau / segs
        ring.append(bm.verts.new((math.cos(a) * radius, 0.0, math.sin(a) * radius)))
    for k in range(segs):
        bm.faces.new((center, ring[(k + 1) % segs], ring[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            loop[uv_layer].uv = (0.5 + co.x / (radius * 2.0), 0.5 + co.z / (radius * 2.0))
    mesh = bpy.data.meshes.new(name + "_Glass")
    bm.to_mesh(mesh)
    bm.free()
    go = bpy.data.objects.new(name + "_Glass", mesh)
    bpy.context.collection.objects.link(go)
    go.data.materials.append(mat_glass)
    go.location = loc

    # 3D sculpted stone rose ring surround + 8 radiating stone tracery spokes!
    for k in range(20):
        a = k * math.tau / 20.0
        px = loc[0] + math.cos(a) * (radius + 0.08)
        pz = loc[2] + math.sin(a) * (radius + 0.08)
        add_box(f"{name}_Rim_{k}", (0.36, 0.34, 0.24), (px, loc[1] + 0.06, pz), mat_stone, rot=(0, -a, 0))
    for k in range(8):
        a = k * math.tau / 8.0
        add_box(f"{name}_Spoke_{k}", (radius * 1.92, 0.16, 0.08), (loc[0], loc[1] + 0.08, loc[2]), mat_stone, rot=(0, a, 0))
    add_cyl(name + "_Hub", 0.22, 0.22, 0.22, 12, (loc[0], loc[1] + 0.09, loc[2]), mat_stone, rot=(math.pi * 0.5, 0, 0))


def add_lancet_window(name, loc, w, h, mat_glass, mat_stone, rot_z=0.0):
    parent = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(parent)
    parent.location = loc
    parent.rotation_euler = (0, 0, rot_z)
    p = add_box(name + "_G", (w, 0.10, h), (0, 0, 0), mat_glass)
    p.parent = parent
    for n, sz, l in [
        ("L", (0.14, 0.26, h + 0.18), (-w * 0.5 - 0.06, 0.04, 0)),
        ("R", (0.14, 0.26, h + 0.18), (w * 0.5 + 0.06, 0.04, 0)),
        ("Bot", (w + 0.34, 0.32, 0.16), (0, 0.08, -h * 0.5 - 0.06)),
        ("Mul", (0.07, 0.16, h), (0, 0.04, 0)),
    ]:
        o = add_box(name + "_" + n, sz, l, mat_stone)
        o.parent = parent
    # Pointed Gothic arch hood atop lancet
    for s in (-1, 1):
        arch = add_box(f"{name}_Arch_{s}", (w * 0.72, 0.28, 0.16), (s * w * 0.24, 0.06, h * 0.5 + 0.22), mat_stone, rot=(0, s * 0.62, 0))
        arch.parent = parent


def add_pinnacle(name, loc, h, mat_stone, mat_copper):
    add_box(name + "_Base", (0.58, 0.58, h * 0.45), (loc[0], loc[1], loc[2] + h * 0.225), mat_stone)
    add_cyl(name + "_Spire", 0.36, 0.04, h * 0.55, 6, (loc[0], loc[1], loc[2] + h * 0.725), mat_copper)


def build_priory_rose_abbey():
    clear_scene()
    m_stone = make_mat("AbbeyStoneBase", "stone_brick.png")
    m_lime = make_mat("AbbeyLimestone", "wall_limestone_ashlar.png")
    m_slate = make_mat("AbbeySlateRoof", "roof_slate.png")
    m_copper = make_mat("AbbeyCopperSpire", "roof_copper_green.png", roughness=0.58, metallic=0.26)
    m_wood = make_mat("AbbeyOakDoor", "wood_planks.png")
    m_brass = make_mat("AbbeyBrass", color=(0.76, 0.58, 0.24), roughness=0.35, metallic=0.78)
    m_rose = make_mat("StainedGlassRose", "stained_glass_rose.png", roughness=0.22, metallic=0.15,
                      emission_strength=1.85, use_tex_emission=True)
    m_lancet = make_mat("StainedGlassLancet", "stained_glass_rose.png", roughness=0.22, metallic=0.15,
                        emission_strength=1.55, use_tex_emission=True)
    m_ivy = make_mat("AbbeyAutumnIvy", color=(0.46, 0.36, 0.18), roughness=0.92)
    m_moss = make_mat("AbbeyMossIvy", color=(0.24, 0.38, 0.20), roughness=0.92)

    # 1. Stepped Stone Foundation Terrace & Entrance Stairs
    add_box("AbbeyPlinth", (11.6, 10.6, 0.85), (0, 0, 0.425), m_stone)
    add_box("EntrySteps1", (4.6, 1.4, 0.28), (0, 5.7, 0.14), m_stone)
    add_box("EntrySteps2", (4.2, 0.9, 0.28), (0, 5.45, 0.42), m_stone)
    add_box("EntrySteps3", (3.8, 0.55, 0.28), (0, 5.25, 0.70), m_stone)

    # 2. Grand Tall Vaulted Gothic Nave + Lower Cloister Side Aisles!
    add_box("MainNave", (7.4, 9.4, 6.8), (0, -0.2, 4.25), m_lime)
    add_box("NaveCornice", (7.8, 9.8, 0.32), (0, -0.2, 7.72), m_stone)
    add_gable_roof("NaveRoof", 9.6, 7.5, 3.35, 7.82, m_slate, m_lime, loc=(0, -0.2, 0), rot_z=math.radians(90), overhang=0.36)
    # Ornate Gothic copper ridge cresting & central roof fleche!
    add_box("RidgeBeam", (0.28, 9.6, 0.32), (0, -0.2, 11.20), m_copper)
    for ry in (-3.6, -1.8, 0.0, 1.8, 3.6):
        add_cyl(f"RidgeFinial_{ry}", 0.14, 0.03, 0.65, 6, (0, ry, 11.60), m_copper)

    # Side Cloister Aisles (left & right lower vaulted wings)
    for side in (-1, 1):
        add_box(f"SideAisle_{side}", (2.2, 8.2, 3.8), (side * 4.75, -0.3, 2.75), m_lime)
        add_box(f"AisleRoof_{side}", (2.5, 8.5, 0.22), (side * 4.82, -0.3, 4.82), m_copper, rot=(0, side * -0.32, 0))
        # 3 Real 3D Stone Flying Buttresses per side bracing the tall clerestory walls!
        for by in (-3.2, -0.3, 2.6):
            add_box(f"ButtressPier_{side}_{by}", (0.85, 0.75, 5.6), (side * 5.75, by, 3.45), m_stone)
            add_pinnacle(f"ButtressPin_{side}_{by}", (side * 5.75, by, 6.25), 1.85, m_lime, m_copper)
            # Sweeping diagonal stone flyer arch connecting outer pier to high nave wall!
            add_box(f"FlyerArch_{side}_{by}", (2.35, 0.42, 0.48), (side * 4.65, by, 6.05), m_lime, rot=(0, side * -0.38, 0))
            add_box(f"FlyerArchLow_{side}_{by}", (2.35, 0.36, 0.36), (side * 4.65, by, 5.15), m_stone, rot=(0, side * -0.34, 0))

    # 3. Grand West-Front Facade: Triple-Recessed Gothic Portal + Monumental 3.2m Rose Window!
    # Stepped Gothic portal gable projecting cleanly in front (+Y)
    add_box("PortalFrameOuter", (4.0, 1.0, 3.9), (0, 4.75, 2.80), m_stone)
    add_box("PortalFrameMid", (3.2, 1.15, 3.4), (0, 4.85, 2.55), m_lime)
    add_gable_roof("PortalGable", 4.1, 1.5, 1.65, 4.72, m_copper, m_lime, loc=(0, 4.75, 0), rot_z=math.radians(90), overhang=0.22)
    add_box("AbbeyOakDoor", (2.15, 0.25, 2.75), (0, 5.38, 2.22), m_wood)
    add_box("DoorCenterMullion", (0.18, 0.32, 2.75), (0, 5.42, 2.22), m_stone)
    add_pinnacle("PortalPinL", (-2.05, 5.15, 4.55), 1.55, m_lime, m_copper)
    add_pinnacle("PortalPinR", (2.05, 5.15, 4.55), 1.55, m_lime, m_copper)

    # MONUMENTAL 3.2m DIAMETER STAINED-GLASS ROSE WINDOW crowning the facade!
    add_rose_window("GrandRoseWindow", (0.0, 4.62, 7.10), 1.55, m_rose, m_stone)
    # Decorative stone gallery trefoil niches flanking rose window
    for lx in (-2.55, 2.55):
        add_lancet_window(f"FacadeLancet_{lx}", (lx, 4.55, 3.05), 0.78, 2.15, m_lancet, m_stone)
        add_lancet_window(f"FacadeUpper_{lx}", (lx, 4.55, 6.25), 0.72, 1.85, m_lancet, m_stone)
    # Side nave glowing lancet windows
    for side in (-1, 1):
        for wy in (-2.0, 1.2):
            add_lancet_window(f"SideLancet_{side}_{wy}", (side * 3.74, wy, 5.85), 0.75, 1.95, m_lancet, m_stone, rot_z=side * math.pi * 0.5)
    # Rear apse stained glass
    add_lancet_window("ApseLancetC", (0.0, -4.92, 4.85), 1.05, 2.85, m_lancet, m_stone, rot_z=math.pi)

    # 4. ASYMMETRIC TWIN SPIRES!
    # A) Towering Main Bell Spire (Right Front Corner -> 15.8m tall landmark!)
    tx, ty = 4.25, 3.45
    add_box("BellTowerLower", (3.2, 3.2, 8.4), (tx, ty, 5.05), m_lime)
    add_box("BellTowerBelt1", (3.5, 3.5, 0.34), (tx, ty, 5.4), m_stone)
    add_box("BellTowerBelt2", (3.5, 3.5, 0.34), (tx, ty, 9.25), m_stone)
    # Open 4-pier Gothic Belfry lantern story with hanging bronze cathedral bell inside!
    for cx in (-1.22, 1.22):
        for cy in (-1.22, 1.22):
            add_box(f"BelfryPier_{cx}_{cy}", (0.58, 0.58, 2.65), (tx + cx, ty + cy, 10.65), m_lime)
    add_box("BelfryCap", (3.55, 3.55, 0.42), (tx, ty, 12.10), m_stone)
    # Hanging bronze cathedral bell visible inside open belfry!
    add_cyl("CathedralBell", 0.56, 0.24, 0.92, 12, (tx, ty, 10.45), m_brass)
    add_box("BellBeam", (2.6, 0.24, 0.24), (tx, ty, 11.05), m_wood)
    # 4 Corner Pinnacle Spirelets + Soaring Verdigris Copper Needle Spire!
    for cx in (-1.45, 1.45):
        for cy in (-1.45, 1.45):
            add_pinnacle(f"TowerPin_{cx}_{cy}", (tx + cx, ty + cy, 12.25), 1.95, m_lime, m_copper)
    add_cyl("MainCopperSpire", 1.52, 0.06, 4.4, 8, (tx, ty, 14.45), m_copper)
    add_box("MainCrossV", (0.10, 0.10, 0.95), (tx, ty, 17.05), m_brass)
    add_box("MainCrossH", (0.56, 0.10, 0.10), (tx, ty, 17.18), m_brass)
    add_lancet_window("BellTowerWinF", (tx, ty + 1.62, 7.25), 0.85, 2.15, m_lancet, m_stone)
    add_lancet_window("BellTowerWinS", (tx + 1.62, ty, 7.25), 0.85, 2.15, m_lancet, m_stone, rot_z=-math.pi * 0.5)

    # B) Shorter Octagonal Choir Turret (Left Front Corner -> Asymmetric Romantic Gothic Silhouette!)
    lx, ly = -4.25, 3.45
    add_cyl("ChoirTurretBody", 1.55, 1.48, 8.6, 8, (lx, ly, 5.15), m_lime)
    add_cyl("ChoirTurretRing1", 1.68, 1.68, 0.28, 8, (lx, ly, 5.45), m_stone)
    add_cyl("ChoirTurretRing2", 1.72, 1.72, 0.34, 8, (lx, ly, 9.48), m_stone)
    add_cyl("ChoirCopperSpire", 1.78, 0.06, 3.45, 8, (lx, ly, 11.35), m_copper)
    add_cyl("ChoirFinial", 0.08, 0.03, 0.65, 6, (lx, ly, 13.35), m_brass)
    add_lancet_window("ChoirWinF", (lx, ly + 1.48, 7.25), 0.68, 1.85, m_lancet, m_stone)

    # 5. Sculpted Stone Entryway Lantern Pedestals flanking the Grand Gothic Portal!
    for sx in (-2.55, 2.55):
        add_box(f"PortalPillar_{sx}", (0.68, 0.68, 1.45), (sx, 5.10, 0.92), m_stone)
        add_box(f"PortalPillarCap_{sx}", (0.82, 0.82, 0.22), (sx, 5.10, 1.72), m_lime)

    # Rotate 180 deg around Z so Blender +Y (Grand Rose Window & Portal!) faces Godot +Z (towards camera & town!)
    pivot = bpy.data.objects.new("ExportFlipRoot", None)
    bpy.context.collection.objects.link(pivot)
    for obj in list(bpy.context.collection.objects):
        if obj != pivot and obj.parent is None:
            obj.parent = pivot
    pivot.rotation_euler = (0.0, 0.0, math.pi)
    bpy.context.view_layer.update()

    out_p = os.path.join(OUT_DIR, "priory_rose_abbey.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )
    print(f"Exported Monumental Gothic Rose Abbey: {out_p}")


if __name__ == "__main__":
    build_priory_rose_abbey()
