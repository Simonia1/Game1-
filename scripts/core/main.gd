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
	GameManager.time_toggle_requested.connect(_on_time_toggle_requested)
	GameManager.return_to_title_requested.connect(_on_return_to_title)
	_hud.new_game_requested.connect(_on_new_game_requested)

	# Optional automated screenshot capture CLI args for visual QA
	var start_zone := "village"
	var start_spawn := ""
	var start_menu := ""
	var start_time := ""
	var screenshot_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--zone="):
			start_zone = arg.trim_prefix("--zone=")
		elif arg.begins_with("--spawn="):
			start_spawn = arg.trim_prefix("--spawn=")
		elif arg.begins_with("--menu="):
			start_menu = arg.trim_prefix("--menu=")
		elif arg.begins_with("--time="):
			start_time = arg.trim_prefix("--time=")
		elif arg.begins_with("--screenshot="):
			screenshot_path = arg.trim_prefix("--screenshot=")

	if start_time == "day":
		GameManager.is_night = false
	elif start_time == "night":
		GameManager.is_night = true
	else:
		# Atmospheric night-lit Aldervale Stone Bridge for scenic Title Screen backdrop!
		GameManager.is_night = true

	if screenshot_path != "" and start_menu != "title" and start_menu != "pov":
		GameManager.start_new_game("lyra")
		if start_time == "day":
			GameManager.is_night = false
		elif start_time == "night":
			GameManager.is_night = true
		_camera.set_title_showcase(false)
		_load_zone(start_zone, start_spawn)
		_hud.hide_title_immediately()
		# Seed one example side quest too when screenshotting the [0] Quest Panel
		if start_menu == "quests":
			GameManager.start_quest("bridge_crossing", "石桥过河的抉择", "main", "卫兵维尔",
				"石桥南端守兵维尔拦住了去路。可以花钱贿赂、亮公文威吓、直接打晕，或另寻渡船与地下暗渠绕行。",
				"影响维尔生死、格雷格动向与托比安危", true)
			GameManager.start_quest("moldy_grain", "发霉的救济麦", "side", "产婆阿格尼丝",
				"磨坊低价卖给难民营的黑麦粉里掺了矿场石膏粉，得去磨坊和阿格尼丝那儿查清。",
				"解锁强效清毒散药方与民食旁证", true)
			GameManager.start_quest("toby_sketches", "墙角的炭笔画", "side", "哑童托比",
				"不会说话的小孩托比在钟楼下用炭条画了案发夜的石桥，深夜或起风声时听说他会躲去河东。",
				"可能藏有马提亚临终留下的关键物证", true)
			_hud._menus.open_quests()
		elif start_menu == "map":
			_hud._menus.open_map()
		elif start_menu == "map_sewer":
			_hud._menus.open_map()
			_hud._menus._map_tab = 1
			_hud._menus._update_map_tabs()
			_hud._menus._map_canvas.queue_redraw()
		elif start_menu == "map_province":
			_hud._menus.open_map()
			_hud._menus._map_tab = 2
			_hud._menus._update_map_tabs()
			_hud._menus._map_canvas.queue_redraw()
		elif start_menu == "party":
			_hud._menus.open_party()
		elif start_menu == "pause":
			_hud._menus.open_pause()
		elif start_menu == "dialogue":
			GameManager.start_dialogue("卫兵维尔", [
				"站住。副执事马尔科交代过，眼下冬至大审将近，生面孔过石桥一律盘查登记。要么按老规矩意思一下，要么乖乖回南岸呆着。"
			])
		elif start_menu == "dialogue_ada":
			GameManager.start_dialogue("文书艾达", [
				"我奉圣多马审计署公文来查马提亚司铎失联一案。你要是手里有修道院或酒馆的实情，不妨摊开来说。"
			])
		_capture_and_quit(screenshot_path)
		return

	# Normal launch (or title/pov screenshot): Live 3D scenic Aldervale Stone Bridge backdrop!
	GameManager.game_started = false
	_load_zone("village", "")
	_player.visible = false
	_camera.set_title_showcase(true)
	_hud.show_title_screen()
	if screenshot_path != "":
		if start_menu == "pov":
			_hud._title_main_box.visible = false
			_hud._pov_select_panel.visible = true
			_hud._refresh_pov_selector()
		_capture_and_quit(screenshot_path)


func _on_new_game_requested(protagonist_id: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.32).finished
	var spawn_id := GameManager.start_new_game(protagonist_id)
	_player.visible = true
	_camera.set_title_showcase(false)
	_load_zone("village", spawn_id)
	_hud.hide_title_immediately()
	await _hud.play_fade(0.0, 0.35).finished
	_is_transitioning = false
	_hud.show_zone_banner("桤木谷  %s" % GameManager.get_time_label())


func _on_return_to_title() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.32).finished
	GameManager.game_started = false
	GameManager.is_night = true
	_load_zone("village", "")
	_player.visible = false
	_camera.set_title_showcase(true)
	_hud.show_title_screen()
	await _hud.play_fade(0.0, 0.38).finished
	_is_transitioning = false


func _on_time_toggle_requested(spawn_id: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.35).finished
	GameManager.is_night = not GameManager.is_night
	GameManager.time_of_day_changed.emit(GameManager.is_night)
	_load_zone(GameManager.current_zone, spawn_id)
	await _hud.play_fade(0.0, 0.38).finished
	_is_transitioning = false
	_hud.show_zone_banner("桤木谷  %s" % GameManager.get_time_label())


func _load_zone(zone_name: String, spawn_id: String = "") -> void:
	for child in _zone_holder.get_children():
		child.queue_free()

	GameManager.current_zone = zone_name
	GameManager.boss_status_changed.emit(false, "", 0.0, 1.0, 1)

	if zone_name == "sanctum":
		GameManager.unlock_waypoint("sanctum", "北林古坛")
		var sanctum := EclipseSanctumZone.new()
		sanctum.name = "EclipseSanctum"
		_zone_holder.add_child(sanctum)
		sanctum.build_zone(_player, _camera)
		if GameManager.game_started:
			_hud.show_zone_banner("北林古坛")
	elif zone_name == "sewer":
		GameManager.unlock_waypoint("sewer", "地下暗渠")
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
			_hud._refresh_time_badge()


func _on_zone_transition(target_zone: String, spawn_id: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.30).finished
	_load_zone(target_zone, spawn_id)
	await _hud.play_fade(0.0, 0.35).finished
	_is_transitioning = false


func _capture_and_quit(out_path: String) -> void:
	for _i in range(18):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(out_path)
		print("SAVED_SCREENSHOT: " + out_path)
	get_tree().quit()
