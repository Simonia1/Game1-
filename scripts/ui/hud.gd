extends CanvasLayer
class_name GameHUD

## Handcrafted 100% OPAQUE Pixel-Art JRPG HUD (Zero translucent glass, zero AI CSS look!)
## - Hammered brass & dark walnut / aged parchment / carved obsidian 9-slice pixel frames
## - Chunky 2x nearest-neighbor pixel gauges with shaded fills & pixel icons
## - Solid parchment-and-brass pixel compass minimap & solid carved Boss plaque

var camera_ref: Camera3D
var player_ref: Node3D

var _ui_theme: Theme
var _serif_font: SystemFont

var _hp_fill: TextureRect
var _hp_val_lbl: Label
var _sp_fill: TextureRect
var _sp_val_lbl: Label
var _brazier_icons: Array[TextureRect] = []
var _tex_brazier_lit: Texture2D
var _tex_brazier_dim: Texture2D
var _tex_boss_p1: Texture2D
var _tex_boss_p2: Texture2D
var _compass: OctopathCompass
var _menus: GameMenus

var _zone_banner_wrap: Control
var _zone_banner: Label
var _toast_wrap: OctopathFrame
var _toast_label: Label

# Boss HUD (bottom-center solid carved pixel plaque)
var _boss_wrap: OctopathFrame
var _boss_name_label: Label
var _boss_hp_text: Label
var _boss_bar_fill: TextureRect

# Dialogue Window (solid opaque pixel-art RPG window + aged parchment nameplate)
var _dlg_root: Control
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_cursor: TextureRect
var _dlg_hint: Label
var _dlg_lines: Array = []
var _dlg_index: int = 0
var _dlg_opened_msec: int = 0
var _cursor_t: float = 0.0

# Overlays
var _title_overlay: Control
var _end_overlay: Control
var _end_title: Label
var _end_sub: Label
var _fade_rect: ColorRect
var _float_layer: Control

const STATUS_BAR_MAX_W := 132.0
const BOSS_BAR_MAX_W := 412.0


func _ready() -> void:
	layer = 10
	_tex_brazier_lit = load("res://assets/ui/icon_brazier_lit.png")
	_tex_brazier_dim = load("res://assets/ui/icon_brazier_dim.png")
	_tex_boss_p1 = load("res://assets/ui/bar_boss_p1.png")
	_tex_boss_p2 = load("res://assets/ui/bar_boss_p2.png")

	_init_theme()
	_build_ui()

	GameManager.stats_changed.connect(_on_stats_changed)
	GameManager.dialogue_started.connect(_on_dialogue_started)
	GameManager.boss_status_changed.connect(_on_boss_status)
	GameManager.toast_requested.connect(show_toast)
	GameManager.damage_number_requested.connect(_spawn_damage_number)
	GameManager.game_state_changed.connect(_on_game_state_changed)

	GameManager.emit_stats()


func _process(delta: float) -> void:
	if _dlg_root and _dlg_root.visible and _dlg_cursor:
		_cursor_t += delta * 6.0
		_dlg_cursor.position.y = 92.0 + round(sin(_cursor_t) * 2.0) * 2.0


func set_player_ref(p: Node3D) -> void:
	player_ref = p
	if _compass:
		_compass.player_ref = p
	if _menus:
		_menus.player_ref = p


func _init_theme() -> void:
	_ui_theme = Theme.new()
	_serif_font = SystemFont.new()
	_serif_font.font_names = PackedStringArray(["Songti SC", "STSong", "Hiragino Mincho ProN", "Noto Serif CJK SC", "SimSun", "PingFang SC"])
	_serif_font.font_weight = 700
	_serif_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_serif_font.hinting = TextServer.HINTING_NORMAL
	_ui_theme.default_font = _serif_font


func _make_pixel_button_style(tex_path: String, pad_v: int = 8) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(tex_path)
	sb.texture_margin_left = 14
	sb.texture_margin_right = 14
	sb.texture_margin_top = 14
	sb.texture_margin_bottom = 14
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_pixel_label(ctrl: Control, size_px: int, col: Color, shadow_col: Color = Color(0.06, 0.04, 0.03, 1.0)) -> void:
	ctrl.add_theme_font_size_override("font_size", size_px)
	ctrl.add_theme_color_override("font_color", col)
	ctrl.add_theme_color_override("font_shadow_color", shadow_col)
	ctrl.add_theme_constant_override("shadow_offset_x", 2)
	ctrl.add_theme_constant_override("shadow_offset_y", 2)


