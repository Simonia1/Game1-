extends CharacterBody3D
class_name HumanoidBoss

## Multi-Archetype Regional Mid-Boss & True Final Boss Controller
## Supports:
##   - GAVIN    (灰水渡口小 Boss: 断指加文 — 炼金火油弹 + 短距突刺)
##   - HAL      (白石矿场小 Boss: 矿监哈尔 — 矿镐震地 + 矿渣扇形喷射 + 重装冲锋)
##   - MARCO    (主教城小 Boss:   副执事马尔科 — 瞬步背刺 + 三棱银锥三连射)
##   - VALENTIN (真正最终 Boss:   财务大司铎范伦丁 -> 55% 血量白蚀异形变异「白蚀圣骸 范伦丁」!)

enum BossKind { GAVIN, HAL, MARCO, VALENTIN }

signal defeated(kind: int)

var kind: BossKind = BossKind.GAVIN
var boss_name: String = "断指加文"
var max_hp: float = 260.0
var hp: float = 260.0
var phase: int = 1
var camera_ref: HD2DCamera
var arena_center: Vector3 = Vector3.ZERO
var arena_radius: float = 16.0

var _sprite: Sprite3D
var _p1_tex: Texture2D
var _p2_tex: Texture2D
var _aura_light: OmniLight3D
var _anim_t: float = 0.0
var _hit_flash: float = 0.0
var _stun_timer: float = 0.0
var _state: String = "stalk"
var _state_timer: float = 1.2
var _pattern_idx: int = 0
var _dash_dir: Vector3 = Vector3.FORWARD
var _dead: bool = false


func is_boss_unit() -> bool:
	return true


func setup(boss_kind: BossKind, spawn_pos: Vector3, cam: HD2DCamera, radius: float = 16.0) -> void:
	kind = boss_kind
	position = spawn_pos
	arena_center = spawn_pos
	arena_radius = radius
	camera_ref = cam

	match kind:
		BossKind.GAVIN:
			boss_name = "断指加文"
			max_hp = 240.0
			_p1_tex = load("res://assets/sprites/boss_gavin.png")
		BossKind.HAL:
			boss_name = "矿监哈尔"
			max_hp = 340.0
			_p1_tex = load("res://assets/sprites/boss_hal.png")
		BossKind.MARCO:
			boss_name = "副执事马尔科"
			max_hp = 380.0
			_p1_tex = load("res://assets/sprites/boss_marco.png")
		BossKind.VALENTIN:
			boss_name = "财务大司铎范伦丁"
			max_hp = 640.0
			_p1_tex = load("res://assets/sprites/boss_valentin_p1.png")
			_p2_tex = load("res://assets/sprites/boss_valentin_abomination.png")
	hp = max_hp


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.72 if kind != BossKind.HAL else 0.92
	cap.height = 1.9
	col.shape = cap
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

	_sprite = Sprite3D.new()
	_sprite.texture = _p1_tex
	_sprite.hframes = 4
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.pixel_size = 0.048 if kind != BossKind.HAL else 0.052
	_sprite.centered = false
	_sprite.offset = Vector2(-32, 0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)

	var lcol := Color(1.0, 0.56, 0.24)
	match kind:
		BossKind.HAL: lcol = Color(0.75, 0.88, 0.95)
		BossKind.MARCO: lcol = Color(0.95, 0.28, 0.36)
		BossKind.VALENTIN: lcol = Color(1.0, 0.82, 0.38)
	_aura_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.0, 0.0), lcol, 2.6, 11.0)

	GameManager.boss_status_changed.emit(true, boss_name, hp, max_hp, phase)
	AudioManager.play_bgm("bgm_boss_p1")


