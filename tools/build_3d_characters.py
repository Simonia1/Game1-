import bpy
import bmesh
import math
import os
from mathutils import Vector, Euler

OUT_DIR = "/Users/li/Desktop/Game1-/assets/models"
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    return tuple(pow(max(0.0, min(1.0, v)), 2.2) for v in c)


def make_mat(name, color, roughness=0.92, metallic=0.0, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    lin = srgb_to_linear(color)
    bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Specular IOR Level"].default_value = 0.08 if metallic < 0.2 else 0.45
    if emission is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*srgb_to_linear(emission), 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def add_box(name, size, loc, mat, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def add_cyl(name, r1, r2, h, loc, mat, rot=(0, 0, 0), segs=12):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def add_sphere(name, radius, loc, mat, scale=(1.0, 1.0, 1.0), segs=14):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=10, radius=radius)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print(f"Exported 3D Character {filename}")


def build_stylized_human(
    filename,
    scale_h=1.0,
    skin_col=(0.84, 0.68, 0.56),
    hair_col=(0.24, 0.16, 0.11),
    tunic_col=(0.38, 0.32, 0.25),
    pants_col=(0.22, 0.20, 0.18),
    boot_col=(0.18, 0.13, 0.09),
    cloak_col=None,
    apron_col=None,
    belt_col=(0.24, 0.16, 0.10),
    trim_col=(0.72, 0.58, 0.30),
    robe_skirt=False,
    stout=1.0,
    hair_style="short",       # short, ponytail, bun, kerchief, tonsure, messy, hood
    hat_style=None,           # None, helmet, cap, ranger_hat, wide_hat
    beard=False,
    scarf_mask=False,
    prop=None,                # None, lantern, scroll, halberd, wrench, mug, coin_pouch, staff, basket, pole, sketchbook, bow, shovel, pickaxe, crowbar, ledger, stick
):
    """
    Sculpts a charming, expressive stylized 3D medieval JRPG character miniature (~1.72m tall at scale_h=1.0).
    Faces -Y in Blender -> +Z (South toward HD-2D camera) in Godot at rot_y = 0!
    """
    clear_scene()
    s = scale_h

    m_skin = make_mat("Skin", skin_col, 0.90)
    m_hair = make_mat("Hair", hair_col, 0.92)
    m_tunic = make_mat("Tunic", tunic_col, 0.93)
    m_pants = make_mat("Pants", pants_col, 0.94)
    m_boot = make_mat("Boot", boot_col, 0.88)
    m_belt = make_mat("Belt", belt_col, 0.86)
    m_trim = make_mat("Trim", trim_col, 0.72, metallic=0.35)
    m_eye = make_mat("Eye", (0.10, 0.09, 0.09), 0.55)
    m_steel = make_mat("Steel", (0.56, 0.58, 0.62), 0.48, metallic=0.72)
    m_wood = make_mat("Wood", (0.38, 0.24, 0.14), 0.90)

    # 1. Boots & Legs (planted firmly on Z=0)
    for sx in (-0.13 * stout, 0.13 * stout):
        add_box(f"Boot_{sx}", (0.16 * s, 0.25 * s, 0.18 * s), (sx * s, -0.03 * s, 0.09 * s), m_boot)
        add_cyl(f"Leg_{sx}", 0.085 * s, 0.095 * s, 0.44 * s, (sx * s, 0.0, 0.36 * s), m_pants)

    # 2. Lower Garment (Robe skirt or tunic tails)
    if robe_skirt:
        add_cyl("RobeSkirt", 0.34 * stout * s, 0.23 * stout * s, 0.78 * s, (0.0, 0.0, 0.46 * s), m_tunic, segs=14)
    else:
        add_cyl("TunicHem", 0.26 * stout * s, 0.22 * stout * s, 0.28 * s, (0.0, 0.0, 0.62 * s), m_tunic, segs=12)

    # 3. Torso & Shoulders
    add_cyl("Torso", 0.23 * stout * s, 0.27 * stout * s, 0.54 * s, (0.0, 0.0, 0.95 * s), m_tunic, segs=14)
    add_sphere("ChestRound", 0.24 * stout * s, (0.0, -0.02 * s, 1.12 * s), m_tunic, scale=(1.06, 0.84, 0.62))
    # Belt & Brass Buckle
    add_cyl("Belt", 0.245 * stout * s, 0.245 * stout * s, 0.09 * s, (0.0, 0.0, 0.76 * s), m_belt, segs=14)
    add_box("Buckle", (0.11 * s, 0.06 * s, 0.09 * s), (0.0, -0.24 * stout * s, 0.76 * s), m_trim)

    # Optional Apron (Orin, Martha)
    if apron_col:
        m_apron = make_mat("Apron", apron_col, 0.94)
        add_box("ApronBib", (0.28 * stout * s, 0.06 * s, 0.36 * s), (0.0, -0.21 * stout * s, 0.94 * s), m_apron)
        add_box("ApronSkirt", (0.34 * stout * s, 0.06 * s, 0.44 * s), (0.0, -0.23 * stout * s, 0.54 * s), m_apron)

    # Optional Cloak / Shoulder Mantle (Lyra, Ada, Marco, Agnes, Keller, Sebastian, Buck)
    if cloak_col:
        m_cloak = make_mat("Cloak", cloak_col, 0.95)
        add_cyl("CloakBack", 0.34 * stout * s, 0.25 * stout * s, 0.86 * s, (0.0, 0.08 * s, 0.82 * s), m_cloak, segs=12)
        add_sphere("Mantle", 0.30 * stout * s, (0.0, 0.02 * s, 1.20 * s), m_cloak, scale=(1.12, 0.92, 0.44))
        add_box("CloakClasp", (0.10 * s, 0.05 * s, 0.06 * s), (0.0, -0.22 * stout * s, 1.18 * s), m_trim)

    # 4. Arms & Hands (slightly angled naturally down-forward)
    for side in (-1.0, 1.0):
        ax = side * (0.30 * stout * s)
        add_sphere(f"Shoulder_{side}", 0.11 * s, (ax, 0.0, 1.16 * s), m_tunic)
        add_cyl(f"Arm_{side}", 0.075 * s, 0.088 * s, 0.44 * s, (ax + side * 0.03 * s, -0.04 * s, 0.93 * s), m_tunic, rot=(math.radians(-10), side * math.radians(10), 0))
        add_sphere(f"Hand_{side}", 0.072 * s, (ax + side * 0.06 * s, -0.09 * s, 0.71 * s), m_skin)

    # 5. Neck & Stylized Expressive Head (JRPG miniature readability)
    add_cyl("Neck", 0.09 * s, 0.095 * s, 0.14 * s, (0.0, 0.0, 1.26 * s), m_skin, segs=10)
    head_z = 1.47 * s
    add_sphere("Head", 0.23 * s, (0.0, -0.01 * s, head_z), m_skin, scale=(0.98, 0.96, 1.04))
    # Subtle nose & crisp dark eyes on front (-Y face -> +Z in Godot!)
    add_sphere("Nose", 0.036 * s, (0.0, -0.22 * s, head_z - 0.02 * s), m_skin)
    add_sphere("EyeL", 0.028 * s, (-0.078 * s, -0.205 * s, head_z + 0.02 * s), m_eye)
    add_sphere("EyeR", 0.028 * s, (0.078 * s, -0.205 * s, head_z + 0.02 * s), m_eye)

    # 6. Facial Hair / Face Scarf
    if beard:
        add_sphere("Beard", 0.16 * s, (0.0, -0.14 * s, head_z - 0.14 * s), m_hair, scale=(1.05, 0.72, 0.92))
        add_box("Mustache", (0.18 * s, 0.06 * s, 0.05 * s), (0.0, -0.21 * s, head_z - 0.07 * s), m_hair)
    if scarf_mask:
        m_scarf = make_mat("FaceScarf", (0.52, 0.46, 0.36), 0.95)
        add_cyl("ScarfMask", 0.235 * s, 0.24 * s, 0.16 * s, (0.0, -0.02 * s, head_z - 0.10 * s), m_scarf, segs=14)

    # 7. Hair Styles
    if hair_style == "short":
        add_sphere("HairCap", 0.245 * s, (0.0, 0.02 * s, head_z + 0.04 * s), m_hair, scale=(1.02, 1.02, 0.96))
    elif hair_style == "ponytail":
        add_sphere("HairCap", 0.248 * s, (0.0, 0.02 * s, head_z + 0.04 * s), m_hair, scale=(1.04, 1.04, 0.96))
        add_cyl("Ponytail", 0.06 * s, 0.10 * s, 0.36 * s, (0.0, 0.24 * s, head_z - 0.06 * s), m_hair, rot=(math.radians(26), 0, 0))
    elif hair_style == "bun":
        add_sphere("HairCap", 0.245 * s, (0.0, 0.02 * s, head_z + 0.04 * s), m_hair, scale=(1.02, 1.02, 0.95))
        add_sphere("HairBun", 0.105 * s, (0.0, 0.22 * s, head_z - 0.02 * s), m_hair)
    elif hair_style == "kerchief":
        m_kerf = make_mat("Kerchief", (0.88, 0.84, 0.76), 0.95)
        add_sphere("HairBack", 0.24 * s, (0.0, 0.03 * s, head_z + 0.03 * s), m_hair)
        add_sphere("KerchiefCap", 0.262 * s, (0.0, 0.05 * s, head_z + 0.06 * s), m_kerf, scale=(1.04, 1.06, 0.90))
    elif hair_style == "tonsure":
        add_cyl("TonsureRing", 0.238 * s, 0.238 * s, 0.12 * s, (0.0, 0.01 * s, head_z + 0.02 * s), m_hair, segs=14)
    elif hair_style == "messy":
        add_sphere("HairMessy", 0.255 * s, (0.0, 0.02 * s, head_z + 0.05 * s), m_hair, scale=(1.08, 1.06, 0.94))
        add_box("Bang1", (0.10 * s, 0.08 * s, 0.10 * s), (-0.08 * s, -0.19 * s, head_z + 0.12 * s), m_hair, rot=(0.2, 0, 0.2))
        add_box("Bang2", (0.10 * s, 0.08 * s, 0.10 * s), (0.07 * s, -0.19 * s, head_z + 0.13 * s), m_hair, rot=(0.2, 0, -0.2))
    elif hair_style == "hood":
        m_hood = make_mat("Hood", cloak_col if cloak_col else tunic_col, 0.95)
        add_sphere("HoodOuter", 0.285 * s, (0.0, 0.04 * s, head_z + 0.04 * s), m_hood, scale=(1.04, 1.12, 1.06))

    # 8. Hats & Helmets
    if hat_style == "helmet":
        add_sphere("KettleHelm", 0.265 * s, (0.0, 0.0, head_z + 0.09 * s), m_steel, scale=(1.04, 1.04, 0.82))
        add_cyl("HelmBrim", 0.34 * s, 0.30 * s, 0.05 * s, (0.0, 0.0, head_z + 0.08 * s), m_steel, segs=16)
        add_sphere("PauldronL", 0.14 * s, (-0.31 * stout * s, 0.0, 1.18 * s), m_steel)
        add_sphere("PauldronR", 0.14 * s, (0.31 * stout * s, 0.0, 1.18 * s), m_steel)
    elif hat_style == "cap":
        m_cap = make_mat("Cap", (0.32, 0.24, 0.18), 0.94)
        add_sphere("ClothCap", 0.258 * s, (0.0, 0.02 * s, head_z + 0.10 * s), m_cap, scale=(1.06, 1.10, 0.72))
    elif hat_style == "ranger_hat" or hat_style == "wide_hat":
        m_hat = make_mat("WideHat", (0.24, 0.20, 0.15) if hat_style == "ranger_hat" else (0.18, 0.16, 0.15), 0.94)
        add_cyl("HatBrim", 0.42 * s, 0.40 * s, 0.035 * s, (0.0, 0.0, head_z + 0.12 * s), m_hat, segs=16)
        add_cyl("HatCrown", 0.23 * s, 0.17 * s, 0.20 * s, (0.0, 0.0, head_z + 0.22 * s), m_hat, segs=14)

    # 9. Signature 3D Props (makes every NPC unmistakable from any angle!)
    if prop == "lantern":
        m_glow = make_mat("LanternGlow", (1.0, 0.82, 0.40), 0.4, emission=(1.0, 0.78, 0.34), emission_strength=2.2)
        add_cyl("LanternBody", 0.075 * s, 0.075 * s, 0.16 * s, (0.26 * s, -0.14 * s, 0.66 * s), m_glow, segs=8)
        add_cyl("LanternCap", 0.095 * s, 0.05 * s, 0.06 * s, (0.26 * s, -0.14 * s, 0.76 * s), m_trim, segs=8)
    elif prop == "scroll":
        m_paper = make_mat("ScrollPaper", (0.90, 0.85, 0.72), 0.94)
        add_cyl("Scroll", 0.042 * s, 0.042 * s, 0.32 * s, (0.32 * s, -0.14 * s, 0.74 * s), m_paper, rot=(math.radians(65), 0, math.radians(20)), segs=10)
    elif prop == "halberd":
        add_cyl("Pole", 0.032 * s, 0.032 * s, 2.25 * s, (0.40 * s, -0.12 * s, 1.12 * s), m_wood, segs=8)
        add_box("AxeBlade", (0.24 * s, 0.04 * s, 0.30 * s), (0.48 * s, -0.12 * s, 1.98 * s), m_steel)
        add_cyl("SpearTip", 0.05 * s, 0.008 * s, 0.28 * s, (0.40 * s, -0.12 * s, 2.34 * s), m_steel, segs=6)
    elif prop == "wrench":
        add_box("WrenchShaft", (0.06 * s, 0.04 * s, 0.48 * s), (0.36 * s, -0.12 * s, 0.78 * s), m_steel, rot=(math.radians(35), 0, 0))
        add_box("WrenchHead", (0.14 * s, 0.05 * s, 0.12 * s), (0.36 * s, -0.25 * s, 0.96 * s), m_steel)
    elif prop == "mug":
        add_cyl("TavernMug", 0.075 * s, 0.068 * s, 0.16 * s, (0.34 * s, -0.15 * s, 0.76 * s), m_wood, segs=10)
    elif prop == "staff":
        add_cyl("AbbotStaff", 0.03 * s, 0.03 * s, 1.75 * s, (0.38 * s, -0.10 * s, 0.88 * s), m_wood, segs=8)
        add_box("CrossBar", (0.22 * s, 0.04 * s, 0.05 * s), (0.38 * s, -0.10 * s, 1.66 * s), m_trim)
        add_box("StoleL", (0.08 * s, 0.04 * s, 0.85 * s), (-0.11 * s, -0.24 * stout * s, 0.78 * s), m_trim)
        add_box("StoleR", (0.08 * s, 0.04 * s, 0.85 * s), (0.11 * s, -0.24 * stout * s, 0.78 * s), m_trim)
    elif prop == "basket":
        m_wicker = make_mat("Wicker", (0.58, 0.44, 0.26), 0.96)
        m_herb = make_mat("Herbs", (0.26, 0.46, 0.22), 0.95)
        add_cyl("Basket", 0.14 * s, 0.17 * s, 0.22 * s, (0.36 * s, -0.14 * s, 0.66 * s), m_wicker, segs=10)
        add_sphere("HerbBundle", 0.13 * s, (0.36 * s, -0.14 * s, 0.79 * s), m_herb, scale=(1.0, 1.0, 0.6))
    elif prop == "pole":
        add_cyl("PuntPole", 0.03 * s, 0.03 * s, 2.35 * s, (0.40 * s, -0.10 * s, 1.18 * s), m_wood, rot=(math.radians(8), 0, 0), segs=8)
    elif prop == "bow":
        add_cyl("BowUpper", 0.025 * s, 0.018 * s, 0.58 * s, (0.08 * s, 0.26 * s, 1.18 * s), m_wood, rot=(0, math.radians(-38), 0), segs=8)
        add_cyl("BowLower", 0.025 * s, 0.018 * s, 0.58 * s, (-0.12 * s, 0.26 * s, 0.78 * s), m_wood, rot=(0, math.radians(-22), 0), segs=8)
    elif prop == "shovel":
        add_cyl("ShovelShaft", 0.028 * s, 0.028 * s, 1.55 * s, (0.38 * s, -0.10 * s, 0.92 * s), m_wood, segs=8)
        add_box("ShovelBlade", (0.22 * s, 0.04 * s, 0.28 * s), (0.38 * s, -0.10 * s, 0.14 * s), m_steel)
    elif prop == "pickaxe":
        add_cyl("PickShaft", 0.03 * s, 0.03 * s, 1.15 * s, (0.36 * s, -0.12 * s, 0.72 * s), m_wood, rot=(math.radians(15), 0, 0), segs=8)
        add_box("PickHead", (0.48 * s, 0.06 * s, 0.08 * s), (0.36 * s, -0.22 * s, 1.24 * s), m_steel)
    elif prop == "ledger":
        m_book = make_mat("Ledger", (0.42, 0.22, 0.14), 0.92)
        add_box("LedgerBook", (0.22 * s, 0.07 * s, 0.28 * s), (0.30 * s, -0.18 * s, 0.86 * s), m_book, rot=(0, 0, math.radians(18)))
    elif prop == "sketchbook":
        m_pad = make_mat("SketchPad", (0.86, 0.80, 0.66), 0.95)
        add_box("SketchPad", (0.22 * s, 0.04 * s, 0.26 * s), (0.26 * s, -0.16 * s, 0.76 * s), m_pad)
    elif prop == "crowbar":
        add_cyl("Crowbar", 0.022 * s, 0.022 * s, 0.52 * s, (0.32 * s, -0.14 * s, 0.72 * s), m_steel, rot=(math.radians(32), 0, 0), segs=6)
    elif prop == "stick":
        add_cyl("WalkStick", 0.028 * s, 0.024 * s, 1.48 * s, (0.38 * s, -0.10 * s, 0.74 * s), m_wood, segs=8)

    export_glb(filename)


def main():
    # 4 Protagonists (appear as 3D NPCs whenever player chooses another POV!)
    build_stylized_human("npc_lyra.glb", scale_h=0.96, hair_col=(0.48, 0.24, 0.14), tunic_col=(0.46, 0.34, 0.24), cloak_col=(0.30, 0.22, 0.16), hair_style="ponytail", prop="lantern")
    build_stylized_human("npc_ada.glb", scale_h=0.98, hair_col=(0.14, 0.12, 0.11), tunic_col=(0.24, 0.32, 0.44), cloak_col=(0.18, 0.24, 0.34), robe_skirt=True, hair_style="bun", prop="scroll")
    build_stylized_human("npc_vael.glb", scale_h=1.06, stout=1.08, hair_col=(0.26, 0.22, 0.18), tunic_col=(0.32, 0.36, 0.28), pants_col=(0.20, 0.22, 0.20), hat_style="helmet", beard=True, prop="halberd")
    build_stylized_human("npc_orin.glb", scale_h=0.98, stout=1.08, hair_col=(0.64, 0.64, 0.62), tunic_col=(0.42, 0.38, 0.32), apron_col=(0.34, 0.22, 0.14), beard=True, prop="wrench")

    # Core Aldervale Townspeople & Clergy
    build_stylized_human("npc_martha.glb", scale_h=0.96, stout=1.04, hair_col=(0.34, 0.20, 0.12), tunic_col=(0.48, 0.20, 0.20), apron_col=(0.86, 0.82, 0.72), robe_skirt=True, hair_style="kerchief", prop="mug")
    build_stylized_human("npc_greg.glb", scale_h=1.02, stout=1.22, hair_col=(0.30, 0.22, 0.16), tunic_col=(0.56, 0.50, 0.40), pants_col=(0.26, 0.22, 0.18), hat_style="cap", prop="ledger")
    build_stylized_human("npc_baldo.glb", scale_h=0.96, hair_col=(0.74, 0.74, 0.72), tunic_col=(0.16, 0.16, 0.19), trim_col=(0.76, 0.60, 0.26), robe_skirt=True, hair_style="tonsure", prop="staff")
    build_stylized_human("npc_marco.glb", scale_h=1.05, stout=0.94, hair_col=(0.10, 0.10, 0.12), tunic_col=(0.12, 0.12, 0.15), cloak_col=(0.10, 0.10, 0.13), trim_col=(0.74, 0.76, 0.80), robe_skirt=True, hair_style="short")

    # Fringe & Mystery Witnesses
    build_stylized_human("npc_agnes.glb", scale_h=0.94, hair_col=(0.58, 0.56, 0.54), tunic_col=(0.26, 0.34, 0.24), cloak_col=(0.22, 0.28, 0.20), robe_skirt=True, hair_style="hood", prop="basket")
    build_stylized_human("npc_roderick.glb", scale_h=1.04, stout=1.06, hair_col=(0.28, 0.24, 0.20), tunic_col=(0.24, 0.28, 0.32), cloak_col=(0.18, 0.22, 0.24), hat_style="cap", beard=True, prop="pole")
    build_stylized_human("npc_toby.glb", scale_h=0.72, stout=0.92, hair_col=(0.22, 0.16, 0.12), tunic_col=(0.48, 0.42, 0.34), pants_col=(0.28, 0.24, 0.20), hair_style="messy", prop="sketchbook")
    build_stylized_human("npc_keller.glb", scale_h=1.04, hair_col=(0.20, 0.16, 0.12), tunic_col=(0.22, 0.32, 0.22), cloak_col=(0.18, 0.28, 0.18), hat_style="ranger_hat", scarf_mask=True, prop="bow")

    # Graveyard, Camp & Underground Sewer Denizens
    build_stylized_human("npc_yuri.glb", scale_h=1.02, stout=0.94, hair_col=(0.30, 0.28, 0.26), tunic_col=(0.26, 0.22, 0.18), cloak_col=(0.22, 0.19, 0.16), hat_style="wide_hat", prop="shovel")
    build_stylized_human("npc_sebastian.glb", scale_h=0.98, hair_col=(0.32, 0.26, 0.20), tunic_col=(0.36, 0.32, 0.26), cloak_col=(0.28, 0.24, 0.20), hair_style="hood", prop="stick")
    build_stylized_human("npc_buck.glb", scale_h=0.98, stout=1.06, hair_col=(0.22, 0.18, 0.16), tunic_col=(0.28, 0.20, 0.18), cloak_col=(0.18, 0.15, 0.14), hair_style="hood")
    build_stylized_human("npc_hawk.glb", scale_h=1.02, skin_col=(0.76, 0.68, 0.62), hair_col=(0.48, 0.46, 0.44), tunic_col=(0.46, 0.44, 0.40), hat_style="cap", beard=True, prop="pickaxe")
    build_stylized_human("npc_sparrow.glb", scale_h=0.76, stout=0.90, hair_col=(0.30, 0.20, 0.14), tunic_col=(0.34, 0.30, 0.28), pants_col=(0.22, 0.20, 0.18), hair_style="messy", prop="crowbar")
    build_stylized_human("npc_pete.glb", scale_h=1.00, stout=0.88, hair_col=(0.20, 0.18, 0.16), tunic_col=(0.24, 0.22, 0.28), hat_style="cap", prop="ledger")
    print("ALL 18 STYLIZED 3D BLENDER NPC CHARACTERS EXPORTED!")


if __name__ == "__main__":
    main()
