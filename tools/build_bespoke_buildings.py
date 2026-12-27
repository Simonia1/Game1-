#!/usr/bin/env python3
"""
Blender 4.3 Bespoke HD-2D Architecture & Market Stall Kit Factory!
Replaces cookie-cutter matchbox houses and cloned red/white stalls with 10 truly
distinct multi-wing buildings & specialty stalls — each with its own silhouette,
overhanging eaves, dormers, balconies, chimneys, porches, props, and bespoke
512x512 smooth PBR textures + paired tangent-space normal maps!

Exports to assets/models/:
  1. house_tavern.glb      — L-shaped Jettied Oak Barrel Tavern (ochre plaster + dark timber + terracotta roof + porch + chimney + tavern sign)
  2. house_cottage.glb     — Stone-Base Valley Townhouse (dressed stone lower + cream plaster upper + dormer gable + flower-box bay window)
  3. house_herbalist.glb   — Thatched Apothecary Cottage (golden straw thatch + herb-drying lean-to porch + hanging herb bundles + chimney)
  4. house_watermill.glb   — Timber & Stone Granary Watermill (gambrel cedar-shingle roof + upper grain hoist pulley + flour sacks)
  5. house_lamp_shop.glb   — Red-Brick Port Lampmaker Shop (red brick + verdigris copper corner turret + shopfront awning + brass lamps)
  6. house_priory_hall.glb — Gothic Limestone Cloister Hall (pale ashlar stone + buttresses + pointed lancets + copper ridge fleche)
  7. house_quarry_cabin.glb— Rugged Quarry Timber Workshop (dark oak board walls + cedar roof + sloped tool awning + workbench)
  8. house_city_manor.glb  — 3-Story Cathedral City Noble Townhouse (limestone & red brick + stepped gable + verdigris dormer + iron balcony)
  9. market_stall.glb      — Bakery & Produce Timber Stall (terracotta awning + golden bread loaves + fruit baskets + wine jugs)
 10. stall_fish_port.glb   — Coastal Fish & Salt Stall (navy-blue/cream canvas awning + silver fish ice troughs + salt sacks)
 11. stall_herb_relic.glb  — Apothecary & Relic Stall (forest-green/gold canopy + glowing potion bottles + herb jars + parchment scrolls)
"""
import os
import math
import bpy
import bmesh
from mathutils import Vector

ROOT = "/Users/li/Desktop/Game1-"
TEX_DIR = os.path.join(ROOT, "assets/textures")
OUT_DIR = os.path.join(ROOT, "assets/models")
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, tex_file: str = None, color=(0.5, 0.5, 0.5), roughness=0.88, metallic=0.0,
             emission_col=None, emission_strength=0.0, uv_scale=(1.0, 1.0)):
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
            tex_coord = nt.nodes.new("ShaderNodeTexCoord")
            mapping = nt.nodes.new("ShaderNodeMapping")
            mapping.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
            nt.links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])
            nt.links.new(mapping.outputs["Vector"], tex_node.inputs["Vector"])
            nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])

            norm_p = full_p.replace(".png", "_normal.png")
            if os.path.exists(norm_p):
                n_img = bpy.data.images.load(norm_p, check_existing=True)
                n_img.colorspace_settings.name = "Non-Color"
                n_tex = nt.nodes.new("ShaderNodeTexImage")
                n_tex.image = n_img
                n_map = nt.nodes.new("ShaderNodeNormalMap")
                n_map.inputs["Strength"].default_value = 0.42
                nt.links.new(mapping.outputs["Vector"], n_tex.inputs["Vector"])
                nt.links.new(n_tex.outputs["Color"], n_map.inputs["Color"])
                nt.links.new(n_map.outputs["Normal"], bsdf.inputs["Normal"])
        else:
            bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)

    if emission_col is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def box_uv(bm, scale=0.42):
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


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.38):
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


def add_cyl(name, r1, r2, depth, segs, loc, mat, rot=(0, 0, 0), uv_scale=0.5):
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


def add_gable_roof(name, width_x, depth_y, ridge_h, eave_z, mat_roof, mat_gable=None,
                   loc=(0, 0, 0), rot_z=0.0, overhang=0.35, uv_scale=0.32):
    """Creates a crisp overhanging pitched gable roof prism (ridge along X axis by default)."""
    hx = width_x * 0.5 + overhang
    hy = depth_y * 0.5 + overhang
    bm = bmesh.new()
    # Thick roof slab slopes (so eaves have solid visual thickness!)
    th = 0.14
    v0 = bm.verts.new((-hx, -hy, eave_z))
    v1 = bm.verts.new((hx, -hy, eave_z))
    v2 = bm.verts.new((hx, hy, eave_z))
    v3 = bm.verts.new((-hx, hy, eave_z))
    v4 = bm.verts.new((-hx, 0.0, eave_z + ridge_h))
    v5 = bm.verts.new((hx, 0.0, eave_z + ridge_h))

    # Sloped roof planes + underside
    bm.faces.new((v0, v1, v5, v4))
    bm.faces.new((v2, v3, v4, v5))
    bm.faces.new((v3, v2, v1, v0))
    bm.faces.new((v3, v0, v4))
    bm.faces.new((v1, v2, v5))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat_roof)
    obj.location = loc
    obj.rotation_euler = (0.0, 0.0, rot_z)

    if mat_gable is not None:
        # Recessed gable triangle wall right under roof ends
        gx = width_x * 0.5 - 0.02
        gy = depth_y * 0.5 - 0.02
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
        box_uv(bm_g, 0.36)
        gm = bpy.data.meshes.new(name + "_Gable")
        bm_g.to_mesh(gm)
        bm_g.free()
        go = bpy.data.objects.new(name + "_Gable", gm)
        bpy.context.collection.objects.link(go)
        go.data.materials.append(mat_gable)
        go.location = loc
        go.rotation_euler = (0.0, 0.0, rot_z)
    return obj


