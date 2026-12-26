extends CanvasLayer
class_name GameHUD

var camera_ref: Camera3D

var _hp_bar: ProgressBar
var _hp_label: Label
var _star_bar: ProgressBar
var _star_label: Label
var _brazier_label: Label
var _objective_label: Label
var _zone_banner: Label
var _toast_label: Label

# Boss HUD
var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_bar: ProgressBar
var _boss_hp_text: Label

# Dialogue Box
var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_lines: Array = []
var _dlg_index: int = 0

# Overlays
var _title_overlay: ColorRect
var _end_overlay: ColorRect
var _end_title: Label
var _end_sub: Label
var _fade_rect: ColorRect
var _float_layer: Control
var _cjk_theme: Theme


func _ready() -> void:
	layer = 10
	_init_cjk_theme()
	_build_ui()

	GameManager.stats_changed.connect(_on_stats_changed)
	GameManager.objective_changed.connect(_on_objective_changed)
	GameManager.dialogue_started.connect(_on_dialogue_started)
	GameManager.boss_status_changed.connect(_on_boss_status)
	GameManager.toast_requested.connect(show_toast)
	GameManager.damage_number_requested.connect(_spawn_damage_number)
	GameManager.game_state_changed.connect(_on_game_state_changed)

	GameManager.emit_stats()
	_on_objective_changed(GameManager.current_objective)


func _init_cjk_theme() -> void:
	_cjk_theme = Theme.new()
	var sys_font := SystemFont.new()
	sys_font.font_names = PackedStringArray(["PingFang SC", "Hiragino Sans GB", "Heiti SC", "STHeiti", "Microsoft YaHei", "Noto Sans CJK SC"])
	sys_font.font_weight = 500
	_cjk_theme.default_font = sys_font


