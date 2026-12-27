import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Euler

OUT_DIR = "/Users/li/Desktop/Game1-/assets/models"
TEX_DIR = "/Users/li/Desktop/Game1-/assets/textures"


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, tex_file=None, base_color=(0.5, 0.5, 0.5, 1.0), roughness=0.92, emission_color=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Specular IOR Level"].default_value = 0.08
    if tex_file:
        path = os.path.join(TEX_DIR, tex_file)
        if os.path.exists(path):
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(path)
            tex.interpolation = "Closest"
            links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        else:
            bsdf.inputs["Base Color"].default_value = base_color
        # Attach paired 3D normal map automatically if present!
        npath = path.replace(".png", "_normal.png")
        if os.path.exists(npath):
            ntex = nodes.new("ShaderNodeTexImage")
            ntex.image = bpy.data.images.load(npath)
            ntex.image.colorspace_settings.name = "Non-Color"
            ntex.interpolation = "Closest"
            nmap = nodes.new("ShaderNodeNormalMap")
            nmap.inputs["Strength"].default_value = 0.75
            links.new(ntex.outputs["Color"], nmap.inputs["Color"])
            links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    else:
        bsdf.inputs["Base Color"].default_value = base_color
    if emission_color is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission_color
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def apply_box_uv(mesh, scale=0.38):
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


def add_box(name, size, loc, mat, rot=(0, 0, 0), uv_scale=0.38):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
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


def add_cyl(name, r1, r2, h, loc, mat, rot=(0, 0, 0), segs=10, uv_scale=0.38):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h)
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