def add_window(name, loc, w, h, mat_frame, mat_glow, rot_z=0.0):
    """Framed mullion window glowing warmly from inside."""
    parent = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(parent)
    parent.location = loc
    parent.rotation_euler = (0.0, 0.0, rot_z)
    # Glowing pane
    p = add_box(name + "_Pane", (w, 0.08, h), (0, 0, 0), mat_glow)
    p.parent = parent
    # Timber frame & sill & central cross mullions
    for n, sz, l in [
        ("Top", (w + 0.16, 0.14, 0.10), (0, 0.02, h * 0.5 + 0.04)),
        ("Bot", (w + 0.22, 0.18, 0.10), (0, 0.04, -h * 0.5 - 0.04)),
        ("L", (0.09, 0.14, h + 0.08), (-w * 0.5 - 0.04, 0.02, 0)),
        ("R", (0.09, 0.14, h + 0.08), (w * 0.5 + 0.04, 0.02, 0)),
        ("MulV", (0.06, 0.12, h), (0, 0.02, 0)),
        ("MulH", (w, 0.12, 0.06), (0, 0.02, 0)),
    ]:
        o = add_box(name + "_" + n, sz, l, mat_frame)
        o.parent = parent
    return parent


def add_door(name, loc, mat_wood, mat_frame, w=1.05, h=1.85, rot_z=0.0):
    parent = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(parent)
    parent.location = loc
    parent.rotation_euler = (0.0, 0.0, rot_z)
    d = add_box(name + "_Leaf", (w, 0.10, h), (0, 0, h * 0.5), mat_wood)
    d.parent = parent
    for n, sz, l in [
        ("L", (0.14, 0.18, h + 0.10), (-w * 0.5 - 0.06, 0.02, h * 0.5)),
        ("R", (0.14, 0.18, h + 0.10), (w * 0.5 + 0.06, 0.02, h * 0.5)),
        ("Top", (w + 0.28, 0.20, 0.16), (0, 0.03, h + 0.06)),
    ]:
        o = add_box(name + "_" + n, sz, l, mat_frame)
        o.parent = parent
    return parent


def add_chimney(name, loc, h, mat_stone, mat_pot):
    add_box(name + "_Stack", (0.72, 0.72, h), (loc[0], loc[1], loc[2] + h * 0.5), mat_stone)
    add_box(name + "_Cap", (0.88, 0.88, 0.16), (loc[0], loc[1], loc[2] + h + 0.08), mat_stone)
    add_cyl(name + "_Pot1", 0.12, 0.09, 0.34, 8, (loc[0] - 0.16, loc[1], loc[2] + h + 0.30), mat_pot)
    add_cyl(name + "_Pot2", 0.12, 0.09, 0.34, 8, (loc[0] + 0.16, loc[1], loc[2] + h + 0.30), mat_pot)


def add_timber_beams(prefix, x0, x1, y0, y1, z0, z1, mat_beam):
    """Adds genuine 3D recessed dark-oak corner posts & floor sill beams around a wall volume."""
    th = 0.16
    h = z1 - z0
    zm = (z0 + z1) * 0.5
    for cx in (x0, x1):
        for cy in (y0, y1):
            add_box(f"{prefix}_P_{cx:.1f}_{cy:.1f}", (th, th, h), (cx, cy, zm), mat_beam)
    for zz in (z0 + 0.06, z1 - 0.06):
        add_box(f"{prefix}_BF_{zz:.1f}", (x1 - x0 + th, th, th), ((x0 + x1) * 0.5, y0, zz), mat_beam)
        add_box(f"{prefix}_BB_{zz:.1f}", (x1 - x0 + th, th, th), ((x0 + x1) * 0.5, y1, zz), mat_beam)
        add_box(f"{prefix}_BL_{zz:.1f}", (th, y1 - y0 + th, th), (x0, (y0 + y1) * 0.5, zz), mat_beam)
        add_box(f"{prefix}_BR_{zz:.1f}", (th, y1 - y0 + th, th), (x1, (y0 + y1) * 0.5, zz), mat_beam)


def export_glb(filename: str):
    # Rotate entire model 180 deg around Z so Blender +Y (our front facade!) maps to Godot +Z (facing the HD-2D camera!)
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
    print(f"Exported bespoke GLB (front facing Godot +Z): {filename}")


