#!/usr/bin/env python3
"""
Blender 4.3 Wave 2 Genuine CC0 Quaternius + Kenney Landmark & Prop Assembler!
Completes the 100% CC0 visual overhaul across ALL 5 regions:
  Quarry:    house_quarry_cabin.glb, quarry_pump_house.glb, mine_tunnel_portal.glb, timber_road_gate.glb
  Harbor:    salt_warehouse.glb, reed_stilt_hut.glb, port_lighthouse.glb
  Cathedral: archive_hall.glb, city_gatehouse.glb, city_cloister_arcade.glb, city_terrace_balustrade.glb,
             chapel_belltower.glb, cathedral_facade.glb
  Market:    market_stall.glb, stall_herb_relic.glb, stall_fish_port.glb, medieval_wagon.glb
"""
import os
import math
import bpy
import bmesh

ROOT = "/Users/li/Desktop/Game1-"
SCRATCH = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f/scratch/cc0_packs"
QUAT_DIR = os.path.join(SCRATCH, "quaternius_px")
KENNEY_DIR = os.path.join(SCRATCH, "kenney", "Models", "GLB format")
OUT_DIR = os.path.join(ROOT, "assets/models")


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_part(filepath: str, loc=(0.0, 0.0, 0.0), rot_z_deg: float = 0.0, scale=(1.0, 1.0, 1.0)):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=filepath)
    added = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in added if o.parent is None]
    holder = bpy.data.objects.new("PartHolder", None)
    bpy.context.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.location = loc
    holder.rotation_euler = (0.0, 0.0, math.radians(rot_z_deg))
    holder.scale = scale
    return holder


def q(name: str, x=0.0, y=0.0, z=0.0, rot_z=0.0, scale=(1.0, 1.0, 1.0)):
    fp = os.path.join(QUAT_DIR, f"{name}.gltf")
    if not os.path.exists(fp):
        raise FileNotFoundError(f"Missing Quaternius module: {fp}")
    return import_part(fp, (x, y, z), rot_z, scale)


def k(name: str, x=0.0, y=0.0, z=0.0, rot_z=0.0, scale=(1.0, 1.0, 1.0)):
    fp = os.path.join(KENNEY_DIR, f"{name}.glb")
    if not os.path.exists(fp):
        raise FileNotFoundError(f"Missing Kenney module: {fp}")
    return import_part(fp, (x, y, z), rot_z, scale)


def add_wall_bay(wall_name, x, y, z, rot_z=0.0, door=None, door_frame=None, window=None, shutters=None):
    q(wall_name, x, y, z, rot_z)
    rad = math.radians(rot_z)
    cx, sx = math.cos(rad), math.sin(rad)
    if door_frame:
        q(door_frame, x, y, z, rot_z)
    if door:
        q(door, x - 0.51 * cx, y - 0.51 * sx, z, rot_z)
    if window:
        q(window, x, y, z, rot_z)
    if shutters:
        q(shutters, x, y, z, rot_z)


def build_box_story(nx, ny, z, front_specs, back_wall="Wall_UnevenBrick_Straight", side_wall="Wall_UnevenBrick_Straight", corner="Corner_Exterior_Brick", add_floor=True):
    hx, hy = nx * 1.0, ny * 1.0
    for i in range(nx):
        bx = -hx + 1.0 + i * 2.0
        sp = front_specs[i]
        add_wall_bay(sp["wall"], bx, -hy, z, 0.0, sp.get("door"), sp.get("door_frame"), sp.get("window"), sp.get("shutters"))
        q(back_wall, bx, hy, z, 180.0)
    for j in range(ny):
        by = -hy + 1.0 + j * 2.0
        q(side_wall, -hx, by, z, -90.0)
        q(side_wall, hx, by, z, 90.0)
    if corner:
        for cx, cy, cr in [(-hx, -hy, 0), (hx, -hy, 90), (hx, hy, 180), (-hx, hy, -90)]:
            q(corner, cx, cy, z, cr)
    if add_floor:
        for i in range(nx):
            for j in range(ny):
                q("Floor_WoodDark", -hx + 1.0 + i * 2.0, -hy + 1.0 + j * 2.0, z + 3.0, 0.0)


