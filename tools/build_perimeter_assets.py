import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Matrix, Euler

OUT_DIR = "/Users/li/Desktop/Game1-/assets/models"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, tex_file=None, base_color=(0.5, 0.5, 0.5, 1.0), roughness=0.95):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Specular IOR Level"].default_value = 0.05
    if tex_file:
        path = os.path.join(TEX_DIR, tex_file)
        if os.path.exists(path):
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(path)
            tex.interpolation = "Closest"
            links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            bsdf.inputs["Base Color"].default_value = base_color
    else:
        bsdf.inputs["Base Color"].default_value = base_color
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def apply_box_uv(mesh, scale=0.35):
    bm = bmesh.new()
    bm.from_mesh(mesh)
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
    bm.to_mesh(mesh)
    bm.free()


def add_rock_mass(name, size, loc, mat, seed=1, rot=(0, 0, 0), uv_scale=0.22):
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        nx = v.co.x
        ny = v.co.y
        nz = v.co.z
        # Flatten bottom so it sits firmly in ground, slightly terrace top
        if nz < -0.35:
            nz = -0.5
        elif nz > 0.45:
            nz = 0.45 + (nz - 0.45) * 0.45
        jitter = 0.82 + rng.random() * 0.34
        v.co = Vector((nx * sx * 0.5 * jitter, ny * sy * 0.5 * jitter, (nz + 0.5) * sz * jitter))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    apply_box_uv(mesh, uv_scale)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.40):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    bmesh.ops.scale(bm, vec=(sx, sy, sz), verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    apply_box_uv(mesh, uv_scale)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def add_cyl(name, r, h, loc, mat, rot=(0, 0, 0), segs=10, uv_scale=0.40):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r, radius2=r * 0.92, depth=h)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    apply_box_uv(mesh, uv_scale)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported {path}")


def build_cliff_bluff():
    """Massive 18m x 9m stepped mossy limestone cliff / mountain foothill wall for natural map borders."""
    clear_scene()
    rock = make_mat("CliffRock", "rock_natural.png", (0.42, 0.41, 0.39, 1.0), 0.96)
    moss = make_mat("CliffMoss", "grass_twilight.png", (0.24, 0.34, 0.20, 1.0), 0.96)
    # Main stepped cliff body (3 overlapping faceted crags)
    add_rock_mass("CliffMain", (16.5, 9.5, 9.2), (0.0, 0.0, -0.4), rock, seed=101, uv_scale=0.18)
    add_rock_mass("CliffLeft", (10.5, 8.2, 6.8), (-6.8, 0.8, -0.4), rock, seed=202, uv_scale=0.20)
    add_rock_mass("CliffRight", (11.0, 8.0, 7.4), (6.6, -0.6, -0.4), rock, seed=303, uv_scale=0.20)
    # Mossy grass caps perched on cliff shelves
    add_rock_mass("MossCap1", (12.0, 6.2, 1.4), (0.0, 0.2, 7.4), moss, seed=404, uv_scale=0.24)
    add_rock_mass("MossCap2", (7.4, 5.4, 1.1), (-6.8, 1.0, 5.5), moss, seed=505, uv_scale=0.24)
    add_rock_mass("MossCap3", (7.8, 5.4, 1.2), (6.6, -0.5, 6.0), moss, seed=606, uv_scale=0.24)
    export_glb("cliff_bluff.glb")


def build_boulder_cluster():
    """Organic roadside & riverbank mossy boulders to soften road edges & forest verges."""
    clear_scene()
    rock = make_mat("BoulderRock", "rock_natural.png", (0.45, 0.44, 0.41, 1.0), 0.95)
    moss = make_mat("BoulderMoss", "grass_twilight.png", (0.25, 0.36, 0.22, 1.0), 0.96)
    add_rock_mass("BoulderA", (2.6, 2.1, 1.65), (0.0, 0.0, -0.1), rock, seed=11, uv_scale=0.35)
    add_rock_mass("BoulderB", (1.6, 1.4, 1.05), (1.35, 0.55, -0.08), rock, seed=22, uv_scale=0.40)
    add_rock_mass("BoulderC", (1.2, 1.1, 0.72), (-1.15, 0.65, -0.05), rock, seed=33, uv_scale=0.42)
    add_rock_mass("BoulderMossCap", (1.7, 1.3, 0.36), (0.05, 0.0, 1.28), moss, seed=44, uv_scale=0.38)
    export_glb("boulder_cluster.glb")


