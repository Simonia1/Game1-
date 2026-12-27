extends CharacterBody3D
class_name PlayerController

const MOVE_SPEED := 6.6
const DASH_SPEED := 17.5
const DASH_DURATION := 0.21
const DASH_COOLDOWN := 0.72
const FLARE_COST := 35.0
const GRAVITY := 24.0

var walk_tex: Texture2D
var combat_tex: Texture2D
var sprite: Sprite3D
var lantern_light: OmniLight3D
var camera_ref: HD2DCamera

var facing_dir: Vector3 = Vector3(0.0, 0.0, 1.0)
var _walk_row: int = 0  # 0=down, 1=left, 2=right, 3=up
var _anim_timer: float = 0.0
var _anim_frame: int = 0
var _step_timer: float = 0.0

# Combat states
var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _ghost_timer: float = 0.0

var _attack_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _flare_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hit_flash_timer: float = 0.0

var _nearest_interactable: WorldInteractable = null
var _interact_cd: float = 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1
	GameManager.dialogue_ended.connect(func(): _interact_cd = 0.28)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.4
	col.shape = cap
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	walk_tex = load("res://assets/sprites/lyra_walk.png")
	combat_tex = load("res://assets/sprites/lyra_combat.png")

	sprite = Sprite3D.new()
	sprite.texture = walk_tex
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame = 0
	sprite.pixel_size = 0.044
	sprite.centered = false
	sprite.offset = Vector2(-24, 0)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(sprite)

	# Lyra's personal gentle warm Astral Lantern light (offset forward-right so it warms ground without blowing out her sprite!)
	lantern_light = OmniLight3D.new()
	lantern_light.position = Vector3(0.45, 0.95, 1.05)
	lantern_light.light_color = Color(1.0, 0.78, 0.42)
	lantern_light.light_energy = 1.05
	lantern_light.omni_range = 7.5
	lantern_light.omni_attenuation = 1.6
	add_child(lantern_light)
	apply_character(GameManager.selected_protagonist_id)


func apply_character(pid: String) -> void:
	var cd := GameManager.get_character_data(pid)
	var wpath := str(cd.get("walk_sheet", "res://assets/sprites/lyra_walk.png"))
	var cpath := str(cd.get("combat_sheet", "res://assets/sprites/lyra_combat.png"))
	if ResourceLoader.exists(wpath):
		walk_tex = load(wpath)
	else:
		walk_tex = load("res://assets/sprites/lyra_walk.png")
	if ResourceLoader.exists(cpath):
		combat_tex = load(cpath)
	else:
		combat_tex = load("res://assets/sprites/lyra_combat.png")
	if sprite:
		sprite.texture = walk_tex
		sprite.hframes = 4
		sprite.vframes = 4
		sprite.offset = Vector2(-24, 0)
		sprite.frame = _walk_row * 4
	if lantern_light and cd.has("lantern_color"):
		var lc: Array = cd["lantern_color"]
		if lc.size() >= 3:
			lantern_light.light_color = Color(float(lc[0]), float(lc[1]), float(lc[2]))


