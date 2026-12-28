extends Node3D
class_name WhiteStoneQuarryZone

## White Stone Quarry (白石矿场) — 224m x 188m Terraced Highland Limestone Mine
## Organic 360m x 320m limestone basin + snow-ridge cliffs & pine forests (ZERO prison walls!)
## 3 Vertical Tiers aligned 1:1 with assets/ui/map_white_stone_quarry.png:
##  - Tier -1 (-1.4m): Terraced Open-Pit Limestone Quarry, Ore Tracks, Loaded Carts & Sump Pool
##  - Tier  0 ( 0.0m): East Mule Gate -> Aldervale, Multi-Solution Chain Checkpoint, Orin's Shed,
##                     Foreman Hal's Outpost (M6), Miner Shacks & Locked Tool Kiln (S8), Pump House, Sealed Crystal Adit
##  - Tier +1 (+1.4m): Hidden Back-Mountain Settling Pond Plateau (排污改道铁证)

var _is_night: bool = false
var _time: float = 0.0
var _lantern_lights: Array[OmniLight3D] = []
var _gate_blocker: StaticBody3D
var _cam: HD2DCamera
var _hal_npc: WorldInteractable
var _hal_boss_active: bool = false


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "east_gate") -> void:
	_cam = cam
	_is_night = GameManager.is_night
	GameManager.unlock_waypoint("quarry", "白石矿场骡车坪路标")
	HD2DSceneHelper.create_hd2d_environment(self, false, _is_night)

	# =========================================================================
	# 1. CONTINUOUS 360m x 320m LIMESTONE DUST & HIGHLAND TERRAIN + 3 TIERS
	# =========================================================================
	var tmat := HD2DSceneHelper.make_terrain_shader_mat(
		"res://assets/textures/quarry_terrain_mask.png",
		"res://assets/textures/grass_natural.png",
		"res://assets/textures/limestone_dust.png",
		"res://assets/textures/cobble_organic.png",
		"res://assets/textures/grass_twilight.png"
	)
	HD2DSceneHelper.add_organic_terrain_slab(self, "QuarryBaseTerrain", Vector3(360.0, 0.8, 320.0), Vector3(0.0, -0.4, 0.0), tmat, true)

	# Tier +1 (+1.4m): Back-Mountain Secret Settling Pond Plateau (NE: X=+14..+74, Z=-78..-32)
	HD2DSceneHelper.add_ground_slab(self, "SettlingPlateau", Vector3(60.0, 1.4, 46.0), Vector3(44.0, 0.7, -55.0), "res://assets/textures/limestone_dust.png", 0.22, true)
	HD2DSceneHelper.add_ground_slab(self, "SettlingRetain", Vector3(60.6, 1.44, 0.8), Vector3(44.0, 0.72, -31.8), "res://assets/textures/rock_natural.png", 0.30, false)
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(22.0, 0.0, -30.2), "N")
	# Toxic Milky White-Crust Settling Pond Water on Plateau with 3D Ripples + Dressed Industrial Rim!
	HD2DSceneHelper.add_water_surface(self, Vector2(30.0, 20.0), Vector3(46.0, 1.50, -56.0), Vector2(0.5, 0.8), 0.05, 0.58, 0.65)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/sluice_dam.glb", Vector3(46.0, 1.1, -44.5), 90.0, Vector3(0.85, 0.85, 0.85), Vector3(7.6, 3.6, 2.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(28.0, 1.4, -44.0), 18.0, Vector3(0.92, 0.92, 0.92), Vector3(4.5, 4.0, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/gas_valve_pipe.glb", Vector3(36.0, 1.4, -44.0), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/limestone_terrace_cliff.glb", Vector3(68.0, 1.4, -56.0), -82.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/limestone_terrace_cliff.glb", Vector3(46.0, 1.4, -74.0), 0.0, Vector3.ONE * 1.15)
	for sbx in [31.0, 39.0, 47.0, 55.0, 63.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(sbx, 1.4, -32.2), 0.0, Vector3.ONE)

	# Open-Pit Terraced Quarry Basin (West/Center: stepped white limestone walls & rippling sump pool!)
	HD2DSceneHelper.add_water_surface(self, Vector2(18.0, 14.0), Vector3(-44.0, 0.10, -12.0), Vector2(-0.7, 0.5), 0.045, 0.55, 0.60)

	# Stepped Limestone Quarry Cliffs sculpting the amphitheater pit on West & North
	for tc in [
		[Vector3(-76.0, 0.0, -28.0), 76.0, 1.15], [Vector3(-78.0, 0.0, -8.0), 92.0, 1.20],
		[Vector3(-74.0, 0.0, 12.0), 108.0, 1.15], [Vector3(-56.0, 0.0, -44.0), 12.0, 1.25],
		[Vector3(-34.0, 0.0, -46.0), -6.0, 1.25], [Vector3(-12.0, 0.0, -42.0), -18.0, 1.15],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/limestone_terrace_cliff.glb", tc[0], tc[1], Vector3.ONE * tc[2], Vector3(11.0, 6.0, 4.5))

	# Iron Ore Rail Loop & Loaded White-Crust Minecarts winding out of the Quarry Pit!
	for tr in [
		[Vector3(-34.0, 0.02, 8.0), 0.0], [Vector3(-28.0, 0.02, 8.0), 0.0],
		[Vector3(-22.0, 0.02, 8.0), 0.0], [Vector3(-16.0, 0.02, 8.0), 0.0],
		[Vector3(-10.0, 0.02, 6.0), 22.0], [Vector3(-4.0, 0.02, 2.0), 42.0],
		[Vector3(2.0, 0.02, -4.0), 75.0], [Vector3(4.0, 0.02, -10.0), 90.0],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/mine_track_segment.glb", tr[0], tr[1], Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/minecart_loaded.glb", Vector3(-24.0, 0.14, 8.0), 0.0, Vector3.ONE, Vector3(1.9, 1.5, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/minecart_loaded.glb", Vector3(-6.0, 0.14, 4.0), 34.0, Vector3.ONE, Vector3(1.9, 1.5, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/minecart_loaded.glb", Vector3(-52.0, 0.04, 4.0), -25.0, Vector3.ONE, Vector3(1.9, 1.5, 1.2))

	# =========================================================================
	# 2. INDUSTRIAL QUARRY ARCHITECTURE (PUMP HOUSE, SEALED ADIT, CAMP, CHECKPOINT)
	# =========================================================================
	# Sealed Crystal Cavern Tunnel Portal (North Pit Face)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/mine_tunnel_portal.glb", Vector3(6.0, 0.0, -21.0), 0.0, Vector3(1.15, 1.15, 1.15), Vector3(7.4, 5.0, 3.2))
	# Quarry Stone Pump House + Steam Pipe & Drainage Trough
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/quarry_pump_house.glb", Vector3(14.0, 0.0, 4.0), -12.0, Vector3.ONE, Vector3(6.2, 4.8, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/gas_valve_pipe.glb", Vector3(9.5, 0.0, 7.5), 0.0, Vector3.ONE)
	# Wooden Drainage Catwalk Bridge leading toward Settling Pond stairs
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wooden_catwalk.glb", Vector3(18.0, 0.1, -14.0), 90.0, Vector3.ONE)

	# Foreman Hal's Stone & Timber Outpost + Guard Yard (Center South)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_watermill.glb", Vector3(4.0, 0.0, 46.0), 8.0, Vector3(0.95, 0.95, 0.95), Vector3(6.0, 5.0, 4.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/watchtower.glb", Vector3(54.0, 0.0, 18.0), -25.0, Vector3(0.92, 0.92, 0.92), Vector3(4.2, 8.5, 4.2))
	# Old Orin's Timber Workshop Shed + Dense Quarry Entry Camp Precinct (East of Checkpoint!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(68.0, 0.0, 42.0), -20.0, Vector3(1.04, 1.04, 1.04), Vector3(4.8, 4.4, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(73.0, 0.0, 14.0), 14.0, Vector3(0.96, 0.96, 0.96), Vector3(4.6, 4.2, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(88.5, 0.0, 32.0), -32.0, Vector3(0.92, 0.92, 0.92), Vector3(4.5, 4.0, 3.5))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(67.0, 0.04, 20.5), 15.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/harbor_crane.glb", Vector3(84.5, 0.0, 22.0), -135.0, Vector3(0.90, 0.90, 0.90), Vector3(2.0, 4.0, 2.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/minecart_loaded.glb", Vector3(72.5, 0.04, 33.5), 12.0, Vector3.ONE, Vector3(1.9, 1.5, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(75.5, 0.04, 21.5), -12.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/medieval_wagon.glb", Vector3(79.0, 0.04, 25.5), -72.0, Vector3.ONE, Vector3(2.2, 1.8, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(61.0, 0.0, 20.5), 18.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(88.0, 0.0, 17.5), -28.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(62.5, 0.04, 41.0), 15.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(64.0, 0.04, 35.5), 0.0, Vector3.ONE)

	# Miner Timber Shacks, Quarry Yard Props & Locked Tool Kiln (SW Camp + Central Yard!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(-28.0, 0.0, 40.0), 18.0, Vector3(0.96, 0.96, 0.96), Vector3(4.6, 4.2, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(-38.0, 0.0, 32.0), 42.0, Vector3(0.92, 0.92, 0.92), Vector3(4.4, 4.0, 3.5))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-16.0, 0.0, 38.0), -30.0, Vector3.ONE, Vector3(2.8, 2.0, 2.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(29.0, 0.0, 18.0), 25.0, Vector3.ONE, Vector3(2.8, 2.0, 2.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(33.0, 0.04, 21.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/minecart_loaded.glb", Vector3(32.0, 0.04, 32.5), -18.0, Vector3.ONE, Vector3(1.9, 1.5, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(38.5, 0.04, 21.0), 14.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(39.0, 0.04, 34.5), 80.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/harbor_crane.glb", Vector3(24.0, 0.0, 26.0), -110.0, Vector3(0.88, 0.88, 0.88), Vector3(2.0, 4.0, 2.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(26.0, 0.0, 14.5), 15.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(41.0, 0.0, 14.0), -40.0, Vector3.ONE * 1.2)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(36.0, 0.04, 17.5), 25.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(-22.0, 0.04, 35.0), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(-22.0, 0.04, 42.0), -10.0, Vector3.ONE)

	# Multi-Solution Iron-Chain Checkpoint Gate (X=+46, Z=+28)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(46.0, 0.0, 28.0), 90.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", Vector3(46.0, 0.0, 35.0), 90.0, Vector3.ONE, Vector3(0.8, 2.6, 6.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", Vector3(46.0, 0.0, 21.0), 90.0, Vector3.ONE, Vector3(0.8, 2.6, 6.2))
	if not GameManager.shortcuts_unlocked.has("quarry_chain_gate"):
		_gate_blocker = StaticBody3D.new()
		_gate_blocker.position = Vector3(46.0, 1.8, 28.0)
		var gc := CollisionShape3D.new()
		var gb := BoxShape3D.new()
		gb.size = Vector3(1.2, 4.0, 7.2)
		gc.shape = gb
		_gate_blocker.add_child(gc)
		add_child(_gate_blocker)

	# East Canyon Border Gate -> Aldervale
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(92.0, 0.0, 28.0), 90.0, Vector3.ONE)

	# Street Lanterns & Camp Braziers
	for lp in [
		Vector3(64.0, 0.05, 31.0), Vector3(48.0, 0.05, 24.0), Vector3(12.0, 0.05, 38.0),
		Vector3(-18.0, 0.05, 34.0), Vector3(10.0, 0.05, 11.0), Vector3(6.0, 0.05, -15.5),
		Vector3(24.0, 1.45, -35.0), Vector3(42.0, 1.45, -42.0), Vector3(-34.0, 0.05, 11.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/street_lantern.glb", lp, 0.0, Vector3.ONE)
		if _is_night:
			_lantern_lights.append(HD2DSceneHelper.add_warm_lantern_light(self, lp + Vector3(0.0, 2.8, 0.0), Color(1.0, 0.74, 0.36), 3.1, 13.0))

	# Natural Perimeter Invisible Colliders + Highland Mountain Cliffs, Pines & Quarry Grass Tufts
	HD2DSceneHelper.add_invisible_wall(self, Vector3(-92.0, 2.5, 0.0), Vector3(1.5, 5.0, 180.0))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(96.0, 2.5, 0.0), Vector3(1.5, 5.0, 180.0))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(0.0, 2.5, -80.0), Vector3(205.0, 5.0, 1.5))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(0.0, 2.5, 64.0), Vector3(205.0, 5.0, 1.5))
	_build_mountain_perimeter()
	_scatter_quarry_details()

	# Living Quarry Polish: Pump House Steam Plume, Workshop Smoke & Ore-Dust Ground Decals!
	HD2DSceneHelper.add_chimney_smoke(self, Vector3(14.0, 5.8, 4.0), 1.35, Color(0.86, 0.92, 0.96, 0.50))
	HD2DSceneHelper.add_chimney_smoke(self, Vector3(69.5, 5.4, 43.0), 0.95)
	for dec in [
		[Vector3(34.0, 0.05, 28.0), 5.2, "res://assets/textures/decal_grime_stain.png", 14.0, 0.72],
		[Vector3(12.0, 0.05, 9.5), 4.6, "res://assets/textures/decal_moss_ring.png", -25.0, 0.65],
		[Vector3(63.0, 0.05, 36.5), 4.4, "res://assets/textures/decal_fallen_leaves.png", 38.0, 0.78],
	]:
		HD2DSceneHelper.add_ground_decal(self, dec[0], dec[1], dec[2], dec[3], dec[4])
	if not _is_night:
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(34.0, 0.0, 26.0), 15.0, 3.4)

	# =========================================================================
	# 3. INTERACTABLES, EXITS, CANONICAL QUARRY NPCS & QUESTS (M0-O, M4, M6, S8)
	# =========================================================================
	_spawn_custom(Vector3(74.0, 0.08, 25.0), "白石矿场石碑路标", "查看矿场路标", _on_waypost, Color(0.45, 0.88, 1.0))
	_spawn_custom(Vector3(67.5, 0.08, 37.5), "老奥林工棚草铺", "在工棚歇息", _on_shed_rest, Color(1.0, 0.78, 0.42))
	_spawn_custom(Vector3(88.0, 0.08, 28.0), "东往桤木谷山道", "沿骡车道东下返回 桤木谷", func(): GameManager.travel_to("village", "west_gate"), Color(0.95, 0.84, 0.50))

	# Multi-solution Checkpoint Guard / Chain Gate (X=+49, Z=+28)
	_spawn_npc(Vector3(49.0, 0.08, 28.0), "矿场铁链关守卫", 1, [], "res://assets/sprites/npcs_fringe.png", _on_chain_gate_guard)
	# Secret Drainage Culvert Bypass just North of Checkpoint (Orin or Night Stealth!)
	_spawn_custom(Vector3(48.0, 0.08, 12.5), "排泥暗沟石板", "检查排泥暗沟（可绕过铁链关）", _on_drainage_bypass, Color(0.42, 0.88, 0.96))

	# Foreman Hal (M6)
	_hal_npc = _spawn_npc(Vector3(4.5, 0.08, 40.5), "老监工哈尔", 2, [], "res://assets/sprites/npcs_port_quarry.png", _on_hal_talk)
	# Locked Tool Kiln Survivor (S8)
	_spawn_npc(Vector3(-27.0, 0.08, 35.5), "被关押的塌方矿工", 1, [], "res://assets/sprites/npcs_fringe.png", _on_trapped_miner_talk)

	# Pump House White-Crust Mud Sample & Sealed Crystal Cavern & Hidden Settling Pond!
	_spawn_clue(Vector3(11.5, 0.08, 8.2), "pump_mud_inspect", "抽水泵房的白蚀矿泥槽", [], Color(0.48, 0.94, 1.0), _on_pump_house_inspect)
	_spawn_clue(Vector3(6.0, 0.08, -17.5), "sealed_crystal_adit", "铁栅封死的旧白蚀晶窟", [
		"生锈铁栅后吹出带着石膏甜腥气的冷风。石门上钉着五年前范伦丁财务司签发的超采批号——矿坑正是那一年挖穿了这处毒晶洞。"
	], Color(0.52, 0.92, 1.0))
	_spawn_clue(Vector3(42.0, 1.48, -45.5), "settling_pond_proof", "山后封闭沉降池与排污改道阀", [], Color(0.42, 0.96, 1.0), _on_settling_pond_inspect)

	# 2 Quarry Hidden Loot Chests
	_spawn_loot_chest(Vector3(-56.0, 0.05, 8.0), "露天矿坑底的矿监铁箱", _on_chest_pit, 35.0)
	_spawn_loot_chest(Vector3(58.0, 1.45, -62.0), "沉降池石堤后的补给箱", _on_chest_pond, -20.0)

	# Patrolling Private Quarry Guards / Corrupted Miners in the Pit & Settling Pond Plateau!
	var e1 := CorruptedEnemy.new()
	e1.setup(CorruptedEnemy.EnemyType.STALKER, Vector3(-34.0, 0.3, -18.0))
	add_child(e1)
	var e2 := CorruptedEnemy.new()
	e2.setup(CorruptedEnemy.EnemyType.SENTINEL, Vector3(32.0, 1.7, -48.0))
	add_child(e2)

	HD2DSceneHelper.add_fireflies(self, Vector3(-16.0, 2.2, -16.0), Vector3(58.0, 3.0, 42.0), Color(0.75, 0.92, 0.98) if _is_night else Color(0.95, 0.94, 0.88), 55)

	# =========================================================================
	# 4. SPAWN PLAYER
	# =========================================================================
	var spawn_pos := Vector3(78.0, 0.35, 28.0)
	match spawn_id:
		"orin_shed":
			spawn_pos = Vector3(63.0, 0.35, 39.0)
		"shed_front":
			spawn_pos = Vector3(63.0, 0.35, 38.0)
		"inside_gate":
			spawn_pos = Vector3(38.0, 0.35, 28.0)
		_:
			spawn_pos = Vector3(78.0, 0.35, 28.0)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_quarry")