func _physics_process(delta: float) -> void:
	if _dead or not GameManager.game_started or GameManager.game_over:
		return

	_anim_t += delta
	_sprite.frame = int(_anim_t * (6.2 if phase == 2 else 4.8)) % 4
	if _hit_flash > 0.0:
		_hit_flash -= delta
		_sprite.modulate = Color(2.0, 1.7, 1.5) if _hit_flash > 0.0 else (Color(0.94, 0.98, 1.08) if (kind == BossKind.VALENTIN and phase == 2) else Color.WHITE)

	if _stun_timer > 0.0:
		_stun_timer -= delta
		velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
		velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
		_apply_gravity_and_clamp(delta)
		return

	if GameManager.dialogue_active or GameManager.menu_open:
		velocity.x = 0.0
		velocity.z = 0.0
		_apply_gravity_and_clamp(delta)
		return

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return

	var to_p := player.global_position - global_position
	to_p.y = 0.0
	if _state != "dash":
		_sprite.flip_h = to_p.x < 0.0

	_state_timer -= delta
	match _state:
		"stalk":
			var spd := 3.6
			match kind:
				BossKind.GAVIN: spd = 4.2
				BossKind.HAL: spd = 2.9
				BossKind.MARCO: spd = 4.9
				BossKind.VALENTIN: spd = 3.4 if phase == 1 else 4.6
			var dir := to_p.normalized() if to_p.length() > 0.2 else Vector3.RIGHT
			velocity.x = lerp(velocity.x, dir.x * spd, delta * 6.0)
			velocity.z = lerp(velocity.z, dir.z * spd, delta * 6.0)
			if _state_timer <= 0.0:
				_choose_attack(player)

		"windup":
			velocity.x = lerp(velocity.x, 0.0, delta * 10.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 10.0)
			if _state_timer <= 0.0:
				_state = "dash"
				_state_timer = 0.34 if kind != BossKind.HAL else 0.46
				AudioManager.play_sfx("dash", -2.0)

		"dash":
			var dspd := 16.5 if kind == BossKind.MARCO else (13.5 if kind == BossKind.VALENTIN else 12.2)
			velocity.x = _dash_dir.x * dspd
			velocity.z = _dash_dir.z * dspd
			if global_position.distance_to(player.global_position) < (2.4 if (kind == BossKind.VALENTIN and phase == 2) else 1.7):
				if player.has_method("take_damage"):
					var dmg := 18 if kind == BossKind.VALENTIN else (16 if kind == BossKind.HAL else 13)
					player.take_damage(dmg, _dash_dir * 7.0)
			if _state_timer <= 0.0:
				_state = "stalk"
				_state_timer = 0.95 if phase == 2 else 1.35

		"recover":
			velocity.x = lerp(velocity.x, 0.0, delta * 9.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 9.0)
			if _state_timer <= 0.0:
				_state = "stalk"
				_state_timer = 0.85 if phase == 2 else 1.25

	_apply_gravity_and_clamp(delta)


