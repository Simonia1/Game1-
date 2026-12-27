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
	GameManager.load_save_requested.connect(_on_continue_game_requested)
	_hud.new_game_requested.connect(_on_new_game_requested)
	_hud.continue_game_requested.connect(_on_continue_game_requested)

	# Optional automated screenshot / QA CLI args
	var start_zone := "village"
	var start_spawn := ""
	var start_menu := ""
	var start_time := ""
	var start_pov := "lyra"
	var start_ending := ""
	var boss_qa := ""
	var screenshot_path := ""
	var run_regression := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--run-regression":
			run_regression = true
		elif arg.begins_with("--zone="):
			start_zone = arg.trim_prefix("--zone=")
		elif arg.begins_with("--spawn="):
			start_spawn = arg.trim_prefix("--spawn=")
		elif arg.begins_with("--menu="):
			start_menu = arg.trim_prefix("--menu=")
		elif arg.begins_with("--time="):
			start_time = arg.trim_prefix("--time=")
		elif arg.begins_with("--pov="):
			start_pov = arg.trim_prefix("--pov=")
		elif arg.begins_with("--ending="):
			start_ending = arg.trim_prefix("--ending=")
		elif arg.begins_with("--boss-qa="):
			boss_qa = arg.trim_prefix("--boss-qa=")
		elif arg.begins_with("--screenshot="):
			screenshot_path = arg.trim_prefix("--screenshot=")

	if run_regression:
		var runner := load("res://tools/verify_full_game.gd")
		var code: int = runner.run_all(self, _player, _camera, _hud)
		get_tree().quit(code)
		return

	if start_time == "day":
		GameManager.is_night = false
	elif start_time == "night":
		GameManager.is_night = true
	else:
		# Sunlit golden-afternoon daytime panorama for the Title Cover!
		GameManager.is_night = false

	if screenshot_path != "" and start_menu != "title" and start_menu != "pov":
		GameManager.start_new_game(start_pov)
		if start_time == "day":
			GameManager.is_night = false
		elif start_time == "night":
			GameManager.is_night = true
		_player.apply_character(start_pov)
		_camera.set_title_showcase(false)
		_load_zone(start_zone, start_spawn)
		_hud.hide_title_immediately()
		if boss_qa == "valentin_p2" and start_zone == "city":
			var city_node := _zone_holder.get_node_or_null("CathedralCity") as CathedralCityZone
			if city_node:
				_player.global_position = Vector3(50.0, 3.15, -7.5)
				city_node._spawn_valentin_final_boss(true)
		if start_ending != "":
			GameManager.trigger_ending(start_ending)
		elif start_menu == "prologue":
			_hud._prologue.play_for_protagonist(start_pov)
		elif start_menu == "quests":
			GameManager.start_quest_by_id("bridge_crossing", true)
			GameManager.start_quest_by_id("moldy_grain", true)
			GameManager.start_quest_by_id("toby_sketches", true)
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
		elif start_menu == "dialogue_ada":
			GameManager.start_dialogue("文书艾达", [
				"我奉圣多马审计署公文来查马提亚司铎失联一案。你要是手里有修道院或酒馆的实情，不妨摊开来说。"
			])
		_capture_and_quit(screenshot_path)
		return

	# Normal launch: Live 3D scenic Aldervale Stone Bridge backdrop!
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


func _input(event: InputEvent) -> void:
	if not GameManager.game_started or GameManager.dialogue_active or GameManager.menu_open or _is_transitioning:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F5 or key.keycode == KEY_F5:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -4.0)
		GameManager.save_game(_player.global_position)
	elif key.physical_keycode == KEY_F9 or key.keycode == KEY_F9:
		get_viewport().set_input_as_handled()
		if GameManager.has_save_file():
			AudioManager.play_sfx("ui_blip", -4.0)
			_on_continue_game_requested()
		else:
			GameManager.toast_requested.emit("尚未找到存档。")


