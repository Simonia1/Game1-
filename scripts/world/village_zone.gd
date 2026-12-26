extends Node3D
class_name AldervaleVillageZone

## Expanded Non-Linear HD-2D Aldervale Town (96m x 82m Surface + 4 River Crossings + 4 Underground Hatches)
## Supports:
##  - Manual Day / Night System (Rest at Martha's Oak Barrel Tavern; NEVER auto-switches)
##  - Dynamic NPC Schedules & Dialogue per Day/Night + World Stage + World Flags
##  - Implicit Environmental Hints (Town Notice Board, Charred Mill Ledger, Wall Charcoal Sketches)
##  - Multi-Solution Checkpoints (Stone Bridge Guard, Martha's Silver Cup) & Optional 4-POV Recruitment
##  - Fast-Travel Stone Waypost ([M] Map)

var _waterwheel: Node3D
var _barge: Node3D
var _lantern_lights: Array[OmniLight3D] = []
var _time: float = 0.0
var _is_night: bool = false


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "") -> void:
	_is_night = GameManager.is_night
	HD2DSceneHelper.create_hd2d_environment(self, false, _is_night)

	# =========================================================================
	# 1. MASSIVE TWO-BANK TERRAIN, RIVER CHANNEL & ELEVATED STONE TERRACES
	# =========================================================================
	HD2DSceneHelper.add_ground_slab(self, "SouthGrass", Vector3(96.0, 0.8, 34.4), Vector3(0.0, -0.4, 21.8), "res://assets/textures/grass_twilight.png", 0.17, true)
	HD2DSceneHelper.add_ground_slab(self, "NorthGrass", Vector3(96.0, 0.8, 41.4), Vector3(0.0, -0.4, -22.3), "res://assets/textures/grass_twilight.png", 0.17, true)

	HD2DSceneHelper.add_ground_slab(self, "TownPlaza", Vector3(19.0, 0.14, 13.0), Vector3(0.0, 0.01, 11.2), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "SouthGateRoad", Vector3(6.8, 0.12, 18.0), Vector3(0.0, 0.005, 26.5), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "EastMillRoad", Vector3(24.0, 0.12, 5.2), Vector3(21.0, 0.005, 11.2), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "EastBankTrail", Vector3(4.8, 0.12, 18.0), Vector3(36.0, 0.005, 13.5), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "WestDockRoad", Vector3(14.0, 0.12, 4.4), Vector3(-39.0, 0.005, 8.8), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "WestDockLink", Vector3(4.6, 0.12, 22.0), Vector3(-41.0, 0.005, 19.0), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthMainRoad", Vector3(6.8, 0.14, 33.0), Vector3(0.0, 0.01, -20.0), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthGravePath", Vector3(24.0, 0.12, 4.6), Vector3(-16.0, 0.005, -14.5), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthCoveTrail", Vector3(12.0, 0.12, 11.0), Vector3(-37.0, 0.005, -9.0), "res://assets/textures/cobblestone.png", 0.21, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthEastTrail", Vector3(5.0, 0.12, 22.0), Vector3(36.0, 0.005, -12.5), "res://assets/textures/cobblestone.png", 0.21, false)

	# Elevated West Terrace (Martha's Tavern & Marco's Parish Hall)
	HD2DSceneHelper.add_ground_slab(self, "WestTerrace", Vector3(22.0, 1.4, 16.0), Vector3(-25.0, 0.7, 16.5), "res://assets/textures/cobblestone.png", 0.20, true)
	HD2DSceneHelper.add_ground_slab(self, "WestTerraceRetain", Vector3(22.4, 1.44, 0.6), Vector3(-25.0, 0.72, 24.6), "res://assets/textures/stone_brick.png", 0.45, false)
	_add_terrace_stairs(Vector3(-12.2, 0.0, 12.2), -90.0, Vector3(-12.15, 0.56, 12.2), Vector3(4.2, 0.30, 3.8), Vector3(0.0, 0.0, deg_to_rad(-20.5)))
	_add_terrace_stairs(Vector3(-23.0, 0.0, 26.2), 180.0, Vector3(-23.0, 0.56, 26.25), Vector3(3.8, 0.30, 4.2), Vector3(deg_to_rad(20.5), 0.0, 0.0))

	# Elevated North-East Priory Belltower Terrace
	HD2DSceneHelper.add_ground_slab(self, "PrioryTerrace", Vector3(19.0, 1.4, 18.0), Vector3(23.5, 0.7, -22.0), "res://assets/textures/sanctum_floor.png", 0.18, true)
	_add_terrace_stairs(Vector3(12.2, 0.0, -19.0), 90.0, Vector3(12.15, 0.56, -19.0), Vector3(4.2, 0.30, 3.8), Vector3(0.0, 0.0, deg_to_rad(20.5)))
	_add_terrace_stairs(Vector3(34.8, 0.0, -19.0), -90.0, Vector3(34.85, 0.56, -19.0), Vector3(4.2, 0.30, 3.8), Vector3(0.0, 0.0, deg_to_rad(-20.5)))

	# Wooden Docks
	HD2DSceneHelper.add_ground_slab(self, "EastMillDeck", Vector3(9.5, 0.16, 5.2), Vector3(19.0, 0.02, 7.2), "res://assets/textures/wood_planks.png", 0.50, false)
	HD2DSceneHelper.add_ground_slab(self, "WestSmugglerPier", Vector3(6.4, 0.20, 4.4), Vector3(-41.0, 0.02, 6.2), "res://assets/textures/wood_planks.png", 0.50, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthCovePier", Vector3(6.4, 0.20, 4.4), Vector3(-41.0, 0.02, -3.2), "res://assets/textures/wood_planks.png", 0.50, false)

	# River Embankments & Greywater River
	HD2DSceneHelper.add_ground_slab(self, "BankSouth", Vector3(96.0, 1.3, 0.9), Vector3(0.0, -0.45, 4.6), "res://assets/textures/stone_brick.png", 0.45, false)
	HD2DSceneHelper.add_ground_slab(self, "BankNorth", Vector3(96.0, 1.3, 0.9), Vector3(0.0, -0.45, -1.6), "res://assets/textures/stone_brick.png", 0.45, false)
	HD2DSceneHelper.add_ground_slab(self, "RiverBed", Vector3(96.0, 0.6, 7.2), Vector3(0.0, -1.25, 1.5), "res://assets/textures/cobblestone.png", 0.35, true)

	var river := MeshInstance3D.new()
	var rmesh := PlaneMesh.new()
	rmesh.size = Vector2(100.0, 6.2)
	var rmat := ShaderMaterial.new()
	rmat.shader = load("res://shaders/hd2d_water.gdshader")
	rmesh.material = rmat
	river.mesh = rmesh
	river.position = Vector3(0.0, -0.52, 1.5)
	add_child(river)

	# =========================================================================
	# 2. FOUR RIVER CROSSINGS & COLLISION BOUNDARIES
	# =========================================================================
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_bridge.glb", Vector3(0.0, -0.20, 1.5), 90.0, Vector3(1.05, 1.0, 1.1))
	_add_bridge_ramp(Vector3(0.0, 0.09, 4.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(6.2))
	_add_bridge_ramp(Vector3(0.0, 0.09, -1.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(-6.2))
	_add_invisible_wall(Vector3(-1.82, 1.2, 1.5), Vector3(0.42, 3.0, 10.2))
	_add_invisible_wall(Vector3(1.82, 1.2, 1.5), Vector3(0.42, 3.0, 10.2))

	HD2DSceneHelper.add_ground_slab(self, "EastPlankBridge", Vector3(3.6, 0.24, 8.6), Vector3(36.0, -0.06, 1.5), "res://assets/textures/wood_planks.png", 0.55, true)
	HD2DSceneHelper.add_ground_slab(self, "EastBridgeRailL", Vector3(0.22, 0.72, 7.6), Vector3(34.25, 0.36, 1.5), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "EastBridgeRailR", Vector3(0.22, 0.72, 7.6), Vector3(37.75, 0.36, 1.5), "res://assets/textures/wood_planks.png", 0.5, true)

	_add_invisible_wall(Vector3(-25.0, 1.2, 1.5), Vector3(46.3, 4.0, 7.4))
	_add_invisible_wall(Vector3(18.0, 1.2, 1.5), Vector3(32.3, 4.0, 7.4))
	_add_invisible_wall(Vector3(43.0, 1.2, 1.5), Vector3(10.3, 4.0, 7.4))

	_add_invisible_wall(Vector3(0.0, 2.5, 38.5), Vector3(98.0, 5.0, 1.2))
	_add_invisible_wall(Vector3(0.0, 2.5, -42.5), Vector3(98.0, 5.0, 1.2))
	_add_invisible_wall(Vector3(-47.5, 2.5, -2.0), Vector3(1.2, 5.0, 82.0))
	_add_invisible_wall(Vector3(47.5, 2.5, -2.0), Vector3(1.2, 5.0, 82.0))

	_barge = HD2DSceneHelper.spawn_glb(self, "res://assets/models/river_barge.glb", Vector3(-41.0, -0.45, 1.5), 0.0, Vector3.ONE)
	_spawn_ferry(Vector3(-41.0, 0.15, 5.5), Vector3(-41.0, 0.35, -3.5), "乘罗德的平底船渡去北岸")
	_spawn_ferry(Vector3(-41.0, 0.15, -2.8), Vector3(-41.0, 0.35, 6.2), "乘平底船返回南岸暗码头")

	# 4 Surface-to-Underground Entrances
	_spawn_hatch(Vector3(-20.0, 1.4, 15.8), "sewer", "tavern_cellar", "掀开酒馆暗窖活板门", "res://assets/models/cellar_hatch.glb", 0.0)
	_spawn_hatch(Vector3(21.5, 0.05, 6.0), "sewer", "mill_sluice", "钻入磨坊水车暗闸", "res://assets/models/cellar_hatch.glb", 180.0)
	_spawn_hatch(Vector3(-23.0, 0.05, -14.5), "sewer", "graveyard_well", "沿墓园枯井铁梯下去", "res://assets/models/stone_well.glb", 0.0)
	_spawn_hatch(Vector3(18.0, 1.4, -26.0), "sewer", "priory_cellar", "推开修道院酒窖暗门", "res://assets/models/cellar_hatch.glb", 90.0)

	# =========================================================================
	# 3. 3D ARCHITECTURE & DYNAMIC DAY/NIGHT LANTERNS
	# =========================================================================
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(0.0, 0.06, 11.2), 0.0, Vector3.ONE, Vector3(3.6, 2.2, 3.6))
	if _is_night:
		HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.2, 11.2), Color(0.45, 0.88, 1.0), 2.8, 9.5)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-6.4, 0.06, 12.2), 20.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(6.4, 0.06, 12.2), -18.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-7.6, 0.0, 6.8), 10.0, Vector3(0.88, 0.88, 0.88), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(8.2, 0.0, 6.8), -12.0, Vector3(0.88, 0.88, 0.88), Vector3(4.8, 4.5, 3.8))

	# West Elevated Terrace: Oak Barrel Tavern & Parish Hall
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(-25.5, 1.4, 12.2), 6.0, Vector3(1.05, 1.05, 1.05), Vector3(6.8, 5.5, 5.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-31.8, 1.4, 20.2), 28.0, Vector3(0.96, 0.96, 0.96), Vector3(5.2, 4.8, 4.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-19.0, 1.4, 12.0), -15.0, Vector3.ONE)
	_add_flicker_light(Vector3(-25.0, 4.2, 16.2), Color(1.0, 0.72, 0.34), 3.8, 13.0)

	# South-West Pilgrim Camp
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-29.0, 0.0, 31.0), 25.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-20.0, 0.0, 32.5), -35.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-35.0, 0.0, 27.5), 60.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	_add_flicker_light(Vector3(-25.0, 1.6, 30.2), Color(1.0, 0.62, 0.26), 3.2, 11.0)

	# East Waterwheel Mill
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(18.5, 0.0, 12.8), -12.0, Vector3(1.0, 1.0, 1.0), Vector3(6.4, 5.4, 4.8))
	_waterwheel = HD2DSceneHelper.spawn_glb(self, "res://assets/models/waterwheel.glb", Vector3(15.2, 0.95, 4.8), 90.0, Vector3(1.15, 1.15, 1.15))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(24.2, 0.05, 9.8), 20.0, Vector3.ONE)
	_add_flicker_light(Vector3(18.5, 2.8, 9.2), Color(1.0, 0.74, 0.36), 3.4, 12.0)

	# East Riverbend Midwife Cottage
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(29.0, 0.0, 24.0), -28.0, Vector3(0.92, 0.92, 0.92), Vector3(5.0, 4.5, 4.0))
	_add_flicker_light(Vector3(28.5, 2.2, 20.6), Color(0.86, 0.94, 0.56), 2.5, 9.5)

	# North-West Graveyard
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-34.5, 0.0, -16.5), 30.0, Vector3(0.75, 0.78, 0.75), Vector3(4.0, 3.8, 3.4))
	for gp in [
		Vector3(-19.0, 0.0, -9.5), Vector3(-26.5, 0.0, -10.5),
		Vector3(-28.0, 0.0, -18.5), Vector3(-18.5, 0.0, -20.0),
		Vector3(-23.5, 0.0, -22.5),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/grave_cluster.glb", gp, randf_range(-18.0, 18.0), Vector3.ONE)

	# North-East Priory Belltower Terrace
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/chapel_belltower.glb", Vector3(24.0, 1.4, -22.5), 0.0, Vector3.ONE, Vector3(4.8, 9.0, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(29.2, 1.4, -17.5), -25.0, Vector3(0.90, 0.90, 0.90), Vector3(4.8, 4.5, 3.8))
	_add_flicker_light(Vector3(24.0, 5.2, -19.2), Color(1.0, 0.78, 0.40), 3.6, 13.0)

	# Street Lanterns (glow warmly at night, off during daylight!)
	var lantern_spots := [
		Vector3(-4.2, 0.06, 6.2), Vector3(4.2, 0.06, 6.2),
		Vector3(-4.8, 0.06, 16.5), Vector3(4.8, 0.06, 16.5),
		Vector3(-14.5, 1.45, 14.5), Vector3(-38.0, 0.06, 7.6),
		Vector3(14.5, 0.06, 11.5), Vector3(33.5, 0.06, 6.2),
		Vector3(-3.8, 0.06, -3.5), Vector3(3.8, 0.06, -3.5),
		Vector3(-19.5, 0.06, -13.5), Vector3(15.5, 1.45, -18.5),
		Vector3(-4.2, 0.06, -24.0), Vector3(4.2, 0.06, -24.0),
	]
	for lp in lantern_spots:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/street_lantern.glb", lp, 0.0 if lp.x < 0.0 else 180.0, Vector3.ONE)
		_add_flicker_light(lp + Vector3(0.0, 2.8, 0.0), Color(1.0, 0.75, 0.36), 2.8, 10.5)

	# Trees
	var trees := [
		["res://assets/models/tree_autumn.glb", Vector3(-11.5, 0.0, 21.0), 15.0, 1.2],
		["res://assets/models/tree_blossom.glb", Vector3(11.5, 0.0, 21.0), -25.0, 1.15],
		["res://assets/models/tree_emerald.glb", Vector3(-45.0, 0.0, 14.0), 40.0, 1.25],
		["res://assets/models/tree_autumn.glb", Vector3(-45.0, 0.0, 25.0), -10.0, 1.2],
		["res://assets/models/tree_emerald.glb", Vector3(41.0, 0.0, 14.0), 22.0, 1.28],
		["res://assets/models/tree_autumn.glb", Vector3(40.5, 0.0, 25.0), -30.0, 1.25],
		["res://assets/models/tree_emerald.glb", Vector3(-8.0, 0.0, -6.5), 25.0, 1.22],
		["res://assets/models/tree_autumn.glb", Vector3(8.0, 0.0, -6.5), -35.0, 1.22],
		["res://assets/models/tree_emerald.glb", Vector3(-10.5, 0.0, -18.5), 18.0, 1.3],
		["res://assets/models/tree_blossom.glb", Vector3(8.5, 0.0, -28.0), -42.0, 1.25],
		["res://assets/models/tree_autumn.glb", Vector3(-13.5, 0.0, -31.0), 10.0, 1.35],
		["res://assets/models/tree_emerald.glb", Vector3(-36.0, 0.0, -8.5), 55.0, 1.3],
		["res://assets/models/tree_emerald.glb", Vector3(40.0, 0.0, -10.0), -20.0, 1.32],
		["res://assets/models/tree_autumn.glb", Vector3(40.5, 0.0, -28.0), 45.0, 1.35],
		["res://assets/models/tree_emerald.glb", Vector3(-7.5, 0.0, -36.0), 0.0, 1.2],
		["res://assets/models/tree_autumn.glb", Vector3(7.5, 0.0, -36.0), 35.0, 1.2],
	]
	for t in trees:
		HD2DSceneHelper.spawn_glb(self, t[0], t[1], t[2], Vector3.ONE * float(t[3]), Vector3(0.9, 3.0, 0.9))

	_scatter_grass_tufts()

	# =========================================================================
	# 4. FAST-TRAVEL WAYPOST, IMPLICIT NOTICE BOARD & TAVERN REST POINT
	# =========================================================================
	_spawn_custom(Vector3(-3.2, 0.08, 7.6), "桤木谷石碑路标", "查看石碑路标", _on_waypost, Color(0.45, 0.88, 1.0))
	_spawn_custom(Vector3(3.4, 0.08, 9.2), "镇公所木牌布告", "阅读木牌布告", _on_notice_board, Color(0.96, 0.84, 0.48))
	_spawn_custom(Vector3(-26.8, 1.48, 15.8), "橡木桶酒馆客房", "在酒馆歇息", _on_tavern_rest, Color(1.0, 0.78, 0.42))
	_spawn_custom(Vector3(-45.2, 0.08, 8.8), "西山矿道界碑", "查看西山矿道", _on_west_border, Color(0.86, 0.80, 0.64))
	_spawn_custom(Vector3(44.5, 0.08, 11.2), "东境官道界碑", "查看东境官道", _on_east_border, Color(0.86, 0.80, 0.64))

	# =========================================================================
	# 5. DYNAMIC NPCs (DAY/NIGHT SCHEDULES, QUESTS, RECRUITMENT & CHECKPOINTS)
	# =========================================================================
	_spawn_dynamic_npcs()

	# Surface Crime-Scene & Environmental Clues
	_spawn_clue(Vector3(-1.2, 0.45, 2.2), "bridge_moss", "石桥栏杆的擦痕", [
		"石桥北端栏杆内侧留着一道拖拽痕迹，砖缝里沾着北岸才有的湿绿苔，还有几点细白石粉。"
	])
	_spawn_clue(Vector3(24.5, 1.5, -16.8), "belltower_sightline", "钟楼台阶与值班残页", [
		"半张被风吹落的修道士值班笔记写着：『地窖后墙这月又裂宽了半指，院长不让请外头泥瓦匠，只找了老奥林半夜拿木楔顶着。』"
	])

	# 3 Stone Gas Braziers
	_spawn_brazier(Vector3(-8.4, 0.08, 14.5), "village_west")
	_spawn_brazier(Vector3(15.0, 0.08, 7.6), "village_dock")
	_spawn_brazier(Vector3(5.2, 0.08, -22.5), "grove_north")

	# Grand North Moon-Gate Portal into Boss Arena (北林古坛)
	var portal := WorldInteractable.new()
	portal.position = Vector3(0.0, 0.05, -36.5)
	portal.add_to_group("interactables")
	add_child(portal)
	portal.setup_portal("sanctum", "北林古坛")

	# =========================================================================
	# 6. NORTHWOOD PATROLLING ENEMIES & ATMOSPHERE
	# =========================================================================
	var enemy_spawns := [
		[CorruptedEnemy.EnemyType.STALKER, Vector3(-5.8, 0.3, -15.5)],
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(4.5, 0.3, -18.5)],
		[CorruptedEnemy.EnemyType.STALKER, Vector3(35.8, 0.3, -8.5)],
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(-2.5, 0.3, -29.0)],
	]
	for es in enemy_spawns:
		var e := CorruptedEnemy.new()
		e.setup(es[0], es[1])
		add_child(e)

	if _is_night:
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.2, 6.0), Vector3(36.0, 2.5, 22.0), Color(1.0, 0.88, 0.45), 85)
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, -20.0), Vector3(32.0, 2.5, 16.0), Color(0.45, 0.94, 1.0), 65)
	else:
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, 4.0), Vector3(32.0, 2.2, 20.0), Color(0.95, 0.92, 0.78), 24)

	# =========================================================================
	# 7. SPAWN PLAYER AT EXACT MATCHING HATCH / WAYPOINT / TAVERN / POV START
	# =========================================================================
	var spawn_pos := Vector3(0.0, 0.3, 15.2)
	match spawn_id:
		"tavern_front":
			spawn_pos = Vector3(-24.2, 1.7, 17.5)
		"tavern_cellar":
			spawn_pos = Vector3(-19.5, 1.7, 17.6)
		"mill_sluice":
			spawn_pos = Vector3(21.5, 0.35, 8.2)
		"graveyard_well":
			spawn_pos = Vector3(-21.2, 0.35, -14.5)
		"priory_cellar":
			spawn_pos = Vector3(19.5, 1.7, -23.8)
		"from_sanctum":
			spawn_pos = Vector3(0.0, 0.35, -33.0)
		"west_dock":
			spawn_pos = Vector3(-39.0, 0.35, 8.6)
		"bridge_south":
			spawn_pos = Vector3(0.0, 0.35, 7.6)
		"graveyard":
			spawn_pos = Vector3(-24.0, 0.35, -12.0)
		"priory":
			spawn_pos = Vector3(22.0, 1.7, -17.0)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_village")


