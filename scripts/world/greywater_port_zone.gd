extends Node3D
class_name GreywaterPortZone

## Greywater Port (灰水渡口) — 232m x 192m Coastal Estuary Trade Harbor
## Organic 360m x 320m coastal terrain + East Sea Bay & River Mouth (ZERO prison walls!)
## Districts aligned 1:1 with assets/ui/map_greywater_port.png:
##  1. West River Highway Gate -> Aldervale (X=-94, Z=-22)
##  2. Customs Fortress & Tax Office (X=-52, Z=-34) — S7 Gavin Betrayal Letter / S10 Counterfeit Coins
##  3. Salt Warehouses, Harbor Cranes & Stone Quay (X=-28..-6, Z=-14..-6) — S3 Martha's Husband Ledger
##  4. Central Market Square, Waypost & Harbor Inn (X=-6, Z=-28) — Manual Day/Night Rest
##  5. Winding Lampmaker's Alley & Colin's Shop (X=+24, Z=-36) — Lyra POV Start, M5 11-Year Oil Ledger, S7 Gavin
##  6. Timber Piers, Schooner & Roderick's Barge (X=+12..+42, Z=-6) — Boat to Aldervale
##  7. NE Coastal Cliff Road -> St. Thomas Cathedral City (X=+84, Z=-56)
##  8. Wooden Swing Bridge -> South Reed Peninsula, Smuggler Boathouse (S4 Turn-in) & SE Lighthouse Cape (+1.4m)