# =============================================================================
# MULTI-SOLUTION CHECKPOINT & CANONICAL QUARRY QUESTS (M0-O, M4, M6, S8)
# =============================================================================
func _unlock_chain_gate() -> void:
	GameManager.shortcuts_unlocked["quarry_chain_gate"] = true
	if _gate_blocker and is_instance_valid(_gate_blocker):
		_gate_blocker.queue_free()
		_gate_blocker = null


func _on_chain_gate_guard() -> void:
	GameManager.start_quest_by_id("quarry_archive", false)
	if GameManager.shortcuts_unlocked.has("quarry_chain_gate"):
		GameManager.start_dialogue("矿场铁链关守卫", ["铁链已经放下了，进去别往山后北崖乱钻。"])
		return
	var can_warrant := (GameManager.selected_protagonist_id == "ada") or GameManager.is_member_in_party("ada")
	var cb_bribe := func():
		if GameManager.spend_silver(25):
			_unlock_chain_gate()
			GameManager.update_quest("quarry_archive", "花 25 银币打点守卫放下了白石矿场铁链关隘。", "")
			GameManager.start_dialogue("矿场铁链关守卫", ["算你懂规矩。进去吧，别让老监工哈尔撞见你翻账房。"])
	var cb_warrant := func():
		_unlock_chain_gate()
		GameManager.update_quest("quarry_archive", "亮出圣多马审计署搜查令，强行逼守卫放行白石矿场关隘。", "")
		GameManager.start_dialogue("矿场铁链关守卫", ["审计署的大人？行行行，小的马上松铁链，您里面请。"])
	GameManager.start_dialogue_with_choices("矿场铁链关守卫", [
		"站住！哈尔监工发过话，冬至前白石矿场封山清账，没腰牌的外人一律不准过铁链。"
	], [
		{"label": "塞 25 银币买通守卫放行", "disabled": GameManager.silver_coins < 25, "callback": cb_bribe},
		{"label": "亮出圣多马审计署公文强检", "disabled": not can_warrant, "callback": cb_warrant},
		{"label": "转身另找暗道（北边排泥暗沟或夜潜）", "callback": Callable()}
	])


