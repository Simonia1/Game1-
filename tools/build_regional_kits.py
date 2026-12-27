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


def make_mat(name, tex_file=None, base_color=(0.5, 0.5, 0.5, 1.0), roughness=0.94, emission_color=None, emission_strength=0.0):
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
    if emission_color is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission_color
        bsdf.inputs["Emission Strength"].default_value = emission_strength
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


def add_cyl(name, r1, r2, h, loc, mat, rot=(0, 0, 0), segs=12, uv_scale=0.36):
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
    print(f"Exported {filename}")


# =============================================================================
# GREYWATER PORT ARCHITECTURAL KIT
# =============================================================================
def build_port_lighthouse():
    clear_scene()
    stone = make_mat("LHStone", "stone_brick.png", (0.55, 0.52, 0.48, 1.0))
    slate = make_mat("LHSlate", "roof_slate.png", (0.22, 0.25, 0.30, 1.0))
    iron = make_mat("LHIron", None, (0.16, 0.16, 0.18, 1.0), 0.78)
    glow = make_mat("LHGlow", None, (1.0, 0.88, 0.52, 1.0), 0.4, (1.0, 0.82, 0.40, 1.0), 3.6)
    add_cyl("Base", 2.8, 2.5, 2.2, (0, 0, 1.1), stone, segs=14)
    add_cyl("Shaft", 2.4, 1.65, 9.5, (0, 0, 6.8), stone, segs=14)
    add_cyl("Gallery", 2.2, 2.2, 0.45, (0, 0, 11.7), iron, segs=14)
    add_cyl("BeaconCore", 1.15, 1.15, 1.9, (0, 0, 12.8), glow, segs=12)
    for k in range(6):
        a = k * math.tau / 6.0
        add_cyl(f"Mullion_{k}", 0.08, 0.08, 2.0, (math.cos(a) * 1.35, math.sin(a) * 1.35, 12.8), iron, segs=6)
    add_cyl("RoofCone", 1.85, 0.12, 2.2, (0, 0, 14.8), slate, segs=12)
    export_glb("port_lighthouse.glb")


def build_harbor_crane():
    clear_scene()
    wood = make_mat("CraneWood", "wood_planks.png", (0.38, 0.26, 0.16, 1.0))
    iron = make_mat("CraneIron", None, (0.18, 0.18, 0.20, 1.0), 0.75)
    stone = make_mat("CraneBase", "stone_brick.png", (0.45, 0.44, 0.42, 1.0))
    add_box("Pedestal", (1.8, 1.8, 1.0), (0, 0, 0.5), stone)
    add_box("Mast", (0.45, 0.45, 5.2), (0, 0, 3.1), wood)
    add_box("JibArm", (0.36, 4.8, 0.36), (0, 1.8, 5.0), wood, rot=(math.radians(28), 0, 0))
    add_box("Strut", (0.28, 2.6, 0.28), (0, 1.0, 3.3), wood, rot=(math.radians(48), 0, 0))
    add_cyl("WinchDrum", 0.35, 0.35, 0.9, (0, -0.45, 2.2), iron, rot=(0, math.radians(90), 0), segs=10)
    add_cyl("Rope", 0.05, 0.05, 3.0, (0, 3.7, 4.4), iron, segs=6)
    add_box("Crate", (1.2, 1.2, 1.1), (0, 3.7, 2.5), wood)
    export_glb("harbor_crane.glb")