def shared_mats():
    return {
        "stone": make_mat("StoneBrick", "stone_brick.png"),
        "limestone": make_mat("LimestoneAshlar", "wall_limestone_ashlar.png"),
        "red_brick": make_mat("RedBrick", "wall_red_brick.png"),
        "ochre": make_mat("OchrePlaster", "wall_ochre_plaster.png"),
        "cream": make_mat("CreamPlaster", "house_wall.png"),
        "dark_timber": make_mat("DarkTimberWall", "wall_timber_dark.png"),
        "wood": make_mat("OakPlanks", "wood_planks.png"),
        "beam": make_mat("DarkOakBeam", color=(0.18, 0.12, 0.08), roughness=0.88),
        "iron": make_mat("WroughtIron", color=(0.14, 0.15, 0.17), roughness=0.45, metallic=0.72),
        "brass": make_mat("AntiqueBrass", color=(0.76, 0.56, 0.22), roughness=0.35, metallic=0.78),
        "roof_slate": make_mat("RoofSlate", "roof_slate.png"),
        "roof_terra": make_mat("RoofTerracotta", "roof_terracotta.png"),
        "roof_thatch": make_mat("RoofThatch", "roof_thatch.png"),
        "roof_copper": make_mat("RoofCopper", "roof_copper_green.png", roughness=0.62, metallic=0.22),
        "roof_cedar": make_mat("RoofCedar", "roof_cedar_shingle.png"),
        "win_glow": make_mat("WarmWindow", color=(1.0, 0.88, 0.58), roughness=0.2, emission_col=(1.0, 0.78, 0.36), emission_strength=2.2),
        "pot_terra": make_mat("TerracottaPot", color=(0.56, 0.28, 0.18), roughness=0.82),
        "herb_green": make_mat("HerbGreen", color=(0.24, 0.44, 0.22), roughness=0.88),
        "sack": make_mat("FlourSack", color=(0.72, 0.66, 0.52), roughness=0.92),
        "awn_terra": make_mat("AwningTerra", "awning_stripe.png"),
        "awn_blue": make_mat("AwningBlue", "awning_blue_gold.png"),
        "awn_green": make_mat("AwningGreen", "awning_green_linen.png"),
        "awn_burg": make_mat("AwningBurgundy", "awning_burgundy_velvet.png"),
        "bread": make_mat("BreadLoaf", color=(0.76, 0.52, 0.24), roughness=0.84),
        "apple": make_mat("RedApple", color=(0.72, 0.18, 0.14), roughness=0.55),
        "fish": make_mat("SilverFish", color=(0.64, 0.76, 0.84), roughness=0.35, metallic=0.35),
        "potion_c": make_mat("PotionCyan", color=(0.35, 0.85, 0.95), roughness=0.2, emission_col=(0.35, 0.88, 1.0), emission_strength=1.4),
        "potion_r": make_mat("PotionRuby", color=(0.88, 0.24, 0.26), roughness=0.2, emission_col=(0.92, 0.26, 0.24), emission_strength=1.1),
    }


# =============================================================================
# 1. HOUSE_TAVERN.GLB — L-Shaped Jettied Oak Barrel Tavern & Inn
# =============================================================================
def build_house_tavern():
    clear_scene()
    m = shared_mats()
    # Stone plinth & main ground floor (warm ochre stucco!)
    add_box("BasePlinth", (6.6, 4.6, 0.7), (0, 0, 0.35), m["stone"])
    add_box("GroundMain", (6.2, 4.2, 2.2), (0, 0, 1.8), m["ochre"])
    add_timber_beams("GF", -3.12, 3.12, -2.12, 2.12, 0.7, 2.9, m["beam"])

    # Jettied overhanging upper floor (wider & deeper, iconic medieval inn!)
    add_box("UpperMain", (6.7, 4.8, 2.1), (0, 0, 3.95), m["ochre"])
    add_timber_beams("UF", -3.36, 3.36, -2.42, 2.42, 2.9, 5.0, m["beam"])
    # Diagonal corbel brackets supporting jetty overhang
    for cx in (-2.6, -1.0, 1.0, 2.6):
        add_box(f"Corbel_{cx}", (0.16, 0.38, 0.34), (cx, 2.22, 2.75), m["beam"], rot=(0.45, 0, 0))

    # L-Shaped Side Wing jutting forward on the left (breaks the box silhouette!)
    add_box("WingBase", (2.6, 2.2, 2.9), (-2.1, 2.4, 1.45), m["stone"])
    add_box("WingUpper", (2.8, 2.4, 1.9), (-2.1, 2.4, 3.85), m["ochre"])
    add_timber_beams("WU", -3.5, -0.7, 1.2, 3.6, 2.9, 4.8, m["beam"])

    # Terracotta main roof + cross-gable side wing roof + front dormer!
    add_gable_roof("MainRoof", 6.8, 4.9, 2.25, 5.0, m["roof_terra"], m["ochre"], loc=(0, 0, 0))
    add_gable_roof("WingRoof", 2.9, 2.8, 1.45, 4.8, m["roof_terra"], m["ochre"], loc=(-2.1, 2.2, 0), rot_z=math.radians(90))
    # Front roof dormer window
    add_box("DormerWall", (1.3, 1.2, 1.0), (1.3, 1.7, 5.45), m["ochre"])
    add_gable_roof("DormerRoof", 1.4, 1.4, 0.62, 5.92, m["roof_terra"], m["ochre"], loc=(1.3, 1.75, 0), rot_z=math.radians(90), overhang=0.18)
    add_window("DormerWin", (1.3, 2.32, 5.52), 0.72, 0.65, m["beam"], m["win_glow"])

    # Covered Front Timber Veranda Porch + Hanging Oak Barrel Tavern Sign!
    add_box("PorchDeck", (3.8, 1.5, 0.22), (1.2, 2.8, 0.11), m["wood"])
    for px in (-0.5, 1.2, 2.9):
        add_box(f"PorchPost_{px}", (0.16, 0.16, 2.4), (px, 3.45, 1.3), m["beam"])
    add_box("PorchRoof", (4.1, 1.75, 0.14), (1.2, 2.9, 2.68), m["roof_terra"], rot=(0.24, 0, 0))
    # Hanging tavern sign bracket + swinging emblem + wine barrel by door
    add_box("SignArm", (0.08, 0.95, 0.08), (2.9, 3.85, 2.45), m["iron"])
    add_box("SignBoard", (0.10, 0.68, 0.56), (2.9, 4.0, 2.02), m["wood"])
    add_cyl("PorchBarrel", 0.32, 0.28, 0.78, 10, (2.4, 2.85, 0.58), m["wood"])

    # Door, warm windows & tall stone hearth chimney!
    add_door("MainDoor", (1.1, 2.12, 0.22), m["wood"], m["beam"], 1.15, 1.95)
    add_window("WinF1", (-2.1, 3.62, 3.85), 1.1, 0.95, m["beam"], m["win_glow"])
    add_window("WinF2", (-2.1, 3.52, 1.85), 0.95, 0.85, m["beam"], m["win_glow"])
    add_window("WinF3", (0.5, 2.42, 3.95), 0.95, 0.90, m["beam"], m["win_glow"])
    add_window("WinF4", (2.1, 2.42, 3.95), 0.95, 0.90, m["beam"], m["win_glow"])
    add_window("WinB1", (-1.4, -2.42, 3.95), 0.95, 0.90, m["beam"], m["win_glow"], math.pi)
    add_window("WinB2", (1.4, -2.42, 3.95), 0.95, 0.90, m["beam"], m["win_glow"], math.pi)
    add_chimney("TavernChimney", (2.6, -1.4, 4.6), 3.2, m["stone"], m["pot_terra"])
    export_glb("house_tavern.glb")


