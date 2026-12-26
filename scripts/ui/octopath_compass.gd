extends Control
class_name OctopathCompass

## Classic Octopath Traveler circular antique-brass compass minimap (bottom-right).
## Displays live player heading, river/arena silhouette, unlit braziers, Moon-Gate, and enemies.

var player_ref: Node3D
var serif_font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(118, 118)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 6.0

	var brass := Color(0.74, 0.62, 0.40, 0.92)
	var brass_dim := Color(0.56, 0.47, 0.30, 0.52)
	var dial_bg := Color(0.08, 0.075, 0.065, 0.80)
	var dial_inner := Color(0.12, 0.11, 0.095, 0.55)

	# Soft dark outer rim shadow
	draw_circle(center, radius + 3.0, Color(0.02, 0.02, 0.02, 0.55))
	# Antique parchment-charcoal dial
	draw_circle(center, radius, dial_bg)
	draw_circle(center, radius - 7.0, dial_inner)

	# Stylized subtle map silhouette inside the compass
	if GameManager.current_zone == "village":
		# River band & bridge hint
		draw_rect(Rect2(center.x - radius + 12.0, center.y - 6.0, (radius - 12.0) * 2.0, 9.0), Color(0.14, 0.28, 0.36, 0.45), true)
		draw_rect(Rect2(center.x - 4.0, center.y - 10.0, 8.0, 17.0), Color(0.55, 0.48, 0.38, 0.55), true)
	else:
		# Sanctum circular arena ring
		draw_arc(center, radius * 0.62, 0.0, TAU, 36, Color(0.36, 0.66, 0.72, 0.40), 1.5)

	# Outer & inner antique brass rings
	draw_arc(center, radius, 0.0, TAU, 48, brass, 1.8)
	draw_arc(center, radius - 5.0, 0.0, TAU, 48, brass_dim, 1.0)

	# 16 compass degree ticks around bezel
	for i in range(16):
		var a := i * (TAU / 16.0)
		var is_cardinal := (i % 4 == 0)
		var r0 := radius - (7.5 if is_cardinal else 4.5)
		var r1 := radius - 0.5
		draw_line(
			center + Vector2(cos(a), sin(a)) * r0,
			center + Vector2(cos(a), sin(a)) * r1,
			brass if is_cardinal else brass_dim,
			1.6 if is_cardinal else 1.0
		)

	# North gold triangle pointer at top of brass bezel
	var top_pt := center + Vector2(0.0, -radius - 3.5)
	draw_colored_polygon(PackedVector2Array([
		top_pt + Vector2(0.0, -3.5),
		top_pt + Vector2(4.0, 3.0),
		top_pt + Vector2(-4.0, 3.0),
	]), Color(0.92, 0.78, 0.46, 0.95))

	# Plot nearby world markers relative to player (radar range = 26m)
	if player_ref and is_instance_valid(player_ref):
		var ppos := player_ref.global_position
		var map_scale := (radius - 10.0) / 24.0

		# Interactables (Braziers & Moon-Gate)
		for node in get_tree().get_nodes_in_group("interactables"):
			if not (node is WorldInteractable) or not is_instance_valid(node):
				continue
			var wi := node as WorldInteractable
			var rel := Vector2(wi.global_position.x - ppos.x, wi.global_position.z - ppos.z) * map_scale
			if rel.length() > radius - 11.0:
				rel = rel.normalized() * (radius - 11.0)
			var pt := center + rel
			if wi.kind == WorldInteractable.Kind.PORTAL:
				_draw_diamond(pt, 4.2, Color(0.48, 0.88, 0.94, 0.95))
			elif wi.kind == WorldInteractable.Kind.BRAZIER and not GameManager.braziers_lit.has(wi.interact_id):
				_draw_diamond(pt, 3.2, Color(0.96, 0.78, 0.36, 0.92))
			elif wi.kind == WorldInteractable.Kind.NPC:
				draw_circle(pt, 2.0, Color(0.84, 0.82, 0.72, 0.75))

		# Enemies / Boss
		for node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			var rel := Vector2((node as Node3D).global_position.x - ppos.x, (node as Node3D).global_position.z - ppos.z) * map_scale
			if rel.length() > radius - 11.0:
				rel = rel.normalized() * (radius - 11.0)
			var is_boss := node.has_method("is_boss_unit")
			draw_circle(center + rel, 4.2 if is_boss else 2.4, Color(0.88, 0.32, 0.32, 0.95))

		# Player center directional arrow
		var fdir := Vector2(0.0, 1.0)
		if "facing_dir" in player_ref:
			var fd: Vector3 = player_ref.facing_dir
			if Vector2(fd.x, fd.z).length() > 0.05:
				fdir = Vector2(fd.x, fd.z).normalized()
		var ang := atan2(fdir.y, fdir.x)
		var tip := center + Vector2(cos(ang), sin(ang)) * 6.0
		var left := center + Vector2(cos(ang + 2.35), sin(ang + 2.35)) * 4.5
		var right := center + Vector2(cos(ang - 2.35), sin(ang - 2.35)) * 4.5
		draw_colored_polygon(PackedVector2Array([tip, left, center, right]), Color(0.98, 0.94, 0.82, 1.0))


func _draw_diamond(pt: Vector2, sz: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		pt + Vector2(0, -sz),
		pt + Vector2(sz, 0),
		pt + Vector2(0, sz),
		pt + Vector2(-sz, 0),
	]), col)