def build_salt_warehouse():
    clear_scene()
    wall = make_mat("WHWall", "house_wall.png", (0.68, 0.64, 0.56, 1.0))
    stone = make_mat("WHStone", "stone_brick.png", (0.46, 0.44, 0.40, 1.0))
    roof = make_mat("WHRoof", "roof_slate.png", (0.25, 0.28, 0.33, 1.0))
    wood = make_mat("WHWood", "wood_planks.png", (0.36, 0.24, 0.15, 1.0))
    win = make_mat("WHWin", "window_warm.png", (0.85, 0.70, 0.40, 1.0), 0.7, (1.0, 0.76, 0.38, 1.0), 0.85)
    add_box("Foundation", (11.2, 6.4, 1.4), (0, 0, 0.7), stone)
    add_box("MainBody", (10.8, 6.0, 3.6), (0, 0, 3.2), wall)
    add_pitched_roof("Roof", 11.8, 7.0, 2.8, (0, 0, 5.0), roof)
    # Double freight doors & loading awning
    add_box("DoorLeft", (1.4, 0.22, 2.5), (-0.75, -3.05, 1.45), wood)
    add_box("DoorRight", (1.4, 0.22, 2.5), (0.75, -3.05, 1.45), wood)
    add_box("Awning", (4.2, 1.6, 0.18), (0, -3.7, 3.1), wood, rot=(math.radians(16), 0, 0))
    for x in (-3.6, 3.6):
        add_box(f"Win_{x}", (1.1, 0.16, 1.1), (x, -3.02, 3.1), win)
    export_glb("salt_warehouse.glb")


def build_coastal_schooner():
    clear_scene()
    wood = make_mat("ShipWood", "wood_planks.png", (0.36, 0.24, 0.15, 1.0))
    dark = make_mat("ShipDark", "bark.png", (0.24, 0.17, 0.12, 1.0))
    sail = make_mat("ShipSail", "house_wall.png", (0.82, 0.78, 0.68, 1.0))
    add_box("HullMid", (9.5, 3.2, 1.8), (0, 0, 0.5), dark)
    add_box("HullBow", (3.2, 2.0, 1.6), (5.5, 0, 0.7), dark, rot=(0, math.radians(-10), 0))
    add_box("HullStern", (2.6, 3.0, 2.3), (-4.8, 0, 1.0), wood)
    add_box("Deck", (9.2, 2.9, 0.2), (0, 0, 1.42), wood)
    add_cyl("MainMast", 0.18, 0.13, 8.2, (0.6, 0, 5.4), wood, segs=8)
    add_cyl("ForeMast", 0.15, 0.11, 6.4, (3.4, 0, 4.5), wood, segs=8)
    add_box("MainYard", (0.14, 4.4, 0.14), (0.6, 0, 7.6), wood)
    add_box("MainSail", (0.28, 3.8, 2.6), (0.8, 0, 6.1), sail)
    add_box("ForeSail", (0.24, 2.8, 2.0), (3.6, 0, 5.4), sail)
    export_glb("coastal_schooner.glb")


def build_reed_stilt_hut():
    clear_scene()
    wood = make_mat("HutWood", "wood_planks.png", (0.38, 0.27, 0.17, 1.0))
    roof = make_mat("HutThatch", "roof_terracotta.png", (0.54, 0.44, 0.28, 1.0))
    win = make_mat("HutWin", "window_warm.png", (0.9, 0.72, 0.36, 1.0), 0.7, (1.0, 0.76, 0.36, 1.0), 1.0)
    for sx in (-2.0, 2.0):
        for sy in (-1.6, 1.6):
            add_cyl(f"Stilt_{sx}_{sy}", 0.16, 0.16, 2.2, (sx, sy, 0.6), wood, segs=8)
    add_box("Platform", (5.2, 4.4, 0.25), (0, 0, 1.55), wood)
    add_box("Cabin", (4.0, 3.2, 2.4), (0, 0.2, 2.85), wood)
    add_pitched_roof("Roof", 4.8, 4.2, 1.9, (0, 0.2, 4.05), roof)
    add_box("Door", (0.95, 0.16, 1.85), (-0.6, -1.42, 2.6), wood)
    add_box("Win", (0.85, 0.16, 0.85), (0.95, -1.42, 2.95), win)
    export_glb("reed_stilt_hut.glb")


# =============================================================================
# WHITE STONE QUARRY ARCHITECTURAL KIT
# =============================================================================
def build_limestone_terrace_cliff():
    clear_scene()
    lime = make_mat("LimeStone", "limestone_dust.png", (0.72, 0.70, 0.66, 1.0))
    rock = make_mat("LimeRock", "rock_natural.png", (0.56, 0.54, 0.50, 1.0))
    add_box("Step1", (14.0, 6.2, 2.6), (0, 0.0, 1.3), lime, uv_scale=0.22)
    add_box("Step2", (13.2, 4.4, 3.0), (0, 1.2, 3.9), rock, uv_scale=0.22)
    add_box("Step3", (12.0, 3.2, 2.8), (0, 2.4, 6.6), lime, uv_scale=0.20)
    export_glb("limestone_terrace_cliff.glb")