func _on_drainage_bypass() -> void:
	var has_orin := (GameManager.selected_protagonist_id == "orin") or GameManager.is_member_in_party("orin")
	if has_orin or _is_night:
		_unlock_chain_gate()
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p:
			p.global_position = Vector3(38.0, 0.35, 16.0)
		GameManager.toast_requested.emit("撬开排泥暗沟石板，悄无声息绕过了铁链关隘")
	else:
		GameManager.start_dialogue("排泥暗沟石板", [
			"沟口压着一块沉重的生铁水闸板。白昼守卫看得紧，除非有老奥林带管钳来撬，或者等天黑换班再来摸过去。"
		])


func _on_pump_house_inspect() -> void:
	GameManager.start_quest_by_id("quarry_fugitive", false)
	if not GameManager.clues_found.has("quarry_ore_sample"):
		GameManager.record_clue("quarry_ore_sample", "白石矿场白蚀矿渣样本")
		GameManager.update_quest("quarry_fugitive", "在白石矿场抽水泵房排水槽刮下灰白硬壳样本，证实与桤木谷暗渠淤泥完全同源。", "completed")
		GameManager.start_dialogue("抽水泵房矿泥槽", [
			"抽水机叶轮边结着厚厚一层惨白硬痂，凑近闻有一股发涩的石膏腥味。用火一烤立刻迸出淡蓝火星——跟桤木谷地下暗渠、百年大闸滞水湾里的矿泥分毫不差。"
		])
	else:
		GameManager.start_dialogue("抽水泵房矿泥槽", [
			"排水槽原本直通灰水河，但一年前被人新接了条木槽，把脏水改抽去北面山后高坡了。"
		])