func _build_ui() -> void:
	var root := Control.new()
	root.theme = _ui_theme
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_float_layer)

	# =========================================================================
	# 1. TOP-LEFT: 100% OPAQUE PIXEL-ART BRASS & WALNUT HERO STATUS PLAQUE
	# =========================================================================
	var status_frame := OctopathFrame.new()
	status_frame.variant = OctopathFrame.Variant.BRASS
	status_frame.position = Vector2(20, 18)
	status_frame.size = Vector2(318, 94)
	root.add_child(status_frame)

	# Lyra Pixel Portrait inside solid bronze inset frame
	var port_box := OctopathFrame.new()
	port_box.variant = OctopathFrame.Variant.PORTRAIT
	port_box.position = Vector2(14, 15)
	port_box.size = Vector2(64, 64)
	status_frame.add_child(port_box)

	var port_img := TextureRect.new()
	port_img.texture = load("res://assets/sprites/lyra_portrait.png")
	port_img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	port_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	port_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	port_img.position = Vector2(8, 8)
	port_img.size = Vector2(48, 48)
	port_box.add_child(port_img)

	# Character Name
	var name_lbl := Label.new()
	name_lbl.text = "莱拉"
	name_lbl.position = Vector2(88, 12)
	_style_pixel_label(name_lbl, 16, Color(0.98, 0.93, 0.80))
	status_frame.add_child(name_lbl)

	# 4 Handcrafted Pixel-Art Brazier Flame Gems (Top-Right of Status Plaque)
	var braz_row := HBoxContainer.new()
	braz_row.position = Vector2(202, 13)
	braz_row.add_theme_constant_override("separation", 4)
	status_frame.add_child(braz_row)
	_brazier_icons.clear()
	for _i in range(4):
		var icon := TextureRect.new()
		icon.texture = _tex_brazier_dim
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(22, 22)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		braz_row.add_child(icon)
		_brazier_icons.append(icon)

	# --- Chunky Pixel HP Row ---
	var hp_icon := TextureRect.new()
	hp_icon.texture = load("res://assets/ui/icon_hp.png")
	hp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hp_icon.position = Vector2(88, 39)
	hp_icon.size = Vector2(22, 20)
	status_frame.add_child(hp_icon)

	var hp_trough := NinePatchRect.new()
	hp_trough.texture = load("res://assets/ui/bar_trough.png")
	hp_trough.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hp_trough.patch_margin_left = 6
	hp_trough.patch_margin_right = 6
	hp_trough.patch_margin_top = 6
	hp_trough.patch_margin_bottom = 6
	hp_trough.position = Vector2(114, 39)
	hp_trough.size = Vector2(STATUS_BAR_MAX_W + 8.0, 20)
	status_frame.add_child(hp_trough)

	_hp_fill = TextureRect.new()
	_hp_fill.texture = load("res://assets/ui/bar_hp_fill.png")
	_hp_fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hp_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hp_fill.stretch_mode = TextureRect.STRETCH_TILE
	_hp_fill.position = Vector2(4, 4)
	_hp_fill.size = Vector2(STATUS_BAR_MAX_W, 12)
	hp_trough.add_child(_hp_fill)

	_hp_val_lbl = Label.new()
	_hp_val_lbl.position = Vector2(252, 39)
	_hp_val_lbl.size = Vector2(54, 20)
	_hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(_hp_val_lbl, 14, Color(0.95, 0.93, 0.85))
	status_frame.add_child(_hp_val_lbl)

	# --- Chunky Pixel SP Row ---
	var sp_icon := TextureRect.new()
	sp_icon.texture = load("res://assets/ui/icon_sp.png")
	sp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp_icon.position = Vector2(88, 63)
	sp_icon.size = Vector2(22, 20)
	status_frame.add_child(sp_icon)

	var sp_trough := NinePatchRect.new()
	sp_trough.texture = load("res://assets/ui/bar_trough.png")
	sp_trough.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp_trough.patch_margin_left = 6
	sp_trough.patch_margin_right = 6
	sp_trough.patch_margin_top = 6
	sp_trough.patch_margin_bottom = 6
	sp_trough.position = Vector2(114, 63)
	sp_trough.size = Vector2(STATUS_BAR_MAX_W + 8.0, 20)
	status_frame.add_child(sp_trough)

	_sp_fill = TextureRect.new()
	_sp_fill.texture = load("res://assets/ui/bar_sp_fill.png")
	_sp_fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sp_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sp_fill.stretch_mode = TextureRect.STRETCH_TILE
	_sp_fill.position = Vector2(4, 4)
	_sp_fill.size = Vector2(STATUS_BAR_MAX_W * 0.5, 12)
	sp_trough.add_child(_sp_fill)

	_sp_val_lbl = Label.new()
	_sp_val_lbl.position = Vector2(252, 63)
	_sp_val_lbl.size = Vector2(54, 20)
	_sp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(_sp_val_lbl, 14, Color(0.80, 0.92, 0.98))
	status_frame.add_child(_sp_val_lbl)

	# =========================================================================
	# 2. BOTTOM-RIGHT: 100% OPAQUE PARCHMENT & BRASS PIXEL COMPASS
	# =========================================================================
	_compass = OctopathCompass.new()
	_compass.serif_font = _serif_font
	_compass.player_ref = player_ref
	_compass.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_compass.offset_left = -148
	_compass.offset_right = -20
	_compass.offset_top = -146
	_compass.offset_bottom = -18
	root.add_child(_compass)

	# =========================================================================
	# 3. BOTTOM-LEFT: SOLID PIXEL-ART KEYCAP STRIP (Tactile & zero glass!)
	# =========================================================================
	var keys_row := HBoxContainer.new()
	keys_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	keys_row.offset_left = 20
	keys_row.offset_right = 760
	keys_row.offset_top = -46
	keys_row.offset_bottom = -16
	keys_row.add_theme_constant_override("separation", 10)
	root.add_child(keys_row)

	var hints := [["J", "挥剑"], ["K", "烈焰"], ["Shift", "冲刺"], ["E", "互动"], ["M", "地图"], ["Tab", "队伍"], ["Q", "视角"]]
	for h in hints:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		keys_row.add_child(item)

		var cap := OctopathFrame.new()
		cap.variant = OctopathFrame.Variant.KEYCAP
		cap.custom_minimum_size = Vector2(28 if h[0].length() == 1 else (48 if h[0] == "Tab" else 58), 28)
		item.add_child(cap)

		var klbl := Label.new()
		klbl.text = h[0]
		klbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		klbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_pixel_label(klbl, 12, Color(0.98, 0.90, 0.66))
		cap.add_child(klbl)

		var albl := Label.new()
		albl.text = h[1]
		albl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_pixel_label(albl, 13, Color(0.97, 0.94, 0.86))
		item.add_child(albl)

	# =========================================================================
	# 4. TOP-CENTER: OPAQUE PARCHMENT RIBBON ZONE ENTRY BANNER
	# =========================================================================
	_zone_banner_wrap = Control.new()
	_zone_banner_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_zone_banner_wrap.offset_left = -150
	_zone_banner_wrap.offset_right = 150
	_zone_banner_wrap.offset_top = 22
	_zone_banner_wrap.offset_bottom = 70
	_zone_banner_wrap.modulate.a = 0.0
	_zone_banner_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_zone_banner_wrap)

	var zplate := OctopathFrame.new()
	zplate.variant = OctopathFrame.Variant.PARCHMENT
	zplate.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_banner_wrap.add_child(zplate)

	_zone_banner = Label.new()
	_zone_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(_zone_banner, 20, Color(0.18, 0.13, 0.09), Color(0.94, 0.88, 0.72, 0.85))
	zplate.add_child(_zone_banner)

	# =========================================================================
	# 5. BOTTOM-CENTER: SOLID CARVED OBSIDIAN & BRONZE BOSS HP PLAQUE
	# =========================================================================
	_boss_wrap = OctopathFrame.new()
	_boss_wrap.variant = OctopathFrame.Variant.BOSS
	_boss_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_wrap.offset_left = -226
	_boss_wrap.offset_right = 226
	_boss_wrap.offset_top = -94
	_boss_wrap.offset_bottom = -20
	_boss_wrap.visible = false
	root.add_child(_boss_wrap)

	var boss_icon := TextureRect.new()
	boss_icon.texture = load("res://assets/ui/icon_boss.png")
	boss_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boss_icon.position = Vector2(18, 13)
	boss_icon.size = Vector2(30, 26)
	_boss_wrap.add_child(boss_icon)

	_boss_name_label = Label.new()
	_boss_name_label.position = Vector2(54, 14)
	_boss_name_label.size = Vector2(260, 24)
	_style_pixel_label(_boss_name_label, 16, Color(0.98, 0.92, 0.78))
	_boss_wrap.add_child(_boss_name_label)

	_boss_hp_text = Label.new()
	_boss_hp_text.position = Vector2(316, 15)
	_boss_hp_text.size = Vector2(118, 22)
	_boss_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(_boss_hp_text, 14, Color(0.92, 0.84, 0.66))
	_boss_wrap.add_child(_boss_hp_text)

	var boss_trough := NinePatchRect.new()
	boss_trough.texture = load("res://assets/ui/bar_trough.png")
	boss_trough.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boss_trough.patch_margin_left = 6
	boss_trough.patch_margin_right = 6
	boss_trough.patch_margin_top = 6
	boss_trough.patch_margin_bottom = 6
	boss_trough.position = Vector2(16, 42)
	boss_trough.size = Vector2(BOSS_BAR_MAX_W + 8.0, 20)
	_boss_wrap.add_child(boss_trough)

	_boss_bar_fill = TextureRect.new()
	_boss_bar_fill.texture = _tex_boss_p1
	_boss_bar_fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_boss_bar_fill.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_bar_fill.stretch_mode = TextureRect.STRETCH_TILE
	_boss_bar_fill.position = Vector2(4, 4)
	_boss_bar_fill.size = Vector2(BOSS_BAR_MAX_W, 12)
	boss_trough.add_child(_boss_bar_fill)

	# =========================================================================
	# 6. OPAQUE PIXEL-ART TOAST RIBBON
	# =========================================================================
	_toast_wrap = OctopathFrame.new()
	_toast_wrap.variant = OctopathFrame.Variant.BRASS
	_toast_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_wrap.offset_left = -220
	_toast_wrap.offset_right = 220
	_toast_wrap.offset_top = 82
	_toast_wrap.offset_bottom = 122
	_toast_wrap.modulate.a = 0.0
	root.add_child(_toast_wrap)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(_toast_label, 14, Color(0.98, 0.90, 0.66))
	_toast_wrap.add_child(_toast_label)

	# =========================================================================
	# 7. 100% OPAQUE PIXEL-ART RPG DIALOGUE WINDOW + AGED PARCHMENT NAMEPLATE
	# =========================================================================
	_dlg_root = Control.new()
	_dlg_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dlg_root.offset_left = -350
	_dlg_root.offset_right = 350
	_dlg_root.offset_top = -182
	_dlg_root.offset_bottom = -22
	_dlg_root.visible = false
	root.add_child(_dlg_root)

	var dlg_body := OctopathFrame.new()
	dlg_body.variant = OctopathFrame.Variant.BRASS
	dlg_body.position = Vector2(0, 30)
	dlg_body.size = Vector2(700, 126)
	_dlg_root.add_child(dlg_body)

	var name_tab := OctopathFrame.new()
	name_tab.variant = OctopathFrame.Variant.PARCHMENT
	name_tab.position = Vector2(20, 0)
	name_tab.size = Vector2(180, 38)
	_dlg_root.add_child(name_tab)

	_dlg_speaker = Label.new()
	_dlg_speaker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(_dlg_speaker, 15, Color(0.18, 0.13, 0.08), Color(0.94, 0.88, 0.72, 0.75))
	name_tab.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.position = Vector2(28, 22)
	_dlg_text.size = Vector2(644, 78)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_dlg_text, 16, Color(0.96, 0.94, 0.88))
	dlg_body.add_child(_dlg_text)

	_dlg_hint = Label.new()
	_dlg_hint.text = "空格 继续"
	_dlg_hint.position = Vector2(560, 88)
	_dlg_hint.size = Vector2(90, 20)
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(_dlg_hint, 12, Color(0.88, 0.78, 0.56))
	dlg_body.add_child(_dlg_hint)

	_dlg_cursor = TextureRect.new()
	_dlg_cursor.texture = load("res://assets/ui/icon_cursor.png")
	_dlg_cursor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_cursor.position = Vector2(656, 92)
	_dlg_cursor.size = Vector2(22, 14)
	dlg_body.add_child(_dlg_cursor)

	# =========================================================================
	# 8. CLASSIC JRPG TITLE OVERLAY (No translucent black glass veil!)
	# =========================================================================
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_title_overlay)

	var tcenter := CenterContainer.new()
	tcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(tcenter)

	var tvbox := VBoxContainer.new()
	tvbox.custom_minimum_size = Vector2(420, 0)
	tvbox.add_theme_constant_override("separation", 12)
	tcenter.add_child(tvbox)

	var t_main := Label.new()
	t_main.text = "林 间 旅 记"
	t_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_main.add_theme_font_size_override("font_size", 52)
	t_main.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	t_main.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 1.0))
	t_main.add_theme_constant_override("outline_size", 10)
	tvbox.add_child(t_main)

	var crest := TextureRect.new()
	crest.texture = load("res://assets/ui/title_crest.png")
	crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crest.custom_minimum_size = Vector2(144, 48)
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tvbox.add_child(crest)

	var t_sub := Label.new()
	t_sub.text = "桤 木 谷"
	t_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_sub.add_theme_font_size_override("font_size", 18)
	t_sub.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
	t_sub.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 1.0))
	t_sub.add_theme_constant_override("outline_size", 6)
	tvbox.add_child(t_sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	tvbox.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "开始旅途"
	start_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	start_btn.custom_minimum_size = Vector2(196, 52)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_pixel_label(start_btn, 18, Color(0.98, 0.94, 0.84))
	start_btn.add_theme_stylebox_override("normal", _make_pixel_button_style("res://assets/ui/btn_normal.png"))
	start_btn.add_theme_stylebox_override("hover", _make_pixel_button_style("res://assets/ui/btn_hover.png"))
	start_btn.add_theme_stylebox_override("pressed", _make_pixel_button_style("res://assets/ui/btn_hover.png", 10))
	start_btn.pressed.connect(func():
		AudioManager.play_sfx("brazier", -2.0)
		start_btn.release_focus()
		GameManager.game_started = true
		_title_overlay.visible = false
		show_zone_banner("桤木谷")
	)
	tvbox.add_child(start_btn)

	# =========================================================================
	# 9. END OVERLAY (SOLID PIXEL-ART PLAQUE)
	# =========================================================================
	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var ecenter := CenterContainer.new()
	ecenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(ecenter)

	var eframe := OctopathFrame.new()
	eframe.variant = OctopathFrame.Variant.BRASS
	eframe.custom_minimum_size = Vector2(440, 214)
	ecenter.add_child(eframe)

	var evbox := VBoxContainer.new()
	evbox.position = Vector2(32, 30)
	evbox.size = Vector2(376, 154)
	evbox.add_theme_constant_override("separation", 14)
	eframe.add_child(evbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(_end_title, 28, Color(0.98, 0.88, 0.60))
	evbox.add_child(_end_title)

	_end_sub = Label.new()
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_end_sub, 15, Color(0.93, 0.90, 0.84))
	evbox.add_child(_end_sub)

	var retry_btn := Button.new()
	retry_btn.text = "返回桤木谷"
	retry_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	retry_btn.custom_minimum_size = Vector2(188, 48)
	retry_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_style_pixel_label(retry_btn, 16, Color(0.98, 0.94, 0.84))
	retry_btn.add_theme_stylebox_override("normal", _make_pixel_button_style("res://assets/ui/btn_normal.png"))
	retry_btn.add_theme_stylebox_override("hover", _make_pixel_button_style("res://assets/ui/btn_hover.png"))
	retry_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -3.0)
		_end_overlay.visible = false
		GameManager.reset_run()
		GameManager.travel_to("village")
	)
	evbox.add_child(retry_btn)

	# --- [M] MAP & [Tab] PARTY MENUS ---
	_menus = GameMenus.new()
	_menus.setup(_ui_theme, _serif_font)
	_menus.player_ref = player_ref
	root.add_child(_menus)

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
	tw.tween_property(_zone_banner_wrap, "modulate:a", 1.0, 0.35)
	tw.tween_interval(2.2)
	tw.tween_property(_zone_banner_wrap, "modulate:a", 0.0, 0.75)


