extends Node3D
class_name EclipseSanctumZone

var _world_env: WorldEnvironment
var _boss: BossAurelion


func build_zone(player: PlayerController, cam: HD2DCamera) -> void:
	_world_env = HD2DSceneHelper.create_hd2d_environment(self, true)

	# --- 1. ANCIENT MOSSY TEMPLE FLAGSTONE BOSS ARENA (Crisp triplanar texel density!) ---
	# Outer mossy meadow & dark stone floor
	HD2DSceneHelper.add_ground_slab(self, "OuterStone", Vector3(44.0, 0.8, 44.0), Vector3(0.0, -0.45, 0.0), "res://assets/textures/grass_twilight.png", 0.22, true)

	# Center Ancient Mossy Ruin Flagstone Arena (world-space triplanar = zero stretching, matches sprite texel density!)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 13.8
	cyl.bottom_radius = 14.3
	cyl.height = 0.28
	cyl.radial_segments = 48
	var mat := HD2DSceneHelper.make_matte_texture_mat(
		"res://assets/textures/sanctum_floor.png",
		Vector3(0.16, 0.16, 0.16),
		"",
		0.0,
		true
	)
	cyl.material = mat
	disc.mesh = cyl
	disc.position = Vector3(0.0, 0.01, 0.0)
	add_child(disc)

	# Subtle weathered carved stone dais ring at the center of the ancient forest altar
	var dais := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 4.6
	dcyl.bottom_radius = 4.9
	dcyl.height = 0.06
	dcyl.radial_segments = 32
	var dmat := HD2DSceneHelper.make_matte_texture_mat("res://assets/textures/sanctum_floor.png", Vector3(0.22, 0.22, 0.22), "", 0.0, true)
	dmat.albedo_color = Color(0.78, 0.80, 0.76)
	dcyl.material = dmat
	dais.mesh = dcyl
	dais.position = Vector3(0.0, 0.16, 0.0)
	add_child(dais)

	# Stepped outer ancient stone ring curb around the Sanctum arena
	var outer_step := MeshInstance3D.new()
	var ocyl := CylinderMesh.new()
	ocyl.top_radius = 15.2
	ocyl.bottom_radius = 15.6
	ocyl.height = 0.16
	ocyl.radial_segments = 48
	ocyl.material = HD2DSceneHelper.make_matte_texture_mat("res://assets/textures/stone_brick.png", Vector3(0.35, 0.35, 0.35), "", 0.0, true)
	outer_step.mesh = ocyl
	outer_step.position = Vector3(0.0, -0.05, 0.0)
	add_child(outer_step)

	# Mossy grass tufts & bushes peeking along the ruined outer arena perimeter
	var tuft_tex: Texture2D = load("res://assets/textures/grass_tuft.png")
	if tuft_tex:
		for k in range(28):
			var ang := k * (TAU / 28.0) + 0.1
			var sp := Sprite3D.new()
			sp.texture = tuft_tex
			sp.pixel_size = 0.032
			sp.centered = false
			sp.offset = Vector2(-24, 0)
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.shaded = true
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.position = Vector3(cos(ang) * 13.3, 0.14, sin(ang) * 13.3)
			add_child(sp)

	# Invisible circular arena perimeter bounds
	for k in range(16):
		var ang := k * (TAU / 16.0)
		var pos := Vector3(cos(ang) * 14.6, 2.0, sin(ang) * 14.6)
		var wall := StaticBody3D.new()
		wall.position = pos
		wall.rotation.y = -ang
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.2, 4.5, 6.2)
		col.shape = box
		wall.add_child(col)
		add_child(wall)

	# --- 2. ANCIENT RUIN PILLARS, TORCH LANTERNS & CURVED-LEAF TWILIGHT TREES ---
	for k in range(12):
		var ang := k * (TAU / 12.0) + 0.14
		var pr := 14.2
		var ppos := Vector3(cos(ang) * pr, 0.0, sin(ang) * pr)
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/ruin_pillar.glb", ppos, rad_to_deg(-ang), Vector3.ONE * 1.15, Vector3(1.2, 5.2, 1.2))
		# Alternating warm amber & astral cyan lights around the colonnade for rich bokeh!
		var lcol := Color(1.0, 0.74, 0.34) if k % 2 == 0 else Color(0.32, 0.90, 1.0)
		HD2DSceneHelper.add_warm_lantern_light(self, ppos + Vector3(0.0, 3.6, 0.0), lcol, 3.2, 12.0)

	# Atmospheric outer forest ring of curved-leaf trees looming in the mist!
	for k in range(14):
		var ang := k * (TAU / 14.0)
		var tr := 18.5 + (k % 2) * 2.2
		var tpos := Vector3(cos(ang) * tr, 0.0, sin(ang) * tr)
		var tmodel := "res://assets/models/tree_emerald.glb" if k % 3 != 0 else "res://assets/models/tree_blossom.glb"
		HD2DSceneHelper.spawn_glb(self, tmodel, tpos, randf() * 360.0, Vector3.ONE * 1.35)

	# 4th Astral Brazier on the southwest Sanctum entry (healing mid-fight option!)
	var brazier := WorldInteractable.new()
	brazier.position = Vector3(-6.4, 0.14, 8.2)
	brazier.add_to_group("interactables")
	add_child(brazier)
	brazier.setup_brazier("sanctum_entry", false)

	# Return Moon-Gate Portal at South Edge
	var portal := WorldInteractable.new()
	portal.position = Vector3(0.0, 0.05, 13.0)
	portal.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	portal.add_to_group("interactables")
	add_child(portal)
	portal.setup_portal("village", "桤木谷", "from_sanctum")

	# Ambient rising cyan-gold astral sparks across the boss arena!
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, 0.0), Vector3(13.0, 3.2, 13.0), Color(0.42, 0.94, 1.0), 75)
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 1.8, 0.0), Vector3(11.0, 2.0, 11.0), Color(1.0, 0.84, 0.42), 36)

	# --- 3. SPAWN COLOSSAL REAL-TIME BOSS: AURELION, THE ECLIPSE WARDEN ---
	if not GameManager.boss_defeated:
		_boss = BossAurelion.new()
		_boss.position = Vector3(-3.6, 0.2, -1.6)
		_boss.camera_ref = cam
		add_child(_boss)
		GameManager.set_objective("击倒失控的青铜鹿像！按 [Shift] 冲刺闪避，用 [J] 挥剑与 [K] 烈焰环反击。")

	# Position Lyra facing Aurelion in classic dramatic HD-2D boss composition!
	player.global_position = Vector3(3.8, 0.3, 2.2)
	player.facing_dir = Vector3(-1.0, 0.0, 0.0)
	player.velocity = Vector3.ZERO
	cam.set_target(player, _boss, 0.48 if _boss else 0.0)
	AudioManager.play_bgm("bgm_boss_p1" if _boss != null else "bgm_sanctum")

	if not GameManager.game_state_changed.is_connected(_on_game_state):
		GameManager.game_state_changed.connect(_on_game_state)


func _on_game_state(state: String) -> void:
	if state == "victory" and _world_env and _world_env.environment:
		# Transform the Eclipse Sanctum into radiant golden dawn!
		var env := _world_env.environment
		var tw := create_tween().set_parallel(true)
		tw.tween_property(env, "fog_light_color", Color(0.55, 0.42, 0.28), 2.5)
		tw.tween_property(env, "ambient_light_color", Color(0.65, 0.54, 0.38), 2.5)
		tw.tween_property(env, "ambient_light_energy", 1.1, 2.5)
