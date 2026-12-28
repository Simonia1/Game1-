extends Camera3D
class_name HD2DCamera

@export var target_path: NodePath
@export var base_offset: Vector3 = Vector3(0.0, 9.4, 19.6)
@export var follow_speed: float = 6.5

var target: Node3D
var secondary_focus: Node3D = null
var secondary_weight: float = 0.0
var title_showcase_mode: bool = false
var _showcase_t: float = 0.0
var _orbit_angles: Array[float] = [0.0, -20.0, 20.0]
var _orbit_idx: int = 0
var _current_yaw_deg: float = 0.0
var _cinematic_yaw_offset: float = 0.0
var _cinematic_zoom: float = 1.0
var _focus_override: Vector3 = Vector3.ZERO
var _focus_weight: float = 0.0
var _shake_trauma: float = 0.0
var _vista_blend: float = 0.0
var _cam_attrs: CameraAttributesPractical


func _ready() -> void:
	fov = 30.0
	near = 0.2
	far = 360.0

	_cam_attrs = CameraAttributesPractical.new()
	_cam_attrs.dof_blur_far_enabled = true
	_cam_attrs.dof_blur_far_distance = 22.0
	_cam_attrs.dof_blur_far_transition = 9.5
	_cam_attrs.dof_blur_near_enabled = true
	_cam_attrs.dof_blur_near_distance = 9.5
	_cam_attrs.dof_blur_near_transition = 4.2
	_cam_attrs.dof_blur_amount = 0.22
	attributes = _cam_attrs

	GameManager.settings_changed.connect(_apply_camera_preset)
	_apply_camera_preset()

	if target_path != NodePath():
		target = get_node_or_null(target_path)


func _apply_camera_preset() -> void:
	match GameManager.camera_height_preset:
		0:
			base_offset = Vector3(0.0, 8.2, 18.0)
			fov = 31.0
		2:
			base_offset = Vector3(0.0, 11.8, 21.8)
			fov = 30.0
		_:
			# Authentic Octopath Traveler II low-angle diorama perspective (shows tall facades, bridges & rich parallax!)
			base_offset = Vector3(0.0, 9.4, 19.6)
			fov = 30.0


func set_title_showcase(enabled: bool) -> void:
	title_showcase_mode = enabled
	_showcase_t = 0.0
	if enabled:
		# Sweeping wide-angle panoramic orbit over the entire Aldervale valley, Stone Bridge & 360-deg Mountain Basin!
		fov = 56.0
		far = 420.0
		_cam_attrs.dof_blur_near_enabled = false
		_cam_attrs.dof_blur_far_enabled = true
		_cam_attrs.dof_blur_far_distance = 125.0
		_cam_attrs.dof_blur_far_transition = 65.0
		_cam_attrs.dof_blur_amount = 0.042
		_update_title_orbit(0.0)
	else:
		far = 360.0
		_cam_attrs.dof_blur_near_enabled = true
		_cam_attrs.dof_blur_far_transition = 9.5
		_cam_attrs.dof_blur_amount = 0.22
		_apply_camera_preset()


func _update_title_orbit(t: float) -> void:
	# Continuous majestic 360-degree wide-angle rotation framing Aldervale, the Rose Abbey spires piercing the blue clouded sky, & distant mountains!
	var center := Vector3(1.5, 5.8, -6.5)
	var angle := deg_to_rad(-14.0) + t * 0.11
	var radius := 50.0 + sin(t * 0.16) * 4.2
	var height := 15.2 + cos(t * 0.21) * 1.8
	global_position = Vector3(
		center.x + sin(angle) * radius,
		height,
		center.z + cos(angle) * radius
	)
	var look_pt := center + Vector3(sin(t * 0.14) * 2.4, 5.8, cos(t * 0.14) * 1.8)
	look_at(look_pt, Vector3.UP)
	_cam_attrs.dof_blur_far_distance = global_position.distance_to(look_pt) + 110.0


