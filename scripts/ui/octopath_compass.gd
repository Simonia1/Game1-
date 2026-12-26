extends Control
class_name OctopathCompass

## 100% OPAQUE pixel-art aged parchment & hammered brass compass minimap.
## All markers are snapped to a crisp 2px pixel grid to match the HD-2D art style!

var player_ref: Node3D
var serif_font: Font
var _dial_tex: Texture2D


func _ready() -> void:
	custom_minimum_size = Vector2(128, 128)
	size = Vector2(128, 128)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial_tex = load("res://assets/ui/compass_dial.png")


func _process(_delta: float) -> void:
	queue_redraw()


func _snap2(v: Vector2) -> Vector2:
	return Vector2(floor(v.x / 2.0) * 2.0, floor(v.y / 2.0) * 2.0)


func _draw_px_rect(pos: Vector2, sz: Vector2, col: Color) -> void:
	draw_rect(Rect2(_snap2(pos), sz), col, true)


func _draw_px_marker(center_pt: Vector2, col: Color, outline: Color = Color(0.10, 0.08, 0.06, 1.0), big: bool = false) -> void:
	var p := _snap2(center_pt)
	if big:
		draw_rect(Rect2(p + Vector2(-4, -4), Vector2(8, 8)), outline, true)
		draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 4)), col, true)
	else:
		draw_rect(Rect2(p + Vector2(-3, -3), Vector2(6, 6)), outline, true)
		draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 4)), col, true)


func _draw() -> void:
	if _dial_tex:
		draw_texture_rect(_dial_tex, Rect2(Vector2.ZERO, Vector2(128, 128)), false)

	var center := Vector2(64.0, 64.0)
	var inner_r := 44.0

	# Hand-drawn sepia-ink cartography terrain silhouette on the opaque parchment
	if GameManager.current_zone == "village":
		# Wide river band with 3 visible crossings (West Barge, Center Stone Bridge, East Footbridge)
		_draw_px_rect(Vector2(20, 56), Vector2(88, 10), Color(0.32, 0.48, 0.56, 0.72))
		_draw_px_rect(Vector2(20, 56), Vector2(88, 2), Color(0.22, 0.32, 0.38, 0.85))
		_draw_px_rect(Vector2(20, 64), Vector2(88, 2), Color(0.22, 0.32, 0.38, 0.85))
		_draw_px_rect(Vector2(58, 52), Vector2(12, 18), Color(0.66, 0.58, 0.44, 1.0))
		_draw_px_rect(Vector2(30, 54), Vector2(6, 14), Color(0.52, 0.40, 0.28, 0.90))
		_draw_px_rect(Vector2(90, 54), Vector2(6, 14), Color(0.52, 0.40, 0.28, 0.90))
	elif GameManager.current_zone == "sewer":
		# Subterranean vaulted canal corridors in dark slate ink
		_draw_px_rect(Vector2(34, 40), Vector2(60, 8), Color(0.24, 0.34, 0.36, 0.85))
		_draw_px_rect(Vector2(36, 40), Vector2(8, 44), Color(0.24, 0.34, 0.36, 0.85))
		_draw_px_rect(Vector2(36, 76), Vector2(56, 8), Color(0.24, 0.34, 0.36, 0.85))
	else:
		# Sanctum carved rune circle in sepia-teal ink
		for i in range(24):
			var a := i * (TAU / 24.0)
			var pt := center + Vector2(cos(a), sin(a)) * 28.0
			_draw_px_rect(pt - Vector2(1, 1), Vector2(2, 2), Color(0.24, 0.44, 0.48, 0.85))

	# Plot nearby world markers relative to player (pixel-snapped!)
	if player_ref and is_instance_valid(player_ref) and player_ref.is_inside_tree():
		var ppos := player_ref.global_position
		var radar_range := 42.0 if GameManager.current_zone == "village" else 28.0
		var map_scale := (inner_r - 6.0) / radar_range

		for node in get_tree().get_nodes_in_group("interactables"):
			if not (node is WorldInteractable) or not is_instance_valid(node) or not node.is_inside_tree():
				continue
			var wi := node as WorldInteractable
			var rel := Vector2(wi.global_position.x - ppos.x, wi.global_position.z - ppos.z) * map_scale
			if rel.length() > inner_r - 6.0:
				rel = rel.normalized() * (inner_r - 6.0)
			var pt := center + rel
			if wi.kind == WorldInteractable.Kind.PORTAL or wi.kind == WorldInteractable.Kind.HATCH or wi.kind == WorldInteractable.Kind.FERRY:
				_draw_px_marker(pt, Color(0.18, 0.78, 0.86, 1.0), Color(0.10, 0.16, 0.22, 1.0), true)
			elif wi.kind == WorldInteractable.Kind.VALVE or (wi.kind == WorldInteractable.Kind.BRAZIER and not GameManager.braziers_lit.has(wi.interact_id)):
				_draw_px_marker(pt, Color(0.95, 0.62, 0.12, 1.0), Color(0.24, 0.12, 0.04, 1.0), false)
			elif wi.kind == WorldInteractable.Kind.CLUE:
				_draw_px_marker(pt, Color(0.95, 0.85, 0.30, 1.0), Color(0.20, 0.14, 0.06, 1.0), false)
			elif wi.kind == WorldInteractable.Kind.NPC:
				_draw_px_marker(pt, Color(0.28, 0.56, 0.34, 1.0), Color(0.12, 0.18, 0.10, 1.0), false)

		for node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D) or not is_instance_valid(node) or not node.is_inside_tree():
				continue
			var rel := Vector2((node as Node3D).global_position.x - ppos.x, (node as Node3D).global_position.z - ppos.z) * map_scale
			if rel.length() > inner_r - 6.0:
				rel = rel.normalized() * (inner_r - 6.0)
			var is_boss := node.has_method("is_boss_unit")
			_draw_px_marker(center + rel, Color(0.84, 0.20, 0.20, 1.0), Color(0.18, 0.04, 0.04, 1.0), is_boss)

		# Player crisp dark-outlined ivory pixel marker + facing dot
		var fdir := Vector2(0.0, 1.0)
		if "facing_dir" in player_ref:
			var fd: Vector3 = player_ref.facing_dir
			if Vector2(fd.x, fd.z).length() > 0.05:
				fdir = Vector2(fd.x, fd.z).normalized()
		_draw_px_rect(center + fdir * 6.0 - Vector2(2, 2), Vector2(4, 4), Color(0.14, 0.10, 0.08, 1.0))
		_draw_px_marker(center, Color(0.98, 0.96, 0.88, 1.0), Color(0.14, 0.10, 0.08, 1.0), true)