func _physics_process(delta: float) -> void:
	if not GameManager.game_started or GameManager.game_over:
		return

	_dash_cd = max(0.0, _dash_cd - delta)
	_invuln_timer = max(0.0, _invuln_timer - delta)
	_combo_reset_timer = max(0.0, _combo_reset_timer - delta)
	_interact_cd = max(0.0, _interact_cd - delta)
	if _combo_reset_timer <= 0.0:
		_combo_step = 0

	# Passive gentle Starlight trickle
	GameManager.add_starlight(delta * 2.2)

	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		sprite.modulate = Color(1.8, 0.55, 0.55) if _hit_flash_timer > 0.0 else Color.WHITE

	# Soft lantern flicker at night / underground / sanctum ONLY (never blow out faces in daylight!)
	var dark_zone := GameManager.is_night or GameManager.current_zone == "sewer" or GameManager.current_zone == "sanctum"
	lantern_light.visible = dark_zone
	if dark_zone:
		lantern_light.light_energy = 0.95 + sin(Time.get_ticks_msec() * 0.008) * 0.12

	if GameManager.dialogue_active or GameManager.menu_open:
		velocity.x = 0.0
		velocity.z = 0.0
		_apply_gravity_and_move(delta)
		_set_walk_sprite(_walk_row, 0)
		return

	_update_interactables()

	if Input.is_action_just_pressed("toggle_camera") and camera_ref:
		camera_ref.cycle_orbit_angle()
		AudioManager.play_sfx("ui_blip", -6.0)

	if Input.is_action_just_pressed("interact") and _interact_cd <= 0.0 and _nearest_interactable:
		_interact_cd = 0.25
		_nearest_interactable.interact()
		return

	# Active Lantern Flare cast state
	if _flare_timer > 0.0:
		_flare_timer -= delta
		var progress := 1.0 - (_flare_timer / 0.46)
		_set_combat_sprite(1, clampi(int(progress * 4.0), 0, 3))
		velocity.x = lerp(velocity.x, 0.0, delta * 12.0)
		velocity.z = lerp(velocity.z, 0.0, delta * 12.0)
		_apply_gravity_and_move(delta)
		return

	# Active Dash state (invincible Astral Blink!)
	if _is_dashing:
		_dash_timer -= delta
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_spawn_dash_ghost()
			_ghost_timer = 0.045
		velocity.x = _dash_dir.x * DASH_SPEED
		velocity.z = _dash_dir.z * DASH_SPEED
		_apply_gravity_and_move(delta)
		if _dash_timer <= 0.0:
			_is_dashing = false
		return

	# Read movement vector relative to XZ world
	var inp := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if inp.length() > 0.05:
		inp = inp.normalized()
		facing_dir = Vector3(inp.x, 0.0, inp.y)
		if abs(inp.x) > abs(inp.y) * 0.9:
			_walk_row = 2 if inp.x > 0.0 else 1
		else:
			_walk_row = 0 if inp.y > 0.0 else 3

	# Trigger Astral Blink Dash
	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		_start_dash(inp)
		return

	# Trigger Lantern Flare Spell (AoE Starlight Nova!)
	if Input.is_action_just_pressed("lantern_flare") and _attack_timer <= 0.0:
		if GameManager.consume_starlight(FLARE_COST):
			_perform_lantern_flare()
			return
		else:
			GameManager.toast_requested.emit("灵力不足（需要 35）—— 挥剑命中或点燃古灯台恢复")

	# Trigger 3-Hit Arcane Blade Combo
	if Input.is_action_just_pressed("attack") and _attack_timer <= 0.06:
		_perform_blade_attack()

	# Active melee slash state
	if _attack_timer > 0.0:
		_attack_timer -= delta
		var dur := 0.24 if _combo_step < 3 else 0.30
		var prog := clampf(1.0 - (_attack_timer / dur), 0.0, 0.99)
		_set_combat_sprite(0, clampi(int(prog * 4.0), 0, 3))
		velocity.x = lerp(velocity.x, facing_dir.x * 1.8, delta * 14.0)
		velocity.z = lerp(velocity.z, facing_dir.z * 1.8, delta * 14.0)
		_apply_gravity_and_move(delta)
		return

	# Normal 8-direction movement
	if inp.length() > 0.05:
		velocity.x = lerp(velocity.x, inp.x * MOVE_SPEED, delta * 14.0)
		velocity.z = lerp(velocity.z, inp.y * MOVE_SPEED, delta * 14.0)
		_anim_timer += delta * 8.5
		_anim_frame = int(_anim_timer) % 4
		_set_walk_sprite(_walk_row, _anim_frame)

		_step_timer -= delta
		if _step_timer <= 0.0:
			AudioManager.play_footstep(_detect_surface())
			_step_timer = 0.31
	else:
		velocity.x = lerp(velocity.x, 0.0, delta * 16.0)
		velocity.z = lerp(velocity.z, 0.0, delta * 16.0)
		_anim_frame = 0
		_step_timer = 0.08
		_set_walk_sprite(_walk_row, 0)

	_apply_gravity_and_move(delta)