func _get_landmark_vista_weight() -> float:
	if target == null or GameManager.current_zone != "village":
		return 0.0
	var p := target.global_position
	# Dramatic Octopath-style upward vista whenever exploring the North-East Priory Courtyard beneath the Rose Abbey Cliff!
	if p.x >= 16.0 and p.x <= 48.0 and p.z <= -21.0 and p.z >= -44.0:
		return 1.0
	return 0.0


func set_target(node: Node3D, second_target: Node3D = null, second_w: float = 0.0) -> void:
	target = node
	secondary_focus = second_target
	secondary_weight = second_w
	if target and not title_showcase_mode:
		_vista_blend = _get_landmark_vista_weight()
		var fpt := _compute_focus_point() + Vector3(0.0, 4.6 * _vista_blend, -2.4 * _vista_blend)
		var eff_off := base_offset + Vector3(0.0, -3.2 * _vista_blend, 11.8 * _vista_blend)
		global_position = fpt + eff_off
		look_at(fpt, Vector3.UP)


func _compute_focus_point() -> Vector3:
	var base_pt := target.global_position + Vector3(0, 1.15, 0)
	if secondary_focus and is_instance_valid(secondary_focus) and secondary_weight > 0.01:
		base_pt = base_pt.lerp(secondary_focus.global_position + Vector3(0, 1.6, 0), secondary_weight)
	return base_pt.lerp(_focus_override, _focus_weight)


func add_shake(amount: float) -> void:
	_shake_trauma = clamp(_shake_trauma + amount, 0.0, 1.0)


func cycle_orbit_angle() -> void:
	_orbit_idx = (_orbit_idx + 1) % _orbit_angles.size()


func trigger_cinematic_focus(world_point: Vector3, zoom: float = 0.78, yaw_deg: float = 12.0, duration: float = 0.9) -> void:
	_focus_override = world_point
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_focus_weight", 0.55, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_cinematic_zoom", zoom, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_cinematic_yaw_offset", yaw_deg, 0.28).set_trans(Tween.TRANS_SINE)

	var tw_back := create_tween().set_parallel(true)
	tw_back.tween_interval(duration)
	tw_back.chain().tween_property(self, "_focus_weight", 0.0, 0.45).set_trans(Tween.TRANS_CUBIC)
	tw_back.parallel().tween_property(self, "_cinematic_zoom", 1.0, 0.45).set_trans(Tween.TRANS_CUBIC)
	tw_back.parallel().tween_property(self, "_cinematic_yaw_offset", 0.0, 0.45).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if title_showcase_mode:
		_showcase_t += delta
		_update_title_orbit(_showcase_t)
		return

	if target == null:
		return

	var desired_yaw := _orbit_angles[_orbit_idx] + _cinematic_yaw_offset
	_current_yaw_deg = lerp(_current_yaw_deg, desired_yaw, delta * 4.5)
	_vista_blend = lerp(_vista_blend, _get_landmark_vista_weight(), delta * 3.2)

	var eff_offset := base_offset + Vector3(0.0, -3.2 * _vista_blend, 11.8 * _vista_blend)
	var rotated_offset := eff_offset.rotated(Vector3.UP, deg_to_rad(_current_yaw_deg)) * _cinematic_zoom
	var focus_pt := _compute_focus_point() + Vector3(0.0, 4.6 * _vista_blend, -2.4 * _vista_blend)
	var desired_pos := focus_pt + rotated_offset

	global_position = global_position.lerp(desired_pos, clamp(delta * follow_speed, 0.0, 1.0))

	var dist := global_position.distance_to(focus_pt)
	_cam_attrs.dof_blur_far_distance = dist + 6.5 + 34.0 * _vista_blend
	_cam_attrs.dof_blur_near_distance = max(4.2, dist - 5.2)

	var shake_vec := Vector3.ZERO
	if _shake_trauma > 0.001:
		var s := _shake_trauma * _shake_trauma * 0.35
		shake_vec = Vector3(randf_range(-s, s), randf_range(-s, s), 0.0)
		_shake_trauma = max(0.0, _shake_trauma - delta * 2.8)

	look_at(focus_pt + shake_vec, Vector3.UP)
