extends Node3D
class_name AldervaleVillageZone

## Grand 216m x 180m Three-Tier Interconnected HD-2D Aldervale Town & Valley
## Surrounded by a continuous 360m x 320m organic valley terrain + dense forest, rocky cliffs & river gorge (ZERO floating edges!)
## 13 Authored Districts across 3 Height Tiers (Y = 0.0m, +1.4m, +2.8m):
##  1. South Foothill Shrine, Town Gate, Archway & Old Orchard (Z=+36..+78)
##  2. Central Rounded Cobblestone Fountain Plaza & Walled Market Alleys
##  3. West Terrace (+1.4m): Oak Barrel Tavern, Parish Hall & Skybridge Catwalk -> Smuggler Balcony
##  4. South-West Pilgrim Camp & West Mountain Quarry Outpost + Iron-Chain Canyon Gate (X=-98)
##  5. West Smuggler Riverbend Pier & Flat-Bottom Barge Ferry (Crossing 2)
##  6. East Waterwheel Mill Yard, Granary Alley & One-Way Drawbridge Winch (Crossing 3)
##  7. East Riverbend Herbalist Cottage, Far-East Plank Bridge (Crossing 4) & 200-Year Old Stone Sluice Dam (X=+86)
##  8. East River Gorge & Timber Port Checkpoint Gate (X=+98)
##  9. North-West Highland Watchtower (+1.4m -> +2.8m Summit!) & 5th Underground Hatch
## 10. North-West Walled Graveyard & Dry Well Courtyard
## 11. North-East Priory Courtyard (+1.4m, One-Way Front Gate) -> Belltower Summit (+2.8m!)
## 12. Deep Northwood Avenue (Z=-14..-82), Twin Stone Archways & Moon-Gate to Sanctum
## 13. Continuous Natural Perimeter: West Quarry Cliffs, North Mountain Bluffs, East River Gorge & South Foothill Woods

var _waterwheel: Node3D
var _barge: Node3D
var _lantern_lights: Array[OmniLight3D] = []
var _time: float = 0.0
var _is_night: bool = false

