extends CharacterBody3D
class_name BossAurelion

const BOSS_NAME := "青铜鹿像"

var max_hp: float = 520.0
var hp: float = 520.0
var phase: int = 1
var camera_ref: HD2DCamera

var _sprite: Sprite3D
var _idle_tex: Texture2D
var _anim_tex: Texture2D
var _aura_light: OmniLight3D
var _anim_t: float = 0.0
var _hit_flash: float = 0.0
var _state: String = "idle"
var _state_timer: float = 1.4
var _state_dur: float = 1.4
var _pattern_idx: int = 0
var _charge_dir: Vector3 = Vector3.RIGHT
var _ghost_timer: float = 0.0
var _dust_timer: float = 0.0


func is_boss_unit() -> bool:
	return true


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.35
	cap.height = 3.2
	col.shape = cap
	col.position = Vector3(0.0, 1.6, 0.0)
	add_child(col)

	_idle_tex = load("res://assets/sprites/boss_aurelion.png")
	if ResourceLoader.exists("res://assets/sprites/boss_anim.png"):
		_anim_tex = load("res://assets/sprites/boss_anim.png")

	# Colossal HD-2D Boss Sprite3D (160x160 pixel art, towering ~4.8m tall!)
	_sprite = Sprite3D.new()
	_sprite.texture = _idle_tex
	_sprite.hframes = 4
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.pixel_size = 0.032
	_sprite.centered = false
	_sprite.offset = Vector2(-80, 0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)

	_aura_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 3.6, -0.7), Color(0.45, 0.90, 1.0), 2.5, 14.0)
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.5, 0.0), Vector3(2.2, 2.0, 2.0), Color(0.45, 0.95, 1.0), 22)

	GameManager.boss_status_changed.emit(true, BOSS_NAME, hp, max_hp, phase)


func _use_idle_sheet(frame_idx: int) -> void:
	if _sprite.texture != _idle_tex:
		_sprite.texture = _idle_tex
		_sprite.hframes = 4
		_sprite.vframes = 1
		_sprite.offset = Vector2(-80, 0)
	_sprite.frame = clampi(frame_idx, 0, 3)


func _use_anim_sheet(row: int, col: int) -> void:
	if _anim_tex == null:
		_use_idle_sheet(col)
		return
	if _sprite.texture != _anim_tex:
		_sprite.texture = _anim_tex
		_sprite.hframes = 4
		_sprite.vframes = 2
		_sprite.offset = Vector2(-80, 0)
	_sprite.frame = clampi(row, 0, 1) * 4 + clampi(col, 0, 3)


func _set_state(new_state: String, dur: float) -> void:
	_state = new_state
	_state_timer = dur
	_state_dur = maxf(0.05, dur)