func _apply_gravity_and_clamp(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.2
	move_and_slide()
	var offset := Vector2(global_position.x - arena_center.x, global_position.z - arena_center.z)
	if offset.length() > arena_radius:
		offset = offset.normalized() * arena_radius
		global_position.x = arena_center.x + offset.x
		global_position.z = arena_center.z + offset.y


func _choose_attack(player: Node3D) -> void:
	_pattern_idx = (_pattern_idx + 1) % 3
	var to_p := (player.global_position - global_position)
	to_p.y = 0.0
	var dir := to_p.normalized() if to_p.length() > 0.1 else Vector3.RIGHT

	match kind:
		BossKind.GAVIN:
			if _pattern_idx == 0:
				_spawn_telegraph_blast(player.global_position, 2.6, Color(1.0, 0.52, 0.16), 14, 0.72)
				_spawn_telegraph_blast(player.global_position + Vector3(2.8, 0, -1.6), 2.2, Color(1.0, 0.52, 0.16), 12, 0.88)
				_state = "recover"
				_state_timer = 1.15
			elif _pattern_idx == 1:
				_fire_fan_orbs(dir, 3, 0.24, 9.2, Color(1.0, 0.62, 0.22), 11)
				_state = "recover"
				_state_timer = 1.05
			else:
				_start_dash_windup(dir)

		BossKind.HAL:
			if _pattern_idx == 0:
				_spawn_telegraph_blast(global_position, 4.4, Color(0.76, 0.86, 0.94), 18, 0.78)
				_state = "recover"
				_state_timer = 1.35
			elif _pattern_idx == 1:
				_fire_fan_orbs(dir, 5, 0.18, 7.6, Color(0.84, 0.90, 0.92), 13)
				_state = "recover"
				_state_timer = 1.25
			else:
				_start_dash_windup(dir)

		BossKind.MARCO:
			if _pattern_idx == 0:
				# High-speed Shadow Blink beside player + immediate strike!
				var blink_pos := player.global_position - dir * 2.8
				blink_pos.y = global_position.y
				global_position = blink_pos
				AudioManager.play_sfx("dash", -1.5)
				_spawn_telegraph_blast(player.global_position, 2.3, Color(0.96, 0.24, 0.34), 16, 0.56)
				_state = "recover"
				_state_timer = 0.90
			elif _pattern_idx == 1:
				_fire_fan_orbs(dir, 5, 0.15, 11.4, Color(0.92, 0.96, 1.0), 13)
				_state = "recover"
				_state_timer = 0.95
			else:
				_start_dash_windup(dir)

		BossKind.VALENTIN:
			if phase == 1:
				if _pattern_idx == 0:
					_spawn_telegraph_blast(player.global_position, 3.0, Color(1.0, 0.82, 0.34), 16, 0.72)
					_spawn_telegraph_blast(global_position, 4.2, Color(1.0, 0.82, 0.34), 15, 0.85)
					_state = "recover"
					_state_timer = 1.15
				elif _pattern_idx == 1:
					_fire_fan_orbs(dir, 5, 0.22, 9.6, Color(1.0, 0.86, 0.42), 14)
					_state = "recover"
					_state_timer = 1.10
				else:
					_start_dash_windup(dir)
			else:
				# PHASE 2: WHITE-CRUST ABOMINATION VALENTIN — Relentless Crystalline Barrage!
				if _pattern_idx == 0:
					for k in range(3):
						var off := Vector3(cos(k * 2.1 + _anim_t) * 2.6, 0.0, sin(k * 2.1 + _anim_t) * 2.6)
						_spawn_telegraph_blast(player.global_position + off * (0.0 if k == 0 else 1.0), 3.0, Color(0.45, 0.96, 1.0), 19, 0.62 + k * 0.16)
					_state = "recover"
					_state_timer = 1.05
				elif _pattern_idx == 1:
					# 8-way radial crystalline nova + aimed spiral!
					_fire_fan_orbs(dir, 8, TAU / 8.0, 10.5, Color(0.48, 0.96, 1.0), 16)
					_state = "recover"
					_state_timer = 0.95
				else:
					_start_dash_windup(dir)


func _start_dash_windup(dir: Vector3) -> void:
	_dash_dir = dir
	_state = "windup"
	_state_timer = 0.46 if phase == 2 else 0.58
	var lane := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 0.05, 8.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.28, 0.36, 0.45)
	bm.material = mat
	lane.mesh = bm
	lane.rotation.y = atan2(dir.x, dir.z)
	get_parent().add_child(lane)
	lane.global_position = global_position + dir * 4.2 + Vector3(0.0, 0.08, 0.0)
	var tw := lane.create_tween()
	tw.tween_interval(_state_timer)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.20)
	tw.tween_callback(lane.queue_free)


func _spawn_telegraph_blast(pos: Vector3, radius: float, col: Color, dmg: int, delay_s: float) -> void:
	var ring := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.06
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.36)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.2
	cyl.material = mat
	ring.mesh = cyl
	get_parent().add_child(ring)
	ring.global_position = Vector3(pos.x, global_position.y + 0.06, pos.z)

	var tw := ring.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.78, delay_s)
	tw.tween_callback(func():
		AudioManager.play_sfx("flare", -4.0)
		if camera_ref:
			camera_ref.add_shake(0.28)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl and Vector2(pl.global_position.x - pos.x, pl.global_position.z - pos.z).length() <= radius + 0.4:
			if pl.has_method("take_damage"):
				var kb := (pl.global_position - pos).normalized() * 6.0
				pl.take_damage(dmg, kb)
		var pillar := MeshInstance3D.new()
		var pcyl := CylinderMesh.new()
		pcyl.top_radius = radius * 0.55
		pcyl.bottom_radius = radius * 0.85
		pcyl.height = 4.2
		var pmat := StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		pmat.emission_enabled = true
		pmat.emission = col
		pmat.emission_energy_multiplier = 4.2
		pcyl.material = pmat
		pillar.mesh = pcyl
		get_parent().add_child(pillar)
		pillar.global_position = Vector3(pos.x, global_position.y + 2.1, pos.z)
		var ptw := pillar.create_tween()
		ptw.tween_property(pmat, "albedo_color:a", 0.0, 0.30)
		ptw.tween_callback(pillar.queue_free)
		ring.queue_free()
	)


