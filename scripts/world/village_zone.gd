extends Node3D
class_name AldervaleVillageZone

var _waterwheel: Node3D
var _lantern_lights: Array[OmniLight3D] = []
var _time: float = 0.0


func build_zone(player: PlayerController, cam: HD2DCamera) -> void:
	HD2DSceneHelper.create_hd2d_environment(self, false)

	# --- 1. TERRAIN & TWILIGHT RIVER ---
	# Outer lush organic twilight meadow grass base (South & North banks)
	HD2DSceneHelper.add_ground_slab(self, "SouthGrass", Vector3(46.0, 0.8, 17.0), Vector3(0.0, -0.4, 13.0), "res://assets/textures/grass_twilight.png", 0.22, true)
	HD2DSceneHelper.add_ground_slab(self, "NorthGrass", Vector3(46.0, 0.8, 22.0), Vector3(0.0, -0.4, -12.5), "res://assets/textures/grass_twilight.png", 0.22, true)

	# Fine-grained Cobblestone Town Plaza (South bank) & Path to Moon-Gate (North bank)
	HD2DSceneHelper.add_ground_slab(self, "TownPlaza", Vector3(17.5, 0.14, 11.4), Vector3(0.0, 0.01, 10.5), "res://assets/textures/cobblestone.png", 0.34, false)
	HD2DSceneHelper.add_ground_slab(self, "NorthPath", Vector3(6.4, 0.14, 16.5), Vector3(0.0, 0.01, -10.0), "res://assets/textures/cobblestone.png", 0.34, false)

	# 3D Carved Stone Curbs, South Entry Steps & Irregular Stepping Stones bridging Plaza -> Meadow!
	# Left & Right south plaza curbs (framing a welcoming central stone stairway!)
	HD2DSceneHelper.add_ground_slab(self, "CurbSouthL", Vector3(6.6, 0.24, 0.55), Vector3(-5.6, 0.05, 16.2), "res://assets/textures/stone_brick.png", 0.55, false)
	HD2DSceneHelper.add_ground_slab(self, "CurbSouthR", Vector3(6.6, 0.24, 0.55), Vector3(5.6, 0.05, 16.2), "res://assets/textures/stone_brick.png", 0.55, false)
	HD2DSceneHelper.add_ground_slab(self, "CurbWest", Vector3(0.55, 0.24, 11.8), Vector3(-8.85, 0.05, 10.5), "res://assets/textures/stone_brick.png", 0.55, false)
	HD2DSceneHelper.add_ground_slab(self, "CurbEast", Vector3(0.55, 0.24, 11.8), Vector3(8.85, 0.05, 10.5), "res://assets/textures/stone_brick.png", 0.55, false)
	# Central south stone entry landing + scattered natural stepping stones into the grass!
	HD2DSceneHelper.add_ground_slab(self, "SouthStep1", Vector3(4.6, 0.12, 1.0), Vector3(0.0, 0.01, 16.6), "res://assets/textures/cobblestone.png", 0.38, false)
	var step_stones := [
		Vector3(-0.9, 0.005, 17.8), Vector3(0.8, 0.005, 18.2),
		Vector3(-0.3, 0.005, 19.3), Vector3(1.4, 0.005, 19.8),
		Vector3(-2.6, 0.005, 17.4), Vector3(2.8, 0.005, 17.5),
	]
	for si in range(step_stones.size()):
		HD2DSceneHelper.add_ground_slab(self, "StepStone_%d" % si, Vector3(1.15, 0.08, 0.85), step_stones[si], "res://assets/textures/cobblestone.png", 0.45, false)

	# 3D Pixel-Art Grass & Wildflower Tuft Cards across the meadow foreground & banks (true HD-2D depth!)
	_scatter_grass_tufts()

	# Wooden Riverside Deck near the Waterwheel (for wooden footsteps!)
	HD2DSceneHelper.add_ground_slab(self, "WoodDeck", Vector3(5.6, 0.16, 4.4), Vector3(9.2, 0.02, 6.2), "res://assets/textures/wood_planks.png", 0.55, false)

	# Stone river embankments (North & South edges of river channel z = -1.5 .. 4.5)
	HD2DSceneHelper.add_ground_slab(self, "BankSouth", Vector3(46.0, 1.3, 0.9), Vector3(0.0, -0.45, 4.6), "res://assets/textures/stone_brick.png", 0.55, false)
	HD2DSceneHelper.add_ground_slab(self, "BankNorth", Vector3(46.0, 1.3, 0.9), Vector3(0.0, -0.45, -1.6), "res://assets/textures/stone_brick.png", 0.55, false)
	# Solid river channel barriers flush with embankments & bridge parapets so player can NEVER fall into river!
	HD2DSceneHelper.add_ground_slab(self, "RiverBed", Vector3(46.0, 0.6, 7.2), Vector3(0.0, -1.25, 1.5), "res://assets/textures/cobblestone.png", 0.4, true)
	# Left & Right bank river walls extending from x = ±1.75 out to ±24 and z = -2.2 .. 5.2 (zero gap!)
	_add_invisible_wall(Vector3(-13.0, 1.2, 1.5), Vector3(22.5, 4.0, 7.4))
	_add_invisible_wall(Vector3(13.0, 1.2, 1.5), Vector3(22.5, 4.0, 7.4))
	# Stone Bridge side parapet guardrails along x = ±1.78 spanning the full bridge length
	_add_invisible_wall(Vector3(-1.82, 1.2, 1.5), Vector3(0.45, 3.0, 10.2))
	_add_invisible_wall(Vector3(1.82, 1.2, 1.5), Vector3(0.45, 3.0, 10.2))
	# Outer world bounds
	_add_invisible_wall(Vector3(0.0, 2.0, 21.0), Vector3(46.0, 4.0, 1.0))
	_add_invisible_wall(Vector3(0.0, 2.0, -23.0), Vector3(46.0, 4.0, 1.0))
	_add_invisible_wall(Vector3(-22.0, 2.0, 0.0), Vector3(1.0, 4.0, 46.0))
	_add_invisible_wall(Vector3(22.0, 2.0, 0.0), Vector3(1.0, 4.0, 46.0))

	# Animated Pixel-Sparkle Twilight River Water Shader
	var river := MeshInstance3D.new()
	var rmesh := PlaneMesh.new()
	rmesh.size = Vector2(48.0, 6.2)
	var rmat := ShaderMaterial.new()
	rmat.shader = load("res://shaders/hd2d_water.gdshader")
	rmesh.material = rmat
	river.mesh = rmesh
	river.position = Vector3(0.0, -0.52, 1.5)
	add_child(river)

	# --- 2. ICONIC 3D BLENDER ARCHITECTURE & PROPS ---
	# Arched Stone Bridge spanning the river (rotated 90 deg so span runs along Z!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/stone_bridge.glb", Vector3(0.0, -0.20, 1.5), 90.0, Vector3(1.05, 1.0, 1.1))
	# Smooth lip-free arched bridge ramps: two ramps meeting flush at apex (z=1.5, y=0.52) and buried flush at ground ends!
	_add_bridge_ramp(Vector3(0.0, 0.09, 4.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(6.2))
	_add_bridge_ramp(Vector3(0.0, 0.09, -1.05), Vector3(3.5, 0.30, 5.3), deg_to_rad(-6.2))

	# Spinning Wooden Waterwheel by the East Mill Cottage!
	_waterwheel = HD2DSceneHelper.spawn_glb(self, "res://assets/models/waterwheel.glb", Vector3(7.4, 0.9, 2.1), 90.0, Vector3.ONE)

	# Half-Timbered Fantasy Houses with Dark Eaves & Warm Glowing Windows (tightly framing the twilight plaza!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-9.6, 0.0, 6.8), 16.0, Vector3.ONE, Vector3(5.6, 5.0, 4.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_tavern.glb", Vector3(10.2, 0.0, 7.2), -18.0, Vector3.ONE, Vector3(6.6, 5.5, 4.8))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(-10.2, 0.0, -5.8), 20.0, Vector3(0.95, 0.95, 0.95), Vector3(5.4, 5.0, 4.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/house_cottage.glb", Vector3(10.0, 0.0, -5.6), -22.0, Vector3(0.95, 0.95, 0.95), Vector3(5.4, 5.0, 4.2))

	# Warm window spill lights onto the cobblestone plaza!
	_add_flicker_light(Vector3(-9.2, 2.4, 10.2), Color(1.0, 0.72, 0.34), 3.4, 11.5)
	_add_flicker_light(Vector3(9.8, 2.5, 11.4), Color(1.0, 0.70, 0.32), 3.6, 12.0)
	_add_flicker_light(Vector3(-9.5, 2.4, -3.5), Color(1.0, 0.72, 0.34), 2.8, 10.0)
	_add_flicker_light(Vector3(9.4, 2.4, -3.2), Color(1.0, 0.72, 0.34), 2.8, 10.0)

	# Town Plaza Centerpiece Fountain (warm/cyan water sparkle!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/fountain.glb", Vector3(0.0, 0.06, 11.0), 0.0, Vector3.ONE, Vector3(3.6, 2.2, 3.6))
	HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.2, 11.0), Color(0.45, 0.88, 1.0), 2.8, 9.5)

	# True 3D Market Stalls (look great from every orbit angle!)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(-6.2, 0.06, 11.8), 22.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/market_stall.glb", Vector3(6.2, 0.06, 12.0), -20.0, Vector3.ONE, Vector3(2.8, 2.5, 1.4))

	# Street Lanterns lining the plaza, bridgeheads, and north path
	var lantern_spots := [
		Vector3(-4.2, 0.06, 6.2), Vector3(4.2, 0.06, 6.2),
		Vector3(-4.6, 0.06, 14.5), Vector3(4.6, 0.06, 14.5),
		Vector3(-3.8, 0.06, -3.2), Vector3(3.8, 0.06, -3.2),
		Vector3(-4.2, 0.06, -11.5), Vector3(4.2, 0.06, -11.5),
	]
	for idx in range(lantern_spots.size()):
		var lp: Vector3 = lantern_spots[idx]
		var rot_y := 0.0 if lp.x < 0.0 else 180.0
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/street_lantern.glb", lp, rot_y, Vector3.ONE)
		_add_flicker_light(lp + Vector3(0.0, 2.8, 0.0), Color(1.0, 0.76, 0.36), 3.0, 10.5)

	# --- 3. OCTOPATH-STYLE CURVED-LEAF 3D TREES & BUSHES ---
	var trees := [
		["res://assets/models/tree_autumn.glb", Vector3(-10.8, 0.0, 12.6), 15.0, 1.15],
		["res://assets/models/tree_blossom.glb", Vector3(10.8, 0.0, 12.8), -30.0, 1.12],
		["res://assets/models/tree_emerald.glb", Vector3(-14.2, 0.0, 4.8), 40.0, 1.22],
		["res://assets/models/tree_autumn.glb", Vector3(14.2, 0.0, 4.2), -12.0, 1.15],
		["res://assets/models/tree_emerald.glb", Vector3(-6.4, 0.0, -4.6), 25.0, 1.18],
		["res://assets/models/tree_autumn.glb", Vector3(6.4, 0.0, -4.6), -35.0, 1.18],
		["res://assets/models/tree_emerald.glb", Vector3(-8.0, 0.0, -10.8), 25.0, 1.25],
		["res://assets/models/tree_blossom.glb", Vector3(8.2, 0.0, -10.2), -45.0, 1.18],
		["res://assets/models/tree_autumn.glb", Vector3(-13.2, 0.0, -14.8), 10.0, 1.30],
		["res://assets/models/tree_emerald.glb", Vector3(13.0, 0.0, -15.2), 60.0, 1.30],
		["res://assets/models/tree_emerald.glb", Vector3(-6.8, 0.0, -17.8), 0.0, 1.15],
		["res://assets/models/tree_autumn.glb", Vector3(6.8, 0.0, -17.8), 35.0, 1.15],
	]
	for t in trees:
		HD2DSceneHelper.spawn_glb(self, t[0], t[1], t[2], Vector3.ONE * float(t[3]), Vector3(0.9, 3.0, 0.9))

	var bush_spots := [
		Vector3(-5.2, 0.0, 7.6), Vector3(5.3, 0.0, 7.8),
		Vector3(-7.6, 0.0, 14.2), Vector3(7.8, 0.0, 14.0),
		Vector3(-5.4, 0.0, -6.2), Vector3(5.6, 0.0, -6.4),
		Vector3(-5.2, 0.0, -14.6), Vector3(5.2, 0.0, -14.6),
	]
	for bp in bush_spots:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/bush_cluster.glb", bp, randf() * 360.0, Vector3.ONE * 1.1)

	# --- 4. FANTASY NPCs, ASTRAL BRAZIERS & MOON-GATE PORTAL ---
	_spawn_npc(Vector3(-3.4, 0.08, 12.6), "奥林长老", 0, [
		"莱拉，你的星灯在空蚀的暮色下依然炽亮如初啊。",
		"桤木谷里有三座星火盆已经熄灭。靠近按 [E] 或释放提灯星爆 [K] 即可将它们重燃！",
		"准备好后，穿过北面的拱形石桥与密林，踏入月门直面「蚀月古卫·奥瑞利安」吧。"
	])
	_spawn_npc(Vector3(2.8, 0.08, 5.8), "维尔队长", 1, [
		"小心点，提灯守望者。桥北的幽语林里已经有空蚀潜行者在游荡了。",
		"用 [J / 左键] 打出三段星刃连斩积攒星光，看准红圈预警按 [空格] 瞬步闪避！",
		"对了，随时按 [Q] 可以切换 3D 视角角度，仔细观察整座河畔小镇。"
	])
	_spawn_npc(Vector3(3.6, 0.08, 12.4), "学者瑟拉", 2, [
		"每一座重燃的星火盆不仅能治愈伤势，还能削弱圣殿中奥瑞利安的护甲。",
		"攒够 35 点星光后，按 [K] 释放提灯星爆，可以震晕周围敌人并一举点燃火盆。"
	])

	# 3 Astral Braziers in Aldervale
	_spawn_brazier(Vector3(-7.8, 0.08, 13.8), "village_west")
	_spawn_brazier(Vector3(8.0, 0.08, 6.2), "village_dock")
	_spawn_brazier(Vector3(4.8, 0.08, -14.0), "grove_north")

	# Grand Glowing Moon-Gate Portal at North Grove Clearing!
	var portal := WorldInteractable.new()
	portal.position = Vector3(0.0, 0.05, -18.2)
	portal.add_to_group("interactables")
	add_child(portal)
	portal.setup_portal("sanctum", "沉渊星殿")

	# --- 5. REAL-TIME PATROLLING ENEMIES IN NORTH GROVE ---
	var e1 := CorruptedEnemy.new()
	e1.setup(CorruptedEnemy.EnemyType.STALKER, Vector3(-3.6, 0.3, -8.5))
	add_child(e1)

	var e2 := CorruptedEnemy.new()
	e2.setup(CorruptedEnemy.EnemyType.SENTINEL, Vector3(3.8, 0.3, -12.0))
	add_child(e2)

	# Floating golden fireflies across the twilight river & village!
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.2, 4.0), Vector3(18.0, 2.5, 18.0), Color(1.0, 0.88, 0.45), 65)
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, -12.0), Vector3(14.0, 2.5, 10.0), Color(0.45, 0.94, 1.0), 42)

	# Place Lyra cleanly in South Aldervale Town Plaza facing the Fountain & Bridge!
	player.global_position = Vector3(0.0, 0.3, 14.8)
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_village")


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