func _physics_process(delta: float) -> void:
	if not GameManager.game_started or GameManager.game_over or GameManager.boss_defeated:
		return

	_anim_t += delta
	_aura_light.light_energy = (2.4 if phase == 1 else 3.8) + sin(_anim_t * 6.5) * 0.45

	if _hit_flash > 0.0:
		_hit_flash -= delta
		_sprite.modulate = Color(2.0, 1.9, 1.7) if _hit_flash > 0.0 else (Color.WHITE if phase == 1 else Color(1.06, 0.94, 1.12))

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return

	var to_p := player.global_position - global_position
	to_p.y = 0.0
	if _state != "charging":
		_sprite.flip_h = to_p.x < 0.0

	_state_timer -= delta
	var progress := clampf(1.0 - (_state_timer / _state_dur), 0.0, 0.999)
	var target_scale := Vector3.ONE
	var target_y := 0.0

	match _state:
		"idle":
			# Menacing stalking trot toward player with real animated legs!
			var dir := to_p.normalized() if to_p.length() > 0.1 else Vector3.RIGHT
			var spd := 2.6 if phase == 1 else 3.5
			velocity.x = lerp(velocity.x, dir.x * spd, delta * 4.5)
			velocity.z = lerp(velocity.z, dir.z * spd, delta * 4.5)

			var horiz_spd := Vector2(velocity.x, velocity.z).length()
			if horiz_spd > 0.8 and _anim_tex != null:
				var f := int(_anim_t * (5.2 if phase == 1 else 6.8)) % 4
				_use_anim_sheet(0, f)
				target_y = abs(sin(_anim_t * (5.2 if phase == 1 else 6.8) * PI * 0.5)) * 0.14
				_dust_timer -= delta
				if _dust_timer <= 0.0:
					_spawn_hoof_dust(global_position + Vector3(0.0, 0.12, 0.0), 0.55)
					_dust_timer = 0.42
			else:
				_use_idle_sheet(int(_anim_t * 4.5) % 4)
				target_scale = Vector3(1.0, 1.0 + sin(_anim_t * 3.8) * 0.025, 1.0)

			if _state_timer <= 0.0:
				_choose_next_attack(player)

		"cast_rings":
			# Dramatic rearing-up antler cast & slam animation (Row 1: 0 -> 1 -> 2 -> 3)!
			velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
			var f := clampi(int(progress * 4.0), 0, 3)
			_use_anim_sheet(1, f)
			if f == 0:
				target_scale = Vector3(1.06, 0.93, 1.0)
			elif f == 1 or f == 2:
				target_scale = Vector3(0.95, 1.08, 1.0)
				target_y = 0.22
			else:
				target_scale = Vector3(1.08, 0.92, 1.0)
			if _state_timer <= 0.0:
				_set_state("idle", 1.5 if phase == 1 else 1.05)

		"charge_windup":
			# Low crouch + hoof-scraping dust telegraph before full gallop!
			velocity.x = 0.0
			velocity.z = 0.0
			_use_anim_sheet(1, 0)
			target_scale = Vector3(1.09, 0.89, 1.0)
			_sprite.modulate = Color(0.75, 1.38, 1.50)
			_dust_timer -= delta
			if _dust_timer <= 0.0:
				_spawn_hoof_dust(global_position + Vector3(0.0, 0.15, 0.0), 0.75)
				_dust_timer = 0.18
			if _state_timer <= 0.0:
				_sprite.modulate = Color.WHITE
				_set_state("charging", 0.68)
				_ghost_timer = 0.0
				AudioManager.play_sfx("boss_roar", -2.5)
				if camera_ref:
					camera_ref.add_shake(0.35)

		"charging":
			# Full-speed galloping charge with animated legs + spectral afterimages + dust trail!
			var spd := 13.8 if phase == 1 else 16.8
			velocity.x = _charge_dir.x * spd
			velocity.z = _charge_dir.z * spd
			_sprite.flip_h = _charge_dir.x < 0.0
			var f := int(_anim_t * 11.5) % 4
			_use_anim_sheet(0, f)
			target_scale = Vector3(1.08, 0.94, 1.0)
			target_y = abs(sin(_anim_t * 14.0)) * 0.22

			_ghost_timer -= delta
			if _ghost_timer <= 0.0:
				_spawn_charge_ghost()
				_spawn_hoof_dust(global_position + Vector3(0.0, 0.15, 0.0), 0.95)
				_ghost_timer = 0.075

			if to_p.length() < 2.25 and player.has_method("take_damage"):
				player.take_damage(22, _charge_dir * 9.0)
			if _state_timer <= 0.0:
				if camera_ref:
					camera_ref.add_shake(0.24)
				_set_state("recover", 1.30)  # Punish window for player combos!

		"recover":
			velocity.x = lerp(velocity.x, 0.0, delta * 6.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 6.0)
			_use_idle_sheet(int(_anim_t * 3.5) % 4)
			target_scale = Vector3(1.0 + sin(_anim_t * 8.0) * 0.02, 0.96 + cos(_anim_t * 8.0) * 0.025, 1.0)
			if _state_timer <= 0.0:
				_set_state("idle", 1.15 if phase == 1 else 0.80)

		"stunned":
			velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
			_use_anim_sheet(1, 0)
			_sprite.position.x = sin(_anim_t * 42.0) * 0.12
			target_scale = Vector3(1.05, 0.92, 1.0)
			if _state_timer <= 0.0:
				_sprite.position.x = 0.0
				_set_state("idle", 1.0)

	_sprite.scale = _sprite.scale.lerp(target_scale, delta * 12.0)
	_sprite.position.y = lerp(_sprite.position.y, target_y, delta * 14.0)
	if _state != "stunned":
		_sprite.position.x = lerp(_sprite.position.x, 0.0, delta * 12.0)

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.2
	move_and_slide()

	# Keep inside Sanctum circular arena (radius 12.2m)
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > 12.2:
		flat = flat.normalized() * 12.2
		global_position.x = flat.x
		global_position.z = flat.y