func _spawn_dynamic_npcs() -> void:
	var pid := GameManager.selected_protagonist_id

	if pid != "orin":
		var orin_pos := Vector3(17.0, 0.08, 10.6) if _is_night else Vector3(-3.8, 0.08, 13.0)
		_spawn_npc(orin_pos, "老奥林", 0, [], "res://assets/sprites/npcs.png", _on_orin_talk)

	if pid != "ada":
		var ada_pos := Vector3(-9.2, 0.08, 15.0) if _is_night else Vector3(3.8, 0.08, 12.8)
		_spawn_npc(ada_pos, "文书艾达", 2, [], "res://assets/sprites/npcs.png", _on_ada_talk)

	if pid != "lyra":
		var lyra_pos := Vector3(-37.8, 0.08, 7.2) if not _is_night else Vector3(-6.2, 0.08, 14.5)
		_spawn_npc(lyra_pos, "学徒莱拉", 0, [], "res://assets/sprites/npcs_town.png", _on_lyra_talk)

	if GameManager.world_flags.get("bridge_knocked_out", false):
		_spawn_clue(Vector3(2.8, 0.08, 5.8), "vael_duty_log", "翻倒的桥头灯笼与值班表", [
			"石桥南端空无一人，地上滚着一盏砸瘪的铁皮灯笼。木桩上钉着张涂改过的值班表：『维尔重伤卧床，石桥改由驿馆私兵轮巡。』"
		], Color(0.95, 0.45, 0.36))
	elif pid != "vael":
		_spawn_npc(Vector3(2.8, 0.08, 5.8), "卫兵维尔", 1, [], "res://assets/sprites/npcs.png", _on_vael_talk)

	_spawn_npc(Vector3(-22.5, 1.48, 15.6), "老板娘玛莎", 0, [], "res://assets/sprites/npcs_town.png", _on_martha_talk)

	if _is_night:
		_spawn_clue(Vector3(17.5, 0.08, 8.8), "mill_charred_note", "磨坊门前的半张焚毁货单", [
			"水车磨坊门栓锁死了，门前火盆里还有半张没烧透的纸：『西暗码头……三更前搬上平底船……带足银币』。"
		], Color(1.0, 0.62, 0.28))
		_spawn_npc(Vector3(-37.2, 0.08, 6.0), "磨坊主格雷格", 2, [], "res://assets/sprites/npcs_church.png", _on_greg_talk)
	else:
		_spawn_npc(Vector3(17.5, 0.08, 8.8), "磨坊主格雷格", 2, [], "res://assets/sprites/npcs_church.png", _on_greg_talk)

	var toby_moved: bool = _is_night or GameManager.world_flags.get("toby_hiding", false)
	if toby_moved:
		_spawn_clue(Vector3(24.0, 1.48, -17.6), "toby_wall_mark", "钟楼石阶下的歪扭炭笔画", [
			"原本常蹲在台阶下的哑童不见了，石阶侧面新画着两笔急促的炭笔印：几根交叉的长矛，旁边一个箭头指向东南河湾的草屋与干草垛。"
		], Color(0.76, 0.92, 0.98))
		_spawn_npc(Vector3(33.2, 0.08, 25.5), "哑童托比", 2, [], "res://assets/sprites/npcs_fringe.png", _on_toby_hidden_talk)
	else:
		_spawn_npc(Vector3(24.0, 1.48, -17.6), "哑童托比", 2, [], "res://assets/sprites/npcs_fringe.png", _on_toby_day_talk)

	var keller_pos := Vector3(36.0, 0.08, -5.2) if _is_night else Vector3(9.5, 0.08, -26.5)
	_spawn_npc(keller_pos, "猎户凯勒", 1, [], "res://assets/sprites/npcs_fringe.png", _on_keller_talk)

	_spawn_npc(Vector3(21.5, 1.48, -20.2), "巴尔多院长", 0, [], "res://assets/sprites/npcs_church.png", _on_baldo_talk)
	_spawn_npc(Vector3(-28.0, 1.48, 22.0), "副执事马尔科", 1, [], "res://assets/sprites/npcs_church.png", _on_marco_talk)
	_spawn_npc(Vector3(-26.5, 0.08, -14.8), "掘墓人尤里", 1, [
		"修道院对外说司铎是醉酒撞死的，我收尸时摸了一眼，后脑勺那道口子几乎没出血，多半是死后补的。",
		"真正要命的伤口在耳根后头，细三棱针眼那么大，直扎进去了。旁边这口干井里有铁梯通向地下暗渠。"
	], "res://assets/sprites/npcs_town.png")
	_spawn_npc(Vector3(31.2, 0.08, 20.5), "产婆阿格尼丝", 2, [], "res://assets/sprites/npcs_town.png", _on_agnes_talk)
	_spawn_npc(Vector3(-39.2, 0.08, 6.4), "船老大罗德", 0, [], "res://assets/sprites/npcs_fringe.png", _on_roderick_talk)
	_spawn_npc(Vector3(-24.8, 0.08, 29.8), "塞巴斯蒂安", 1, [
		"难民营里不少弟兄吃了磨坊低价黑麦饼后胃里火烧似的疼，手上还起了白硬皮。",
		"大伙儿饿极了哪管得了那么多，只盼着别真像外头传的那样，冬至一到官兵把全谷烧了。"
	], "res://assets/sprites/npcs_fringe.png")


