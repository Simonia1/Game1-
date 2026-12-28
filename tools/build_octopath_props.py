#!/usr/bin/env python3
"""
Blender 4.3 Octopath Traveler II Crisp Pixel-Art Props & Blossom Tree Builder:
  1. tree_blossom.glb     — 2.5D crossed-card crisp pixel-art blossom tree (0 blob spheres!)
  2. boulder_cluster.glb  — Chunky flat-shaded faceted mossy pixel boulders
  3. wine_barrel_rack.glb — Crisp oak-stave barrels with forged dark iron bands on timber rack
  4. cargo_crates.glb     — Cross-braced wooden merchant crates with iron corner straps & burlap sacks
  5. market_stall.glb     — Weathered crimson/cream medieval market stall with pixel wooden wares
  6. stall_herb_relic.glb — Weathered forest-sage/cream apothecary stall with dark amber glass jars & herb bundles
  7. stall_fish_port.glb  — Weathered harbor-navy/cream port stall with fish tubs & rope coils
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


def make_mat(name: str, tex_file: str = None, color=(0.5, 0.5, 0.5), roughness=0.86, metallic=0.0, alpha_clip=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if tex_file:
        fp = os.path.join(TEX_DIR, tex_file)
        if os.path.exists(fp):
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(fp, check_existing=True)
            tex.interpolation = "Closest"
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
            if alpha_clip:
                nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
                mat.blend_method = "CLIP"
                mat.alpha_threshold = 0.45
                mat.use_backface_culling = False
            norm_p = fp.replace(".png", "_normal.png")
            if (not alpha_clip) and os.path.exists(norm_p):
                ntex = nt.nodes.new("ShaderNodeTexImage")
                ntex.image = bpy.data.images.load(norm_p, check_existing=True)
                ntex.image.colorspace_settings.name = "Non-Color"
                ntex.interpolation = "Closest"
                nmap = nt.nodes.new("ShaderNodeNormalMap")
                nmap.inputs["Strength"].default_value = 0.55
                nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
                nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
            return mat
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
    return mat


def box_uv(obj, scale=0.45):
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            v = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (v.x * scale, v.y * scale)
            elif ax >= ay:
                loop[uv_layer].uv = (v.y * scale, v.z * scale)
            else:
                loop[uv_layer].uv = (v.x * scale, v.z * scale)
    bm.to_mesh(me)
    bm.free()


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.50):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    box_uv(obj, uv_scale)
    return obj


def add_cyl(name, rad, depth, loc, mat, verts=10, rot=(0, 0, 0), uv_scale=0.55):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=rad, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    box_uv(obj, uv_scale)
    return obj


def export_glb(filename: str, flip_z: bool = False):
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.select_set(True)
    if flip_z:
        for o in bpy.data.objects:
            if o.type == "MESH":
                o.rotation_euler[2] += math.pi
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT_DIR, filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"Exported {filename}")


def build_tree_blossom():
    clear_scene()
    mat = make_mat("tree_foliage_blossom", "sprite_tree_blossom.png", roughness=0.92, alpha_clip=True)
    w, h = 5.4, 5.8
    for idx, ang in enumerate([0.0, 56.0, -56.0]):
        mesh = bpy.data.meshes.new(f"BlossomCard_{idx}")
        bm = bmesh.new()
        hw = w * 0.5
        v0 = bm.verts.new((-hw, 0.0, 0.0))
        v1 = bm.verts.new((hw, 0.0, 0.0))
        v2 = bm.verts.new((hw, 0.0, h))
        v3 = bm.verts.new((-hw, 0.0, h))
        f = bm.faces.new((v0, v1, v2, v3))
        uv = bm.loops.layers.uv.verify()
        for loop, coord in zip(f.loops, [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]):
            loop[uv].uv = coord
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"BlossomCard_{idx}", mesh)
        bpy.context.collection.objects.link(obj)
        obj.rotation_euler = (0.0, 0.0, math.radians(ang))
        obj.data.materials.append(mat)
    export_glb("tree_blossom.glb", flip_z=False)


def build_boulder_cluster():
    """Crisp low-poly faceted mossy boulder cluster matching HD-2D reference pixel density!"""
    clear_scene()
    m_rock = make_mat("boulder_rock_moss", "rock_natural.png", roughness=0.92)
    m_moss = make_mat("boulder_moss_cap", "grass_twilight.png", roughness=0.95)
    rocks = [
        ((0.0, 0.0, 0.65), (1.15, 0.95, 1.08), (0.12, -0.08, 0.4), 1),
        ((-0.92, 0.42, 0.34), (0.62, 0.58, 0.54), (-0.15, 0.20, 1.1), 1),
        ((0.85, -0.35, 0.28), (0.50, 0.48, 0.42), (0.10, 0.14, -0.6), 1),
    ]
    for i, (loc, sc, rot, sub) in enumerate(rocks):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1.0, location=loc)
        obj = bpy.context.active_object
        obj.name = f"Boulder_{i}"
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        for v in bm.verts:
            # Flatten bottom slightly and add organic facet chiseling
            h = math.sin(v.co.x * 5.3 + i * 2.1) * math.cos(v.co.y * 4.7 - i) * 0.14
            v.co.x = v.co.x * sc[0] * (1.0 + h)
            v.co.y = v.co.y * sc[1] * (1.0 - h * 0.6)
            v.co.z = max(-loc[2] + 0.02, v.co.z * sc[2] * (1.0 + h * 0.5))
        for f in bm.faces:
            f.smooth = False  # Crisp flat-shaded facets!
        bm.to_mesh(obj.data)
        bm.free()
        obj.rotation_euler = rot
        obj.data.materials.append(m_rock)
        box_uv(obj, 0.42)
    # Subtle mossy cap tuft on main boulder top
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.42, location=(0.05, -0.04, 1.56))
    mc = bpy.context.active_object
    mc.scale = (1.1, 0.9, 0.25)
    bpy.ops.object.transform_apply(scale=True)
    mc.data.materials.append(m_moss)
    box_uv(mc, 0.65)
    export_glb("boulder_cluster.glb", flip_z=False)


def build_barrel(prefix, loc, rot, m_wood, m_iron):
    """Crisp Octopath pixel-art bulged oak barrel with 2 forged dark iron hoops."""
    r_mid = 0.42
    h = 0.92
    mesh = bpy.data.meshes.new(f"{prefix}_body")
    bm = bmesh.new()
    segs = 10
    rings = [(-h * 0.5, r_mid * 0.84), (-h * 0.22, r_mid * 0.98), (h * 0.22, r_mid * 0.98), (h * 0.5, r_mid * 0.84)]
    ring_verts = []
    for rz, rr in rings:
        rv = []
        for s in range(segs):
            a = 2.0 * math.pi * s / segs
            rv.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, rz)))
        ring_verts.append(rv)
    for ri in range(len(ring_verts) - 1):
        for s in range(segs):
            ns = (s + 1) % segs
            bm.faces.new((ring_verts[ri][s], ring_verts[ri][ns], ring_verts[ri + 1][ns], ring_verts[ri + 1][s]))
    bm.faces.new(list(reversed(ring_verts[0])))
    bm.faces.new(ring_verts[-1])
    for f in bm.faces:
        f.smooth = False
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(f"{prefix}_body", mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(m_wood)
    box_uv(obj, 0.78)
    # Two dark forged iron hoops
    for hz in [-h * 0.26, h * 0.26]:
        hp = add_cyl(f"{prefix}_hoop_{hz:.2f}", r_mid * 0.995, 0.08, (0, 0, hz), m_iron, verts=10)
        hp.parent = obj
        # Apply parent transform before export cleanly by setting world position
        hp.parent = None
        from mathutils import Euler, Vector
        e = Euler(rot)
        hp.location = Vector(loc) + (e.to_matrix() @ Vector((0, 0, hz)))
        hp.rotation_euler = rot


def build_wine_barrel_rack():
    clear_scene()
    m_wood = make_mat("barrel_oak_wood", "wood_planks.png", roughness=0.86)
    m_beam = make_mat("rack_dark_timber", color=(0.22, 0.15, 0.09), roughness=0.88)
    m_iron = make_mat("forged_iron_hoop", color=(0.14, 0.14, 0.16), roughness=0.45, metallic=0.65)
    # Timber floor cradle
    add_box("RackBaseL", (1.65, 0.16, 0.16), (0.0, -0.32, 0.08), m_beam, uv_scale=0.6)
    add_box("RackBaseR", (1.65, 0.16, 0.16), (0.0, 0.32, 0.08), m_beam, uv_scale=0.6)
    # 2 horizontal wine barrels on cradle + 1 upright barrel alongside
    build_barrel("BarrelH1", (-0.42, 0.0, 0.56), (math.pi * 0.5, 0.0, 0.0), m_wood, m_iron)
    build_barrel("BarrelH2", (0.44, 0.0, 0.56), (math.pi * 0.5, 0.0, 0.0), m_wood, m_iron)
    build_barrel("BarrelUp", (1.18, 0.22, 0.46), (0.0, 0.0, 0.3), m_wood, m_iron)
    export_glb("wine_barrel_rack.glb", flip_z=False)


def build_crate(prefix, size, loc, rot_z, m_wood, m_beam, m_iron):
    sx, sy, sz = size
    add_box(f"{prefix}_core", (sx * 0.92, sy * 0.92, sz * 0.92), loc, m_wood, (0, 0, rot_z), uv_scale=0.72)
    # Thick outer wooden frame posts & top/bottom rails so silhouette pops like pixel art!
    from mathutils import Euler, Vector
    e = Euler((0, 0, rot_z))
    c = Vector(loc)
    for dx in (-sx * 0.46, sx * 0.46):
        for dy in (-sy * 0.46, sy * 0.46):
            p = c + (e.to_matrix() @ Vector((dx, dy, 0.0)))
            add_box(f"{prefix}_post", (0.10, 0.10, sz), p, m_beam, (0, 0, rot_z), uv_scale=0.6)
    for dz in (-sz * 0.45, sz * 0.45):
        for dy in (-sy * 0.46, sy * 0.46):
            p = c + (e.to_matrix() @ Vector((0.0, dy, dz)))
            add_box(f"{prefix}_railx", (sx, 0.09, 0.10), p, m_beam, (0, 0, rot_z), uv_scale=0.6)
        for dx in (-sx * 0.46, sx * 0.46):
            p = c + (e.to_matrix() @ Vector((dx, 0.0, dz)))
            add_box(f"{prefix}_raily", (0.09, sy, 0.10), p, m_beam, (0, 0, rot_z), uv_scale=0.6)
    # Iron top lid straps
    for dx in (-sx * 0.26, sx * 0.26):
        p = c + (e.to_matrix() @ Vector((dx, 0.0, sz * 0.49)))
        add_box(f"{prefix}_strap", (0.07, sy * 0.96, 0.04), p, m_iron, (0, 0, rot_z))


def build_cargo_crates():
    clear_scene()
    m_wood = make_mat("crate_oak_wood", "wood_planks.png", roughness=0.86)
    m_beam = make_mat("crate_trim_beam", color=(0.24, 0.16, 0.10), roughness=0.88)
    m_iron = make_mat("crate_iron_strap", color=(0.14, 0.14, 0.16), roughness=0.45, metallic=0.65)
    m_sack = make_mat("burlap_sack", "roof_thatch.png", roughness=0.95)
    build_crate("CrateBig", (1.15, 1.05, 1.02), (-0.42, -0.10, 0.51), 0.08, m_wood, m_beam, m_iron)
    build_crate("CrateMed", (0.86, 0.84, 0.78), (0.66, 0.08, 0.39), -0.22, m_wood, m_beam, m_iron)
    build_crate("CrateTop", (0.72, 0.70, 0.66), (-0.36, -0.06, 1.35), 0.32, m_wood, m_beam, m_iron)
    # Plump tied burlap grain sack leaning on crates
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.40, location=(0.25, 0.68, 0.34))
    sk = bpy.context.active_object
    sk.scale = (1.05, 0.78, 0.92)
    bpy.ops.object.transform_apply(scale=True)
    sk.data.materials.append(m_sack)
    box_uv(sk, 0.8)
    export_glb("cargo_crates.glb", flip_z=False)


def build_octopath_stall(filename, stripe_col_a, stripe_col_b, variant):
    clear_scene()
    m_wood = make_mat("stall_wood_planks", "wood_planks.png", roughness=0.86)
    m_beam = make_mat("stall_dark_beam", color=(0.22, 0.15, 0.09), roughness=0.88)
    m_iron = make_mat("stall_iron", color=(0.14, 0.14, 0.16), roughness=0.45, metallic=0.65)
    m_cl_a = make_mat("stall_awning_a", color=stripe_col_a, roughness=0.92)
    m_cl_b = make_mat("stall_awning_b", color=stripe_col_b, roughness=0.92)
    m_sack = make_mat("stall_burlap", "roof_thatch.png", roughness=0.95)
    m_amber = make_mat("amber_bottle", color=(0.42, 0.24, 0.10), roughness=0.30, metallic=0.05)
    m_emerald = make_mat("emerald_bottle", color=(0.14, 0.32, 0.20), roughness=0.30, metallic=0.05)
    m_herb = make_mat("dried_herbs", "grass_twilight.png", roughness=0.94)
    m_fish = make_mat("silver_fish", color=(0.48, 0.56, 0.64), roughness=0.38, metallic=0.35)
    m_bread = make_mat("loaf_crust", color=(0.56, 0.38, 0.20), roughness=0.88)

    # Sturdy merchant timber counter + skirting boards
    add_box("CounterCore", (2.68, 1.12, 0.86), (0.0, 0.0, 0.43), m_wood, uv_scale=0.65)
    add_box("CounterTop", (2.86, 1.28, 0.10), (0.0, 0.0, 0.90), m_beam, uv_scale=0.60)
    # Corner support posts & roof cross-beams
    for px in (-1.30, 1.30):
        add_box("PostF", (0.14, 0.14, 2.20), (px, 0.52, 1.10), m_beam, uv_scale=0.55)
        add_box("PostB", (0.14, 0.14, 2.55), (px, -0.52, 1.275), m_beam, uv_scale=0.55)
    add_box("TopBeamF", (2.86, 0.12, 0.12), (0.0, 0.52, 2.18), m_beam)
    add_box("TopBeamB", (2.86, 0.12, 0.12), (0.0, -0.52, 2.52), m_beam)

    # Sloped weathered striped medieval awning + scalloped front valance
    n_stripes = 7
    sw = 2.94 / n_stripes
    for i in range(n_stripes):
        sx = -1.47 + (i + 0.5) * sw
        mat_s = m_cl_a if i % 2 == 0 else m_cl_b
        add_box(f"Awning_{i}", (sw + 0.01, 1.65, 0.08), (sx, 0.06, 2.38), mat_s, rot=(math.radians(17.0), 0.0, 0.0))
        add_box(f"Valance_{i}", (sw + 0.01, 0.06, 0.24), (sx, 0.82, 2.04), mat_s)

    # Side display barrel / crate next to stall
    build_barrel("SideBarrel", (-1.68, 0.15, 0.42), (0.0, 0.0, 0.2), m_wood, m_iron)

    # Variant-specific authentic pixel-medieval goods on counter (ZERO neon plastic!)
    if variant == "market":
        # Two angled wooden display boxes with crusty loaves & apples + burlap sack
        for bx in (-0.68, 0.52):
            add_box("Tray", (0.95, 0.68, 0.14), (bx, 0.02, 1.02), m_beam, rot=(math.radians(10), 0, 0))
        for lx in (-0.95, -0.68, -0.40):
            add_box("Loaf", (0.20, 0.34, 0.14), (lx, 0.04, 1.14), m_bread, rot=(math.radians(10), 0, 0.15))
        for cx in (0.28, 0.54, 0.80):
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.14, location=(cx, 0.04, 1.12))
            ob = bpy.context.active_object
            ob.data.materials.append(m_sack)
            box_uv(ob, 0.8)
    elif variant == "herb":
        # Dark amber & forest-green apothecary glass bottles + dried herb bundles + mortar box
        add_box("HerbBox", (1.05, 0.64, 0.18), (-0.58, 0.0, 1.04), m_beam)
        add_box("HerbMat", (0.92, 0.52, 0.14), (-0.58, 0.0, 1.14), m_herb, uv_scale=0.9)
        for bi, (bx, h_b, mat_b) in enumerate([
            (0.28, 0.34, m_amber), (0.48, 0.26, m_emerald),
            (0.68, 0.38, m_amber), (0.90, 0.28, m_emerald),
        ]):
            add_cyl(f"Bottle_{bi}", 0.075, h_b, (bx, 0.06, 0.95 + h_b * 0.5), mat_b, verts=8)
            add_cyl(f"Neck_{bi}", 0.032, 0.10, (bx, 0.06, 0.95 + h_b + 0.04), mat_b, verts=6)
        # Hanging dried herb bunches from front awning beam!
        for hx in (-0.85, -0.35, 0.35, 0.85):
            add_cyl("HangHerb", 0.09, 0.36, (hx, 0.44, 1.94), m_herb, verts=6)
    elif variant == "fish":
        # Two wooden fish crates with silver fish & coiled harbor rope
        for fx in (-0.65, 0.55):
            add_box("FishBox", (1.02, 0.72, 0.22), (fx, 0.02, 1.06), m_wood, rot=(math.radians(8), 0, 0))
            for i in range(3):
                add_box("Fish", (0.22, 0.48, 0.08), (fx - 0.26 + i * 0.26, 0.04, 1.18), m_fish, rot=(0.12, 0, 0.18 * (i - 1)))
        add_cyl("RopeCoil", 0.26, 0.16, (1.58, 0.22, 0.08), m_sack, verts=10)

    export_glb(filename, flip_z=True)


def main():
    build_tree_blossom()
    build_boulder_cluster()
    build_wine_barrel_rack()
    build_cargo_crates()
    # Authentic weathered Octopath Traveler II muted medieval linen awning tones
    build_octopath_stall("market_stall.glb", (0.46, 0.16, 0.14), (0.76, 0.70, 0.58), "market")
    build_octopath_stall("stall_herb_relic.glb", (0.18, 0.32, 0.22), (0.74, 0.69, 0.56), "herb")
    build_octopath_stall("stall_fish_port.glb", (0.16, 0.24, 0.38), (0.74, 0.70, 0.60), "fish")
    print("ALL OCTOPATH PROPS & BLOSSOM TREE BUILT!")


if __name__ == "__main__":
    main()