var _is_night: bool = false
var _time: float = 0.0
var _ships: Array[Node3D] = []
var _lantern_lights: Array[OmniLight3D] = []
var _beacon_light: OmniLight3D
var _cam: HD2DCamera
var _gavin_npc: WorldInteractable
var _gavin_boss_active: bool = false


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "west_road") -> void:
	_cam = cam
	_is_night = GameManager.is_night
	GameManager.unlock_waypoint("port", "灰水渡口码头路标")
	HD2DSceneHelper.create_hd2d_environment(self, false, _is_night)

	# =========================================================================
	# 1. CONTINUOUS ORGANIC COASTAL TERRAIN + ESTUARY & OPEN EAST BAY WATER
	# =========================================================================
	var tmat := HD2DSceneHelper.make_terrain_shader_mat(
		"res://assets/textures/port_terrain_mask.png",
		"res://assets/textures/grass_natural.png",
		"res://assets/textures/sand_coastal.png",
		"res://assets/textures/cobble_organic.png",
		"res://assets/textures/grass_twilight.png"
	)
	# North Merchant Port Bank (X: -180..+102, Z: -160..-6)
	HD2DSceneHelper.add_organic_terrain_slab(self, "PortNorthBank", Vector3(282.0, 0.8, 154.0), Vector3(-39.0, -0.4, -83.0), tmat, true)
	# South Reed Peninsula & Lighthouse Cape (X: -180..+92, Z: +14..+160)
	HD2DSceneHelper.add_organic_terrain_slab(self, "PortSouthPeninsula", Vector3(272.0, 0.8, 146.0), Vector3(-44.0, -0.4, 87.0), tmat, true)

	# Stone Quay Embankments along North Harbor & South Shore
	HD2DSceneHelper.add_ground_slab(self, "NorthQuayWall", Vector3(172.0, 1.4, 1.2), Vector3(-18.0, -0.42, -6.0), "res://assets/textures/stone_brick.png", 0.42, false)
	HD2DSceneHelper.add_ground_slab(self, "SouthShoreWall", Vector3(150.0, 1.3, 1.0), Vector3(-16.0, -0.45, 14.0), "res://assets/textures/stone_brick.png", 0.42, false)

	# Vast Greywater Estuary + East Sea Bay Water Plane with 3D Rolling Swells!
	HD2DSceneHelper.add_water_surface(self, Vector2(400.0, 360.0), Vector3(24.0, -0.62, 12.0), Vector2(0.85, 0.35), 0.14, 0.72, 0.80)

	# Raised +1.4m SE Lighthouse Rocky Headland (with aligned West stairs!)
	HD2DSceneHelper.add_ground_slab(self, "LighthouseCape", Vector3(28.0, 1.4, 26.0), Vector3(66.0, 0.7, 34.0), "res://assets/textures/rock_natural.png", 0.24, true)
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(50.2, 0.0, 34.0), "E")

	# Raised +1.4m Customs Citadel Terrace (NW Harbor Fortress)
	HD2DSceneHelper.add_ground_slab(self, "CustomsTerrace", Vector3(26.0, 1.4, 22.0), Vector3(-54.0, 0.7, -34.0), "res://assets/textures/cobble_organic.png", 0.24, true)
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(-39.2, 0.0, -28.0), "W")
	HD2DSceneHelper.add_aligned_stairs(self, Vector3(-52.0, 0.0, -21.2), "N")

	# Timber Wharves & Swing Bridge crossing Estuary (Z: -6..+14)
	HD2DSceneHelper.add_ground_slab(self, "SwingBridgeDeck", Vector3(4.6, 0.28, 21.0), Vector3(0.0, 0.06, 4.0), "res://assets/textures/wood_planks.png", 0.50, true)
	HD2DSceneHelper.add_ground_slab(self, "SwingRailL", Vector3(0.24, 0.80, 19.6), Vector3(-2.2, 0.48, 4.0), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "SwingRailR", Vector3(0.24, 0.80, 19.6), Vector3(2.2, 0.48, 4.0), "res://assets/textures/wood_planks.png", 0.5, true)
	# Timber Piers jutting into Harbor Bay + rich harbor set-dressing!
	for px in [14.0, 30.0, 46.0]:
		HD2DSceneHelper.add_ground_slab(self, "TimberPier_%d" % int(px), Vector3(5.2, 0.26, 11.5), Vector3(px, 0.02, -0.5), "res://assets/textures/wood_planks.png", 0.50, true)
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(px - 1.4, 0.14, -4.2), px * 5.0, Vector3.ONE)
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(px + 2.8, 0.04, -10.2), -15.0, Vector3.ONE)
	# Waterfront fish & spice stalls, red-brick harbor merchant shops & tavern right behind the quay!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_fish_port.glb", Vector3(11.0, 0.04, -16.5), 8.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_herb_relic.glb", Vector3(20.5, 0.04, -16.5), -10.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_lamp_shop.glb", Vector3(16.0, 0.0, -24.5), 4.0, Vector3(0.95, 0.95, 0.95), Vector3(4.8, 4.5, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_watermill.glb", Vector3(34.0, 0.0, -20.5), -14.0, Vector3(0.96, 0.96, 0.96), Vector3(6.2, 5.2, 4.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(5.2, 0.04, -12.5), 15.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(27.5, 0.04, -13.0), -25.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(6.5, 0.0, -22.5), 20.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(26.5, 0.0, -24.5), -35.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(8.5, 0.04, -10.2), 0.0, Vector3.ONE)
	# Smuggler Boathouse Pier on South Peninsula
	HD2DSceneHelper.add_ground_slab(self, "SmugglerPier", Vector3(5.0, 0.24, 9.5), Vector3(-22.0, 0.02, 18.0), "res://assets/textures/wood_planks.png", 0.50, true)

	# Invisible River/Bay Water & Outer Perimeter Colliders (split cleanly around Swing Bridge!)
	HD2DSceneHelper.add_invisible_wall(self, Vector3(-62.0, 1.5, 4.0), Vector3(119.0, 4.0, 19.4))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(62.0, 1.5, 4.0), Vector3(119.0, 4.0, 19.4))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(-102.0, 2.5, -10.0), Vector3(1.5, 5.0, 165.0))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(92.0, 2.5, -10.0), Vector3(1.5, 5.0, 165.0))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(0.0, 2.5, -72.0), Vector3(210.0, 5.0, 1.5))
	HD2DSceneHelper.add_invisible_wall(self, Vector3(0.0, 2.5, 68.0), Vector3(210.0, 5.0, 1.5))

	# =========================================================================
	# 2. DISTINCTIVE COASTAL HARBOR ARCHITECTURE (DENSE HANSEATIC PORT STREETSCAPE!)
	# =========================================================================
	# District 1: Bustling West River Gate Entry Avenue (tall rowhouses on NORTH, open waterfront parapet & crates on SOUTH so Octopath camera sees clearly!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-78.0, 0.0, -32.5), 0.0, Vector3(0.96, 0.96, 0.96), Vector3(14.8, 7.5, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/salt_warehouse.glb", Vector3(-92.0, 0.0, -34.0), 14.0, Vector3(0.88, 0.88, 0.88), Vector3(9.4, 5.0, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-84.0, 0.0, -9.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-76.0, 0.0, -9.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(-69.5, 0.04, -14.5), 0.0, Vector3(0.86, 0.86, 0.86), Vector3(3.2, 4.8, 3.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_fish_port.glb", Vector3(-69.0, 0.04, -27.5), 14.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-85.0, 0.04, -26.5), -16.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(-74.5, 0.04, -12.5), 20.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-65.5, 0.04, -12.5), -10.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/medieval_wagon.glb", Vector3(-84.0, 0.04, -16.5), 82.0, Vector3.ONE, Vector3(2.2, 1.8, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_autumn.glb", Vector3(-91.0, 0.0, -30.0), 25.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(-68.0, 0.0, -34.5), -20.0, Vector3.ONE * 1.1)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(-67.2, 0.04, -22.5), 10.0, Vector3.ONE * 1.1)

	# District 2: Customs Stone Citadel Terrace (+1.4m, dressed with balustrades & cloister — ZERO bare slab!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/archive_hall.glb", Vector3(-56.0, 1.4, -38.0), 0.0, Vector3(0.95, 0.95, 0.95), Vector3(9.4, 6.0, 6.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_cloister_arcade.glb", Vector3(-43.0, 1.4, -34.0), -90.0, Vector3(0.88, 0.88, 0.88), Vector3(3.2, 4.4, 12.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_bastion_tower.glb", Vector3(-62.5, 1.4, -26.5), 0.0, Vector3(0.85, 0.85, 0.85), Vector3(5.2, 8.0, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_bastion_tower.glb", Vector3(-42.0, 1.4, -44.0), 0.0, Vector3(0.85, 0.85, 0.85), Vector3(5.2, 8.0, 5.2))
	for cbx in [-60.0, -45.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(cbx, 1.4, -23.2), 0.0, Vector3.ONE)
	for cbz in [-40.0, -32.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-66.8, 1.4, cbz), 90.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(-41.2, 1.4, -38.0), 90.0, Vector3.ONE)

	# District 3: Salt Warehouses (west of Market Square so Inn & Fountain vista to the waterfront stays 100% open!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/salt_warehouse.glb", Vector3(-34.0, 0.0, -16.5), 0.0, Vector3(0.95, 0.95, 0.95), Vector3(10.2, 5.4, 5.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/salt_warehouse.glb", Vector3(-29.0, 0.0, -40.0), 8.0, Vector3(0.92, 0.92, 0.92), Vector3(10.0, 5.2, 5.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/harbor_crane.glb", Vector3(24.0, 0.0, -7.2), 180.0, Vector3.ONE, Vector3(2.0, 4.0, 2.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/harbor_crane.glb", Vector3(41.0, 0.0, -7.2), 170.0, Vector3.ONE, Vector3(2.0, 4.0, 2.0))
	_ships.append(HD2DSceneHelper.spawn_glb(self, "res://assets/models/coastal_schooner.glb", Vector3(-22.0, -0.52, 0.8), 8.0, Vector3(0.95, 0.95, 0.95)))
	_ships.append(HD2DSceneHelper.spawn_glb(self, "res://assets/models/coastal_schooner.glb", Vector3(36.0, -0.52, 2.2), -12.0, Vector3(1.05, 1.05, 1.05)))
	_ships.append(HD2DSceneHelper.spawn_glb(self, "res://assets/models/river_barge.glb", Vector3(14.0, -0.52, 6.2), 90.0, Vector3.ONE))
	_ships.append(HD2DSceneHelper.spawn_glb(self, "res://assets/models/river_barge.glb", Vector3(-22.0, -0.52, 12.2), 80.0, Vector3.ONE))

	# District 4: Harbor Market Square, Fountain, Rowhouse Backdrop & Seafarer's Inn
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(-6.0, 0.05, -28.0), 0.0, Vector3.ONE, Vector3(3.4, 2.2, 3.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(-16.0, 0.0, -40.0), 12.0, Vector3(1.04, 1.04, 1.04), Vector3(6.6, 5.4, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(-1.5, 0.0, -47.0), 0.0, Vector3(0.98, 0.98, 0.98), Vector3(15.0, 7.6, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_fish_port.glb", Vector3(-12.5, 0.05, -26.5), 20.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(1.5, 0.05, -26.5), -20.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stall_herb_relic.glb", Vector3(-5.5, 0.05, -35.5), 0.0, Vector3.ONE, Vector3(2.8, 2.4, 1.4))

	# District 5: Dense Lampmaker's Alley & Colin's Red-Brick Copper-Turret Nitre Lamp Shop!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_lamp_shop.glb", Vector3(24.0, 0.0, -40.5), -8.0, Vector3(1.04, 1.04, 1.04), Vector3(5.2, 4.6, 4.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_rowhouse_block.glb", Vector3(41.0, 0.0, -42.5), -14.0, Vector3(0.96, 0.96, 0.96), Vector3(14.8, 7.5, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_city_manor.glb", Vector3(12.5, 0.0, -42.0), 10.0, Vector3(0.90, 0.90, 0.90), Vector3(4.8, 4.4, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(36.0, 0.0, -32.0), -25.0, Vector3(0.94, 0.94, 0.94), Vector3(4.8, 4.4, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_quarry_cabin.glb", Vector3(48.0, 0.0, -24.0), -18.0, Vector3(0.95, 0.95, 0.95), Vector3(4.6, 4.4, 3.6))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_plaza_monument.glb", Vector3(42.0, 0.04, -14.5), 0.0, Vector3(0.86, 0.86, 0.86), Vector3(3.2, 4.8, 3.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(29.8, 0.05, -37.2), 12.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/cargo_crates.glb", Vector3(18.5, 0.05, -36.8), 35.0, Vector3.ONE)

	# District 8: South Reed Peninsula Stilt Huts, Smuggler Camp & Dressed SE Lighthouse Rocky Headland!
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/reed_stilt_hut.glb", Vector3(-28.0, 0.0, 42.0), 22.0, Vector3.ONE, Vector3(4.8, 4.2, 4.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/reed_stilt_hut.glb", Vector3(-12.0, 0.0, 48.0), -18.0, Vector3(0.92, 0.92, 0.92), Vector3(4.4, 4.0, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/reed_stilt_hut.glb", Vector3(18.0, 0.0, 32.0), -30.0, Vector3(0.95, 0.95, 0.95), Vector3(4.5, 4.0, 3.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/camp_firepit.glb", Vector3(-20.0, 0.05, 44.0), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/port_lighthouse.glb", Vector3(70.0, 1.4, 34.0), 0.0, Vector3.ONE, Vector3(5.2, 12.0, 5.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(60.0, 1.4, 27.0), -15.0, Vector3(0.90, 0.90, 0.90), Vector3(4.6, 4.2, 3.6))
	for lbx in [58.0, 66.0, 74.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(lbx, 1.4, 46.5), 0.0, Vector3.ONE)
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/city_terrace_balustrade.glb", Vector3(lbx, 1.4, 21.5), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/tree_emerald.glb", Vector3(58.0, 1.4, 41.0), 25.0, Vector3.ONE * 1.15)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", Vector3(64.5, 1.44, 41.5), -20.0, Vector3.ONE * 1.2)
	_beacon_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(70.0, 14.5, 34.0), Color(1.0, 0.84, 0.42), 6.5 if _is_night else 2.2, 34.0)

	# Road Gates framing West Highway -> Aldervale & NE Coastal Cliff Road -> Cathedral City
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/timber_road_gate.glb", Vector3(-94.0, 0.0, -22.0), 90.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_archway.glb", Vector3(80.0, 0.0, -54.0), -42.0, Vector3.ONE)

	# Warm Street Lanterns across Quays, Market, Alley & Peninsula
	for lp in [
		Vector3(-42.0, 1.45, -28.0), Vector3(-26.0, 0.05, -10.5), Vector3(-10.0, 0.05, -10.5),
		Vector3(-10.0, 0.05, -24.0), Vector3(-2.0, 0.05, -24.0), Vector3(12.0, 0.05, -10.0),
		Vector3(22.0, 0.05, -35.0), Vector3(34.0, 0.05, -28.0), Vector3(0.0, 0.05, 16.5),
		Vector3(-20.0, 0.05, 44.0), Vector3(52.0, 1.45, 34.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/street_lantern.glb", lp, 0.0, Vector3.ONE)
		if _is_night:
			_lantern_lights.append(HD2DSceneHelper.add_warm_lantern_light(self, lp + Vector3(0.0, 2.8, 0.0), Color(1.0, 0.76, 0.38), 3.0, 12.5))

	# Natural Coastal Cliffs, Pine Foothills, Stone Harbor Parapets & Grass Tufts sealing all vistas!
	_build_coastal_perimeter()
	_scatter_port_foliage()

	# Living Harbor Diorama Polish: Chimney Smoke, Quay Moss/Wear Decals & Coastal Afternoon Sunbeams!
	for sm_pos in [
		Vector3(-18.4, 8.2, -38.8), # Seafarer's Inn chimney
		Vector3(26.1, 7.2, -39.2),  # Colin's Red-Brick Lamp Shop chimney
		Vector3(18.0, 7.0, -23.4),  # Waterfront Shop chimney
	]:
		HD2DSceneHelper.add_chimney_smoke(self, sm_pos, 1.0)
	for dec in [
		[Vector3(14.0, 0.05, -10.5), 4.8, "res://assets/textures/decal_grime_stain.png", 20.0, 0.68],
		[Vector3(18.5, 0.05, -13.5), 4.2, "res://assets/textures/decal_moss_ring.png", -40.0, 0.65],
		[Vector3(9.0, 0.05, -14.2), 4.4, "res://assets/textures/decal_fallen_leaves.png", 35.0, 0.78],
		[Vector3(-6.0, 0.05, -28.0), 5.6, "res://assets/textures/decal_moss_ring.png", 12.0, 0.68],
	]:
		HD2DSceneHelper.add_ground_decal(self, dec[0], dec[1], dec[2], dec[3], dec[4])
	if not _is_night:
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(14.5, 0.0, -11.5), 14.0, 3.0)
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(-6.0, 0.0, -25.0), 14.0, 3.2)
		HD2DSceneHelper.add_sunbeam_shaft(self, Vector3(-76.0, 0.0, -22.0), 14.0, 3.0)
	# Octopath Traveler II Canalbrine-style overhead festoon lantern strings across Port Avenue & Market!
	HD2DSceneHelper.add_lantern_string(self, Vector3(-84.0, 4.6, -29.0), Vector3(-68.0, 4.8, -22.0), 7, 0.95)
	HD2DSceneHelper.add_lantern_string(self, Vector3(-14.0, 4.8, -32.0), Vector3(2.0, 4.8, -26.0), 7, 1.0)
	HD2DSceneHelper.add_lantern_string(self, Vector3(16.0, 4.8, -36.0), Vector3(32.0, 4.8, -32.0), 6, 0.95)

	# =========================================================================
	# 3. INTERACTABLES, PHYSICAL EXITS, CANONICAL PORT NPCS & QUESTS
	# =========================================================================
	_spawn_custom(Vector3(-6.0, 0.08, -22.5), "灰水渡口石碑路标", "查看渡口石碑", _on_waypost, Color(0.45, 0.88, 1.0))
	_spawn_custom(Vector3(-15.5, 0.08, -34.5), "海港旅店客房", "在港边旅店歇息", _on_port_inn_rest, Color(1.0, 0.78, 0.42))
	_spawn_custom(Vector3(-89.0, 0.08, -22.0), "西去桤木谷官道", "沿河岸官道前往 桤木谷", func(): GameManager.travel_to("village", "east_dam"), Color(0.95, 0.84, 0.50))
	_spawn_custom(Vector3(78.0, 0.08, -52.0), "东北海岸石道", "沿海岸石道前往 圣多马主教城", func(): GameManager.travel_to("city", "west_gate"), Color(0.95, 0.84, 0.50))
	_spawn_custom(Vector3(14.0, 0.14, 3.5), "罗德的平底货船", "乘船逆流北上 桤木谷西暗码头", func(): GameManager.travel_to("village", "west_dock"), Color(0.42, 0.88, 0.96))

	# Salt Warehouse 5-Year Old Ledger (S3 沉河的盐船)
	_spawn_clue(Vector3(-28.0, 0.08, -11.5), "salt_ledger_spot", "盐仓五年前旧货单架", [], Color(0.96, 0.86, 0.48), _on_salt_warehouse_ledger)
	# Customs Tax Room (S7 Gavin's Report Letter — burn at night!)
	_spawn_clue(Vector3(-54.0, 1.48, -32.5), "customs_report_desk", "海关税官的举报信匣", [], Color(0.98, 0.56, 0.42), _on_customs_desk)
	# Lighthouse Hidden Loot Chest & Smuggler Boathouse Chest
	_spawn_loot_chest(Vector3(64.0, 1.45, 29.0), "旧灯塔下的铁箍木箱", _on_chest_lighthouse, 25.0)
	_spawn_loot_chest(Vector3(-31.0, 0.05, 45.5), "芦苇船坞的走私药箱", _on_chest_smuggler, -15.0)

	# Canonical Port NPCs!
	_spawn_npc(Vector3(24.0, 0.08, -35.8), "修灯老板科林", 0, [], "res://assets/sprites/npcs_port_quarry.png", _on_colin_talk)
	if not GameManager.world_flags.get("boss_gavin_defeated", false):
		_gavin_npc = _spawn_npc(Vector3(31.5, 0.08, -33.2), "断指师兄加文", 1, [], "res://assets/sprites/npcs_port_quarry.png", _on_gavin_talk)
	_spawn_npc(Vector3(12.2, 0.08, -7.2), "船老大罗德", 0, [], "res://assets/sprites/npcs_fringe.png", _on_roderick_port_talk)
	_spawn_npc(Vector3(-3.2, 0.08, -24.5), "渡口商贩", 2, [], "res://assets/sprites/npcs_town.png", _on_port_merchant_talk)
	_spawn_npc(Vector3(-21.5, 0.08, 41.2), "护矿兵遗属", 0, [], "res://assets/sprites/npcs_town.png", _on_family_talk)

	# In Stage 3 (封口反扑) or if Gavin wasn't stopped, enemy thugs patrol the South Peninsula at night!
	if _is_night or GameManager.world_stage >= 3:
		var e1 := CorruptedEnemy.new()
		e1.setup(CorruptedEnemy.EnemyType.STALKER, Vector3(32.0, 0.3, 36.0))
		add_child(e1)
		if GameManager.world_stage >= 3:
			var e2 := CorruptedEnemy.new()
			e2.setup(CorruptedEnemy.EnemyType.SENTINEL, Vector3(-44.0, 0.3, -18.0))
			add_child(e2)

	if _is_night:
		HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.2, -16.0), Vector3(64.0, 2.6, 36.0), Color(1.0, 0.86, 0.44), 75)
	else:
		HD2DSceneHelper.add_fireflies(self, Vector3(12.0, 3.0, 6.0), Vector3(68.0, 3.0, 42.0), Color(0.92, 0.95, 0.98), 28)

	# =========================================================================
	# 4. SPAWN PLAYER AT EXACT MATCHING ENTRY POINT
	# =========================================================================
	var spawn_pos := Vector3(-76.0, 0.35, -22.0)
	match spawn_id:
		"lamp_shop":
			spawn_pos = Vector3(24.0, 0.35, -31.8)
		"east_city":
			spawn_pos = Vector3(72.0, 0.35, -48.0)
		"inn_front":
			spawn_pos = Vector3(-15.0, 0.35, -31.0)
		"pier":
			spawn_pos = Vector3(14.0, 0.35, -7.2)
		_:
			spawn_pos = Vector3(-76.0, 0.35, -22.0)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_port")


