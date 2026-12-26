extends CharacterBody3D
class_name CorruptedEnemy

enum EnemyType { STALKER, SENTINEL }

@export var enemy_type: EnemyType = EnemyType.STALKER

var max_hp: float = 65.0
var hp: float = 65.0
var move_speed: float = 3.8
var attack_damage: int = 14
var aggro_range: float = 9.5
var attack_range: float = 2.1

var _sprite: Sprite3D
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D
var _telegraph_ring: MeshInstance3D
var _home_pos: Vector3
var _state: String = "patrol"  # patrol, chase, telegraph, strike, stagger
var _state_timer: float = 0.0
var _attack_cd: float = 0.0
var _anim_t: float = 0.0
var _hit_flash: float = 0.0
var _patrol_target: Vector3
var _strike_dir: Vector3 = Vector3.LEFT


func setup(etype: EnemyType, spawn_pos: Vector3) -> void:
	enemy_type = etype
	position = spawn_pos
	_home_pos = spawn_pos
	_patrol_target = spawn_pos

	if enemy_type == EnemyType.STALKER:
		max_hp = 60.0
		move_speed = 4.4
		attack_damage = 12
		attack_range = 2.4
	else:
		max_hp = 95.0
		move_speed = 3.0
		attack_damage = 18
		attack_range = 2.6
	hp = max_hp


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.5
	col.shape = cap
	col.position = Vector3(0.0, 0.75, 0.0)
	add_child(col)

	_sprite = Sprite3D.new()
	_sprite.texture = load("res://assets/sprites/enemies.png")
	_sprite.hframes = 4
	_sprite.vframes = 2
	_sprite.frame = 0 if enemy_type == EnemyType.STALKER else 4
	_sprite.pixel_size = 0.044 if enemy_type == EnemyType.STALKER else 0.048
	_sprite.centered = false
	_sprite.offset = Vector2(-28, 0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)

	# Subtle violet-cyan corruption aura light
	HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 1.2, 0.2), Color(0.45, 0.78, 1.0), 1.2, 4.5)

	# World-space mini HP bar above head
	_hp_bar_bg = _make_bar(Vector2(1.15, 0.13), Color(0.08, 0.08, 0.12, 0.85), Vector3(0, 2.35, 0))
	_hp_bar_fill = _make_bar(Vector2(1.10, 0.09), Color(0.88, 0.25, 0.35, 0.95), Vector3(0, 2.35, 0.01))

	# Ground attack telegraph circle
	_telegraph_ring = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = attack_range * 0.9
	cyl.bottom_radius = attack_range * 0.9
	cyl.height = 0.04
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.albedo_color = Color(1.0, 0.25, 0.35, 0.42)
	cyl.material = tmat
	_telegraph_ring.mesh = cyl
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)


func _make_bar(sz: Vector2, col: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	q.material = m
	mi.mesh = q
	mi.position = pos
	add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	if not GameManager.game_started or GameManager.dialogue_active or GameManager.game_over:
		return

	_attack_cd = max(0.0, _attack_cd - delta)
	_anim_t += delta * 6.0
	var row := 0 if enemy_type == EnemyType.STALKER else 1
	_sprite.frame = row * 4 + (int(_anim_t) % 4)

	if _hit_flash > 0.0:
		_hit_flash -= delta
		_sprite.modulate = Color(2.0, 1.8, 1.8) if _hit_flash > 0.0 else Color.WHITE

	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	match _state:
		"stagger":
			_state_timer -= delta
			velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
			_telegraph_ring.visible = false
			if _state_timer <= 0.0:
				_state = "chase"
		"patrol":
			_telegraph_ring.visible = false
			if dist < aggro_range:
				_state = "chase"
			else:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_patrol_target = _home_pos + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
					_state_timer = randf_range(2.2, 4.0)
				var dp := _patrol_target - global_position
				dp.y = 0.0
				if dp.length() > 0.4:
					var ddir := dp.normalized()
					velocity.x = ddir.x * (move_speed * 0.45)
					velocity.z = ddir.z * (move_speed * 0.45)
					_sprite.flip_h = ddir.x > 0.0
				else:
					velocity.x = 0.0
					velocity.z = 0.0
		"chase":
			_telegraph_ring.visible = false
			if dist > aggro_range * 1.65:
				_state = "patrol"
			elif dist <= attack_range and _attack_cd <= 0.0:
				_state = "telegraph"
				_state_timer = 0.55 if enemy_type == EnemyType.STALKER else 0.72
				_strike_dir = to_player.normalized()
				_telegraph_ring.visible = true
				velocity.x = 0.0
				velocity.z = 0.0
			else:
				var dir := to_player.normalized()
				velocity.x = lerp(velocity.x, dir.x * move_speed, delta * 8.0)
				velocity.z = lerp(velocity.z, dir.z * move_speed, delta * 8.0)
				_sprite.flip_h = dir.x > 0.0
		"telegraph":
			_state_timer -= delta
			_sprite.modulate = Color(1.5, 0.75, 0.85)
			if _state_timer <= 0.0:
				_sprite.modulate = Color.WHITE
				_telegraph_ring.visible = false
				_state = "strike"
				_state_timer = 0.24
				_attack_cd = 1.45
				velocity.x = _strike_dir.x * (10.5 if enemy_type == EnemyType.STALKER else 5.5)
				velocity.z = _strike_dir.z * (10.5 if enemy_type == EnemyType.STALKER else 5.5)
				if dist <= attack_range + 0.6 and player.has_method("take_damage"):
					player.take_damage(attack_damage, _strike_dir * 6.0)
		"strike":
			_state_timer -= delta
			velocity.x = lerp(velocity.x, 0.0, delta * 7.0)
			velocity.z = lerp(velocity.z, 0.0, delta * 7.0)
			if _state_timer <= 0.0:
				_state = "chase"

	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.2
	move_and_slide()


func take_damage(amount: int, knockback: Vector3, is_crit: bool = false) -> void:
	hp = max(0.0, hp - amount)
	_hit_flash = 0.16
	velocity.x = knockback.x
	velocity.z = knockback.z
	if _state != "telegraph":
		_state = "stagger"
		_state_timer = 0.22
	_hp_bar_fill.scale.x = max(0.001, hp / max_hp)
	GameManager.damage_number_requested.emit(global_position + Vector3(0, 1.8, 0), amount, is_crit, false)
	if hp <= 0.0:
		GameManager.add_starlight(22.0)
		queue_free()


func apply_stun(duration: float) -> void:
	_state = "stagger"
	_state_timer = duration
	_telegraph_ring.visible = false