# Dynamic one-way drawbridge shortcut nodes
var _drawbridge_deck: Node3D
var _drawbridge_blocker: Node3D


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "") -> void:
	_is_night = GameManager.is_night
	HD2DSceneHelper.create_hd2d_environment(self, false, _is_night)

	# =========================================================================
	# 1. CONTINUOUS 360m x 320m ORGANIC CURVED-ROAD TERRAIN (ZERO BOXY TILES & ZERO FLOATING EDGES!)
	# =========================================================================
	var terrain_mat := HD2DSceneHelper.make_terrain_shader_mat(
		"res://assets/textures/aldervale_terrain_mask.png",
		"res://assets/textures/grass_natural.png",
		"res://assets/textures/dirt_path.png",
		"res://assets/textures/cobble_organic.png",
		"res://assets/textures/grass_twilight.png"
	)

	# South Bank continuous terrain: X = -180..+180, Z = +4.6..+160.0
	_add_organic_ground_bank("SouthOrganicBank", Vector3(360.0, 0.8, 155.4), Vector3(0.0, -0.4, 82.3), terrain_mat)
	# North Bank continuous terrain: X = -180..+180, Z = -160.0..-1.6
	_add_organic_ground_bank("NorthOrganicBank", Vector3(360.0, 0.8, 158.4), Vector3(0.0, -0.4, -80.8), terrain_mat)

	# =========================================================================
	# 2. THREE-TIER VERTICAL ARCHITECTURE (Y = +1.4m & +2.8m + FIXED STAIRS!)
	# =========================================================================
	# --- TIER 1 WEST TERRACE: Oak Barrel Tavern & Parish Hall (Y = +1.4m) ---
	HD2DSceneHelper.add_ground_slab(self, "WestTerrace", Vector3(24.0, 1.4, 17.0), Vector3(-26.0, 0.7, 17.0), "res://assets/textures/cobble_organic.png", 0.24, true)
	HD2DSceneHelper.add_ground_slab(self, "WestTerraceRetain", Vector3(24.4, 1.44, 0.6), Vector3(-26.0, 0.72, 25.6), "res://assets/textures/stone_brick.png", 0.45, false)
	_add_stairs(Vector3(-12.2, 0.0, 12.2), "W")
	_add_stairs(Vector3(-23.0, 0.0, 27.2), "N")

	# --- SKYBRIDGE CATWALK (+1.4m) -> WEST SMUGGLER WAREHOUSE BALCONY ---
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wooden_catwalk.glb", Vector3(-42.0, 1.42, 15.0), 0.0, Vector3.ONE)
	HD2DSceneHelper.add_ground_slab(self, "SkybridgeDeckCol", Vector3(8.4, 0.24, 2.8), Vector3(-42.0, 1.30, 15.0), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "WestBalcony", Vector3(10.0, 1.4, 12.0), Vector3(-51.0, 0.7, 16.0), "res://assets/textures/cobble_organic.png", 0.24, true)
	HD2DSceneHelper.add_ground_slab(self, "WestBalconyRetain", Vector3(10.4, 1.44, 0.6), Vector3(-51.0, 0.72, 22.1), "res://assets/textures/stone_brick.png", 0.45, false)
	_add_stairs(Vector3(-51.0, 0.0, 23.7), "N")

	# --- TIER 1 & TIER 2 NORTH-WEST HIGHLAND WATCHTOWER (+1.4m -> +2.8m!) ---
	HD2DSceneHelper.add_ground_slab(self, "NWHighlandT1", Vector3(28.0, 1.4, 30.0), Vector3(-56.0, 0.7, -31.0), "res://assets/textures/cobble_organic.png", 0.24, true)
	HD2DSceneHelper.add_ground_slab(self, "NWHighlandRetain", Vector3(28.4, 1.44, 0.6), Vector3(-56.0, 0.72, -15.8), "res://assets/textures/stone_brick.png", 0.45, false)
	_add_stairs(Vector3(-40.2, 0.0, -24.0), "W")
	_add_stairs(Vector3(-56.0, 0.0, -14.2), "N")
	# Tier 2 Summit (+2.8m)
	HD2DSceneHelper.add_ground_slab(self, "NWWatchtowerT2", Vector3(16.0, 1.4, 16.0), Vector3(-60.0, 2.1, -35.0), "res://assets/textures/sanctum_floor.png", 0.20, true)
	_add_stairs(Vector3(-50.2, 1.4, -34.0), "W")

	# --- TIER 1 & TIER 2 NORTH-EAST PRIORY COURTYARD (+1.4m -> +2.8m BELLTOWER!) ---
	HD2DSceneHelper.add_ground_slab(self, "PrioryT1", Vector3(28.0, 1.4, 30.0), Vector3(30.0, 0.7, -29.0), "res://assets/textures/sanctum_floor.png", 0.18, true)
	HD2DSceneHelper.add_ground_slab(self, "PrioryRetain", Vector3(28.4, 1.44, 0.6), Vector3(30.0, 0.72, -13.8), "res://assets/textures/stone_brick.png", 0.45, false)
	# Front West Stairs (ascends East into Priory) & Back East Cliff Stairs (ascends West into Priory!)
	_add_stairs(Vector3(14.2, 0.0, -20.0), "E")
	_add_stairs(Vector3(45.8, 0.0, -22.0), "W")
	# Tier 2 Priory Belltower Summit (+2.8m!)
	HD2DSceneHelper.add_ground_slab(self, "PrioryT2", Vector3(18.0, 1.4, 16.0), Vector3(33.0, 2.1, -34.0), "res://assets/textures/sanctum_floor.png", 0.18, true)
	_add_stairs(Vector3(31.0, 1.4, -24.2), "N")

	# Wooden Piers & Docks
	HD2DSceneHelper.add_ground_slab(self, "EastMillDeck", Vector3(10.5, 0.16, 5.4), Vector3(20.0, 0.02, 7.2), "res://assets/textures/wood_planks.png", 0.50, false)
	HD2DSceneHelper.add_ground_slab(self, "WestSmugglerPier", Vector3(7.0, 0.20, 4.4), Vector3(-56.0, 0.02, 6.2), "res://assets/textures/wood_planks.png", 0.50, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthCovePier", Vector3(7.0, 0.20, 4.4), Vector3(-56.0, 0.02, -3.2), "res://assets/textures/wood_planks.png", 0.50, false)

	# =========================================================================
	# 3. FULL-WIDTH 360m GREYWATER RIVER, 4 CROSSINGS & 200-YEAR OLD SLUICE DAM!
	# =========================================================================
	HD2DSceneHelper.add_ground_slab(self, "BankSouth", Vector3(360.0, 1.3, 0.9), Vector3(0.0, -0.45, 4.6), "res://assets/textures/stone_brick.png", 0.45, false)
	HD2DSceneHelper.add_ground_slab(self, "BankNorth", Vector3(360.0, 1.3, 0.9), Vector3(0.0, -0.45, -1.6), "res://assets/textures/stone_brick.png", 0.45, false)
	HD2DSceneHelper.add_ground_slab(self, "RiverBed", Vector3(360.0, 0.6, 7.2), Vector3(0.0, -1.25, 1.5), "res://assets/textures/cobble_organic.png", 0.35, true)

	HD2DSceneHelper.add_water_surface(self, Vector2(360.0, 5.5), Vector3(0.0, -0.52, 1.5), Vector2(-1.0, 0.0), 0.09, 0.95, 1.2)

	# CROSSING 1: Central Arched Stone Bridge (X = -1.8..+1.8)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_bridge.glb", Vector3(0.0, -0.20, 1.5), 90.0, Vector3(1.05, 1.0, 1.1))
	_add_bridge_ramp(Vector3(0.0, 0.09, 4.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(6.2))
	_add_bridge_ramp(Vector3(0.0, 0.09, -1.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(-6.2))
	_add_invisible_wall(Vector3(-1.82, 1.2, 1.5), Vector3(0.42, 3.0, 10.2))
	_add_invisible_wall(Vector3(1.82, 1.2, 1.5), Vector3(0.42, 3.0, 10.2))

	# CROSSING 3: ONE-WAY EAST DRAWBRIDGE (X = +42.2..+45.8, unlocked from North Bank Winch!)
	_build_east_drawbridge()

	# CROSSING 4: Far-East Overgrown Wooden Plank Footbridge (X = +64.2..+67.8)
	HD2DSceneHelper.add_ground_slab(self, "FarEastPlankBridge", Vector3(3.6, 0.24, 8.6), Vector3(66.0, -0.06, 1.5), "res://assets/textures/wood_planks.png", 0.55, true)
	HD2DSceneHelper.add_ground_slab(self, "FarEastRailL", Vector3(0.22, 0.72, 7.6), Vector3(64.25, 0.36, 1.5), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "FarEastRailR", Vector3(0.22, 0.72, 7.6), Vector3(67.75, 0.36, 1.5), "res://assets/textures/wood_planks.png", 0.5, true)

	# HISTORIC LANDMARK: 200-Year-Old East Stone Sluice Dam (X = +86.0, creates Aldervale silt bend!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/sluice_dam.glb", Vector3(86.0, -0.35, 1.5), 0.0, Vector3.ONE, Vector3(3.0, 4.5, 9.5))

	# River Barriers cleanly split around all 3 bridge spans across full 216m playable width
	_add_invisible_wall(Vector3(-54.92, 1.2, 1.5), Vector3(106.15, 4.0, 7.4)) # -108..-1.85
	_add_invisible_wall(Vector3(22.0, 1.2, 1.5), Vector3(40.30, 4.0, 7.4))    # +1.85..+42.15
	_add_invisible_wall(Vector3(55.0, 1.2, 1.5), Vector3(18.30, 4.0, 7.4))    # +45.85..+64.15
	_add_invisible_wall(Vector3(87.92, 1.2, 1.5), Vector3(40.15, 4.0, 7.4))   # +67.85..+108.0

	# Natural Perimeter Invisible Collision Boundaries (tucked seamlessly inside dense woods, cliffs & gates!)
	_add_invisible_wall(Vector3(0.0, 2.5, 76.5), Vector3(220.0, 5.0, 1.5))
	_add_invisible_wall(Vector3(0.0, 2.5, -83.5), Vector3(220.0, 5.0, 1.5))
	_add_invisible_wall(Vector3(-97.5, 2.5, -4.0), Vector3(1.5, 5.0, 175.0))
	_add_invisible_wall(Vector3(97.5, 2.5, -4.0), Vector3(1.5, 5.0, 175.0))

	# CROSSING 2: West Smuggler River Barge Ferry
	_barge = HD2DSceneHelper.spawn_glb(self, "res://assets/models/river_barge.glb", Vector3(-56.0, -0.45, 1.5), 0.0, Vector3.ONE)
	_spawn_ferry(Vector3(-56.0, 0.15, 5.5), Vector3(-56.0, 0.35, -3.5), "乘罗德的平底船渡去北岸")
	_spawn_ferry(Vector3(-56.0, 0.15, -2.8), Vector3(-56.0, 0.35, 6.2), "乘平底船返回南岸暗码头")

	# 5 Surface-to-Underground Sewer Entrances!
	_spawn_hatch(Vector3(-20.0, 1.4, 15.8), "sewer", "tavern_cellar", "掀开酒馆暗窖活板门", "res://assets/models/cellar_hatch.glb", 0.0)
	_spawn_hatch(Vector3(22.5, 0.05, 6.0), "sewer", "mill_sluice", "钻入磨坊水车暗闸", "res://assets/models/cellar_hatch.glb", 180.0)
	_spawn_hatch(Vector3(-25.0, 0.05, -20.5), "sewer", "graveyard_well", "沿墓园枯井铁梯下去", "res://assets/models/stone_well.glb", 0.0)
	_spawn_hatch(Vector3(27.5, 2.8, -37.5), "sewer", "priory_cellar", "推开修道院酒窖暗门", "res://assets/models/cellar_hatch.glb", 90.0)
	_spawn_hatch(Vector3(-55.0, 2.8, -32.0), "sewer", "watchtower_dungeon", "沿瞭望塔地牢铁梯下去", "res://assets/models/cellar_hatch.glb", 0.0)

	# =========================================================================
	# 4. DENSE MEDIEVAL ARCHITECTURE, STONE ARCHWAYS, COURTYARD WALLS & SHORTCUTS
	# =========================================================================
	# Stone Archway Gates framing every district threshold!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(0.0, 0.0, 40.0), 0.0, Vector3.ONE)       # South Town Gate
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(0.0, 0.0, -14.0), 0.0, Vector3.ONE)      # North Bank Archway
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(0.0, 0.0, -45.0), 0.0, Vector3.ONE)      # Deep Northwood Arch
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(-25.0, 0.0, -12.0), 0.0, Vector3.ONE)    # Graveyard Gate
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(16.0, 1.4, -20.0), 90.0, Vector3.ONE)    # Priory Front Gate
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(-70.0, 0.0, 11.2), 90.0, Vector3.ONE)    # West Mountain Quarry Gate
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(72.0, 0.0, 11.5), 90.0, Vector3.ONE)     # East Greywater Port Gate

	# One-Way Priory Front Iron Portcullis Gate (X=16.5, Z=-20.0, unlocked from inside X >= 17.5!)
	var priory_gate := WorldInteractable.new()
	priory_gate.position = Vector3(16.5, 1.4, -20.0)
	priory_gate.add_to_group("interactables")
	add_child(priory_gate)
	priory_gate.setup_shortcut_gate("priory_front_gate", "修道院正面铁栅门", 17.4, 90.0)

	# Courtyard Stone Walls giving real medieval alley enclosures (never obstructing South camera!)
	for wdef in [
		# South Town Gate flanking walls
		[Vector3(-7.0, 0.0, 40.0), 0.0], [Vector3(7.0, 0.0, 40.0), 0.0], [Vector3(13.0, 0.0, 40.0), 0.0],
		# South Orchard north garden wall
		[Vector3(24.0, 0.0, 38.0), 0.0], [Vector3(30.0, 0.0, 38.0), 0.0], [Vector3(36.0, 0.0, 38.0), 0.0],
		# Graveyard north & side stone walls (south open with archway for camera clarity!)
		[Vector3(-31.0, 0.0, -32.0), 0.0], [Vector3(-25.0, 0.0, -32.0), 0.0], [Vector3(-19.0, 0.0, -32.0), 0.0],
		[Vector3(-36.0, 0.0, -26.0), 90.0], [Vector3(-36.0, 0.0, -20.0), 90.0],
		[Vector3(-14.0, 0.0, -26.0), 90.0], [Vector3(-14.0, 0.0, -20.0), 90.0],
		# Priory west cliff parapet wall (center-front open to the monumental North Cliff Bastion arches!)
		[Vector3(21.5, 1.4, -43.5), 0.0],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", wdef[0], wdef[1], Vector3.ONE, Vector3(6.0, 2.4, 0.8) if wdef[1] == 0.0 else Vector3(0.8, 2.4, 6.0))

	# District 1: South Gate & Old Orchard Cottages (Cozy Village High Street & Monument!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_herbalist.glb", Vector3(28.0, 0.0, 49.0), -18.0, Vector3(0.95, 0.95, 0.95), Vector3(5.0, 4.5, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-11.0, 0.0, 48.0), 15.0, Vector3(0.92, 0.92, 0.92), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-16.0, 0.0, 31.0), 0.0, Vector3(0.90, 0.90, 0.90), Vector3(13.8, 7.0, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(10.0, 0.04, 34.5), 0.0, Vector3(0.84, 0.84, 0.84), Vector3(3.0, 4.5, 3.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(22.5, 0.05, 47.0), 25.0, Vector3.ONE)

	# District 2: Dense Central Fountain Plaza & 3 Distinct Specialty Market Stalls!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(0.0, 0.06, 12.2), 0.0, Vector3.ONE, Vector3(3.6, 2.2, 3.6))
	if _is_night:
		HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.2, 12.2), Color(0.45, 0.88, 1.0), 2.8, 10.5)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-6.8, 0.06, 13.0), 18.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_herb_relic.glb", Vector3(6.8, 0.06, 13.0), -18.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_fish_port.glb", Vector3(-7.4, 0.06, 18.5), 40.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-8.2, 0.0, 6.8), 10.0, Vector3(0.92, 0.92, 0.92), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_lamp_shop.glb", Vector3(8.5, 0.0, 6.8), -12.0, Vector3(0.92, 0.92, 0.92), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_herbalist.glb", Vector3(11.5, 0.0, 22.0), -30.0, Vector3(0.92, 0.92, 0.92), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-11.0, 0.0, 26.5), 25.0, Vector3(0.90, 0.90, 0.90), Vector3(4.6, 4.4, 3.6))

	# District 3: West Terrace Oak Barrel Tavern, Gothic Parish Hall & Smuggler Timber Workshop
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(-25.5, 1.4, 12.2), 6.0, Vector3(1.04, 1.04, 1.04), Vector3(6.8, 5.5, 5.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_priory_hall.glb", Vector3(-32.8, 1.4, 21.0), 28.0, Vector3(0.86, 0.86, 0.86), Vector3(5.2, 4.8, 4.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-19.0, 1.4, 12.0), -15.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(-51.5, 1.4, 12.5), 15.0, Vector3(0.95, 0.95, 0.95), Vector3(4.6, 4.4, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-47.5, 1.4, 18.8), 90.0, Vector3.ONE)
	_add_flicker_light(Vector3(-25.0, 4.2, 16.2), Color(1.0, 0.72, 0.34), 3.8, 13.0)

	# District 4: Expanded South-West Pilgrim Refugee Camp
	for tp in [
		[Vector3(-30.0, 0.0, 34.0), 25.0], [Vector3(-21.0, 0.0, 37.5), -35.0],
		[Vector3(-37.0, 0.0, 31.5), 60.0], [Vector3(-35.0, 0.0, 41.5), -15.0],
		[Vector3(-44.0, 0.0, 36.5), 40.0],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", tp[0], tp[1], Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(-31.0, 0.04, 36.0), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(-52.0, 0.04, 9.2), 18.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(24.5, 0.04, 15.8), -22.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(-8.5, 0.04, 16.5), 32.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/medieval_wagon.glb", Vector3(8.8, 0.04, 21.0), -118.0, Vector3.ONE, Vector3(2.2, 1.8, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/medieval_wagon.glb", Vector3(-11.5, 0.04, 34.0), 74.0, Vector3.ONE, Vector3(2.2, 1.8, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(64.0, 0.04, -5.0), 0.0, Vector3.ONE)
	_add_flicker_light(Vector3(-31.0, 1.8, 36.0), Color(1.0, 0.62, 0.26), 3.4, 12.0)

	# District 6: Dense East Waterwheel Mill Yard & Granary Alley
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_watermill.glb", Vector3(20.0, 0.0, 14.2), -12.0, Vector3(1.05, 1.05, 1.05), Vector3(6.4, 5.4, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(31.5, 0.0, 14.5), 14.0, Vector3(0.96, 0.96, 0.96), Vector3(4.8, 4.5, 3.8))
	_waterwheel = HD2DSceneHelper.spawn_glb(self, "res://assets/models/waterwheel.glb", Vector3(16.2, 0.95, 4.8), 90.0, Vector3(1.18, 1.18, 1.18))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(26.2, 0.05, 9.8), 20.0, Vector3.ONE)
	_add_flicker_light(Vector3(20.0, 2.8, 9.2), Color(1.0, 0.74, 0.36), 3.4, 12.0)

	# District 7: East Riverbend Herbalist Agnes Thatched Cottage & Herb Drying Porch!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_herbalist.glb", Vector3(50.0, 0.0, 28.0), -25.0, Vector3(1.0, 1.0, 1.0), Vector3(5.0, 4.5, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(57.5, 0.0, 31.5), -50.0, Vector3(0.85, 0.85, 0.85), Vector3(2.4, 1.8, 2.0))
	_add_flicker_light(Vector3(49.5, 2.2, 24.6), Color(0.86, 0.94, 0.56), 2.8, 10.5)

	# District 8: North-West Highland Watchtower Summit (+2.8m!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/watchtower.glb", Vector3(-62.5, 2.8, -37.5), 25.0, Vector3.ONE, Vector3(4.6, 10.0, 4.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-52.0, 1.4, -22.5), -20.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	_add_flicker_light(Vector3(-60.0, 6.2, -33.0), Color(1.0, 0.76, 0.36), 4.0, 15.0)

	# District 9: Walled North-West Graveyard & Yuri's Timber Gravedigger Shack
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(-31.5, 0.0, -25.5), 24.0, Vector3(0.88, 0.88, 0.88), Vector3(4.2, 3.8, 3.5))
	for gp in [
		Vector3(-20.0, 0.0, -17.5), Vector3(-28.0, 0.0, -17.0),
		Vector3(-29.0, 0.0, -28.0), Vector3(-20.5, 0.0, -26.5),
		Vector3(-24.5, 0.0, -29.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/grave_cluster.glb", gp, randf_range(-18.0, 18.0), Vector3.ONE)

	# District 10: North-East Priory Courtyard (+1.4m/+2.8m) beneath the TOWERING SHEER NORTH CLIFF & ROSE ABBEY!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/north_cliff_crag.glb", Vector3(33.5, 2.55, -50.8), -12.0, Vector3(1.18, 1.12, 1.18), Vector3(18.0, 8.0, 14.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/priory_rose_abbey.glb", Vector3(33.5, 9.45, -50.8), -12.0, Vector3(1.18, 1.18, 1.18))
	# Wind-swept pines & boulders clinging dramatically to the sheer North Cliff ledges!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(20.0, 6.2, -47.2), 25.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(47.2, 6.0, -46.8), -30.0, Vector3.ONE * 1.20)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(24.5, 2.82, -37.2), 20.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(41.5, 2.82, -37.4), -35.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_priory_hall.glb", Vector3(38.0, 1.4, -19.5), -20.0, Vector3(0.84, 0.84, 0.84), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_priory_hall.glb", Vector3(19.5, 1.4, -36.5), 18.0, Vector3(0.82, 0.82, 0.82), Vector3(4.6, 4.4, 3.6))
	# Dramatic Architectural Uplighting bathing the sheer North Cliff bastion, Rose Window & Twin Gothic Spires!
	_add_flicker_light(Vector3(31.8, 14.8, -41.2), Color(1.0, 0.80, 0.48), 10.5, 36.0)
	_add_flicker_light(Vector3(35.5, 24.5, -43.0), Color(0.96, 0.82, 0.56), 9.2, 38.0)
	_add_flicker_light(Vector3(24.0, 11.2, -42.2), Color(1.0, 0.68, 0.30), 6.2, 22.0)
	_add_flicker_light(Vector3(42.5, 11.2, -43.5), Color(1.0, 0.68, 0.30), 6.2, 22.0)
	_add_flicker_light(Vector3(32.5, 6.2, -39.5), Color(1.0, 0.76, 0.42), 5.6, 22.0)

	# Dressed Carved Stone Balustrades & Cloister framing Aldervale's Elevated Terraces (ZERO raw bare slabs!)
	for tbx in [-40.0, -32.0, -24.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(tbx, 1.4, 28.6), 0.0, Vector3.ONE)
	for pbx in [22.0, 30.0, 38.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(pbx, 1.4, -14.2), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(42.5, 1.4, -30.5), -90.0, Vector3(0.88, 0.88, 0.88), Vector3(3.2, 4.4, 12.2))

	# District 11: North Bank Village Cluster & Deep Northwood Avenue
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_herbalist.glb", Vector3(-8.5, 0.0, -6.5), 14.0, Vector3(0.92, 0.92, 0.92), Vector3(4.6, 4.4, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(8.5, 0.0, -7.0), -14.0, Vector3(0.92, 0.92, 0.92), Vector3(4.6, 4.4, 3.6))

	# Street Lanterns guiding Sightlines across all 11 Districts
	var lantern_spots := [
		Vector3(-4.2, 0.06, 6.2), Vector3(4.2, 0.06, 6.2),
		Vector3(-4.8, 0.06, 17.5), Vector3(4.8, 0.06, 17.5),
		Vector3(-4.2, 0.06, 36.0), Vector3(4.2, 0.06, 36.0),
		Vector3(-14.5, 1.45, 14.5), Vector3(-47.0, 1.45, 15.5),
		Vector3(-53.0, 0.06, 7.6), Vector3(-66.0, 0.06, 9.2),
		Vector3(15.5, 0.06, 11.5), Vector3(40.5, 0.06, 7.2),
		Vector3(62.5, 0.06, 7.2), Vector3(68.0, 0.06, 14.5),
		Vector3(-3.8, 0.06, -3.5), Vector3(3.8, 0.06, -3.5),
		Vector3(-21.5, 0.06, -13.5), Vector3(-44.0, 1.45, -26.0),
		Vector3(18.5, 1.45, -18.5), Vector3(28.5, 2.85, -28.0),
		Vector3(-4.2, 0.06, -28.0), Vector3(4.2, 0.06, -28.0),
		Vector3(-4.2, 0.06, -54.0), Vector3(4.2, 0.06, -54.0),
	]
	for lp in lantern_spots:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/street_lantern.glb", lp, 0.0 if lp.x < 0.0 else 180.0, Vector3.ONE)
		_add_flicker_light(lp + Vector3(0.0, 2.8, 0.0), Color(1.0, 0.75, 0.36), 2.8, 11.0)

	# West Quarry Outpost & East Sluice Dam Watch-Hut (Rugged Timber Guard Cabins!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(-86.5, 0.0, 21.8), 22.0, Vector3(0.94, 0.94, 0.94), Vector3(4.6, 4.4, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-79.5, 0.05, 16.5), 10.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(-96.0, 0.0, 11.2), 90.0, Vector3.ONE, Vector3(1.2, 4.0, 7.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(96.0, 0.0, 11.5), 90.0, Vector3.ONE, Vector3(1.2, 4.0, 7.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(0.0, 0.0, 75.0), 0.0, Vector3.ONE, Vector3(7.2, 4.0, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(82.5, 0.0, -7.2), -20.0, Vector3(0.90, 0.90, 0.90), Vector3(4.5, 4.2, 3.5))

	# Full 360-Degree Distant Alpine Mountain Range, Forested Foothills & Regional Horizon Landmarks!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/distant_valley_panorama.glb", Vector3.ZERO, 0.0, Vector3.ONE)

	# Rich Natural Perimeter (Dense Multi-Row Forest Belts, Rocky Cliffs & Organic Boulders — ZERO Floating Edges!)
	_build_natural_perimeter()
	_scatter_forest_trees()
	_scatter_grass_tufts()

	# Living Diorama Polish: Rising Chimney Smoke, Deferred Ground Decals & Afternoon Sunbeam Shafts!
	for sm_pos in [
		Vector3(-28.0, 9.6, 13.5),  # Oak Barrel Tavern chimney
		Vector3(-10.1, 6.8, 7.6),   # Plaza West Cottage chimney
		Vector3(10.5, 7.2, 7.8),    # Plaza East Red-Brick Shop chimney
		Vector3(51.8, 5.8, 28.8),   # Herbalist Agnes Thatched Cottage chimney
		Vector3(13.2, 5.8, 22.8),   # South-East Cottage chimney
	]:
		HD2DSceneHelper.add_chimney_smoke(self, sm_pos, 1.0)
	for dec in [
		[Vector3(0.0, 0.05, 12.2), 6.2, "res://assets/textures/decal_moss_ring.png", 15.0, 0.72],
		[Vector3(-4.2, 0.05, 9.6), 4.6, "res://assets/textures/decal_fallen_leaves.png", 42.0, 0.86],
		[Vector3(4.8, 0.05, 14.8), 4.8, "res://assets/textures/decal_fallen_leaves.png", -28.0, 0.84],
		[Vector3(-5.8, 0.05, 16.5), 3.8, "res://assets/textures/decal_grime_stain.png", 10.0, 0.65],
		[Vector3(5.6, 0.05, 9.2), 3.6, "res://assets/textures/decal_moss_ring.png", 70.0, 0.62],
		[Vector3(0.0, 0.05, -5.8), 5.2, "res://assets/textures/decal_fallen_leaves.png", 18.0, 0.82],
		[Vector3(-24.0, 1.45, 17.5), 4.4, "res://assets/textures/decal_fallen_leaves.png", -35.0, 0.80],
		[Vector3(21.0, 0.05, 10.2), 4.6, "res://assets/textures/decal_grime_stain.png", 55.0, 0.68],
	]:
		HD2DSceneHelper.add_ground_decal(self, dec[0], dec[1], dec[2], dec[3], dec[4])
	if not _is_night:
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(-1.5, 0.0, 10.5), 14.0, 3.0)
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(2.8, 0.0, 2.5), 13.5, 2.6)
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(-22.0, 1.4, 15.5), 14.0, 3.2)
	# Octopath Traveler II Canalbrine-style overhead festoon lantern strings across Stone Bridge & Plaza!
	HD2DSceneHelper.add_lantern_string(self, Vector3(-8.2, 4.6, 8.2), Vector3(8.2, 4.6, 8.2), 7, 1.05)
	HD2DSceneHelper.add_lantern_string(self, Vector3(-5.2, 4.4, 16.5), Vector3(5.6, 4.4, 16.5), 6, 0.85)
	HD2DSceneHelper.add_lantern_string(self, Vector3(-7.0, 4.6, -4.5), Vector3(7.0, 4.6, -4.5), 6, 0.90)

	# =========================================================================
	# 5. WAYPOST, NOTICE BOARD, TAVERN REST, BORDER GATES & 6 HIDDEN CHESTS!
	# =========================================================================
	_spawn_custom(Vector3(-3.2, 0.08, 7.6), "桤木谷石碑路标", "查看石碑路标", _on_waypost, Color(0.45, 0.88, 1.0))
	_spawn_custom(Vector3(3.4, 0.08, 9.2), "镇公所木牌布告", "阅读木牌布告", _on_notice_board, Color(0.96, 0.84, 0.48))
	_spawn_custom(Vector3(-26.8, 1.48, 15.8), "橡木桶酒馆客房", "在酒馆歇息", _on_tavern_rest, Color(1.0, 0.78, 0.42))
	_spawn_custom(Vector3(-91.5, 0.08, 11.2), "西山矿道铁链关卡", "沿西山矿道前往 白石矿场", _on_west_border, Color(0.95, 0.84, 0.50))
	_spawn_custom(Vector3(91.5, 0.08, 11.5), "东境官道木栅关卡", "沿东境官道前往 灰水渡口", _on_east_border, Color(0.95, 0.84, 0.50))
	_spawn_custom(Vector3(85.5, 0.08, 6.2), "百年石砌拦水大闸", "查看拦水大闸", _on_sluice_dam_inspect, Color(0.55, 0.88, 0.96))

	# 6 Hidden Exploration Loot Chests rewarding verticality & back-alley exploration!
	_spawn_loot_chest(Vector3(35.0, 0.05, 42.5), "旧果园石墙后的木箱", _on_chest_orchard, 15.0)
	_spawn_loot_chest(Vector3(-53.5, 1.45, 19.5), "栈道露台的走私铁箱", _on_chest_skybridge, -20.0)
	_spawn_loot_chest(Vector3(-64.5, 2.85, -29.5), "瞭望塔顶的守备队箱", _on_chest_watchtower, 40.0)
	_spawn_loot_chest(Vector3(35.5, 0.05, 18.2), "磨坊后巷的暗藏货箱", _on_chest_mill, -35.0)
	_spawn_loot_chest(Vector3(56.5, 0.05, 25.5), "草屋药田边的草药匣", _on_chest_herbs, 10.0)
	_spawn_loot_chest(Vector3(-12.5, 0.05, -52.0), "北林深处的旧行囊箱", _on_chest_northwood, 30.0)

	# =========================================================================
	# 6. DYNAMIC NPCs, SURFACE CLUES, BRAZIERS & GRAND NORTHWOOD PORTAL
	# =========================================================================
	_spawn_dynamic_npcs()

	_spawn_clue(Vector3(-1.2, 0.45, 2.2), "bridge_moss", "石桥栏杆的擦痕", [
		"石桥北端栏杆内侧留着一道拖拽痕迹，砖缝里沾着北岸才有的湿绿苔，还有几点细白石粉。"
	])
	_spawn_clue(Vector3(31.5, 2.85, -28.0), "belltower_sightline", "钟楼台阶与值班残页", [
		"半张被风吹落的修道士值班笔记写着：『地窖后墙这月又裂宽了半指，院长不让请外头泥瓦匠，只找了老奥林半夜拿木楔顶着。』"
	])

	_spawn_brazier(Vector3(-9.4, 0.08, 15.5), "village_west")
	_spawn_brazier(Vector3(16.0, 0.08, 8.0), "village_dock")
	_spawn_brazier(Vector3(6.2, 0.08, -32.5), "grove_north")

	var portal := WorldInteractable.new()
	portal.position = Vector3(0.0, 0.05, -65.0)
	portal.add_to_group("interactables")
	add_child(portal)
	portal.setup_portal("sanctum", "北林古坛")

	# =========================================================================
	# 7. PATROLLING NORTHWOOD & HIGHLAND ENEMIES + ATMOSPHERE
	# =========================================================================
	var enemy_spawns := [
		[CorruptedEnemy.EnemyType.STALKER, Vector3(-6.0, 0.3, -24.0)],
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(5.5, 0.3, -36.0)],
		[CorruptedEnemy.EnemyType.STALKER, Vector3(65.8, 0.3, -10.5)],
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(-3.0, 0.3, -55.0)],
		[CorruptedEnemy.EnemyType.STALKER, Vector3(-48.0, 1.7, -26.0)],
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(24.0, 1.7, -28.0)],
	]
	for es in enemy_spawns:
		var e := CorruptedEnemy.new()
		e.setup(es[0], es[1])
		add_child(e)

	if _is_night:
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.4, 10.0), Vector3(62.0, 3.0, 38.0), Color(1.0, 0.88, 0.45), 110)
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.8, -32.0), Vector3(56.0, 3.0, 32.0), Color(0.45, 0.94, 1.0), 90)
	else:
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, 4.0), Vector3(54.0, 2.5, 32.0), Color(0.95, 0.92, 0.78), 32)

	# =========================================================================
	# 8. SPAWN PLAYER AT EXACT MATCHING HATCH / WAYPOINT / TAVERN / POV START
	# =========================================================================
	var spawn_pos := Vector3(0.0, 0.3, 17.2)
	match spawn_id:
		"tavern_front":
			spawn_pos = Vector3(-24.2, 1.7, 17.5)
		"tavern_cellar":
			spawn_pos = Vector3(-19.5, 1.7, 17.8)
		"mill_sluice":
			spawn_pos = Vector3(22.5, 0.35, 8.2)
		"graveyard_well":
			spawn_pos = Vector3(-23.0, 0.35, -20.5)
		"priory_cellar":
			spawn_pos = Vector3(27.5, 3.1, -34.5)
		"watchtower_dungeon":
			spawn_pos = Vector3(-55.0, 3.1, -29.5)
		"from_sanctum":
			spawn_pos = Vector3(0.0, 0.35, -60.0)
		"west_dock":
			spawn_pos = Vector3(-53.5, 0.35, 9.2)
		"bridge_south":
			spawn_pos = Vector3(0.0, 0.35, 7.6)
		"watchtower":
			spawn_pos = Vector3(-57.0, 3.1, -33.0)
		"priory":
			spawn_pos = Vector3(31.0, 3.1, -29.0)
		"south_gate":
			spawn_pos = Vector3(0.0, 0.35, 46.0)
		"east_dam":
			spawn_pos = Vector3(82.0, 0.35, 11.5)
		"west_gate":
			spawn_pos = Vector3(-84.0, 0.35, 11.2)
		"stairs_check":
			spawn_pos = Vector3(-11.0, 0.35, 14.5)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_village")


