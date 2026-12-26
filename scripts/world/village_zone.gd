extends Node3D
class_name AldervaleVillageZone

## Expanded Non-Linear HD-2D Aldervale Town (96m x 82m Surface + 4 River Crossings + 4 Underground Hatches)
## Districts:
##  - Central Plaza & Fountain (Y=0)        - West Elevated Tavern & Parish Terrace (Y=+1.4m)
##  - South-West Pilgrim Refugee Camp       - West Smuggler Dock & Barge Ferry (Route 2)
##  - East Waterwheel Mill & Sluice Drain   - East Midwife Riverbend & Plank Footbridge (Route 4)
##  - North-West Graveyard & Dry Well       - Central Northwood Trail & Moon-Gate to Sanctum
##  - North-East Priory Belltower Terrace (Y=+1.4m) & Murder Cellar Hatch

var _waterwheel: Node3D
var _barge: Node3D
var _lantern_lights: Array[OmniLight3D] = []
var _time: float = 0.0


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "") -> void:
	HD2DSceneHelper.create_hd2d_environment(self, false)

	# =========================================================================
	# 1. MASSIVE TWO-BANK TERRAIN, RIVER CHANNEL & ELEVATED STONE TERRACES
	# =========================================================================
	# South Bank (Z = +4.6 .. +39.0, X = -48 .. +48, top surface at Y = 0.0)
	HD2DSceneHelper.add_ground_slab(self, "SouthGrass", Vector3(96.0, 0.8, 34.4), Vector3(0.0, -0.4, 21.8), "res://assets/textures/grass_twilight.png", 0.17, true)
	# North Bank (Z = -43.0 .. -1.6, X = -48 .. +48, top surface at Y = 0.0)
	HD2DSceneHelper.add_ground_slab(self, "NorthGrass", Vector3(96.0, 0.8, 41.4), Vector3(0.0, -0.4, -22.3), "res://assets/textures/grass_twilight.png", 0.17, true)

	# Main Cobblestone Roads, Plaza, South Gate Road & Cross-District Paths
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

	# --- ELEVATED WEST TERRACE: Martha's Tavern & Marco's Parish Hall (Y = +1.4m) ---
	HD2DSceneHelper.add_ground_slab(self, "WestTerrace", Vector3(22.0, 1.4, 16.0), Vector3(-25.0, 0.7, 16.5), "res://assets/textures/cobblestone.png", 0.20, true)
	HD2DSceneHelper.add_ground_slab(self, "WestTerraceRetain", Vector3(22.4, 1.44, 0.6), Vector3(-25.0, 0.72, 24.6), "res://assets/textures/stone_brick.png", 0.45, false)
	# Two walkable 3D Blender Stone Stairways up to West Terrace!
	_add_terrace_stairs(Vector3(-12.2, 0.0, 12.2), -90.0, Vector3(-12.15, 0.56, 12.2), Vector3(4.2, 0.30, 3.8), Vector3(0.0, 0.0, deg_to_rad(-20.5)))
	_add_terrace_stairs(Vector3(-23.0, 0.0, 26.2), 180.0, Vector3(-23.0, 0.56, 26.25), Vector3(3.8, 0.30, 4.2), Vector3(deg_to_rad(20.5), 0.0, 0.0))

	# --- ELEVATED NORTH-EAST PRIORY BELLTOWER TERRACE (Y = +1.4m) ---
	HD2DSceneHelper.add_ground_slab(self, "PrioryTerrace", Vector3(19.0, 1.4, 18.0), Vector3(23.5, 0.7, -22.0), "res://assets/textures/sanctum_floor.png", 0.18, true)
	# Two walkable 3D Blender Stone Stairways (from Central Crossroads AND East Back Footpath!)
	_add_terrace_stairs(Vector3(12.2, 0.0, -19.0), 90.0, Vector3(12.15, 0.56, -19.0), Vector3(4.2, 0.30, 3.8), Vector3(0.0, 0.0, deg_to_rad(20.5)))
	_add_terrace_stairs(Vector3(34.8, 0.0, -19.0), -90.0, Vector3(34.85, 0.56, -19.0), Vector3(4.2, 0.30, 3.8), Vector3(0.0, 0.0, deg_to_rad(-20.5)))

	# Wooden Docks: East Waterwheel Mill Deck + West Smuggler's Pier (unobstructed!) + North Cove Pier
	HD2DSceneHelper.add_ground_slab(self, "EastMillDeck", Vector3(9.5, 0.16, 5.2), Vector3(19.0, 0.02, 7.2), "res://assets/textures/wood_planks.png", 0.50, false)
	HD2DSceneHelper.add_ground_slab(self, "WestSmugglerPier", Vector3(6.4, 0.20, 4.4), Vector3(-41.0, 0.02, 6.2), "res://assets/textures/wood_planks.png", 0.50, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthCovePier", Vector3(6.4, 0.20, 4.4), Vector3(-41.0, 0.02, -3.2), "res://assets/textures/wood_planks.png", 0.50, false)

	# Stone River Embankments & Animated Twilight River (X = -48 .. +48, Z = -1.6 .. +4.6)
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
	# 2. FOUR NON-LINEAR RIVER CROSSINGS & CLEAN COLLISION WALLS
	# =========================================================================
	# ROUTE 1: Central Arched Stone Bridge (X = -1.8 .. +1.8)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_bridge.glb", Vector3(0.0, -0.20, 1.5), 90.0, Vector3(1.05, 1.0, 1.1))
	_add_bridge_ramp(Vector3(0.0, 0.09, 4.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(6.2))
	_add_bridge_ramp(Vector3(0.0, 0.09, -1.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(-6.2))
	_add_invisible_wall(Vector3(-1.82, 1.2, 1.5), Vector3(0.42, 3.0, 10.2))
	_add_invisible_wall(Vector3(1.82, 1.2, 1.5), Vector3(0.42, 3.0, 10.2))

	# ROUTE 4: East Overgrown Wooden Plank Footbridge (X = +34.2 .. +37.8)
	HD2DSceneHelper.add_ground_slab(self, "EastPlankBridge", Vector3(3.6, 0.24, 8.6), Vector3(36.0, -0.06, 1.5), "res://assets/textures/wood_planks.png", 0.55, true)
	HD2DSceneHelper.add_ground_slab(self, "EastBridgeRailL", Vector3(0.22, 0.72, 7.6), Vector3(34.25, 0.36, 1.5), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "EastBridgeRailR", Vector3(0.22, 0.72, 7.6), Vector3(37.75, 0.36, 1.5), "res://assets/textures/wood_planks.png", 0.5, true)

	# River barriers cleanly split around Route 1 (X=±1.8) and Route 4 (X=34.2..37.8)!
	_add_invisible_wall(Vector3(-25.0, 1.2, 1.5), Vector3(46.3, 4.0, 7.4))  # X: -48.15 .. -1.85
	_add_invisible_wall(Vector3(18.0, 1.2, 1.5), Vector3(32.3, 4.0, 7.4))   # X: +1.85 .. +34.15
	_add_invisible_wall(Vector3(43.0, 1.2, 1.5), Vector3(10.3, 4.0, 7.4))   # X: +37.85 .. +48.15

	# Outer World Perimeter Walls (96m x 82m)
	_add_invisible_wall(Vector3(0.0, 2.5, 38.5), Vector3(98.0, 5.0, 1.2))
	_add_invisible_wall(Vector3(0.0, 2.5, -42.5), Vector3(98.0, 5.0, 1.2))
	_add_invisible_wall(Vector3(-47.5, 2.5, -2.0), Vector3(1.2, 5.0, 82.0))
	_add_invisible_wall(Vector3(47.5, 2.5, -2.0), Vector3(1.2, 5.0, 82.0))

	# ROUTE 2: West Smuggler's River Barge Ferry (Roderick's boat crossing — crystal-clear sightline!)
	_barge = HD2DSceneHelper.spawn_glb(self, "res://assets/models/river_barge.glb", Vector3(-41.0, -0.45, 1.5), 0.0, Vector3.ONE)
	_spawn_ferry(Vector3(-41.0, 0.15, 5.5), Vector3(-41.0, 0.35, -3.5), "乘罗德的平底船夜渡北岸")
	_spawn_ferry(Vector3(-41.0, 0.15, -2.8), Vector3(-41.0, 0.35, 6.2), "乘平底船返回南岸暗码头")

	# ROUTE 3: Four Surface-to-Underground Sewer & Cellar Entrances!
	_spawn_hatch(Vector3(-20.0, 1.4, 15.8), "sewer", "tavern_cellar", "掀开酒馆暗窖活板门（进入地下暗渠）", "res://assets/models/cellar_hatch.glb", 0.0)
	_spawn_hatch(Vector3(21.5, 0.05, 6.0), "sewer", "mill_sluice", "钻入磨坊水车暗闸（进入地下暗渠）", "res://assets/models/cellar_hatch.glb", 180.0)
	_spawn_hatch(Vector3(-23.0, 0.05, -14.5), "sewer", "graveyard_well", "沿墓园枯井铁梯下行（进入地下暗渠）", "res://assets/models/stone_well.glb", 0.0)
	_spawn_hatch(Vector3(18.0, 1.4, -26.0), "sewer", "priory_cellar", "推开修道院酒窖暗门（案发现场）", "res://assets/models/cellar_hatch.glb", 90.0)

	# =========================================================================
	# 3. BLENDER 3D ARCHITECTURE ACROSS ALL 7 DISTRICTS
	# =========================================================================
	# Central Plaza Fountain & Market Stalls
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(0.0, 0.06, 11.2), 0.0, Vector3.ONE, Vector3(3.6, 2.2, 3.6))
	HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.2, 11.2), Color(0.45, 0.88, 1.0), 2.8, 9.5)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-6.4, 0.06, 12.2), 20.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(6.4, 0.06, 12.2), -18.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-7.6, 0.0, 6.8), 10.0, Vector3(0.88, 0.88, 0.88), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(8.2, 0.0, 6.8), -12.0, Vector3(0.88, 0.88, 0.88), Vector3(4.8, 4.5, 3.8))

	# West Elevated Terrace: Martha's Tavern & Marco's Parish Hall + Wine Barrels!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(-25.5, 1.4, 12.2), 6.0, Vector3(1.05, 1.05, 1.05), Vector3(6.8, 5.5, 5.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-31.8, 1.4, 20.2), 28.0, Vector3(0.96, 0.96, 0.96), Vector3(5.2, 4.8, 4.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-19.0, 1.4, 12.0), -15.0, Vector3.ONE)
	_add_flicker_light(Vector3(-25.0, 4.2, 16.2), Color(1.0, 0.72, 0.34), 3.8, 13.0)

	# South-West Pilgrim Refugee Camp (Flagellant Sebastian's tents!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-29.0, 0.0, 31.0), 25.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-20.0, 0.0, 32.5), -35.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-35.0, 0.0, 27.5), 60.0, Vector3.ONE, Vector3(3.0, 2.0, 2.4))
	_add_flicker_light(Vector3(-25.0, 1.6, 30.2), Color(1.0, 0.62, 0.26), 3.2, 11.0)

	# East Waterwheel Mill & Granary District (Miller Greg)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(18.5, 0.0, 12.8), -12.0, Vector3(1.0, 1.0, 1.0), Vector3(6.4, 5.4, 4.8))
	_waterwheel = HD2DSceneHelper.spawn_glb(self, "res://assets/models/waterwheel.glb", Vector3(15.2, 0.95, 4.8), 90.0, Vector3(1.15, 1.15, 1.15))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(24.2, 0.05, 9.8), 20.0, Vector3.ONE)
	_add_flicker_light(Vector3(18.5, 2.8, 9.2), Color(1.0, 0.74, 0.36), 3.4, 12.0)

	# East Riverbend Midwife Agnes's Cottage
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(29.0, 0.0, 24.0), -28.0, Vector3(0.92, 0.92, 0.92), Vector3(5.0, 4.5, 4.0))
	_add_flicker_light(Vector3(28.5, 2.2, 20.6), Color(0.86, 0.94, 0.56), 2.5, 9.5)

	# North-West Graveyard & Yuri's Gravedigger Shack
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-34.5, 0.0, -16.5), 30.0, Vector3(0.75, 0.78, 0.75), Vector3(4.0, 3.8, 3.4))
	var graves := [
		Vector3(-19.0, 0.0, -9.5), Vector3(-26.5, 0.0, -10.5),
		Vector3(-28.0, 0.0, -18.5), Vector3(-18.5, 0.0, -20.0),
		Vector3(-23.5, 0.0, -22.5),
	]
	for gp in graves:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/grave_cluster.glb", gp, randf_range(-18.0, 18.0), Vector3.ONE)

	# North-East Priory Belltower Terrace (Abbot Baldo & Mute Choirboy Toby!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/chapel_belltower.glb", Vector3(24.0, 1.4, -22.5), 0.0, Vector3.ONE, Vector3(4.8, 9.0, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(29.2, 1.4, -17.5), -25.0, Vector3(0.90, 0.90, 0.90), Vector3(4.8, 4.5, 3.8))
	_add_flicker_light(Vector3(24.0, 5.2, -19.2), Color(1.0, 0.78, 0.40), 3.6, 13.0)

	# Street Lanterns guiding Sightlines across the Huge Town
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

	# Octopath Curved-Leaf 3D Trees Framing Districts & Northwood Forest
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
	# 4. ALL 12 UNIQUE PIXEL-ART NPCs (WITH SHARP DARK-MYSTERY DIALOGUE!)
	# =========================================================================
	# Original 3 core characters (npcs.png)
	_spawn_npc(Vector3(-3.8, 0.08, 13.0), "老奥林", 0, [
		"少拿那盏灯往我胡子上凑。马提亚司铎死了不假，可他欠你的账别算到我头上来。",
		"镇上四座古灯台连着地下暗渠。你要真好奇地底下藏着什么，去酒馆后院或者磨坊水车底下掀开活板门自己看——别说是我告诉你的。"
	], "res://assets/sprites/npcs.png")
	_spawn_npc(Vector3(2.8, 0.08, 5.8), "卫兵维尔", 1, [
		"桥北现在不让闲人随便过。林子里那几副自己走的烂铁甲见人就砍，按 [J] 挥剑、看准红圈按 [Shift] 冲刺脱身。",
		"不想走我这儿？哼，西边暗码头找独眼罗德花钱坐船，或者东边顺着阿格尼丝草屋后面的破木桥绕过去——死在北岸可别赖我没拦你。"
	], "res://assets/sprites/npcs.png")
	_spawn_npc(Vector3(3.8, 0.08, 12.8), "文书瑟拉", 2, [
		"马提亚死在反锁的修道院酒窖里，四天后裁判官卡西乌斯就要进谷终审。有人想把这桩命案草草推给“神迹发怒”。",
		"如果你能潜入地下暗渠关掉老奥林的三处地气阀，北林古坛里那尊青铜骨龛的蓝火攻击就会大幅削弱。记住，多和镇上活人套话，别只顾着挥剑。"
	], "res://assets/sprites/npcs.png")

	# 3 Church & Mill power players (npcs_church.png)
	_spawn_npc(Vector3(21.5, 1.48, -20.2), "巴尔多院长", 0, [
		"马提亚司铎生前是个好会计，可惜总把账本看得比圣经重。",
		"姑娘，你从外头来，想必见过大教堂地窖里的霉味——有些地窖潮气太重，打开了，反而叫活人受凉。"
	], "res://assets/sprites/npcs_church.png")
	_spawn_npc(Vector3(-28.0, 1.48, 22.0), "副执事马尔科", 1, [
		"四天后卡西乌斯大人一到，这片腐烂的边疆教区就该彻底清账了。",
		"你盯着我的靴子做什么？北境的石板潮湿，沾点绿苔有什么稀奇？管好你自己的手，别乱翻不属于商人的东西。"
	], "res://assets/sprites/npcs_church.png")
	_spawn_npc(Vector3(17.5, 0.08, 8.8), "磨坊主格雷格", 2, [
		"看什么看！水车转得好好的，粮税我也按时交了！马提亚死在北林酒窖，关我南岸磨坊屁事！",
		"……少往水车底下的排水暗闸凑合，里头全是烂泥和臭气，掉下去没人捞你。"
	], "res://assets/sprites/npcs_church.png")

	# 3 Town witnesses & specialists (npcs_town.png)
	_spawn_npc(Vector3(-22.5, 1.48, 15.6), "老板娘玛莎", 0, [
		"案发当晚马提亚确实在我这儿喝了三杯黑麦酒。有人往杯里倒了东西？我眼神不好，没看见。",
		"不过后院地窖的木板缝挺宽的——你要是钻下去站在透气铁栅底下，兴许能听见店里醉鬼们漏出来的真话。"
	], "res://assets/sprites/npcs_town.png")
	_spawn_npc(Vector3(-26.5, 0.08, -14.8), "掘墓人尤里", 1, [
		"别听修道院那帮人胡扯什么香炉砸死。人死了以后血就不往外冒了，他后脑勺那道口子干净得像切冷猪肉。",
		"真正的伤口在耳根往后两指，细得像绣花针，直捅进脑髓里。对了，旁边那口枯井底下连着全镇的暗渠——三年前他们往里塞死人时，可没堵严实。"
	], "res://assets/sprites/npcs_town.png")
	_spawn_npc(Vector3(31.2, 0.08, 20.5), "产婆阿格尼丝", 2, [
		"他们说北林里跑的狼是遭了天谴。蠢货。磨坊仓库的麦子去年就发了白霉，磨出来的面粉发甜，人吃了做噩梦，狗吃了长白痂发疯。",
		"东边河湾有座旧木板桥，能直接绕到修道院后坡。小心林子里的白锈孢子——那不是神迹，是墓碑上的苔长到了活人骨头里。"
	], "res://assets/sprites/npcs_town.png")

	# 3 Fringe figures (npcs_fringe.png)
	_spawn_npc(Vector3(-39.2, 0.08, 6.4), "船老大罗德", 0, [
		"桥头维尔那个怂货不敢过河，我可敢——只要天黑了没人看见，平底船三篙就能把你送到北岸乱石滩。",
		"别问我昨晚帮谁往南边送过密信。跑河运的规矩：收银币，不认字。"
	], "res://assets/sprites/npcs_fringe.png")
	_spawn_npc(Vector3(-24.8, 0.08, 29.8), "塞巴斯蒂安", 1, [
		"看我额头上这道白痕！那是圣鹿赐下的圣印！你们城里人只懂算账，却看不见神迹正在北林里苏醒！",
		"谁敢对审讯团说圣鹿是假的，我们就用火把替主教会清理干净这群不信者！"
	], "res://assets/sprites/npcs_fringe.png")
	_spawn_npc(Vector3(24.0, 1.48, -17.6), "哑童托比", 2, [
		"（瘦小的唱诗班男孩紧紧攥着炭笔，飞快在破纸上画了几笔递给你——）",
		"（纸上画着钟楼下方的石桥：一个穿深色长袍、左袖沾泥的高大身影正拖着昏迷的人走向北林酒窖，背后隐约画着一枚尖细的银锥。）"
	], "res://assets/sprites/npcs_fringe.png")

	# Inspectable Surface Crime-Scene Clues!
	_spawn_clue(Vector3(-1.2, 0.45, 2.2), "bridge_moss", "石桥栏杆的暗红擦痕与绿苔", [
		"石桥中段石栏内侧有一道新鲜的拖拽擦痕，缝隙里卡着半枚被踩扁的银锥尖帽，旁边沾着一层湿滑的北岸绿青苔。"
	])
	_spawn_clue(Vector3(24.5, 1.5, -16.8), "belltower_sightline", "钟楼台阶的俯瞰视角", [
		"站在这里正好能把整座拱形石桥尽收眼底——案发当夜，托比就是躲在钟楼台阶上亲眼看见有人拖着马提亚过桥的。"
	])

	# 3 Stone Gas Braziers across the expanded town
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
	# 5. NORTHWOOD PATROLLING ENEMIES (Wolf Packs & Rusted-Armor Knights)
	# =========================================================================
	var enemy_spawns := [
		[CorruptedEnemy.EnemyType.STALKER, Vector3(-4.2, 0.3, -10.5)],
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(4.5, 0.3, -16.0)],
		[CorruptedEnemy.EnemyType.STALKER, Vector3(35.8, 0.3, -8.5)],  # Guards Route 4 East Plank Bridge!
		[CorruptedEnemy.EnemyType.SENTINEL, Vector3(-2.5, 0.3, -29.0)],
	]
	for es in enemy_spawns:
		var e := CorruptedEnemy.new()
		e.setup(es[0], es[1])
		add_child(e)

	# Atmospheric Fireflies across River & Northwood
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.2, 6.0), Vector3(36.0, 2.5, 22.0), Color(1.0, 0.88, 0.45), 85)
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, -20.0), Vector3(32.0, 2.5, 16.0), Color(0.45, 0.94, 1.0), 65)

	# =========================================================================
	# 6. SPAWN PLAYER AT EXACT MATCHING HATCH / GATE / DEFAULT PLAZA
	# =========================================================================
	var spawn_pos := Vector3(0.0, 0.3, 15.2)
	match spawn_id:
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
			spawn_pos = Vector3(-41.0, 0.35, 7.2)
		"graveyard":
			spawn_pos = Vector3(-24.0, 0.35, -12.0)
		"priory":
			spawn_pos = Vector3(22.0, 1.7, -17.0)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_village")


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
	var l := HD2DSceneHelper.add_warm_lantern_light(self, pos, col, energy, r)
	_lantern_lights.append(l)


func _spawn_npc(pos: Vector3, npc_name: String, frame_idx: int, lines: Array[String], sheet_path: String) -> void:
	var n := WorldInteractable.new()
	n.position = pos
	n.add_to_group("interactables")
	add_child(n)
	n.setup_npc(npc_name, frame_idx, lines, sheet_path)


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


func _spawn_clue(pos: Vector3, cid: String, title_text: String, lines: Array[String]) -> void:
	var c := WorldInteractable.new()
	c.position = pos
	c.add_to_group("interactables")
	add_child(c)
	c.setup_clue(cid, title_text, lines)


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