func _make_panel_style(bg: Color = Color(0.06, 0.07, 0.12, 0.84), border: Color = Color(0.84, 0.68, 0.36, 0.92)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_bar_style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(2)
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.theme = _cjk_theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_float_layer)

	# --- 左上角：主角像素头像与状态面板 ---
	var top_left := PanelContainer.new()
	top_left.position = Vector2(20, 18)
	top_left.add_theme_stylebox_override("panel", _make_panel_style())
	root.add_child(top_left)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	top_left.add_child(hbox)

	var portrait := TextureRect.new()
	portrait.texture = load("res://assets/sprites/lyra_portrait.png")
	portrait.custom_minimum_size = Vector2(68, 68)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hbox.add_child(portrait)

	var vstats := VBoxContainer.new()
	vstats.custom_minimum_size = Vector2(215, 0)
	vstats.add_theme_constant_override("separation", 4)
	hbox.add_child(vstats)

	var name_lbl := Label.new()
	name_lbl.text = "莱拉  ·  提灯守望者"
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	vstats.add_child(name_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(210, 16)
	_hp_bar.show_percentage = false
	_hp_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.14, 0.08, 0.12)))
	_hp_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.84, 0.24, 0.34)))
	vstats.add_child(_hp_bar)

	_hp_label = Label.new()
	_hp_label.add_theme_font_size_override("font_size", 12)
	_hp_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.88))
	vstats.add_child(_hp_label)

	_star_bar = ProgressBar.new()
	_star_bar.custom_minimum_size = Vector2(210, 12)
	_star_bar.show_percentage = false
	_star_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.08, 0.12, 0.18)))
	_star_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.32, 0.88, 0.98)))
	vstats.add_child(_star_bar)

	var bottom_row := HBoxContainer.new()
	vstats.add_child(bottom_row)
	_star_label = Label.new()
	_star_label.add_theme_font_size_override("font_size", 12)
	_star_label.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	_star_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(_star_label)

	_brazier_label = Label.new()
	_brazier_label.add_theme_font_size_override("font_size", 12)
	_brazier_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44))
	bottom_row.add_child(_brazier_label)

	# --- 右上角：当前目标与实时操作提示 ---
	var top_right := PanelContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -365
	top_right.offset_right = -20
	top_right.offset_top = 18
	top_right.offset_bottom = 132
	top_right.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.12, 0.78)))
	root.add_child(top_right)

	var rbox := VBoxContainer.new()
	rbox.add_theme_constant_override("separation", 5)
	top_right.add_child(rbox)

	var obj_title := Label.new()
	obj_title.text = "✦ 当前指引"
	obj_title.add_theme_font_size_override("font_size", 13)
	obj_title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
	rbox.add_child(obj_title)

	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 13)
	_objective_label.add_theme_color_override("font_color", Color(0.94, 0.95, 0.98))
	rbox.add_child(_objective_label)

	var ctrl_lbl := Label.new()
	ctrl_lbl.text = "WASD 移动 · J/左键 连斩 · 空格 闪现 · K/右键 星爆 · E 交互 · Q 换视角"
	ctrl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl_lbl.add_theme_font_size_override("font_size", 11)
	ctrl_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
	rbox.add_child(ctrl_lbl)

	# --- 顶部居中：区域横幅 ---
	_zone_banner = Label.new()
	_zone_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_zone_banner.offset_left = -320
	_zone_banner.offset_right = 320
	_zone_banner.offset_top = 24
	_zone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_banner.add_theme_font_size_override("font_size", 24)
	_zone_banner.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
	_zone_banner.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12))
	_zone_banner.add_theme_constant_override("outline_size", 6)
	_zone_banner.modulate.a = 0.0
	root.add_child(_zone_banner)

	# --- 底部居中：Boss 血条 ---
	_boss_panel = PanelContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_panel.offset_left = -270
	_boss_panel.offset_right = 270
	_boss_panel.offset_top = -80
	_boss_panel.offset_bottom = -20
	_boss_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.86), Color(0.38, 0.90, 1.0, 0.95)))
	_boss_panel.visible = false
	root.add_child(_boss_panel)

	var bvbox := VBoxContainer.new()
	_boss_panel.add_child(bvbox)
	var bhdr := HBoxContainer.new()
	bvbox.add_child(bhdr)

	_boss_name_label = Label.new()
	_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_label.add_theme_font_size_override("font_size", 15)
	_boss_name_label.add_theme_color_override("font_color", Color(0.78, 0.96, 1.0))
	bhdr.add_child(_boss_name_label)

	_boss_hp_text = Label.new()
	_boss_hp_text.add_theme_font_size_override("font_size", 13)
	_boss_hp_text.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
	bhdr.add_child(_boss_hp_text)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(490, 16)
	_boss_bar.show_percentage = false
	_boss_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.08, 0.10, 0.16)))
	_boss_bar.add_theme_stylebox_override("fill", _make_bar_style(Color(0.26, 0.82, 0.92)))
	bvbox.add_child(_boss_bar)

	# --- 顶部提示气泡 ---
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_left = -320
	_toast_label.offset_right = 320
	_toast_label.offset_top = 104
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.60))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.10))
	_toast_label.add_theme_constant_override("outline_size", 5)
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)

	# --- 底部对话栏 ---
	_dlg_panel = PanelContainer.new()
	_dlg_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dlg_panel.offset_left = -370
	_dlg_panel.offset_right = 370
	_dlg_panel.offset_top = -158
	_dlg_panel.offset_bottom = -22
	_dlg_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.06, 0.12, 0.92)))
	_dlg_panel.visible = false
	root.add_child(_dlg_panel)

	var dvbox := VBoxContainer.new()
	dvbox.add_theme_constant_override("separation", 6)
	_dlg_panel.add_child(dvbox)

	_dlg_speaker = Label.new()
	_dlg_speaker.add_theme_font_size_override("font_size", 16)
	_dlg_speaker.add_theme_color_override("font_color", Color(1.0, 0.86, 0.48))
	dvbox.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text.add_theme_font_size_override("font_size", 15)
	_dlg_text.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98))
	dvbox.add_child(_dlg_text)

	var dhint := Label.new()
	dhint.text = "[E / 回车 / 空格] 继续"
	dhint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dhint.add_theme_font_size_override("font_size", 12)
	dhint.add_theme_color_override("font_color", Color(0.65, 0.80, 0.92))
	dvbox.add_child(dhint)

	# --- 标题界面（半透明覆盖在实时渲染的 3D HD-2D 暮光小镇之上）---
	_title_overlay = ColorRect.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.color = Color(0.03, 0.04, 0.09, 0.54)
	root.add_child(_title_overlay)

	var tcenter := CenterContainer.new()
	tcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(tcenter)

	var tcard := PanelContainer.new()
	tcard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.06, 0.12, 0.88), Color(0.92, 0.76, 0.42)))
	tcenter.add_child(tcard)

	var tvbox := VBoxContainer.new()
	tvbox.custom_minimum_size = Vector2(540, 0)
	tvbox.add_theme_constant_override("separation", 12)
	tcard.add_child(tvbox)

	var t_sub := Label.new()
	t_sub.text = "✦  HD-2D 奇幻实时动作冒险  ✦"
	t_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_sub.add_theme_font_size_override("font_size", 13)
	t_sub.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	tvbox.add_child(t_sub)

	var t_main := Label.new()
	t_main.text = "提灯者：星穹圣林"
	t_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_main.add_theme_font_size_override("font_size", 36)
	t_main.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	tvbox.add_child(t_main)

	var t_en := Label.new()
	t_en.text = "LANTERNBOUND · ASHES OF THE ASTRAL GROVE"
	t_en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_en.add_theme_font_size_override("font_size", 12)
	t_en.add_theme_color_override("font_color", Color(0.75, 0.72, 0.64))
	tvbox.add_child(t_en)

	var t_desc := Label.new()
	t_desc.text = "重燃暮光河畔小镇「桤木谷」的星火盆，驾驭实时三段星刃连斩与星界闪现，踏入月门击碎空蚀。"
	t_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_desc.add_theme_font_size_override("font_size", 14)
	t_desc.add_theme_color_override("font_color", Color(0.88, 0.90, 0.96))
	tvbox.add_child(t_desc)

	var start_btn := Button.new()
	start_btn.text = "✦  踏上旅途  ✦"
	start_btn.custom_minimum_size = Vector2(240, 44)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.pressed.connect(func():
		AudioManager.play_sfx("brazier", -2.0)
		GameManager.game_started = true
		_title_overlay.visible = false
		show_zone_banner("暮光河畔 · 桤木谷")
	)
	tvbox.add_child(start_btn)

	# --- 胜利 / 战败界面 ---
	_end_overlay = ColorRect.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.color = Color(0.03, 0.04, 0.09, 0.65)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var ecenter := CenterContainer.new()
	ecenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(ecenter)

	var ecard := PanelContainer.new()
	ecard.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.13, 0.92)))
	ecenter.add_child(ecard)

	var evbox := VBoxContainer.new()
	evbox.custom_minimum_size = Vector2(460, 0)
	evbox.add_theme_constant_override("separation", 12)
	ecard.add_child(evbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 30)
	_end_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	evbox.add_child(_end_title)

	_end_sub = Label.new()
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_sub.add_theme_font_size_override("font_size", 14)
	evbox.add_child(_end_sub)

	var retry_btn := Button.new()
	retry_btn.text = "返回桤木谷重整出发"
	retry_btn.custom_minimum_size = Vector2(240, 42)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -3.0)
		_end_overlay.visible = false
		GameManager.reset_run()
		GameManager.travel_to("village")
	)
	evbox.add_child(retry_btn)

	# --- 切图黑幕过渡 ---
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.02, 0.05, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade_rect)