func show_toast(text: String) -> void:
	_toast_label.text = text
	var tw := create_tween()
	tw.tween_property(_toast_wrap, "modulate:a", 1.0, 0.20)
	tw.tween_interval(2.0)
	tw.tween_property(_toast_wrap, "modulate:a", 0.0, 0.55)


func _on_stats_changed(hp: int, max_hp: int, star: float, max_star: float, braz: int, _tot_braz: int) -> void:
	var hp_ratio := clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	var sp_ratio := clampf(star / maxf(1.0, max_star), 0.0, 1.0)
	_hp_fill.size.x = round((STATUS_BAR_MAX_W * hp_ratio) / 2.0) * 2.0
	_hp_val_lbl.text = "%d/%d" % [hp, max_hp]
	_sp_fill.size.x = round((STATUS_BAR_MAX_W * sp_ratio) / 2.0) * 2.0
	_sp_val_lbl.text = "%d/%d" % [int(star), int(max_star)]

	for i in range(_brazier_icons.size()):
		_brazier_icons[i].texture = _tex_brazier_lit if i < braz else _tex_brazier_dim


func _on_boss_status(active: bool, bname: String, hp: float, max_hp: float, phase: int) -> void:
	_boss_wrap.visible = active
	if active:
		_boss_name_label.text = bname if phase == 1 else (bname + "  觉醒")
		_boss_hp_text.text = "%d / %d" % [int(ceil(hp)), int(max_hp)]
		var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		_boss_bar_fill.size.x = round((BOSS_BAR_MAX_W * ratio) / 2.0) * 2.0
		_boss_bar_fill.texture = _tex_boss_p1 if phase == 1 else _tex_boss_p2