func _on_settling_pond_inspect() -> void:
	GameManager.start_quest_by_id("quarry_archive", false)
	if not GameManager.clues_found.has("settling_pond_proof"):
		GameManager.record_clue("settling_pond_proof", "山后封闭沉降池与排污改道铁证")
		GameManager.update_quest("quarry_archive", "潜上北崖查勘到范伦丁一年前秘密改建的山后封闭沉降池，彻底解开下游河水近年变清、唯独桤木谷淤泥未散的谜团。", "")
		GameManager.start_dialogue("山后封闭沉降池", [
			"山坳里藏着一座新砌的石灰坝沉降池，整池污水泛着诡异的灰白色。石坝内侧刻着去年开春的验收日期和范伦丁财务司印记。",
			"原来一年前深坑塌方后，他们悄悄改道把毒水抽进了这座暗池，想把上游源头抹干擦净——唯独桤木谷东侧那座百年大闸截留的旧淤泥冲不走，才成了他们急于冬至放水淹镇灭口的心腹大患！"
		])
	else:
		GameManager.start_dialogue("山后封闭沉降池", ["山后封闭沉降池的改道图纸与样本已经记妥。"])


func _on_trapped_miner_talk() -> void:
	GameManager.start_quest_by_id("quarry_survivor", false)
	if GameManager.world_flags.get("quarry_survivor_freed", false):
		GameManager.start_dialogue("被救出的塌方矿工", [
			"多谢恩人！哈尔把真死伤名录和三年前七名护矿兵的押送调令全压在他哨所门槛底下的暗格里。冬至大审我一定出面作证！"
		])
		return
	var can_free: bool = _is_night or bool(GameManager.world_flags.get("has_crowbar", false)) or (GameManager.selected_protagonist_id == "orin") or GameManager.is_member_in_party("orin") or GameManager.silver_coins >= 15
	var cb_free := func():
		GameManager.world_flags["quarry_survivor_freed"] = true
		GameManager.add_item("quarry_charm", 1)
		GameManager.update_quest("quarry_survivor", "救出被哈尔关押在工具窑的塌方活口，他指认哈尔把真死伤名录藏在哨所地板暗格，并愿在冬至出面作证。", "completed")
		GameManager.start_dialogue("被救出的塌方矿工", [
			"（门锁应声撬开，蓬头垢面的年轻矿工踉跄走出来）俺爹老霍克真逃出去了？太好了！",
			"哈尔没敢真杀俺，是怕上头哪天过河拆桥。俺亲眼见他把真死伤名录和三年前押去桤木谷的七名护矿兵调令藏在哨所门槛暗格里！这块护符送你防身！"
		])
	GameManager.start_dialogue_with_choices("工具窑里的声音", [
		"（木门铁锁里传出虚弱的拍门声）外头有人吗？俺是去年塌方没死的活口……哈尔怕俺说出挖穿白蚀晶洞的事，把俺关在工具窑里快半年了！"
	], [
		{"label": "撬开铁锁救出塌方活口", "disabled": not can_free, "callback": cb_free},
		{"label": "稍等，我先探明周围动静", "callback": Callable()}
	])