func _spawn_charge_ghost() -> void:
	var g := Sprite3D.new()
	g.texture = _sprite.texture
	g.hframes = _sprite.hframes
	g.vframes = _sprite.vframes
	g.frame = _sprite.frame
	g.flip_h = _sprite.flip_h
	g.pixel_size = _sprite.pixel_size
	g.centered = _sprite.centered
	g.offset = _sprite.offset
	g.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g.modulate = Color(0.38, 0.90, 0.98, 0.50)
	get_parent().add_child(g)
	g.global_position = global_position + Vector3(0.0, _sprite.position.y, 0.0)

	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.28)
	tw.tween_callback(g.queue_free)


func _spawn_hoof_dust(pos: Vector3, sz: float) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28 * sz
	sm.height = 0.36 * sz
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.76, 0.78, 0.72, 0.55)
	sm.material = mat
	mi.mesh = sm
	get_parent().add_child(mi)
	mi.global_position = pos + Vector3(randf_range(-0.6, 0.6), 0.08, randf_range(-0.4, 0.4))

	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(1.9, 1.3, 1.9), 0.38)
	tw.tween_property(mi, "position:y", mi.position.y + 0.45, 0.38)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.38)
	tw.chain().tween_callback(mi.queue_free)


func _choose_next_attack(player: Node3D) -> void:
	_pattern_idx = (_pattern_idx + 1) % 3
	match _pattern_idx:
		0:
			# Pattern 1: Rearing Antler Light-Pillar Telegraph Rings (weakened by closing underground gas valves!)
			_set_state("cast_rings", 1.35)
			var closed_v := GameManager.valves_closed.size()
			_spawn_star_pillar(player.global_position)
			var base_cnt := 2 if phase == 1 else 4
			var count := maxi(0, base_cnt - closed_v)
			for i in range(count):
				var ang := randf() * TAU
				var off := Vector3(cos(ang), 0.0, sin(ang)) * randf_range(3.2, 6.2)
				_spawn_star_pillar(player.global_position + off)
		1:
			# Pattern 2: Radial Orb Barrage
			_set_state("cast_rings", 1.25)
			_spawn_orb_barrage(8 if phase == 1 else 12)
		2:
			# Pattern 3: Galloping Antler Charge!
			_set_state("charge_windup", 0.82 if phase == 1 else 0.62)
			_dust_timer = 0.0
			var d := player.global_position - global_position
			d.y = 0.0
			_charge_dir = d.normalized() if d.length() > 0.1 else Vector3.RIGHT
			_spawn_charge_lane(global_position, _charge_dir)


func _spawn_star_pillar(target_pos: Vector3) -> void:
	var p := Vector3(clampf(target_pos.x, -12.0, 12.0), 0.08, clampf(target_pos.z, -12.0, 12.0))
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.15
	cyl.bottom_radius = 2.15
	cyl.height = 0.06
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.32, 0.92, 1.0, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.28, 0.88, 1.0)
	mat.emission_energy_multiplier = 2.2
	cyl.material = mat
	ring.mesh = cyl
	get_parent().add_child(ring)
	ring.global_position = p

	var tw := ring.create_tween()
	tw.tween_property(mat, "albedo_color", Color(1.0, 0.35, 0.45, 0.72), 0.92)
	tw.tween_callback(func():
		if not is_instance_valid(ring):
			return
		var beam := MeshInstance3D.new()
		var bcyl := CylinderMesh.new()
		bcyl.top_radius = 1.85
		bcyl.bottom_radius = 1.95
		bcyl.height = 9.0
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bmat.albedo_color = Color(0.55, 0.98, 1.0, 0.88)
		bmat.emission_enabled = true
		bmat.emission = Color(0.45, 0.95, 1.0)
		bmat.emission_energy_multiplier = 4.5
		bcyl.material = bmat
		beam.mesh = bcyl
		get_parent().add_child(beam)
		beam.global_position = p + Vector3(0.0, 4.5, 0.0)
		AudioManager.play_sfx("flare", -6.0, 0.12)
		if camera_ref:
			camera_ref.add_shake(0.22)

		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl and Vector2(pl.global_position.x - p.x, pl.global_position.z - p.z).length() <= 2.15:
			if pl.has_method("take_damage"):
				pl.take_damage(20, (pl.global_position - p).normalized() * 6.5)

		var btw := beam.create_tween()
		btw.tween_property(bmat, "albedo_color:a", 0.0, 0.35)
		btw.tween_callback(beam.queue_free)
		ring.queue_free()
	)