# =============================================================================
# ONE-WAY EAST DRAWBRIDGE SHORTCUT (Crank winch from North Bank to lower!)
# =============================================================================
func _build_east_drawbridge() -> void:
	var lowered: bool = GameManager.shortcuts_unlocked.has("east_drawbridge")
	# Stone drawbridge gate-piers framing the north bank abutment so raised deck reads as medieval architecture
	HD2DSceneHelper.add_ground_slab(self, "DrawbridgePierL", Vector3(1.1, 4.6, 1.3), Vector3(41.8, 2.0, -1.6), "res://assets/textures/stone_brick.png", 0.50, true)
	HD2DSceneHelper.add_ground_slab(self, "DrawbridgePierR", Vector3(1.1, 4.6, 1.3), Vector3(46.2, 2.0, -1.6), "res://assets/textures/stone_brick.png", 0.50, true)
	HD2DSceneHelper.add_ground_slab(self, "DrawbridgeLintel", Vector3(5.8, 0.75, 1.45), Vector3(44.0, 4.45, -1.6), "res://assets/textures/stone_brick.png", 0.50, false)
	# Bridge deck (lies flat when lowered, tilted neatly inside the stone gate-piers when raised!)
	_drawbridge_deck = HD2DSceneHelper.add_ground_slab(self, "EastDrawbridgeDeck", Vector3(3.4, 0.26, 7.6), Vector3(44.0, -0.05, 1.5), "res://assets/textures/wood_planks.png", 0.55, lowered)
	if not lowered:
		_drawbridge_deck.position = Vector3(44.0, 2.75, -1.45)
		_drawbridge_deck.rotation.x = deg_to_rad(56.0)
		# Invisible blocker across the open river gap until lowered
		_drawbridge_blocker = StaticBody3D.new()
		_drawbridge_blocker.position = Vector3(44.0, 1.2, 1.5)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(3.8, 4.0, 7.4)
		col.shape = box
		_drawbridge_blocker.add_child(col)
		add_child(_drawbridge_blocker)

	# Winch mechanism mounted on the NORTH bank (X=44.0, Z=-4.2)
	var winch := WorldInteractable.new()
	winch.position = Vector3(44.0, 0.05, -4.2)
	winch.add_to_group("interactables")
	add_child(winch)
	winch.setup_winch("east_drawbridge", "东河湾吊桥绞盘", _on_lower_east_drawbridge, 0.0)


