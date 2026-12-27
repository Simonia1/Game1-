#!/usr/bin/env python3
"""
Blender 4.3 Full 360-Degree Distant Alpine Valley & Foothills Panorama Builder (V2 Natural)!
Exports assets/models/distant_valley_panorama.glb:
  - Continuous 360-degree rolling forested foothills (R = 112m .. 168m, H = 6m .. 15m)
  - Graceful layered distant mountain range (R = 162m .. 255m, H = 16m .. 31m) — seals the
    entire 360-degree horizon cleanly while leaving the upper 30% of the sky wide open for
    vivid blue sky, fluffy sunlit clouds, and the soaring twin spires of the Rose Abbey!
  - ZERO toy cones! Only natural rolling wooded ridges, faceted mountain peaks, and grounded
    distant storytelling landmarks (Southern Ruined Stone Aqueduct, Eastern Headland Lighthouse,
    Western Quarry Watch-Bastion, Northern Highland Watchtower).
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


def make_mat(name: str, color=(0.3, 0.4, 0.3), tex_file: str = None, roughness=0.95):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    if tex_file:
        full_p = os.path.join(TEX_DIR, tex_file)
        if os.path.exists(full_p):
            img = bpy.data.images.load(full_p, check_existing=True)
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = img
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            mix.inputs["B"].default_value = (*color, 1.0)
            nt.links.new(tn.outputs["Color"], mix.inputs["A"])
            nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
            return mat
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    return mat


def box_uv(bm, scale=0.05):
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


def build_ring_terrain(name, r_inner, r_mid, r_outer, segs, height_fn, mat, uv_scale=0.04, smooth=True):
    bm = bmesh.new()
    rings_r = [
        r_inner,
        r_inner + (r_mid - r_inner) * 0.45,
        r_mid,
        r_mid + (r_outer - r_mid) * 0.52,
        r_outer,
    ]
    rings_v = []
    for ri, r in enumerate(rings_r):
        ring = []
        for s in range(segs):
            a = s * math.tau / segs
            x = math.cos(a) * r
            y = math.sin(a) * r
            if ri == 0 or ri == len(rings_r) - 1:
                z = -5.0
            else:
                prof = 0.60 if ri == 1 else (1.0 if ri == 2 else 0.70)
                z = height_fn(a, ri) * prof
            ring.append(bm.verts.new((x, y, z)))
        rings_v.append(ring)

    for ri in range(len(rings_v) - 1):
        for s in range(segs):
            sn = (s + 1) % segs
            f = bm.faces.new((rings_v[ri][s], rings_v[ri][sn], rings_v[ri + 1][sn], rings_v[ri + 1][s]))
            f.smooth = smooth

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv(bm, uv_scale)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_box(name, size, loc, mat, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
    box_uv(bm, 0.14)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def add_cyl(name, r1, r2, depth, segs, loc, mat):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
    box_uv(bm, 0.14)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.location = loc
    return obj


def build_distant_panorama():
    clear_scene()
    m_foothill = make_mat("DistantFoothillForest", (0.64, 0.74, 0.56), "grass_natural.png", 0.96)
    m_mountain = make_mat("DistantAlpineRock", (0.56, 0.64, 0.74), "rock_natural.png", 0.95)
    m_stone = make_mat("DistantRuinsStone", (0.76, 0.74, 0.70), "stone_brick.png", 0.92)
    m_roof = make_mat("DistantLandmarkRoof", (0.34, 0.48, 0.46), roughness=0.84)

    # 1. Inner Rolling Forested Foothills Ring (R = 108m .. 168m, gentle natural 6m..15m hills!)
    def foothill_h(a, ri):
        # Gentle valley opening toward the East sea estuary & behind the Rose Abbey so spires pierce the sky!
        east_dip = 1.0 - 0.45 * math.exp(-((math.sin(a)) ** 2) * 8.0) * (1.0 if math.cos(a) > 0 else 0.0)
        wave = (
            9.5
            + 3.6 * math.sin(3.0 * a + 0.5)
            + 2.5 * math.cos(5.0 * a - 1.2)
            + 1.6 * math.sin(9.0 * a + 2.1)
            + 1.0 * math.cos(14.0 * a)
        )
        return max(4.5, wave * east_dip)

    build_ring_terrain("InnerFoothillsRing", 108.0, 134.0, 172.0, 112, foothill_h, m_foothill, uv_scale=0.05, smooth=True)

    # 2. Outer Scenic Alpine Mountain Range (R = 158m .. 260m, graceful 16m..31m silhouette leaving sky wide open!)
    def mountain_h(a, ri):
        east_pass = 1.0 - 0.42 * math.exp(-((math.sin(a)) ** 2) * 10.0) * (1.0 if math.cos(a) > 0 else 0.0)
        # Subtle scenic saddle right behind the North-East Rose Abbey so its twin spires soar cleanly against the blue sky & clouds!
        abbey_saddle = 1.0 - 0.34 * math.exp(-((a - 1.28) ** 2) * 4.5)
        peaks = (
            18.5
            + 6.8 * abs(math.sin(2.5 * a + 0.4))
            + 4.5 * math.cos(4.0 * a - 0.8)
            + 3.6 * abs(math.sin(7.0 * a + 1.7))
            + 2.0 * math.sin(11.0 * a - 0.3)
        )
        return max(10.0, peaks * east_pass * abbey_saddle)

    build_ring_terrain("OuterAlpineRange", 156.0, 202.0, 265.0, 128, mountain_h, m_mountain, uv_scale=0.032, smooth=True)

    # 3. Grounded Distant Architectural Storytelling Landmarks on the Surrounding Ridges!
    # (A) Southern Ridge: Ancient Ruined Stone Aqueduct Arches (visible when cover rotates to look South!)
    aq_y = -124.0
    for idx in range(7):
        ax = -30.0 + idx * 10.0
        add_box(f"AqueductPier_{idx}", (2.4, 3.0, 13.0), (ax, aq_y, 9.5), m_stone)
        if idx < 6:
            add_box(f"AqueductSpan_{idx}", (10.2, 2.6, 2.8), (ax + 5.0, aq_y, 15.8), m_stone)

    # (B) Far-East Headland Lighthouse overlooking the Greywater River mouth (visible looking East!)
    add_cyl("EastLighthouseShaft", 3.2, 2.0, 18.0, 10, (-136.0, -18.0, 14.5), m_stone)
    add_cyl("EastLighthouseCap", 2.5, 0.2, 4.4, 8, (-136.0, -18.0, 25.5), m_roof)

    # (C) Far-West White Stone Quarry Watch-Bastion perched on the western ridge!
    add_box("WestQuarryKeep", (7.5, 7.5, 14.0), (134.0, 22.0, 15.5), m_stone)
    add_cyl("WestQuarrySpire", 5.2, 0.3, 6.8, 4, (134.0, 22.0, 25.8), m_roof)

    # (D) Far-North-West Distant Hilltop Watchtower!
    add_cyl("NWWatchSpire", 2.8, 2.2, 15.0, 8, (88.0, 118.0, 16.0), m_stone)
    add_cyl("NWWatchRoof", 3.0, 0.2, 5.6, 8, (88.0, 118.0, 26.2), m_roof)

    # Rotate 180 deg around Z for standard Godot alignment
    pivot = bpy.data.objects.new("ExportFlipRoot", None)
    bpy.context.collection.objects.link(pivot)
    for obj in list(bpy.context.collection.objects):
        if obj != pivot and obj.parent is None:
            obj.parent = pivot
    pivot.rotation_euler = (0.0, 0.0, math.pi)
    bpy.context.view_layer.update()

    out_p = os.path.join(OUT_DIR, "distant_valley_panorama.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_p,
        export_format="GLB",
        export_materials="EXPORT",
        export_normals=True,
        export_texcoords=True,
    )
    print(f"Exported V2 Natural 360-Degree Distant Valley Panorama: {out_p}")


if __name__ == "__main__":
    build_distant_panorama()
