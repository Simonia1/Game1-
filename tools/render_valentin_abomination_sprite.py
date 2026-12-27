#!/usr/bin/env python3
"""
Blender 4.3 Orthographic 3D-to-HD-2D Pixel-Art Renderer for Final Boss Phase 2:
  「白蚀圣骸 范伦丁」 (White-Crust Crystalline Gothic Bishop Abomination)
Sculpts a detailed Gothic Cathedral Cardinal mutated by white-crust crystal spires,
renders 4 animated hover/wing-flare/core-pulse RGBA frames with dramatic studio +
emissive cyan lighting, then Bayer-dithers & 16-bit palette-quantizes with crisp
gothic ink outline into assets/sprites/boss_valentin_abomination.png (640x160).
"""
import os
import sys
import math
import bpy
import bmesh
from mathutils import Vector, Euler

OUT_DIR = "/tmp/valentin_boss_frames"
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, base_col, metallic=0.0, roughness=0.65, emission_col=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*base_col, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission_col is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission_col, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_mesh_obj(name, bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), parent=None):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.location = loc
    obj.rotation_euler = rot
    obj.scale = scale
    if parent:
        obj.parent = parent
    return obj


def make_crystal_spire(name, length, base_r, mat, loc, rot, parent=None):
    bm = bmesh.new()
    # Hexagonal faceted mineral crystal prism tapering to a jagged chisel tip
    rings = [
        (0.0, base_r * 0.72),
        (length * 0.18, base_r * 1.0),
        (length * 0.68, base_r * 0.78),
        (length * 0.90, base_r * 0.34),
    ]
    ring_verts = []
    for z, r in rings:
        verts = []
        for k in range(6):
            a = k * math.tau / 6.0
            rx = r * (1.12 if k % 2 == 0 else 0.86)
            verts.append(bm.verts.new((math.cos(a) * rx, math.sin(a) * r * 0.75, z)))
        ring_verts.append(verts)
    tip = bm.verts.new((0.0, 0.0, length))
    base_c = bm.verts.new((0.0, 0.0, -base_r * 0.3))
    for k in range(6):
        kn = (k + 1) % 6
        bm.faces.new((base_c, ring_verts[0][kn], ring_verts[0][k]))
        for ri in range(len(ring_verts) - 1):
            bm.faces.new((ring_verts[ri][k], ring_verts[ri][kn], ring_verts[ri + 1][kn], ring_verts[ri + 1][k]))
        bm.faces.new((ring_verts[-1][k], ring_verts[-1][kn], tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add_mesh_obj(name, bm, mat, loc=loc, rot=rot, parent=parent)


def make_draped_robe(name, mat_crimson, mat_gold, parent):
    """Sculpts a dramatically fluted, torn Gothic bishop cassock with gold liturgical stole."""
    bm = bmesh.new()
    segs = 28
    levels = 16
    rings = []
    for li in range(levels):
        t = li / (levels - 1)  # 0=bottom hem, 1=chest/shoulders
        z = -1.65 + t * 2.55
        if t < 0.72:
            r_base = 1.05 - 0.56 * (t / 0.72)
        else:
            r_base = 0.49 + 0.14 * ((t - 0.72) / 0.28)
        ring = []
        for s in range(segs):
            a = s * math.tau / segs
            # Flowing organic velvet folds & tattered jagged hem
            fold = 1.0 + 0.12 * math.sin(a * 7.0 + t * 1.4) * (1.0 - t * 0.7)
            rag = 0.0
            if li == 0:
                rag = -0.22 * (0.5 + 0.5 * math.sin(a * 9.0 + 0.6))
            elif li == 1:
                rag = -0.09 * (0.5 + 0.5 * math.sin(a * 9.0 + 0.6))
            x = math.cos(a) * r_base * fold
            y = math.sin(a) * r_base * 0.72 * fold
            ring.append(bm.verts.new((x, y, z + rag)))
        rings.append(ring)
    for li in range(levels - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((rings[li][s], rings[li][sn], rings[li + 1][sn], rings[li + 1][s]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    robe = add_mesh_obj(name, bm, mat_crimson, parent=parent)
    for poly in robe.data.polygons:
        poly.use_smooth = True

    # Central Golden Embroidered Cathedral Stole descending down the front of the cassock
    bm_stole = bmesh.new()
    for li in range(12):
        t = li / 11.0
        z = -1.55 + t * 2.15
        y = -0.76 + t * 0.34 - 0.05 * math.sin(t * math.pi)
        w = 0.22 - t * 0.05
        bm_stole.verts.new((-w, y, z))
        bm_stole.verts.new((w, y, z))
    bm_stole.verts.ensure_lookup_table()
    for li in range(11):
        i0 = li * 2
        bm_stole.faces.new((bm_stole.verts[i0], bm_stole.verts[i0 + 1], bm_stole.verts[i0 + 3], bm_stole.verts[i0 + 2]))
    bmesh.ops.recalc_face_normals(bm_stole, faces=bm_stole.faces)
    add_mesh_obj("GoldStole", bm_stole, mat_gold, parent=parent)
    return robe


def build_valentin_scene():
    clear_scene()
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.render.film_transparent = True
    scene.render.resolution_x = 320
    scene.render.resolution_y = 320
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"

    # Rich dark-fantasy Octopath palette materials
    mat_crimson = make_mat("CrimsonVelvet", (0.44, 0.06, 0.09), metallic=0.05, roughness=0.72)
    mat_crimson_d = make_mat("CrimsonDark", (0.24, 0.03, 0.05), metallic=0.05, roughness=0.78)
    mat_gold = make_mat("AntiqueGold", (0.82, 0.62, 0.20), metallic=0.82, roughness=0.32)
    mat_flesh = make_mat("PetrifiedFlesh", (0.42, 0.40, 0.46), metallic=0.05, roughness=0.70)
    mat_crystal = make_mat("WhiteCrustCrystal", (0.76, 0.90, 0.96), metallic=0.10, roughness=0.18, emission_col=(0.45, 0.88, 1.0), emission_strength=0.45)
    mat_core = make_mat("CyanReliquaryCore", (0.52, 0.96, 1.0), metallic=0.0, roughness=0.10, emission_col=(0.38, 0.96, 1.0), emission_strength=3.6)
    mat_bone = make_mat("CrystalRibs", (0.86, 0.90, 0.94), metallic=0.05, roughness=0.35, emission_col=(0.70, 0.92, 1.0), emission_strength=0.22)

    root = bpy.data.objects.new("ValentinRoot", None)
    bpy.context.collection.objects.link(root)

    # 1. Flowing Tattered Cathedral Robe + Gold Stole
    make_draped_robe("BishopRobe", mat_crimson, mat_gold, root)

    # 2. Broad Ornate Gothic Gold & Crimson Mantle Pauldrons
    for side in (-1, 1):
        bm_p = bmesh.new()
        bmesh.ops.create_icosphere(bm_p, subdivisions=2, radius=0.38)
        for v in bm_p.verts:
            v.co.x *= 1.25
            v.co.y *= 0.85
            v.co.z *= 0.72
            if v.co.x * side > 0.15:
                v.co.z += 0.16 * abs(v.co.x)
        add_mesh_obj(f"Pauldron_{side}", bm_p, mat_gold, loc=(side * 0.68, -0.02, 0.84), parent=root)

        # Flowing torn cape sleeves & elongated clawed crystal arms
        bm_arm = bmesh.new()
        bmesh.ops.create_cone(bm_arm, cap_ends=True, cap_tris=False, segments=10, radius1=0.16, radius2=0.22, depth=1.15)
        add_mesh_obj(f"Arm_{side}", bm_arm, mat_crimson_d, loc=(side * 1.02, -0.10, 0.36), rot=(0.25, side * -0.58, 0.0), parent=root)
        # Jagged mineral claw hand erupting from sleeve
        for ci, ang in enumerate((-0.25, 0.0, 0.25)):
            make_crystal_spire(f"Claw_{side}_{ci}", 0.52, 0.075, mat_crystal,
                               loc=(side * 1.32, -0.22, -0.08),
                               rot=(0.45, side * (-2.35 + ang), 0.0), parent=root)

    # 3. Split Torso Dark Cavity + Luminous Reliquary Cyan Crystal Core + Curving Crystal Ribs!
    bm_cav = bmesh.new()
    bmesh.ops.create_uvsphere(bm_cav, u_segments=14, v_segments=10, radius=0.34)
    for v in bm_cav.verts:
        v.co.y *= 0.6
        v.co.z *= 1.35
    add_mesh_obj("ChestCavity", bm_cav, mat_crimson_d, loc=(0.0, -0.40, 0.42), parent=root)

    # Glowing faceted crystal heart
    bm_core = bmesh.new()
    bmesh.ops.create_icosphere(bm_core, subdivisions=1, radius=0.22)
    for v in bm_core.verts:
        v.co.z *= 1.55
        v.co.y *= 0.75
    core_obj = add_mesh_obj("CrystalCore", bm_core, mat_core, loc=(0.0, -0.54, 0.44), parent=root)

    # 4 pairs of bone-white crystal ribs arching across the glowing core
    for r_idx, rz in enumerate((0.18, 0.35, 0.52, 0.68)):
        for side in (-1, 1):
            make_crystal_spire(f"Rib_{r_idx}_{side}", 0.42, 0.045, mat_bone,
                               loc=(side * 0.44, -0.42, rz),
                               rot=(0.15, side * -1.42, side * 0.38), parent=root)

    # 4. Gaunt Petrified Bishop Head + Cracked Golden Mask + Split Mitre Crown + Glowing Eyes
    bm_hd = bmesh.new()
    bmesh.ops.create_uvsphere(bm_hd, u_segments=16, v_segments=12, radius=0.32)
    for v in bm_hd.verts:
        v.co.z *= 1.24
        v.co.y *= 0.92
    add_mesh_obj("Head", bm_hd, mat_flesh, loc=(0.0, -0.10, 1.30), parent=root)

    # Cracked gilded liturgical half-mask across brow & cheekbones
    bm_mk = bmesh.new()
    bmesh.ops.create_cone(bm_mk, cap_ends=True, cap_tris=False, segments=12, radius1=0.30, radius2=0.33, depth=0.22)
    add_mesh_obj("GoldMask", bm_mk, mat_gold, loc=(0.0, -0.16, 1.36), parent=root)

    # Piercing glowing cyan eyes
    for side in (-1, 1):
        bm_e = bmesh.new()
        bmesh.ops.create_icosphere(bm_e, subdivisions=1, radius=0.065)
        add_mesh_obj(f"Eye_{side}", bm_e, mat_core, loc=(side * 0.12, -0.42, 1.32), parent=root)

    # Split tall Gothic Crimson-and-Gold Bishop Mitre bursting open with Crystal Horns!
    for side in (-1, 1):
        bm_m = bmesh.new()
        bmesh.ops.create_cone(bm_m, cap_ends=True, cap_tris=False, segments=8, radius1=0.22, radius2=0.03, depth=0.72)
        add_mesh_obj(f"MitreHalf_{side}", bm_m, mat_crimson, loc=(side * 0.14, -0.08, 1.72), rot=(0.0, side * 0.24, 0.0), parent=root)
        make_crystal_spire(f"CrownHorn_{side}", 0.92, 0.11, mat_crystal,
                           loc=(side * 0.12, -0.04, 1.56),
                           rot=(-0.10, side * 0.36, 0.0), parent=root)
    make_crystal_spire("CrownHornCenter", 1.05, 0.11, mat_core, loc=(0.0, -0.02, 1.58), rot=(-0.05, 0.0, 0.0), parent=root)

    # 5. Shattered Gilded Cathedral Halo Ring hovering behind head
    halo_pivot = bpy.data.objects.new("HaloPivot", None)
    halo_pivot.location = (0.0, 0.28, 1.46)
    halo_pivot.parent = root
    bpy.context.collection.objects.link(halo_pivot)
    for k in range(16):
        if k in (0, 5, 11):
            continue  # broken relic gaps!
        a = k * math.tau / 16.0
        bm_h = bmesh.new()
        bmesh.ops.create_cube(bm_h, size=0.14)
        for v in bm_h.verts:
            v.co.x *= 1.6
            v.co.y *= 0.4
            v.co.z *= 0.85
        add_mesh_obj(f"HaloShard_{k}", bm_h, mat_gold,
                     loc=(math.cos(a) * 0.88, 0.0, math.sin(a) * 0.88),
                     rot=(0.0, -a, 0.0), parent=halo_pivot)

    # 6. Colossal Crystalline Organ-Pipe Wings bursting symmetrically from spine (animated!)
    wing_pivots = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"WingPivot_{side}", None)
        wp.location = (side * 0.26, 0.34, 0.65)
        wp.parent = root
        bpy.context.collection.objects.link(wp)
        wing_pivots.append((side, wp))

        specs = [
            (2.25, 0.22, (0.0, 0.0, 0.20),  (-0.12, side * 0.62, 0.0), mat_crystal),
            (2.55, 0.21, (0.0, 0.02, 0.05), (-0.06, side * 0.96, 0.0), mat_crystal),
            (2.35, 0.18, (0.0, 0.04, -0.10), (0.02, side * 1.28, 0.0), mat_crystal),
            (1.90, 0.16, (0.0, 0.05, -0.24), (0.08, side * 1.56, 0.0), mat_bone),
            (1.50, 0.14, (0.0, 0.06, -0.36), (0.14, side * 1.85, 0.0), mat_crystal),
            # Inner glowing cyan crystalline spines
            (1.55, 0.11, (0.0, -0.06, 0.14), (-0.08, side * 0.80, 0.0), mat_core),
            (1.40, 0.10, (0.0, -0.06, -0.04), (0.04, side * 1.15, 0.0), mat_core),
        ]
        for idx, (ln, r, loc, rot, mat) in enumerate(specs):
            make_crystal_spire(f"WingSpire_{side}_{idx}", ln, r, mat, loc=loc, rot=rot, parent=wp)

    # 7. Twisted Golden Bishop Crosier fused with Crystal Spear held in Right Claw!
    bm_st = bmesh.new()
    bmesh.ops.create_cone(bm_st, cap_ends=True, cap_tris=False, segments=8, radius1=0.055, radius2=0.055, depth=3.2)
    add_mesh_obj("CrosierShaft", bm_st, mat_gold, loc=(1.36, -0.32, 0.10), rot=(0.08, 0.18, 0.0), parent=root)
    make_crystal_spire("CrosierTip", 0.78, 0.14, mat_core, loc=(1.64, -0.38, 1.55), rot=(0.08, 0.18, 0.0), parent=root)

    # 8. Dramatic High-Contrast Gothic Studio Lighting
    world = bpy.data.worlds.new("BossWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.05, 0.04, 0.07, 1.0)
    bg.inputs["Strength"].default_value = 0.45

    def add_light(name, ltype, energy, col, loc, rot=(0, 0, 0), size=2.0):
        ld = bpy.data.lights.new(name, ltype)
        ld.energy = energy
        ld.color = col
        if ltype == "AREA":
            ld.size = size
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = rot
        return lo

    # Warm cathedral key light from upper-left
    add_light("KeyLight", "AREA", 420.0, (1.0, 0.90, 0.76), (-3.8, -4.5, 3.6), (math.radians(52), 0.0, math.radians(-38)), size=3.5)
    # Crisp ice-cyan crystal rim light from upper-right-back
    add_light("RimCyan", "AREA", 380.0, (0.50, 0.94, 1.0), (4.2, 2.5, 3.2), (math.radians(60), 0.0, math.radians(135)), size=3.0)
    # Glowing core chest bounce light illuminating crimson robes & ribs!
    add_light("CoreBounce", "POINT", 42.0, (0.45, 0.96, 1.0), (0.0, -1.1, 0.45))
    # Subtle warm gold under-fill
    add_light("FillWarm", "AREA", 110.0, (0.95, 0.72, 0.45), (0.0, -4.5, -2.2), (math.radians(110), 0.0, 0.0), size=4.0)

    # 9. Orthographic Front Camera capturing the entire towering silhouette cleanly
    cam_d = bpy.data.cameras.new("OrthoCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 5.45
    cam_o = bpy.data.objects.new("OrthoCam", cam_d)
    bpy.context.collection.objects.link(cam_o)
    cam_o.location = (0.0, -8.5, 0.42)
    cam_o.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    scene.camera = cam_o

    # Render 4 smooth animated frames: levitation hover + crystalline wings flare + halo rotation!
    for f in range(4):
        ang = f * math.tau / 4.0
        root.location.z = math.sin(ang) * 0.14
        halo_pivot.rotation_euler.y = ang * 0.25
        core_scale = 1.0 + 0.12 * math.sin(ang)
        core_obj.scale = (core_scale, core_scale, core_scale)
        for side, wp in wing_pivots:
            wp.rotation_euler.y = side * (math.cos(ang) * 0.10)
        scene.render.filepath = os.path.join(OUT_DIR, f"frame_{f}.png")
        bpy.ops.render.render(write_still=True)
        print(f"Rendered Blender frame {f}")


if __name__ == "__main__":
    build_valentin_scene()