def make_mat(name, color=(0.5, 0.5, 0.5), roughness=0.88, metallic=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(name, size, loc, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(mat)
    return o


def finalize_pixel_materials():
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        for node in nt.nodes:
            if node.type == "TEX_IMAGE":
                node.interpolation = "Closest"
        ml = mat.name.lower()
        if "vine" in ml or "leaf" in ml or "tree" in ml:
            mat.blend_method = "CLIP"
            mat.alpha_threshold = 0.45
            mat.use_backface_culling = False
        if "windowglass" in ml and bsdf is not None:
            bsdf.inputs["Base Color"].default_value = (0.95, 0.72, 0.30, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.22
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (1.0, 0.72, 0.28, 1.0)
                bsdf.inputs["Emission Strength"].default_value = 1.35


def export_glb(filename: str, uniform_scale: float = 1.0):
    finalize_pixel_materials()
    if abs(uniform_scale - 1.0) > 1e-4:
        root_empty = bpy.data.objects.new("GlobalScale", None)
        bpy.context.collection.objects.link(root_empty)
        for o in list(bpy.data.objects):
            if o != root_empty and o.parent is None:
                o.parent = root_empty
        root_empty.scale = (uniform_scale, uniform_scale, uniform_scale)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT_DIR, filename),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"Exported CC0 Wave 2 -> {filename}")


# =============================================================================
# 1. WHITE STONE QUARRY BUILDINGS & STRUCTURES
# =============================================================================

def build_house_quarry_cabin():
    """Rugged Stone & Timber Foreman / Miner Cabin (2x2 bays) with crate & barrel outside."""
    clear_scene()
    build_box_story(
        2, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_4_Round"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_Plaster_WoodGrid",
        corner="Corner_Exterior_Wood",
    )
    q("Roof_RoundTiles_4x4", 0.0, 0.0, 3.0, 90.0)
    q("Roof_Front_Brick4", -2.0, 0.0, 3.0, -90.0)
    q("Roof_Front_Brick4", 2.0, 0.0, 3.0, 90.0)
    q("Prop_Chimney", 1.2, 0.8, 3.6, 0.0)
    k("detail-crate-ropes", 2.45, -1.2, 0.0, 12.0, (1.8, 1.8, 1.8))
    k("detail-barrel", -2.45, -1.0, 0.0, 0.0, (1.8, 1.8, 1.8))
    export_glb("house_quarry_cabin.glb", uniform_scale=1.08)


def build_quarry_pump_house():
    """2-story Industrial Quarry Stone Pump House (3x2 bays) with twin chimneys & Kenney hoist!"""
    clear_scene()
    build_box_story(
        3, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Closed"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_Brick", "door": "Door_8_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner="Corner_ExteriorWide_Brick",
    )
    build_box_story(
        3, 2, 3.0,
        front_specs=[
            {"wall": "Wall_Plaster_WoodGrid"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_Plaster_WoodGrid"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner="Corner_Exterior_Wood",
    )
    q("Roof_RoundTiles_4x6", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick4", -3.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick4", 3.0, 0.0, 6.0, 90.0)
    q("Prop_Chimney2", -2.0, 0.9, 6.6, 0.0, (1.15, 1.15, 1.45))
    q("Prop_Chimney2", 2.0, 0.9, 6.6, 0.0, (1.15, 1.15, 1.35))
    k("pulley-crate", 0.0, -2.4, 5.4, 180.0, (1.6, 1.6, 1.6))
    export_glb("quarry_pump_house.glb", uniform_scale=1.05)


def build_mine_tunnel_portal():
    """Fortified Stone & Heavy Timber Mine Shaft Portal using Kenney CC0 gate & timber cross-beams."""
    clear_scene()
    s = 2.4
    k("wall-fortified-gate", 0.0, 0.0, 0.0, 0.0, (s * 1.25, s * 1.3, s * 1.35))
    k("structure-cross", -s * 0.85, -s * 0.45, 0.0, 0.0, (1.6, 1.6, s * 1.3))
    k("structure-cross", s * 0.85, -s * 0.45, 0.0, 0.0, (1.6, 1.6, s * 1.3))
    k("wood-floor", 0.0, -s * 0.3, s * 1.25, 0.0, (s * 1.6, 1.8, 1.4))
    k("detail-crate-ropes", -s * 1.15, -s * 0.75, 0.0, 15.0, (1.9, 1.9, 1.9))
    k("barrels", s * 1.15, -s * 0.75, 0.0, -20.0, (1.9, 1.9, 1.9))
    export_glb("mine_tunnel_portal.glb")


def build_timber_road_gate():
    """Kenney CC0 Wooden Frontier Tollgate / Road Archway."""
    clear_scene()
    s = 2.4
    k("structure-wall-cross", -s * 0.95, 0.0, 0.0, 90.0, (1.5, 1.5, s * 1.25))
    k("structure-wall-cross", s * 0.95, 0.0, 0.0, 90.0, (1.5, 1.5, s * 1.25))
    k("wood-floor-railing", 0.0, 0.0, s * 1.2, 0.0, (s * 1.45, 1.8, 1.5))
    k("roof-side", 0.0, 0.0, s * 1.75, 0.0, (s * 1.5, 1.9, 1.4))
    export_glb("timber_road_gate.glb")


# =============================================================================
# 2. GREYWATER PORT BUILDINGS & LIGHTHOUSE
# =============================================================================

def build_salt_warehouse():
    """Grand 2-story 4x2 bay (8m x 4m) Harbor Salt & Nitro-Oil Warehouse with cargo hoist!"""
    clear_scene()
    build_box_story(
        4, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Closed"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_Brick", "door": "Door_8_Round"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_Brick", "door": "Door_8_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner="Corner_ExteriorWide_Brick",
    )
    build_box_story(
        4, 2, 3.0,
        front_specs=[
            {"wall": "Wall_Plaster_WoodGrid"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_WoodGrid"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner="Corner_Exterior_Wood",
    )
    q("Roof_RoundTiles_4x8", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick4", -4.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick4", 4.0, 0.0, 6.0, 90.0)
    q("Roof_Dormer_RoundTile", 0.0, -1.65, 6.65, -90.0)
    k("pulley-crate", 0.0, -2.55, 5.5, 180.0, (1.6, 1.6, 1.6))
    k("barrels", -3.4, -2.5, 0.0, 15.0, (2.1, 2.1, 2.1))
    k("detail-crate-ropes", 3.2, -2.5, 0.0, -12.0, (2.1, 2.1, 2.1))
    export_glb("salt_warehouse.glb", uniform_scale=1.08)


def build_reed_stilt_hut():
    """Fisherman's Stilt Cabin raised on Kenney wooden pilings & timber deck!"""
    clear_scene()
    # Raised stilt deck (z = 1.2m)
    for ix in (-1.0, 1.0):
        for iy in (-1.5, 0.0, 1.5):
            k("structure-pole", ix * 1.4, iy, 0.0, 0.0, (1.5, 1.5, 1.35))
    k("wood-floor", -1.0, -0.5, 1.2, 0.0, (2.2, 2.8, 1.2))
    k("wood-floor", 1.0, -0.5, 1.2, 0.0, (2.2, 2.8, 1.2))
    # Cozy Quaternius cabin sitting cleanly on z = 1.2m deck
    build_box_story(
        2, 2, 1.2,
        front_specs=[
            {"wall": "Wall_Plaster_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_4_Round"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner="Corner_Exterior_Wood",
    )
    q("Roof_RoundTiles_4x4", 0.0, 0.0, 4.2, 90.0)
    q("Roof_Front_Brick4", -2.0, 0.0, 4.2, -90.0)
    q("Roof_Front_Brick4", 2.0, 0.0, 4.2, 90.0)
    q("Prop_Vine4", 1.7, -2.12, 1.4, 0.0)
    k("stairs-wood", -1.0, -2.8, 0.0, 180.0, (1.6, 1.5, 1.25))
    export_glb("reed_stilt_hut.glb", uniform_scale=0.95)


def build_port_lighthouse():
    """Tall Iconic Coastal Stone Lighthouse (Kenney pixel stone tower + gallery + Quaternius lantern spire!)."""
    clear_scene()
    s = 2.6
    k("tower-paint-base", 0.0, 0.0, 0.0, 0.0, (s * 1.15, s * 1.15, s))
    k("tower-paint", 0.0, 0.0, 1.0 * s, 0.0, (s * 1.05, s * 1.05, s))
    k("tower-paint", 0.0, 0.0, 2.0 * s, 0.0, (s * 0.96, s * 0.96, s))
    k("tower", 0.0, 0.0, 3.0 * s, 0.0, (s * 0.90, s * 0.90, s * 0.85))
    k("overhang-round-railing", 0.0, 0.0, 3.85 * s, 0.0, (s * 1.08, s * 1.08, s * 0.9))
    # Glowing lantern chamber using 4 Quaternius arched windows arranged in a square!
    lz = 3.85 * s - 0.85
    for ang, ox, oy in [(0, 0.0, -0.9), (90, 0.9, 0.0), (180, 0.0, 0.9), (-90, -0.9, 0.0)]:
        q("Window_Thin_Round1", ox, oy, lz, ang, (1.1, 1.1, 1.1))
    q("Roof_Tower_RoundTiles", 0.0, 0.0, 3.85 * s + 1.85, 0.0, (0.95, 0.95, 1.05))
    export_glb("port_lighthouse.glb")


# =============================================================================
# 3. ST. THOMAS CATHEDRAL CITY & PRIORY LANDMARKS
# =============================================================================

def build_archive_hall():
    """Grand 2-story 4x3 bay (8m x 6m) Civic Audit & Customs Archive Hall."""
    clear_scene()
    build_box_story(
        4, 3, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_Door_RoundInset", "door_frame": "DoorFrame_Round_Brick", "door": "Door_1_Round"},
            {"wall": "Wall_Plaster_Door_RoundInset", "door_frame": "DoorFrame_Round_Brick", "door": "Door_1_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner="Corner_ExteriorWide_Brick",
    )
    build_box_story(
        4, 3, 3.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner="Corner_ExteriorWide_Brick",
    )
    # Central 2nd floor balcony + grand roof & twin dormers
    q("Floor_WoodDark_Half1", -1.0, -4.0, 3.0, 0.0)
    q("Floor_WoodDark_Half1", 1.0, -4.0, 3.0, 0.0)
    q("Balcony_Simple_Straight", -1.0, -3.0, 3.0, 0.0)
    q("Balcony_Simple_Straight", 1.0, -3.0, 3.0, 0.0)
    q("Roof_RoundTiles_6x8", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick6", -4.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick6", 4.0, 0.0, 6.0, 90.0)
    q("Roof_Dormer_RoundTile", -1.8, -2.5, 6.9, -90.0)
    q("Roof_Dormer_RoundTile", 1.8, -2.5, 6.9, -90.0)
    q("Prop_Chimney2", 3.1, 1.4, 6.8, 0.0)
    q("Prop_Vine9", -3.6, -3.12, 0.2, 0.0)
    export_glb("archive_hall.glb", uniform_scale=1.12)


def build_city_gatehouse():
    """Monumental Twin-Tower Fortified City Gatehouse (Kenney pixel towers + Quaternius spires!)."""
    clear_scene()
    s = 2.6
    # Central arched gate
    k("wall-fortified-gate", 0.0, 0.0, 0.0, 0.0, (s * 1.45, s * 1.2, s * 1.55))
    k("battlement", 0.0, 0.0, s * 1.55, 0.0, (s * 1.45, s * 1.2, s))
    # Twin flanking towers
    for tx in (-s * 1.35, s * 1.35):
        k("tower-paint-base", tx, 0.0, 0.0, 0.0, (s, s, s))
        k("tower-paint", tx, 0.0, s, 0.0, (s, s, s))
        k("tower-paint", tx, 0.0, 2.0 * s, 0.0, (s, s, s))
        q("Roof_Tower_RoundTiles", tx, 0.0, 3.0 * s - 0.1, 0.0, (1.12, 1.12, 1.12))
    export_glb("city_gatehouse.glb")


def build_city_cloister_arcade():
    """Authentic 14m Quaternius Stone Cloister Arcade (6 arched bays + terracotta pitched roof!)."""
    clear_scene()
    for i in range(6):
        bx = -5.0 + i * 2.0
        q("Wall_Arch", bx, -1.5, 0.0, 0.0)
        q("Wall_UnevenBrick_Straight", bx, 1.5, 0.0, 180.0)
        q("Floor_Brick", bx, 0.0, 0.02, 0.0)
    q("Wall_UnevenBrick_Straight", -6.0, 0.0, 0.0, -90.0)
    q("Wall_UnevenBrick_Straight", 6.0, 0.0, 0.0, 90.0)
    # Two adjacent 4x6 roofs (rotated 90 deg -> 6m wide each = 12m total)
    q("Roof_RoundTiles_4x6", -3.0, 0.0, 3.0, 90.0)
    q("Roof_RoundTiles_4x6", 3.0, 0.0, 3.0, 90.0)
    q("Roof_Front_Brick4", -6.0, 0.0, 3.0, -90.0)
    q("Roof_Front_Brick4", 6.0, 0.0, 3.0, 90.0)
    q("Prop_Vine1", -4.2, -1.62, 0.1, 0.0)
    q("Prop_Vine5", 3.8, -1.62, 0.1, 0.0)
    export_glb("city_cloister_arcade.glb", uniform_scale=1.08)


def build_city_terrace_balustrade():
    """Waist-high 8m Stone Terrace Balustrade built from Kenney CC0 battlements & corner piers!"""
    clear_scene()
    for ix in (-3.0, -1.0, 1.0, 3.0):
        k("battlement", ix, 0.0, 0.0, 0.0, (2.0, 1.4, 1.15))
    k("column", -4.0, 0.0, 0.0, 0.0, (1.4, 1.4, 1.4))
    k("column", 4.0, 0.0, 0.0, 0.0, (1.4, 1.4, 1.4))
    export_glb("city_terrace_balustrade.glb")


def build_chapel_belltower():
    """Tall Stone Priory Belltower (Quaternius 2x2 masonry shaft + open arched belfry + spire!)."""
    clear_scene()
    for iz in (0.0, 3.0):
        build_box_story(
            2, 2, iz,
            front_specs=[
                {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
                {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
            ],
            back_wall="Wall_UnevenBrick_Straight",
            side_wall="Wall_UnevenBrick_Straight",
            corner="Corner_ExteriorWide_Brick",
        )
    # Open arched belfry tier at z = 6.0m
    for i in (-1.0, 1.0):
        q("Wall_Arch", i, -2.0, 6.0, 0.0)
        q("Wall_Arch", i, 2.0, 6.0, 180.0)
        q("Wall_Arch", -2.0, i, 6.0, -90.0)
        q("Wall_Arch", 2.0, i, 6.0, 90.0)
    for cx, cy, cr in [(-2, -2, 0), (2, -2, 90), (2, 2, 180), (-2, 2, -90)]:
        q("Corner_ExteriorWide_Brick", cx, cy, 6.0, cr)
    q("Roof_Tower_RoundTiles", 0.0, 0.0, 8.95, 0.0, (1.15, 1.15, 1.25))
    export_glb("chapel_belltower.glb", uniform_scale=0.88)


def build_cathedral_facade():
    """Monumental Twin-Spire St. Thomas Cathedral built 100% from Quaternius CC0 stone modules!"""
    clear_scene()
    # Central Nave (5 bays = 10m wide x 3 bays = 6m deep, 2 stories tall!)
    build_box_story(
        5, 3, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_Plaster_Door_RoundInset", "door_frame": "DoorFrame_Round_Brick", "door": "Door_1_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner="Corner_ExteriorWide_Brick",
    )
    build_box_story(
        5, 3, 3.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner="Corner_ExteriorWide_Brick",
    )
    q("Roof_RoundTiles_6x10", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick6", -5.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick6", 5.0, 0.0, 6.0, 90.0)
    # Twin Monumental Flanking Cathedral Belltowers at X = -6.2 and X = +6.2!
    for tx in (-6.2, 6.2):
        for tz in (0.0, 3.0, 6.0):
            for ang, ox, oy in [(0, 0.0, -1.0), (180, 0.0, 1.0), (-90, -1.0, 0.0), (90, 1.0, 0.0)]:
                if tz == 6.0:
                    q("Wall_Arch", tx + ox, oy - 1.5, tz, ang)
                else:
                    add_wall_bay("Wall_UnevenBrick_Window_Thin_Round", tx + ox, oy - 1.5, tz, ang, window="Window_Thin_Round1")
            for cx, cy, cr in [(-1, -1, 0), (1, -1, 90), (1, 1, 180), (-1, 1, -90)]:
                q("Corner_ExteriorWide_Brick", tx + cx, cy - 1.5, tz, cr)
        q("Roof_Tower_RoundTiles", tx, -1.5, 8.95, 0.0, (0.95, 0.95, 1.35))
    # Grand stone steps leading up to main Cathedral portal
    q("Stairs_Exterior_Straight", 0.0, -4.0, 0.0, 0.0, (1.4, 0.55, 1.0))
    export_glb("cathedral_facade.glb", uniform_scale=1.12)


# =============================================================================
# 4. CC0 MARKET STALLS + MEDIEVAL CARGO WAGON!
# =============================================================================

def build_cc0_stall(filename, col_a, col_b, variant):
    """Market stall built from Kenney CC0 64x64 timber posts, barrels, crates + weathered striped awning!"""
    clear_scene()
    m_cl_a = make_mat("stall_linen_a", color=col_a, roughness=0.92)
    m_cl_b = make_mat("stall_linen_b", color=col_b, roughness=0.92)
    m_wood = make_mat("stall_timber_dark", color=(0.26, 0.18, 0.11), roughness=0.88)
    m_amber = make_mat("stall_amber_glass", color=(0.45, 0.25, 0.10), roughness=0.28)
    m_green = make_mat("stall_emerald_glass", color=(0.15, 0.34, 0.22), roughness=0.28)
    m_bread = make_mat("stall_bread", color=(0.64, 0.44, 0.22), roughness=0.90)
    m_fish = make_mat("stall_fish", color=(0.50, 0.58, 0.68), roughness=0.36, metallic=0.35)

    # Sturdy timber base built from Kenney pixel wood crates/floor + dark oak frame!
    k("wood-floor", -0.65, 0.0, 0.72, 0.0, (1.45, 1.25, 1.1))
    k("wood-floor", 0.65, 0.0, 0.72, 0.0, (1.45, 1.25, 1.1))
    k("detail-crate", -0.65, 0.0, 0.0, 0.0, (2.2, 1.75, 1.45))
    k("detail-crate", 0.65, 0.0, 0.0, 0.0, (2.2, 1.75, 1.45))
    # Corner timber posts
    for px in (-1.32, 1.32):
        add_box("PostF", (0.14, 0.14, 2.25), (px, -0.54, 1.12), m_wood)
        add_box("PostB", (0.14, 0.14, 2.60), (px, 0.54, 1.30), m_wood)
    add_box("BeamF", (2.82, 0.12, 0.12), (0.0, -0.54, 2.22), m_wood)
    add_box("BeamB", (2.82, 0.12, 0.12), (0.0, 0.54, 2.56), m_wood)

    # Sloped weathered striped medieval linen awning (faces -Y Blender = +Z Godot camera!)
    n_stripes = 7
    sw = 2.94 / n_stripes
    for i in range(n_stripes):
        sx = -1.47 + (i + 0.5) * sw
        ms = m_cl_a if i % 2 == 0 else m_cl_b
        add_box(f"Awn_{i}", (sw + 0.01, 1.65, 0.08), (sx, -0.05, 2.40), ms, rot=(math.radians(-17.0), 0.0, 0.0))
        add_box(f"Val_{i}", (sw + 0.01, 0.06, 0.24), (sx, -0.82, 2.06), ms)

    # Genuine Kenney 64x64 pixel barrel beside stall
    k("detail-barrel", -1.68, -0.18, 0.0, 20.0, (1.85, 1.85, 1.85))
    if variant == "market":
        k("detail-crate-small", 0.58, -0.04, 0.84, 10.0, (1.4, 1.4, 1.1))
        for lx in (-0.85, -0.55, -0.25):
            add_box("Loaf", (0.22, 0.34, 0.15), (lx, -0.05, 0.94), m_bread, rot=(0, 0, 0.15))
    elif variant == "herb":
        q("Prop_Vine2", -1.15, -0.60, 0.85, 0.0, (0.55, 0.55, 0.55))
        for bi, (bx, hb, mb) in enumerate([(0.25, 0.34, m_amber), (0.48, 0.28, m_green), (0.72, 0.38, m_amber), (0.94, 0.26, m_green)]):
            bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.07, depth=hb, location=(bx, -0.08, 0.86 + hb * 0.5))
            bpy.context.active_object.data.materials.append(mb)
    elif variant == "fish":
        k("detail-crate-ropes", 1.62, -0.15, 0.0, -15.0, (1.55, 1.55, 1.55))
        for fx in (-0.65, 0.45):
            for i in range(3):
                add_box("Fish", (0.20, 0.46, 0.08), (fx - 0.24 + i * 0.24, -0.06, 0.94), m_fish, rot=(0.08, 0, 0.16 * (i - 1)))

    export_glb(filename)


def build_medieval_wagon():
    """Genuine Quaternius CC0 Medieval Wooden Cargo Wagon loaded cleanly inside the bed between the wheels!"""
    clear_scene()
    q("Prop_Wagon", 0.0, 0.0, 0.0, 0.0, (1.05, 1.05, 1.05))
    # Prop_Wagon bed spans Y_blender ~ [+0.8, +2.8] over the axle; center cargo neatly inside the wooden box!
    k("detail-crate-ropes", -0.26, 1.55, 0.68, 12.0, (1.55, 1.55, 1.55))
    k("detail-barrel", 0.34, 1.65, 0.68, -18.0, (1.55, 1.55, 1.55))
    k("detail-crate-small", 0.02, 2.25, 0.68, 18.0, (1.45, 1.45, 1.45))
    export_glb("medieval_wagon.glb")


def main():
    build_house_quarry_cabin()
    build_quarry_pump_house()
    build_mine_tunnel_portal()
    build_timber_road_gate()
    build_salt_warehouse()
    build_reed_stilt_hut()
    build_port_lighthouse()
    build_archive_hall()
    build_city_gatehouse()
    build_city_cloister_arcade()
    build_city_terrace_balustrade()
    build_chapel_belltower()
    build_cathedral_facade()
    build_cc0_stall("market_stall.glb", (0.50, 0.18, 0.15), (0.82, 0.76, 0.64), "market")
    build_cc0_stall("stall_herb_relic.glb", (0.20, 0.36, 0.24), (0.80, 0.74, 0.62), "herb")
    build_cc0_stall("stall_fish_port.glb", (0.18, 0.28, 0.44), (0.80, 0.76, 0.66), "fish")
    build_medieval_wagon()
    print("=== ALL 17 WAVE 2 CC0 LANDMARKS, STALLS & WAGON EXPORTED! ===")


if __name__ == "__main__":
    main()
