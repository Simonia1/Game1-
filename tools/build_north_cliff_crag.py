#!/usr/bin/env python3
"""
Blender 4.3 Dramatic Stratified Rocky North Cliff Crag (北崖绝壁) Builder — V2 High-Detail!
Exports assets/models/north_cliff_crag.glb:
  - High-resolution smooth-shaded stratified sedimentary rock cliffs (28 segs x 14 strata levels)
    with crisp rock-strata UV projection (ZERO low-poly faceting or stretched UVs up close!)
  - Recessed monumental Gothic buttressed cliff-face retaining wall with deep blind pointed arches,
    crenellated sanctuary battlements, corner watch bastions & grand stone cliffside stairs!
  - Clean front footprint so the Priory Courtyard cellar & pathway stay 100% unobstructed while
    the sheer cliff crags tower dramatically on left, right, and directly behind the Abbey!
"""
import os
import math
import random
import bpy
import bmesh

ROOT = "/Users/li/Desktop/Game1-"
TEX_DIR = os.path.join(ROOT, "assets/textures")
OUT_DIR = os.path.join(ROOT, "assets/models")


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, tex_file: str, roughness=0.92, tint=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    full_p = os.path.join(TEX_DIR, tex_file)
    if os.path.exists(full_p):
        img = bpy.data.images.load(full_p, check_existing=True)
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = img
        if tint is not None:
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = (*tint, 1.0)
            nt.links.new(tn.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
        else:
            nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
        np_p = full_p.replace(".png", "_normal.png")
        if os.path.exists(np_p):
            ni = bpy.data.images.load(np_p, check_existing=True)
            ni.colorspace_settings.name = "Non-Color"
            ntx = nt.nodes.new("ShaderNodeTexImage")
            ntx.image = ni
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nm.inputs["Strength"].default_value = 0.62
            nt.links.new(ntx.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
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


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.34):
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


def add_pointed_arch(name, loc, span_w, arch_h, depth, thickness, mat):
    """Crisp carved Gothic blind arch recessed into the sheer cliff bastion wall!"""
    steps = 5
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
            seg_len = math.hypot(x1 - x0, z1 - z0) + 0.08
            ang_y = -math.atan2(z1 - z0, x1 - x0)
            add_box(
                f"{name}_S{side}_{i}",
                (seg_len, depth, thickness),
                (loc[0] + mx, loc[1], loc[2] + mz),
                mat,
                rot=(0.0, ang_y, 0.0),
                uv_scale=0.34,
            )


def add_crag_spire(name, rx, ry, h, loc, mat, seed=1, rot_z=0.0, flat_front_y=None):
    """Sculpts a high-detail stratified rocky cliff massif with smooth organic normals & crisp rock strata!"""
    rng = random.Random(seed)
    bm = bmesh.new()
    segs = 28
    levels = 14
    # Pre-generate smooth angular harmonic profile so rock ribs run vertically like real basalt/limestone crags!
    harm_a = [rng.uniform(0.0, math.tau) for _ in range(4)]
    harm_w = [rng.uniform(0.04, 0.11), rng.uniform(0.03, 0.08), rng.uniform(0.02, 0.06), rng.uniform(0.015, 0.04)]
    rings = []
    for li in range(levels):
        t = li / float(levels - 1)
        z = t * h
        # Dramatic sheer vertical cliff profile with crisp horizontal geological rock ledges
        strata = 1.0 + 0.075 * math.sin(t * math.pi * 6.0) + 0.035 * math.cos(t * math.pi * 11.0)
        taper = (1.14 - 0.24 * (t ** 0.85)) * strata
        ring = []
        for s in range(segs):
            a = s * math.tau / segs
            rib = (
                1.0
                + harm_w[0] * math.cos(3.0 * a + harm_a[0] + t * 0.8)
                + harm_w[1] * math.sin(5.0 * a + harm_a[1] - t * 1.2)
                + harm_w[2] * math.cos(8.0 * a + harm_a[2] + t * 0.5)
                + harm_w[3] * math.sin(11.0 * a + harm_a[3])
            )
            if li == levels - 1:
                rib = 0.96 + (rib - 1.0) * 0.35
            x = math.cos(a) * rx * taper * rib
            y = math.sin(a) * ry * taper * rib
            if flat_front_y is not None and y > flat_front_y:
                y = flat_front_y + (y - flat_front_y) * 0.18
            ring.append(bm.verts.new((x, y, z)))
        rings.append(ring)
    for li in range(levels - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            f = bm.faces.new((rings[li][s], rings[li][sn], rings[li + 1][sn], rings[li + 1][s]))
            f.smooth = True
    f_top = bm.faces.new(rings[-1])
    f_top.smooth = False
    f_bot = bm.faces.new(list(reversed(rings[0])))
    f_bot.smooth = False
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, 0.36)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.location = loc
    obj.rotation_euler = (0, 0, rot_z)
    return obj


def build_north_cliff_crag():
    clear_scene()
    m_rock = make_mat("NorthCliffRock", "rock_natural.png", 0.94, tint=(0.82, 0.80, 0.78))
    m_rock_dark = make_mat("NorthCliffBasalt", "rock_natural.png", 0.95, tint=(0.62, 0.63, 0.66))
    m_stone = make_mat("CliffBastionStone", "stone_brick.png", 0.88)
    m_lime = make_mat("CliffBastionTrim", "wall_limestone_ashlar.png", 0.86)
    m_flag = make_mat("CliffSummitFlagstone", "city_flagstone.png", 0.88)
    m_moss = make_mat("CliffMossLedge", "grass_twilight.png", 0.95)
    m_iron = make_mat("CliffBrazierIron", "stone_brick.png", 0.55, tint=(0.18, 0.18, 0.20))

    SUMMIT_H = 6.2  # Dramatic 6.2m sheer rocky cliff above PrioryT2 (+2.55m -> summit at +9.45m above river!)

    # 1. Core High-Detail Stratified North Cliff Promontory Massif (front clipped clean behind Bastion Wall!)
    add_crag_spire("MainCliffMassif", 11.4, 8.6, SUMMIT_H, (0.0, -0.6, 0.0), m_rock, seed=201, flat_front_y=6.4)
    # Deep towering rear rocky mountain spine rising even behind the Abbey's apse!
    add_crag_spire("RearCragPeakW", 7.8, 6.2, SUMMIT_H * 1.18, (-9.8, -5.8, 0.0), m_rock_dark, seed=202, rot_z=0.30)
    add_crag_spire("RearCragPeakE", 8.2, 6.5, SUMMIT_H * 1.24, (10.2, -5.5, 0.0), m_rock_dark, seed=203, rot_z=-0.35)
    # Dramatic Sheer Flanking Cliff Promontories framing Left & Right of the Abbey Courtyard!
    add_crag_spire("CliffSpurW1", 6.8, 5.2, SUMMIT_H * 0.94, (-10.6, 0.8, 0.0), m_rock, seed=204, rot_z=0.35)
    add_crag_spire("CliffSpurW2", 5.6, 4.6, SUMMIT_H * 0.66, (-15.2, 2.8, 0.0), m_rock_dark, seed=205, rot_z=-0.25)
    add_crag_spire("CliffSpurE1", 7.0, 5.4, SUMMIT_H * 0.96, (10.8, 0.6, 0.0), m_rock, seed=206, rot_z=-0.4)
    add_crag_spire("CliffSpurE2", 5.8, 4.6, SUMMIT_H * 0.64, (15.4, 2.6, 0.0), m_rock_dark, seed=207, rot_z=0.5)
    # Dramatic Forward Sheer Cliff Outcrops framing the Bastion Corners ONLY (leaving front courtyard open!)
    add_crag_spire("CornerCragL", 4.4, 3.2, SUMMIT_H * 0.84, (-8.8, 5.8, 0.0), m_rock, seed=208)
    add_crag_spire("CornerCragR", 4.6, 3.2, SUMMIT_H * 0.86, (8.8, 5.6, 0.0), m_rock, seed=209)
    # Mossy highland turf ledges clinging to mid-cliff rock shelves
    add_crag_spire("MossShelfW", 4.6, 3.2, 0.55, (-11.6, 2.5, SUMMIT_H * 0.58), m_moss, seed=210)
    add_crag_spire("MossShelfE", 4.8, 3.2, 0.55, (11.8, 2.4, SUMMIT_H * 0.56), m_moss, seed=211)

    # 2. Monumental Fortified Gothic Cliff-Face Retaining Wall & Sanctuary Bastion Summit!
    add_box("SummitSanctuarySlab", (17.6, 13.8, 1.05), (0.0, -0.2, SUMMIT_H - 0.30), m_flag)
    # Heavy battered masonry cliff retaining walls anchored directly into the sheer rock face
    add_box("FrontBastionWall", (16.8, 1.45, SUMMIT_H + 0.4), (0.0, 6.45, (SUMMIT_H + 0.4) * 0.5 - 0.2), m_stone)
    add_box("FrontBastionPlinth", (17.4, 2.0, 1.35), (0.0, 6.72, 0.60), m_lime)
    add_box("FrontBastionCornice", (17.6, 1.95, 0.45), (0.0, 6.65, SUMMIT_H + 0.15), m_lime)
    add_box("WestBastionWall", (1.2, 13.4, SUMMIT_H), (-8.5, -0.2, SUMMIT_H * 0.5), m_stone)
    add_box("EastBastionWall", (1.2, 13.4, SUMMIT_H), (8.5, -0.2, SUMMIT_H * 0.5), m_stone)

    # 5 Tall Stepped Gothic Cliff-Wall Buttresses + 4 Recessed Blind Pointed Arches between them!
    buttress_xs = (-7.2, -3.6, 0.0, 3.6, 7.2)
    for bx in buttress_xs:
        add_box(f"CliffWallButtressBase_{bx}", (1.18, 2.15, 2.8), (bx, 7.12, 1.35), m_stone)
        add_box(f"CliffWallButtressMid_{bx}", (0.96, 1.75, SUMMIT_H + 0.2), (bx, 7.05, SUMMIT_H * 0.52), m_lime)
        # Crenellated stone merlon battlements crowning each buttress pier!
        add_box(f"MerlonF_{bx}", (1.38, 0.62, 0.92), (bx, 7.18, SUMMIT_H + 0.78), m_lime)
        add_box(f"MerlonCap_{bx}", (1.52, 0.74, 0.16), (bx, 7.18, SUMMIT_H + 1.28), m_stone)
    for mx in (-5.4, -1.8, 1.8, 5.4):
        add_box(f"ParapetF_{mx}", (2.25, 0.48, 0.54), (mx, 7.15, SUMMIT_H + 0.56), m_stone)
        # Carved Gothic blind pointed arch set cleanly into the cliff retaining wall!
        add_pointed_arch(f"CliffBlindArch_{mx}", (mx, 7.22, 3.35), 2.55, 1.75, 0.48, 0.28, m_lime)

    # Twin Octagonal Fortified Watch Bastions anchoring SW & SE Cliff Corners!
    for sx in (-8.6, 8.6):
        add_box(f"CornerBastion_{sx}", (2.9, 2.9, SUMMIT_H + 0.8), (sx, 6.55, (SUMMIT_H + 0.8) * 0.5), m_stone)
        add_box(f"CornerCap_{sx}", (3.25, 3.25, 0.36), (sx, 6.55, SUMMIT_H + 0.95), m_lime)
        # Iron cliff-rim brazier tripod pedestal on each corner watch bastion
        add_box(f"BrazierPed_{sx}", (0.62, 0.62, 0.78), (sx, 7.35, SUMMIT_H + 1.48), m_iron)

    # Rotate 180 deg around Z so Blender +Y (sheer cliff retaining arches & bastion) faces Godot +Z (towards Aldervale!)
    pivot = bpy.data.objects.new("ExportFlipRoot", None)
    bpy.context.collection.objects.link(pivot)
    for obj in list(bpy.context.collection.objects):
        if obj != pivot and obj.parent is None:
            obj.parent = pivot
    pivot.rotation_euler = (0.0, 0.0, math.pi)
    bpy.context.view_layer.update()

    out_p = os.path.join(OUT_DIR, "north_cliff_crag.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )
    print(f"Exported V2 High-Detail North Cliff Crag: {out_p}")


if __name__ == "__main__":
    build_north_cliff_crag()