func _on_west_border() -> void:
	GameManager.start_dialogue("西山矿道界碑", ["通往上游白石矿场的骡车道。近来关隘拉了铁链，闲车一律不准上山。"])


func _on_east_border() -> void:
	GameManager.start_dialogue("东境官道界碑", ["沿灰水河东下可抵灰水渡口与圣多马主教城。河道起雾，顺水货船暂歇。"])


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
	GameManager.start_quest("sewer_valves", "地下三处地气阀", "main", "老奥林",
		"桤木谷底下有三条十一年前修好的地气通道，关掉广场、磨坊和北林古坛底下的三处总阀，能切断北林青铜鹿像的蒸汽供能。",
		"大幅削弱北林古坛青铜鹿像，影响老奥林入队")
	if GameManager.is_member_in_party("orin"):
		GameManager.start_dialogue("老奥林", [
			"既然一块儿走，地底下的水闸和暗门交给我。酒馆后院、磨坊水车和北岸枯井都有竖梯能下去。"
		])
		return
	var intro := "大晚上的还跑水车边晃悠？这底下淤的白泥跟西山矿场泵阀里抠出来的一模一样。" if _is_night else "别拿那副打量骗子的眼神看我。地下三处气阀要是再不关，等冬至大审的兵一来，全镇都得陪葬。"
	var cb_join := func():
		GameManager.recruit_member("orin")
		GameManager.start_dialogue("老奥林", ["行，算我一个。先说好，真要是谁想放水淹镇子，老头子第一个掀桌子。"])
	var cb_skip := func():
		GameManager.start_dialogue("老奥林", ["随你，别把暗渠里的阀门拧反了就行。"])
	GameManager.start_dialogue_with_choices("老奥林", [intro], [
		{"label": "邀老奥林入队（同去查暗渠与气阀）", "callback": cb_join},
		{"label": "各自查各的，暂不同行", "callback": cb_skip}
	])