func _apply_gravity_and_move(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	# Safety rescue: never let player stay trapped below ground or in deep water
	var rescue_y := -3.4 if GameManager.current_zone == "quarry" else -0.55
	if global_position.y < rescue_y:
		match GameManager.current_zone:
			"village":
				var safe_z := 6.0 if global_position.z >= 1.5 else -2.8
				global_position = Vector3(clampf(global_position.x, -78.0, 78.0), 0.35, safe_z)
			"sewer":
				global_position = Vector3(-19.5, 0.35, 13.8)
			"port":
				global_position = Vector3(-6.0, 0.4, -18.0)
			"quarry":
				global_position = Vector3(26.0, 0.4, 34.0)
			"city":
				global_position = Vector3(-34.0, 0.4, 18.0)
			_:
				global_position = Vector3(0.0, 0.35, 6.0)
		velocity = Vector3.ZERO


func _set_walk_sprite(row: int, col: int) -> void:
	if sprite.texture != walk_tex:
		sprite.texture = walk_tex
		sprite.hframes = 4
		sprite.vframes = 4
		sprite.offset = Vector2(-24, 0)
	sprite.flip_h = false
	sprite.frame = row * 4 + col


func _set_combat_sprite(row: int, col: int) -> void:
	if sprite.texture != combat_tex:
		sprite.texture = combat_tex
		sprite.hframes = 4
		sprite.vframes = 2
		sprite.offset = Vector2(-32, 0)
	sprite.flip_h = facing_dir.x < -0.15
	sprite.frame = row * 4 + col


func _start_dash(inp: Vector2) -> void:
	_is_dashing = true
	_dash_timer = DASH_DURATION
	_dash_cd = DASH_COOLDOWN
	_invuln_timer = DASH_DURATION + 0.14
	_dash_dir = Vector3(inp.x, 0.0, inp.y).normalized() if inp.length() > 0.05 else facing_dir.normalized()
	_ghost_timer = 0.0
	AudioManager.play_sfx("dash", -3.0)
	if camera_ref:
		camera_ref.add_shake(0.14)


func _spawn_dash_ghost() -> void:
	var g := Sprite3D.new()
	g.texture = sprite.texture
	g.hframes = sprite.hframes
	g.vframes = sprite.vframes
	g.frame = sprite.frame
	g.flip_h = sprite.flip_h
	g.pixel_size = sprite.pixel_size
	g.centered = sprite.centered
	g.offset = sprite.offset
	g.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.modulate = Color(0.45, 0.92, 1.0, 0.65)
	get_parent().add_child(g)
	g.global_position = global_position + Vector3(0.0, 0.02, 0.0)

	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.28)
	tw.tween_callback(g.queue_free)


func _perform_blade_attack() -> void:
	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 0.85
	_attack_timer = 0.24 if _combo_step < 3 else 0.30
	AudioManager.play_sfx("slash%d" % _combo_step, -2.5)

	var base_atk := GameManager.get_active_atk()
	var dmg := base_atk if _combo_step == 1 else (int(base_atk * 1.35) if _combo_step == 2 else int(base_atk * 2.1))
	var is_crit := _combo_step == 3
	var strike_pos := global_position + facing_dir.normalized() * 1.45 + Vector3(0.0, 0.85, 0.0)
	var hit_radius := 2.25 if _combo_step < 3 else 2.85

	_spawn_slash_arc(strike_pos, _combo_step)

	var hit_any := false
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var dist := (node as Node3D).global_position.distance_to(strike_pos)
		var extra_r := 1.4 if node.has_method("is_boss_unit") else 0.3
		if dist <= hit_radius + extra_r and node.has_method("take_damage"):
			var kb: Vector3 = ((node as Node3D).global_position - global_position).normalized() * (6.5 if is_crit else 3.8)
			node.take_damage(dmg, kb, is_crit)
			hit_any = true
			GameManager.add_starlight(13.0)

	if hit_any:
		AudioManager.play_sfx("hit", -2.0)
		if camera_ref:
			camera_ref.add_shake(0.38 if is_crit else 0.20)
		# Crisp micro hitstop feel
		Engine.time_scale = 0.15
		await get_tree().create_timer(0.008, true, false, true).timeout
		Engine.time_scale = 1.0