# =============================================================================
# CANONICAL GREYWATER PORT QUESTS & DIALOGUES (M0-L, M5, S3, S4, S7, S10)
# =============================================================================
func _on_colin_talk() -> void:
	GameManager.start_quest_by_id("port_oil_ledger", false)
	if not GameManager.world_flags.get("colin_ledger_got", false):
		var can_hand_over: bool = bool(GameManager.world_flags.get("gavin_resolved", false)) or GameManager.selected_protagonist_id == "lyra" or GameManager.is_member_in_party("lyra")
		var intro := [
			"（老修灯匠捂着胸口干咳两声，指了指柜台后那只包铁账匣）这肺是被提纯硝油熏坏的老毛病，跟上游传的什么瘟疫八竿子打不着。",
			"修道院老院长巴尔多十一年前就开始向我进货了。要是主教城那帮人真敢说三年前的怪病是我的硝油招来的天谴，这本十一年硝油底账就是最硬的耳光。"
		]
		if can_hand_over:
			var cb_take := func():
				GameManager.world_flags["colin_ledger_got"] = true
				GameManager.world_flags["colin_protected"] = true
				GameManager.record_clue("colin_oil_ledger", "渡口十一年硝油底账原件")
				GameManager.update_quest("port_oil_ledger", "从科林手里取得十一年发往修道院的硝油底账原件，彻底击碎假神迹招天谴的栽赃。", "completed")
				if GameManager.has_quest("pov_lyra"):
					GameManager.update_quest("pov_lyra", "已稳住师父科林的修灯铺并带走十一年硝油底账。下一步可乘罗德货船北上桤木谷。", "")
				GameManager.start_dialogue("修灯老板科林", [
					"拿好这本底账。对了，你大师兄加文最近欠了赌债，听说他偷抄了硝油配方，还想写举报信去海关换赏银——你得替铺子盯紧他。"
				])
			var cb_ask_gavin := func():
				GameManager.start_quest_by_id("gavin_betrayal", false)
				GameManager.start_dialogue("修灯老板科林", ["加文这几天就在巷口晃悠。他要是真把举报信递进了西头海关，咱们铺子就全完了。"])
			GameManager.start_dialogue_with_choices("修灯老板科林", intro, [
				{"label": "接过十一年硝油底账原件", "callback": cb_take},
				{"label": "打听大师兄加文的近况", "callback": cb_ask_gavin},
				{"label": "您先歇着", "callback": Callable()}
			])
		else:
			GameManager.start_quest_by_id("gavin_betrayal", false)
			GameManager.start_dialogue("修灯老板科林", intro + [
				"我这铺子最近被大徒弟加文盯上了，他欠了一屁股赌债想举报我换赏银。你要真想要底账，先帮我把巷口加文那档子破事解决掉，或者把莱拉带过来。"
			])
	else:
		GameManager.start_dialogue("修灯老板科林", [
			"底账你收好。去桤木谷找罗德撑船最快，他船就停在南边木栈码头。"
		])


