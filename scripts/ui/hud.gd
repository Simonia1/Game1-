extends CanvasLayer
class_name GameHUD

## Authentic Octopath Traveler inspired HD-2D HUD:
## - Serif (Songti) typography, smoked charcoal-parchment plates, antique brass hairline rules
## - Zero rounded modern cards, zero decorative sparkles/middle-dots, zero instruction walls
## - Top-left compact HP/SP & brazier diamond pips, bottom-right antique brass compass radar
## - Bottom-center slim Boss HP bar & classic notched-nameplate ink-wash dialogue ribbon

var camera_ref: Camera3D
var player_ref: Node3D

var _serif_theme: Theme
var _serif_font: SystemFont

var _hp_bar: ColorRect
var _hp_bar_bg: ColorRect
var _hp_val_lbl: Label
var _sp_bar: ColorRect
var _sp_bar_bg: ColorRect
var _sp_val_lbl: Label
var _brazier_pips: HBoxContainer
var _compass: OctopathCompass

var _zone_banner_wrap: Control
var _zone_banner: Label
var _toast_label: Label

# Boss HUD (bottom-center slim Octopath bar)
var _boss_wrap: OctopathFrame
var _boss_name_label: Label
var _boss_hp_text: Label
var _boss_bar_bg: ColorRect
var _boss_bar_fill: ColorRect

# Dialogue Window (classic notched nameplate + dark ink-wash band)
var _dlg_root: Control
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_lines: Array = []
var _dlg_index: int = 0

# Overlays
var _title_overlay: Control
var _end_overlay: Control
var _end_title: Label
var _end_sub: Label
var _fade_rect: ColorRect
var _float_layer: Control


func _ready() -> void:
	layer = 10
	_init_serif_theme()
	_build_ui()

	GameManager.stats_changed.connect(_on_stats_changed)
	GameManager.dialogue_started.connect(_on_dialogue_started)
	GameManager.boss_status_changed.connect(_on_boss_status)
	GameManager.toast_requested.connect(show_toast)
	GameManager.damage_number_requested.connect(_spawn_damage_number)
	GameManager.game_state_changed.connect(_on_game_state_changed)

	GameManager.emit_stats()


func set_player_ref(p: Node3D) -> void:
	player_ref = p
	if _compass:
		_compass.player_ref = p


func _init_serif_theme() -> void:
	_serif_theme = Theme.new()
	_serif_font = SystemFont.new()
	# Classical Songti / Mingti serif gives authentic Octopath Traveler storybook feel!
	_serif_font.font_names = PackedStringArray(["Songti SC", "STSong", "Hiragino Mincho ProN", "Noto Serif CJK SC", "SimSun", "PingFang SC"])
	_serif_font.font_weight = 500
	_serif_theme.default_font = _serif_font


