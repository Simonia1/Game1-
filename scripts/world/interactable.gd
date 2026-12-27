extends Node3D
class_name WorldInteractable

enum Kind { NPC, BRAZIER, PORTAL, HATCH, FERRY, VALVE, CLUE, SHORTCUT_GATE, CUSTOM, LOOT_CHEST, WINCH }

@export var kind: Kind = Kind.NPC
@export var interact_id: String = ""
@export var display_name: String = "Traveler"
@export var prompt_text: String = "[E] 对话"
@export var dialogue_lines: Array[String] = []
@export var target_zone: String = "sanctum"
@export var target_spawn_id: String = ""
@export var ferry_dest: Vector3 = Vector3.ZERO
@export var interact_radius: float = 2.8

var on_interact_cb: Callable = Callable()

var _is_lit: bool = false
var _brazier_light: OmniLight3D
var _brazier_flame: MeshInstance3D
var _brazier_particles: GPUParticles3D
var _sprite: Sprite3D
var _npc_model: Node3D
var _prompt_label: Label3D
var _gate_body: Node3D
var _gate_unlock_min_x: float = 0.0
var _time: float = 0.0


static func _resolve_npc_glb(npc_name: String) -> String:
	if "莱拉" in npc_name:
		return "res://assets/models/npc_lyra.glb"
	if "艾达" in npc_name:
		return "res://assets/models/npc_ada.glb"
	if "维尔" in npc_name:
		return "res://assets/models/npc_vael.glb"
	if "奥林" in npc_name:
		return "res://assets/models/npc_orin.glb"
	if "玛莎" in npc_name:
		return "res://assets/models/npc_martha.glb"
	if "格雷格" in npc_name:
		return "res://assets/models/npc_greg.glb"
	if "巴尔多" in npc_name:
		return "res://assets/models/npc_baldo.glb"
	if "马尔科" in npc_name:
		return "res://assets/models/npc_marco.glb"
	if "阿格尼丝" in npc_name:
		return "res://assets/models/npc_agnes.glb"
	if "罗德" in npc_name:
		return "res://assets/models/npc_roderick.glb"
	if "托比" in npc_name:
		return "res://assets/models/npc_toby.glb"
	if "凯勒" in npc_name or "罗兰" in npc_name:
		return "res://assets/models/npc_keller.glb"
	if "尤里" in npc_name:
		return "res://assets/models/npc_yuri.glb"
	if "巴克" in npc_name:
		return "res://assets/models/npc_buck.glb"
	if "霍克" in npc_name:
		return "res://assets/models/npc_hawk.glb"
	if "小雀" in npc_name:
		return "res://assets/models/npc_sparrow.glb"
	if "皮特" in npc_name:
		return "res://assets/models/npc_pete.glb"
	return "res://assets/models/npc_sebastian.glb"


func setup_npc(npc_name: String, _frame_index: int, lines: Array[String], _sheet_path: String = "res://assets/sprites/npcs.png", cb: Callable = Callable()) -> void:
	kind = Kind.NPC
	display_name = npc_name
	prompt_text = "[E] 与 " + npc_name + " 对话"
	dialogue_lines = lines
	on_interact_cb = cb

	var glb_path := _resolve_npc_glb(npc_name)
	_npc_model = HD2DSceneHelper.spawn_glb(self, glb_path, Vector3.ZERO, 0.0, Vector3.ONE, Vector3(0.7, 1.7, 0.7))
	_build_prompt(2.35)


func setup_brazier(brazier_id: String, start_lit: bool = false) -> void:
	kind = Kind.BRAZIER
	interact_id = brazier_id
	display_name = "古灯台"
	prompt_text = "[E] 点燃古灯台"
	interact_radius = 2.8

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/astral_brazier.glb", Vector3.ZERO, 0.0, Vector3.ONE, Vector3(1.0, 1.4, 1.0))

	_brazier_flame = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.56
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.55, 0.94, 1.0)
	fmat.emission_enabled = true
	fmat.emission = Color(0.38, 0.88, 1.0)
	fmat.emission_energy_multiplier = 4.0
	sphere.material = fmat
	_brazier_flame.mesh = sphere
	_brazier_flame.position = Vector3(0.0, 1.65, 0.0)
	add_child(_brazier_flame)

	_brazier_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.0, 0.0), Color(0.42, 0.88, 1.0), 3.6, 13.0)
	_brazier_particles = HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 1.8, 0.0), Vector3(0.35, 0.5, 0.35), Color(0.55, 0.96, 1.0), 16)

	_is_lit = start_lit or GameManager.braziers_lit.has(brazier_id)
	_apply_brazier_visual()
	_build_prompt(2.6)