func _on_gavin_talk() -> void:
	GameManager.start_quest_by_id("gavin_betrayal", false)
	if GameManager.world_flags.get("gavin_resolved", false):
		GameManager.start_dialogue("断指师兄加文", ["行行行，配方和举报信的事我都扯平了，我这就收拾包袱滚去南边码头，再不烦科林铺子。"])
		return
	var cb_pay := func():
		if GameManager.spend_silver(35):
			GameManager.world_flags["gavin_resolved"] = true
			GameManager.add_item("oil_bomb", 2)
			GameManager.update_quest("gavin_betrayal", "替加文还清 35 银币赌债，他交还了偷抄的硝油配方并打消了举报念头，还留了两颗火油弹。", "completed")
			GameManager.start_dialogue("断指师兄加文", ["……算你够意思。配方还你，这两颗配好的火油弹也留给你防身。我这就离开渡口，不会再害师父。"])
	var cb_drive := func():
		if _gavin_boss_active:
			return
		_gavin_boss_active = true
		GameManager.world_flags["gavin_hostile"] = true
		if _gavin_npc and is_instance_valid(_gavin_npc):
			_gavin_npc.queue_free()
			_gavin_npc = null
		var boss := HumanoidBoss.new()
		boss.setup(HumanoidBoss.BossKind.GAVIN, Vector3(31.5, 0.35, -31.5), _cam, 16.0)
		boss.defeated.connect(_on_gavin_boss_defeated)
		add_child(boss)
		GameManager.toast_requested.emit("渡口区域 Boss 战：断指师兄加文亮出了炼金火油瓶！")
	GameManager.start_dialogue_with_choices("断指师兄加文", [
		"少拿师父压我！我在铺子里干了八年，手指头都烧断半截，欠赌场三十五枚银币他一分不肯借！把配方卖给海关税官又怎么了？"
	], [
		{"label": "替他还 35 银币赌债，买回配方息事宁人", "disabled": GameManager.silver_coins < 35, "callback": cb_pay},
		{"label": "强硬夺回配方（开战：小 Boss 断指加文）", "callback": cb_drive},
		{"label": "暂不动手（可趁深夜潜去西头海关烧掉举报信）", "callback": Callable()}
	])