func _make_button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _build_ui() -> void:
	var root := Control.new()
	root.theme = _serif_theme
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_float_layer)

	# =========================================================================
	# 1. TOP-LEFT: COMPACT CLASSICAL STATUS PLATE (No bloated box, no emojis!)
	# =========================================================================
	var status_frame := OctopathFrame.new()
	status_frame.position = Vector2(22, 18)
	status_frame.size = Vector2(228, 72)
	status_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(status_frame)

	var name_lbl := Label.new()
	name_lbl.text = "莱拉"
	name_lbl.position = Vector2(14, 7)
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.91, 0.80))
	status_frame.add_child(name_lbl)

	# Tiny antique-gold brazier diamond pips on top-right of status plate
	_brazier_pips = HBoxContainer.new()
	_brazier_pips.position = Vector2(146, 11)
	_brazier_pips.add_theme_constant_override("separation", 5)
	status_frame.add_child(_brazier_pips)
	for _i in range(4):
		var pip := Label.new()
		pip.text = "◇"
		pip.add_theme_font_size_override("font_size", 11)
		pip.add_theme_color_override("font_color", Color(0.58, 0.52, 0.40))
		_brazier_pips.add_child(pip)

	# Slim HP row (Octopath emerald-gold)
	var hp_tag := Label.new()
	hp_tag.text = "HP"
	hp_tag.position = Vector2(14, 31)
	hp_tag.add_theme_font_size_override("font_size", 11)
	hp_tag.add_theme_color_override("font_color", Color(0.74, 0.68, 0.56))
	status_frame.add_child(hp_tag)

	_hp_bar_bg = ColorRect.new()
	_hp_bar_bg.position = Vector2(36, 37)
	_hp_bar_bg.size = Vector2(118, 5)
	_hp_bar_bg.color = Color(0.14, 0.13, 0.11, 0.95)
	status_frame.add_child(_hp_bar_bg)

	_hp_bar = ColorRect.new()
	_hp_bar.position = Vector2(36, 37)
	_hp_bar.size = Vector2(118, 5)
	_hp_bar.color = Color(0.46, 0.78, 0.52)
	status_frame.add_child(_hp_bar)

	_hp_val_lbl = Label.new()
	_hp_val_lbl.position = Vector2(160, 30)
	_hp_val_lbl.size = Vector2(56, 16)
	_hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_val_lbl.add_theme_font_size_override("font_size", 11)
	_hp_val_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
	status_frame.add_child(_hp_val_lbl)

	# Slim SP (Starlight) row (Octopath soft azure)
	var sp_tag := Label.new()
	sp_tag.text = "SP"
	sp_tag.position = Vector2(14, 49)
	sp_tag.add_theme_font_size_override("font_size", 11)
	sp_tag.add_theme_color_override("font_color", Color(0.74, 0.68, 0.56))
	status_frame.add_child(sp_tag)

	_sp_bar_bg = ColorRect.new()
	_sp_bar_bg.position = Vector2(36, 55)
	_sp_bar_bg.size = Vector2(118, 4)
	_sp_bar_bg.color = Color(0.12, 0.13, 0.15, 0.95)
	status_frame.add_child(_sp_bar_bg)

	_sp_bar = ColorRect.new()
	_sp_bar.position = Vector2(36, 55)
	_sp_bar.size = Vector2(60, 4)
	_sp_bar.color = Color(0.40, 0.72, 0.84)
	status_frame.add_child(_sp_bar)

	_sp_val_lbl = Label.new()
	_sp_val_lbl.position = Vector2(160, 48)
	_sp_val_lbl.size = Vector2(56, 16)
	_sp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sp_val_lbl.add_theme_font_size_override("font_size", 11)
	_sp_val_lbl.add_theme_color_override("font_color", Color(0.80, 0.88, 0.92))
	status_frame.add_child(_sp_val_lbl)

	# =========================================================================
	# 2. BOTTOM-RIGHT: OCTOPATH ANTIQUE BRASS COMPASS RADAR
	# =========================================================================
	_compass = OctopathCompass.new()
	_compass.serif_font = _serif_font
	_compass.player_ref = player_ref
	_compass.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_compass.offset_left = -138
	_compass.offset_right = -20
	_compass.offset_top = -136
	_compass.offset_bottom = -18
	root.add_child(_compass)

	# =========================================================================
	# 3. BOTTOM-LEFT: ULTRA-QUIET KEY HINTS (Borderless, zero clutter!)
	# =========================================================================
	var quiet_keys := Label.new()
	quiet_keys.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	quiet_keys.offset_left = 24
	quiet_keys.offset_right = 420
	quiet_keys.offset_top = -34
	quiet_keys.offset_bottom = -14
	quiet_keys.text = "J 斩击    K 星爆    空格 闪避    E 互动    Q 视角"
	quiet_keys.add_theme_font_size_override("font_size", 12)
	quiet_keys.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78, 0.85))
	quiet_keys.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.02, 0.90))
	quiet_keys.add_theme_constant_override("shadow_offset_x", 1)
	quiet_keys.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(quiet_keys)

	# =========================================================================
	# 4. TOP-CENTER: ZONE ENTRY BANNER (Fades gently like Octopath field names)
	# =========================================================================
	_zone_banner_wrap = Control.new()
	_zone_banner_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_zone_banner_wrap.offset_left = -220
	_zone_banner_wrap.offset_right = 220
	_zone_banner_wrap.offset_top = 28
	_zone_banner_wrap.offset_bottom = 74
	_zone_banner_wrap.modulate.a = 0.0
	_zone_banner_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_zone_banner_wrap)

	var zline_top := ColorRect.new()
	zline_top.position = Vector2(40, 2)
	zline_top.size = Vector2(360, 1)
	zline_top.color = Color(0.76, 0.65, 0.44, 0.75)
	_zone_banner_wrap.add_child(zline_top)

	_zone_banner = Label.new()
	_zone_banner.position = Vector2(0, 6)
	_zone_banner.size = Vector2(440, 32)
	_zone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_banner.add_theme_font_size_override("font_size", 22)
	_zone_banner.add_theme_color_override("font_color", Color(0.97, 0.93, 0.82))
	_zone_banner.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.92))
	_zone_banner.add_theme_constant_override("outline_size", 5)
	_zone_banner_wrap.add_child(_zone_banner)

	var zline_bot := ColorRect.new()
	zline_bot.position = Vector2(40, 41)
	zline_bot.size = Vector2(360, 1)
	zline_bot.color = Color(0.76, 0.65, 0.44, 0.75)
	_zone_banner_wrap.add_child(zline_bot)

	# =========================================================================
	# 5. BOTTOM-CENTER: SLIM CLASSICAL BOSS HP BAR
	# =========================================================================
	_boss_wrap = OctopathFrame.new()
	_boss_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_wrap.offset_left = -220
	_boss_wrap.offset_right = 220
	_boss_wrap.offset_top = -74
	_boss_wrap.offset_bottom = -26
	_boss_wrap.visible = false
	_boss_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_wrap)

	_boss_name_label = Label.new()
	_boss_name_label.position = Vector2(14, 7)
	_boss_name_label.size = Vector2(300, 20)
	_boss_name_label.add_theme_font_size_override("font_size", 14)
	_boss_name_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.80))
	_boss_wrap.add_child(_boss_name_label)

	_boss_hp_text = Label.new()
	_boss_hp_text.position = Vector2(310, 8)
	_boss_hp_text.size = Vector2(116, 18)
	_boss_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_boss_hp_text.add_theme_font_size_override("font_size", 12)
	_boss_hp_text.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
	_boss_wrap.add_child(_boss_hp_text)

	_boss_bar_bg = ColorRect.new()
	_boss_bar_bg.position = Vector2(14, 32)
	_boss_bar_bg.size = Vector2(412, 6)
	_boss_bar_bg.color = Color(0.14, 0.12, 0.11, 0.95)
	_boss_wrap.add_child(_boss_bar_bg)

	_boss_bar_fill = ColorRect.new()
	_boss_bar_fill.position = Vector2(14, 32)
	_boss_bar_fill.size = Vector2(412, 6)
	_boss_bar_fill.color = Color(0.82, 0.34, 0.28)
	_boss_wrap.add_child(_boss_bar_fill)

	# =========================================================================
	# 6. SUBTLE TOAST NOTIFICATION
	# =========================================================================
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_left = -280
	_toast_label.offset_right = 280
	_toast_label.offset_top = 84
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	_toast_label.add_theme_constant_override("outline_size", 4)
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)

	# =========================================================================
	# 7. CLASSICAL OCTOPATH DIALOGUE RIBBON WITH NOTCHED NAMEPLATE
	# =========================================================================
	_dlg_root = Control.new()
	_dlg_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dlg_root.offset_left = -350
	_dlg_root.offset_right = 350
	_dlg_root.offset_top = -170
	_dlg_root.offset_bottom = -26
	_dlg_root.visible = false
	root.add_child(_dlg_root)

	var dlg_body := OctopathFrame.new()
	dlg_body.position = Vector2(0, 26)
	dlg_body.size = Vector2(700, 118)
	dlg_body.fill_color = Color(0.055, 0.05, 0.045, 0.90)
	_dlg_root.add_child(dlg_body)

	var name_tab := OctopathFrame.new()
	name_tab.position = Vector2(18, 0)
	name_tab.size = Vector2(168, 30)
	name_tab.fill_color = Color(0.09, 0.08, 0.065, 0.95)
	name_tab.show_diamonds = false
	_dlg_root.add_child(name_tab)

	_dlg_speaker = Label.new()
	_dlg_speaker.position = Vector2(12, 4)
	_dlg_speaker.size = Vector2(144, 22)
	_dlg_speaker.add_theme_font_size_override("font_size", 15)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.94, 0.84, 0.60))
	name_tab.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.position = Vector2(24, 18)
	_dlg_text.size = Vector2(652, 74)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text.add_theme_font_size_override("font_size", 16)
	_dlg_text.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	dlg_body.add_child(_dlg_text)

	var dhint := Label.new()
	dhint.text = "◆"
	dhint.position = Vector2(666, 88)
	dhint.add_theme_font_size_override("font_size", 13)
	dhint.add_theme_color_override("font_color", Color(0.86, 0.74, 0.46))
	dlg_body.add_child(dhint)

	# =========================================================================
	# 8. CINEMATIC STORYBOOK TITLE OVERLAY (No heavy modal card!)
	# =========================================================================
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_title_overlay)

	var t_bg := ColorRect.new()
	t_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	t_bg.color = Color(0.03, 0.03, 0.04, 0.42)
	_title_overlay.add_child(t_bg)

	var tcenter := CenterContainer.new()
	tcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(tcenter)

	var tvbox := VBoxContainer.new()
	tvbox.custom_minimum_size = Vector2(420, 0)
	tvbox.add_theme_constant_override("separation", 14)
	tcenter.add_child(tvbox)

	var t_main := Label.new()
	t_main.text = "提 灯 者"
	t_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_main.add_theme_font_size_override("font_size", 48)
	t_main.add_theme_color_override("font_color", Color(0.97, 0.93, 0.82))
	t_main.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	t_main.add_theme_constant_override("outline_size", 8)
	tvbox.add_child(t_main)

	var t_rule := ColorRect.new()
	t_rule.custom_minimum_size = Vector2(220, 1)
	t_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	t_rule.color = Color(0.78, 0.66, 0.44, 0.85)
	tvbox.add_child(t_rule)

	var t_sub := Label.new()
	t_sub.text = "星 穹 圣 林"
	t_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_sub.add_theme_font_size_override("font_size", 17)
	t_sub.add_theme_color_override("font_color", Color(0.86, 0.78, 0.60))
	t_sub.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.92))
	t_sub.add_theme_constant_override("outline_size", 4)
	tvbox.add_child(t_sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	tvbox.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "开始旅途"
	start_btn.custom_minimum_size = Vector2(180, 42)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_btn.add_theme_font_size_override("font_size", 17)
	start_btn.add_theme_color_override("font_color", Color(0.96, 0.92, 0.82))
	start_btn.add_theme_stylebox_override("normal", _make_button_style(Color(0.07, 0.065, 0.055, 0.84), Color(0.74, 0.62, 0.40, 0.90)))
	start_btn.add_theme_stylebox_override("hover", _make_button_style(Color(0.14, 0.12, 0.09, 0.92), Color(0.92, 0.80, 0.52, 1.0)))
	start_btn.add_theme_stylebox_override("pressed", _make_button_style(Color(0.18, 0.15, 0.10, 0.95), Color(0.95, 0.84, 0.56, 1.0)))
	start_btn.pressed.connect(func():
		AudioManager.play_sfx("brazier", -2.0)
		GameManager.game_started = true
		_title_overlay.visible = false
		show_zone_banner("桤木谷")
	)
	tvbox.add_child(start_btn)

	# =========================================================================
	# 9. END OVERLAY (VICTORY / GAME OVER)
	# =========================================================================
	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var e_bg := ColorRect.new()
	e_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	e_bg.color = Color(0.03, 0.03, 0.04, 0.58)
	_end_overlay.add_child(e_bg)

	var ecenter := CenterContainer.new()
	ecenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(ecenter)

	var eframe := OctopathFrame.new()
	eframe.custom_minimum_size = Vector2(420, 200)
	ecenter.add_child(eframe)

	var evbox := VBoxContainer.new()
	evbox.position = Vector2(28, 28)
	evbox.size = Vector2(364, 144)
	evbox.add_theme_constant_override("separation", 12)
	eframe.add_child(evbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 28)
	_end_title.add_theme_color_override("font_color", Color(0.96, 0.88, 0.66))
	evbox.add_child(_end_title)

	_end_sub = Label.new()
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_sub.add_theme_font_size_override("font_size", 14)
	_end_sub.add_theme_color_override("font_color", Color(0.88, 0.86, 0.80))
	evbox.add_child(_end_sub)

	var retry_btn := Button.new()
	retry_btn.text = "返回桤木谷"
	retry_btn.custom_minimum_size = Vector2(180, 38)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry_btn.add_theme_stylebox_override("normal", _make_button_style(Color(0.08, 0.075, 0.06, 0.90), Color(0.74, 0.62, 0.40, 0.90)))
	retry_btn.add_theme_stylebox_override("hover", _make_button_style(Color(0.15, 0.13, 0.09, 0.95), Color(0.92, 0.80, 0.52, 1.0)))
	retry_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -3.0)
		_end_overlay.visible = false
		GameManager.reset_run()
		GameManager.travel_to("village")
	)
	evbox.add_child(retry_btn)

	# --- SCREEN TRANSITION FADE ---
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.02, 0.03, 0.0)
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
	tw.tween_property(_zone_banner_wrap, "modulate:a", 1.0, 0.45)
	tw.tween_interval(2.2)
	tw.tween_property(_zone_banner_wrap, "modulate:a", 0.0, 0.85)


