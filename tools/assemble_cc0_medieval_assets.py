#!/usr/bin/env python3
"""
Blender 4.3 Genuine CC0 Human-Crafted Medieval Architecture & Props Assembler!
Assembles ALL town buildings, rowhouse blocks, watchtowers, city walls, gates, stairs,
barrels, crates & docks directly from genuine CC0 modular 3D packs:
  - Quaternius Medieval Village MegaKit (CC0 1.0) — real recessed doors, mullioned windows,
    open shutters, timber overhangs, cross-braced balconies, round-tile pitched roofs,
    dormers, chimneys & climbing ivy vines!
  - Kenney Retro Fantasy Kit (CC0 1.0) — genuine 64x64 pixel-art towers, battlements,
    fortified gates/walls, wooden catwalks, pulleys, ladders, barrels & crates!

Coordinate convention verified from glTF bounds:
  - Quaternius walls have width=2.0m (X in [-1,1]), height=3.0m (Y_gltf in [0,3.12]),
    exterior facing +Z_gltf (which imports to Blender -Y, and exports right back to Godot +Z!).
  - Therefore building at Blender (X, Y, Z) with front wall at negative Blender Y
    automatically faces Godot +Z (directly toward the HD-2D camera) with ZERO flips!
"""
import os
import math
import bpy

ROOT = "/Users/li/Desktop/Game1-"
SCRATCH = "/Users/li/.gemini/antigravity/brain/57e174a0-a7a2-4fde-85f1-f01e0ee1754f/scratch/cc0_packs"
QUAT_DIR = os.path.join(SCRATCH, "quaternius_px")
KENNEY_DIR = os.path.join(SCRATCH, "kenney", "Models", "GLB format")
OUT_DIR = os.path.join(ROOT, "assets/models")