func setup_portal(zone_dest: String, label_text: String, spawn_id: String = "") -> void:
	kind = Kind.PORTAL
	target_zone = zone_dest
	target_spawn_id = spawn_id
	display_name = label_text
	prompt_text = "[E] 前往 " + label_text
	interact_radius = 3.5

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/moon_gate.glb", Vector3.ZERO, 0.0, Vector3.ONE)

	var vortex := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(3.8, 3.8)
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/portal_vortex.gdshader")
	plane.material = smat
	vortex.mesh = plane
	vortex.position = Vector3(0.0, 2.85, 0.0)
	add_child(vortex)

	HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.8, 1.0), Color(0.35, 0.90, 1.0), 4.2, 14.0)
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.6, 0.5), Vector3(2.2, 2.0, 1.2), Color(0.45, 0.95, 1.0), 24)
	_build_prompt(5.4)


func setup_hatch(zone_dest: String, spawn_id: String, label_text: String, model_glb: String = "res://assets/models/cellar_hatch.glb", rot_y: float = 0.0) -> void:
	kind = Kind.HATCH
	target_zone = zone_dest
	target_spawn_id = spawn_id
	display_name = label_text
	prompt_text = "[E] " + label_text
	interact_radius = 3.1

	if model_glb != "":
		HD2DSceneHelper.spawn_glb(self, model_glb, Vector3.ZERO, rot_y, Vector3.ONE)
	HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 1.4, 0.0), Color(0.95, 0.72, 0.34), 2.0, 6.5)
	_build_prompt(2.5)


func setup_ferry(dest_pos: Vector3, label_text: String) -> void:
	kind = Kind.FERRY
	ferry_dest = dest_pos
	display_name = label_text
	prompt_text = "[E] " + label_text
	interact_radius = 3.4
	_build_prompt(2.4)


func setup_valve(valve_id: String, label_text: String, rot_y: float = 0.0) -> void:
	kind = Kind.VALVE
	interact_id = valve_id
	display_name = label_text
	prompt_text = "[E] 关闭 " + label_text
	interact_radius = 2.8

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/gas_valve_pipe.glb", Vector3.ZERO, rot_y, Vector3.ONE, Vector3(1.1, 2.0, 1.0))
	_brazier_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 1.85, 0.4), Color(0.32, 0.92, 1.0), 3.4, 8.5)
	_is_lit = not GameManager.valves_closed.has(valve_id)  # lit = gas currently leaking
	_brazier_light.visible = _is_lit
	_build_prompt(2.65)


func setup_clue(clue_id: String, title_text: String, lines: Array[String], glow_col: Color = Color(0.95, 0.84, 0.48), cb: Callable = Callable()) -> void:
	kind = Kind.CLUE
	interact_id = clue_id
	display_name = title_text
	prompt_text = "[E] 阅读 / 调查：" + title_text
	dialogue_lines = lines
	on_interact_cb = cb
	interact_radius = 2.8

	# Subtle floating pixel glint marker so players spot inspectable evidence/grates cleanly
	_brazier_flame = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = glow_col
	mat.emission_enabled = true
	mat.emission = glow_col
	mat.emission_energy_multiplier = 3.2
	sm.material = mat
	_brazier_flame.mesh = sm
	_brazier_flame.position = Vector3(0.0, 1.05, 0.0)
	add_child(_brazier_flame)
	_build_prompt(2.1)


func setup_shortcut_gate(gate_id: String, label_text: String, unlock_min_x: float, rot_y: float = 90.0) -> void:
	kind = Kind.SHORTCUT_GATE
	interact_id = gate_id
	display_name = label_text
	prompt_text = "[E] 检查铁栅门"
	interact_radius = 3.2
	_gate_unlock_min_x = unlock_min_x

	_gate_body = HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_grate_gate.glb", Vector3.ZERO, rot_y, Vector3.ONE, Vector3(0.8, 3.2, 3.8))
	if GameManager.shortcuts_unlocked.has(gate_id):
		_gate_body.queue_free()
		_gate_body = null
		_is_lit = true
	_build_prompt(3.4)