func _on_lower_east_drawbridge() -> void:
	if _drawbridge_blocker and is_instance_valid(_drawbridge_blocker):
		_drawbridge_blocker.queue_free()
		_drawbridge_blocker = null
	if _drawbridge_deck and is_instance_valid(_drawbridge_deck):
		_drawbridge_deck.queue_free()
	_drawbridge_deck = HD2DSceneHelper.add_ground_slab(self, "EastDrawbridgeDeck", Vector3(3.6, 0.26, 8.4), Vector3(44.0, -0.05, 1.5), "res://assets/textures/wood_planks.png", 0.55, true)
	GameManager.toast_requested.emit("绞盘链条松开，东河湾木吊桥轰然放下")


# =============================================================================
# 6 HIDDEN LOOT CHEST CALLBACKS
# =============================================================================
func _on_chest_orchard() -> void:
	GameManager.add_silver(25)
	GameManager.add_item("herb_salve", 1)
	GameManager.start_dialogue("旧果园木箱", ["翻开石墙后的旧果箱，底下压着 25 枚银币和一包止血草药膏。"])


func _on_chest_skybridge() -> void:
	GameManager.add_item("wormwood_flask", 2)
	GameManager.add_silver(15)
	GameManager.start_dialogue("走私铁箱", ["栈道露台的铁箱里塞着两瓶苦艾提神酒和 15 枚散碎银币。"])


func _on_chest_watchtower() -> void:
	GameManager.add_silver(35)
	GameManager.add_item("iron_knife", 1)
	GameManager.record_clue("watchtower_log", "瞭望塔三年前的值班火漆记录")
	GameManager.start_dialogue("瞭望塔守备队箱", ["箱底放着 35 枚银币、一把北境铁制猎刀，以及一页残缺记录：三年前七名护矿兵是从西山矿道押进河谷的。"])


func _on_chest_mill() -> void:
	GameManager.add_silver(20)
	GameManager.add_item("lime_tonic", 1)
	GameManager.start_dialogue("磨坊暗藏货箱", ["磨坊后巷木箱里藏着 20 枚银币和一包阿格尼丝清毒散。"])


func _on_chest_herbs() -> void:
	GameManager.add_item("lime_tonic", 2)
	GameManager.start_dialogue("草药匣", ["药田边的木匣里放着两包刚晒好的阿格尼丝清毒散。"])


func _on_chest_northwood() -> void:
	GameManager.add_item("leather_bracer", 1)
	GameManager.add_silver(20)
	GameManager.start_dialogue("北林旧行囊", ["枯树根下压着一只沾泥的行囊，里面有一副厚皮护腕和 20 枚银币。"])


