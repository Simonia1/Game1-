extends Node3D
class_name CathedralCityZone

## St. Thomas Cathedral City (圣多马主教城) — 248m x 204m Three-Tier Coastal Citadel
## Organic 360m x 320m coastal cliff highland + Eastern Sea Bay (ZERO prison boxes!)
## 3 Monumental Vertical Tiers aligned 1:1 with assets/ui/map_st_thomas_city.png:
##  - Tier 0 (0.0m): Pilgrim Coach Post -> Greywater Port, Fortified West Gatehouse (Multi-Solution Wanted Gate),
##                   Lower Merchant Alley (S10 Counterfeit Silver), West-Quarter Orphanage (S9 Mathias's Will),
##                   South Sea-Cliff Watergate Secret Tunnel!
##  - Tier 1 (+1.4m): Audit Archive Hall (Ada POV Start & Sliced Ledger), Inquisition Garrison (Cassius)
##  - Tier 2 (+2.8m): Twin-Spire St. Thomas Cathedral, Financial Wing Mansion (Valentin & Sealed Order M7),
##                    Winter Solstice Grand Tribunal Showdown (M8 -> ALL 5 Canonical Endings!)

var _is_night: bool = false
var _time: float = 0.0
var _lantern_lights: Array[OmniLight3D] = []
var _west_gate_blocker: StaticBody3D
var _cam: HD2DCamera
var _valentin_npc: WorldInteractable
var _marco_boss_active: bool = false
var _valentin_boss_active: bool = false


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "west_gate") -> void:
	_cam = cam
	_is_night = GameManager.is_night
	GameManager.unlock_waypoint("city", "圣多马西门车马驿路标")
	HD2DSceneHelper.create_hd2d_environment(self, false, _is_night)

	# =========================================================================
	# 1. CONTINUOUS COASTAL HIGHLAND & THREE-TIER CITADEL + EASTERN SEA BAY
	# =========================================================================
	var tmat := HD2DSceneHelper.make_terrain_shader_mat(
		"res://assets/textures/city_terrain_mask.png",
		"res://assets/textures/grass_natural.png",
		"res://assets/textures/dirt_path.png",
		"res://assets/textures/city_flagstone.png",
		"res://assets/textures/grass_twilight.png"
	)
	# Mainland & Citadel Promontory (X: -180..+96, Z: -140..+120)
	HD2DSceneHelper.add_organic_terrain_slab(self, "CityPromontory", Vector3(276.0, 0.8, 260.0), Vector3(-42.0, -0.4, -10.0), tmat, true)

	# Vast Eastern Sea Bay crashing beneath the East & South Cathedral Cliffs with 3D Ocean Swells!
	HD2DSceneHelper.add_water_surface(self, Vector2(360.0, 360.0), Vector3(130.0, -2.4, 24.0), Vector2(-0.6, 0.7), 0.18, 0.78, 0.75)

	# Tier 1 (+1.4m): Middle Civic & Audit Terrace (X: -12..+38, Z: -48..+10)
	HD2DSceneHelper.add_ground_slab(self, "MiddleCivicTier", Vector3(50.0, 1.4, 58.0), Vector3(13.0, 0.7, -19.0), "res://assets/textures/city_flagstone.png", 0.22, true)
	HD2DSceneHelper.add_ground_slab(self, "MiddleRetainS", Vector3(50.6, 1.44, 0.7), Vector3(13.0, 0.72, 10.2), "res://assets/textures/stone_brick.png", 0.40, false)
	HD2DSceneHelper.add_ground_slab(self, "MiddleRetainW", Vector3(0.7, 1.44, 58.6), Vector3(-12.2, 0.72, -19.0), "res://assets/textures/stone_brick.png", 0.40, false)
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(-13.8, 0.0, -4.0), "E")
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(6.0, 0.0, 11.8), "N")

	# Tier 2 (+2.8m): East Sea-Cliff Cathedral Acropolis & Financial Wing (X: +40..+92, Z: -46..+28)
	HD2DSceneHelper.add_ground_slab(self, "CathedralAcropolis", Vector3(52.0, 2.8, 74.0), Vector3(66.0, 1.4, -9.0), "res://assets/textures/city_flagstone.png", 0.20, true)
	HD2DSceneHelper.add_ground_slab(self, "AcropolisRetainW", Vector3(0.8, 2.84, 74.6), Vector3(39.8, 1.42, -9.0), "res://assets/textures/stone_brick.png", 0.38, false)
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(38.2, 1.4, -12.0), "E")
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(38.2, 1.4, 2.0), "E")
	# Sea-Cliff Watergate Side Stairs connecting South Cliff Path directly up to Financial Wing!
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(52.0, 0.0, 29.8), "N")
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(52.0, 1.4, 25.8), "N")

	# =========================================================================
	# 2. FORTIFIED CITY WALLS, BASTIONS, CATHEDRAL & CIVIC ARCHITECTURE
	# =========================================================================
	# Fortified West City Gatehouse & Flanking Curtain Walls with Bastion Towers!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_gatehouse.glb", Vector3(-58.0, 0.0, 18.0), 90.0, Vector3.ONE)
	for bt in [
		Vector3(-58.0, 0.0, 44.0), Vector3(-58.0, 0.0, -18.0), Vector3(-42.0, 0.0, -52.0),
		Vector3(38.0, 1.4, -50.0), Vector3(88.0, 2.8, -42.0), Vector3(88.0, 2.8, 24.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_bastion_tower.glb", bt, 0.0, Vector3.ONE, Vector3(5.6, 9.0, 5.6))

	# West Curtain Wall segments (never blocking South camera view!)
	for wz in [-10.0, -2.0, 6.0, 30.0, 38.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", Vector3(-58.0, 0.0, wz), 90.0, Vector3(1.0, 1.35, 1.0), Vector3(1.0, 3.8, 6.4))

	# If player is wanted (knocked out Vael) and hasn't cleared West Gate yet, gate is blocked until solved!
	var is_wanted := bool(GameManager.world_flags.get("bridge_knocked_out", false)) and not GameManager.shortcuts_unlocked.has("city_west_gate_cleared")
	if is_wanted:
		_west_gate_blocker = StaticBody3D.new()
		_west_gate_blocker.position = Vector3(-58.0, 2.0, 18.0)
		var wc := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = Vector3(1.4, 4.4, 7.2)
		wc.shape = wb
		_west_gate_blocker.add_child(wc)
		add_child(_west_gate_blocker)

	# District 1: Outside West Gate — Dense Pilgrim Suburb Street (tall rowhouses on NORTH, low plaza/stalls on SOUTH so Octopath camera stays 100% clear!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(-86.0, 0.0, 8.0), 10.0, Vector3(1.04, 1.04, 1.04), Vector3(6.6, 5.4, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-70.0, 0.0, 6.5), 0.0, Vector3(0.96, 0.96, 0.96), Vector3(14.8, 7.5, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-84.0, 0.0, 27.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-76.0, 0.0, 27.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(-68.0, 0.04, 27.0), 0.0, Vector3(0.88, 0.88, 0.88), Vector3(3.4, 5.0, 3.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-68.0, 0.04, 13.0), 12.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_herb_relic.glb", Vector3(-92.0, 0.04, 24.0), -18.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(-96.0, 0.0, 11.0), 22.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(-63.5, 0.0, 27.5), -30.0, Vector3.ONE * 1.10)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(-74.5, 0.04, 12.2), 15.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-81.0, 0.04, 11.8), 10.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(-78.0, 0.04, 11.5), 25.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/medieval_wagon.glb", Vector3(-88.5, 0.04, 21.5), 102.0, Vector3.ONE, Vector3(2.2, 1.8, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(-106.0, 0.0, 18.0), 90.0, Vector3.ONE)

	# District 2: Dense Lower Merchant Quarter (Continuous Shoulder-to-Shoulder Rowhouse High Street!) & Orphanage Cloister
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(-30.0, 0.05, 20.0), 0.0, Vector3.ONE, Vector3(3.4, 2.2, 3.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-44.0, 0.0, 4.5), 0.0, Vector3(0.98, 0.98, 0.98), Vector3(15.0, 7.8, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-24.5, 0.0, 4.5), 0.0, Vector3(0.96, 0.96, 0.96), Vector3(14.8, 7.6, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-30.0, 0.0, 42.0), 180.0, Vector3(0.94, 0.94, 0.94), Vector3(14.4, 7.2, 5.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_herb_relic.glb", Vector3(-37.5, 0.05, 22.0), 18.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-22.5, 0.05, 22.0), -18.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_city_manor.glb", Vector3(-45.5, 0.0, 32.0), 15.0, Vector3(0.96, 0.96, 0.96), Vector3(5.0, 4.6, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_lamp_shop.glb", Vector3(-16.0, 0.0, 32.0), -14.0, Vector3(0.96, 0.96, 0.96), Vector3(5.0, 4.6, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(-49.0, 0.0, 12.5), 18.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(-17.0, 0.0, 14.0), -20.0, Vector3.ONE * 1.1)
	# West-Quarter Gothic Limestone Orphanage Hall & Cloister Courtyard (North of Lower Market)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_priory_hall.glb", Vector3(-32.0, 0.0, -18.0), 4.0, Vector3(1.02, 1.02, 1.02), Vector3(6.4, 5.2, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(-32.0, 0.0, -32.0), 0.0, Vector3(1.0, 1.0, 1.0), Vector3(14.0, 5.0, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_city_manor.glb", Vector3(-46.0, 0.0, -14.0), 22.0, Vector3(0.88, 0.88, 0.88), Vector3(4.6, 4.4, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(-32.0, 0.04, -5.0), 0.0, Vector3(0.86, 0.86, 0.86), Vector3(3.2, 4.8, 3.2))
	# Sea-Cliff Watergate Archway on South Cliff Edge (Secret Bypass!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(24.0, 0.0, 46.0), 0.0, Vector3.ONE)

	# District 3: Tier 1 (+1.4m) — Dressed Civic & Judicial Cloister Plaza (ZERO bare foundation edges!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/archive_hall.glb", Vector3(4.0, 1.4, -28.0), 0.0, Vector3(1.08, 1.08, 1.08), Vector3(10.8, 6.6, 7.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(-7.0, 1.4, -24.0), 90.0, Vector3(1.0, 1.0, 1.0), Vector3(3.6, 5.0, 14.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(28.0, 1.4, -14.0), -90.0, Vector3(1.0, 1.0, 1.0), Vector3(3.6, 5.0, 14.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(22.0, 1.4, -44.0), 0.0, Vector3(0.92, 0.92, 0.92), Vector3(14.0, 7.2, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(15.5, 1.44, -22.0), 0.0, Vector3(0.90, 0.90, 0.90), Vector3(3.4, 5.2, 3.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/watchtower.glb", Vector3(26.0, 1.4, -36.0), -15.0, Vector3(1.05, 1.05, 1.05), Vector3(4.8, 9.5, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(14.5, 1.45, -12.0), 0.0, Vector3(0.92, 0.92, 0.92), Vector3(3.2, 2.0, 3.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(-6.0, 1.4, -10.5), 25.0, Vector3.ONE * 1.12)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(16.0, 1.4, -29.0), -20.0, Vector3.ONE * 1.15)
	# Carved Stone Terrace Balustrades along Tier 1 South & West edges (open cleanly at stairs!)
	for bx in [-7.5, -1.0, 15.0, 23.0, 31.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(bx, 1.4, 9.8), 0.0, Vector3.ONE)
	for bz in [-42.0, -34.0, -26.0, -18.0, 4.5]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-11.8, 1.4, bz), 90.0, Vector3.ONE)

	# District 4: Tier 2 (+2.8m) — Monumental Flamechurch-Style Cathedral Acropolis & Cloister Precinct!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cathedral_facade.glb", Vector3(54.0, 2.8, -26.0), 0.0, Vector3(1.12, 1.12, 1.12), Vector3(15.0, 14.0, 13.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(43.2, 2.8, -22.0), 90.0, Vector3(0.96, 0.96, 0.96), Vector3(3.5, 4.8, 13.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(74.0, 2.8, -14.0), -90.0, Vector3(1.0, 1.0, 1.0), Vector3(3.6, 5.0, 14.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_priory_hall.glb", Vector3(76.0, 2.8, -32.0), -22.0, Vector3(1.0, 1.0, 1.0), Vector3(6.2, 5.2, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/archive_hall.glb", Vector3(74.0, 2.8, 12.0), -90.0, Vector3(0.96, 0.96, 0.96), Vector3(7.2, 6.0, 9.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(45.5, 2.84, 6.0), 0.0, Vector3(0.90, 0.90, 0.90), Vector3(3.4, 5.0, 3.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(62.5, 2.84, 6.0), 0.0, Vector3(0.90, 0.90, 0.90), Vector3(3.4, 5.0, 3.4))
	# Carved Stone Terrace Balustrades along Tier 2 West & South sea-cliff overlooks (open at stairs!)
	for bz2 in [-40.0, -32.0, -24.0, -5.0, 11.0, 19.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(40.2, 2.8, bz2), 90.0, Vector3.ONE)
	for bx2 in [45.0, 61.0, 69.0, 77.0, 85.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(bx2, 2.8, 27.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(52.0, 2.84, -3.5), 0.0, Vector3(0.95, 0.95, 0.95), Vector3(3.2, 2.0, 3.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/ruin_pillar.glb", Vector3(44.5, 2.8, -16.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/ruin_pillar.glb", Vector3(63.5, 2.8, -16.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(43.5, 2.8, -24.0), 20.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(68.5, 2.8, -24.0), -25.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(45.5, 2.84, -19.5), 15.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(62.5, 2.84, -19.5), -15.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/astral_brazier.glb", Vector3(48.0, 2.8, -14.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/astral_brazier.glb", Vector3(58.0, 2.8, -14.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(40.8, 2.8, -12.0), 90.0, Vector3.ONE)

	# Grand Street Lanterns illuminating all 3 City Tiers
	for lp in [
		Vector3(-82.0, 0.05, 14.0), Vector3(-62.0, 0.05, 14.0), Vector3(-52.0, 0.05, 14.0),
		Vector3(-34.0, 0.05, 14.0), Vector3(-26.0, 0.05, 14.0), Vector3(-30.0, 0.05, -10.0),
		Vector3(0.0, 1.45, -18.0), Vector3(12.0, 1.45, -18.0), Vector3(24.0, 1.45, -24.0),
		Vector3(46.0, 2.85, -16.0), Vector3(46.0, 2.85, -4.0), Vector3(58.0, 2.85, 10.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/street_lantern.glb", lp, 0.0, Vector3.ONE)
		if _is_night:
			_lantern_lights.append(HD2DSceneHelper.add_warm_lantern_light(self, lp + Vector3(0.0, 2.8, 0.0), Color(1.0, 0.78, 0.40), 3.2, 13.5))

	# Invisible Sea-Cliff & Outer Borders + Western Foothills & Coastal Cliffs
	HD2DSceneHelper.add_invisible_wall(self, Vector3(-110.0, 2.5, 0.0), Vector3(1.5, 5.0, 160.0))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(92.0, 3.5, 0.0), Vector3(1.5, 8.0, 160.0))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(0.0, 2.5, -58.0), Vector3(220.0, 5.0, 1.5))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(0.0, 2.5, 56.0), Vector3(220.0, 5.0, 1.5))
	# Dramatic Crenellated Citadel Curtain Walls along North & East Sea-Cliff Perimeter (visible architectural borders!)
	for nx in [-48.0, -36.0, -24.0, -12.0, 0.0, 12.0, 24.0, 36.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", Vector3(nx, 0.0 if nx < -12.0 else 1.4, -50.0), 0.0, Vector3(1.0, 1.3, 1.0), Vector3(6.2, 3.6, 1.0))
	for ez in [-34.0, -22.0, -10.0, 2.0, 14.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", Vector3(88.0, 2.8, ez), 90.0, Vector3(1.0, 1.2, 1.0), Vector3(1.0, 3.2, 6.2))
	# Extra trees, market stalls & stone colonnades framing the Cathedral Acropolis & Middle Civic Square!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(44.0, 2.8, -2.0), 30.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(62.0, 2.8, 4.0), -20.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_herb_relic.glb", Vector3(18.0, 1.44, -2.0), -12.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(46.0, 2.84, 8.0), 15.0, Vector3.ONE)
	_build_city_perimeter()

	# Living Cathedral City Polish: Townhouse Chimneys, Plaza Moss/Leaf Decals & Cathedral Sunbeams!
	HD2DSceneHelper.add_chimney_smoke(self, Vector3(-40.2, 8.8, 33.2), 1.0)
	HD2DSceneHelper.add_chimney_smoke(self, Vector3(-88.2, 8.2, 9.2), 1.0)
	for dec in [
		[Vector3(52.0, 2.85, -3.5), 5.8, "res://assets/textures/decal_moss_ring.png", 18.0, 0.62],
		[Vector3(50.0, 2.85, -13.0), 4.8, "res://assets/textures/decal_fallen_leaves.png", -22.0, 0.76],
		[Vector3(-30.0, 0.05, 20.0), 5.6, "res://assets/textures/decal_moss_ring.png", 30.0, 0.65],
		[Vector3(14.0, 1.45, -10.0), 5.2, "res://assets/textures/decal_fallen_leaves.png", 44.0, 0.75],
	]:
		HD2DSceneHelper.add_ground_decal(self, dec[0], dec[1], dec[2], dec[3], dec[4])
	if not _is_night:
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(52.0, 2.8, -11.0), 15.0, 3.6)
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(-30.0, 0.0, 19.0), 14.0, 3.0)
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(-78.0, 0.0, 16.0), 14.0, 3.0)
	# Octopath Traveler II overhead festoon lantern strings across Cathedral City Streets & Plazas!
	HD2DSceneHelper.add_lantern_string(self, Vector3(-86.0, 4.8, 12.0), Vector3(-68.0, 4.8, 12.0), 7, 1.0)
	HD2DSceneHelper.add_lantern_string(self, Vector3(-42.0, 5.0, 14.0), Vector3(-20.0, 5.0, 14.0), 8, 1.15)
	HD2DSceneHelper.add_lantern_string(self, Vector3(44.5, 7.6, -12.0), Vector3(63.5, 7.6, -12.0), 7, 1.10)

	# =========================================================================
	# 3. INTERACTABLES, PHYSICAL EXITS, CANONICAL CITY NPCS & WINTER SOLSTICE SHOWDOWN
	# =========================================================================
	_spawn_custom(Vector3(-76.0, 0.08, 22.0), "圣多马西门路标", "查看主教城路标", _on_waypost, Color(0.45, 0.88, 1.0))
	_spawn_custom(Vector3(-85.0, 0.08, 13.5), "朝圣驿站客房", "在西门驿站歇息", _on_coach_inn_rest, Color(1.0, 0.78, 0.42))
	_spawn_custom(Vector3(-102.0, 0.08, 18.0), "西南往灰水渡口石道", "沿海岸石道前往 灰水渡口", func(): GameManager.travel_to("port", "east_city"), Color(0.95, 0.84, 0.50))

	# West Gate Guard (multi-solution wanted checkpoint!)
	_spawn_npc(Vector3(-61.5, 0.08, 18.0), "西城门盘查队长", 1, [], "res://assets/sprites/npcs_cathedral.png", _on_west_gate_guard)
	# Sea-Cliff Watergate Secret Tunnel (lets wanted players slip into Tier 2 Financial Wing!)
	_spawn_custom(Vector3(24.0, 0.08, 44.5), "海崖水门暗道", "钻过海崖水门摸进东崖高台", _on_watergate_tunnel, Color(0.42, 0.90, 0.98))

	# Lower Quarter: Orphanage Nun (S9) & Corrupt Silver Clerk (S10)
	_spawn_npc(Vector3(-31.5, 0.08, -11.5), "老院长修女", 2, [], "res://assets/sprites/npcs_cathedral.png", _on_orphanage_nun_talk)
	_spawn_npc(Vector3(-22.0, 0.08, 27.5), "矿银押运书记官", 1, [], "res://assets/sprites/npcs_church.png", _on_silver_clerk_talk)

	# Tier 1: Audit Archive Sliced Ledger (M0-A / M7) & Inquisitor Cassius (M7 / S10 / M8)
	_spawn_clue(Vector3(4.0, 1.48, -22.2), "audit_sliced_ledger", "审计署被裁切的旧调防卷宗", [], Color(0.96, 0.88, 0.52), _on_audit_ledger_inspect)
	_spawn_npc(Vector3(24.0, 1.48, -28.0), "圣堂裁判官卡西乌斯", 1, [], "res://assets/sprites/npcs_cathedral.png", _on_cassius_talk)

	# Tier 2: Financial Wing Valentin, Sealed Purge Order Desk (M7), & Winter Solstice Tribunal Lectern (M8!)
	if not GameManager.world_flags.get("boss_valentin_defeated", false):
		_valentin_npc = _spawn_npc(Vector3(60.5, 2.88, 14.0), "财务大司铎范伦丁", 0, [], "res://assets/sprites/npcs_cathedral.png", _on_valentin_talk)
	_spawn_clue(Vector3(64.0, 2.88, 20.5), "valentin_desk", "财务官邸加密公文匣", [], Color(0.98, 0.45, 0.42), _on_valentin_desk)
	_spawn_custom(Vector3(52.0, 2.88, -10.0), "冬至教区公审高台", "开启冬至摊牌与终局抉择", _on_solstice_tribunal, Color(1.0, 0.88, 0.42))

	# 2 City Hidden Loot Chests
	_spawn_loot_chest(Vector3(-46.0, 0.05, -24.0), "城西旧院的教区储物箱", _on_chest_orphanage, 12.0)
	_spawn_loot_chest(Vector3(78.0, 2.85, -36.0), "大教堂北侧回廊铁箱", _on_chest_cathedral, -25.0)

	# In Stage 3+ at night, Valentin's secret guards patrol outside the Financial Wing!
	if _is_night and GameManager.world_stage >= 3:
		var g1 := CorruptedEnemy.new()
		g1.setup(CorruptedEnemy.EnemyType.SENTINEL, Vector3(54.0, 3.1, 8.0))
		add_child(g1)

	HD2DSceneHelper.add_fireflies(self, Vector3(18.0, 3.6, -12.0), Vector3(68.0, 3.5, 42.0), Color(1.0, 0.88, 0.52) if _is_night else Color(0.96, 0.94, 0.88), 55)

	# =========================================================================
	# 4. SPAWN PLAYER
	# =========================================================================
	var spawn_pos := Vector3(-78.0, 0.35, 18.0)
	match spawn_id:
		"archive_plaza":
			spawn_pos = Vector3(4.0, 1.75, -16.5)
		"inn_front":
			spawn_pos = Vector3(-84.0, 0.35, 16.0)
		"cathedral_plaza":
			spawn_pos = Vector3(48.0, 3.15, -10.0)
		_:
			spawn_pos = Vector3(-78.0, 0.35, 18.0)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_city")


# =============================================================================
# WEST GATE CHECKPOINT, CITY QUESTS (M0-A, M7, S9, S10) & WINTER SOLSTICE SHOWDOWN (M8)
# =============================================================================
func _clear_west_gate() -> void:
	GameManager.shortcuts_unlocked["city_west_gate_cleared"] = true
	if _west_gate_blocker and is_instance_valid(_west_gate_blocker):
		_west_gate_blocker.queue_free()
		_west_gate_blocker = null


func _on_west_gate_guard() -> void:
	if _west_gate_blocker == null:
		GameManager.start_dialogue("西城门盘查队长", [
			"冬至教区大审将近，进城请走大道，切勿擅闯东崖财务官邸。"
		])
		return
	var has_pass := bool(GameManager.world_flags.get("city_free_pass", false)) or GameManager.selected_protagonist_id == "ada" or GameManager.is_member_in_party("ada")
	var cb_pass := func():
		_clear_west_gate()
		GameManager.start_dialogue("西城门盘查队长", ["验过印鉴了，既然有审计署或商路免检牌，放行！"])
	var cb_bribe := func():
		if GameManager.spend_silver(35):
			_clear_west_gate()
			GameManager.start_dialogue("西城门盘查队长", ["（悄悄把银袋塞进甲缝）行了，快进去，别在桥头守兵那件事上多嘴。"])
	GameManager.start_dialogue_with_choices("西城门盘查队长", [
		"站住！桤木谷传回通缉单，说你在南石桥打伤守兵维尔！没有免检牌休想从西城门大摇大摆进去！"
	], [
		{"label": "亮出审计署印鉴 / 免盘查通行证", "disabled": not has_pass, "callback": cb_pass},
		{"label": "塞 35 银币打点放行", "disabled": GameManager.silver_coins < 35, "callback": cb_bribe},
		{"label": "退开（可绕城南崖边寻海崖水门暗道）", "callback": Callable()}
	])


func _on_watergate_tunnel() -> void:
	_clear_west_gate()
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p:
		p.global_position = Vector3(54.0, 3.15, 22.0)
	GameManager.toast_requested.emit("借海崖水门暗道悄然潜上了东崖财务官邸后院")


func _on_orphanage_nun_talk() -> void:
	GameManager.start_quest_by_id("orphanage_grant", false)
	if GameManager.clues_found.has("mathias_will"):
		GameManager.start_dialogue("老院长修女", [
			"马提亚司铎那封遗嘱信就交给你了。愿圣堂的钟声这一次能替好人说话。"
		])
		return
	var can_warrant := (GameManager.selected_protagonist_id == "ada") or GameManager.is_member_in_party("ada")
	var cb_help := func():
		if not can_warrant and not GameManager.spend_silver(30):
			return
		GameManager.record_clue("mathias_will", "马提亚未拆封遗嘱信")
		GameManager.update_quest("orphanage_grant", "帮城西孤儿院解冻善款后，老修女交出马提亚生前寄存的未拆封遗嘱信，详述了他五年前为救孤儿被迫副署批文的始末。", "completed")
		GameManager.start_dialogue("老院长修女", [
			"（老修女松了口气，从圣坛暗匣取出火漆完好的厚信封）五年前范伦丁卡住了孤儿院全部拨款，逼马提亚司铎在白石矿场超采批文上副署。司铎为了几十个孩子活命签了字，可心里愧疚了五年。",
			"临去桤木谷前，他把这封亲笔遗嘱信寄存在我这儿，说若自己回不来，就交给来查真账的人。"
		])
	GameManager.start_dialogue_with_choices("老院长修女", [
		"教区财务司把城西孤儿院这季度的拨款全退回了，孩子们眼看就要断炊……当年马提亚司铎在世时，绝不会眼睁睁看着这样。"
	], [
		{"label": "用审计公文解冻拨款（艾达）或垫付 30 银币救急", "disabled": (not can_warrant and GameManager.silver_coins < 30), "callback": cb_help},
		{"label": "我先记下，稍后再来", "callback": Callable()}
	])


func _on_silver_clerk_talk() -> void:
	GameManager.start_quest_by_id("lead_silver_coins", false)
	if GameManager.world_flags.get("lead_coin_resolved", false):
		GameManager.start_dialogue("矿银押运书记官", ["别再来找我了，矿银账目我已经不敢碰了……"])
		return
	if not GameManager.clues_found.has("lead_silver_sample"):
		GameManager.start_dialogue("矿银押运书记官", ["看什么看？圣多马商路上的银币哪块不是成色十足，少听灰水渡口那帮刁民胡说！"])
		return
	var cb_extort := func():
		GameManager.world_flags["lead_coin_resolved"] = true
		GameManager.world_flags["city_free_pass"] = true
		GameManager.add_silver(60)
		GameManager.update_quest("lead_silver_coins", "拿铅芯假币签单私下敲诈矿银押运书记官，换来 60 枚真银币与进城免盘查通行证。", "completed")
		GameManager.start_dialogue("矿银押运书记官", ["嘘！小声点！这六十枚足色银币和一张西门免盘查牌你拿走，千万别把签单捅到卡西乌斯大人面前！"])
	GameManager.start_dialogue_with_choices("矿银押运书记官", [
		"（瞥见你手里那枚咬出黑铅芯的假银币和押运签单，脸色骤变）你、你想干什么？这事要是闹大，你我也讨不着好！"
	], [
		{"label": "私下敲诈他 60 银币与免盘查通行证", "callback": cb_extort},
		{"label": "拒不妥协，留着签单亲手交给裁判官卡西乌斯", "callback": Callable()}
	])


func _on_audit_ledger_inspect() -> void:
	GameManager.start_quest_by_id("city_valentin_order", false)
	if not GameManager.clues_found.has("sliced_archive_page"):
		GameManager.record_clue("sliced_archive_page", "审计署被裁切的护矿兵调防页")
		if GameManager.has_quest("pov_ada"):
			GameManager.update_quest("pov_ada", "在圣多马审计署核出三年前北境七人护矿队调防页被裁纸刀齐根切走，切口残留着马提亚惯用的紫檀书签屑。", "")
		GameManager.start_dialogue("审计署旧卷宗架", [
			"翻开三年前的白石矿场护矿队调防卷宗，第 47 页被人用锋利的裁纸刀齐根切走，只剩半行编号和范伦丁财务司的骑缝红印。",
			"再往东走就能上圣多马大教堂广场与财务侧翼官邸——想要拿到范伦丁亲笔签发的封谷密令，最好等天黑潜去财务官邸加密公文匣。"
		])
	else:
		GameManager.start_dialogue("审计署旧卷宗架", ["被裁切的调防页存根已记录在案。"])


func _on_valentin_desk() -> void:
	GameManager.start_quest_by_id("city_valentin_order", false)
	if GameManager.clues_found.has("valentin_sealed_order"):
		GameManager.start_dialogue("财务官邸加密公文匣", ["范伦丁亲笔签发的封谷灭口密令已经到手。"])
		return
	var can_open: bool = _is_night or bool(GameManager.world_flags.get("has_crowbar", false)) or GameManager.selected_protagonist_id == "ada" or GameManager.is_member_in_party("ada")
	if can_open:
		GameManager.record_clue("valentin_sealed_order", "范伦丁亲笔封谷灭口密令")
		GameManager.update_quest("city_valentin_order", "撬开财务侧翼加密公文匣，截获范伦丁写给副执事马尔科的亲笔密令：『冬至前清掉哑童与知情者，若审讯生变即炸东侧石闸淹谷毁证。』", "completed")
		GameManager.advance_world_stage(4)
		if not GameManager.world_flags.get("boss_marco_defeated", false) and not _marco_boss_active:
			_marco_boss_active = true
			var cb_ambush := func():
				var boss := HumanoidBoss.new()
				boss.setup(HumanoidBoss.BossKind.MARCO, Vector3(58.0, 3.15, 16.0), _cam, 18.0)
				boss.defeated.connect(_on_marco_boss_defeated)
				add_child(boss)
				GameManager.toast_requested.emit("主教城区域 Boss 战：副执事马尔科拔出三棱细银锥截杀灭口！")
			GameManager.start_dialogue_with_choices("财务官邸加密公文匣", [
				"你拨开暗铜锁扣，抽出底格压着的一封火漆副本——正是范伦丁亲笔发给马尔科的密令！",
				"『马提亚已除，余下哑童与矿场逃工务必在冬至前清净。若卡西乌斯起疑，即刻引爆桤木谷东侧百年石闸，以冬汛溃堤结案。』",
				"（走廊石柱后忽地闪出黑袍身影，寒光直逼后颈——正是杀害马提亚的副执事马尔科！）『翻到这封信的人，没一个活着走出东崖。』"
			], [
				{"label": "迎战副执事马尔科（主教城小 Boss）", "callback": cb_ambush}
			])
		else:
			GameManager.start_dialogue("财务官邸加密公文匣", [
				"你拨开暗铜锁扣，抽出底格压着的一封火漆副本——正是范伦丁亲笔发给马尔科的密令！",
				"『马提亚已除，余下哑童与矿场逃工务必在冬至前清净。若卡西乌斯起疑，即刻引爆桤木谷东侧百年石闸，以冬汛溃堤结案。』"
			])
	else:
		GameManager.start_dialogue("财务官邸加密公文匣", [
			"大白天财务官邸人来人往，匣子也上了暗锁。等天黑趁夜潜入、带艾达查验或拿暗渠撬棍再来开吧。"
		])


func _on_marco_boss_defeated(_boss_kind: int) -> void:
	_marco_boss_active = false
	GameManager.world_flags["boss_marco_defeated"] = true
	GameManager.record_clue("marco_stiletto", "副执事的三棱细银锥凶器")
	GameManager.add_item("silver_stiletto", 1)
	GameManager.add_silver(50)
	AudioManager.play_bgm("bgm_city")
	GameManager.start_dialogue("副执事马尔科", [
		"（染血的三棱细银锥当啷落地，马尔科跪倒在石阶旁冷笑）……你以为抓了我，范伦丁大人就会束手就擒？他袍子底下藏着从白石晶窟采回来的原初圣晶……冬至高台上，你们谁都压不住他！"
	])


func _on_valentin_talk() -> void:
	var cb_deal := func():
		GameManager.evaluate_and_trigger_ending("deal")
	var cb_refuse := func():
		GameManager.advance_world_stage(4)
		GameManager.start_dialogue("财务大司铎范伦丁", ["不识抬举。那就看冬至高台上，卡西乌斯信你的烂纸，还是信圣多马财务司的印绶！"])
	GameManager.start_dialogue_with_choices("财务大司铎范伦丁", [
		"（红袍大司铎慢条斯理放下银柄羽笔，眼神冷得像冬水）你一路从灰水河谷查到我财务侧翼，确实比马提亚当年还要执拗。",
		"可你不妨想清楚：真把白石矿场与教区亏空掀个底朝天，圣多马半数商行都要崩盘。把你手里的东西全交出来，我给你三百枚足色银币、一纸免究文书，再保桤木谷不拆不淹。如何？"
	], [
		{"label": "接下范伦丁的黑金与免究文书（进入终局交易）", "callback": cb_deal},
		{"label": "断然拒绝，冬至公审高台上见真章", "callback": cb_refuse},
		{"label": "先不表态", "callback": Callable()}
	])


func _on_cassius_talk() -> void:
	var opts: Array = []
	if GameManager.clues_found.has("lead_silver_sample") and not GameManager.world_flags.get("lead_coin_resolved", false):
		var cb_turn_in_coins := func():
			GameManager.world_flags["lead_coin_resolved"] = true
			GameManager.world_flags["cassius_trust_high"] = true
			GameManager.update_quest("lead_silver_coins", "将铅芯假银币与押运签单亲手呈交裁判官卡西乌斯，赢得他的高度信任，显著降低了冬至公审举证门槛。", "completed")
			GameManager.start_dialogue("圣堂裁判官卡西乌斯", [
				"（他折断铅芯银币，眉峰一拧）竟敢在圣堂军饷里掺铅！多亏你把这签单直接送来。你的眼力我记下了——冬至高台上若你真有实据，我绝不偏袒任何人。"
			])
		opts.append({
			"label": "递交铅芯假银币与押运签单（大幅提升卡西乌斯信任）",
			"callback": cb_turn_in_coins
		})
	var cb_check_evidence := func():
		var ev := GameManager.get_core_evidence_list().size()
		var wits := GameManager.get_surviving_witnesses()
		var req := 3 if GameManager.world_flags.get("cassius_trust_high", false) else 4
		var ready_str := "证据链与人证已足以当庭锁拿真凶！" if GameManager.can_win_public_trial() else ("尚需至少 %d 项核心铁证与 3 名存活证人方能稳赢公审。" % req)
		GameManager.start_dialogue("圣堂裁判官卡西乌斯", [
			"我只认铁证与活口，不信风言风语。你目前握有 %d 项核心铁证，可出庭活口证人 %d 名（%s）。" % [ev, wits.size(), "、".join(wits)],
			ready_str + " 准备好后，走上东边大教堂前的冬至公审高台即可开庭。"
		])
	opts.append({
		"label": "请裁判官核点我目前掌握的铁证与证人",
		"callback": cb_check_evidence
	})
	opts.append({"label": "我再继续搜集线索", "callback": Callable()})
	GameManager.start_dialogue_with_choices("圣堂裁判官卡西乌斯", [
		"冬至大审在即。无论你是奉审计署公文而来，还是河谷里逃出来的苦主，只要拿得出无懈可击的证据，本官在东崖公审高台候你。"
	], opts)


func _on_solstice_tribunal() -> void:
	if _valentin_boss_active:
		GameManager.toast_requested.emit("范伦丁已在教堂广场发狂，必须先将他彻底击倒！")
		return
	var ev := GameManager.get_core_evidence_list().size()
	var wits := GameManager.get_surviving_witnesses()
	var req := 3 if GameManager.world_flags.get("cassius_trust_high", false) else 4
	var status_line := "当前战前清点：核心铁证 %d 项（公审稳赢需 %d 项），存活证人 %d 名，地下气阀已关 %d/3，北林青铜鹿像%s。" % [
		ev, req, wits.size(), GameManager.valves_closed.size(),
		"已击倒" if GameManager.boss_defeated else "未击倒"
	]
	var cb_trial := func():
		if GameManager.can_win_public_trial() and not GameManager.world_flags.get("boss_valentin_defeated", false):
			_trigger_valentin_final_boss_intro()
		else:
			GameManager.evaluate_and_trigger_ending("trial")
	GameManager.start_dialogue_with_choices("冬至教区公审高台", [
		"圣多马大教堂的冬至钟声已经敲响，卡西乌斯与范伦丁分列石阶两侧，全城百姓与灰水流域代表正盯着你手中的卷宗。",
		status_line
	], [
		{"label": "登台公审：摊开铁证与证人，当众揭发范伦丁与马尔科", "callback": cb_trial},
		{"label": "孤勇破局：趁乱毁掉北林古坛青铜像，连夜护送河谷活口撤离", "callback": func(): GameManager.evaluate_and_trigger_ending("burn_sanctum")},
		{"label": "暗中妥协：收下范伦丁的黑金与免究文书保命", "callback": func(): GameManager.evaluate_and_trigger_ending("deal")},
		{"label": "各走各路：只顾自身脱身，任由大审草草结案", "callback": func(): GameManager.evaluate_and_trigger_ending("walk_away")},
	])


func _trigger_valentin_final_boss_intro() -> void:
	var cb_fight := func():
		_spawn_valentin_final_boss(false)
	GameManager.start_dialogue_with_choices("冬至公审大逆转", [
		"你当众摊开染毒矿渣、十一年硝油底账、矿场真名录与封谷灭口密令，活口证人依次指证——大教堂前哗然沸腾！",
		"卡西乌斯铁青着脸拍案起身：『证据确凿！剥夺范伦丁财务大司铎印绶，圣堂卫队立刻拿人！』",
		"（退无可退的范伦丁突然放声狂笑，撕开红袍露出胸口嵌着苍白毒晶的黄金圣匣，举起镶晶权杖）『靠几张破纸就想审判我？既然你们想看白石矿窟里的神迹——我就让整座圣多马广场亲眼见识一下！』"
	], [
		{"label": "拔刃迎击！最终 Boss 战：财务大司铎范伦丁", "callback": cb_fight}
	])


func _spawn_valentin_final_boss(start_in_abomination_p2: bool = false) -> HumanoidBoss:
	_valentin_boss_active = true
	if _valentin_npc and is_instance_valid(_valentin_npc):
		_valentin_npc.queue_free()
		_valentin_npc = null
	var boss := HumanoidBoss.new()
	boss.setup(HumanoidBoss.BossKind.VALENTIN, Vector3(54.0, 3.15, -15.0), _cam, 20.0)
	boss.defeated.connect(_on_valentin_final_boss_defeated)
	add_child(boss)
	if start_in_abomination_p2:
		boss.hp = boss.max_hp * 0.48
		boss.trigger_abomination_mutation()
	else:
		GameManager.toast_requested.emit("最终决战：财务大司铎范伦丁（半血后将触发白蚀异形变异！）")
	return boss


func _on_valentin_final_boss_defeated(_boss_kind: int) -> void:
	_valentin_boss_active = false
	GameManager.world_flags["boss_valentin_defeated"] = true
	AudioManager.play_bgm("bgm_city")
	var cb_ending_a := func():
		GameManager.evaluate_and_trigger_ending("trial")
	GameManager.start_dialogue_with_choices("圣堂裁判官卡西乌斯", [
		"（随着最后一声裂响，苍白的晶体圣骸崩解为漫天灰白尘埃，大教堂广场陷入片刻死寂，随即爆发出震天的欢呼）",
		"『连他自己都被白石晶毒吞噬成了这副怪物模样……全城百姓亲眼所见，再无人能替财务司掩盖半句。灰水河谷的公道，你亲手赢回来了！』"
	], [
		{"label": "迎接结局 A：灰水公审", "callback": cb_ending_a}
	])


func _on_waypost() -> void:
	GameManager.unlock_waypoint("city", "圣多马西门路标")
	GameManager.start_dialogue("圣多马主教城里程碑", [
		"西南海岸石道通往灰水渡口；入西城门依次为下城商会与城西孤儿院、中城审计署与兵营、东崖圣多马大教堂与财务官邸。"
	])


func _on_coach_inn_rest() -> void:
	var next_lbl := "白昼" if _is_night else "深夜"
	GameManager.start_dialogue_with_choices("朝圣驿站客房", ["海崖晚风冷冽，要在城外驿站歇一觉吗？"], [
		{"label": "歇到%s" % next_lbl, "callback": func(): GameManager.request_toggle_time_of_day("inn_front")},
		{"label": "先不歇息", "callback": Callable()}
	])


func _on_chest_orphanage() -> void:
	GameManager.add_silver(35)
	GameManager.add_item("herb_salve", 2)
	GameManager.start_dialogue("教区储物箱", ["找到 35 枚银币与两包止血草药膏。"])


func _on_chest_cathedral() -> void:
	GameManager.add_item("oil_bomb", 2)
	GameManager.add_item("lime_tonic", 2)
	GameManager.start_dialogue("大教堂回廊铁箱", ["取出两颗炼金火油弹与两包阿格尼丝清毒散。"])


func _build_city_perimeter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6061
	var trees := ["res://assets/models/tree_emerald.glb", "res://assets/models/tree_autumn.glb"]
	# Western hills & northern coastal cliffs framing the city naturally
	for cf in [
		[Vector3(-112.0, 0.0, -34.0), 86.0, 1.55], [Vector3(-112.0, 0.0, 44.0), 94.0, 1.50],
		[Vector3(-76.0, 0.0, -64.0), 8.0, 1.45], [Vector3(-32.0, 0.0, -68.0), -6.0, 1.40],
		[Vector3(16.0, 0.0, -66.0), 10.0, 1.40], [Vector3(96.0, -2.0, -26.0), -86.0, 1.35],
		[Vector3(96.0, -2.0, 18.0), -94.0, 1.35],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/cliff_bluff.glb", cf[0], cf[1], Vector3.ONE * cf[2])

	for rect in [
		Rect2(-134.0, -94.0, 110.0, 34.0),
		Rect2(-134.0, -56.0, 28.0, 64.0),
		Rect2(-134.0, 30.0, 62.0, 56.0),
	]:
		for _i in range(26):
			var tx := rng.randf_range(rect.position.x, rect.end.x)
			var tz := rng.randf_range(rect.position.y, rect.end.y)
			HD2DSceneHelper.spawn_glb(self, trees[rng.randi_range(0, 1)], Vector3(tx, 0.0, tz), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(1.25, 1.75))

	for bp in [
		Vector3(-72.0, 0.0, 28.0), Vector3(-72.0, 0.0, 4.0), Vector3(14.0, 0.0, 44.0),
		Vector3(36.0, 0.0, 46.0), Vector3(82.0, 2.8, -38.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/boulder_cluster.glb", bp, rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.85, 1.3))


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
			l.light_energy = 3.1 + sin(_time * 4.0 + float(i) * 1.4) * 0.25