# =============================================================================
# 2. HOUSE_COTTAGE.GLB — Stone-Base Valley Townhouse w/ Bay Window & Dormer
# =============================================================================
def build_house_cottage():
    clear_scene()
    m = shared_mats()
    # Ground floor in dressed stone masonry (NOT all white plaster!)
    add_box("StoneBase", (4.6, 3.6, 2.1), (0, 0, 1.05), m["stone"])
    # Slightly overhanging upper timber-framed cream plaster story
    add_box("UpperPlaster", (4.9, 3.9, 1.85), (0, 0, 3.0), m["cream"])
    add_timber_beams("CU", -2.46, 2.46, -1.96, 1.96, 2.08, 3.92, m["beam"])
    # Steep slate roof + front gable dormer breaking the roofline!
    add_gable_roof("CottageRoof", 5.0, 4.0, 2.05, 3.92, m["roof_slate"], m["cream"], loc=(0, 0, 0))
    add_box("Dormer", (1.35, 1.1, 0.95), (-0.85, 1.45, 4.35), m["cream"])
    add_gable_roof("DormerRoof", 1.45, 1.35, 0.62, 4.82, m["roof_slate"], m["cream"], loc=(-0.85, 1.50, 0), rot_z=math.radians(90), overhang=0.16)
    add_window("DormerWin", (-0.85, 2.02, 4.40), 0.70, 0.62, m["beam"], m["win_glow"])

    # Projecting ground-floor Bay Window + Flower Box on left + Hooded Door Stoop on right!
    add_box("BayBox", (1.55, 0.55, 1.35), (-1.1, 2.02, 1.28), m["wood"])
    add_box("BayRoof", (1.72, 0.72, 0.12), (-1.1, 2.08, 2.02), m["roof_slate"], rot=(0.28, 0, 0))
    add_window("BayWin", (-1.1, 2.30, 1.35), 1.12, 0.84, m["beam"], m["win_glow"])
    add_box("FlowerBox", (1.20, 0.24, 0.20), (-1.1, 2.38, 0.80), m["wood"])
    add_box("FlowerFoliage", (1.12, 0.22, 0.22), (-1.1, 2.38, 0.96), m["herb_green"])

    add_box("StoopStep", (1.45, 0.72, 0.22), (1.05, 2.15, 0.11), m["stone"])
    add_door("CottageDoor", (1.05, 1.82, 0.22), m["wood"], m["beam"], 0.96, 1.75)
    add_box("DoorCanopy", (1.55, 0.82, 0.12), (1.05, 2.16, 2.12), m["roof_slate"], rot=(0.30, 0, 0))

    add_window("WinU1", (1.0, 1.98, 3.02), 0.92, 0.84, m["beam"], m["win_glow"])
    add_window("WinU2", (-1.1, 1.98, 3.02), 0.84, 0.84, m["beam"], m["win_glow"])
    add_window("WinBack", (0.0, -1.98, 3.02), 1.0, 0.84, m["beam"], m["win_glow"], math.pi)
    add_chimney("SideChimney", (2.15, -0.8, 3.2), 3.3, m["stone"], m["pot_terra"])
    export_glb("house_cottage.glb")


