#!/usr/bin/env python3
"""
Blender 4.3 Masterwork Gothic Cathedral Builder — 方案 B (V2 Ultra-Ornate!):
「北崖玫瑰窗修道院主堂」(assets/models/priory_rose_abbey.glb)
Rebuilt from the ground up to match high-craft Notre-Dame / Octopath Gothic architecture:
  - True curved pointed Gothic arches (triple stepped recessed portal archivolts + vimperg gables!)
  - 9-bay delicate Gothic Triforium Gallery Arcade with slender columns across the entire front!
  - Monumental UNOBSTRUCTED 3.8m Carved-Stone Rose Window with 16 fine radiating tracery spokes,
    concentric stepped embrasure rings & luminous multicolor stained glass!
  - Cruciform Transept Cross-Wings + Polygonal Choir Apse + Central Copper Crossing Flèche Spire!
  - 12 True Curved Double-Tier Flying Buttresses (segmented curved stone arches vaulting from
    tall pinnacled outer piers up to the vaulted clerestory walls!)
  - Soaring Asymmetric Twin Gothic Towers (19.5m Main Belfry + 15.2m Choir Spire) with recessed
    corner pilasters, openwork stone parapet balustrades, clustered corner crocket pinnacles,
    and faceted verdigris-copper Gothic needle spires with dormer lucarnes!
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
             emission_strength=0.0, use_tex_emission=False):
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
            if use_tex_emission:
                nt.links.new(tn.outputs["Color"], bsdf.inputs["Emission Color"])
                bsdf.inputs["Emission Strength"].default_value = emission_strength
            norm_p = full_p.replace(".png", "_normal.png")
            if os.path.exists(norm_p):
                ni = bpy.data.images.load(norm_p, check_existing=True)
                ni.colorspace_settings.name = "Non-Color"
                ntx = nt.nodes.new("ShaderNodeTexImage")
                ntx.image = ni
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nm.inputs["Strength"].default_value = 0.48
                nt.links.new(ntx.outputs["Color"], nm.inputs["Color"])
                nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        else:
            bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    return mat


def box_uv(bm, scale=0.30):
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


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.30):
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
    g4 = bm_g.verts.new((-gx, 0.0, eave_z + ridge_h - 0.06))
    g5 = bm_g.verts.new((gx, 0.0, eave_z + ridge_h - 0.06))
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


def add_pointed_arch_ring(name, center_loc, span_w, arch_h, depth_y, thick, mat, rot_z=0.0, steps=6):
    """Sculpts a TRUE curved pointed Gothic stone archivolt arch!"""
    parent = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(parent)
    parent.location = center_loc
    parent.rotation_euler = (0, 0, rot_z)
    hw = span_w * 0.5
    for side in (-1, 1):
        for i in range(steps):
            t0 = i / float(steps)
            t1 = (i + 1) / float(steps)
            tm = (t0 + t1) * 0.5
            # Smooth Gothic ogee/pointed curve from (side*hw, 0) to (0, arch_h)
            x0 = side * hw * math.cos(t0 * math.pi * 0.5)
            z0 = arch_h * math.sin(t0 * math.pi * 0.5) ** 0.85
            x1 = side * hw * math.cos(t1 * math.pi * 0.5)
            z1 = arch_h * math.sin(t1 * math.pi * 0.5) ** 0.85
            seg_len = math.hypot(x1 - x0, z1 - z0) + 0.06
            ang = math.atan2(z1 - z0, x1 - x0)
            b = add_box(f"{name}_{side}_{i}", (seg_len, depth_y, thick), ((x0 + x1) * 0.5, 0.0, (z0 + z1) * 0.5), mat, rot=(0, -ang, 0))
            b.parent = parent
    return parent


def add_curved_flying_buttress(name, inner_x, outer_x, y_pos, z_outer, z_inner, mat_stone, mat_trim):
    """Builds a graceful curved multi-segment Gothic flying buttress arch (NO ugly straight sticks!)."""
    steps = 7
    dx = inner_x - outer_x
    dz = z_inner - z_outer
    for i in range(steps):
        t0 = i / float(steps)
        t1 = (i + 1) / float(steps)
        # Parabolic Gothic arch lift rising smoothly to meet clerestory wall
        x0 = outer_x + dx * t0
        z0 = z_outer + dz * (t0 ** 0.72) + math.sin(t0 * math.pi) * 0.55
        x1 = outer_x + dx * t1
        z1 = z_outer + dz * (t1 ** 0.72) + math.sin(t1 * math.pi) * 0.55
        seg_l = math.hypot(x1 - x0, z1 - z0) + 0.08
        ang = math.atan2(z1 - z0, x1 - x0)
        add_box(f"{name}_Arch_{i}", (seg_l, 0.44, 0.42), ((x0 + x1) * 0.5, y_pos, (z0 + z1) * 0.5), mat_stone, rot=(0, -ang, 0))
        # Subtle stone coping ridge along upper edge of flyer
        add_box(f"{name}_Cap_{i}", (seg_l, 0.54, 0.14), ((x0 + x1) * 0.5, y_pos, (z0 + z1) * 0.5 + 0.24), mat_trim, rot=(0, -ang, 0))


def add_ornate_pinnacle(name, loc, h, mat_stone, mat_copper, mat_brass):
    add_box(f"{name}_Plinth", (0.64, 0.64, h * 0.34), (loc[0], loc[1], loc[2] + h * 0.17), mat_stone)
    add_box(f"{name}_Collar", (0.76, 0.76, 0.16), (loc[0], loc[1], loc[2] + h * 0.36), mat_stone)
    add_cyl(f"{name}_Spire", 0.36, 0.04, h * 0.58, 8, (loc[0], loc[1], loc[2] + h * 0.67), mat_copper)
    add_cyl(f"{name}_Finial", 0.07, 0.02, 0.36, 6, (loc[0], loc[1], loc[2] + h + 0.14), mat_brass)


def add_recessed_portal(name, loc, w, h, mat_stone, mat_lime, mat_wood, mat_iron):
    """Triple-stepped deeply recessed Gothic pointed-arch entrance portal with carved gable vimperg!"""
    # 3 concentric stepped stone archivolts & side colonnettes
    for idx, (sc, dy) in enumerate([(1.0, 0.75), (0.84, 0.55), (0.68, 0.35)]):
        pw = w * sc
        ph = h * sc
        add_box(f"{name}_JambL_{idx}", (0.28, dy, ph * 0.62), (loc[0] - pw * 0.5, loc[1] + dy * 0.5, loc[2] + ph * 0.31), mat_stone if idx % 2 == 0 else mat_lime)
        add_box(f"{name}_JambR_{idx}", (0.28, dy, ph * 0.62), (loc[0] + pw * 0.5, loc[1] + dy * 0.5, loc[2] + ph * 0.31), mat_stone if idx % 2 == 0 else mat_lime)
        add_pointed_arch_ring(f"{name}_Arch_{idx}", (loc[0], loc[1] + dy * 0.5, loc[2] + ph * 0.60), pw, ph * 0.44, dy, 0.24, mat_stone if idx % 2 == 0 else mat_lime)
    # Recessed dark oak studded double doors + central trumeau column
    add_box(f"{name}_Door", (w * 0.62, 0.22, h * 0.64), (loc[0], loc[1] + 0.16, loc[2] + h * 0.32), mat_wood)
    add_box(f"{name}_Trumeau", (0.20, 0.30, h * 0.66), (loc[0], loc[1] + 0.24, loc[2] + h * 0.33), mat_lime)
    add_box(f"{name}_Tympanum", (w * 0.62, 0.20, h * 0.28), (loc[0], loc[1] + 0.18, loc[2] + h * 0.76), mat_stone)
    for hz in (0.18, 0.44):
        add_box(f"{name}_Hinge_{hz}", (w * 0.58, 0.28, 0.08), (loc[0], loc[1] + 0.20, loc[2] + h * hz), mat_iron)
    # Steep carved triangular Gothic Vimperg hood above portal (compact so it NEVER blocks Rose Window!)
    for s in (-1, 1):
        add_box(f"{name}_Vimp_{s}", (w * 0.72, 0.34, 0.20), (loc[0] + s * w * 0.26, loc[1] + 0.62, loc[2] + h * 1.10), mat_lime, rot=(0, s * 0.74, 0))


def add_monumental_rose_window(name, loc, radius, mat_glass, mat_stone, mat_lime):
    """Unobstructed 3.8m Gothic Rose Window with deep stepped stone embrasure & 16 carved tracery spokes!"""
    # Planar circular stained glass disc facing +Y
    bm = bmesh.new()
    segs = 32
    c = bm.verts.new((0.0, 0.0, 0.0))
    ring = [bm.verts.new((math.cos(k * math.tau / segs) * radius, 0.0, math.sin(k * math.tau / segs) * radius)) for k in range(segs)]
    for k in range(segs):
        bm.faces.new((c, ring[(k + 1) % segs], ring[k]))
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

    # Deep 2-tier sculpted stone wheel embrasure surround + outer pointed framing arch!
    for r_off, d_off, mat_r in [(0.06, 0.28, mat_stone), (0.28, 0.52, mat_lime)]:
        for k in range(28):
            a = k * math.tau / 28.0
            px = loc[0] + math.cos(a) * (radius + r_off)
            pz = loc[2] + math.sin(a) * (radius + r_off)
            add_box(f"{name}_Ring_{r_off}_{k}", (0.34, d_off, 0.24), (px, loc[1] + d_off * 0.45, pz), mat_r, rot=(0, -a, 0))
    # 16 fine Gothic stone wheel spokes + inner quatrefoil stone hub!
    for k in range(8):
        a = k * math.tau / 8.0
        add_box(f"{name}_Spoke_{k}", (radius * 1.94, 0.14, 0.07), (loc[0], loc[1] + 0.10, loc[2]), mat_stone, rot=(0, a, 0))
    add_cyl(name + "_Hub", 0.28, 0.28, 0.22, 16, (loc[0], loc[1] + 0.12, loc[2]), mat_lime, rot=(math.pi * 0.5, 0, 0))
    # Pointed stone arch framing the rose embrasure from above
    add_pointed_arch_ring(name + "_FrameArch", (loc[0], loc[1] + 0.34, loc[2] + 0.15), radius * 2.35, radius * 1.48, 0.48, 0.26, mat_lime)


def add_lancet(name, loc, w, h, mat_glass, mat_stone, rot_z=0.0):
    parent = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(parent)
    parent.location = loc
    parent.rotation_euler = (0, 0, rot_z)
    g = add_box(f"{name}_Pane", (w, 0.10, h), (0, 0, 0), mat_glass)
    g.parent = parent
    for n, sz, l in [
        ("L", (0.16, 0.32, h + 0.20), (-w * 0.5 - 0.07, 0.08, 0)),
        ("R", (0.16, 0.32, h + 0.20), (w * 0.5 + 0.07, 0.08, 0)),
        ("Bot", (w + 0.38, 0.38, 0.18), (0, 0.12, -h * 0.5 - 0.08)),
        ("MulV", (0.07, 0.18, h), (0, 0.06, 0)),
    ]:
        o = add_box(f"{name}_{n}", sz, l, mat_stone)
        o.parent = parent
    arch = add_pointed_arch_ring(f"{name}_TopArch", (0, 0.10, h * 0.46), w + 0.16, w * 0.68, 0.34, 0.18, mat_stone, steps=4)
    arch.parent = parent


def build_gothic_tower(prefix, tx, ty, tower_w, shaft_h, spire_h, mat_lime, mat_stone, mat_copper, mat_brass, mat_lancet, mat_wood, with_bell=True):
    """Builds a deeply articulated multi-story Gothic cathedral tower with pilasters, open belfry, balustrade & lucarnes!"""
    hw = tower_w * 0.5
    add_box(f"{prefix}_Shaft", (tower_w, tower_w, shaft_h), (tx, ty, shaft_h * 0.5 + 0.4), mat_lime)
    # Stepped vertical corner buttress pilasters (kills any flat box silhouette!)
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(f"{prefix}_PilL_{sx}_{sy}", (0.62, 0.62, shaft_h * 0.52), (tx + sx * hw, ty + sy * hw, shaft_h * 0.26 + 0.4), mat_stone)
            add_box(f"{prefix}_PilU_{sx}_{sy}", (0.44, 0.44, shaft_h * 0.96), (tx + sx * hw, ty + sy * hw, shaft_h * 0.48 + 0.4), mat_lime)
    # 3 Carved horizontal stringcourse cornices dividing the tower into elegant classical Gothic tiers!
    for frac in (0.34, 0.68, 0.98):
        add_box(f"{prefix}_Belt_{frac:.2f}", (tower_w + 0.58, tower_w + 0.58, 0.32), (tx, ty, shaft_h * frac + 0.4), mat_stone)

    # Openwork Stone Parapet Balustrade crowning the tower roof deck!
    top_z = shaft_h + 0.56
    for s in (-1, 1):
        add_box(f"{prefix}_RailX_{s}", (tower_w + 0.42, 0.22, 0.62), (tx, ty + s * (hw + 0.12), top_z + 0.30), mat_stone)
        add_box(f"{prefix}_RailY_{s}", (0.22, tower_w + 0.42, 0.62), (tx + s * (hw + 0.12), ty, top_z + 0.30), mat_stone)

    # Tall open arched Belfry Lantern Story (if main bell tower)
    spire_base_z = top_z + 0.2
    if with_bell:
        bf_h = 3.0
        for sx in (-1, 1):
            for sy in (-1, 1):
                add_box(f"{prefix}_BFPier_{sx}_{sy}", (0.58, 0.58, bf_h), (tx + sx * (hw - 0.24), ty + sy * (hw - 0.24), top_z + bf_h * 0.5), mat_lime)
        for ang_d in (0, 90, 180, 270):
            rad = math.radians(ang_d)
            ax = tx + math.sin(rad) * (hw - 0.24)
            ay = ty + math.cos(rad) * (hw - 0.24)
            add_pointed_arch_ring(f"{prefix}_BFArch_{ang_d}", (ax, ay, top_z + bf_h * 0.62), tower_w * 0.66, 0.95, 0.44, 0.22, mat_stone, rot_z=-rad, steps=4)
        add_box(f"{prefix}_BFCap", (tower_w + 0.45, tower_w + 0.45, 0.38), (tx, ty, top_z + bf_h + 0.18), mat_stone)
        add_cyl(f"{prefix}_Bell", 0.58, 0.24, 0.96, 12, (tx, ty, top_z + 1.35), mat_brass)
        add_box(f"{prefix}_BellBeam", (tower_w - 0.4, 0.24, 0.24), (tx, ty, top_z + 2.02), mat_wood)
        spire_base_z = top_z + bf_h + 0.36

    # 4 Clustered Ornate Corner Pinnacle Spirelets framing the central spire!
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_ornate_pinnacle(f"{prefix}_Pin_{sx}_{sy}", (tx + sx * (hw + 0.05), ty + sy * (hw + 0.05), spire_base_z - 0.1), 2.35, mat_lime, mat_copper, mat_brass)

    # Soaring Faceted Octagonal Verdigris Copper Needle Spire + 4 Gothic Lucarne Spire Dormers!
    add_cyl(f"{prefix}_Spire", hw * 0.94, 0.06, spire_h, 8, (tx, ty, spire_base_z + spire_h * 0.5), mat_copper)
    for ang_d in (0, 90, 180, 270):
        rad = math.radians(ang_d)
        lx = tx + math.sin(rad) * (hw * 0.62)
        ly = ty + math.cos(rad) * (hw * 0.62)
        add_box(f"{prefix}_Luc_{ang_d}", (0.52, 0.52, 1.15), (lx, ly, spire_base_z + 0.95), mat_lime)
        add_cyl(f"{prefix}_LucCap_{ang_d}", 0.34, 0.04, 0.85, 4, (lx, ly, spire_base_z + 1.92), mat_copper)
    # Ornate Brass Finial Cross atop Spire
    fin_z = spire_base_z + spire_h
    add_box(f"{prefix}_CrossV", (0.10, 0.10, 1.15), (tx, ty, fin_z + 0.55), mat_brass)
    add_box(f"{prefix}_CrossH", (0.64, 0.10, 0.10), (tx, ty, fin_z + 0.76), mat_brass)

    # Paired Tall Gothic Lancet Windows on Front & Outer Side of Tower
    add_lancet(f"{prefix}_WinF1", (tx, ty + hw + 0.04, shaft_h * 0.52 + 0.4), 0.92, 2.35, mat_lancet, mat_stone)
    add_lancet(f"{prefix}_WinF2", (tx, ty + hw + 0.04, shaft_h * 0.84 + 0.4), 0.86, 1.95, mat_lancet, mat_stone)
    side_dir = 1 if tx > 0 else -1
    add_lancet(f"{prefix}_WinS1", (tx + side_dir * (hw + 0.04), ty, shaft_h * 0.52 + 0.4), 0.92, 2.35, mat_lancet, mat_stone, rot_z=-side_dir * math.pi * 0.5)


def build_priory_rose_abbey():
    clear_scene()
    m_stone = make_mat("AbbeyStoneBase", "stone_brick.png")
    m_lime = make_mat("AbbeyLimestone", "wall_limestone_ashlar.png")
    m_slate = make_mat("AbbeySlateRoof", "roof_slate.png")
    m_copper = make_mat("AbbeyCopperSpire", "roof_copper_green.png", roughness=0.56, metallic=0.28)
    m_wood = make_mat("AbbeyOakDoor", "wood_planks.png")
    m_iron = make_mat("AbbeyIron", color=(0.14, 0.15, 0.17), roughness=0.45, metallic=0.72)
    m_brass = make_mat("AbbeyBrass", color=(0.80, 0.62, 0.24), roughness=0.34, metallic=0.80)
    m_rose = make_mat("StainedGlassRose", "stained_glass_rose.png", roughness=0.22, metallic=0.14, emission_strength=2.1, use_tex_emission=True)
    m_lancet = make_mat("StainedGlassLancet", "stained_glass_rose.png", roughness=0.22, metallic=0.14, emission_strength=1.65, use_tex_emission=True)

    # 1. Stepped Cathedral Plinth & Grand Approach Stairs
    add_box("AbbeyPlinth", (13.4, 12.2, 0.72), (0, -0.4, 0.36), m_stone)
    for idx, (sw, sy, sz) in enumerate([(5.8, 6.25, 0.14), (5.2, 5.95, 0.38), (4.6, 5.65, 0.62)]):
        add_box(f"Step_{idx}", (sw, 0.72, 0.24), (0, sy, sz), m_stone)

    # 2. Cruciform Vaulted Gothic Nave + Transept Cross-Wings + Polygonal Eastern Apse!
    add_box("MainNave", (7.6, 10.6, 9.6), (0, -0.2, 5.52), m_lime)
    add_box("NaveCornice", (8.1, 11.1, 0.38), (0, -0.2, 10.42), m_stone)
    add_gable_roof("NaveRoof", 10.8, 7.7, 3.65, 10.58, m_slate, m_lime, loc=(0, -0.2, 0), rot_z=math.radians(90), overhang=0.36)
    # Carved Stone Front Gable Crockets stepping gracefully up the roof slopes!
    for k in range(5):
        t = (k + 1) / 6.0
        for s in (-1, 1):
            add_box(f"Crocket_{s}_{k}", (0.30, 0.34, 0.44), (s * (3.8 * (1.0 - t)), 5.18, 10.65 + t * 3.55), m_stone)
    add_box("GableCrossV", (0.12, 0.12, 1.05), (0, 5.18, 14.65), m_brass)
    add_box("GableCrossH", (0.58, 0.12, 0.12), (0, 5.18, 14.82), m_brass)

    # Cruciform Transept Cross-Wings + Soaring Central Crossing Copper Flèche Spire!
    add_box("TranseptWings", (12.6, 3.8, 7.8), (0, -2.2, 4.62), m_lime)
    add_gable_roof("TranseptRoof", 12.8, 3.9, 2.65, 8.52, m_slate, m_lime, loc=(0, -2.2, 0), overhang=0.34)
    # Delicate Gothic Crossing Flèche Spire rising from intersection of Nave & Transept!
    add_cyl("FlecheBase", 0.78, 0.72, 2.2, 8, (0, -2.2, 14.9), m_lime)
    add_cyl("FlecheNeedle", 0.76, 0.04, 4.2, 8, (0, -2.2, 18.0), m_copper)
    add_box("FlecheCross", (0.08, 0.08, 0.72), (0, -2.2, 20.35), m_brass)

    # Polygonal Rear Sanctuary Apse with Radial Buttresses & Glowing Lancet Windows
    add_cyl("RearApse", 3.35, 3.35, 7.6, 8, (0, -5.6, 4.52), m_lime)
    add_cyl("ApseConicalRoof", 3.65, 0.25, 3.1, 8, (0, -5.6, 9.85), m_copper)
    add_lancet("ApseLancetC", (0.0, -8.98, 4.85), 1.05, 3.1, m_lancet, m_stone, rot_z=math.pi)

    # 3. Lower Vaulted Side Aisles + 12 TRUE CURVED DOUBLE-TIER FLYING BUTTRESSES!
    for side in (-1, 1):
        add_box(f"SideAisle_{side}", (2.4, 9.4, 4.2), (side * 4.95, -0.4, 2.82), m_lime)
        add_box(f"AisleRoof_{side}", (2.8, 9.8, 0.22), (side * 5.05, -0.4, 5.15), m_copper, rot=(0, side * -0.34, 0))
        for by in (-4.4, -0.8, 2.4):
            # Outer buttress pier with heavy stone plinth & ornate pinnacle spirelet!
            add_box(f"OuterPier_{side}_{by}", (1.05, 0.92, 6.8), (side * 6.35, by, 4.10), m_stone)
            add_ornate_pinnacle(f"PierPin_{side}_{by}", (side * 6.35, by, 7.50), 2.35, m_lime, m_copper, m_brass)
            # Double-tier graceful curved stone flying buttress arches!
            add_curved_flying_buttress(f"FlyerHi_{side}_{by}", side * 3.82, side * 6.05, by, 6.85, 9.05, m_lime, m_stone)
            add_curved_flying_buttress(f"FlyerLo_{side}_{by}", side * 3.82, side * 6.05, by, 5.25, 7.15, m_stone, m_lime)
        # Side clerestory glowing lancets
        for wy in (-2.6, 0.8):
            add_lancet(f"ClereWin_{side}_{wy}", (side * 3.84, wy, 7.65), 0.88, 2.45, m_lancet, m_stone, rot_z=side * math.pi * 0.5)

    # 4. GRAND SCULPTED WEST-FRONT FACADE (Triple Portals -> 9-Bay Triforium Gallery -> 3.8m Rose Window!)
    # Tier 1: Triple Recessed Pointed-Arch Gothic Portals!
    add_recessed_portal("MainPortal", (0.0, 5.08, 0.72), 3.45, 3.25, m_stone, m_lime, m_wood, m_iron)
    add_recessed_portal("LeftPortal", (-3.85, 4.90, 0.72), 1.95, 2.35, m_stone, m_lime, m_wood, m_iron)
    add_recessed_portal("RightPortal", (3.85, 4.90, 0.72), 1.95, 2.35, m_stone, m_lime, m_wood, m_iron)

    # Tier 2: Delicate 9-Bay Gothic Triforium Blind Arcade Gallery across the entire facade!
    add_box("TriforiumLedgeBot", (10.8, 0.58, 0.26), (0, 5.26, 4.78), m_stone)
    add_box("TriforiumBack", (10.2, 0.24, 1.35), (0, 5.08, 5.52), m_stone)
    for k in range(10):
        cx = -4.5 + k * 1.0
        add_cyl(f"TrifCol_{k}", 0.08, 0.08, 1.25, 8, (cx, 5.36, 5.48), m_lime)
        if k < 9:
            add_pointed_arch_ring(f"TrifArch_{k}", (cx + 0.5, 5.34, 5.95), 0.96, 0.42, 0.24, 0.12, m_lime, steps=3)
    add_box("TriforiumLedgeTop", (10.9, 0.64, 0.28), (0, 5.28, 6.42), m_stone)

    # Tier 3: MONUMENTAL UNOBSTRUCTED 3.8m DIAMETER GOTHIC STAINED-GLASS ROSE WINDOW!
    add_monumental_rose_window("GrandRoseWindow", (0.0, 5.14, 8.75), 1.85, m_rose, m_stone, m_lime)

    # 5. SOARING ASYMMETRIC TWIN GOTHIC TOWERS (19.5m Main Belfry Spire + 15.2m Choir Spire!)
    build_gothic_tower("TowerMain", 4.65, 3.65, 3.55, 11.4, 5.2, m_lime, m_stone, m_copper, m_brass, m_lancet, m_wood, with_bell=True)
    build_gothic_tower("TowerChoir", -4.65, 3.65, 3.25, 10.2, 4.4, m_lime, m_stone, m_copper, m_brass, m_lancet, m_wood, with_bell=False)

    # Rotate 180 deg around Z so Blender +Y (Grand Rose Window, Triforium & Triple Portals!) faces Godot +Z!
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
    print(f"Exported Ultra-Ornate Gothic Cathedral Rose Abbey: {out_p}")


if __name__ == "__main__":
    build_priory_rose_abbey()