func _on_hal_talk() -> void:
	GameManager.start_quest_by_id("quarry_archive", false)
	if GameManager.clues_found.has("hal_secret_roster"):
		GameManager.start_dialogue("老监工哈尔", [
			"真名录和调令存根都交给你了。到时候公审别忘了替我说一句，超采批文全是圣多马财务大司铎范伦丁逼我签的！"
		])
		return
	var has_leverage: bool = bool(GameManager.world_flags.get("quarry_survivor_freed", false)) or GameManager.clues_found.has("settling_pond_proof") or GameManager.selected_protagonist_id == "ada" or GameManager.is_member_in_party("ada")
	var cb_press := func():
		if _hal_boss_active:
			return
		_hal_boss_active = true
		if _hal_npc and is_instance_valid(_hal_npc):
			_hal_npc.queue_free()
			_hal_npc = null
		var boss := HumanoidBoss.new()
		boss.setup(HumanoidBoss.BossKind.HAL, Vector3(4.5, 0.35, 39.0), _cam, 18.0)
		boss.defeated.connect(_on_hal_boss_defeated)
		add_child(boss)
		GameManager.toast_requested.emit("矿场区域 Boss 战：矿监哈尔抄起沉铁矿镐企图杀人灭口！")
	var cb_buy := func():
		if GameManager.spend_silver(50):
			GameManager.record_clue("hal_secret_roster", "白石矿场真死伤名录与七人护矿队调令存根")
			GameManager.update_quest("quarry_archive", "花 50 银币向老监工哈尔买下他私藏保命的真死伤名录与七人调令存根。", "completed")
			GameManager.advance_world_stage(3)
			GameManager.start_dialogue("老监工哈尔", ["拿钱办事，账本归你，今晚我就收拾家当往西山逃命。"])
	GameManager.start_dialogue_with_choices("老监工哈尔", [
		"闲杂人等少在矿场哨所转悠！老奥林那老家伙前几天修泵多看了一眼，我都收了他腰牌。你又想打听什么？"
	], [
		{"label": "摊出沉降池 / 塌方活口或审计公文逼交真账（开战：小 Boss 矿监哈尔）", "disabled": not has_leverage, "callback": cb_press},
		{"label": "出 50 银币私下买下他的保命底账", "disabled": GameManager.silver_coins < 50, "callback": cb_buy},
		{"label": "先去北崖沉降池或工具窑摸底", "callback": Callable()}
	])