func _build_prompt(height: float) -> void:
	_prompt_label = Label3D.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["Songti SC", "STSong", "Noto Serif CJK SC", "PingFang SC"])
	_prompt_label.font = sys_font
	_prompt_label.text = prompt_text
	_prompt_label.position = Vector3(0.0, height, 0.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 32
	_prompt_label.pixel_size = 0.0085
	_prompt_label.modulate = Color(0.98, 0.92, 0.72)
	_prompt_label.outline_size = 9
	_prompt_label.outline_modulate = Color(0.05, 0.04, 0.04, 0.95)
	_prompt_label.visible = false
	add_child(_prompt_label)


func set_highlighted(active: bool) -> void:
	if _prompt_label == null:
		return
	if kind == Kind.BRAZIER and _is_lit:
		_prompt_label.visible = false
		return
	if kind == Kind.VALVE and not _is_lit:
		_prompt_label.visible = false
		return
	if kind == Kind.SHORTCUT_GATE and _is_lit:
		_prompt_label.visible = false
		return
	if (kind == Kind.LOOT_CHEST or kind == Kind.WINCH) and _is_lit:
		_prompt_label.visible = false
		return
	_prompt_label.visible = active


func setup_custom(title_text: String, prompt: String, cb: Callable, glow_col: Color = Color(0.95, 0.86, 0.56)) -> void:
	kind = Kind.CUSTOM
	display_name = title_text
	prompt_text = "[E] " + prompt
	on_interact_cb = cb
	interact_radius = 3.0

	_brazier_flame = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = glow_col
	mat.emission_enabled = true
	mat.emission = glow_col
	mat.emission_energy_multiplier = 2.8
	sm.material = mat
	_brazier_flame.mesh = sm
	_brazier_flame.position = Vector3(0.0, 1.1, 0.0)
	add_child(_brazier_flame)
	_build_prompt(2.2)


func setup_loot_chest(chest_id: String, title_text: String, cb: Callable, rot_y: float = 0.0) -> void:
	kind = Kind.LOOT_CHEST
	interact_id = chest_id
	display_name = title_text
	prompt_text = "[E] 打开 " + title_text
	on_interact_cb = cb
	interact_radius = 2.8

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/loot_chest.glb", Vector3.ZERO, rot_y, Vector3.ONE, Vector3(1.2, 0.9, 0.8))
	_is_lit = bool(GameManager.world_flags.get("chest_" + chest_id, false))
	if not _is_lit:
		_brazier_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 1.15, 0.0), Color(1.0, 0.84, 0.42), 1.8, 5.5)
	_build_prompt(1.9)


func setup_winch(winch_id: String, title_text: String, cb: Callable, rot_y: float = 0.0) -> void:
	kind = Kind.WINCH
	interact_id = winch_id
	display_name = title_text
	prompt_text = "[E] 扳动 " + title_text
	on_interact_cb = cb
	interact_radius = 3.0

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/drawbridge_winch.glb", Vector3.ZERO, rot_y, Vector3.ONE, Vector3(1.4, 1.8, 1.2))
	_is_lit = GameManager.shortcuts_unlocked.has(winch_id)
	if not _is_lit:
		_brazier_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 1.8, 0.0), Color(0.42, 0.92, 1.0), 2.2, 6.5)
	_build_prompt(2.5)