func _on_gavin_boss_defeated(_boss_kind: int) -> void:
	_gavin_boss_active = false
	GameManager.world_flags["gavin_resolved"] = true
	GameManager.world_flags["boss_gavin_defeated"] = true
	GameManager.add_item("oil_bomb", 2)
	GameManager.add_silver(25)
	GameManager.update_quest("gavin_betrayal", "在修灯巷正面击败断指师兄加文，当场缴回偷抄的硝油配方抄本与两颗炼金火油弹。", "completed")
	AudioManager.play_bgm("bgm_port")
	GameManager.start_dialogue("断指师兄加文", [
		"（加文捂着肩膀退到墙角，怀里的配方抄本掉在石板上）够狠……算老子栽了！配方和火油弹全还你，我这就滚出灰水渡口！"
	])


func _on_customs_desk() -> void:
	if GameManager.world_flags.get("gavin_resolved", false):
		GameManager.start_dialogue("海关举报信匣", ["信匣里只剩些寻常商船报关单，没有关于科林修灯铺的举报信。"])
		return
	if _is_night:
		GameManager.world_flags["gavin_resolved"] = true
		GameManager.add_item("oil_bomb", 2)
		GameManager.update_quest("gavin_betrayal", "趁深夜守卫松懈潜入海关驿房，将加文递交的举报信和硝油配方抄本一并付之一炬。", "completed")
		GameManager.start_dialogue("海关举报信匣", [
			"夜深人静，税官早就回屋睡了。你在待审信匣最上面摸出加文按了血指印的举报信，借墙角油灯烧了个干净，顺手带走两瓶扣押的炼金火油。"
		])
	else:
		GameManager.start_dialogue("海关举报信匣", [
			"白天海关税吏盯着柜台不眨眼，贸然伸手翻信匣肯定要被拿人。等天黑再来或许有机会。"
		])