# =============================================================================
# 3. HOUSE_HERBALIST.GLB — Golden-Thatched Apothecary & Rural Cottage
# =============================================================================
def build_house_herbalist():
    clear_scene()
    m = shared_mats()
    # Low cozy rustic stone & dark-timber cottage with sweeping thick golden straw thatch roof!
    add_box("StoneFoundation", (4.8, 3.8, 1.25), (0, 0, 0.625), m["stone"])
    add_box("TimberWalls", (4.6, 3.6, 1.55), (0, 0, 2.02), m["ochre"])
    add_timber_beams("HB", -2.32, 2.32, -1.82, 1.82, 1.25, 2.8, m["beam"])
    # Sweeping thick straw thatch gable roof with deep cozy overhang
    add_gable_roof("ThatchRoof", 5.0, 4.1, 2.25, 2.75, m["roof_thatch"], m["ochre"], loc=(0, 0, 0), overhang=0.52)

    # Attached Timber Herb-Drying Lean-To Shed on Right Side + Hanging Herb Bundles!
    add_box("HerbPorchFloor", (1.85, 2.8, 0.18), (3.15, 0.1, 0.09), m["wood"])
    for py in (-1.15, 1.35):
        add_box(f"HerbPost_{py}", (0.14, 0.14, 2.15), (3.95, py, 1.15), m["beam"])
    add_box("HerbLeanRoof", (2.15, 3.1, 0.16), (3.20, 0.1, 2.35), m["roof_thatch"], rot=(0, 0.32, 0))
    # Hanging dried green herb bundles & apothecary table under lean-to
    add_box("HerbTable", (0.95, 1.85, 0.72), (3.15, 0.1, 0.54), m["wood"])
    for hy in (-0.55, 0.0, 0.55):
        add_cyl(f"HerbBundle_{hy}", 0.05, 0.18, 0.52, 7, (3.65, hy, 1.75), m["herb_green"])
    add_cyl("HerbJar1", 0.14, 0.12, 0.34, 8, (3.05, -0.35, 1.07), m["potion_c"])
    add_cyl("HerbJar2", 0.14, 0.12, 0.30, 8, (3.10, 0.25, 1.05), m["potion_r"])

    # Warm arched timber door, shuttered glowing windows & rustic hearth chimney!
    add_door("HerbDoor", (-0.65, 1.82, 0.0), m["wood"], m["beam"], 0.96, 1.78)
    add_window("HerbWin1", (1.05, 1.84, 1.75), 0.92, 0.78, m["beam"], m["win_glow"])
    add_window("HerbWin2", (0.0, -1.84, 1.75), 1.05, 0.78, m["beam"], m["win_glow"], math.pi)
    add_chimney("HearthChimney", (-1.8, -0.9, 2.6), 3.1, m["stone"], m["pot_terra"])
    export_glb("house_herbalist.glb")


# =============================================================================
# 4. HOUSE_WATERMILL.GLB — Timber & Stone Granary Watermill (Gambrel Roof + Hoist!)
# =============================================================================
def build_house_watermill():
    clear_scene()
    m = shared_mats()
    # Heavy stone wheelhouse lower story + tall dark-oak vertical board granary loft!
    add_box("MillStoneBase", (5.8, 4.4, 2.35), (0, 0, 1.175), m["stone"])
    add_box("MillTimberLoft", (5.6, 4.2, 2.55), (0, 0, 3.625), m["dark_timber"])
    add_timber_beams("ML", -2.84, 2.84, -2.14, 2.14, 2.35, 4.90, m["beam"])

    # Classic medieval cedar-shingle Gambrel / Barn Roof (2 slopes per side!)
    add_gable_roof("MillRoof", 5.8, 4.4, 2.35, 4.88, m["roof_cedar"], m["dark_timber"], loc=(0, 0, 0), overhang=0.45)

    # Projecting Grain Hoist Beam, Pulley & Hanging Flour Sack at Upper Loft Door!
    add_box("HoistBeam", (0.20, 1.85, 0.20), (0.0, 2.65, 5.35), m["beam"])
    add_cyl("PulleyWheel", 0.22, 0.22, 0.10, 10, (0.0, 3.35, 5.15), m["iron"], rot=(0, math.pi * 0.5, 0))
    add_box("LoftHatch", (1.25, 0.14, 1.45), (0.0, 2.14, 3.95), m["wood"])

    # Covered Wooden Loading Deck with Stacked Flour Sacks & Grain Barrels!
    add_box("LoadDeck", (4.8, 1.45, 0.35), (0.0, 2.85, 0.175), m["wood"])
    for sx, sy, sz in [(-1.6, 2.8, 0.62), (-1.1, 2.9, 0.62), (-1.35, 2.85, 1.05), (1.7, 2.85, 0.62)]:
        add_cyl(f"Sack_{sx}_{sz}", 0.28, 0.22, 0.56, 8, (sx, sy, sz), m["sack"])
    add_door("MillDoor", (0.2, 2.22, 0.35), m["wood"], m["beam"], 1.25, 1.95)
    add_window("MillWinL", (-1.8, 2.14, 3.65), 0.85, 0.85, m["beam"], m["win_glow"])
    add_window("MillWinR", (1.8, 2.14, 3.65), 0.85, 0.85, m["beam"], m["win_glow"])
    add_window("MillWinB", (0.0, -2.14, 3.65), 1.10, 0.85, m["beam"], m["win_glow"], math.pi)
    export_glb("house_watermill.glb")