def build_mine_track_segment():
    clear_scene()
    wood = make_mat("TieWood", "wood_planks.png", (0.34, 0.23, 0.14, 1.0))
    iron = make_mat("RailIron", None, (0.28, 0.30, 0.34, 1.0), 0.72)
    for x in (-2.5, -1.5, -0.5, 0.5, 1.5, 2.5):
        add_box(f"Tie_{x}", (0.24, 1.65, 0.12), (x, 0, 0.06), wood)
    add_box("RailL", (6.0, 0.10, 0.12), (0, -0.55, 0.16), iron)
    add_box("RailR", (6.0, 0.10, 0.12), (0, 0.55, 0.16), iron)
    export_glb("mine_track_segment.glb")


def build_minecart_loaded():
    clear_scene()
    wood = make_mat("CartWood", "wood_planks.png", (0.36, 0.25, 0.16, 1.0))
    iron = make_mat("CartIron", None, (0.22, 0.24, 0.26, 1.0), 0.76)
    ore = make_mat("WhiteOre", "limestone_dust.png", (0.80, 0.82, 0.80, 1.0), 0.85, (0.55, 0.88, 0.94, 1.0), 0.35)
    add_box("Chassis", (1.9, 1.2, 0.24), (0, 0, 0.42), iron)
    add_box("Body", (1.8, 1.15, 0.92), (0, 0, 0.96), wood)
    add_box("OreHeap", (1.5, 0.95, 0.48), (0, 0, 1.52), ore)
    for sx in (-0.65, 0.65):
        for sy in (-0.62, 0.62):
            add_cyl(f"Wheel_{sx}_{sy}", 0.26, 0.26, 0.10, (sx, sy, 0.26), iron, rot=(math.radians(90), 0, 0), segs=10)
    export_glb("minecart_loaded.glb")


def build_quarry_pump_house():
    clear_scene()
    stone = make_mat("PumpStone", "stone_brick.png", (0.46, 0.45, 0.42, 1.0))
    roof = make_mat("PumpRoof", "roof_slate.png", (0.24, 0.26, 0.30, 1.0))
    wood = make_mat("PumpWood", "wood_planks.png", (0.36, 0.24, 0.15, 1.0))
    iron = make_mat("PumpIron", None, (0.20, 0.22, 0.24, 1.0), 0.75)
    add_box("House", (6.2, 5.2, 3.8), (0, 0, 1.9), stone)
    add_pitched_roof("Roof", 7.0, 6.0, 2.1, (0, 0, 3.8), roof)
    add_cyl("Chimney", 0.55, 0.42, 6.4, (2.2, 1.5, 3.6), stone, segs=8)
    add_box("Trough", (1.2, 6.5, 0.45), (-3.6, 0.0, 1.6), wood)
    add_cyl("PumpPipe", 0.32, 0.32, 3.6, (-2.8, -1.8, 1.8), iron, segs=10)
    export_glb("quarry_pump_house.glb")


def build_mine_tunnel_portal():
    clear_scene()
    rock = make_mat("MineRock", "rock_natural.png", (0.44, 0.43, 0.40, 1.0))
    wood = make_mat("MineTimber", "wood_planks.png", (0.34, 0.22, 0.14, 1.0))
    dark = make_mat("MineVoid", None, (0.04, 0.04, 0.05, 1.0), 0.98)
    iron = make_mat("MineGrate", None, (0.18, 0.18, 0.20, 1.0), 0.75)
    add_box("RockBack", (7.4, 3.4, 5.2), (0, 0.6, 2.6), rock)
    add_box("TunnelDark", (3.6, 0.6, 3.4), (0, -1.0, 1.7), dark)
    add_box("PostL", (0.45, 0.6, 3.8), (-2.0, -1.1, 1.9), wood)
    add_box("PostR", (0.45, 0.6, 3.8), (2.0, -1.1, 1.9), wood)
    add_box("Lintel", (4.8, 0.7, 0.52), (0, -1.1, 3.85), wood)
    for bx in (-1.2, -0.6, 0.0, 0.6, 1.2):
        add_cyl(f"Bar_{bx}", 0.06, 0.06, 3.5, (bx, -1.12, 1.75), iron, segs=6)
    export_glb("mine_tunnel_portal.glb")