func interact() -> void:
	match kind:
		Kind.NPC:
			AudioManager.play_sfx("ui_blip", -4.0)
			if on_interact_cb.is_valid():
				on_interact_cb.call()
			else:
				GameManager.start_dialogue(display_name, dialogue_lines)
		Kind.CUSTOM:
			AudioManager.play_sfx("ui_blip", -4.0)
			if on_interact_cb.is_valid():
				on_interact_cb.call()
		Kind.LOOT_CHEST:
			if _is_lit:
				return
			_is_lit = true
			GameManager.world_flags["chest_" + interact_id] = true
			if _brazier_light:
				_brazier_light.visible = false
			if _prompt_label:
				_prompt_label.visible = false
			AudioManager.play_sfx("brazier", -3.0)
			if on_interact_cb.is_valid():
				on_interact_cb.call()
		Kind.WINCH:
			if _is_lit:
				return
			_is_lit = true
			GameManager.shortcuts_unlocked[interact_id] = true
			if _brazier_light:
				_brazier_light.visible = false
			if _prompt_label:
				_prompt_label.visible = false
			AudioManager.play_sfx("brazier", -1.5)
			if on_interact_cb.is_valid():
				on_interact_cb.call()
		Kind.BRAZIER:
			ignite()
		Kind.PORTAL:
			AudioManager.play_sfx("brazier", -2.0)
			GameManager.travel_to(target_zone, target_spawn_id)
		Kind.HATCH:
			AudioManager.play_sfx("ui_blip", -2.0)
			GameManager.travel_to(target_zone, target_spawn_id)
		Kind.FERRY:
			var pl := get_tree().get_first_node_in_group("player") as CharacterBody3D
			if pl:
				AudioManager.play_sfx("step_water", -2.0)
				pl.global_position = ferry_dest
				pl.velocity = Vector3.ZERO
				GameManager.toast_requested.emit("罗德撑篙将平底船悄悄划过了河道。")
		Kind.VALVE:
			if _is_lit:
				_is_lit = false
				if _brazier_light:
					_brazier_light.visible = false
				if _prompt_label:
					_prompt_label.visible = false
				AudioManager.play_sfx("brazier", -2.5)
				GameManager.close_gas_valve(interact_id)
		Kind.CLUE:
			AudioManager.play_sfx("ui_blip", -3.0)
			GameManager.record_clue(interact_id, display_name)
			if on_interact_cb.is_valid():
				on_interact_cb.call()
			else:
				GameManager.start_dialogue(display_name, dialogue_lines)
		Kind.SHORTCUT_GATE:
			if _is_lit:
				return
			var pl := get_tree().get_first_node_in_group("player") as Node3D
			var has_crowbar: bool = bool(GameManager.world_flags.get("has_crowbar", false))
			if (pl and pl.global_position.x >= _gate_unlock_min_x) or has_crowbar:
				_is_lit = true
				GameManager.shortcuts_unlocked[interact_id] = true
				if _gate_body and is_instance_valid(_gate_body):
					_gate_body.queue_free()
					_gate_body = null
				if _prompt_label:
					_prompt_label.visible = false
				AudioManager.play_sfx("brazier", -2.0)
				GameManager.toast_requested.emit("拉开了铁栅门插销，暗渠捷径已打通")
			else:
				AudioManager.play_sfx("ui_blip", -5.0)
				GameManager.start_dialogue("生锈铁栅门", ["门闩从东侧酒窖里面插死了。要么绕到东边拉开，要么在暗渠里找根结实点的撬棍。"])


func ignite() -> void:
	if kind != Kind.BRAZIER or _is_lit:
		return
	_is_lit = true
	_apply_brazier_visual()
	AudioManager.play_sfx("brazier", -1.5)
	AudioManager.duck_bgm(0.6)
	GameManager.light_brazier(interact_id, global_position)


func _apply_brazier_visual() -> void:
	if _brazier_flame:
		_brazier_flame.visible = _is_lit
	if _brazier_light:
		_brazier_light.visible = _is_lit
	if _brazier_particles:
		_brazier_particles.emitting = _is_lit
	if _prompt_label and _is_lit:
		_prompt_label.visible = false


func _process(delta: float) -> void:
	_time += delta
	if _sprite:
		_sprite.position.y = sin(_time * 2.4 + global_position.x) * 0.03
	if _npc_model and is_instance_valid(_npc_model):
		var breath := 1.0 + sin(_time * 2.2 + global_position.x) * 0.015
		_npc_model.scale = Vector3(1.0, breath, 1.0)
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl and pl.is_inside_tree() and is_inside_tree():
			var d := pl.global_position - global_position
			d.y = 0.0
			if d.length() < 6.5 and d.length() > 0.2:
				var target_yaw := atan2(d.x, d.z)
				_npc_model.rotation.y = lerp_angle(_npc_model.rotation.y, target_yaw, clampf(delta * 5.0, 0.0, 1.0))
	if kind == Kind.BRAZIER and _brazier_flame and _is_lit:
		_brazier_flame.scale = Vector3.ONE * (1.0 + sin(_time * 8.0) * 0.12)
		_brazier_light.light_energy = 3.5 + sin(_time * 6.5) * 0.45
	elif kind == Kind.CLUE and _brazier_flame:
		_brazier_flame.position.y = 1.05 + sin(_time * 4.0) * 0.12