# =============================================================================
# DYNAMIC NPCs & BRANCHING CHECKPOINTS
# =============================================================================
func _spawn_dynamic_npcs() -> void:
	var pid := GameManager.selected_protagonist_id

	if pid != "orin":
		var orin_pos := Vector3(18.5, 0.08, 10.6) if _is_night else Vector3(-3.8, 0.08, 14.0)
		_spawn_npc(orin_pos, "老奥林", 0, [], "res://assets/sprites/npcs.png", _on_orin_talk)

	if pid != "ada":
		var ada_pos := Vector3(-9.2, 0.08, 15.0) if _is_night else Vector3(3.8, 0.08, 13.8)
		_spawn_npc(ada_pos, "文书艾达", 2, [], "res://assets/sprites/npcs.png", _on_ada_talk)

	if pid != "lyra":
		var lyra_pos := Vector3(-52.5, 0.08, 8.2) if not _is_night else Vector3(-6.2, 0.08, 15.5)
		_spawn_npc(lyra_pos, "学徒莱拉", 0, [], "res://assets/sprites/npcs_town.png", _on_lyra_talk)

	if GameManager.world_flags.get("bridge_knocked_out", false):
		_spawn_clue(Vector3(2.8, 0.08, 5.8), "vael_duty_log", "翻倒的桥头灯笼与值班表", [
			"石桥南端空无一人，地上滚着一盏砸瘪的铁皮灯笼。木桩上钉着张涂改过的值班表：『维尔重伤卧床，石桥改由驿馆私兵轮巡。』"
		], Color(0.95, 0.45, 0.36))
	elif pid != "vael":
		_spawn_npc(Vector3(2.8, 0.08, 5.8), "卫兵维尔", 1, [], "res://assets/sprites/npcs.png", _on_vael_talk)

	_spawn_npc(Vector3(-22.5, 1.48, 15.6), "老板娘玛莎", 0, [], "res://assets/sprites/npcs_town.png", _on_martha_talk)

	if _is_night:
		_spawn_clue(Vector3(19.0, 0.08, 9.8), "mill_charred_note", "磨坊门前的半张焚毁货单", [
			"水车磨坊门栓锁死了，门前火盆里还有半张没烧透的纸：『西暗码头……三更前搬上平底船……带足银币』。"
		], Color(1.0, 0.62, 0.28))
		_spawn_npc(Vector3(-52.2, 0.08, 6.2), "磨坊主格雷格", 2, [], "res://assets/sprites/npcs_church.png", _on_greg_talk)
	else:
		_spawn_npc(Vector3(19.0, 0.08, 9.8), "磨坊主格雷格", 2, [], "res://assets/sprites/npcs_church.png", _on_greg_talk)

	var toby_moved: bool = _is_night or GameManager.world_flags.get("toby_hiding", false)
	if toby_moved:
		_spawn_clue(Vector3(31.0, 2.88, -28.0), "toby_wall_mark", "钟楼石阶下的歪扭炭笔画", [
			"原本常蹲在台阶下的哑童不见了，石阶侧面新画着两笔急促的炭笔印：几根交叉的长矛，旁边一个箭头指向东南河湾的草屋与干草垛。"
		], Color(0.76, 0.92, 0.98))
		_spawn_npc(Vector3(54.2, 0.08, 29.5), "哑童托比", 2, [], "res://assets/sprites/npcs_fringe.png", _on_toby_hidden_talk)
	else:
		_spawn_npc(Vector3(31.0, 2.88, -28.0), "哑童托比", 2, [], "res://assets/sprites/npcs_fringe.png", _on_toby_day_talk)

	var keller_pos := Vector3(66.0, 0.08, -5.2) if _is_night else Vector3(11.5, 0.08, -42.5)
	_spawn_npc(keller_pos, "猎户凯勒", 1, [], "res://assets/sprites/npcs_fringe.png", _on_keller_talk)

	_spawn_npc(Vector3(34.5, 2.88, -30.2), "巴尔多院长", 0, [], "res://assets/sprites/npcs_church.png", _on_baldo_talk)
	_spawn_npc(Vector3(-28.0, 1.48, 22.0), "副执事马尔科", 1, [], "res://assets/sprites/npcs_church.png", _on_marco_talk)
	_spawn_npc(Vector3(-28.5, 0.08, -20.8), "掘墓人尤里", 1, [
		"修道院对外说司铎是醉酒撞死的，我收尸时摸了一眼，后脑勺那道口子几乎没出血，多半是死后补的。",
		"真正要命的伤口在耳根后头，细三棱针眼那么大，直扎进去了。旁边这口干井里有铁梯通向地下暗渠。"
	], "res://assets/sprites/npcs_town.png")
	_spawn_npc(Vector3(49.2, 0.08, 24.5), "产婆阿格尼丝", 2, [], "res://assets/sprites/npcs_town.png", _on_agnes_talk)
	_spawn_npc(Vector3(-54.2, 0.08, 6.4), "船老大罗德", 0, [], "res://assets/sprites/npcs_fringe.png", _on_roderick_talk)
	_spawn_npc(Vector3(-29.8, 0.08, 33.8), "塞巴斯蒂安", 1, [
		"难民营里不少弟兄吃了磨坊低价黑麦饼后胃里火烧似的疼，手上还起了白硬皮。",
		"大伙儿饿极了哪管得了那么多，只盼着别真像外头传的那样，冬至一到官兵把全谷烧了。"
	], "res://assets/sprites/npcs_fringe.png")


func _on_west_border() -> void:
	GameManager.travel_to("quarry", "east_gate")


func _on_east_border() -> void:
	GameManager.travel_to("port", "west_road")


func _on_sluice_dam_inspect() -> void:
	GameManager.record_clue("sluice_dam_silt", "东侧石砌大闸的灰白沉砂")
	var lines: Array[String] = [
		"这座两百年前修的石闸挡住了大半河沙。闸门北侧的滞水湾底下沉积着厚厚一层细白矿泥，翻过闸顶流往东边灰水渡口的表层水反而清亮得多。"
	]
	if GameManager.world_stage >= 3:
		lines.append("（闸墩石缝里刚被人凿出几个新孔，塞着油布包——看来范伦丁真打算在冬至夜炸毁大闸淹镇毁证！）")
	GameManager.start_dialogue("百年石砌拦水大闸", lines)


func _on_waypost() -> void:
	GameManager.unlock_waypoint("village", "桤木谷石碑")
	GameManager.start_dialogue("桤木谷旧石碑", [
		"青石碑上刻着灰水流域里程：西行山道通白石矿场，北穿老林抵旧修道院，顺水东下往灰水渡口与圣多马主教城。"
	])


func _on_notice_board() -> void:
	var lines: Array[String] = []
	if GameManager.world_flags.get("bridge_knocked_out", false):
		lines.append("【新贴墨迹未干的通缉单】昨夜有暴徒在南石桥打伤守兵维尔，各商船与城门卫兵留心盘查生面孔。")
	if GameManager.world_flags.get("toby_hiding", false):
		lines.append("【教区告示】修道院钟楼一名哑童擅离院舍，近日若见其在河东草垛或墓园附近徘徊，速报教区驿馆副执事。")
	if _is_night:
		lines.append("【夜行旧告示】入冬河雾重，西暗码头夜里偶有货船靠岸，闲人少去河滩凑热闹。")
	else:
		lines.append("【冬至税册通告】主教城冬至教区大审将近，凡桤木谷磨坊、酒馆与巡礼客栈账目，一律封存备查。")
	lines.append("（木牌最底角被人用炭笔涂了个小草屋和草垛的歪扭记号。）")
	GameManager.start_dialogue("镇公所手抄布告", lines)


func _on_tavern_rest() -> void:
	var next_lbl := "白昼" if _is_night else "深夜"
	var cb_rest := func(): GameManager.request_toggle_time_of_day("tavern_front")
	GameManager.start_dialogue_with_choices("橡木桶酒馆客房", [
		"炉火还算暖和，要在这里歇一觉吗？"
	], [
		{"label": "歇到%s" % next_lbl, "callback": cb_rest},
		{"label": "先不歇息", "callback": Callable()}
	])


func _on_orin_talk() -> void:
	GameManager.start_quest("sewer_valves", "三处地气总阀", "main", "老奥林",
		"桤木谷底下有三条十一年前修好的地气通道，关掉广场、磨坊和北林古坛底下的三处总阀，能切断北林青铜鹿像的蒸汽供能。",
		"大幅削弱北林古坛青铜鹿像")
	if GameManager.is_member_in_party("orin"):
		GameManager.start_dialogue("老奥林", [
			"既然一块儿走，地底下的水闸和暗门交给我。酒馆后院、磨坊水车、墓园枯井和西北瞭望塔底下都有竖梯能下去。"
		])
		return
	var intro := "大晚上的还跑水车边晃悠？这底下淤的白泥跟西山矿场泵阀里抠出来的一模一样。" if _is_night else "别拿那副打量骗子的眼神看我。地下三处气阀要是再不关，等冬至大审的兵一来，全镇都得陪葬。"
	var cb_join := func():
		GameManager.recruit_member("orin")
		GameManager.start_dialogue("老奥林", ["行，算我一个。先说好，真要是谁想放水淹镇子，老头子第一个掀桌子。"])
	var cb_skip := func():
		GameManager.start_dialogue("老奥林", ["随你，别把暗渠里的阀门拧反了就行。"])
	GameManager.start_dialogue_with_choices("老奥林", [intro], [
		{"label": "邀老奥林入队", "callback": cb_join},
		{"label": "各自行动", "callback": cb_skip}
	])


func _on_ada_talk() -> void:
	GameManager.start_quest("mathias_truth", "马提亚司铎的真正死因", "main", "文书艾达",
		"审计老司铎马提亚死在反锁的修道院酒窖里。须查清酒馆银杯里的药量、墓园掘墓人的验尸口供以及酒窖暗门痕迹。",
		"决定冬至摊牌能否翻案")
	if GameManager.is_member_in_party("ada"):
		GameManager.start_dialogue("文书艾达", ["按 [0] 可以随时翻看卷宗记录。拿到新的证物或口供，我们一起核对。"])
		return
	var line := "夜里这镇子比白天诚实多了。听说磨坊主半夜总往西码头跑，你在查这案子？" if _is_night else "我奉圣多马审计署公文来查马提亚司铎失联一案。你要是手里有修道院或酒馆的实情，不妨摊开来说。"
	var cb_join := func():
		GameManager.recruit_member("ada")
		GameManager.start_dialogue("文书艾达", ["可以合作。但丑话说在前头，我不替任何人做伪证，也不沾黑钱。"])
	var cb_skip := func():
		GameManager.start_dialogue("文书艾达", ["无妨。你在广场或酒馆附近还能找到我。"])
	GameManager.start_dialogue_with_choices("文书艾达", [line], [
		{"label": "邀艾达入队", "callback": cb_join},
		{"label": "暂不结伴", "callback": cb_skip}
	])


func _on_lyra_talk() -> void:
	if GameManager.is_member_in_party("lyra"):
		GameManager.start_dialogue("学徒莱拉", ["我腰里这盏铜灯装的是科林铺子的硝油。真要钻暗渠或听壁角，叫我就行。"])
		return
	var cb_join := func():
		GameManager.recruit_member("lyra")
		GameManager.start_dialogue("学徒莱拉", ["行，多个人多双眼睛。不过要是扯到我师父铺子的货单，你可别拿去换官家赏银。"])
	var cb_skip := func():
		GameManager.start_dialogue("学徒莱拉", ["那正好，互不相欠。"])
	GameManager.start_dialogue_with_choices("学徒莱拉", [
		"别挡道，我从灰水渡口坐船上来找修道院结清六十枚银币的硝油账，顺便看看三年前调去北境的我哥到底出什么事了。"
	], [
		{"label": "邀莱拉入队", "callback": cb_join},
		{"label": "各走各的路", "callback": cb_skip}
	])