func _on_new_game_requested(protagonist_id: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.32).finished
	var start_info := GameManager.start_new_game(protagonist_id)
	_player.apply_character(protagonist_id)
	_player.visible = true
	_camera.set_title_showcase(false)
	_hud.hide_title_immediately()
	# Play Illustrated Opening Prologue CG Sequence before dropping into the live 3D world!
	GameManager.dialogue_active = true
	_hud._prologue.play_for_protagonist(protagonist_id)
	await _hud.play_fade(0.0, 0.25).finished
	await _hud._prologue.finished
	await _hud.play_fade(1.0, 0.28).finished
	GameManager.dialogue_active = false
	_load_zone(str(start_info["zone"]), str(start_info["spawn"]))
	await _hud.play_fade(0.0, 0.38).finished
	_is_transitioning = false
	_hud.show_zone_banner("%s  %s" % [GameManager.get_region_name(str(start_info["zone"])), GameManager.get_time_label()])


func _on_continue_game_requested() -> void:
	if _is_transitioning or not GameManager.has_save_file():
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.32).finished
	var loaded := GameManager.load_game()
	if loaded.is_empty():
		_is_transitioning = false
		await _hud.play_fade(0.0, 0.30).finished
		GameManager.toast_requested.emit("读档失败，存档文件可能已损坏。")
		return
	_player.apply_character(GameManager.selected_protagonist_id)
	_player.visible = true
	_camera.set_title_showcase(false)
	_load_zone(str(loaded["zone"]), str(loaded["spawn"]))
	if GameManager.has_pending_load_pos:
		_player.global_position = GameManager.last_saved_player_pos
		_player.velocity = Vector3.ZERO
		GameManager.has_pending_load_pos = false
	_hud.hide_title_immediately()
	await _hud.play_fade(0.0, 0.35).finished
	_is_transitioning = false
	_hud.show_zone_banner("%s  %s" % [GameManager.get_region_name(GameManager.current_zone), GameManager.get_time_label()])


func _on_return_to_title() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	await _hud.play_fade(1.0, 0.32).finished
	GameManager.game_started = false
	GameManager.is_night = false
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
	_hud.show_zone_banner("%s  %s" % [GameManager.get_region_name(GameManager.current_zone), GameManager.get_time_label()])


func _load_zone(zone_name: String, spawn_id: String = "") -> void:
	for child in _zone_holder.get_children():
		child.queue_free()

	GameManager.current_zone = zone_name
	GameManager.boss_status_changed.emit(false, "", 0.0, 1.0, 1)

	match zone_name:
		"sanctum":
			GameManager.unlock_waypoint("sanctum", "北林古坛")
			var sanctum := EclipseSanctumZone.new()
			sanctum.name = "EclipseSanctum"
			_zone_holder.add_child(sanctum)
			sanctum.build_zone(_player, _camera)
		"sewer":
			GameManager.unlock_waypoint("sewer", "地下暗渠")
			var sewer := UndergroundSewerZone.new()
			sewer.name = "UndergroundSewer"
			_zone_holder.add_child(sewer)
			sewer.build_zone(_player, _camera, spawn_id)
		"port":
			var port := GreywaterPortZone.new()
			port.name = "GreywaterPort"
			_zone_holder.add_child(port)
			port.build_zone(_player, _camera, spawn_id)
		"quarry":
			var quarry := WhiteStoneQuarryZone.new()
			quarry.name = "WhiteStoneQuarry"
			_zone_holder.add_child(quarry)
			quarry.build_zone(_player, _camera, spawn_id)
		"city":
			var city := CathedralCityZone.new()
			city.name = "CathedralCity"
			_zone_holder.add_child(city)
			city.build_zone(_player, _camera, spawn_id)
		_:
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
	if GameManager.game_started:
		_hud.show_zone_banner("%s  %s" % [GameManager.get_region_name(target_zone), GameManager.get_time_label()])


func _capture_and_quit(out_path: String) -> void:
	for _i in range(18):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(out_path)
		print("SAVED_SCREENSHOT: " + out_path)
	get_tree().quit()
