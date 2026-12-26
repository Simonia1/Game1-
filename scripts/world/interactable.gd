extends Node3D
class_name WorldInteractable

enum Kind { NPC, BRAZIER, PORTAL }

@export var kind: Kind = Kind.NPC
@export var interact_id: String = ""
@export var display_name: String = "Traveler"
@export var prompt_text: String = "[E] Talk"
@export var dialogue_lines: Array[String] = []
@export var target_zone: String = "sanctum"
@export var interact_radius: float = 2.6

var _is_lit: bool = false
var _brazier_light: OmniLight3D
var _brazier_flame: MeshInstance3D
var _brazier_particles: GPUParticles3D
var _sprite: Sprite3D
var _prompt_label: Label3D
var _base_y: float = 0.0
var _time: float = 0.0


func setup_npc(npc_name: String, frame_index: int, lines: Array[String]) -> void:
	kind = Kind.NPC
	display_name = npc_name
	prompt_text = "[E] 与 " + npc_name + " 对话"
	dialogue_lines = lines

	_sprite = Sprite3D.new()
	_sprite.texture = load("res://assets/sprites/npcs.png")
	_sprite.hframes = 3
	_sprite.vframes = 1
	_sprite.frame = clampi(frame_index, 0, 2)
	_sprite.pixel_size = 0.042
	_sprite.centered = false
	_sprite.offset = Vector2(-24, 0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)
	_build_prompt(2.35)


func setup_brazier(brazier_id: String, start_lit: bool = false) -> void:
	kind = Kind.BRAZIER
	interact_id = brazier_id
	display_name = "星火盆"
	prompt_text = "[E] 重燃星火盆"
	interact_radius = 2.8

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/astral_brazier.glb", Vector3.ZERO, 0.0, Vector3.ONE, Vector3(1.0, 1.4, 1.0))

	# Glowing starlight flame crystal sitting inside the bronze bowl
	_brazier_flame = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.56
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.85, 0.42)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.78, 0.30)
	fmat.emission_energy_multiplier = 4.2
	sphere.material = fmat
	_brazier_flame.mesh = sphere
	_brazier_flame.position = Vector3(0.0, 1.65, 0.0)
	add_child(_brazier_flame)

	_brazier_light = HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.0, 0.0), Color(1.0, 0.80, 0.36), 4.2, 14.0)
	_brazier_particles = HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 1.8, 0.0), Vector3(0.35, 0.5, 0.35), Color(1.0, 0.88, 0.44), 18)

	_is_lit = start_lit or GameManager.braziers_lit.has(brazier_id)
	_apply_brazier_visual()
	_build_prompt(2.6)


func setup_portal(zone_dest: String, label_text: String) -> void:
	kind = Kind.PORTAL
	target_zone = zone_dest
	display_name = label_text
	prompt_text = "[E] 前往 " + label_text
	interact_radius = 3.4

	HD2DSceneHelper.spawn_glb(self, "res://assets/models/moon_gate.glb", Vector3.ZERO, 0.0, Vector3.ONE)

	# Glowing swirling Moon-Gate vortex plane inside arch!
	var vortex := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(3.8, 3.8)
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/portal_vortex.gdshader")
	plane.material = smat
	vortex.mesh = plane
	vortex.position = Vector3(0.0, 2.85, 0.0)
	add_child(vortex)

	HD2DSceneHelper.add_warm_lantern_light(self, Vector3(0.0, 2.8, 1.0), Color(0.35, 0.90, 1.0), 4.6, 15.0)
	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 2.6, 0.5), Vector3(2.2, 2.0, 1.2), Color(0.45, 0.95, 1.0), 28)
	_build_prompt(5.4)


func _build_prompt(height: float) -> void:
	_prompt_label = Label3D.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Heiti SC", "Microsoft YaHei", "Noto Sans CJK SC"])
	_prompt_label.font = sys_font
	_prompt_label.text = prompt_text
	_prompt_label.position = Vector3(0.0, height, 0.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 34
	_prompt_label.pixel_size = 0.009
	_prompt_label.modulate = Color(1.0, 0.93, 0.68)
	_prompt_label.outline_size = 10
	_prompt_label.outline_modulate = Color(0.08, 0.08, 0.14, 0.95)
	_prompt_label.visible = false
	add_child(_prompt_label)


func set_highlighted(active: bool) -> void:
	if _prompt_label == null:
		return
	if kind == Kind.BRAZIER and _is_lit:
		_prompt_label.visible = false
		return
	_prompt_label.visible = active


func interact() -> void:
	match kind:
		Kind.NPC:
			AudioManager.play_sfx("ui_blip", -4.0)
			GameManager.start_dialogue(display_name, dialogue_lines)
		Kind.BRAZIER:
			ignite()
		Kind.PORTAL:
			AudioManager.play_sfx("brazier", -2.0)
			GameManager.travel_to(target_zone)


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
	if _brazier_flame and _is_lit:
		_brazier_flame.scale = Vector3.ONE * (1.0 + sin(_time * 8.0) * 0.12)
		_brazier_light.light_energy = 4.0 + sin(_time * 6.5) * 0.45