func _on_vael_talk() -> void:
	var pid := GameManager.selected_protagonist_id
	GameManager.start_quest("bridge_crossing", "石桥过河的抉择", "main", "卫兵维尔",
		"守桥兵维尔在石桥南端盘查过客。可以给钱贿赂、亮公文威吓、直接动手打晕，或走暗渠/渡船/东木桥绕行。",
		"影响维尔生死招募与全镇风声")
	if GameManager.is_member_in_party("vael"):
		GameManager.start_dialogue("卫兵维尔", ["桥北夜里雾重，那帮穿旧甲的死人只追火光。真要硬闯别举着明火往里扎。"])
		return
	var intro_lines: Array[String] = []
	if _is_night:
		intro_lines = [
			"（维尔打了个哈欠，压低声音）大晚上的过桥干嘛？北边雾里老有铁戟拖地的动静，听得人脊梁发凉……",
			"周二夜里副执事叫我帮着抬那位司铎进修道院酒窖时，我眼角瞟见后墙砖缝里伸出只旧护矿队铁手套。你要是能带我脱身，我什么都说。"
		]
	else:
		intro_lines = [
			"站住。副执事马尔科交代过，眼下冬至大审将近，生面孔过石桥一律盘查登记。",
			"要么按老规矩意思一下，要么乖乖回南岸呆着。"
		]
	var cb_bribe := func():
		GameManager.spend_silver(20)
		GameManager.world_flags["bridge_bribed"] = true
		GameManager.advance_world_stage(2)
		GameManager.update_quest("bridge_crossing", "花 20 银币贿赂了维尔过桥。维尔嘴松，恐怕很快会把你的长相透给磨坊主格雷格。", "completed")
		GameManager.start_dialogue("卫兵维尔", ["痛快。过去吧，就当没见过我。（他掂了掂银币，眼睛却往东边磨坊方向瞟了一眼）"])
	var cb_intimidate := func():
		GameManager.world_flags["bridge_intimidated"] = true
		GameManager.world_flags["toby_hiding"] = true
		GameManager.advance_world_stage(2)
		GameManager.update_quest("bridge_crossing", "强硬压住维尔免费过了桥，但动静传去了教区驿馆，风声骤紧。", "completed")
		GameManager.start_dialogue("卫兵维尔", ["行行行，官大压死人，你过去就是……不过闹这么大动静，副执事那边肯定立刻就能听见风声。"])
	var cb_ko := func():
		GameManager.world_flags["bridge_knocked_out"] = true
		GameManager.advance_world_stage(2)
		GameManager.update_quest("bridge_crossing", "直接打晕了守桥兵维尔强闯过桥。他重伤卧床，镇公所很快会贴出通缉告示。", "failed")
		AudioManager.play_sfx("hit", -2.0)
		GameManager.start_dialogue("石桥冲突", ["你一记闷棍放倒了维尔，把他拖进桥头草丛。石桥空了出来，但你听见远处驿馆有人拉开木窗往这边张望。"])
		GameManager.travel_to("village", "bridge_south")
	var cb_recruit := func():
		GameManager.recruit_member("vael")
		GameManager.update_quest("bridge_crossing", "趁深夜套出维尔帮马尔科搬尸的内情，并说服维尔加入队伍。", "completed")
		GameManager.start_dialogue("卫兵维尔", ["成交。这鬼地方我是多一天也不想替马尔科卖命了。"])
	var cb_leave := func():
		GameManager.start_dialogue("卫兵维尔", ["算你识相。西码头罗德的船、酒馆后院的地窖门，我可什么都没说啊。"])

	var can_intimidate := (pid == "ada") or GameManager.is_member_in_party("ada") or GameManager.get_active_atk() >= 22
	var opts: Array = [
		{"label": "塞 20 银币贿赂过桥", "disabled": GameManager.silver_coins < 20, "callback": cb_bribe},
		{"label": "亮公文 / 威吓强过", "disabled": not can_intimidate, "callback": cb_intimidate},
		{"label": "直接动手打晕维尔", "callback": cb_ko},
	]
	if _is_night:
		opts.append({"label": "稳住维尔，邀他同行", "callback": cb_recruit})
	else:
		opts.append({"label": "转身离开", "callback": cb_leave})
	GameManager.start_dialogue_with_choices("卫兵维尔", intro_lines, opts)


func _on_martha_talk() -> void:
	var pid := GameManager.selected_protagonist_id
	GameManager.start_quest("martha_cup", "酒馆里的残酒银杯", "main", "老板娘玛莎",
		"案发夜马提亚在橡木桶酒馆喝过温红酒，玛莎把那只银边酒杯藏了起来。可花钱买、交易，或深夜从地下暗窖潜入偷走。",
		"查清马提亚真实死因的关键物证")
	var next_lbl := "白昼" if _is_night else "深夜"
	var m_lines: Array[String] = []
	if _is_night:
		m_lines = ["店里刚打烊。夜里说话方便些——听说修道院那边这两天闹得厉害，那个不爱说话的小孩都没去钟楼了，兴许躲河东老阿格尼丝草屋后头去了。"]
	else:
		m_lines = ["周二晚上马提亚确实在我这儿喝了半杯温红酒，后来自己抓着皮袋跌跌撞撞出门的。你要打听酒杯，还是想开间房歇到天黑？"]
	var cb_rest := func(): GameManager.request_toggle_time_of_day("tavern_front")
	var m_opts: Array = [
		{"label": "在酒馆歇到%s" % next_lbl, "callback": cb_rest}
	]
	if not GameManager.world_flags.get("martha_cup_obtained", false):
		var cb_buy := func():
			GameManager.spend_silver(30)
			GameManager.world_flags["martha_cup_obtained"] = true
			GameManager.world_flags["martha_cup_bought"] = true
			GameManager.record_clue("silver_cup", "残存苦艾草的银边酒杯")
			GameManager.update_quest("martha_cup", "花 30 银币从玛莎手里买下银边酒杯。玛莎顺口透漏：当晚九点半后有人见过黑袍副执事往石桥北坡去了。", "completed")
			GameManager.start_dialogue("老板娘玛莎", ["拿去吧。附送你一句话：那点苦艾草毒不死人。周二快十点的时候，我倒泔水看见副执事马尔科从桥北坡匆匆回来，靴底全沾着白灰。"])
		m_opts.append({"label": "花 30 银币买下残酒银杯", "disabled": GameManager.silver_coins < 30, "callback": cb_buy})
		if pid == "ada" or GameManager.is_member_in_party("ada"):
			var cb_exch := func():
				GameManager.world_flags["martha_cup_obtained"] = true
				GameManager.world_flags["martha_ally"] = true
				GameManager.record_clue("silver_cup", "残存苦艾草的银边酒杯")
				GameManager.update_quest("martha_cup", "以重查亡夫旧案为条件，玛莎免费交出银边酒杯，并承诺暗中替你照应。", "completed")
				GameManager.start_quest("martha_husband", "沉河的盐船", "side", "老板娘玛莎",
					"镇上都传玛莎丈夫五年前走私盐淹死，格雷格拿这事一直捏着她。玛莎怀疑当年运的根本不是盐，得去下游灰水渡口盐仓查旧运单。",
					"查清真相或可换得玛莎信任")
				GameManager.start_dialogue("老板娘玛莎", ["你要是真能替我那死鬼翻出五年前的船单，这杯子白送你！以后私兵搜镇，我酒馆后屋随时替你藏人。"])
			m_opts.append({"label": "答应重查她亡夫沉船旧案，换取酒杯", "callback": cb_exch})
	else:
		var cb_husb := func():
			GameManager.start_quest("martha_husband", "沉河的盐船", "side", "老板娘玛莎",
				"镇上都传玛莎丈夫五年前走私盐淹死，格雷格拿这事一直捏着她。得去下游灰水渡口盐仓查清五年前那批货到底是什么。",
				"查清真相或可换得玛莎信任")
			GameManager.start_dialogue("老板娘玛莎", ["格雷格总拿我丈夫走私盐淹死的事压我……可我男人水性好得很，哪能平白淹死在浅湾里？你要是下灰水渡口，帮我留意一下盐仓五年前的运单。"])
		m_opts.append({"label": "打听她亡夫五年前沉船的旧事", "callback": cb_husb})
	if GameManager.world_flags.get("martha_husband_solved", false) and not GameManager.world_flags.get("martha_reward_given", false):
		var cb_deliver := func():
			GameManager.world_flags["martha_reward_given"] = true
			GameManager.world_flags["martha_ally"] = true
			GameManager.add_silver(40)
			GameManager.add_item("lime_tonic", 2)
			GameManager.start_dialogue("老板娘玛莎", [
				"（她死死攥着灰水渡口盐仓旧货单的抄本，眼圈瞬间红了）我就知道我男人不是走私盐的贼……是格雷格那个畜生买凶沉的船！",
				"这四十枚银币和两包清毒散你收着。从今晚起，酒馆后屋随时替你藏人——托比那孩子我也照看稳妥了，冬至公审我第一个出面指认格雷格！"
			])
		m_opts.insert(0, {"label": "把渡口盐仓五年前真实货单交给玛莎", "callback": cb_deliver})
	m_opts.append({"label": "先聊到这儿", "callback": Callable()})
	GameManager.start_dialogue_with_choices("老板娘玛莎", m_lines, m_opts)


func _on_greg_talk() -> void:
	if _is_night:
		GameManager.start_quest("moldy_grain", "发霉的救济麦", "side", "磨坊主格雷格",
			"格雷格深更半夜躲在西暗码头找罗德雇船跑路，嘴里还提到了磨坊里掺了矿场石膏粉的陈麦。",
			"查清毒麦去向或逼供格雷格")
		GameManager.start_dialogue("磨坊主格雷格", [
			"你、你怎么大半夜摸到码头来了？！我只是来找罗德结一笔陈年运费，没打算跑路！",
			"司铎真不是我害死的！我就是怕他查出我往陈麦里掺了矿场收来的便宜石膏粉，才让玛莎加了点苦艾草想偷账本……天晓得他怎么死在修道院里了！"
		])
	else:
		GameManager.start_quest("moldy_grain", "发霉的救济麦", "side", "磨坊主格雷格",
			"难民营吃了磨坊低价黑麦饼后胃疼牙涩。格雷格矢口否认，得去问问产婆阿格尼丝，或趁深夜盯紧格雷格的行踪。",
			"解锁清毒散药方与矿渣旁证")
		if GameManager.world_flags.get("bridge_bribed", false):
			GameManager.start_dialogue("磨坊主格雷格", [
				"（他正手忙脚乱往麻袋里塞账本，抬头一惊）维尔刚才捎话说过桥来了个爱打听事的，就是你吧？",
				"我这磨坊干干净净，粮税一分没少交，少来翻我的面粉袋！"
			])
		else:
			GameManager.start_dialogue("磨坊主格雷格", [
				"水车转得好好的，今年的粮税我也一分没少交。马提亚死在北边，跟我南岸磨坊有什么关系？",
				"水车下头那个暗闸早废了，里头全是污水，白天闲人别往那儿凑。"
			])


func _on_toby_hidden_talk() -> void:
	GameManager.start_quest("toby_sketches", "墙角的炭笔画", "side", "哑童托比",
		"躲在河东草屋后头的哑童托比目击了案发夜的石桥，兜里还攥着马提亚临死前塞给他的一枚染血黄铜审计印戒。",
		"获得关键微缩批文铁证")
	if not GameManager.world_flags.get("toby_ring_got", false):
		GameManager.world_flags["toby_ring_got"] = true
		GameManager.record_clue("mathias_ring", "染血的黄铜审计印戒")
		GameManager.update_quest("toby_sketches", "在河东阿格尼丝草屋后找到了躲藏的托比，他悄悄塞来一枚染血的黄铜审计印戒——拧开底盖竟藏着五年前范伦丁与马提亚双签的矿场批文！", "completed")
		GameManager.start_dialogue("哑童托比", [
			"男孩缩在草屋后的干草垛里发抖，认出你不是驿馆私兵后，飞快摊开手掌塞来一枚染着暗红血渍的黄铜审计印戒。",
			"你拧开戒面暗格，里面卷着半寸微缩羊皮纸：五年前批准白石矿场超采的批文上，范伦丁的名字旁边，赫然副署着『马提亚』。"
		])
	else:
		GameManager.start_dialogue("哑童托比", ["男孩把炭条抱在怀里，朝阿格尼丝的草屋点了点头，示意自己在这里很安全。"])