func _on_salt_warehouse_ledger() -> void:
	GameManager.start_quest_by_id("martha_husband", false)
	if not GameManager.world_flags.get("martha_husband_solved", false):
		GameManager.world_flags["martha_husband_solved"] = true
		GameManager.record_clue("salt_barge_manifest", "五年前沉船的真实货运底单")
		GameManager.update_quest("martha_husband", "在灰水渡口盐仓翻出五年前旧货单：玛莎亡夫当年根本没走私盐，而是因拒帮格雷格偷排上游白石矿渣毒灰遭灭口沉船。", "completed")
		GameManager.start_dialogue("五年前旧盐仓货单", [
			"你从落灰的旧账架最底层抽出五年前的船运存根：玛莎丈夫当年承运的根本不是私盐，而是格雷格从白石矿场低价收来的废石膏灰。",
			"存根批注写着：『船主查出灰袋毒死河鱼，拒不交货扬言报官，次夜沉船于浅湾。』格雷格拿这事捏了玛莎整整五年！"
		])
	else:
		GameManager.start_dialogue("五年前旧盐仓货单", ["货单抄本已经收好了，足以洗清玛莎亡夫的冤屈并彻底坐实格雷格的罪证。"])


func _on_roderick_port_talk() -> void:
	var cb_sail := func(): GameManager.travel_to("village", "west_dock")
	GameManager.start_dialogue_with_choices("船老大罗德", [
		"风向正好，我这平底货船随时能逆流撑回桤木谷西暗码头。要搭顺风船吗？"
	], [
		{"label": "乘船前往 桤木谷西暗码头", "callback": cb_sail},
		{"label": "我先在渡口转转", "callback": Callable()}
	])