func hide_title_immediately() -> void:
	_title_overlay.visible = false
	GameManager.game_started = true


func play_fade(to_alpha: float, dur: float = 0.35) -> Tween:
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", to_alpha, dur)
	return tw


func show_zone_banner(text: String) -> void:
	_zone_banner.text = text
	var tw := create_tween()
	tw.tween_property(_zone_banner, "modulate:a", 1.0, 0.45)
	tw.tween_interval(2.4)
	tw.tween_property(_zone_banner, "modulate:a", 0.0, 0.85)


func show_toast(text: String) -> void:
	_toast_label.text = text
	var tw := create_tween()
	tw.tween_property(_toast_label, "modulate:a", 1.0, 0.20)
	tw.tween_interval(2.2)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.65)


func _on_stats_changed(hp: int, max_hp: int, star: float, max_star: float, braz: int, tot_braz: int) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_label.text = "生命  %d / %d" % [hp, max_hp]
	_star_bar.max_value = max_star
	_star_bar.value = star
	_star_label.text = "星光  %d%%" % [int(star)]
	_brazier_label.text = "星火 %d/%d" % [braz, tot_braz]


func _on_objective_changed(text: String) -> void:
	_objective_label.text = text


func _on_boss_status(active: bool, bname: String, hp: float, max_hp: float, phase: int) -> void:
	_boss_panel.visible = active
	if active:
		var p_tag := "  [一阶段]" if phase == 1 else "  [二阶段 · 星冠觉醒]"
		_boss_name_label.text = bname + p_tag
		_boss_bar.max_value = max_hp
		_boss_bar.value = hp
		_boss_hp_text.text = "%d / %d" % [int(ceil(hp)), int(max_hp)]


func _on_dialogue_started(speaker: String, lines: Array) -> void:
	_dlg_lines = lines
	_dlg_index = 0
	_dlg_speaker.text = "✦ " + speaker
	_dlg_text.text = str(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	_dlg_panel.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.dialogue_active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("dash") or event.is_action_pressed("attack"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		_dlg_index += 1
		if _dlg_index >= _dlg_lines.size():
			_dlg_panel.visible = false
			GameManager.end_dialogue()
		else:
			_dlg_text.text = str(_dlg_lines[_dlg_index])


func _spawn_damage_number(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	if camera_ref == null or camera_ref.is_position_behind(world_pos):
		return
	var screen_pos := camera_ref.unproject_position(world_pos)
	var lbl := Label.new()
	lbl.theme = _cjk_theme
	lbl.text = ("+%d" % amount) if is_heal else (("%d!" % amount) if is_crit else str(amount))
	lbl.position = screen_pos + Vector2(randf_range(-16, 16), -12)
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 18)
	var col := Color(0.45, 1.0, 0.62) if is_heal else (Color(1.0, 0.86, 0.36) if is_crit else Color(1.0, 0.96, 0.92))
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.10))
	lbl.add_theme_constant_override("outline_size", 5)
	_float_layer.add_child(lbl)

	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.22)
	tw.chain().tween_callback(lbl.queue_free)


func _on_game_state_changed(state: String) -> void:
	if state == "game_over":
		_end_title.text = "提灯黯灭"
		_end_sub.text = "空蚀暂时吞没了星林——但星光仍记得它的守望者。"
		_end_overlay.visible = true
	elif state == "victory":
		_end_title.text = "✦  空蚀已碎  ✦"
		_end_sub.text = "蚀月古卫的腐化化作金色星尘消散，温暖的晨曦重回桤木谷！"
		_end_overlay.visible = true