func _on_toby_day_talk() -> void:
	GameManager.start_quest("toby_sketches", "墙角的炭笔画", "side", "哑童托比",
		"修道院钟楼下的哑童用炭条画了案发夜有人拖着司铎走运酒暗门的草图。听说夜深或起风声时，他会躲去河东老产婆草屋那边。",
		"安抚并保护托比")
	GameManager.start_dialogue("哑童托比", [
		"男孩不会说话，蹲在地上用炭条飞快画了一张草图递过来。",
		"画里是石桥北坡：一个穿黑长袍的人把晕倒的司铎和守桥兵一块儿抬进修道院运酒暗门。男孩画完又死死捂住了自己衣兜，不敢拿给你看。"
	])


func _on_keller_talk() -> void:
	var pid := GameManager.selected_protagonist_id
	if _is_night:
		GameManager.start_quest("six_graves", "六块无名木牌", "side", "猎户凯勒",
			"北岸墓园角落有六块没刻字的无名木牌，埋着三年前从上游押下来的护矿兵。凯勒对那六个人的步态熟得反常，左手腕还缠着厚麻布。",
			"查清六名阵亡护矿兵姓名并揭开凯勒真身")
		var k_lines: Array[String] = [
			"（他压低帽檐，粗布围住下半张脸，左手腕紧紧缠着几圈厚麻布，嗓音像砂纸一样哑）夜里别举着明火往北林深处凑，那些穿旧甲的家伙只追热气。"
		]
		if GameManager.clues_found.has("ossuary_wall") and not GameManager.world_flags.get("keller_revealed", false):
			GameManager.world_flags["keller_revealed"] = true
			GameManager.record_clue("roland_identity", "凯勒即失踪三年的护矿兵罗兰")
			k_lines = [
				"（见你拿出地下砖墙里抄录的六名护矿兵编号，他沉默了许久，缓缓扯下粗布巾露出一道炭灰烫伤的旧疤）",
				"……三年前被押进乱葬坑的是七个人。老产婆阿格尼丝把我从灰土里刨出来时，嗓子和脸都毁了。我怕连累渡口那丫头，才一直躲在林子里没敢认她。",
				"两周前塞进马提亚司铎邮袋里的矿粉和调防回执，是我请阿格尼丝帮着夹进去的。把那六个弟兄的编号带回灰水渡口交给遗属吧。"
			]
		elif not GameManager.world_flags.get("keller_salve_given", false):
			GameManager.world_flags["keller_salve_given"] = true
			GameManager.add_item("herb_salve", 1)
			if pid == "lyra" or GameManager.is_member_in_party("lyra"):
				k_lines.append("（他的视线在莱拉腰间那盏旧铜油灯上停了好一会儿，什么也没问，塞过来一包止血草药膏）拿着，林子里湿气重，别咳出病来。")
			else:
				k_lines.append("拿着这包草药，最东头旧木板桥能绕开石桥守兵，北岸东坡的绞盘还能把河湾吊桥放下来。")
		GameManager.start_dialogue("猎户凯勒", k_lines)
	else:
		GameManager.start_dialogue("猎户凯勒", [
			"（他裹着粗布巾靠在树影里，声音极哑）白天别往林子深处晃，最东边有座旧木板桥能绕过石桥。真要打听林子里的事，天黑再来桥头找我。"
		])


func _on_baldo_talk() -> void:
	GameManager.start_quest_by_id("priory_cellar", false)
	var can_persuade := GameManager.clues_found.has("silver_cup") or GameManager.selected_protagonist_id == "ada" or GameManager.is_member_in_party("ada") or GameManager.selected_protagonist_id == "lyra"
	if not GameManager.shortcuts_unlocked.has("sewer_cellar_gate") and can_persuade:
		var cb_persuade := func():
			GameManager.shortcuts_unlocked["sewer_cellar_gate"] = true
			GameManager.shortcuts_unlocked["priory_front_gate"] = true
			if GameManager.selected_protagonist_id == "lyra" and not GameManager.world_flags.get("baldo_debt_paid", false):
				GameManager.world_flags["baldo_debt_paid"] = true
				GameManager.add_silver(60)
				GameManager.update_quest("pov_lyra", "巴尔多院长结清了 60 枚硝油银币欠账并交出酒窖钥匙，但酒窖后墙的秘密已藏不住了。", "")
			GameManager.update_quest("priory_cellar", "说服巴尔多院长交出修道院正门与地下酒窖铁栅门钥匙。", "")
			GameManager.start_dialogue("巴尔多院长", [
				"……罢了，事到如今我也瞒不住了。铁栅门钥匙你拿去，酒窖里马提亚司铎遇害的现场我一根指头没动过。若能洗脱我杀害钦差的冤枉，就算把我假神迹的丑事抖出去我也认了！"
			])
		GameManager.start_dialogue_with_choices("巴尔多院长", [
			"马提亚司铎生前查账查得太细，偏偏死在我院里的酒窖，我真是百口莫辩！地窖砖墙后头这几天又在刮砖头了……"
		], [
			{"label": "摊牌稳住巴尔多，和平索要修道院与酒窖钥匙", "callback": cb_persuade},
			{"label": "先不惊动他", "callback": Callable()}
		])
		return
	if _is_night:
		GameManager.start_dialogue("巴尔多院长", [
			"你听见没？地窖砖墙后头又在刮砖头了……老奥林拿木楔顶根本撑不了几天。",
			"我发誓我没往主教城寄过什么举报信！到底是谁把矿粉塞进我邮袋里的……"
		])
	else:
		GameManager.start_dialogue("巴尔多院长", [
			"酒窖与正门铁栅我已经放开了。真凶绝不是我，马提亚绝不是喝假酒撞死的！"
		])


func _on_marco_talk() -> void:
	if GameManager.world_flags.get("toby_hiding", false):
		GameManager.start_dialogue("副执事马尔科", [
			"桥头闹出那么大动静，倒省得我慢慢查了。对了，你要是在河东见着那个从钟楼跑丢的哑巴小子，记得替我拎回来。"
		])
	else:
		GameManager.start_dialogue("副执事马尔科", [
			"等冬至教区大审一开，卡西乌斯大人自然会来清查桤木谷这十年的烂账。",
			"看我靴子干什么？山道石板沾点白灰很稀奇吗？少管闲事。"
		])


func _on_agnes_talk() -> void:
	var lines: Array[String] = [
		"低洼处穷人得的那种咳血长白痂的病根本不人传人——喝麦酒、住高台石屋的富户一个个好好的，倒霉的全是生喝河水和吃磨坊掺灰陈麦的穷苦人。"
	]
	if _is_night:
		lines.append("夜里我屋后干草垛偶尔有怕生的小家伙躲进来过夜，你轻点声，别吓着他。往东还有座旧木板桥通去北岸。")
	else:
		lines.append("从我屋后往东绕有座旧木板桥，过去后能摸到河湾吊桥的北岸绞盘，把吊桥放下来以后来回省脚程得多。")
	GameManager.start_dialogue("产婆阿格尼丝", lines)


func _on_roderick_talk() -> void:
	var intro := "夜里河雾正好遮眼。格雷格今晚出高价想买夜船逃去灰水渡口，你俩要算账自己算，别把血溅我船板上。" if _is_night else "要过河去北岸？站在码头边上按 [E] 就行。要是打算顺流南下回灰水渡口，我随时能起锚。"
	GameManager.start_dialogue_with_choices("船老大罗德", [intro], [
		{"label": "乘平底船顺流前往 灰水渡口码头", "callback": func(): GameManager.travel_to("port", "pier")},
		{"label": "先留在桤木谷", "callback": Callable()}
	])