func _on_port_merchant_talk() -> void:
	GameManager.start_quest_by_id("lead_silver_coins", false)
	if not GameManager.world_flags.get("lead_coin_proof", false):
		GameManager.world_flags["lead_coin_proof"] = true
		GameManager.record_clue("lead_silver_sample", "铅芯镀银假币与矿银押运单")
		GameManager.update_quest("lead_silver_coins", "从渡口商贩处收下咬出铅芯的假银币与押运签单，可去圣多马主教城捅给裁判官卡西乌斯赢取信任，或借此敲诈押运书记官。", "")
		GameManager.start_dialogue("渡口商贩", [
			"哎哟，你看这几枚刚从主教城押运队流出来的银币，一咬里头全是黑铅！",
			"这张签单上有押运书记官的暗印。听说审讯裁判官卡西乌斯大人最恨手底下人中饱私囊，你要是去圣多马主教城，不妨把这东西交给他。"
		])
	else:
		GameManager.start_dialogue("渡口商贩", ["假银币样本你拿去交给卡西乌斯大人准没错，顺着东北石道翻过海崖就能进圣多马主教城。"])


func _on_family_talk() -> void:
	if GameManager.clues_found.has("ossuary_wall") and not GameManager.world_flags.get("six_graves_returned", false):
		GameManager.world_flags["six_graves_returned"] = true
		GameManager.add_item("north_steel_blade", 1)
		GameManager.update_quest("six_graves", "将暗渠六名阵亡护矿兵的真相与遗物带回灰水渡口交给遗属，获赠旧制北境精钢直剑。", "completed")
		GameManager.start_dialogue("护矿兵遗属", [
			"（老妇人颤抖着接过你抄录的护矿队铁牌编号，眼泪瞬间掉下来）我就知道……他们不是逃兵！他们是被押进那个河谷封死在砖墙里的……",
			"这把北境精钢直剑是我儿子当年留在家里的旧刃，你拿着，替那六个孩子讨个公道！"
		])
	else:
		GameManager.start_dialogue("护矿兵遗属", [
			"三年前七个小伙子调去上游护矿，官府回话说他们全当了逃兵……连个衣冠冢都没让立。你要是在桤木谷或北林见到护矿队的旧铁牌，一定带个信回来。"
		])


func _on_waypost() -> void:
	GameManager.unlock_waypoint("port", "灰水渡口石碑")
	GameManager.start_dialogue("灰水渡口里程碑", [
		"西行河岸官道通往桤木谷，东北海岸石道通往圣多马主教城，南岸木栈桥通向芦苇船坞与旧灯塔。"
	])