func show_toast(text: String) -> void:
	_toast_label.text = text
	var tw := create_tween()
	tw.tween_property(_toast_label, "modulate:a", 1.0, 0.20)
	tw.tween_interval(2.0)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.60)


func _on_stats_changed(hp: int, max_hp: int, star: float, max_star: float, braz: int, _tot_braz: int) -> void:
	var hp_ratio := clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	var sp_ratio := clampf(star / maxf(1.0, max_star), 0.0, 1.0)
	_hp_bar.size.x = 118.0 * hp_ratio
	_hp_val_lbl.text = "%d/%d" % [hp, max_hp]
	_sp_bar.size.x = 118.0 * sp_ratio
	_sp_val_lbl.text = "%d/%d" % [int(star), int(max_star)]

	for i in range(_brazier_pips.get_child_count()):
		var lbl := _brazier_pips.get_child(i) as Label
		if i < braz:
			lbl.text = "◆"
			lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.40))
		else:
			lbl.text = "◇"
			lbl.add_theme_color_override("font_color", Color(0.55, 0.50, 0.40))


func _on_boss_status(active: bool, bname: String, hp: float, max_hp: float, phase: int) -> void:
	_boss_wrap.visible = active
	if active:
		_boss_name_label.text = bname if phase == 1 else (bname + "  觉醒")
		_boss_hp_text.text = "%d / %d" % [int(ceil(hp)), int(max_hp)]
		var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		_boss_bar_fill.size.x = 412.0 * ratio
		_boss_bar_fill.color = Color(0.82, 0.34, 0.28) if phase == 1 else Color(0.90, 0.66, 0.28)