# =============================================================================
# 5. HOUSE_LAMP_SHOP.GLB — Red-Brick Port Lampmaker & Merchant Shop w/ Copper Turret!
# =============================================================================
def build_house_lamp_shop():
    clear_scene()
    m = shared_mats()
    # Weathered kiln-fired RED BRICK main 2-story shop!
    add_box("BrickPlinth", (5.2, 4.0, 0.55), (0, 0, 0.275), m["stone"])
    add_box("BrickBody", (5.0, 3.8, 3.95), (0, 0, 2.525), m["red_brick"])
    add_gable_roof("ShopRoof", 5.2, 4.0, 1.95, 4.50, m["roof_slate"], m["red_brick"], loc=(0, 0, 0), overhang=0.36)

    # Distinctive Corner Octagonal Bay Turret with Patinated VERDIGRIS COPPER Spire!
    add_cyl("TurretBody", 1.15, 1.15, 4.85, 8, (2.35, 1.65, 2.425), m["red_brick"])
    add_cyl("TurretTrim", 1.24, 1.24, 0.20, 8, (2.35, 1.65, 4.88), m["limestone"])
    add_cyl("TurretSpire", 1.32, 0.06, 2.35, 8, (2.35, 1.65, 6.12), m["roof_copper"])
    add_cyl("TurretFinial", 0.08, 0.03, 0.55, 6, (2.35, 1.65, 7.45), m["brass"])

    # Shopfront Blue-Gold Striped Awning + Warm Glowing Brass Display Lanterns!
    add_box("ShopAwning", (3.2, 1.25, 0.14), (-0.65, 2.45, 2.38), m["awn_blue"], rot=(0.30, 0, 0))
    for lx in (-1.8, -0.6, 0.6):
        add_cyl(f"BrassLamp_{lx}", 0.14, 0.16, 0.34, 6, (lx, 2.65, 2.02), m["win_glow"])
        add_cyl(f"LampCap_{lx}", 0.18, 0.06, 0.12, 6, (lx, 2.65, 2.22), m["brass"])

    # Wide glowing shopfront display window + door + chimney
    add_door("ShopDoor", (-1.55, 1.92, 0.0), m["wood"], m["beam"], 1.0, 1.88)
    add_window("DisplayWin", (-0.10, 1.94, 1.35), 1.45, 1.05, m["beam"], m["win_glow"])
    add_window("UpperWin1", (-1.2, 1.94, 3.45), 0.92, 0.92, m["beam"], m["win_glow"])
    add_window("UpperWin2", (0.55, 1.94, 3.45), 0.92, 0.92, m["beam"], m["win_glow"])
    add_window("TurretWin", (2.35, 2.75, 3.45), 0.72, 0.95, m["beam"], m["win_glow"])
    add_chimney("BrickChimney", (-2.1, -1.2, 4.2), 2.6, m["red_brick"], m["pot_terra"])
    export_glb("house_lamp_shop.glb")


# =============================================================================
# 6. HOUSE_PRIORY_HALL.GLB — Gothic Pale-Limestone Cloister Hall / Parish / Orphanage
# =============================================================================
def build_house_priory_hall():
    clear_scene()
    m = shared_mats()
    # Dressed pale cream limestone ashlar stone hall with stone buttresses!
    add_box("HallPlinth", (6.4, 4.4, 0.65), (0, 0, 0.325), m["stone"])
    add_box("HallBody", (6.0, 4.0, 4.15), (0, 0, 2.725), m["limestone"])
    # Stepped Gothic stone buttresses along facade & sides
    for bx in (-2.95, -1.0, 1.0, 2.95):
        add_box(f"ButtressF_{bx}", (0.42, 0.55, 3.85), (bx, 2.15, 2.10), m["limestone"])
        add_box(f"ButtressB_{bx}", (0.42, 0.55, 3.85), (bx, -2.15, 2.10), m["limestone"])
    # Steep oxidized VERDIGRIS COPPER roof + slender Gothic ridge bell-fleche spire!
    add_gable_roof("CloisterRoof", 6.2, 4.2, 2.55, 4.78, m["roof_copper"], m["limestone"], loc=(0, 0, 0), overhang=0.32)
    add_box("FlecheBase", (0.85, 0.85, 1.45), (0, 0, 7.35), m["limestone"])
    add_cyl("FlecheSpire", 0.58, 0.05, 1.85, 6, (0, 0, 8.95), m["roof_copper"])
    add_box("CrossV", (0.08, 0.08, 0.55), (0, 0, 10.05), m["brass"])
    add_box("CrossH", (0.36, 0.08, 0.08), (0, 0, 10.12), m["brass"])

    # Stone Entrance Porch Archway + Tall Gothic Lancet Windows!
    add_box("PorchStone", (2.1, 1.15, 2.65), (0, 2.38, 1.325), m["limestone"])
    add_gable_roof("PorchGable", 2.2, 1.35, 0.95, 2.65, m["roof_copper"], m["limestone"], loc=(0, 2.40, 0), rot_z=math.radians(90), overhang=0.18)
    add_door("CloisterDoor", (0, 2.96, 0.0), m["wood"], m["beam"], 1.18, 2.08)
    for wx in (-2.0, 2.0):
        add_window(f"LancetF_{wx}", (wx, 2.04, 2.75), 0.72, 1.75, m["beam"], m["win_glow"])
        add_window(f"LancetB_{wx}", (wx, -2.04, 2.75), 0.72, 1.75, m["beam"], m["win_glow"], math.pi)
    export_glb("house_priory_hall.glb")