# Keep one cached Blender scene clear per exported model
def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_part(filepath: str, loc=(0.0, 0.0, 0.0), rot_z_deg: float = 0.0, scale=(1.0, 1.0, 1.0)):
    """Imports a glTF/GLB modular piece and places its root hierarchy cleanly at Blender (x, y, z)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=filepath)
    added = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in added if o.parent is None]
    # Wrap in an empty so rotation/scale applies cleanly around part's local origin
    holder = bpy.data.objects.new("PartHolder", None)
    bpy.context.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.location = loc
    holder.rotation_euler = (0.0, 0.0, math.radians(rot_z_deg))
    holder.scale = scale
    return holder


def q(name: str, x=0.0, y=0.0, z=0.0, rot_z=0.0, scale=(1.0, 1.0, 1.0)):
    """Place a Quaternius Medieval Village MegaKit CC0 piece at Blender (x, y, z) where -Y is Godot +Z front."""
    fp = os.path.join(QUAT_DIR, f"{name}.gltf")
    if not os.path.exists(fp):
        raise FileNotFoundError(f"Missing Quaternius module: {fp}")
    return import_part(fp, (x, y, z), rot_z, scale)


def k(name: str, x=0.0, y=0.0, z=0.0, rot_z=0.0, scale=(1.0, 1.0, 1.0)):
    """Place a Kenney Retro Fantasy Kit CC0 piece at Blender (x, y, z)."""
    fp = os.path.join(KENNEY_DIR, f"{name}.glb")
    if not os.path.exists(fp):
        raise FileNotFoundError(f"Missing Kenney module: {fp}")
    return import_part(fp, (x, y, z), rot_z, scale)


def finalize_pixel_materials():
    """Set Closest (nearest-neighbor) texture interpolation & warm window glass on all imported CC0 materials."""
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        for node in nt.nodes:
            if node.type == "TEX_IMAGE":
                node.interpolation = "Closest"
        # Clean alpha clip for Quaternius vine leaves & Kenney trees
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
    print(f"Exported CC0 asset -> {filename}")


def add_wall_bay(wall_name, x, y, z, rot_z=0.0, door=None, door_frame=None, window=None, shutters=None):
    """Places a 2m Quaternius wall bay + optional recessed door/frame or window/open shutters."""
    q(wall_name, x, y, z, rot_z)
    # Local +X/-Y offset helper for rot_z
    rad = math.radians(rot_z)
    cx, sx = math.cos(rad), math.sin(rad)
    if door_frame:
        q(door_frame, x, y, z, rot_z)
    if door:
        # Door hinge is at local X=0 with blade extending to +1.07 -> shift -0.51 along local +X to center!
        dx = -0.51 * cx
        dy = -0.51 * sx
        q(door, x + dx, y + dy, z, rot_z)
    if window:
        q(window, x, y, z, rot_z)
    if shutters:
        q(shutters, x, y, z, rot_z)


def build_box_floor_walls(
    nx: int,
    ny: int,
    z: float,
    front_specs,
    back_wall="Wall_UnevenBrick_Straight",
    side_wall="Wall_UnevenBrick_Straight",
    corner_piece="Corner_Exterior_Wood",
    add_floor=True,
    floor_piece="Floor_WoodDark",
    side_windows=False,
):
    """
    Builds a crisp closed rectangular story of nx bays (X: 2m each) by ny bays (Y: 2m each)
    centered around (0, 0) at elevation z.
    Front wall is at y = -ny (facing -Y in Blender = +Z Godot camera!).
    Back wall is at y = +ny (facing +Y in Blender = -Z Godot north, rot_z = 180).
    Left wall is at x = -nx (facing -X, rot_z = -90).
    Right wall is at x = +nx (facing +X, rot_z = +90).
    """
    half_x = nx * 1.0  # total width = 2*nx
    half_y = ny * 1.0  # total depth = 2*ny

    # Front bays (rot_z = 0 -> faces Blender -Y = Godot +Z camera!)
    for i in range(nx):
        bx = -half_x + 1.0 + i * 2.0
        spec = front_specs[i]
        add_wall_bay(
            spec["wall"],
            bx, -half_y, z, 0.0,
            door=spec.get("door"),
            door_frame=spec.get("door_frame"),
            window=spec.get("window"),
            shutters=spec.get("shutters"),
        )

    # Back bays (rot_z = 180 -> faces Blender +Y)
    for i in range(nx):
        bx = -half_x + 1.0 + i * 2.0
        q(back_wall, bx, half_y, z, 180.0)

    # Left bays (rot_z = -90 -> exterior faces Blender -X)
    for j in range(ny):
        by = -half_y + 1.0 + j * 2.0
        if side_windows and j == ny // 2:
            add_wall_bay("Wall_Plaster_Window_Wide_Round", -half_x, by, z, -90.0,
                         window="Window_Wide_Round1", shutters="WindowShutters_Wide_Round_Open")
        else:
            q(side_wall, -half_x, by, z, -90.0)

    # Right bays (rot_z = +90 -> exterior faces Blender +X)
    for j in range(ny):
        by = -half_y + 1.0 + j * 2.0
        if side_windows and j == ny // 2:
            add_wall_bay("Wall_Plaster_Window_Wide_Round", half_x, by, z, 90.0,
                         window="Window_Wide_Round1", shutters="WindowShutters_Wide_Round_Open")
        else:
            q(side_wall, half_x, by, z, 90.0)

    # 4 Exterior vertical corner beams/stone quoins
    if corner_piece:
        q(corner_piece, -half_x, -half_y, z, 0.0)
        q(corner_piece, half_x, -half_y, z, 90.0)
        q(corner_piece, half_x, half_y, z, 180.0)
        q(corner_piece, -half_x, half_y, z, -90.0)

    # Solid interior ceiling/floor deck so zero daylight leaks inside recessed windows!
    if add_floor:
        for i in range(nx):
            for j in range(ny):
                bx = -half_x + 1.0 + i * 2.0
                by = -half_y + 1.0 + j * 2.0
                q(floor_piece, bx, by, z + 3.0, 0.0)


# =============================================================================
# 1. QUATERNIUS CC0 MODULAR MEDIEVAL BUILDINGS (100% REAL 3D GEOMETRY!)
# =============================================================================

def build_house_tavern():
    """Grand 2-story 3x2 bay Medieval Tavern (6m x 4m, scaled 1.05 -> 6.3m wide x 4.2m deep)."""
    clear_scene()
    # Ground floor (3 bays x 2 bays): Uneven stone brick with central arched door & wide glowing windows
    build_box_floor_walls(
        3, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_1_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_Exterior_Brick",
    )
    # 2nd floor (3 bays x 2 bays): Timber-framed plaster with protruding wooden balconies & arched windows
    build_box_floor_walls(
        3, 2, 3.0,
        front_specs=[
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_2_Round"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner_piece="Corner_Exterior_Wood",
        side_windows=True,
    )
    # Real 3D protruding wooden balcony on 2nd floor center + floor deck underneath!
    q("Floor_WoodDark_Half1", 0.0, -3.0, 3.0, 0.0)
    q("Balcony_Cross_Straight", 0.0, -2.0, 3.0, 0.0)
    q("Prop_Support", -0.85, -2.15, 2.35, 0.0)
    q("Prop_Support", 0.85, -2.15, 2.35, 0.0)
    # Round-tile pitched roof (4x6 rotated 90 deg -> ridge runs along X across 6m width, depth 4m!)
    q("Roof_RoundTiles_4x6", 0.0, 0.0, 6.0, 90.0)
    # Gable triangles closing Left (x=-3) and Right (x=+3) 4m ends
    q("Roof_Front_Brick4", -3.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick4", 3.0, 0.0, 6.0, 90.0)
    # Front dormer window + stone chimney + climbing vines
    q("Roof_Dormer_RoundTile", 0.0, -1.65, 6.65, -90.0)
    q("Prop_Chimney", 2.1, 0.8, 6.5, 0.0)
    q("Prop_Vine1", -2.5, -2.15, 0.2, 0.0)
    q("Prop_Vine2", 2.4, -2.15, 2.6, 0.0)
    export_glb("house_tavern.glb", uniform_scale=1.02)


def build_house_lamp_shop():
    """2-story 2x2 bay Merchant & Lamp Shop with timber overhang, open shutters & chimney (4.6m wide)."""
    clear_scene()
    build_box_floor_walls(
        2, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_Brick", "door": "Door_2_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_Exterior_Brick",
    )
    build_box_floor_walls(
        2, 2, 3.0,
        front_specs=[
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner_piece="Corner_Exterior_Wood",
        side_windows=True,
    )
    # Protruding front balcony railing across both 2nd-floor bays
    q("Floor_WoodDark_Half1", -1.0, -3.0, 3.0, 0.0)
    q("Floor_WoodDark_Half1", 1.0, -3.0, 3.0, 0.0)
    q("Balcony_Simple_Straight", -1.0, -2.0, 3.0, 0.0)
    q("Balcony_Simple_Straight", 1.0, -2.0, 3.0, 0.0)
    # Pitched terracotta roof + front-facing brick gable!
    q("Roof_RoundTiles_4x4", 0.0, 0.0, 6.0, 0.0)
    q("Roof_Front_Brick4", 0.0, -2.0, 6.0, 0.0)
    q("Roof_Front_Brick4", 0.0, 2.0, 6.0, 180.0)
    q("Window_Roof_Wide", 0.0, -2.05, 6.2, 0.0)
    q("Prop_Chimney2", 1.5, 0.8, 6.4, 0.0)
    q("Prop_Vine5", -1.8, -2.12, 0.2, 0.0)
    export_glb("house_lamp_shop.glb", uniform_scale=1.08)


def build_house_cottage():
    """Cozy 1-story + steep attic gable Stone & Timber Village Cottage (2x2 bays)."""
    clear_scene()
    build_box_floor_walls(
        2, 2, 0.0,
        front_specs=[
            {"wall": "Wall_Plaster_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_4_Round"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_Exterior_Wood",
        side_windows=True,
    )
    q("Roof_RoundTiles_4x4", 0.0, 0.0, 3.0, 90.0)
    q("Roof_Front_Brick4", -2.0, 0.0, 3.0, -90.0)
    q("Roof_Front_Brick4", 2.0, 0.0, 3.0, 90.0)
    q("Roof_Dormer_RoundTile", 0.0, -1.65, 3.65, -90.0)
    q("Prop_Chimney", -1.3, 0.9, 3.6, 0.0)
    q("Prop_Vine4", 1.7, -2.12, 0.2, 0.0)
    export_glb("house_cottage.glb", uniform_scale=1.10)


def build_house_herbalist():
    """Ivy-draped 2-story Apothecary House (2x2 bays, stone base + timber upper + vines)."""
    clear_scene()
    build_box_floor_walls(
        2, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_8_Round"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_Exterior_Wood",
    )
    build_box_floor_walls(
        2, 2, 3.0,
        front_specs=[
            {"wall": "Wall_Plaster_Window_Thin_Round", "window": "Window_Thin_Round1", "shutters": "WindowShutters_Thin_Round_Open"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner_piece="Corner_Exterior_Wood",
    )
    q("Roof_RoundTiles_4x4", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick4", -2.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick4", 2.0, 0.0, 6.0, 90.0)
    q("Prop_Chimney", 1.4, 0.7, 6.4, 0.0)
    q("Prop_Vine1", -1.6, -2.12, 0.2, 0.0)
    q("Prop_Vine2", -1.2, -2.12, 2.8, 0.0)
    q("Prop_Vine6", 1.7, -2.12, 2.5, 0.0)
    export_glb("house_herbalist.glb", uniform_scale=1.06)


def build_house_city_manor():
    """Grand 2-story Noble Stone Townhouse with ornate wrought-iron balcony & twin dormers (3x2 bays)."""
    clear_scene()
    build_box_floor_walls(
        3, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_Door_RoundInset", "door_frame": "DoorFrame_Round_Brick", "door": "Door_1_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_ExteriorWide_Brick",
    )
    build_box_floor_walls(
        3, 2, 3.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_ExteriorWide_Brick",
    )
    q("Floor_WoodDark_Half1", 0.0, -3.0, 3.0, 0.0)
    q("Balcony_Simple_Straight", 0.0, -2.0, 3.0, 0.0)
    q("Roof_RoundTiles_4x6", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick4", -3.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick4", 3.0, 0.0, 6.0, 90.0)
    q("Roof_Dormer_RoundTile", -1.4, -1.65, 6.65, -90.0)
    q("Roof_Dormer_RoundTile", 1.4, -1.65, 6.65, -90.0)
    q("Prop_Chimney2", 2.2, 0.8, 6.5, 0.0)
    export_glb("house_city_manor.glb", uniform_scale=0.92)


def build_house_priory_hall():
    """Grand 2-story Stone Cloister & Orphanage Hall (3x2 bays)."""
    clear_scene()
    build_box_floor_walls(
        3, 2, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_Brick", "door": "Door_1_Round"},
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_ExteriorWide_Brick",
    )
    build_box_floor_walls(
        3, 2, 3.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1"},
            {"wall": "Wall_UnevenBrick_Window_Thin_Round", "window": "Window_Thin_Round1"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_ExteriorWide_Brick",
    )
    q("Roof_RoundTiles_4x6", 0.0, 0.0, 6.0, 90.0)
    q("Roof_Front_Brick4", -3.0, 0.0, 6.0, -90.0)
    q("Roof_Front_Brick4", 3.0, 0.0, 6.0, 90.0)
    q("Prop_Chimney2", -2.1, 0.7, 6.5, 0.0)
    q("Prop_Vine9", 2.6, -2.12, 0.3, 0.0)
    export_glb("house_priory_hall.glb", uniform_scale=1.04)


def build_house_watermill():
    """Riverside 2-story Stone & Timber Watermill with Kenney cargo hoist (2x3 bays)."""
    clear_scene()
    build_box_floor_walls(
        2, 3, 0.0,
        front_specs=[
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_4_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_UnevenBrick_Straight",
        side_wall="Wall_UnevenBrick_Straight",
        corner_piece="Corner_Exterior_Brick",
    )
    build_box_floor_walls(
        2, 3, 3.0,
        front_specs=[
            {"wall": "Wall_Plaster_WoodGrid"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        back_wall="Wall_Plaster_WoodGrid",
        side_wall="Wall_Plaster_WoodGrid",
        corner_piece="Corner_Exterior_Wood",
    )
    q("Roof_RoundTiles_4x6", 0.0, 0.0, 6.0, 0.0)
    q("Roof_Front_Brick4", 0.0, -3.0, 6.0, 0.0)
    q("Roof_Front_Brick4", 0.0, 3.0, 6.0, 180.0)
    k("pulley-crate", -0.8, -3.25, 5.2, 180.0, (1.4, 1.4, 1.4))
    q("Prop_Chimney", 1.3, 1.2, 6.4, 0.0)
    export_glb("house_watermill.glb", uniform_scale=0.95)


def build_city_rowhouse_block():
    """
    Monumental 3-Unit Shoulder-to-Shoulder European Medieval Rowhouse Street Block (~14.5m wide)!
    Unit L (x=-4.6): 2-story Half-Timbered Apothecary with gabled front & vines
    Unit C (x=0.0):  2-story Grand Stone Manor with recessed arched portal, iron balcony & dormer
    Unit R (x=+4.6): 2-story Merchant Townhouse with wide wooden balcony & open shutters
    """
    clear_scene()

    def build_subhouse(ox, oy, f1_specs, f2_specs, f1_side, f2_side, f1_corner, f2_corner, gable_front, balcony_kind, has_dormer, vine_x):
        # 2 bays wide (4m) x 2 bays deep (4m) shifted by (ox, oy)
        for i, spec in enumerate(f1_specs):
            bx = ox - 1.0 + i * 2.0
            add_wall_bay(spec["wall"], bx, oy - 2.0, 0.0, 0.0,
                         door=spec.get("door"), door_frame=spec.get("door_frame"),
                         window=spec.get("window"), shutters=spec.get("shutters"))
            q(f1_side, bx, oy + 2.0, 0.0, 180.0)
        for j in range(2):
            by = oy - 1.0 + j * 2.0
            q(f1_side, ox - 2.0, by, 0.0, -90.0)
            q(f1_side, ox + 2.0, by, 0.0, 90.0)
        for cx, cy, cr in [(-2, -2, 0), (2, -2, 90), (2, 2, 180), (-2, 2, -90)]:
            q(f1_corner, ox + cx, oy + cy, 0.0, cr)

        for i, spec in enumerate(f2_specs):
            bx = ox - 1.0 + i * 2.0
            add_wall_bay(spec["wall"], bx, oy - 2.0, 3.0, 0.0,
                         door=spec.get("door"), door_frame=spec.get("door_frame"),
                         window=spec.get("window"), shutters=spec.get("shutters"))
            q(f2_side, bx, oy + 2.0, 3.0, 180.0)
        for j in range(2):
            by = oy - 1.0 + j * 2.0
            q(f2_side, ox - 2.0, by, 3.0, -90.0)
            q(f2_side, ox + 2.0, by, 3.0, 90.0)
        for cx, cy, cr in [(-2, -2, 0), (2, -2, 90), (2, 2, 180), (-2, 2, -90)]:
            q(f2_corner, ox + cx, oy + cy, 3.0, cr)
        # Solid ceiling floors
        for i in range(2):
            for j in range(2):
                q("Floor_WoodDark", ox - 1.0 + i * 2.0, oy - 1.0 + j * 2.0, 6.0, 0.0)

        if balcony_kind == "wood":
            q("Floor_WoodDark_Half1", ox - 1.0, oy - 3.0, 3.0, 0.0)
            q("Floor_WoodDark_Half1", ox + 1.0, oy - 3.0, 3.0, 0.0)
            q("Balcony_Cross_Straight", ox - 1.0, oy - 2.0, 3.0, 0.0)
            q("Balcony_Cross_Straight", ox + 1.0, oy - 2.0, 3.0, 0.0)
        elif balcony_kind == "iron":
            q("Floor_WoodDark_Half1", ox, oy - 3.0, 3.0, 0.0)
            q("Balcony_Simple_Straight", ox, oy - 2.0, 3.0, 0.0)

        if gable_front:
            q("Roof_RoundTiles_4x4", ox, oy, 6.0, 0.0)
            q("Roof_Front_Brick4", ox, oy - 2.0, 6.0, 0.0)
            q("Roof_Front_Brick4", ox, oy + 2.0, 6.0, 180.0)
            q("Window_Roof_Wide", ox, oy - 2.05, 6.2, 0.0)
        else:
            q("Roof_RoundTiles_4x4", ox, oy, 6.0, 90.0)
            q("Roof_Front_Brick4", ox - 2.0, oy, 6.0, -90.0)
            q("Roof_Front_Brick4", ox + 2.0, oy, 6.0, 90.0)
            if has_dormer:
                q("Roof_Dormer_RoundTile", ox, oy - 1.65, 6.65, -90.0)
        q("Prop_Chimney", ox + 1.3, oy + 0.8, 6.5, 0.0)
        if vine_x is not None:
            q("Prop_Vine1", ox + vine_x, oy - 2.12, 0.2, 0.0)

    # Left Unit: Half-Timbered Gabled Apothecary
    build_subhouse(
        -4.2, 0.15,
        f1_specs=[
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_4_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        f2_specs=[
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_WoodGrid"},
        ],
        f1_side="Wall_UnevenBrick_Straight", f2_side="Wall_Plaster_WoodGrid",
        f1_corner="Corner_Exterior_Wood", f2_corner="Corner_Exterior_Wood",
        gable_front=True, balcony_kind=None, has_dormer=False, vine_x=-1.6,
    )
    # Center Unit: Noble Stone House with Iron Balcony & Dormer
    build_subhouse(
        0.0, -0.10,
        f1_specs=[
            {"wall": "Wall_Plaster_Door_RoundInset", "door_frame": "DoorFrame_Round_Brick", "door": "Door_1_Round"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        f2_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        f1_side="Wall_UnevenBrick_Straight", f2_side="Wall_UnevenBrick_Straight",
        f1_corner="Corner_ExteriorWide_Brick", f2_corner="Corner_ExteriorWide_Brick",
        gable_front=False, balcony_kind="iron", has_dormer=True, vine_x=None,
    )
    # Right Unit: Timber-Balconied Merchant House
    build_subhouse(
        4.2, 0.10,
        f1_specs=[
            {"wall": "Wall_UnevenBrick_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_UnevenBrick_Door_Round", "door_frame": "DoorFrame_Round_WoodDark", "door": "Door_2_Round"},
        ],
        f2_specs=[
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
            {"wall": "Wall_Plaster_Window_Wide_Round", "window": "Window_Wide_Round1", "shutters": "WindowShutters_Wide_Round_Open"},
        ],
        f1_side="Wall_UnevenBrick_Straight", f2_side="Wall_Plaster_WoodGrid",
        f1_corner="Corner_Exterior_Brick", f2_corner="Corner_Exterior_Wood",
        gable_front=True, balcony_kind="wood", has_dormer=False, vine_x=1.6,
    )
    export_glb("city_rowhouse_block.glb", uniform_scale=1.12)


# =============================================================================
# 2. KENNEY RETRO FANTASY KIT (64x64 PIXEL ART) TOWERS, WALLS, STAIRS & PROPS!
# =============================================================================

def build_watchtower():
    """Kenney Retro Fantasy Kit 64x64 pixel-art stone watchtower with wooden overhanging gallery!"""
    clear_scene()
    s = 2.6
    k("tower-base", 0.0, 0.0, 0.0, 0.0, (s, s, s))
    k("tower", 0.0, 0.0, 1.0 * s, 0.0, (s, s, s))
    k("overhang-round-railing", 0.0, 0.0, 2.0 * s, 0.0, (s, s, s))
    k("tower-top", 0.0, 0.0, 2.0 * s, 0.0, (s, s, s))
    export_glb("watchtower.glb")


def build_city_bastion_tower():
    """Kenney Retro Fantasy Kit painted stone tower topped with Quaternius round-tile spire roof!"""
    clear_scene()
    s = 2.6
    k("tower-paint-base", 0.0, 0.0, 0.0, 0.0, (s, s, s))
    k("tower-paint", 0.0, 0.0, 1.0 * s, 0.0, (s, s, s))
    k("tower-paint", 0.0, 0.0, 2.0 * s, 0.0, (s, s, s))
    q("Roof_Tower_RoundTiles", 0.0, 0.0, 3.0 * s - 0.1, 0.0, (1.18, 1.18, 1.18))
    export_glb("city_bastion_tower.glb")


def build_stone_wall_seg():
    """Kenney Retro Fantasy Kit 64x64 pixel-art fortified stone wall + battlements (6m span)."""
    clear_scene()
    s = 2.0
    for ix in (-1, 0, 1):
        k("wall-fortified", ix * s, 0.0, 0.0, 0.0, (s, s, s * 1.15))
        k("battlement", ix * s, 0.0, s * 1.15, 0.0, (s, s, s))
    export_glb("stone_wall_seg.glb")


def build_stone_archway():
    """Kenney Retro Fantasy Kit 64x64 pixel-art fortified stone gatehouse archway."""
    clear_scene()
    s = 2.6
    k("wall-fortified-gate", 0.0, 0.0, 0.0, 0.0, (s * 1.15, s, s * 1.25))
    k("wall-fortified-half", -s * 0.95, 0.0, 0.0, 0.0, (s, s, s * 1.25))
    k("wall-fortified-half", s * 0.95, 0.0, 0.0, 0.0, (s, s, s * 1.25))
    k("battlement", 0.0, 0.0, s * 1.25, 0.0, (s * 1.15, s, s))
    export_glb("stone_archway.glb")


def build_wine_barrel_rack():
    """Kenney Retro Fantasy Kit genuine 64x64 pixel-art barrel cluster!"""
    clear_scene()
    k("barrels", 0.0, 0.0, 0.0, 0.0, (2.35, 2.35, 2.35))
    k("detail-barrel", 1.35, -0.28, 0.0, 25.0, (2.25, 2.25, 2.25))
    export_glb("wine_barrel_rack.glb")


def build_cargo_crates():
    """Kenney 64x64 pixel-art roped cargo crates!"""
    clear_scene()
    k("detail-crate-ropes", -0.68, 0.0, 0.0, 8.0, (2.35, 2.35, 2.35))
    k("detail-crate", 0.78, -0.18, 0.0, -18.0, (2.25, 2.25, 2.25))
    k("detail-crate-small", -0.58, 0.0, 1.18, 30.0, (2.20, 2.20, 2.20))
    export_glb("cargo_crates.glb")


def build_wall_ladder():
    clear_scene()
    k("ladder", 0.0, 0.0, 0.0, 0.0, (1.8, 1.8, 2.2))
    export_glb("wall_ladder.glb")


def build_wooden_catwalk():
    clear_scene()
    for ix in (-1.5, -0.5, 0.5, 1.5):
        k("wood-floor-railing", ix * 2.0, 0.0, 0.0, 0.0, (2.0, 2.4, 2.0))
    export_glb("wooden_catwalk.glb")


def build_stone_stairs():
    """Quaternius CC0 carved exterior stone stairs matched to our 1.4m terrace rise & 3.4m width."""
    clear_scene()
    # Stairs_Exterior_Straight is X=2.0m wide, Y=1.0m tall, Z=2.0m deep
    q("Stairs_Exterior_Straight", 0.0, 0.0, 0.0, 0.0, (1.75, 1.40, 1.55))
    export_glb("stone_stairs.glb")


def build_harbor_crane():
    clear_scene()
    s = 2.0
    k("structure-cross", 0.0, 0.0, 0.0, 0.0, (s, s, s))
    k("structure-cross", 0.0, 0.0, s, 0.0, (s, s, s))
    k("pulley-crate", 0.0, -0.9, s * 1.85, 180.0, (s * 1.1, s * 1.1, s * 1.1))
    export_glb("harbor_crane.glb")


def main():
    build_house_tavern()
    build_house_lamp_shop()
    build_house_cottage()
    build_house_herbalist()
    build_house_city_manor()
    build_house_priory_hall()
    build_house_watermill()
    build_city_rowhouse_block()
    build_watchtower()
    build_city_bastion_tower()
    build_stone_wall_seg()
    build_stone_archway()
    build_wine_barrel_rack()
    build_cargo_crates()
    build_wall_ladder()
    build_wooden_catwalk()
    build_stone_stairs()
    build_harbor_crane()
    print("=== ALL 18 GENUINE CC0 QUATERNIUS + KENNEY MEDIEVAL ASSETS EXPORTED! ===")


if __name__ == "__main__":
    main()