func _on_ada_talk() -> void:
	GameManager.start_quest("mathias_truth", "马提亚司铎的真正死因", "main", "文书艾达",
		"审计老司铎马提亚死在反锁的修道院酒窖里。须查清酒馆银杯里的药量、墓园掘墓人的验尸口供以及酒窖暗门痕迹。",
		"核心真相链，决定冬至摊牌能否翻案")
	if GameManager.is_member_in_party("ada"):
		GameManager.start_dialogue("文书艾达", [
			"按 [0] 可以随时翻看重要任务和支线记录。要是拿到新的证物或口供，我们一起核对。"
		])
		return
	var line := "夜里这镇子比白天诚实多了。听说磨坊主半夜总往西码头跑，你在查这案子？" if _is_night else "我奉圣多马审计署公文来查马提亚司铎失联一案。你要是手里有修道院或酒馆的实情，不妨摊开来说。"
	var cb_join := func():
		GameManager.recruit_member("ada")
		GameManager.start_dialogue("文书艾达", ["可以合作。但丑话说在前头，我不替任何人做伪证，也不沾黑钱。"])
	var cb_skip := func():
		GameManager.start_dialogue("文书艾达", ["无妨。你在广场或酒馆附近还能找到我。"])
	GameManager.start_dialogue_with_choices("文书艾达", [line], [
		{"label": "邀艾达入队（共享线索与公文）", "callback": cb_join},
		{"label": "先留个心眼，暂不结伴", "callback": cb_skip}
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
		{"label": "邀莱拉入队（互相照应查清修道院底细）", "callback": cb_join},
		{"label": "各走各的路", "callback": cb_skip}
	])