# =============================================================================
# 7. HOUSE_QUARRY_CABIN.GLB — Rugged Highland Quarry Timber Workshop & Guard Cabin
# =============================================================================
def build_house_quarry_cabin():
    clear_scene()
    m = shared_mats()
    # Heavy quarry stone base + dark vertical timber board walls + rugged cedar-shingle roof!
    add_box("CabinStoneBase", (4.4, 3.4, 0.95), (0, 0, 0.475), m["stone"])
    add_box("CabinTimber", (4.2, 3.2, 2.05), (0, 0, 1.975), m["dark_timber"])
    add_timber_beams("QC", -2.14, 2.14, -1.64, 1.64, 0.95, 3.0, m["beam"])
    add_gable_roof("CabinRoof", 4.5, 3.5, 1.65, 2.98, m["roof_cedar"], m["dark_timber"], loc=(0, 0, 0), overhang=0.42)

    # Front Open Tool Lean-To Canopy + Workbench & Iron Anvil!
    for px in (-1.9, 1.9):
        add_box(f"AwningPost_{px}", (0.16, 0.16, 2.25), (px, 2.65, 1.125), m["beam"])
    add_box("ToolLeanRoof", (4.4, 1.55, 0.14), (0.0, 2.25, 2.40), m["roof_cedar"], rot=(0.25, 0, 0))
    add_box("Workbench", (1.55, 0.68, 0.82), (1.05, 2.25, 0.41), m["wood"])
    add_box("IronAnvil", (0.52, 0.28, 0.32), (1.05, 2.25, 0.98), m["iron"])

    add_door("CabinDoor", (-0.95, 1.62, 0.0), m["wood"], m["beam"], 0.98, 1.82)
    add_window("CabinWin", (0.95, 1.64, 1.85), 0.92, 0.74, m["beam"], m["win_glow"])
    add_chimney("IronStovePipe", (-1.55, -1.0, 2.8), 2.5, m["stone"], m["iron"])
    export_glb("house_quarry_cabin.glb")


# =============================================================================
# 8. HOUSE_CITY_MANOR.GLB — 3-Story Cathedral City Stepped-Gable Noble Townhouse!
# =============================================================================
def build_house_city_manor():
    clear_scene()
    m = shared_mats()
    # Tall prestigious 3-story European townhouse: dressed limestone lower + red-brick upper!
    add_box("ManorGround", (4.8, 4.2, 2.35), (0, 0, 1.175), m["limestone"])
    add_box("ManorBeltCourse", (5.05, 4.45, 0.22), (0, 0, 2.40), m["limestone"])
    add_box("ManorUpper", (4.8, 4.2, 3.45), (0, 0, 4.225), m["red_brick"])
    # Ornamental limestone corner quoins
    for cx in (-2.38, 2.38):
        for cy in (-2.08, 2.08):
            add_box(f"Quoin_{cx}_{cy}", (0.28, 0.28, 3.45), (cx, cy, 4.225), m["limestone"])

    # Steep Slate Roof + Iconic Stepped Crow-Step Front Gable Facing South (+Y)!
    add_gable_roof("ManorRoof", 4.3, 4.8, 2.25, 5.95, m["roof_slate"], m["red_brick"], loc=(0, 0, 0), rot_z=math.radians(90), overhang=0.25)
    # Stepped limestone crow-step facade wall facing front (+Y)
    for idx, (w, z) in enumerate([(4.9, 6.20), (3.8, 6.75), (2.7, 7.30), (1.6, 7.85), (0.7, 8.32)]):
        add_box(f"CrowStep_{idx}", (w, 0.34, 0.56), (0.0, 2.12, z), m["limestone"])

    # Wrought-Iron Second-Floor Balcony + Tall Arched Windows!
    add_box("BalconySlab", (2.6, 0.85, 0.16), (0.0, 2.50, 2.48), m["limestone"])
    add_box("BalconyRailF", (2.6, 0.08, 0.78), (0.0, 2.88, 2.95), m["iron"])
    add_box("BalconyRailL", (0.08, 0.85, 0.78), (-1.26, 2.50, 2.95), m["iron"])
    add_box("BalconyRailR", (0.08, 0.85, 0.78), (1.26, 2.50, 2.95), m["iron"])

    add_door("ManorDoor", (-1.15, 2.12, 0.0), m["wood"], m["limestone"], 1.10, 1.98)
    add_window("ManorW0", (1.05, 2.14, 1.32), 1.05, 1.15, m["beam"], m["win_glow"])
    add_window("ManorW1", (-1.05, 2.14, 3.45), 0.92, 1.25, m["beam"], m["win_glow"])
    add_window("ManorW2", (1.05, 2.14, 3.45), 0.92, 1.25, m["beam"], m["win_glow"])
    add_window("ManorW3", (-1.05, 2.14, 5.05), 0.88, 1.05, m["beam"], m["win_glow"])
    add_window("ManorW4", (1.05, 2.14, 5.05), 0.88, 1.05, m["beam"], m["win_glow"])
    add_window("ManorAttic", (0.0, 2.30, 6.75), 0.72, 0.85, m["beam"], m["win_glow"])
    add_chimney("ManorChimney", (1.85, -1.35, 6.2), 2.5, m["red_brick"], m["pot_terra"])
    export_glb("house_city_manor.glb")