func _on_port_inn_rest() -> void:
	var next_lbl := "白昼" if _is_night else "深夜"
	GameManager.start_dialogue_with_choices("海港旅店客房", ["海风凉得很，要在港边旅店歇一觉吗？"], [
		{"label": "歇到%s" % next_lbl, "callback": func(): GameManager.request_toggle_time_of_day("inn_front")},
		{"label": "先不歇息", "callback": Callable()}
	])


func _on_chest_lighthouse() -> void:
	GameManager.add_silver(45)
	GameManager.add_item("lime_tonic", 2)
	GameManager.start_dialogue("旧灯塔铁箍木箱", ["撬开灯塔石阶旁的铁箍木箱，里面放着 45 枚银币和两包清毒散。"])


func _on_chest_smuggler() -> void:
	GameManager.add_item("herb_salve", 2)
	GameManager.add_item("wormwood_flask", 2)
	GameManager.start_dialogue("芦苇船坞药箱", ["翻开船坞暗格，找到两包止血草药膏和两瓶苦艾提神酒。"])


func _build_coastal_perimeter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4041
	var trees := ["res://assets/models/tree_emerald.glb", "res://assets/models/tree_autumn.glb"]
	# North coastal highland bluffs & cliffs (framing backdrop naturally!)
	for cf in [
		[Vector3(-92.0, 0.0, -72.0), 12.0, 1.45], [Vector3(-56.0, 0.0, -78.0), -8.0, 1.40],
		[Vector3(-18.0, 0.0, -78.0), 6.0, 1.35], [Vector3(24.0, 0.0, -76.0), -10.0, 1.40],
		[Vector3(60.0, 0.0, -74.0), 15.0, 1.45], [Vector3(96.0, 0.0, -34.0), -78.0, 1.35],
		[Vector3(-106.0, 0.0, -48.0), 86.0, 1.45], [Vector3(-106.0, 0.0, 42.0), 92.0, 1.40],
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/cliff_bluff.glb", cf[0], cf[1], Vector3.ONE * cf[2])

	for rect in [
		Rect2(-120.0, -112.0, 220.0, 38.0),
		Rect2(-128.0, -72.0, 26.0, 42.0),
		Rect2(-122.0, 26.0, 74.0, 62.0),
		Rect2(-40.0, 66.0, 120.0, 34.0),
	]:
		for _i in range(28):
			var tx := rng.randf_range(rect.position.x, rect.end.x)
			var tz := rng.randf_range(rect.position.y, rect.end.y)
			if abs(tz + 22.0) < 6.0 and tx < -70.0:
				continue
			HD2DSceneHelper.spawn_glb(self, trees[rng.randi_range(0, 1)], Vector3(tx, 0.0, tz), rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(1.2, 1.75))

	for bp in [
		Vector3(54.0, 0.0, 18.0), Vector3(76.0, 1.4, 22.0), Vector3(78.0, 1.4, 44.0),
		Vector3(-42.0, 0.0, 32.0), Vector3(-68.0, 0.0, -14.0), Vector3(58.0, 0.0, -16.0),
		Vector3(2.5, 0.0, -9.5), Vector3(40.0, 0.0, -14.0), Vector3(-38.0, 0.0, -20.0),
	]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/boulder_cluster.glb", bp, rng.randf_range(0.0, 360.0), Vector3.ONE * rng.randf_range(0.85, 1.3))
	# Visible harbor seawall parapets & arched stone colonnades framing North Merchant Quarter!
	for wx in [-46.0, -34.0, -22.0, -10.0, 2.0, 14.0, 26.0, 38.0, 50.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_wall_seg.glb", Vector3(wx, 0.0, -52.0), 0.0, Vector3.ONE, Vector3(6.0, 2.4, 0.8))


func _scatter_port_foliage() -> void:
	var tuft_tex: Texture2D = load("res://assets/textures/grass_tuft.png")
	if tuft_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 8101
	for rect in [Rect2(-82.0, -48.0, 142.0, 40.0), Rect2(-52.0, 18.0, 110.0, 42.0)]:
		for _i in range(42):
			var gx := rng.randf_range(rect.position.x, rect.end.x)
			var gz := rng.randf_range(rect.position.y, rect.end.y)
			var sp := Sprite3D.new()
			sp.texture = tuft_tex
			sp.pixel_size = rng.randf_range(0.026, 0.036)
			sp.centered = false
			sp.offset = Vector2(-24, 0)
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.shaded = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.position = Vector3(gx, 0.02, gz)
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
	for i in range(_ships.size()):
		var s := _ships[i]
		if is_instance_valid(s):
			s.position.y = -0.52 + sin(_time * 1.5 + float(i) * 1.2) * 0.08
			s.rotation.z = sin(_time * 1.1 + float(i)) * 0.025
	for i in range(_lantern_lights.size()):
		var l := _lantern_lights[i]
		if is_instance_valid(l):
			l.light_energy = 2.9 + sin(_time * 4.0 + float(i) * 1.6) * 0.24
	if _beacon_light and is_instance_valid(_beacon_light):
		_beacon_light.light_energy = (6.0 if _is_night else 2.2) + sin(_time * 2.2) * 1.4