# =============================================================================
# ST. THOMAS CATHEDRAL CITY ARCHITECTURAL KIT
# =============================================================================
def build_cathedral_facade():
    clear_scene()
    stone = make_mat("CathStone", "stone_brick.png", (0.64, 0.61, 0.55, 1.0))
    slate = make_mat("CathRoof", "roof_slate.png", (0.20, 0.24, 0.30, 1.0))
    win = make_mat("CathRose", "window_warm.png", (0.95, 0.78, 0.42, 1.0), 0.5, (1.0, 0.80, 0.42, 1.0), 1.6)
    wood = make_mat("CathDoor", "wood_planks.png", (0.30, 0.20, 0.13, 1.0))
    # Grand nave body
    add_box("NaveBody", (14.0, 12.0, 9.6), (0, 2.0, 4.8), stone, uv_scale=0.24)
    add_pitched_roof("NaveRoof", 14.8, 12.8, 4.6, (0, 2.0, 9.6), slate, rot_z=math.radians(90), uv_scale=0.25)
    # Twin Gothic Bell Spires flanking West Entrance
    for sx in (-6.2, 6.2):
        add_box(f"Tower_{sx}", (4.2, 4.2, 14.5), (sx, -3.5, 7.25), stone, uv_scale=0.26)
        add_cyl(f"Spire_{sx}", 2.2, 0.14, 7.5, (sx, -3.5, 18.2), slate, segs=8)
    # Central Gothic Rose Window & Recessed Arched Portal
    add_cyl("RoseWindow", 2.1, 2.1, 0.32, (0, -4.08, 6.8), win, rot=(math.radians(90), 0, 0), segs=16)
    add_box("PortalDoor", (3.2, 0.45, 4.4), (0, -4.05, 2.2), wood)
    export_glb("cathedral_facade.glb")


def build_city_bastion_tower():
    clear_scene()
    stone = make_mat("BastStone", "stone_brick.png", (0.58, 0.56, 0.52, 1.0))
    slate = make_mat("BastRoof", "roof_slate.png", (0.24, 0.27, 0.33, 1.0))
    add_cyl("TowerBody", 3.2, 2.9, 8.6, (0, 0, 4.3), stone, segs=14, uv_scale=0.30)
    add_cyl("Parapet", 3.35, 3.35, 1.1, (0, 0, 9.0), stone, segs=14, uv_scale=0.32)
    add_cyl("CapRoof", 3.1, 0.15, 3.4, (0, 0, 11.2), slate, segs=14)
    export_glb("city_bastion_tower.glb")


def build_city_gatehouse():
    clear_scene()
    stone = make_mat("GateStone", "stone_brick.png", (0.58, 0.55, 0.50, 1.0))
    iron = make_mat("GateIron", None, (0.16, 0.16, 0.18, 1.0), 0.78)
    add_box("TowerL", (3.6, 3.8, 7.8), (-4.6, 0, 3.9), stone, uv_scale=0.30)
    add_box("TowerR", (3.6, 3.8, 7.8), (4.6, 0, 3.9), stone, uv_scale=0.30)
    add_box("BridgeSpan", (6.0, 3.4, 2.8), (0, 0, 6.2), stone, uv_scale=0.30)
    for bx in (-2.0, -1.2, -0.4, 0.4, 1.2, 2.0):
        add_cyl(f"PortBar_{bx}", 0.07, 0.07, 1.4, (bx, 0, 4.3), iron, segs=6)
    export_glb("city_gatehouse.glb")