def add_rock_mound(name, size, loc, mat, seed=1, uv_scale=0.45):
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        nx, ny, nz = v.co.x, v.co.y, v.co.z
        if nz < -0.2:
            nz = -0.35
        jit = 0.78 + rng.random() * 0.42
        v.co = Vector((nx * sx * 0.5 * jit, ny * sy * 0.5 * jit, (nz + 0.35) * sz * jit))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    apply_box_uv(mesh, uv_scale)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def add_pitched_roof(name, width, depth, height, loc, mat, rot_z=0.0, uv_scale=0.36):
    bm = bmesh.new()
    hw, hd = width * 0.5, depth * 0.5
    v0 = bm.verts.new((-hw, -hd, 0))
    v1 = bm.verts.new((hw, -hd, 0))
    v2 = bm.verts.new((hw, hd, 0))
    v3 = bm.verts.new((-hw, hd, 0))
    r0 = bm.verts.new((-hw, 0, height))
    r1 = bm.verts.new((hw, 0, height))
    bm.faces.new((v0, v1, r1, r0))
    bm.faces.new((v2, v3, r0, r1))
    bm.faces.new((v3, v0, r0))
    bm.faces.new((v1, v2, r1))
    bm.faces.new((v3, v2, v1, v0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    apply_box_uv(mesh, uv_scale)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = Euler((0, 0, rot_z), "XYZ")
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported upgraded {filename}")


# =============================================================================
# 1. ORNATE MEDIEVAL WROUGHT-IRON HANGING STREET LANTERN (Replaces grey pole!)
# =============================================================================
def build_street_lantern():
    clear_scene()
    stone = make_mat("LanternStone", "stone_brick.png")
    iron = make_mat("WroughtIron", None, (0.14, 0.14, 0.16, 1.0), 0.72)
    wood = make_mat("LanternPost", "wood_planks.png")
    amber = make_mat("AmberGlass", None, (1.0, 0.76, 0.34, 1.0), 0.35, (1.0, 0.74, 0.32, 1.0), 2.8)

    # Carved octagonal stone plinth
    add_cyl("PlinthBase", 0.34, 0.28, 0.45, (0, 0, 0.225), stone, segs=8)
    add_cyl("IronCollar", 0.20, 0.15, 0.22, (0, 0, 0.56), iron, segs=8)
    # Dark oak & iron banded lantern post
    add_cyl("TimberPost", 0.11, 0.095, 2.55, (0, 0, 1.92), wood, segs=8)
    add_cyl("MidBand", 0.13, 0.13, 0.10, (0, 0, 1.85), iron, segs=8)
    add_cyl("TopFinial", 0.12, 0.03, 0.28, (0, 0, 3.30), iron, segs=8)
    # Curved wrought-iron hanging bracket arm + diagonal brace
    add_box("CrossArm", (0.92, 0.08, 0.09), (0.42, 0, 3.02), iron)
    add_box("DiagonalBrace", (0.62, 0.06, 0.06), (0.28, 0, 2.74), iron, rot=(0, math.radians(-42), 0))
    # Hanging chain + hexagonal medieval glass lantern cage!
    add_cyl("HookChain", 0.025, 0.025, 0.24, (0.78, 0, 2.88), iron, segs=6)
    add_cyl("LanternCap", 0.26, 0.04, 0.22, (0.78, 0, 2.68), iron, segs=6)
    add_cyl("LanternGlass", 0.16, 0.13, 0.36, (0.78, 0, 2.40), amber, segs=6)
    add_cyl("LanternBottom", 0.15, 0.05, 0.12, (0.78, 0, 2.16), iron, segs=6)
    for k in range(4):
        a = k * math.tau / 4.0
        add_cyl(f"CageBar_{k}", 0.018, 0.018, 0.38, (0.78 + math.cos(a) * 0.16, math.sin(a) * 0.16, 2.40), iron, segs=6)
    export_glb("street_lantern.glb")


# =============================================================================
# 2. CARVED MEDIEVAL STONE FOUNTAIN (Replaces bright neon-cyan cone!)
# =============================================================================
def build_fountain():
    clear_scene()
    stone = make_mat("FntStone", "stone_brick.png")
    trim = make_mat("FntTrim", "city_flagstone.png")
    water = make_mat("DeepBasinWater", None, (0.10, 0.28, 0.36, 1.0), 0.32, (0.12, 0.36, 0.44, 1.0), 0.22)

    # Stepped octagonal base & stone basin walls (8 perimeter curb segments!)
    add_cyl("StepBase", 2.25, 2.18, 0.20, (0, 0, 0.10), trim, segs=8)
    for k in range(8):
        a = k * math.tau / 8.0 + math.pi / 8.0
        add_box(f"Rim_{k}", (1.52, 0.36, 0.72), (math.cos(a) * 1.78, math.sin(a) * 1.78, 0.56), stone, rot=(0, 0, a + math.pi / 2.0))
    # Deep teal basin water surface (sits cleanly inside stone rim!)
    add_cyl("WaterSurface", 1.68, 1.68, 0.08, (0, 0, 0.72), water, segs=12)
    # Carved fluted stone central pedestal + two tiered stone bowls
    add_cyl("CenterBase", 0.58, 0.48, 0.65, (0, 0, 0.52), stone, segs=8)
    add_cyl("CenterShaft", 0.34, 0.28, 1.05, (0, 0, 1.28), stone, segs=8)
    add_cyl("LowerBowl", 0.46, 0.96, 0.34, (0, 0, 1.62), trim, segs=10)
    add_cyl("LowerBowlWater", 0.84, 0.84, 0.06, (0, 0, 1.78), water, segs=10)
    add_cyl("UpperShaft", 0.22, 0.16, 0.68, (0, 0, 2.08), stone, segs=8)
    add_cyl("UpperBowl", 0.24, 0.52, 0.22, (0, 0, 2.38), trim, segs=10)
    add_cyl("FinialSpout", 0.16, 0.04, 0.34, (0, 0, 2.66), stone, segs=8)
    export_glb("fountain.glb")


# =============================================================================
# 3. IRON-STRAPPED TIMBER MINECART WITH REAL FACETED ROCK ORE MOUND
# =============================================================================
def build_minecart_loaded():
    clear_scene()
    wood = make_mat("CartWood", "wood_planks.png")
    iron = make_mat("CartIron", None, (0.18, 0.19, 0.21, 1.0), 0.74)
    rock = make_mat("OreRock", "rock_natural.png")
    lime = make_mat("OreLime", "limestone_dust.png")

    add_box("Chassis", (1.92, 1.18, 0.20), (0, 0, 0.42), iron)
    # Sloped iron-banded timber hopper sides
    add_box("SideL", (1.88, 0.14, 0.84), (0, -0.56, 0.92), wood, rot=(math.radians(8), 0, 0))
    add_box("SideR", (1.88, 0.14, 0.84), (0, 0.56, 0.92), wood, rot=(math.radians(-8), 0, 0))
    add_box("EndF", (0.14, 1.20, 0.84), (0.90, 0, 0.92), wood, rot=(0, math.radians(-8), 0))
    add_box("EndB", (0.14, 1.20, 0.84), (-0.90, 0, 0.92), wood, rot=(0, math.radians(8), 0))
    add_box("RimTopF", (2.02, 1.32, 0.10), (0, 0, 1.34), iron)
    for bx in (-0.65, 0.0, 0.65):
        add_box(f"Strap_{bx}", (0.10, 1.30, 0.88), (bx, 0, 0.92), iron)
    # Organic multi-chunk rock & limestone ore heap (ZERO glowing white cube!)
    add_rock_mound("OreMain", (1.55, 1.02, 0.62), (0.0, 0.0, 1.18), rock, seed=11)
    add_rock_mound("OreChunkA", (0.78, 0.64, 0.48), (-0.42, 0.18, 1.32), lime, seed=22)
    add_rock_mound("OreChunkB", (0.68, 0.58, 0.44), (0.38, -0.14, 1.34), lime, seed=33)
    add_rock_mound("OreChunkC", (0.52, 0.48, 0.36), (0.05, 0.20, 1.46), rock, seed=44)
    # Four iron wheels + axles
    for sx in (-0.62, 0.62):
        add_cyl(f"Axle_{sx}", 0.07, 0.07, 1.34, (sx, 0, 0.28), iron, rot=(math.radians(90), 0, 0), segs=8)
        for sy in (-0.64, 0.64):
            add_cyl(f"Wheel_{sx}_{sy}", 0.28, 0.28, 0.11, (sx, sy, 0.28), iron, rot=(math.radians(90), 0, 0), segs=12)
    export_glb("minecart_loaded.glb")


# =============================================================================
# 4. GRAND GOTHIC ST. THOMAS CATHEDRAL FACADE (Buttresses, Recessed Portal, Spires!)
# =============================================================================
def build_cathedral_facade():
    clear_scene()
    stone = make_mat("CathStone", "stone_brick.png")
    trim = make_mat("CathTrim", "city_flagstone.png")
    slate = make_mat("CathRoof", "roof_slate.png")
    wood = make_mat("CathDoor", "wood_planks.png")
    iron = make_mat("CathIron", None, (0.16, 0.16, 0.18, 1.0), 0.72)
    amber = make_mat("StainedGlass", "window_warm.png", (0.95, 0.76, 0.38, 1.0), 0.5, (1.0, 0.78, 0.38, 1.0), 1.35)

    # Raised stone plinth & nave
    add_box("Plinth", (18.6, 14.0, 0.8), (0, 1.8, 0.4), trim, uv_scale=0.28)
    add_box("NaveBody", (13.6, 12.2, 10.6), (0, 2.2, 5.7), stone, uv_scale=0.26)
    add_pitched_roof("NaveRoof", 14.6, 13.0, 5.2, (0, 2.2, 11.0), slate, rot_z=math.radians(90), uv_scale=0.28)
    # Recessed Grand Gothic Entrance Porch & Arched Portal
    add_box("PorchL", (1.6, 2.2, 5.8), (-2.6, -4.1, 3.3), stone)
    add_box("PorchR", (1.6, 2.2, 5.8), (2.6, -4.1, 3.3), stone)
    add_box("PorchLintel", (6.8, 2.4, 1.3), (0, -4.1, 6.2), trim)
    add_pitched_roof("PorchGable", 7.2, 2.6, 2.8, (0, -4.1, 6.85), slate)
    add_box("GrandOakDoors", (3.6, 0.38, 4.9), (0, -3.95, 2.95), wood)
    add_box("DoorCenterMuntin", (0.16, 0.44, 4.9), (0, -3.98, 2.95), iron)
    for hz in (1.6, 3.0, 4.4):
        add_box(f"DoorStrap_{hz}", (3.4, 0.44, 0.12), (0, -3.98, hz), iron)

    # Ornate Circular Rose Window with stone wheel tracery!
    add_cyl("RoseRim", 2.35, 2.35, 0.42, (0, -4.02, 8.9), trim, rot=(math.radians(90), 0, 0), segs=16)
    add_cyl("RoseGlass", 1.95, 1.95, 0.46, (0, -4.04, 8.9), amber, rot=(math.radians(90), 0, 0), segs=16)
    for k in range(4):
        add_box(f"RoseSpoke_{k}", (3.9, 0.50, 0.14), (0, -4.05, 8.9), iron, rot=(0, k * math.pi / 4.0, 0))

    # Twin Multi-Tiered Gothic Bell Spires with Stepped Buttresses & Tall Lancet Windows!
    for sx in (-6.8, 6.8):
        add_box(f"TowerBase_{sx}", (4.6, 4.8, 7.6), (sx, -3.4, 4.2), stone, uv_scale=0.28)
        add_box(f"TowerMid_{sx}", (4.1, 4.3, 6.4), (sx, -3.4, 11.2), stone, uv_scale=0.28)
        add_box(f"TowerCornice_{sx}", (4.6, 4.8, 0.55), (sx, -3.4, 14.5), trim, uv_scale=0.32)
        add_cyl(f"Spire_{sx}", 2.35, 0.12, 8.2, (sx, -3.4, 18.8), slate, segs=8, uv_scale=0.28)
        # Tall warm glowing lancet windows on front face
        add_box(f"LancetFrame_{sx}", (1.35, 0.26, 3.8), (sx, -5.82, 11.2), trim)
        add_box(f"LancetGlass_{sx}", (0.98, 0.30, 3.4), (sx, -5.85, 11.2), amber)
        # Stepped outer Gothic buttresses
        out_x = sx + (-2.55 if sx < 0 else 2.55)
        add_box(f"ButtressLow_{sx}", (0.95, 1.6, 5.2), (out_x, -3.4, 3.0), trim)
        add_box(f"ButtressHigh_{sx}", (0.72, 1.2, 4.2), (out_x * 0.96, -3.4, 7.6), trim)
    export_glb("cathedral_facade.glb")


# =============================================================================
# 5. SHINGLED TIMBER CHECKPOINT GATEHOUSE (Replaces floating planks!)
# =============================================================================
def build_timber_road_gate():
    clear_scene()
    wood = make_mat("GateWood", "wood_planks.png")
    stone = make_mat("GateStone", "stone_brick.png")
    roof = make_mat("GateRoof", "roof_slate.png")
    iron = make_mat("GateIron", None, (0.16, 0.16, 0.18, 1.0), 0.74)
    amber = make_mat("GateGlow", None, (1.0, 0.78, 0.36, 1.0), 0.4, (1.0, 0.76, 0.34, 1.0), 2.4)

    for side in (-3.2, 3.2):
        add_box(f"Plinth_{side}", (1.25, 1.25, 1.15), (side, 0, 0.575), stone)
        add_box(f"Post_{side}", (0.42, 0.42, 3.65), (side, 0, 2.75), wood)
        # Angled knee braces supporting header beam
        in_x = side + (0.55 if side < 0 else -0.55)
        rot_y = math.radians(-42 if side < 0 else 42)
        add_box(f"Brace_{side}", (1.25, 0.24, 0.24), (in_x, 0, 3.72), wood, rot=(0, rot_y, 0))
    add_box("HeaderBeam", (7.8, 0.46, 0.44), (0, 0, 4.35), wood)
    add_pitched_roof("CanopyRoof", 8.4, 2.1, 1.15, (0, 0, 4.55), roof)
    # Hanging iron lantern under center canopy
    add_cyl("GateLampGlass", 0.15, 0.12, 0.32, (0, 0, 3.85), amber, segs=6)
    add_cyl("GateLampCap", 0.24, 0.05, 0.16, (0, 0, 4.08), iron, segs=6)
    # Heavy hinged timber barrier + iron chain
    add_box("BarrierBar", (6.1, 0.20, 0.22), (0, 0, 1.12), wood)
    add_box("IronChain", (5.8, 0.09, 0.09), (0, 0.14, 0.82), iron)
    export_glb("timber_road_gate.glb")


# =============================================================================
# 6. WEATHERED MEDIEVAL CANVAS PILGRIM / MINER TENT (Replaces white paper box!)
# =============================================================================
def build_pilgrim_tent():
    clear_scene()
    wood = make_mat("TentWood", "wood_planks.png")
    canvas = make_mat("TentCanvas", "house_wall.png", (0.56, 0.48, 0.36, 1.0))
    trim = make_mat("TentTrim", "roof_terracotta.png", (0.48, 0.28, 0.20, 1.0))

    add_pitched_roof("TentBody", 3.1, 2.6, 2.05, (0, 0, 0.02), canvas, uv_scale=0.35)
    add_box("RidgePole", (3.55, 0.14, 0.14), (0, 0, 2.08), wood)
    for sx in (-1.65, 1.65):
        add_cyl(f"EndPole_{sx}", 0.07, 0.07, 2.25, (sx, 0, 1.12), wood, segs=6)
    # Warm colored trim valance & dark entrance opening
    add_box("TrimFront", (3.2, 0.12, 0.24), (0, -1.32, 0.14), trim)
    add_box("TrimBack", (3.2, 0.12, 0.24), (0, 1.32, 0.14), trim)
    dark = make_mat("TentInside", None, (0.09, 0.07, 0.06, 1.0), 0.98)
    add_box("EntranceOpening", (0.14, 0.95, 1.35), (1.56, 0, 0.68), dark)
    export_glb("pilgrim_tent.glb")


# =============================================================================
# 7. RE-EXPORT HARBOR & CITY ARCHITECTURE WITH NEW PAIRED NORMAL-MAPPED TEXTURES
# =============================================================================
def rebuild_salt_warehouse_and_archive():
    # Salt Warehouse with stone quoins, timber beams & freight canopy
    clear_scene()
    wall = make_mat("WHWall", "house_wall.png")
    stone = make_mat("WHStone", "stone_brick.png")
    roof = make_mat("WHRoof", "roof_slate.png")
    wood = make_mat("WHWood", "wood_planks.png")
    win = make_mat("WHWin", "window_warm.png", (0.9, 0.72, 0.36, 1.0), 0.6, (1.0, 0.76, 0.36, 1.0), 1.0)
    add_box("Foundation", (11.2, 6.4, 1.4), (0, 0, 0.7), stone)
    add_box("MainBody", (10.8, 6.0, 3.6), (0, 0, 3.2), wall)
    add_pitched_roof("Roof", 11.8, 7.0, 2.9, (0, 0, 5.0), roof)
    for cx in (-5.45, 5.45):
        for cy in (-3.05, 3.05):
            add_box(f"Quoin_{cx}_{cy}", (0.45, 0.45, 5.0), (cx, cy, 2.5), stone)
    add_box("DoorLeft", (1.4, 0.22, 2.5), (-0.75, -3.05, 1.45), wood)
    add_box("DoorRight", (1.4, 0.22, 2.5), (0.75, -3.05, 1.45), wood)
    add_box("Awning", (4.4, 1.7, 0.18), (0, -3.75, 3.1), roof, rot=(math.radians(18), 0, 0))
    for x in (-3.6, 3.6):
        add_box(f"Win_{x}", (1.15, 0.18, 1.15), (x, -3.02, 3.1), win)
    export_glb("salt_warehouse.glb")

    # Audit Archive Hall with pediment steps, pillars & warm arched windows
    clear_scene()
    stone = make_mat("ArchStone", "stone_brick.png")
    wall = make_mat("ArchWall", "house_wall.png")
    slate = make_mat("ArchRoof", "roof_slate.png")
    wood = make_mat("ArchDoor", "wood_planks.png")
    win = make_mat("ArchWin", "window_warm.png", (0.95, 0.78, 0.42, 1.0), 0.6, (1.0, 0.78, 0.40, 1.0), 1.15)
    add_box("Base", (10.6, 7.6, 1.4), (0, 0, 0.7), stone)
    add_box("Body", (9.8, 6.8, 4.6), (0, 0, 3.7), wall)
    add_pitched_roof("Roof", 11.0, 8.0, 3.4, (0, 0, 6.0), slate)
    for px in (-2.2, 2.2):
        add_cyl(f"PorticoCol_{px}", 0.28, 0.24, 4.0, (px, -3.75, 3.4), stone, segs=10)
    add_box("Door", (1.9, 0.24, 2.9), (0, -3.45, 2.25), wood)
    for x in (-3.5, 3.5):
        add_box(f"Win_{x}", (1.3, 0.18, 2.2), (x, -3.45, 3.5), win)
    export_glb("archive_hall.glb")


def main():
    build_street_lantern()
    build_fountain()
    build_minecart_loaded()
    build_cathedral_facade()
    build_timber_road_gate()
    build_pilgrim_tent()
    rebuild_salt_warehouse_and_archive()
    print("ALL 8 HIGH-CRAFT MEDIEVAL HD-2D 3D PROPS REBUILT & EXPORTED!")


if __name__ == "__main__":
    main()