func _on_dialogue_started(speaker: String, lines: Array) -> void:
	_dlg_lines = lines
	_dlg_index = 0
	_dlg_speaker.text = speaker
	_dlg_text.text = str(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	_dlg_root.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not GameManager.dialogue_active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("dash") or event.is_action_pressed("attack"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		_dlg_index += 1
		if _dlg_index >= _dlg_lines.size():
			_dlg_root.visible = false
			GameManager.end_dialogue()
		else:
			_dlg_text.text = str(_dlg_lines[_dlg_index])


func _spawn_damage_number(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	if camera_ref == null or camera_ref.is_position_behind(world_pos):
		return
	var screen_pos := camera_ref.unproject_position(world_pos)
	var lbl := Label.new()
	lbl.theme = _serif_theme
	lbl.text = ("+%d" % amount) if is_heal else str(amount)
	lbl.position = screen_pos + Vector2(randf_range(-14, 14), -12)
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 18)
	var col := Color(0.56, 0.88, 0.60) if is_heal else (Color(0.98, 0.84, 0.44) if is_crit else Color(0.98, 0.96, 0.90))
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	lbl.add_theme_constant_override("outline_size", 5)
	_float_layer.add_child(lbl)

	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.70).set_delay(0.20)
	tw.chain().tween_callback(lbl.queue_free)


func _on_game_state_changed(state: String) -> void:
	if state == "game_over":
		_end_title.text = "星火熄灭"
		_end_sub.text = "暮色暂时笼罩了星林，整理行装再出发吧。"
		_end_overlay.visible = true
	elif state == "victory":
		_end_title.text = "空蚀破晓"
		_end_sub.text = "蚀月古卫归于沉寂，晨光重新洒满桤木谷。"
		_end_overlay.visible = true