func _on_dialogue_started(speaker: String, lines: Array) -> void:
	_dlg_lines = lines
	_dlg_index = 0
	_dlg_opened_msec = Time.get_ticks_msec()
	_dlg_speaker.text = speaker
	_dlg_text.text = str(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	if _dlg_hint:
		_dlg_hint.text = "空格 关闭" if _dlg_lines.size() <= 1 else "空格 继续"
	_dlg_root.visible = true


func _close_dialogue() -> void:
	_dlg_root.visible = false
	GameManager.end_dialogue()


func _input(event: InputEvent) -> void:
	if not GameManager.dialogue_active:
		return
	# Prevent the exact keypress that opened dialogue from immediately skipping line 0
	if Time.get_ticks_msec() - _dlg_opened_msec < 120:
		return

	var key := event as InputEventKey
	var is_key_press: bool = key != null and key.pressed and not key.echo
	var is_esc: bool = is_key_press and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE)
	if is_esc:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		_close_dialogue()
		return

	var is_space: bool = is_key_press and (key.physical_keycode == KEY_SPACE or key.keycode == KEY_SPACE)
	var is_enter: bool = is_key_press and (key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER or key.keycode == KEY_ENTER)
	var is_advance: bool = is_space or is_enter or event.is_action_pressed("interact") or event.is_action_pressed("attack")

	if is_advance:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		_dlg_index += 1
		if _dlg_index >= _dlg_lines.size():
			_close_dialogue()
		else:
			_dlg_text.text = str(_dlg_lines[_dlg_index])
			if _dlg_hint:
				_dlg_hint.text = "空格 关闭" if _dlg_index >= _dlg_lines.size() - 1 else "空格 继续"


func _spawn_damage_number(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool) -> void:
	if camera_ref == null or camera_ref.is_position_behind(world_pos):
		return
	var screen_pos := camera_ref.unproject_position(world_pos)
	var lbl := Label.new()
	lbl.theme = _ui_theme
	lbl.text = ("+%d" % amount) if is_heal else str(amount)
	lbl.position = screen_pos + Vector2(randf_range(-14, 14), -12)
	lbl.add_theme_font_size_override("font_size", 24 if is_crit else 18)
	var col := Color(0.56, 0.92, 0.58) if is_heal else (Color(1.0, 0.86, 0.40) if is_crit else Color(0.98, 0.96, 0.90))
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	_float_layer.add_child(lbl)

	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, 0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.70).set_delay(0.20)
	tw.chain().tween_callback(lbl.queue_free)


func _on_game_state_changed(state: String) -> void:
	if state == "game_over":
		_end_title.text = "旅途暂歇"
		_end_sub.text = "伤势过重，先退回桤木谷休整吧。"
		_end_overlay.visible = true
	elif state == "victory":
		_end_title.text = "古林重明"
		_end_sub.text = "青铜鹿灵归于沉寂，晨光重新洒满桤木谷。"
		_end_overlay.visible = true