func _on_vael_talk() -> void:
	var pid := GameManager.selected_protagonist_id
	GameManager.start_quest("bridge_crossing", "石桥过河的抉择", "main", "卫兵维尔",
		"守桥兵维尔在石桥南端盘查过客。可以给钱贿赂、亮公文威吓、直接动手打晕，或走暗渠/渡船/东木桥绕行。",
		"影响维尔生死招募、格雷格动向与托比是否被搜捕")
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
		"案发夜马提亚在橡木桶酒馆喝过温红酒，玛莎把那只银边酒杯藏了起来。可花钱买、交易、挑拨，或深夜从地下暗窖潜入偷走。",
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
	m_opts.append({"label": "先聊到这儿", "callback": Callable()})
	GameManager.start_dialogue_with_choices("老板娘玛莎", m_lines, m_opts)


func _on_greg_talk() -> void:
	if _is_night:
		GameManager.start_quest("moldy_grain", "发霉的救济麦", "side", "深夜西码头撞见格雷格",
			"格雷格深更半夜躲在西暗码头找罗德雇船跑路，嘴里还提到了磨坊里掺了矿场石膏粉的陈麦。",
			"可查清毒麦去向、解锁清毒药方或逼供格雷格")
		GameManager.start_dialogue("磨坊主格雷格", [
			"你、你怎么大半夜摸到码头来了？！我只是来找罗德结一笔陈年运费，没打算跑路！",
			"司铎真不是我害死的！我就是怕他查出我往陈麦里掺了矿场收来的便宜石膏粉，才让玛莎加了点苦艾草想偷账本……天晓得他怎么死在修道院里了！"
		])
	else:
		GameManager.start_quest("moldy_grain", "发霉的救济麦", "side", "磨坊主格雷格",
			"难民营吃了磨坊低价黑麦饼后胃疼牙涩。格雷格矢口否认，得去问问产婆阿格尼丝，或趁深夜盯紧格雷格的行踪。",
			"解锁阿格尼丝强效清毒散药方与矿渣旁证")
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
		"获得终极微缩底纸铁证（同时揭露恩师马提亚五年前的隐秘）")
	if not GameManager.world_flags.get("toby_ring_got", false):
		GameManager.world_flags["toby_ring_got"] = true
		GameManager.record_clue("mathias_ring", "染血的黄铜审计印戒（含微缩批文）")
		GameManager.update_quest("toby_sketches", "在河东阿格尼丝草屋后找到了躲藏的托比，他悄悄塞来一枚染血的黄铜审计印戒——拧开底盖竟藏着五年前范伦丁与马提亚双签的矿场批文！", "completed")
		GameManager.start_dialogue("哑童托比（河东藏身处）", [
			"男孩缩在草屋后的干草垛里发抖，认出你不是驿馆私兵后，飞快摊开手掌塞来一枚染着暗红血渍的黄铜审计印戒。",
			"你拧开戒面暗格，里面卷着半寸微缩羊皮纸：五年前批准白石矿场超采的批文上，范伦丁的名字旁边，赫然副署着『马提亚』。"
		])
	else:
		GameManager.start_dialogue("哑童托比（河东藏身处）", ["男孩把炭条抱在怀里，朝阿格尼丝的草屋点了点头，示意自己在这里很安全。"])