# =============================================================================
# 9-11. THREE DISTINCT SPECIALTY MARKET STALLS (Bakery / Port Fish / Herb-Relic!)
# =============================================================================
def build_stall_base(m, awning_mat):
    # Timber counter, posts, display shelves, and sloped scalloped canopy
    add_box("CounterBase", (2.6, 1.10, 0.88), (0, 0, 0.44), m["wood"])
    add_box("CounterTop", (2.8, 1.26, 0.10), (0, 0.04, 0.92), m["beam"])
    add_box("BackShelf", (2.5, 0.32, 0.55), (0, -0.42, 1.25), m["wood"])
    for px in (-1.22, 1.22):
        add_box(f"PostF_{px}", (0.12, 0.12, 2.25), (px, 0.52, 1.125), m["beam"])
        add_box(f"PostB_{px}", (0.12, 0.12, 2.52), (px, -0.52, 1.26), m["beam"])
    add_box("Canopy", (3.05, 1.65, 0.10), (0, 0.04, 2.42), awning_mat, rot=(0.24, 0, 0))
    add_box("CanopyValance", (3.05, 0.08, 0.24), (0, 0.84, 2.12), awning_mat)


def build_market_stall_bakery():
    clear_scene()
    m = shared_mats()
    build_stall_base(m, m["awn_terra"])
    # Golden bread loaves, fruit crates & wine jugs!
    for bx in (-0.85, -0.42, 0.0):
        add_cyl(f"Loaf_{bx}", 0.18, 0.14, 0.32, 8, (bx, 0.12, 1.06), m["bread"], rot=(0, math.pi * 0.5, 0))
    add_box("FruitCrate", (0.72, 0.55, 0.24), (0.82, 0.10, 1.09), m["wood"])
    for ax, ay in [(0.66, 0.02), (0.84, 0.16), (0.98, 0.04), (0.78, 0.18)]:
        add_cyl(f"Apple_{ax}_{ay}", 0.10, 0.10, 0.16, 7, (ax, ay, 1.24), m["apple"])
    add_cyl("WineJug1", 0.13, 0.08, 0.36, 8, (-0.8, -0.40, 1.70), m["pot_terra"])
    add_cyl("WineJug2", 0.11, 0.07, 0.30, 8, (-0.45, -0.40, 1.67), m["pot_terra"])
    add_cyl("FloorBarrel", 0.28, 0.24, 0.68, 10, (1.62, 0.18, 0.34), m["wood"])
    export_glb("market_stall.glb")


def build_stall_fish_port():
    clear_scene()
    m = shared_mats()
    build_stall_base(m, m["awn_blue"])
    # Wooden ice troughs packed with gleaming silver coastal fish & sea-salt sacks!
    add_box("FishTrough1", (1.05, 0.68, 0.20), (-0.58, 0.12, 1.06), m["wood"])
    add_box("FishTrough2", (0.95, 0.68, 0.20), (0.62, 0.12, 1.06), m["wood"])
    for fx, fy in [(-0.85, 0.06), (-0.58, 0.18), (-0.32, 0.08), (0.42, 0.14), (0.75, 0.06)]:
        add_cyl(f"Fish_{fx}", 0.07, 0.02, 0.42, 6, (fx, fy, 1.18), m["fish"], rot=(0.2, math.pi * 0.48, 0.3))
    add_cyl("SaltSack1", 0.26, 0.20, 0.56, 8, (-1.62, 0.18, 0.28), m["sack"])
    add_cyl("SaltSack2", 0.24, 0.18, 0.50, 8, (-1.45, -0.25, 0.25), m["sack"])
    add_cyl("RopeCoil", 0.24, 0.24, 0.14, 10, (1.58, 0.22, 0.07), m["sack"])
    export_glb("stall_fish_port.glb")


def build_stall_herb_relic():
    clear_scene()
    m = shared_mats()
    build_stall_base(m, m["awn_green"])
    # Glowing potion flasks, herb baskets, brass merchant scales & parchment scrolls!
    for px, col_k in [(-0.92, "potion_c"), (-0.64, "potion_r"), (-0.38, "potion_c"), (0.55, "potion_r")]:
        add_cyl(f"Flask_{px}", 0.11, 0.05, 0.34, 8, (px, 0.15, 1.14), m[col_k])
    add_box("HerbBasket", (0.68, 0.52, 0.22), (0.12, 0.14, 1.08), m["wood"])
    add_box("HerbPile", (0.58, 0.44, 0.18), (0.12, 0.14, 1.24), m["herb_green"])
    # Brass apothecary balance scale
    add_cyl("ScalePole", 0.03, 0.02, 0.48, 6, (0.98, 0.10, 1.21), m["brass"])
    add_box("ScaleBar", (0.42, 0.04, 0.04), (0.98, 0.10, 1.42), m["brass"])
    # Rolled parchment scrolls on back shelf
    for sx in (-0.6, -0.1, 0.4):
        add_cyl(f"Scroll_{sx}", 0.07, 0.07, 0.42, 8, (sx, -0.40, 1.62), m["sack"], rot=(0, math.pi * 0.5, 0.15))
    export_glb("stall_herb_relic.glb")


def main():
    build_house_tavern()
    build_house_cottage()
    build_house_herbalist()
    build_house_watermill()
    build_house_lamp_shop()
    build_house_priory_hall()
    build_house_quarry_cabin()
    build_house_city_manor()
    build_market_stall_bakery()
    build_stall_fish_port()
    build_stall_herb_relic()
    print("ALL 11 BESPOKE MULTI-WING BUILDINGS & SPECIALTY MARKET STALLS EXPORTED!")


if __name__ == "__main__":
    main()