func _spawn_npc(pos: Vector3, npc_name: String, frame_idx: int, lines: Array[String]) -> void:
	var n := WorldInteractable.new()
	n.position = pos
	n.add_to_group("interactables")
	add_child(n)
	n.setup_npc(npc_name, frame_idx, lines)


func _spawn_brazier(pos: Vector3, bid: String) -> void:
	var b := WorldInteractable.new()
	b.position = pos
	b.add_to_group("interactables")
	add_child(b)
	b.setup_brazier(bid, false)


func _scatter_grass_tufts() -> void:
	var tuft_tex: Texture2D = load("res://assets/textures/grass_tuft.png")
	if tuft_tex == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	# Foreground south meadow & plaza edges + north grove edges
	var zones := [
		Rect2(-12.5, 16.5, 25.0, 4.2),
		Rect2(-14.0, 6.0, 4.6, 11.0),
		Rect2(9.4, 6.0, 4.6, 11.0),
		Rect2(-12.0, -16.0, 8.2, 13.0),
		Rect2(3.8, -16.0, 8.2, 13.0),
	]
	for rect in zones:
		var n := 22 if rect.size.x > 15.0 else 12
		for _i in range(n):
			var gx := rng.randf_range(rect.position.x, rect.end.x)
			var gz := rng.randf_range(rect.position.y, rect.end.y)
			if abs(gx) < 2.6 and gz > 15.8 and gz < 17.4:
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
	for i in range(_lantern_lights.size()):
		var l := _lantern_lights[i]
		if is_instance_valid(l):
			l.light_energy = 3.0 + sin(_time * 4.2 + float(i) * 1.7) * 0.25