def build_archive_hall():
    clear_scene()
    stone = make_mat("ArchStone", "stone_brick.png", (0.58, 0.56, 0.52, 1.0))
    wall = make_mat("ArchWall", "house_wall.png", (0.72, 0.68, 0.60, 1.0))
    slate = make_mat("ArchRoof", "roof_slate.png", (0.22, 0.26, 0.34, 1.0))
    win = make_mat("ArchWin", "window_warm.png", (0.95, 0.78, 0.42, 1.0), 0.6, (1.0, 0.78, 0.40, 1.0), 1.1)
    wood = make_mat("ArchDoor", "wood_planks.png", (0.34, 0.22, 0.14, 1.0))
    add_box("Base", (10.4, 7.4, 1.4), (0, 0, 0.7), stone)
    add_box("Body", (9.8, 6.8, 4.4), (0, 0, 3.6), wall)
    add_pitched_roof("Roof", 10.8, 7.8, 3.2, (0, 0, 5.8), slate)
    add_box("Door", (1.8, 0.22, 2.8), (0, -3.45, 2.2), wood)
    for x in (-3.2, 3.2):
        add_box(f"Win_{x}", (1.3, 0.18, 2.1), (x, -3.45, 3.4), win)
    export_glb("archive_hall.glb")


# =============================================================================
# SHARED HIGH-CRAFT ENVIRONMENTAL DETAIL PROPS
# =============================================================================
def build_cargo_crates():
    clear_scene()
    wood = make_mat("CrateWood", "wood_planks.png", (0.42, 0.30, 0.18, 1.0))
    sack = make_mat("BurlapSack", "house_wall.png", (0.68, 0.60, 0.46, 1.0))
    add_box("CrateBig", (1.35, 1.35, 1.25), (-0.4, 0.0, 0.625), wood)
    add_box("CrateMid", (1.05, 1.05, 0.95), (0.85, 0.25, 0.475), wood, rot=(0, 0, math.radians(18)))
    add_box("CrateTop", (0.85, 0.85, 0.78), (-0.3, 0.1, 1.64), wood, rot=(0, 0, math.radians(-14)))
    add_cyl("Sack1", 0.42, 0.32, 0.78, (0.45, -0.75, 0.39), sack, segs=10)
    export_glb("cargo_crates.glb")


def build_camp_firepit():
    clear_scene()
    rock = make_mat("PitRock", "rock_natural.png", (0.44, 0.42, 0.40, 1.0))
    wood = make_mat("PitLog", "bark.png", (0.28, 0.18, 0.12, 1.0))
    ember = make_mat("PitEmber", None, (1.0, 0.42, 0.12, 1.0), 0.5, (1.0, 0.48, 0.12, 1.0), 3.8)
    for k in range(8):
        a = k * math.tau / 8.0
        add_box(f"Stone_{k}", (0.42, 0.34, 0.28), (math.cos(a) * 0.72, math.sin(a) * 0.72, 0.14), rock, rot=(0, 0, a))
    add_cyl("Log1", 0.11, 0.10, 1.2, (0, 0, 0.22), wood, rot=(math.radians(78), 0, math.radians(22)), segs=7)
    add_cyl("Log2", 0.11, 0.10, 1.2, (0, 0, 0.24), wood, rot=(math.radians(76), 0, math.radians(-42)), segs=7)
    add_cyl("EmberCore", 0.42, 0.24, 0.26, (0, 0, 0.16), ember, segs=8)
    export_glb("camp_firepit.glb")


def main():
    build_port_lighthouse()
    build_harbor_crane()
    build_salt_warehouse()
    build_coastal_schooner()
    build_reed_stilt_hut()
    build_limestone_terrace_cliff()
    build_mine_track_segment()
    build_minecart_loaded()
    build_quarry_pump_house()
    build_mine_tunnel_portal()
    build_cathedral_facade()
    build_city_bastion_tower()
    build_city_gatehouse()
    build_archive_hall()
    build_cargo_crates()
    build_camp_firepit()
    print("EXPORTED ALL 16 REGIONAL HD-2D ARCHITECTURAL & PROP GLBs!")


if __name__ == "__main__":
    main()