func _add_organic_ground_bank(name_str: String, size: Vector3, pos: Vector3, mat: ShaderMaterial) -> void:
	var body := StaticBody3D.new()
	body.name = name_str
	body.position = pos
	var mi := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mi.mesh = box_mesh
	mi.material_override = mat
	body.add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _build_natural_perimeter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	var tree_models := [
		"res://assets/models/tree_emerald.glb",
		"res://assets/models/tree_autumn.glb",
		"res://assets/models/tree_blossom.glb",
	]

	# 1) Rocky Mountain Cliff Bluffs sealing West Quarry Canyon, North Mountain Ridge, East Gorge & South Foothills
	var cliff_spots := [
		# West Quarry Limestone Canyon Cliffs (X = -104..-124)
		[Vector3(-106.0, 0.0, -56.0), 82.0, 1.35], [Vector3(-106.0, 0.0, -32.0), 95.0, 1.25],
		[Vector3(-106.0, 0.0, -10.0), 88.0, 1.15], [Vector3(-106.0, 0.0, 26.0), 92.0, 1.25],
		[Vector3(-106.0, 0.0, 50.0), 80.0, 1.30], [Vector3(-106.0, 0.0, 74.0), 96.0, 1.35],
		[Vector3(-124.0, 0.0, -18.0), 85.0, 1.65], [Vector3(-124.0, 0.0, 36.0), 92.0, 1.65],
		# North Mountain Ridge Cliffs flanking Northwood Sanctum Trail (Z = -92..-116)
		[Vector3(-84.0, 0.0, -92.0), 12.0, 1.40], [Vector3(-58.0, 0.0, -94.0), -8.0, 1.45],
		[Vector3(-30.0, 0.0, -94.0), 6.0, 1.35], [Vector3(30.0, 0.0, -94.0), -10.0, 1.35],
		[Vector3(58.0, 0.0, -92.0), 14.0, 1.45], [Vector3(84.0, 0.0, -90.0), -6.0, 1.40],
		[Vector3(-42.0, 0.0, -112.0), 4.0, 1.70], [Vector3(42.0, 0.0, -112.0), -6.0, 1.70],
		# East River Gorge Cliffs & Headlands (X = +104..+124)
		[Vector3(106.0, 0.0, -58.0), -85.0, 1.30], [Vector3(106.0, 0.0, -32.0), -94.0, 1.25],
		[Vector3(106.0, 0.0, -10.0), -88.0, 1.15], [Vector3(106.0, 0.0, 28.0), -90.0, 1.25],
		[Vector3(106.0, 0.0, 54.0), -82.0, 1.30], [Vector3(124.0, 0.0, -18.0), -90.0, 1.60],
		# South Foothill Bluffs (Z = +88..+106)
		[Vector3(-76.0, 0.0, 88.0), 175.0, 1.30], [Vector3(-44.0, 0.0, 90.0), 185.0, 1.25],
		[Vector3(44.0, 0.0, 90.0), 172.0, 1.25], [Vector3(76.0, 0.0, 88.0), 184.0, 1.30],
	]
	for cf in cliff_spots:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/cliff_bluff.glb", cf[0], cf[1], Vector3.ONE * cf[2])

	# 2) Dense Multi-Layer Perimeter Forest Wall wrapping ALL 4 Sides (75m deep canopy, ZERO void edge!)
	var forest_belts := [
		# North deep darkwood belt (left & right of Sanctum trail)
		[Rect2(-128.0, -124.0, 120.0, 44.0), 58],
		[Rect2(8.0, -124.0, 120.0, 44.0), 58],
		# West canyon woods (North & South of West Quarry Road)
		[Rect2(-132.0, -80.0, 36.0, 74.0), 34],
		[Rect2(-132.0, 18.0, 36.0, 74.0), 34],
		# East river gorge woods (North & South of East Port Road)
		[Rect2(96.0, -80.0, 36.0, 74.0), 34],
		[Rect2(96.0, 18.0, 36.0, 74.0), 34],
		# South foothill woods (West & East of South Highway)
		[Rect2(-126.0, 76.0, 118.0, 46.0), 52],
		[Rect2(8.0, 76.0, 118.0, 46.0), 52],
	]
	for fb in forest_belts:
		var rect: Rect2 = fb[0]
		var count: int = fb[1]
		for _i in range(count):
			var tx := rng.randf_range(rect.position.x, rect.end.x)
			var tz := rng.randf_range(rect.position.y, rect.end.y)
			if abs(tz - 1.5) < 6.0:
				continue
			var m_path: String = tree_models[rng.randi_range(0, 2 if rng.randf() < 0.16 else 1)]
			var sc := rng.randf_range(1.25, 1.85)
			HD2DSceneHelper.spawn_glb(self, m_path, Vector3(tx, 0.0, tz), rng.randf_range(0.0, 360.0), Vector3.ONE * sc)

	# 3) Organic Mossy Boulders framing road bends, terrace corners, riverbanks & forest edges
	var boulders := [
		Vector3(-13.5, 0.0, 7.2), Vector3(13.2, 0.0, 7.4), Vector3(-13.8, 0.0, 25.8),
		Vector3(-39.2, 0.0, 25.8), Vector3(-42.5, 0.0, 7.0), Vector3(-62.0, 0.0, 7.2),
		Vector3(38.0, 0.0, 6.8), Vector3(58.5, 0.0, 7.2), Vector3(78.5, 0.0, 6.8),
		Vector3(-13.5, 0.0, -4.5), Vector3(13.5, 0.0, -4.5), Vector3(-39.5, 0.0, -14.5),
		Vector3(14.5, 0.0, -13.2), Vector3(47.2, 0.0, -13.0), Vector3(72.0, 0.0, -6.5),
		Vector3(-76.0, 0.0, 16.5), Vector3(-92.0, 0.0, 6.8), Vector3(92.0, 0.0, 16.5),
		Vector3(-12.5, 0.0, 60.0), Vector3(13.0, 0.0, 62.0), Vector3(-8.5, 0.0, -64.0),
		Vector3(8.5, 0.0, -64.0),
	]
	for bp in boulders:
		var sc := rng.randf_range(0.75, 1.25)
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/boulder_cluster.glb", bp, rng.randf_range(0.0, 360.0), Vector3.ONE * sc)


func _scatter_forest_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612
	var models := [
		"res://assets/models/tree_emerald.glb",
		"res://assets/models/tree_autumn.glb",
		"res://assets/models/tree_blossom.glb",
	]
	var zones := [
		Rect2(-92.0, -78.0, 46.0, 28.0),  # Far NW highland pine woods
		Rect2(-38.0, -76.0, 28.0, 36.0),  # North-West deep forest
		Rect2(10.0, -76.0, 32.0, 26.0),   # North-East deep forest
		Rect2(50.0, -74.0, 42.0, 56.0),   # Far East cliff forest
		Rect2(-92.0, 20.0, 38.0, 50.0),   # Far SW Quarry woodland
		Rect2(58.0, 22.0, 34.0, 48.0),    # Far SE riverbend forest
		Rect2(-32.0, 48.0, 24.0, 22.0),   # South-west orchard edge
		Rect2(12.0, 50.0, 42.0, 22.0),    # South-east orchard edge
	]
	for rect in zones:
		for _i in range(11):
			var tx := rng.randf_range(rect.position.x, rect.end.x)
			var tz := rng.randf_range(rect.position.y, rect.end.y)
			if abs(tx) < 5.8 or (abs(tx - 66.0) < 4.5) or (abs(tx - 86.0) < 5.5 and abs(tz - 12.0) < 10.0):
				continue
			var m_path: String = models[rng.randi_range(0, 2 if rng.randf() < 0.22 else 1)]
			var sc := rng.randf_range(1.12, 1.46)
			HD2DSceneHelper.spawn_glb(self, m_path, Vector3(tx, 0.0, tz), rng.randf_range(0.0, 360.0), Vector3.ONE * sc, Vector3(0.9, 3.0, 0.9))


## Guaranteed 100% Visual + Collision Stair Alignment Helper!
## ascend_dir is the direction the player climbs UP ("N"=-Z, "S"=+Z, "W"=-X, "E"=+X).
## stone_stairs.glb naturally ascends toward -Z (North) at rot_y = 0 deg.
func _add_stairs(pos: Vector3, ascend_dir: String) -> void:
	var glb_rot_y := 0.0
	var ramp_sz := Vector3(3.8, 0.30, 4.2)
	var ramp_rot := Vector3.ZERO
	var ramp_off := Vector3(0.0, 0.56, 0.0)
	match ascend_dir:
		"N":
			glb_rot_y = 0.0
			ramp_sz = Vector3(3.8, 0.30, 4.2)
			ramp_rot = Vector3(deg_to_rad(20.5), 0.0, 0.0)
			ramp_off = Vector3(0.0, 0.56, 0.05)
		"S":
			glb_rot_y = 180.0
			ramp_sz = Vector3(3.8, 0.30, 4.2)
			ramp_rot = Vector3(deg_to_rad(-20.5), 0.0, 0.0)
			ramp_off = Vector3(0.0, 0.56, -0.05)
		"W":
			glb_rot_y = 90.0
			ramp_sz = Vector3(4.2, 0.30, 3.8)
			ramp_rot = Vector3(0.0, 0.0, deg_to_rad(-20.5))
			ramp_off = Vector3(0.05, 0.56, 0.0)
		"E":
			glb_rot_y = -90.0
			ramp_sz = Vector3(4.2, 0.30, 3.8)
			ramp_rot = Vector3(0.0, 0.0, deg_to_rad(20.5))
			ramp_off = Vector3(-0.05, 0.56, 0.0)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_stairs.glb", pos, glb_rot_y, Vector3.ONE)
	var body := StaticBody3D.new()
	body.position = pos + ramp_off
	body.rotation = ramp_rot
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = ramp_sz
	col.shape = box
	body.add_child(col)
	add_child(body)


func _add_invisible_wall(pos: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	add_child(body)


func _add_bridge_ramp(pos: Vector3, sz: Vector3, rot_x_rad: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.x = rot_x_rad
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	body.add_child(col)
	add_child(body)


func _add_flicker_light(pos: Vector3, col: Color, energy: float, r: float) -> void:
	if not _is_night:
		return
	var l := HD2DSceneHelper.add_warm_lantern_light(self, pos, col, energy, r)
	_lantern_lights.append(l)


func _spawn_npc(pos: Vector3, npc_name: String, frame_idx: int, lines: Array[String], sheet_path: String, cb: Callable = Callable()) -> void:
	var n := WorldInteractable.new()
	n.position = pos
	n.add_to_group("interactables")
	add_child(n)
	n.setup_npc(npc_name, frame_idx, lines, sheet_path, cb)


func _spawn_custom(pos: Vector3, title_text: String, prompt: String, cb: Callable, glow_col: Color = Color(0.95, 0.86, 0.56)) -> void:
	var c := WorldInteractable.new()
	c.position = pos
	c.add_to_group("interactables")
	add_child(c)
	c.setup_custom(title_text, prompt, cb, glow_col)


func _spawn_loot_chest(pos: Vector3, title_text: String, cb: Callable, rot_y: float = 0.0) -> void:
	var ch := WorldInteractable.new()
	ch.position = pos
	ch.add_to_group("interactables")
	add_child(ch)
	ch.setup_loot_chest(title_text, title_text, cb, rot_y)


func _spawn_brazier(pos: Vector3, bid: String) -> void:
	var b := WorldInteractable.new()
	b.position = pos
	b.add_to_group("interactables")
	add_child(b)
	b.setup_brazier(bid, false)


func _spawn_hatch(pos: Vector3, zone_dest: String, spawn_id: String, label_text: String, glb: String, rot_y: float) -> void:
	var h := WorldInteractable.new()
	h.position = pos
	h.add_to_group("interactables")
	add_child(h)
	h.setup_hatch(zone_dest, spawn_id, label_text, glb, rot_y)


func _spawn_ferry(pos: Vector3, dest: Vector3, label_text: String) -> void:
	var f := WorldInteractable.new()
	f.position = pos
	f.add_to_group("interactables")
	add_child(f)
	f.setup_ferry(dest, label_text)


func _spawn_clue(pos: Vector3, cid: String, title_text: String, lines: Array[String], glow_col: Color = Color(0.95, 0.84, 0.48), cb: Callable = Callable()) -> void:
	var c := WorldInteractable.new()
	c.position = pos
	c.add_to_group("interactables")
	add_child(c)
	c.setup_clue(cid, title_text, lines, glow_col, cb)


func _scatter_grass_tufts() -> void:
	var tuft_tex: Texture2D = load("res://assets/textures/grass_tuft.png")
	if tuft_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var zones := [
		Rect2(-24.0, 22.0, 48.0, 28.0),
		Rect2(-74.0, 24.0, 44.0, 32.0),
		Rect2(28.0, 20.0, 44.0, 34.0),
		Rect2(-72.0, -62.0, 46.0, 42.0),
		Rect2(-18.0, -62.0, 36.0, 48.0),
		Rect2(38.0, -56.0, 34.0, 42.0),
	]
	for rect in zones:
		for _i in range(22):
			var gx := rng.randf_range(rect.position.x, rect.end.x)
			var gz := rng.randf_range(rect.position.y, rect.end.y)
			if abs(gx) < 4.5:
				continue
			var sp := Sprite3D.new()
			sp.texture = tuft_tex
			sp.pixel_size = rng.randf_range(0.024, 0.034)
			sp.centered = false
			sp.offset = Vector2(-24, 0)
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.shaded = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.flip_h = rng.randf() > 0.5
			sp.position = Vector3(gx, 0.02, gz)
			add_child(sp)


func _process(delta: float) -> void:
	_time += delta
	if _waterwheel:
		_waterwheel.rotation.z -= delta * 0.75
	if _barge:
		_barge.position.y = -0.45 + sin(_time * 1.8) * 0.06
		_barge.rotation.z = sin(_time * 1.4) * 0.03
	for i in range(_lantern_lights.size()):
		var l := _lantern_lights[i]
		if is_instance_valid(l):
			l.light_energy = 2.8 + sin(_time * 4.2 + float(i) * 1.7) * 0.25