func _on_hal_boss_defeated(_boss_kind: int) -> void:
	_hal_boss_active = false
	GameManager.world_flags["boss_hal_defeated"] = true
	GameManager.record_clue("hal_secret_roster", "白石矿场真死伤名录与七人护矿队调令存根")
	GameManager.add_silver(40)
	GameManager.add_item("lime_tonic", 2)
	GameManager.update_quest("quarry_archive", "在矿场哨所前击溃企图灭口的矿监哈尔，缴获他私藏保命的真死伤名录与七名护矿兵调令存根。", "completed")
	GameManager.advance_world_stage(3)
	AudioManager.play_bgm("bgm_quarry")
	_hal_npc = _spawn_npc(Vector3(4.5, 0.08, 40.5), "老监工哈尔", 2, [], "res://assets/sprites/npcs_port_quarry.png", _on_hal_talk)
	GameManager.start_dialogue("老监工哈尔", [
		"（沉铁矿镐脱手砸在碎石地上，哈尔喘着粗气举起双手）别打了……我不替范伦丁背这个死罪！",
		"这本真死伤名录和三年前七名护矿兵调令存根全给你！你扳得倒圣多马大教堂那位大司铎，我才能活！"
	])


func _on_waypost() -> void:
	GameManager.unlock_waypoint("quarry", "白石矿场路标")
	GameManager.start_dialogue("白石矿场石碑", [
		"东下骡车道直抵桤木谷西山矿道；西进穿过铁链关隘可达露天白石矿坑、抽水泵房与北崖暗坡。"
	])