func _fire_fan_orbs(base_dir: Vector3, count: int, spread_rad: float, spd: float, col: Color, dmg: int) -> void:
	AudioManager.play_sfx("slash2", -3.0)
	var base_ang := atan2(base_dir.x, base_dir.z)
	for i in range(count):
		var a := base_ang + (float(i) - float(count - 1) * 0.5) * spread_rad
		var dir := Vector3(sin(a), 0.0, cos(a))
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.28
		sm.height = 0.56
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 4.0
		sm.material = mat
		orb.mesh = sm
		get_parent().add_child(orb)
		orb.global_position = global_position + Vector3(0.0, 1.1, 0.0) + dir * 1.2
		_drive_orb(orb, dir, spd, dmg)


func _drive_orb(orb: MeshInstance3D, dir: Vector3, spd: float, dmg: int) -> void:
	var target := orb.global_position + dir * (spd * 2.0)
	var tw := orb.create_tween()
	tw.tween_method(func(_t: float):
		if not is_instance_valid(orb) or _dead or GameManager.game_over:
			return
		orb.global_position = orb.global_position.lerp(target, 0.06)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl and orb.global_position.distance_to(pl.global_position + Vector3(0.0, 0.85, 0.0)) < 0.95:
			if pl.has_method("take_damage"):
				pl.take_damage(dmg, dir * 5.0)
			orb.queue_free()
	, 0.0, 1.0, 1.9)
	tw.tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)


func trigger_abomination_mutation() -> void:
	"""Transforms Grand Financial Priest Valentin into the towering White-Crust Abomination!"""
	if kind != BossKind.VALENTIN or phase == 2:
		return
	phase = 2
	boss_name = "白蚀圣骸 范伦丁"
	AudioManager.play_sfx("boss_roar", 1.0)
	AudioManager.play_bgm("bgm_boss_p2")

	# Swap sprite live to colossal 160x160 Gothic Crystalline Abomination!
	if _p2_tex:
		_sprite.texture = _p2_tex
		_sprite.hframes = 4
		_sprite.vframes = 1
		_sprite.pixel_size = 0.032
		_sprite.offset = Vector2(-80, 0)
	_aura_light.light_color = Color(0.45, 0.96, 1.0)
	_aura_light.light_energy = 4.6
	_aura_light.omni_range = 18.0
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.4, 0.0), Vector3(2.8, 2.4, 2.8), Color(0.48, 0.96, 1.0), 42)

	if camera_ref:
		camera_ref.add_shake(0.85)
		camera_ref.trigger_cinematic_focus(global_position + Vector3(0.0, 1.8, 0.0), 0.72, -16.0, 1.2)
	GameManager.toast_requested.emit("范伦丁捏碎圣匣晶核——白蚀结晶撑裂红袍，畸变为「白蚀圣骸」！")
	GameManager.boss_status_changed.emit(true, boss_name, hp, max_hp, 2)


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO, is_crit: bool = false) -> void:
	if _dead:
		return
	var dmg := maxi(1, amount)
	hp = maxf(0.0, hp - float(dmg))
	_hit_flash = 0.14
	velocity.x += knockback.x * 0.35
	velocity.z += knockback.z * 0.35
	GameManager.damage_number_requested.emit(global_position + Vector3(0.0, 2.4, 0.0), dmg, is_crit, false)

	if kind == BossKind.VALENTIN and phase == 1 and hp <= max_hp * 0.55 and hp > 0.0:
		trigger_abomination_mutation()

	GameManager.boss_status_changed.emit(true, boss_name, hp, max_hp, phase)

	if hp <= 0.0:
		_die()


func apply_stun(duration: float) -> void:
	_stun_timer = maxf(_stun_timer, duration * 0.65)


func _die() -> void:
	_dead = true
	AudioManager.play_sfx("victory", -1.0)
	GameManager.boss_status_changed.emit(false, "", 0.0, 1.0, phase)
	if camera_ref:
		camera_ref.add_shake(0.65)
	defeated.emit(int(kind))
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate:a", 0.0, 1.1)
	tw.tween_callback(queue_free)