func _on_toby_day_talk() -> void:
	GameManager.start_quest("toby_sketches", "墙角的炭笔画", "side", "哑童托比",
		"修道院钟楼下的哑童用炭条画了案发夜有人拖着司铎走运酒暗门的草图。听说夜深或起风声时，他会躲去河东老产婆草屋那边。",
		"安抚并保护托比，追查他藏起来的另一件东西")
	GameManager.start_dialogue("哑童托比", [
		"男孩不会说话，蹲在地上用炭条飞快画了一张草图递过来。",
		"画里是石桥北坡：一个穿黑长袍的人把晕倒的司铎和守桥兵一块儿抬进修道院运酒暗门。男孩画完又死死捂住了自己衣兜，不敢拿给你看。"
	])


func _on_keller_talk() -> void:
	var pid := GameManager.selected_protagonist_id
	if _is_night:
		GameManager.start_quest("six_graves", "六块无名木牌", "side", "猎户凯勒",
			"北岸墓园角落有六块没刻字的无名木牌，埋着三年前从上游押下来的护矿兵。凯勒对那六个人的步态熟得反常，左手腕还缠着厚麻布。",
			"查清六名阵亡护矿兵姓名送回渡口家属，并揭开凯勒的真正身份")
		var k_lines: Array[String] = [
			"（他压低帽檐，粗布围住下半张脸，左手腕紧紧缠着几圈厚麻布，嗓音像砂纸一样哑）夜里别举着明火往北林深处凑，那些穿旧甲的家伙只追热气。"
		]
		if not GameManager.world_flags.get("keller_salve_given", false):
			GameManager.world_flags["keller_salve_given"] = true
			GameManager.add_item("herb_salve", 1)
			if pid == "lyra" or GameManager.is_member_in_party("lyra"):
				k_lines.append("（他的视线在莱拉腰间那盏旧铜油灯上停了好一会儿，什么也没问，塞过来一包止血草药膏）拿着，林子里湿气重，别咳出病来。")
			else:
				k_lines.append("拿着这包草药，东木板桥往北走能绕开石桥守兵，墓园角落那六块无名木牌……没事别去踩着。")
		GameManager.start_dialogue("猎户凯勒", k_lines)
	else:
		GameManager.start_dialogue("猎户凯勒", [
			"（他裹着粗布巾靠在树影里，声音极哑）白天别往林子深处晃，东边旧木板桥能绕过石桥。真要打听林子里的事，天黑再来桥头找我。"
		])