func _spawn_slash_arc(pos: Vector3, step: int) -> void:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.65 if step < 3 else 0.95
	torus.outer_radius = 1.25 if step < 3 else 1.75
	torus.rings = 14
	torus.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var col := Color(0.42, 0.92, 1.0, 0.85) if step < 3 else Color(1.0, 0.84, 0.38, 0.92)
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.5
	torus.material = mat
	mi.mesh = torus
	mi.scale = Vector3(1.0, 0.15, 1.0)
	mi.rotation.y = atan2(facing_dir.x, facing_dir.z)
	get_parent().add_child(mi)
	mi.global_position = pos

	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.45, 0.08, 1.45), 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(mi.queue_free)


func _perform_lantern_flare() -> void:
	_flare_timer = 0.46
	_invuln_timer = 0.55
	AudioManager.play_sfx("flare", -1.0)
	AudioManager.duck_bgm(0.85)
	if camera_ref:
		camera_ref.add_shake(0.45)
		camera_ref.trigger_cinematic_focus(global_position, 0.80, 14.0, 0.55)

	# Radiant golden-cyan expanding nova ring!
	var ring := MeshInstance3D.new()
	var tmesh := TorusMesh.new()
	tmesh.inner_radius = 0.7
	tmesh.outer_radius = 1.1
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(1.0, 0.90, 0.52, 0.95)
	rmat.emission_enabled = true
	rmat.emission = Color(0.55, 0.95, 1.0)
	rmat.emission_energy_multiplier = 4.5
	tmesh.material = rmat
	ring.mesh = tmesh
	get_parent().add_child(ring)
	ring.global_position = global_position + Vector3(0.0, 0.7, 0.0)

	var flash_light := HD2DSceneHelper.add_warm_lantern_light(get_parent(), global_position + Vector3(0, 1.8, 0), Color(0.65, 0.95, 1.0), 8.0, 18.0)

	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(5.6, 0.35, 5.6), 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.42)
	tw.tween_property(flash_light, "light_energy", 0.0, 0.45)
	tw.chain().tween_callback(func():
		ring.queue_free()
		flash_light.queue_free()
	)

	# Damage & stun all enemies within 5.8m + ignite any nearby Astral Braziers!
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node is Node3D:
			if (node as Node3D).global_position.distance_to(global_position) <= 6.0:
				var kb := ((node as Node3D).global_position - global_position).normalized() * 8.0
				if node.has_method("take_damage"):
					node.take_damage(54, kb, true)
				if node.has_method("apply_stun"):
					node.apply_stun(1.4)

	for node in get_tree().get_nodes_in_group("interactables"):
		if node is WorldInteractable and node.kind == WorldInteractable.Kind.BRAZIER:
			if node.global_position.distance_to(global_position) <= 6.2:
				node.ignite()


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if _invuln_timer > 0.0 or GameManager.game_over or GameManager.active_ending_id != "":
		return
	_invuln_timer = 0.65
	_hit_flash_timer = 0.22
	velocity.x += knockback.x
	velocity.z += knockback.z
	AudioManager.play_sfx("hit", -1.5, 0.12)
	if camera_ref:
		camera_ref.add_shake(0.42)
	GameManager.damage_player(amount, global_position)


func _update_interactables() -> void:
	var best: WorldInteractable = null
	var best_d := 999.0
	for node in get_tree().get_nodes_in_group("interactables"):
		if not (node is WorldInteractable) or not node.is_inside_tree():
			continue
		var wi := node as WorldInteractable
		wi.set_highlighted(false)
		var d := global_position.distance_to(wi.global_position)
		if d <= wi.interact_radius and d < best_d:
			best = wi
			best_d = d
	_nearest_interactable = best
	if _nearest_interactable:
		_nearest_interactable.set_highlighted(true)


func _detect_surface() -> String:
	# 4-surface footstep system (stone / wood / grass / water)
	match GameManager.current_zone:
		"sanctum", "quarry", "city":
			return "stone"
		"port":
			return "wood" if abs(global_position.z) < 12.0 else "stone"
	var p := global_position
	# Wooden dock/mill side near waterwheel
	if p.x > 6.5 and p.z > -1.0 and p.z < 5.0:
		return "wood"
	# Shallow riverbank stream edge
	if abs(p.z - 2.0) < 2.2 and abs(p.x) > 4.6:
		return "water"
	# Cobblestone town plaza & stone bridge
	if abs(p.x) < 5.5 or (p.z < -2.0 and abs(p.x) < 11.0):
		return "stone"
	return "grass"