def build_sluice_dam():
    """The 200-year-old stone mill dam & iron floodgate spanning East Greywater River (creates silt bend!)."""
    clear_scene()
    stone = make_mat("DamStone", "stone_brick.png", (0.46, 0.45, 0.42, 1.0), 0.95)
    wood = make_mat("DamWood", "wood_planks.png", (0.36, 0.25, 0.16, 1.0), 0.94)
    iron = make_mat("DamIron", None, (0.16, 0.16, 0.18, 1.0), 0.78)
    # Thick masonry dam buttresses spanning Z = -4.2..+4.2 (8.4m across river!)
    add_box("PierNorth", (2.6, 2.2, 4.4), (0.0, 3.8, 1.2), stone, uv_scale=0.38)
    add_box("PierMid", (2.4, 1.4, 4.0), (0.0, 0.0, 1.0), stone, uv_scale=0.38)
    add_box("PierSouth", (2.6, 2.2, 4.4), (0.0, -3.8, 1.2), stone, uv_scale=0.38)
    # Stone walkway beam across the top of the sluice dam
    add_box("TopBridge", (2.2, 9.8, 0.45), (0.0, 0.0, 3.05), stone, uv_scale=0.40)
    # Twin heavy timber-and-iron vertical floodgates
    for y_gate in (-1.9, 1.9):
        add_box(f"GateWood_{y_gate}", (0.32, 2.3, 2.6), (0.0, y_gate, 0.8), wood, uv_scale=0.45)
        for z_bar in (0.1, 0.9, 1.7):
            add_box(f"GateIron_{y_gate}_{z_bar}", (0.38, 2.36, 0.14), (0.0, y_gate, z_bar), iron)
        add_cyl(f"Screw_{y_gate}", 0.09, 2.2, (0.0, y_gate, 3.8), iron, segs=8)
        add_cyl(f"Wheel_{y_gate}", 0.55, 0.10, (0.0, y_gate, 4.7), iron, segs=12)
    export_glb("sluice_dam.glb")


def build_timber_road_gate():
    """Rustic wooden frontier checkpoint gate with hanging iron chain blocking mountain/port borders."""
    clear_scene()
    wood = make_mat("GateWood", "wood_planks.png", (0.38, 0.26, 0.16, 1.0), 0.94)
    stone = make_mat("GateStone", "stone_brick.png", (0.48, 0.46, 0.42, 1.0), 0.95)
    iron = make_mat("GateIron", None, (0.15, 0.15, 0.17, 1.0), 0.78)
    # Twin stone-footed timber watch posts
    for side in (-3.2, 3.2):
        add_box(f"Base_{side}", (1.1, 1.1, 1.0), (side, 0.0, 0.5), stone)
        add_cyl(f"Post_{side}", 0.24, 4.2, (side, 0.0, 2.1), wood, segs=8)
    # Overhead crossbar + angled roof eaves
    add_box("CrossBeam", (7.4, 0.34, 0.38), (0.0, 0.0, 3.9), wood)
    add_box("RoofBeam", (7.8, 1.1, 0.18), (0.0, 0.0, 4.22), wood)
    # Heavy wooden barrier bar & iron chain across road
    add_box("BarrierLog", (6.2, 0.22, 0.24), (0.0, 0.0, 1.15), wood)
    add_box("ChainCenter", (5.8, 0.10, 0.10), (0.0, 0.18, 0.85), iron)
    export_glb("timber_road_gate.glb")


def main():
    build_cliff_bluff()
    build_boulder_cluster()
    build_sluice_dam()
    build_timber_road_gate()
    print("ALL 4 NATURAL PERIMETER & DAM ASSETS EXPORTED!")


if __name__ == "__main__":
    main()