func _on_shed_rest() -> void:
	var next_lbl := "白昼" if _is_night else "深夜"
	GameManager.start_dialogue_with_choices("老奥林工棚草铺", ["山风刮得紧，要在工棚里歇到天变吗？"], [
		{"label": "歇到%s" % next_lbl, "callback": func(): GameManager.request_toggle_time_of_day("shed_front")},
		{"label": "先不歇息", "callback": Callable()}
	])


func _on_chest_pit() -> void:
	GameManager.add_silver(40)
	GameManager.add_item("lime_tonic", 2)
	GameManager.start_dialogue("矿坑底铁箱", ["砸开矿坑底的矿监铁箱，里面藏着 40 枚银币和两包清毒散。"])


func _on_chest_pond() -> void:
	GameManager.add_item("herb_salve", 2)
	GameManager.add_item("wormwood_flask", 2)
	GameManager.start_dialogue("沉降池石堤补给箱", ["打开沉降池石堤后的木箱，拿到两包止血草药膏和两瓶苦艾提神酒。"])


func _build_mountain_perimeter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5051
	var trees := ["res://assets/models/tree_emerald.glb", "res://assets/models/tree_autumn.glb"]
	for cf in [
		[Vector3(-96.0, 0.0, -56.0), 82.0, 1.55], [Vector3(-98.0, 0.0, 0.0), 92.0, 1.60],
		[Vector3(-92.0, 0.0, 50.0), 104.0, 1.50], [Vector3(-42.0, 0.0, -84.0), 6.0, 1.65],
		[Vector3(10.0, 0.0, -88.0), -8.0, 1.65], [Vector3(62.0, 0.0, -86.0), 10.0, 1.60],
		[Vector3(98.0, 0.0, -42.0), -85.0, 1.55], [Vector3(98.0, 0.0, -6.0), -92.0, 1.45],
		[Vector3(98.0, 0.0, 56.0), -82.0, 1.45], [Vector3(-24.0, 0.0, 74.0), 175.0, 1.45],
		[Vector3(34.0, 0.0, 74.0), 185.0, 1.45],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/cliff_bluff.glb", cf[0], cf[1], Vector3.ONE * cf[2])

	for rect in [
		Rect2(-126.0, -118.0, 240.0, 34.0),
		Rect2(-126.0, 62.0, 240.0, 40.0),
		Rect2(94.0, -76.0, 32.0, 92.0),
		Rect2(94.0, 38.0, 32.0, 44.0),
	]:
		for _i in range(28):
			var tx := rng.randf_range(rect.position.x, rect.end.x)
			var tz := rng.randf_range(rect.position.y, rect.end.y)
			HD2DSceneHelper.spawn_glb(self, trees[rng.randi_range(0, 1)], Vector3(tx, 0.0, tz), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(1.25, 1.85))

	for bp in [
		Vector3(-20.0, 0.0, 22.0), Vector3(-48.0, 0.0, 24.0), Vector3(26.0, 0.0, 22.0),
		Vector3(78.0, 0.0, 18.0), Vector3(78.0, 0.0, 38.0), Vector3(32.0, 1.4, -36.0),
		Vector3(28.0, 0.0, 34.0), Vector3(14.0, 0.0, 26.0), Vector3(38.0, 0.0, 38.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/boulder_cluster.glb", bp, rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.9, 1.35))


func _scatter_quarry_details() -> void:
	# Extra rail tracks leading right through the checkpoint yard & grass tufts along rocky verges!
	for x in [28.0, 34.0, 40.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/mine_track_segment.glb", Vector3(x, 0.02, 28.0), 0.0, Vector3.ONE)
	var tuft_tex: Texture2D = load("res://assets/textures/grass_tuft.png")
	if tuft_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 8202
	for rect in [Rect2(-54.0, 22.0, 138.0, 32.0), Rect2(14.0, -72.0, 58.0, 36.0)]:
		for _i in range(38):
			var gx := rng.randf_range(rect.position.x, rect.end.x)
			var gz := rng.randf_range(rect.position.y, rect.end.y)
			var sp := Sprite3D.new()
			sp.texture = tuft_tex
			sp.pixel_size = rng.randf_range(0.025, 0.035)
			sp.centered = false
			sp.offset = Vector2(-24, 0)
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.shaded = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.position = Vector3(gx, 1.42 if gz < -32.0 and gx > 14.0 else 0.02, gz)
			add_child(sp)


func _spawn_npc(pos: Vector3, npc_name: String, frame_idx: int, lines: Array[String], sheet_path: String, cb: Callable = Callable()) -> WorldInteractable:
	var n := WorldInteractable.new()
	n.position = pos
	n.add_to_group("interactables")
	add_child(n)
	n.setup_npc(npc_name, frame_idx, lines, sheet_path, cb)
	return n


func _spawn_custom(pos: Vector3, title_text: String, prompt: String, cb: Callable, glow_col: Color) -> void:
	var c := WorldInteractable.new()
	c.position = pos
	c.add_to_group("interactables")
	add_child(c)
	c.setup_custom(title_text, prompt, cb, glow_col)


func _spawn_clue(pos: Vector3, cid: String, title_text: String, lines: Array[String], glow_col: Color, cb: Callable = Callable()) -> void:
	var c := WorldInteractable.new()
	c.position = pos
	c.add_to_group("interactables")
	add_child(c)
	c.setup_clue(cid, title_text, lines, glow_col, cb)


func _spawn_loot_chest(pos: Vector3, title_text: String, cb: Callable, rot_y: float = 0.0) -> void:
	var ch := WorldInteractable.new()
	ch.position = pos
	ch.add_to_group("interactables")
	add_child(ch)
	ch.setup_loot_chest(title_text, title_text, cb, rot_y)


func _process(delta: float) -> void:
	_time += delta
	for i in range(_lantern_lights.size()):
		var l := _lantern_lights[i]
		if is_instance_valid(l):
			l.light_energy = 3.0 + sin(_time * 4.1 + float(i) * 1.5) * 0.25