func _on_baldo_talk() -> void:
	if _is_night:
		GameManager.start_dialogue("巴尔多院长（深夜）", [
			"你听见没？地窖砖墙后头又在刮砖头了……老奥林拿木楔顶根本撑不了几天。",
			"我发誓我没往主教城寄过什么举报信！到底是谁把矿粉塞进我邮袋里的……"
		])
	else:
		GameManager.start_dialogue("巴尔多院长", [
			"马提亚司铎生前查账查得太细，偏偏死在我院里的酒窖，我真是百口莫辩。",
			"地窖里又湿又冷，闲人还是少往下钻的好。"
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
		lines.append("夜里我屋后干草垛偶尔有怕生的小家伙躲进来过夜，你轻点声，别吓着他。屋后往北就是东木板桥。")
	else:
		lines.append("从我屋后往北走有座旧木板桥，能直接绕到修道院后坡。要是去磨坊查到那批发霉救济麦，带一份来给我瞧瞧。")
	GameManager.start_dialogue("产婆阿格尼丝", lines)


func _on_roderick_talk() -> void:
	if _is_night:
		GameManager.start_dialogue("船老大罗德（深夜）", [
			"夜里河雾正好遮眼。站在码头边按 [E]，三篙就能撑你去北岸乱石滩。",
			"格雷格那家伙今晚出高价想买夜船逃去灰水渡口，你俩要算账自己算，别把血溅我船板上。"
		])
	else:
		GameManager.start_dialogue("船老大罗德", [
			"要过河？站在码头边上按 [E] 就行。跑船的只认银币，不认人。",
			"想看镇上谁半夜鬼鬼祟祟想跑路，去酒馆睡到天黑再来码头蹲着准没错。"
		])


func _add_terrace_stairs(glb_pos: Vector3, glb_rot_y: float, ramp_pos: Vector3, ramp_sz: Vector3, ramp_rot: Vector3) -> void:
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_stairs.glb", glb_pos, glb_rot_y, Vector3.ONE)
	var body := StaticBody3D.new()
	body.position = ramp_pos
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
		Rect2(-14.0, 18.0, 28.0, 12.0),
		Rect2(-42.0, 26.0, 26.0, 10.0),
		Rect2(24.0, 15.0, 18.0, 16.0),
		Rect2(-40.0, -28.0, 26.0, 22.0),
		Rect2(-12.0, -34.0, 24.0, 26.0),
	]
	for rect in zones:
		for _i in range(20):
			var gx := rng.randf_range(rect.position.x, rect.end.x)
			var gz := rng.randf_range(rect.position.y, rect.end.y)
			if abs(gx) < 3.6:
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