func _spawn_orb_barrage(count: int) -> void:
	AudioManager.play_sfx("brazier", -3.0, 0.15)
	for i in range(count):
		var ang := (TAU * i) / float(count) + randf_range(-0.08, 0.08)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.32
		sm.height = 0.64
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.45, 0.96, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.42, 0.94, 1.0) if i % 2 == 0 else Color(1.0, 0.82, 0.38)
		mat.emission_energy_multiplier = 4.2
		sm.material = mat
		orb.mesh = sm
		get_parent().add_child(orb)
		orb.global_position = global_position + Vector3(0.0, 1.1, 0.0) + dir * 1.4
		_drive_orb(orb, dir)


func _drive_orb(orb: MeshInstance3D, dir: Vector3) -> void:
	var spd := 6.8 if phase == 1 else 8.8
	var target := orb.global_position + dir * (spd * 2.4)
	var tw := orb.create_tween()
	tw.tween_method(func(_t: float):
		if not is_instance_valid(orb) or GameManager.boss_defeated or GameManager.game_over:
			return
		orb.global_position = orb.global_position.lerp(target, 0.05)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl and orb.global_position.distance_to(pl.global_position + Vector3(0, 0.8, 0)) < 0.95:
			if pl.has_method("take_damage"):
				pl.take_damage(15, dir * 5.0)
			orb.queue_free()
	, 0.0, 1.0, 2.3)
	tw.tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)


func _spawn_charge_lane(origin: Vector3, dir: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.05, 9.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.32, 0.42, 0.42)
	bm.material = mat
	mi.mesh = bm
	mi.rotation.y = atan2(dir.x, dir.z)
	get_parent().add_child(mi)
	mi.global_position = origin + dir * 4.8 + Vector3(0, 0.07, 0)
	var tw := mi.create_tween()
	tw.tween_interval(0.75)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tw.tween_callback(mi.queue_free)


func take_damage(amount: int, knockback: Vector3, is_crit: bool = false) -> void:
	if GameManager.boss_defeated:
		return
	var bonus := 1.0 + float(GameManager.braziers_lit.size()) * 0.06 + float(GameManager.valves_closed.size()) * 0.14
	var final_dmg := int(round(amount * bonus))
	hp = max(0.0, hp - final_dmg)
	_hit_flash = 0.14
	velocity.x += knockback.x * 0.25
	velocity.z += knockback.z * 0.25
	GameManager.damage_number_requested.emit(global_position + Vector3(0, 3.2, 0), final_dmg, is_crit, false)

	if phase == 1 and hp <= max_hp * 0.5 and hp > 0.0:
		phase = 2
		AudioManager.play_sfx("boss_roar", 0.0)
		AudioManager.play_bgm("bgm_boss_p2")
		_aura_light.light_color = Color(1.0, 0.78, 0.35)
		GameManager.toast_requested.emit("青铜鹿像蒸汽过载，攻势骤然加快！")
		if camera_ref:
			camera_ref.add_shake(0.65)
			camera_ref.trigger_cinematic_focus(global_position + Vector3(0, 1.5, 0), 0.75, -18.0, 1.0)

	GameManager.boss_status_changed.emit(true, BOSS_NAME, hp, max_hp, phase)

	if hp <= 0.0:
		_on_defeated()


func apply_stun(duration: float) -> void:
	_set_state("stunned", duration * 0.6)


func _on_defeated() -> void:
	AudioManager.play_sfx("victory", -1.0)
	AudioManager.play_bgm("bgm_sanctum")
	if camera_ref:
		camera_ref.add_shake(0.7)
		camera_ref.trigger_cinematic_focus(global_position + Vector3(0, 1.8, 0), 0.72, 22.0, 1.6)
	GameManager.notify_boss_defeated()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_sprite, "modulate:a", 0.0, 1.5)
	tw.tween_property(_aura_light, "light_energy", 0.0, 1.5)
	tw.chain().tween_callback(queue_free)
