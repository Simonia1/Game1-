extends Node3D

var _player: PlayerController
var _camera: HD2DCamera
var _hud: GameHUD
var _zone_holder: Node3D
var _is_transitioning: bool = false


func _ready() -> void:
	_zone_holder = Node3D.new()
	_zone_holder.name = "ZoneHolder"
	add_child(_zone_holder)

	_player = PlayerController.new()
	_player.name = "LyraPlayer"
	add_child(_player)

	_camera = HD2DCamera.new()
	_camera.name = "HD2DCamera"
	_camera.current = true
	add_child(_camera)

	_player.camera_ref = _camera

	_hud = GameHUD.new()
	_hud.name = "GameHUD"
	_hud.camera_ref = _camera
	_hud.set_player_ref(_player)
	add_child(_hud)

	GameManager.zone_transition_requested.connect(_on_zone_transition)

	# Check optional automated screenshot capture CLI args for visual QA
	var start_zone := "village"
	var start_spawn := ""
	var start_menu := ""
	var screenshot_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--zone="):
			start_zone = arg.trim_prefix("--zone=")
		elif arg.begins_with("--spawn="):
			start_spawn = arg.trim_prefix("--spawn=")
		elif arg.begins_with("--menu="):
			start_menu = arg.trim_prefix("--menu=")
		elif arg.begins_with("--screenshot="):
			screenshot_path = arg.trim_prefix("--screenshot=")

	_load_zone(start_zone, start_spawn)

	if screenshot_path != "":
		_hud.hide_title_immediately()
		if start_menu == "map" and _hud._menus:
			_hud._menus.open_map()
		elif start_menu == "party" and _hud._menus:
			_hud._menus.open_party()
		_capture_and_quit(screenshot_path)


func _load_zone(zone_name: String, spawn_id: String = "") -> void:
	for child in _zone_holder.get_children():
		child.queue_free()

	GameManager.current_zone = zone_name
	GameManager.boss_status_changed.emit(false, "", 0.0, 1.0, 1)

	if zone_name == "sanctum":
		var sanctum := EclipseSanctumZone.new()
		sanctum.name = "EclipseSanctum"
		_zone_holder.add_child(sanctum)
		sanctum.build_zone(_player, _camera)
		if GameManager.game_started:
			_hud.show_zone_banner("北林古坛")
	elif zone_name == "sewer":
		var sewer := UndergroundSewerZone.new()
		sewer.name = "UndergroundSewer"
		_zone_holder.add_child(sewer)
		sewer.build_zone(_player, _camera, spawn_id)
		if GameManager.game_started:
			_hud.show_zone_banner("地下暗渠与地窖")
	else:
		var village := AldervaleVillageZone.new()
		village.name = "AldervaleVillage"
		_zone_holder.add_child(village)
		village.build_zone(_player, _camera, spawn_id)
		if GameManager.game_started:
			_hud.show_zone_banner("桤木谷")


func _on_zone_transition(target_zone: String, spawn_id: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.28).finished
	_load_zone(target_zone, spawn_id)
	await _hud.play_fade(0.0, 0.38).finished
	_is_transitioning = false


func _capture_and_quit(out_path: String) -> void:
	for _i in range(18):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(out_path)
		print("SAVED_SCREENSHOT: " + out_path)
	get_tree().quit()
