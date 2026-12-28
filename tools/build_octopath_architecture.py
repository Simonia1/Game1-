#!/usr/bin/env python3
"""
Blender 4.3 Authentic Octopath Traveler II HD-2D 3D Architecture, Bridge & Pixel-Tree Builder!
Rebuilds our town buildings, Canalbrine-style stone/brick bridge, and trees using:
  1. True 3D architectural shells with exact 0..1 front-elevation UV mapping onto our 4 hand-pixeled
     Square-Enix-grade facade sheets (facade_red_merchant, facade_tavern, facade_apothecary,
     facade_gothic_manor) + REAL 3D protruding balconies, overhanging pitched roofs with rafter
     tails, dormers, stone porches, corner pilasters & brick chimneys!
  2. Canalbrine-Style Ornate Red-Brick & Carved Limestone Arch Bridge (stone_bridge.glb) with
     carved corner crest piers, ornate dark-green wrought-iron lattice railings, warm lanterns
     & barred iron water-culvert gate underneath!
  3. True Octopath 2.5D Crossed-Card Pixel-Art Trees & Flowering Bushes (tree_emerald.glb,
     tree_autumn.glb, tree_pine.glb, bush_cluster.glb) replacing ALL lumpy low-poly blob trees!
All buildings & bridge exported rotated 180 deg around Z so Blender +Y faces Godot +Z.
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


def make_mat(name: str, tex_file: str = None, color=(0.5, 0.5, 0.5), roughness=0.84, metallic=0.0,
             emissive_file: str = None, emission_strength=0.0, alpha_clip=False):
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
            tn.interpolation = "Closest"
            nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
            if alpha_clip:
                mat.blend_method = "CLIP"
                nt.links.new(tn.outputs["Alpha"], bsdf.inputs["Alpha"])
            norm_p = full_p.replace(".png", "_normal.png")
            if os.path.exists(norm_p) and not alpha_clip:
                ni = bpy.data.images.load(norm_p, check_existing=True)
                ni.colorspace_settings.name = "Non-Color"
                ntx = nt.nodes.new("ShaderNodeTexImage")
                ntx.image = ni
                ntx.interpolation = "Closest"
                nm = nt.nodes.new("ShaderNodeNormalMap")
                nm.inputs["Strength"].default_value = 0.55
                nt.links.new(ntx.outputs["Color"], nm.inputs["Color"])
                nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
        else:
            bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)

    if emissive_file:
        ep = os.path.join(TEX_DIR, emissive_file)
        if os.path.exists(ep):
            ei = bpy.data.images.load(ep, check_existing=True)
            etn = nt.nodes.new("ShaderNodeTexImage")
            etn.image = ei
            etn.interpolation = "Closest"
            nt.links.new(etn.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    elif emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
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


def add_facade_quad(name, width, height, loc, mat_facade):
    """Exact 0..1 orthographic pixel-art front facade plane facing +Y (flipped to Godot +Z on export!)."""
    hw = width * 0.5
    hh = height * 0.5
    bm = bmesh.new()
    # After 180 deg Z rotation: Blender -X becomes Godot +X (right), Blender +X becomes Godot -X (left).
    # So map u=1 at -hw and u=0 at +hw so facade reads right-way-around in Godot!
    v0 = bm.verts.new((hw, 0.0, -hh))   # bottom-left in Godot -> u=0, v=0
    v1 = bm.verts.new((-hw, 0.0, -hh))  # bottom-right in Godot -> u=1, v=0
    v2 = bm.verts.new((-hw, 0.0, hh))   # top-right in Godot -> u=1, v=1
    v3 = bm.verts.new((hw, 0.0, hh))    # top-left in Godot -> u=0, v=1
    f = bm.faces.new((v0, v1, v2, v3))
    uv_layer = bm.loops.layers.uv.verify()
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    for loop, uv in zip(f.loops, uvs):
        loop[uv_layer].uv = uv
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_facade)
    obj.location = loc
    return obj


def add_pitched_roof_with_eaves(name, width_x, depth_y, ridge_h, eave_z, mat_roof, mat_gable, mat_wood, loc=(0, 0, 0), rot_z=0.0, overhang=0.45):
    """True 3D overhanging pitched roof with exposed rafter beam eaves & heavy ridge cap!"""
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
    box_uv(bm, 0.42)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_roof)
    obj.location = loc
    obj.rotation_euler = (0.0, 0.0, rot_z)

    # Solid gable end walls
    gx = width_x * 0.5
    gy = depth_y * 0.5
    bm2 = bmesh.new()
    g0 = bm2.verts.new((-gx, -gy, eave_z))
    g1 = bm2.verts.new((-gx, gy, eave_z))
    g2 = bm2.verts.new((-gx, 0.0, eave_z + ridge_h - 0.05))
    g3 = bm2.verts.new((gx, gy, eave_z))
    g4 = bm2.verts.new((gx, -gy, eave_z))
    g5 = bm2.verts.new((gx, 0.0, eave_z + ridge_h - 0.05))
    bm2.faces.new((g0, g1, g2))
    bm2.faces.new((g3, g4, g5))
    bmesh.ops.recalc_face_normals(bm2, faces=bm2.faces)
    box_uv(bm2, 0.34)
    m2 = bpy.data.meshes.new(name + "_Gable")
    bm2.to_mesh(m2)
    bm2.free()
    o2 = bpy.data.objects.new(name + "_Gable", m2)
    bpy.context.collection.objects.link(o2)
    o2.data.materials.append(mat_gable)
    o2.location = loc
    o2.rotation_euler = (0.0, 0.0, rot_z)

    # Thick carved ridge cap beam crowning the roof apex
    ridge = add_box(f"{name}_Ridge", (width_x + overhang * 2.0 + 0.14, 0.28, 0.24),
                    (loc[0], loc[1], loc[2] + eave_z + ridge_h + 0.06), mat_wood, rot=(0, 0, rot_z))
    return obj


def add_stone_balcony(prefix, loc, width, mat_lime, mat_iron):
    """Canalbrine-style 3D protruding stone balcony with corbels & dark-green wrought-iron railings!"""
    add_box(f"{prefix}_Deck", (width, 1.05, 0.24), (loc[0], loc[1] + 0.52, loc[2]), mat_lime)
    for cx in (-width * 0.36, 0.0, width * 0.36):
        add_box(f"{prefix}_Corb_{cx}", (0.26, 0.80, 0.42), (loc[0] + cx, loc[1] + 0.38, loc[2] - 0.30), mat_lime)
    # Corner stone balusters + top wrought-iron rail + vertical iron lattice bars
    add_box(f"{prefix}_RailTop", (width + 0.08, 0.12, 0.10), (loc[0], loc[1] + 0.98, loc[2] + 0.88), mat_iron)
    for sx in (-1, 1):
        add_box(f"{prefix}_Post_{sx}", (0.24, 0.24, 0.95), (loc[0] + sx * (width * 0.48), loc[1] + 0.94, loc[2] + 0.52), mat_lime)
        add_box(f"{prefix}_SideR_{sx}", (0.10, 0.96, 0.10), (loc[0] + sx * (width * 0.48), loc[1] + 0.48, loc[2] + 0.88), mat_iron)
    n_bars = max(4, int(width * 2.5))
    for i in range(n_bars):
        bx = -width * 0.42 + i * (width * 0.84 / max(1, n_bars - 1))
        add_box(f"{prefix}_Bar_{i}", (0.06, 0.06, 0.78), (loc[0] + bx, loc[1] + 0.98, loc[2] + 0.48), mat_iron)


def build_octopath_unit(prefix, loc, w, d, h, facade_mat, side_mat, roof_mat, wood_mat, stone_mat, iron_mat,
                        ridge_h=2.2, rot_roof_90=False, with_balcony=False, with_dormer=False, with_chimney=True, with_turret=False, turret_roof_mat=None):
    """Builds ONE authentic Octopath Traveler II 3D building unit with crisp pixel facade + 3D architectural relief!"""
    cx, cy, cz = loc
    # Solid 3D architectural body (side/back walls)
    add_box(f"{prefix}_Body", (w, d, h), (cx, cy, cz + h * 0.5), side_mat)
    # High-craft hand-pixeled front facade mapped 1:1 on +Y face (with 3cm proud offset so zero z-fighting!)
    add_facade_quad(f"{prefix}_Facade", w - 0.04, h - 0.02, (cx, cy + d * 0.5 + 0.03, cz + h * 0.5), facade_mat)
    # 3D protruding mossy stone foundation threshold step + corner pilasters!
    add_box(f"{prefix}_Step", (w * 0.42, 0.72, 0.22), (cx, cy + d * 0.5 + 0.34, cz + 0.11), stone_mat)
    add_box(f"{prefix}_EaveBeam", (w + 0.36, 0.32, 0.24), (cx, cy + d * 0.5 + 0.12, cz + h - 0.10), wood_mat)
    # Exposed wooden rafter tails poking under the front roof eave!
    n_raf = max(4, int(w * 1.1))
    for i in range(n_raf):
        rx = -w * 0.46 + i * (w * 0.92 / max(1, n_raf - 1))
        add_box(f"{prefix}_Raf_{i}", (0.14, 0.58, 0.16), (cx + rx, cy + d * 0.5 + 0.26, cz + h - 0.02), wood_mat)

    # 3D overhanging pitched roof!
    if rot_roof_90:
        add_pitched_roof_with_eaves(f"{prefix}_Roof", d, w, ridge_h, h, roof_mat, side_mat, wood_mat, loc=(cx, cy, cz), rot_z=math.radians(90))
    else:
        add_pitched_roof_with_eaves(f"{prefix}_Roof", w, d, ridge_h, h, roof_mat, side_mat, wood_mat, loc=(cx, cy, cz), rot_z=0.0)

    if with_balcony:
        add_stone_balcony(f"{prefix}_Balc", (cx, cy + d * 0.5, cz + h * 0.50), w * 0.56, stone_mat, iron_mat)

    if with_dormer and not rot_roof_90:
        add_box(f"{prefix}_DormBody", (1.65, 1.55, 1.45), (cx, cy + d * 0.26, cz + h + 0.72), side_mat)
        add_pitched_roof_with_eaves(f"{prefix}_DormRoof", 1.65, 1.65, 0.85, 1.44, roof_mat, side_mat, wood_mat, loc=(cx, cy + d * 0.26, cz + h), rot_z=math.radians(90), overhang=0.22)
        add_box(f"{prefix}_DormWin", (0.78, 0.12, 0.92), (cx, cy + d * 0.26 + 0.80, cz + h + 0.76), wood_mat)

    if with_chimney:
        add_box(f"{prefix}_Chim", (0.76, 0.76, 2.35), (cx + w * 0.34, cy - d * 0.18, cz + h + ridge_h * 0.65), stone_mat)
        add_box(f"{prefix}_ChimCap", (0.94, 0.94, 0.18), (cx + w * 0.34, cy - d * 0.18, cz + h + ridge_h * 0.65 + 1.22), stone_mat)
        add_cyl(f"{prefix}_ChimPot", 0.18, 0.14, 0.42, 8, (cx + w * 0.34, cy - d * 0.18, cz + h + ridge_h * 0.65 + 1.48), roof_mat)

    if with_turret:
        tx = cx + w * 0.46
        ty = cy + d * 0.18
        add_cyl(f"{prefix}_Turret", 1.38, 1.38, h + 1.2, 10, (tx, ty, cz + (h + 1.2) * 0.5), side_mat)
        add_cyl(f"{prefix}_TurCap", 1.68, 0.08, 2.7, 10, (tx, ty, cz + h + 1.2 + 1.35), turret_roof_mat or roof_mat)


def export_glb(filename: str, flip_z: bool = True):
    if flip_z:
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
    print(f"Exported Octopath II Asset: {out_p}")


def build_all_octopath_houses():
    # Helper to load shared materials cleanly per file
    def mats():
        return {
            "f_merchant": make_mat("FacadeRedMerchant", "facade_red_merchant.png", roughness=0.72, emissive_file="facade_red_merchant_emissive.png", emission_strength=1.5),
            "f_tavern": make_mat("FacadeTavern", "facade_tavern.png", roughness=0.76, emissive_file="facade_tavern_emissive.png", emission_strength=1.5),
            "f_apoth": make_mat("FacadeApothecary", "facade_apothecary.png", roughness=0.78, emissive_file="facade_apothecary_emissive.png", emission_strength=1.5),
            "f_manor": make_mat("FacadeGothicManor", "facade_gothic_manor.png", roughness=0.70, emissive_file="facade_gothic_manor_emissive.png", emission_strength=1.4),
            "redbrick": make_mat("OctRedBrick", "wall_red_brick.png", roughness=0.74),
            "stone": make_mat("OctStoneBrick", "stone_brick.png", roughness=0.72),
            "lime": make_mat("OctLimestone", "wall_limestone_ashlar.png", roughness=0.70),
            "timber": make_mat("OctHalfTimber", "wall_half_timber.png", roughness=0.80),
            "wood": make_mat("OctOakWood", "wood_planks.png", roughness=0.84),
            "terra": make_mat("OctTerracottaRoof", "roof_terracotta.png", roughness=0.76),
            "slate": make_mat("OctSlateRoof", "roof_slate.png", roughness=0.74),
            "thatch": make_mat("OctThatchRoof", "roof_thatch.png", roughness=0.92),
            "copper": make_mat("OctCopperRoof", "roof_copper_green.png", roughness=0.58, metallic=0.26),
            "iron": make_mat("OctWroughtIronGreen", color=(0.14, 0.28, 0.22), roughness=0.45, metallic=0.68),
        }

    # 1. Oak Barrel Tavern (house_tavern.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("Tavern", (0, 0, 0), 6.4, 4.8, 5.4, m["f_tavern"], m["stone"], m["terra"], m["wood"], m["stone"], m["iron"], ridge_h=2.45, with_dormer=True, with_chimney=True)
    export_glb("house_tavern.glb")

    # 2. Canalbrine Red-Brick Merchant & Lamp Shop with Copper Turret & Balcony (house_lamp_shop.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("LampShop", (0, 0, 0), 5.6, 4.4, 5.5, m["f_merchant"], m["redbrick"], m["slate"], m["wood"], m["lime"], m["iron"], ridge_h=2.2, with_balcony=True, with_turret=True, turret_roof_mat=m["copper"])
    export_glb("house_lamp_shop.glb")

    # 3. Village Half-Timbered Cottage (house_cottage.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("Cottage", (0, 0, 0), 5.4, 4.3, 4.9, m["f_apoth"], m["timber"], m["slate"], m["wood"], m["stone"], m["iron"], ridge_h=2.3, with_chimney=True)
    export_glb("house_cottage.glb")

    # 4. Thatched Herbalist Apothecary Cottage (house_herbalist.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("Herbalist", (0, 0, 0), 5.4, 4.3, 4.8, m["f_apoth"], m["timber"], m["thatch"], m["wood"], m["stone"], m["iron"], ridge_h=2.45, with_chimney=True)
    export_glb("house_herbalist.glb")

    # 5. Noble 3-Story Gothic Limestone City Manor (house_city_manor.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("Manor", (0, 0, 0), 5.6, 4.5, 5.9, m["f_manor"], m["lime"], m["slate"], m["wood"], m["lime"], m["iron"], ridge_h=2.4, with_balcony=True, with_dormer=True, with_chimney=True)
    export_glb("house_city_manor.glb")

    # 6. Priory Limestone Chapter Chapel Wing (house_priory_hall.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("PrioryHall", (0, 0, 0), 5.6, 4.5, 5.2, m["f_manor"], m["lime"], m["copper"], m["wood"], m["lime"], m["iron"], ridge_h=2.5, with_chimney=False)
    add_cyl("PriorySpireBase", 0.55, 0.55, 1.3, 6, (0, 0, 7.6), m["lime"])
    add_cyl("PriorySpireCap", 0.65, 0.04, 2.2, 6, (0, 0, 9.35), m["copper"])
    export_glb("house_priory_hall.glb")

    # 7. Watermill Granary House (house_watermill.glb)
    clear_scene()
    m = mats()
    build_octopath_unit("Watermill", (0, 0, 0), 6.2, 4.6, 5.2, m["f_tavern"], m["stone"], m["terra"], m["wood"], m["stone"], m["iron"], ridge_h=2.3, with_chimney=True)
    export_glb("house_watermill.glb")

    # 8. CONNECTED 3-UNIT CANALBRINE / FLAMECHURCH STEPPED-GABLE TOWNHOUSE ROW (city_rowhouse_block.glb — 15.6m wide!)
    clear_scene()
    m = mats()
    build_octopath_unit("RowA", (-5.2, 0.0, 0.0), 5.2, 4.6, 5.6, m["f_merchant"], m["redbrick"], m["terra"], m["wood"], m["lime"], m["iron"], ridge_h=2.25, rot_roof_90=True, with_balcony=True, with_chimney=True)
    build_octopath_unit("RowB", (0.0, -0.18, 0.0), 5.4, 5.0, 6.2, m["f_manor"], m["lime"], m["slate"], m["wood"], m["lime"], m["iron"], ridge_h=2.55, rot_roof_90=False, with_dormer=True, with_chimney=True)
    build_octopath_unit("RowC", (5.2, 0.08, 0.0), 5.1, 4.5, 5.2, m["f_apoth"], m["timber"], m["terra"], m["wood"], m["stone"], m["iron"], ridge_h=2.15, rot_roof_90=True, with_chimney=True)
    export_glb("city_rowhouse_block.glb")


# =============================================================================
# CANALBRINE-STYLE ORNATE ARCHED RED-BRICK & CARVED STONE CREST BRIDGE!
# Matches final_step_19.png: Brick arch, carved white stone coping & corner crest piers,
# ornate dark-green wrought-iron lattice railings, barred iron water culvert gate & lanterns!
# =============================================================================
def build_canalbrine_stone_bridge():
    clear_scene()
    m_brick = make_mat("BridgeRedBrick", "wall_red_brick.png", roughness=0.72)
    m_lime = make_mat("BridgeCarvedStone", "wall_limestone_ashlar.png", roughness=0.68)
    m_cobble = make_mat("BridgeCobbleDeck", "cobblestone.png", roughness=0.62)
    m_iron_g = make_mat("BridgeIronGreen", color=(0.14, 0.30, 0.22), roughness=0.44, metallic=0.68)
    m_iron_d = make_mat("BridgeIronDark", color=(0.12, 0.13, 0.15), roughness=0.45, metallic=0.75)
    m_glow = make_mat("BridgeLanternGlass", color=(1.0, 0.84, 0.44), roughness=0.22, emission_strength=3.6)

    span = 9.0
    width = 3.8
    segs = 14
    for i in range(segs):
        t0 = i / float(segs)
        t1 = (i + 1) / float(segs)
        tm = (t0 + t1) * 0.5
        x = (tm - 0.5) * span
        seg_w = span / float(segs) + 0.08
        arch_z = math.sin(tm * math.pi) * 0.78
        slope = math.cos(tm * math.pi) * 0.26

        # Curved cobblestone deck + white limestone edge coping!
        add_box(f"Deck_{i}", (seg_w, width, 0.36), (x, 0.0, arch_z + 0.22), m_cobble, rot=(0, -slope, 0), uv_scale=0.46)
        for sy in (-1, 1):
            py = sy * (width * 0.5 - 0.14)
            # Red-brick bridge spandrel wall beneath coping
            spandrel_h = 0.70 + (1.0 - math.sin(tm * math.pi)) * 1.15
            add_box(f"Spandrel_{i}_{sy}", (seg_w, 0.34, spandrel_h), (x, py, arch_z + 0.05 - spandrel_h * 0.5), m_brick, uv_scale=0.48)
            # Carved pale limestone balustrade base curb
            add_box(f"Curb_{i}_{sy}", (seg_w, 0.42, 0.24), (x, py, arch_z + 0.44), m_lime, rot=(0, -slope, 0))
            # Ornate dark-green wrought-iron handrail & lattice bars (Canalbrine signature!)
            add_box(f"RailTop_{i}_{sy}", (seg_w, 0.14, 0.10), (x, py, arch_z + 1.16), m_iron_g, rot=(0, -slope, 0))
            add_box(f"RailMid_{i}_{sy}", (seg_w, 0.08, 0.08), (x, py, arch_z + 0.82), m_iron_g, rot=(0, -slope, 0))
            add_box(f"BalBar_{i}_{sy}", (0.07, 0.07, 0.68), (x, py, arch_z + 0.82), m_iron_g)
            # Decorative diagonal X-lattice iron cross-bars
            add_box(f"LatA_{i}_{sy}", (0.55, 0.05, 0.05), (x, py, arch_z + 0.82), m_iron_g, rot=(0, 0.65, 0))
            add_box(f"LatB_{i}_{sy}", (0.55, 0.05, 0.05), (x, py, arch_z + 0.82), m_iron_g, rot=(0, -0.65, 0))

    # Carved Limestone Arch Voussoir Ring & Barred Iron Culvert Gate beneath the central arch (Canalbrine!)
    for sy in (-1, 1):
        py = sy * (width * 0.5 - 0.06)
        for k in range(11):
            a = math.radians(15 + k * 15)
            ax = -math.cos(a) * 2.45
            az = -1.15 + math.sin(a) * 1.48
            add_box(f"ArchVous_{sy}_{k}", (0.54, 0.26, 0.34), (ax, py, az), m_lime, rot=(0, a - math.pi * 0.5, 0))
        # Barred iron culvert grate hanging under the arch
        for bx in (-1.8, -1.2, -0.6, 0.0, 0.6, 1.2, 1.8):
            bh = max(0.4, math.sqrt(max(0.0, 2.35 * 2.35 - bx * bx)) * 0.72)
            add_box(f"GrateV_{sy}_{bx}", (0.08, 0.08, bh), (bx, sy * (width * 0.5 - 0.22), -1.05 + bh * 0.45), m_iron_d)
        add_box(f"GrateH1_{sy}", (4.2, 0.08, 0.08), (0.0, sy * (width * 0.5 - 0.22), -0.65), m_iron_d)
        add_box(f"GrateH2_{sy}", (3.4, 0.08, 0.08), (0.0, sy * (width * 0.5 - 0.22), -0.20), m_iron_d)

    # 4 Monumental Carved Corner Crest Piers + 2 Mid-Span Lantern Newels (Canalbrine exact silhouette!)
    for sx in (-1, 1):
        for sy in (-1, 1):
            px = sx * (span * 0.48)
            py = sy * (width * 0.5 - 0.10)
            add_box(f"CrestPier_{sx}_{sy}", (0.82, 0.82, 1.55), (px, py, 0.68), m_lime)
            add_box(f"CrestCap_{sx}_{sy}", (0.98, 0.98, 0.18), (px, py, 1.52), m_lime)
            add_box(f"CrestPlaque_{sx}_{sy}", (0.48, 0.88, 0.56), (px, py, 0.88), m_brick)
            # Warm ornate iron post lantern atop corner pier!
            add_box(f"LampBase_{sx}_{sy}", (0.42, 0.42, 0.14), (px, py, 1.66), m_iron_d)
            add_box(f"LampGlass_{sx}_{sy}", (0.30, 0.30, 0.44), (px, py, 1.94), m_glow)
            add_cyl(f"LampRoof_{sx}_{sy}", 0.32, 0.04, 0.26, 4, (px, py, 2.28), m_iron_d)

    export_glb("stone_bridge.glb", flip_z=False)


# =============================================================================
# TRUE OCTOPATH TRAVELER 2.5D CROSSED-CARD PIXEL-ART TREES & BUSHES!
# Crisp pixel-art alpha-clipped upright cards with subtle crossed parallax plane!
# =============================================================================
def build_pixel_tree_glb(filename: str, sprite_tex: str, width: float, height: float, cross_angle_deg: float = 48.0):
    clear_scene()
    mat = make_mat(f"FoliageCard_{filename}", sprite_tex, roughness=0.92, alpha_clip=True)

    def add_card(name: str, yaw_rad: float):
        hw = width * 0.5
        bm = bmesh.new()
        v0 = bm.verts.new((-hw, 0.0, 0.0))
        v1 = bm.verts.new((hw, 0.0, 0.0))
        v2 = bm.verts.new((hw, 0.0, height))
        v3 = bm.verts.new((-hw, 0.0, height))
        f = bm.faces.new((v0, v1, v2, v3))
        uv_layer = bm.loops.layers.uv.verify()
        for loop, uv in zip(f.loops, [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]):
            loop[uv_layer].uv = uv
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        obj.rotation_euler = (0.0, 0.0, yaw_rad)

    # Primary front-facing pixel sprite plane + subtle angled cross-plane for 360-degree depth!
    add_card("CardFront", 0.0)
    add_card("CardCross", math.radians(cross_angle_deg))
    export_glb(filename, flip_z=False)


def main():
    build_all_octopath_houses()
    build_canalbrine_stone_bridge()
    build_pixel_tree_glb("tree_emerald.glb", "sprite_tree_oak.png", 4.6, 5.0, 52.0)
    build_pixel_tree_glb("tree_autumn.glb", "sprite_tree_autumn.png", 4.6, 5.0, 52.0)
    build_pixel_tree_glb("tree_pine.glb", "sprite_tree_pine.png", 3.8, 5.6, 55.0)
    build_pixel_tree_glb("bush_cluster.glb", "sprite_bush_flower.png", 2.3, 1.55, 58.0)
    print("ALL OCTOPATH TRAVELER II BUILDINGS, BRIDGE & PIXEL TREES EXPORTED!")


if __name__ == "__main__":
    main()
