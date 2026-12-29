extends CanvasLayer
class_name GameHUD

## Handcrafted 100% OPAQUE Pixel-Art JRPG HUD (Zero translucent glass!)
## - Live 3D Scenic Title Menu (Aldervale Stone Bridge & Greywater River backdrop)
## - 4-POV Protagonist Selection Screen (莱拉 / 艾达 / 维尔 / 老奥林)
## - Top-Left Hero Plaque + Top-Right Zone/Time Badge + Bottom-Right Compass
## - Interactive Dialogue Choices + [M] Map / [Tab] Party / [0] Quests / [Esc] Pause

signal new_game_requested(protagonist_id: String)
signal continue_game_requested()

var camera_ref: Camera3D
var player_ref: Node3D

var _ui_theme: Theme
var _serif_font: SystemFont

# Gameplay HUD Container (hidden on Title Screen so the live 3D bridge scene breathes!)
var _gameplay_hud: Control
var _status_portrait: TextureRect
var _status_name_lbl: Label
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
var _keys_row: HBoxContainer
var _time_badge_lbl: Label
var _menus: GameMenus
var _prologue: OpeningPrologueCG

var _zone_banner_wrap: Control
var _zone_banner: Label
var _toast_wrap: OctopathFrame
var _toast_label: Label

# Boss HUD
var _boss_wrap: OctopathFrame
var _boss_name_label: Label
var _boss_hp_text: Label
var _boss_bar_fill: TextureRect

# Dialogue Window & Interactive Choice Stack
var _dlg_root: Control
var _dlg_portrait_box: OctopathFrame
var _dlg_portrait: TextureRect
var _dlg_body: OctopathFrame
var _dlg_name_tab: OctopathFrame
var _dlg_speaker: Label
var _dlg_text: Label
var _dlg_cursor: TextureRect
var _dlg_hint: Label
var _dlg_lines: Array = []
var _dlg_index: int = 0
var _dlg_opened_msec: int = 0
var _cursor_t: float = 0.0
var _pending_choices: Array = []
var _choice_frame: OctopathFrame
var _choice_box: VBoxContainer
var _choice_buttons: Array[Button] = []
var _choices_showing: bool = false

# Title Screen & 4-POV Selector
var _title_overlay: Control
var _title_main_box: Control
var _continue_btn: Button
var _pov_select_panel: OctopathFrame
var _pov_selected_id: String = "lyra"
var _pov_card_btns: Dictionary = {}
var _pov_detail_portrait: TextureRect
var _pov_detail_name: Label
var _pov_detail_role: Label
var _pov_detail_blurb: Label
var _pov_detail_meta: Label
var _pov_go_btn: Button
var _end_reload_btn: Button

# End & Fade Overlays
var _end_overlay: Control
var _end_frame: OctopathFrame
var _end_title: Label
var _end_sub: Label
var _end_body: Label
var _end_stats_lbl: Label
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
	GameManager.party_changed.connect(_refresh_leader_plaque)
	GameManager.time_of_day_changed.connect(func(_n): _refresh_time_badge())
	GameManager.settings_changed.connect(_apply_hud_settings)
	GameManager.dialogue_started.connect(_on_dialogue_started)
	GameManager.dialogue_choices_started.connect(_on_dialogue_choices_started)
	GameManager.boss_status_changed.connect(_on_boss_status)
	GameManager.toast_requested.connect(show_toast)
	GameManager.damage_number_requested.connect(_spawn_damage_number)
	GameManager.game_state_changed.connect(_on_game_state_changed)
	GameManager.ending_triggered.connect(_on_ending_triggered)
	GameManager.world_stage_changed.connect(func(_s): _refresh_time_badge())

	GameManager.emit_stats()
	_refresh_leader_plaque()
	_refresh_time_badge()
	_apply_hud_settings()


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
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_btn(btn: Button, sz: int = 16, pad_v: int = 8) -> void:
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_style_pixel_label(btn, sz, Color(0.98, 0.94, 0.84))
	btn.add_theme_color_override("font_disabled_color", Color(0.56, 0.53, 0.48))
	var sb_n := _make_pixel_button_style("res://assets/ui/btn_normal.png", pad_v)
	var sb_h := _make_pixel_button_style("res://assets/ui/btn_hover.png", pad_v)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("disabled", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", _make_pixel_button_style("res://assets/ui/btn_hover.png", pad_v + 2))


func _style_pixel_label(ctrl: Control, size_px: int, col: Color, shadow_col: Color = Color(0.06, 0.04, 0.03, 1.0)) -> void:
	ctrl.add_theme_font_size_override("font_size", size_px + 2)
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

	# Cinematic Octopath-style Tabletop Diorama Vignette + Whisper Film Grain (strictly behind HUD!)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vmat := ShaderMaterial.new()
	vmat.shader = load("res://shaders/hd2d_vignette.gdshader")
	vig.material = vmat
	root.add_child(vig)

	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_float_layer)

	_gameplay_hud = Control.new()
	_gameplay_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameplay_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameplay_hud.visible = false
	root.add_child(_gameplay_hud)

	# =========================================================================
	# 1. TOP-LEFT: 100% OPAQUE PIXEL-ART HERO STATUS PLAQUE
	# =========================================================================
	var status_frame := OctopathFrame.new()
	status_frame.variant = OctopathFrame.Variant.BRASS
	status_frame.position = Vector2(20, 18)
	status_frame.size = Vector2(318, 94)
	_gameplay_hud.add_child(status_frame)

	var port_box := OctopathFrame.new()
	port_box.variant = OctopathFrame.Variant.PORTRAIT
	port_box.position = Vector2(14, 15)
	port_box.size = Vector2(64, 64)
	status_frame.add_child(port_box)

	_status_portrait = TextureRect.new()
	_status_portrait.texture = load("res://assets/sprites/lyra_portrait.png")
	_status_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_status_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_status_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_status_portrait.position = Vector2(8, 8)
	_status_portrait.size = Vector2(48, 48)
	port_box.add_child(_status_portrait)

	_status_name_lbl = Label.new()
	_status_name_lbl.text = "莱拉"
	_status_name_lbl.position = Vector2(88, 12)
	_style_pixel_label(_status_name_lbl, 16, Color(0.98, 0.93, 0.80))
	status_frame.add_child(_status_name_lbl)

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
	# 1B. TOP-RIGHT: OPAQUE PARCHMENT ZONE & DAY/NIGHT PLAQUE
	# =========================================================================
	var time_frame := OctopathFrame.new()
	time_frame.variant = OctopathFrame.Variant.PARCHMENT
	time_frame.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	time_frame.offset_left = -214
	time_frame.offset_right = -20
	time_frame.offset_top = 18
	time_frame.offset_bottom = 58
	_gameplay_hud.add_child(time_frame)

	_time_badge_lbl = Label.new()
	_time_badge_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_time_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(_time_badge_lbl, 15, Color(0.18, 0.13, 0.08), Color(0.94, 0.88, 0.72, 0.65))
	time_frame.add_child(_time_badge_lbl)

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
	_gameplay_hud.add_child(_compass)

	# =========================================================================
	# 3. BOTTOM-LEFT: SOLID PIXEL-ART KEYCAP STRIP
	# =========================================================================
	_keys_row = HBoxContainer.new()
	_keys_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_keys_row.offset_left = 20
	_keys_row.offset_right = 980
	_keys_row.offset_top = -46
	_keys_row.offset_bottom = -16
	_keys_row.add_theme_constant_override("separation", 8)
	_gameplay_hud.add_child(_keys_row)

	var hints := [
		["J", "挥剑"], ["K", "烈焰"], ["Shift", "冲刺"], ["E", "互动"],
		["M", "地图"], ["Tab", "队伍"], ["0", "任务"], ["Esc", "暂停"]
	]
	for h in hints:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		_keys_row.add_child(item)

		var cap := OctopathFrame.new()
		cap.variant = OctopathFrame.Variant.KEYCAP
		var kw := 28
		if h[0] == "Tab" or h[0] == "Esc":
			kw = 46
		elif h[0] == "Shift":
			kw = 54
		cap.custom_minimum_size = Vector2(kw, 28)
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
	# 4. TOP-CENTER: OPAQUE PARCHMENT ZONE BANNER & TOAST RIBBON
	# =========================================================================
	_zone_banner_wrap = Control.new()
	_zone_banner_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_zone_banner_wrap.offset_left = -165
	_zone_banner_wrap.offset_right = 165
	_zone_banner_wrap.offset_top = 20
	_zone_banner_wrap.offset_bottom = 68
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
	_style_pixel_label(_zone_banner, 19, Color(0.18, 0.13, 0.09), Color(0.94, 0.88, 0.72, 0.85))
	zplate.add_child(_zone_banner)

	_toast_wrap = OctopathFrame.new()
	_toast_wrap.variant = OctopathFrame.Variant.BRASS
	_toast_wrap.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_wrap.offset_left = -250
	_toast_wrap.offset_right = 250
	_toast_wrap.offset_top = 78
	_toast_wrap.offset_bottom = 118
	_toast_wrap.modulate.a = 0.0
	root.add_child(_toast_wrap)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(_toast_label, 14, Color(0.98, 0.90, 0.66))
	_toast_wrap.add_child(_toast_label)

	# =========================================================================
	# 5. BOTTOM-CENTER: BOSS HP PLAQUE
	# =========================================================================
	_boss_wrap = OctopathFrame.new()
	_boss_wrap.variant = OctopathFrame.Variant.BOSS
	_boss_wrap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_boss_wrap.offset_left = -226
	_boss_wrap.offset_right = 226
	_boss_wrap.offset_top = -94
	_boss_wrap.offset_bottom = -20
	_boss_wrap.visible = false
	_gameplay_hud.add_child(_boss_wrap)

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
	# 6. 100% OPAQUE RPG DIALOGUE WINDOW + ILLUSTRATED BUST PORTRAIT & CHOICES
	# =========================================================================
	_dlg_root = Control.new()
	_dlg_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dlg_root.offset_left = -436
	_dlg_root.offset_right = 436
	_dlg_root.offset_top = -208
	_dlg_root.offset_bottom = -20
	_dlg_root.visible = false
	root.add_child(_dlg_root)

	# Crisp 2x Integer Nearest-Neighbor 64x64 Pixel-Art Bust Portrait beside the dialogue box!
	_dlg_portrait_box = OctopathFrame.new()
	_dlg_portrait_box.variant = OctopathFrame.Variant.PORTRAIT
	_dlg_portrait_box.position = Vector2(28, 32)
	_dlg_portrait_box.size = Vector2(148, 148)
	_dlg_root.add_child(_dlg_portrait_box)

	_dlg_portrait = TextureRect.new()
	_dlg_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait.position = Vector2(10, 10)
	_dlg_portrait.size = Vector2(128, 128)
	_dlg_portrait_box.add_child(_dlg_portrait)

	_dlg_body = OctopathFrame.new()
	_dlg_body.variant = OctopathFrame.Variant.BRASS
	_dlg_body.position = Vector2(188, 52)
	_dlg_body.size = Vector2(684, 132)
	_dlg_root.add_child(_dlg_body)

	_dlg_name_tab = OctopathFrame.new()
	_dlg_name_tab.variant = OctopathFrame.Variant.PARCHMENT
	_dlg_name_tab.position = Vector2(206, 20)
	_dlg_name_tab.size = Vector2(210, 38)
	_dlg_root.add_child(_dlg_name_tab)

	_dlg_speaker = Label.new()
	_dlg_speaker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_pixel_label(_dlg_speaker, 15, Color(0.18, 0.13, 0.08), Color(0.94, 0.88, 0.72, 0.75))
	_dlg_name_tab.add_child(_dlg_speaker)

	_dlg_text = Label.new()
	_dlg_text.position = Vector2(26, 20)
	_dlg_text.size = Vector2(632, 82)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_dlg_text, 16, Color(0.96, 0.94, 0.88))
	_dlg_body.add_child(_dlg_text)

	_dlg_hint = Label.new()
	_dlg_hint.text = ""
	_dlg_hint.visible = false
	_dlg_hint.position = Vector2(526, 94)
	_dlg_hint.size = Vector2(110, 20)
	_dlg_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_pixel_label(_dlg_hint, 12, Color(0.88, 0.78, 0.56))
	_dlg_body.add_child(_dlg_hint)

	_dlg_cursor = TextureRect.new()
	_dlg_cursor.texture = load("res://assets/ui/icon_cursor.png")
	_dlg_cursor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_cursor.position = Vector2(642, 98)
	_dlg_cursor.size = Vector2(22, 14)
	_dlg_body.add_child(_dlg_cursor)

	# Interactive Choice Stack (opens cleanly above dialogue window)
	_choice_frame = OctopathFrame.new()
	_choice_frame.variant = OctopathFrame.Variant.BRASS
	_choice_frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_choice_frame.offset_left = -280
	_choice_frame.offset_right = 280
	_choice_frame.offset_top = -390
	_choice_frame.offset_bottom = -194
	_choice_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_choice_frame.visible = false
	root.add_child(_choice_frame)

	_choice_box = VBoxContainer.new()
	_choice_box.position = Vector2(18, 16)
	_choice_box.size = Vector2(524, 164)
	_choice_box.add_theme_constant_override("separation", 8)
	_choice_frame.add_child(_choice_box)

	# =========================================================================
	# 7. LIVE 3D SCENIC TITLE SCREEN + 4-POV CHARACTER SELECTION
	# =========================================================================
	_build_title_and_pov_selector(root)

	# =========================================================================
	# 8. END / ENDING EPILOGUE & RUN STATISTICS OVERLAY
	# =========================================================================
	_end_overlay = Control.new()
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.visible = false
	root.add_child(_end_overlay)

	var end_dim := ColorRect.new()
	end_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_dim.color = Color(0.03, 0.03, 0.04, 0.72)
	_end_overlay.add_child(end_dim)

	var ecenter := CenterContainer.new()
	ecenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(ecenter)

	_end_frame = OctopathFrame.new()
	_end_frame.variant = OctopathFrame.Variant.BRASS
	_end_frame.custom_minimum_size = Vector2(680, 440)
	ecenter.add_child(_end_frame)

	var evbox := VBoxContainer.new()
	evbox.position = Vector2(36, 28)
	evbox.size = Vector2(608, 384)
	evbox.add_theme_constant_override("separation", 10)
	_end_frame.add_child(evbox)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_pixel_label(_end_title, 28, Color(0.98, 0.88, 0.58))
	evbox.add_child(_end_title)

	_end_sub = Label.new()
	_end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_end_sub, 15, Color(0.95, 0.84, 0.62))
	evbox.add_child(_end_sub)

	var ep_frame := OctopathFrame.new()
	ep_frame.variant = OctopathFrame.Variant.PARCHMENT
	ep_frame.custom_minimum_size = Vector2(608, 178)
	evbox.add_child(ep_frame)

	_end_body = Label.new()
	_end_body.position = Vector2(20, 16)
	_end_body.size = Vector2(568, 146)
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_end_body, 14, Color(0.18, 0.13, 0.09), Color(0.94, 0.88, 0.72, 0.5))
	ep_frame.add_child(_end_body)

	_end_stats_lbl = Label.new()
	_end_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_end_stats_lbl, 13, Color(0.88, 0.86, 0.78))
	evbox.add_child(_end_stats_lbl)

	var ebtn_row := HBoxContainer.new()
	ebtn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ebtn_row.add_theme_constant_override("separation", 18)
	evbox.add_child(ebtn_row)

	var retry_btn := Button.new()
	retry_btn.text = "返回主菜单"
	retry_btn.custom_minimum_size = Vector2(180, 44)
	_style_btn(retry_btn, 15)
	retry_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -3.0)
		_end_overlay.visible = false
		GameManager.return_to_title_requested.emit()
	)
	ebtn_row.add_child(retry_btn)

	var reload_btn := Button.new()
	reload_btn.text = "读取上次存档"
	reload_btn.custom_minimum_size = Vector2(180, 44)
	_style_btn(reload_btn, 15)
	reload_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -3.0)
		if GameManager.has_save_file():
			_end_overlay.visible = false
			GameManager.load_save_requested.emit()
		else:
			_end_overlay.visible = false
			GameManager.reset_run()
			GameManager.travel_to("village")
	)
	ebtn_row.add_child(reload_btn)
	_end_reload_btn = reload_btn

	# --- [M] MAP, [Tab] PARTY, [0] QUESTS, [Esc] PAUSE & SETTINGS ---
	_menus = GameMenus.new()
	_menus.setup(_ui_theme, _serif_font)
	_menus.player_ref = player_ref
	_menus.settings_closed_to_title.connect(func():
		if not GameManager.game_started and _title_overlay.visible:
			_title_main_box.visible = true
	)
	root.add_child(_menus)

	# --- CINEMATIC OPENING PROLOGUE CG SEQUENCE ---
	_prologue = OpeningPrologueCG.new()
	_prologue.setup(_ui_theme, _serif_font)
	root.add_child(_prologue)

	# --- SCREEN TRANSITION FADE (Short 0.35s black fade) ---
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade_rect)


func _build_title_and_pov_selector(root: Control) -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_title_overlay)

	# Title Main Menu positioned cleanly so the live 3D Stone Bridge & River remain visible behind!
	_title_main_box = Control.new()
	_title_main_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_main_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_main_box)

	var header_box := VBoxContainer.new()
	header_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	header_box.offset_left = -260
	header_box.offset_right = 260
	header_box.offset_top = 48
	header_box.offset_bottom = 220
	header_box.add_theme_constant_override("separation", 6)
	_title_main_box.add_child(header_box)

	var t_main := Label.new()
	t_main.text = "桤 木 谷"
	t_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_main.add_theme_font_size_override("font_size", 64)
	t_main.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	t_main.add_theme_color_override("font_outline_color", Color(0.07, 0.05, 0.04, 1.0))
	t_main.add_theme_constant_override("outline_size", 12)
	header_box.add_child(t_main)

	var crest := TextureRect.new()
	crest.texture = load("res://assets/ui/title_crest.png")
	crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crest.custom_minimum_size = Vector2(144, 44)
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	header_box.add_child(crest)

	var t_sub := Label.new()
	t_sub.text = "A L D E R V A L E"
	t_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_sub.add_theme_font_size_override("font_size", 21)
	t_sub.add_theme_color_override("font_color", Color(0.96, 0.86, 0.58))
	t_sub.add_theme_color_override("font_outline_color", Color(0.07, 0.05, 0.04, 1.0))
	t_sub.add_theme_constant_override("outline_size", 6)
	header_box.add_child(t_sub)

	# Bottom-center opaque brass command plaque (leaves central Stone Bridge & River unobstructed!)
	var menu_frame := OctopathFrame.new()
	menu_frame.variant = OctopathFrame.Variant.BRASS
	menu_frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	menu_frame.offset_left = -155
	menu_frame.offset_right = 155
	menu_frame.offset_top = -246
	menu_frame.offset_bottom = -36
	_title_main_box.add_child(menu_frame)

	var mvbox := VBoxContainer.new()
	mvbox.position = Vector2(28, 22)
	mvbox.size = Vector2(254, 168)
	mvbox.add_theme_constant_override("separation", 8)
	menu_frame.add_child(mvbox)

	var on_start := func():
		_title_main_box.visible = false
		_pov_select_panel.visible = true
		_refresh_pov_selector()
	var on_load := func():
		if GameManager.has_save_file():
			_title_overlay.visible = false
			_gameplay_hud.visible = true
			continue_game_requested.emit()
	var on_settings := func():
		# Rule 03: never open settings modal stacked on top of title command panel!
		_title_main_box.visible = false
		_menus.open_settings(false)
	var on_quit := func(): get_tree().quit()
	var btn_defs := [
		["开始新游戏", on_start],
		["继续存档", on_load],
		["打开设置", on_settings],
		["退出游戏", on_quit],
	]
	for idx in range(btn_defs.size()):
		var bd: Array = btn_defs[idx]
		var b := Button.new()
		b.text = bd[0]
		b.custom_minimum_size = Vector2(254, 36)
		_style_btn(b, 15, 5)
		var cb: Callable = bd[1]
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -4.0)
			b.release_focus()
			cb.call()
		)
		mvbox.add_child(b)
		if idx == 1:
			_continue_btn = b

	# --- 4-POV PROTAGONIST SELECTION PANEL ---
	_pov_select_panel = OctopathFrame.new()
	_pov_select_panel.variant = OctopathFrame.Variant.BRASS
	_pov_select_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pov_select_panel.offset_left = -410
	_pov_select_panel.offset_right = 410
	_pov_select_panel.offset_top = -245
	_pov_select_panel.offset_bottom = 245
	_pov_select_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_pov_select_panel.visible = false
	_title_overlay.add_child(_pov_select_panel)

	var ptitle := Label.new()
	ptitle.text = "选择开局人物"
	ptitle.position = Vector2(26, 18)
	_style_pixel_label(ptitle, 18, Color(0.98, 0.90, 0.66))
	_pov_select_panel.add_child(ptitle)

	var cards_row := HBoxContainer.new()
	cards_row.position = Vector2(26, 62)
	cards_row.size = Vector2(768, 128)
	cards_row.add_theme_constant_override("separation", 12)
	_pov_select_panel.add_child(cards_row)

	var pov_order: Array[String] = ["lyra", "ada", "vael", "orin"]
	_pov_card_btns.clear()
	for pid in pov_order:
		var m := _find_member_by_id(pid)
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(182, 124)
		_style_btn(cb, 14, 6)
		var target_pid: String = pid
		cb.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -5.0)
			_pov_selected_id = target_pid
			_refresh_pov_selector()
		)
		cards_row.add_child(cb)
		_pov_card_btns[pid] = cb

		var inner := VBoxContainer.new()
		inner.position = Vector2(10, 10)
		inner.size = Vector2(162, 104)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 4)
		cb.add_child(inner)

		var img := TextureRect.new()
		img.texture = load(m["portrait"])
		img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.custom_minimum_size = Vector2(64, 64)
		img.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(img)

		var nl := Label.new()
		nl.text = "%s\n%s" % [m["name"], m["role"]]
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_pixel_label(nl, 12, Color(0.98, 0.94, 0.84))
		inner.add_child(nl)

	var det := OctopathFrame.new()
	det.variant = OctopathFrame.Variant.PARCHMENT
	det.position = Vector2(26, 206)
	det.size = Vector2(768, 200)
	_pov_select_panel.add_child(det)

	var pframe := OctopathFrame.new()
	pframe.variant = OctopathFrame.Variant.PORTRAIT
	pframe.position = Vector2(22, 24)
	pframe.size = Vector2(84, 84)
	det.add_child(pframe)

	_pov_detail_portrait = TextureRect.new()
	_pov_detail_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pov_detail_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pov_detail_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pov_detail_portrait.position = Vector2(10, 10)
	_pov_detail_portrait.size = Vector2(64, 64)
	pframe.add_child(_pov_detail_portrait)

	_pov_detail_name = Label.new()
	_pov_detail_name.position = Vector2(130, 22)
	_style_pixel_label(_pov_detail_name, 22, Color(0.18, 0.12, 0.08), Color(0.94, 0.88, 0.72, 0.6))
	det.add_child(_pov_detail_name)

	_pov_detail_role = Label.new()
	_pov_detail_role.position = Vector2(130, 54)
	_style_pixel_label(_pov_detail_role, 14, Color(0.42, 0.24, 0.14), Color(0.94, 0.88, 0.72, 0.5))
	det.add_child(_pov_detail_role)

	_pov_detail_blurb = Label.new()
	_pov_detail_blurb.position = Vector2(130, 84)
	_pov_detail_blurb.size = Vector2(614, 62)
	_pov_detail_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_pixel_label(_pov_detail_blurb, 14, Color(0.18, 0.14, 0.10), Color(0.94, 0.88, 0.72, 0.4))
	det.add_child(_pov_detail_blurb)

	_pov_detail_meta = Label.new()
	_pov_detail_meta.position = Vector2(26, 152)
	_pov_detail_meta.size = Vector2(716, 34)
	_style_pixel_label(_pov_detail_meta, 13, Color(0.24, 0.34, 0.22), Color(0.94, 0.88, 0.72, 0.4))
	det.add_child(_pov_detail_meta)

	var back_b := Button.new()
	back_b.text = "返回标题"
	back_b.position = Vector2(26, 422)
	back_b.size = Vector2(150, 44)
	_style_btn(back_b, 15)
	back_b.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -5.0)
		_pov_select_panel.visible = false
		_title_main_box.visible = true
	)
	_pov_select_panel.add_child(back_b)

	var go_b := Button.new()
	go_b.text = "选莱拉开始游戏"
	go_b.position = Vector2(574, 422)
	go_b.size = Vector2(220, 44)
	_style_btn(go_b, 16)
	go_b.pressed.connect(func():
		AudioManager.play_sfx("brazier", -2.0)
		go_b.release_focus()
		_title_overlay.visible = false
		_pov_select_panel.visible = false
		_gameplay_hud.visible = true
		new_game_requested.emit(_pov_selected_id)
	)
	_pov_select_panel.add_child(go_b)
	_pov_go_btn = go_b


func _find_member_by_id(pid: String) -> Dictionary:
	for m in GameManager.party_members:
		if m["id"] == pid:
			return m
	return GameManager.party_members[0]


func _refresh_pov_selector() -> void:
	for pid in _pov_card_btns.keys():
		var btn: Button = _pov_card_btns[pid]
		var sp := "res://assets/ui/btn_hover.png" if pid == _pov_selected_id else "res://assets/ui/btn_normal.png"
		btn.add_theme_stylebox_override("normal", _make_pixel_button_style(sp, 6))
	var m := _find_member_by_id(_pov_selected_id)
	var start_info := GameManager.get_start_zone_and_spawn(_pov_selected_id)
	var start_region := GameManager.get_region_name(str(start_info["zone"]))
	_pov_detail_portrait.texture = load(m["portrait"])
	_pov_detail_name.text = m["name"]
	var start_time := "深夜" if bool(start_info["night"]) else "白昼"
	_pov_detail_role.text = "%s  |  起点：%s（%s）" % [m["role"], start_region, start_time]
	_pov_detail_blurb.text = m["start_blurb"]
	_pov_detail_meta.text = "专长：%s" % m["skill"]
	if _pov_go_btn:
		_pov_go_btn.text = "选%s开始游戏" % m["name"]


func show_title_screen() -> void:
	_menus.close_all()
	_end_overlay.visible = false
	_dlg_root.visible = false
	_choice_frame.visible = false
	_gameplay_hud.visible = false
	_title_overlay.visible = true
	_title_main_box.visible = true
	_pov_select_panel.visible = false
	if _continue_btn:
		if GameManager.has_save_file():
			var s := GameManager.get_save_summary()
			_continue_btn.text = "继续存档（%s %s）" % [s.get("protagonist", ""), s.get("zone", "")]
			_continue_btn.disabled = false
			_continue_btn.modulate = Color.WHITE
		else:
			_continue_btn.text = "继续存档（无存档）"
			_continue_btn.disabled = true
			_continue_btn.modulate = Color(0.68, 0.66, 0.62, 1.0)


func hide_title_immediately() -> void:
	_title_overlay.visible = false
	_pov_select_panel.visible = false
	_gameplay_hud.visible = true
	GameManager.game_started = true
	_refresh_leader_plaque()
	_refresh_time_badge()


func _refresh_leader_plaque() -> void:
	if _status_name_lbl == null or GameManager.party_members.is_empty():
		return
	var m := GameManager.get_active_member()
	_status_name_lbl.text = m["name"]
	_status_portrait.texture = load(m["portrait"])


func _refresh_time_badge() -> void:
	if _time_badge_lbl == null:
		return
	_time_badge_lbl.text = GameManager.get_region_name(GameManager.current_zone)


func _apply_hud_settings() -> void:
	if _keys_row:
		_keys_row.visible = GameManager.show_key_hints


func play_fade(to_alpha: float, dur: float = 0.35) -> Tween:
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", to_alpha, dur)
	return tw


func show_zone_banner(text: String) -> void:
	_refresh_time_badge()
	_zone_banner.text = text
	var tw := create_tween()
	tw.tween_property(_zone_banner_wrap, "modulate:a", 1.0, 0.32)
	tw.tween_interval(2.0)
	tw.tween_property(_zone_banner_wrap, "modulate:a", 0.0, 0.65)


func show_toast(text: String) -> void:
	_toast_label.text = text
	var tw := create_tween()
	tw.tween_property(_toast_wrap, "modulate:a", 1.0, 0.20)
	tw.tween_interval(2.2)
	tw.tween_property(_toast_wrap, "modulate:a", 0.0, 0.55)


func _on_stats_changed(hp: int, max_hp: int, star: float, max_star: float, braz: int, _tot_braz: int) -> void:
	var hp_ratio := clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	var sp_ratio := clampf(star / maxf(1.0, max_star), 0.0, 1.0)
	_hp_fill.size.x = round((STATUS_BAR_MAX_W * hp_ratio) / 2.0) * 2.0
	_hp_val_lbl.text = "%d/%d" % [hp, max_hp]
	_hp_val_lbl.add_theme_color_override("font_color", Color(0.98, 0.46, 0.36) if hp_ratio <= 0.32 else Color(0.95, 0.93, 0.85))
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


func _resolve_speaker_portrait(speaker: String) -> String:
	if "莱拉" in speaker:
		return "res://assets/portraits/lyra.png"
	if "艾达" in speaker:
		return "res://assets/portraits/ada.png"
	if "维尔" in speaker:
		return "res://assets/portraits/vael.png"
	if "奥林" in speaker:
		return "res://assets/portraits/orin.png"
	if "玛莎" in speaker:
		return "res://assets/portraits/martha.png"
	if "格雷格" in speaker:
		return "res://assets/portraits/greg.png"
	if "巴尔多" in speaker:
		return "res://assets/portraits/baldo.png"
	if "马尔科" in speaker:
		return "res://assets/portraits/marco.png"
	if "阿格尼丝" in speaker:
		return "res://assets/portraits/agnes.png"
	if "罗德" in speaker:
		return "res://assets/portraits/roderick.png"
	if "托比" in speaker:
		return "res://assets/portraits/toby.png"
	if "凯勒" in speaker or "罗兰" in speaker:
		return "res://assets/portraits/keller.png"
	if "尤里" in speaker:
		return "res://assets/portraits/yuri.png"
	if "巴克" in speaker:
		return "res://assets/portraits/buck.png"
	if "霍克" in speaker:
		return "res://assets/portraits/hawk.png"
	if "小雀" in speaker:
		return "res://assets/portraits/sparrow.png"
	if "科林" in speaker:
		return "res://assets/portraits/colin.png"
	if "加文" in speaker:
		return "res://assets/portraits/gavin.png"
	if "哈尔" in speaker:
		return "res://assets/portraits/hal.png"
	if "范伦丁" in speaker:
		return "res://assets/portraits/valentin.png"
	if "卡西乌斯" in speaker:
		return "res://assets/portraits/cassius.png"
	if "修女" in speaker or "孤儿院" in speaker:
		return "res://assets/portraits/nun.png"
	return ""


func _apply_dialogue_portrait(speaker: String) -> void:
	# Rule 07: keep dialogue body & cursor geometry fixed so text/buttons never jump when portraits appear or change!
	var ppath := _resolve_speaker_portrait(speaker)
	if ppath != "" and ResourceLoader.exists(ppath):
		_dlg_portrait.texture = load(ppath)
		_dlg_portrait_box.visible = true
	else:
		_dlg_portrait.texture = null
		_dlg_portrait_box.visible = false
	_dlg_body.position = Vector2(188, 52)
	_dlg_body.size = Vector2(684, 132)
	_dlg_name_tab.position = Vector2(206, 20)
	_dlg_text.size = Vector2(632, 82)
	_dlg_hint.position = Vector2(526, 94)
	_dlg_cursor.position = Vector2(642, 98)


func _on_dialogue_started(speaker: String, lines: Array) -> void:
	_pending_choices = []
	_choices_showing = false
	_choice_frame.visible = false
	_dlg_lines = lines
	_dlg_index = 0
	_dlg_opened_msec = Time.get_ticks_msec()
	_dlg_speaker.text = speaker
	_apply_dialogue_portrait(speaker)
	_dlg_text.text = str(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	_dlg_hint.text = ""
	_dlg_hint.visible = false
	if _keys_row:
		_keys_row.visible = false
	_dlg_root.visible = true


func _on_dialogue_choices_started(speaker: String, lines: Array, choices: Array) -> void:
	_pending_choices = choices
	_choices_showing = false
	_choice_frame.visible = false
	_dlg_lines = lines
	_dlg_index = 0
	_dlg_opened_msec = Time.get_ticks_msec()
	_dlg_speaker.text = speaker
	_apply_dialogue_portrait(speaker)
	_dlg_text.text = str(_dlg_lines[0]) if _dlg_lines.size() > 0 else ""
	if _keys_row:
		_keys_row.visible = false
	_dlg_root.visible = true
	if _dlg_lines.size() <= 1:
		_show_choice_panel()
	else:
		_dlg_hint.text = ""
		_dlg_hint.visible = false


func _show_choice_panel() -> void:
	for c in _choice_box.get_children():
		c.queue_free()
	_choice_buttons.clear()
	_choices_showing = true
	_dlg_hint.text = ""
	_dlg_hint.visible = false

	var h_needed := 32 + _pending_choices.size() * 44
	_choice_frame.offset_top = -194 - h_needed
	_choice_frame.offset_bottom = -194
	_choice_box.size = Vector2(524, h_needed - 24)

	for i in range(_pending_choices.size()):
		var ch: Dictionary = _pending_choices[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(520, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var disabled_flag: bool = bool(ch.get("disabled", false))
		b.disabled = disabled_flag
		b.text = "%d. %s" % [i + 1, str(ch["label"])]
		_style_btn(b, 14, 5)
		if disabled_flag:
			b.modulate = Color(0.65, 0.62, 0.58, 1.0)
		var cb: Callable = ch.get("callback", Callable())
		b.pressed.connect(func():
			_select_choice(cb)
		)
		_choice_box.add_child(b)
		_choice_buttons.append(b)
	_choice_frame.visible = true


func _select_choice(cb: Callable) -> void:
	AudioManager.play_sfx("ui_blip", -4.0)
	_choices_showing = false
	_choice_frame.visible = false
	_pending_choices = []
	_dlg_root.visible = false
	if _keys_row:
		_keys_row.visible = GameManager.show_key_hints
	GameManager.end_dialogue()
	if cb.is_valid():
		cb.call()


func _close_dialogue() -> void:
	_choices_showing = false
	_choice_frame.visible = false
	_pending_choices = []
	_dlg_root.visible = false
	if _keys_row:
		_keys_row.visible = GameManager.show_key_hints
	GameManager.end_dialogue()


func _input(event: InputEvent) -> void:
	if not GameManager.dialogue_active:
		return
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

	if _choices_showing:
		if is_key_press:
			var num_idx := -1
			match key.physical_keycode:
				KEY_1: num_idx = 0
				KEY_2: num_idx = 1
				KEY_3: num_idx = 2
				KEY_4: num_idx = 3
			if num_idx >= 0 and num_idx < _pending_choices.size():
				var ch: Dictionary = _pending_choices[num_idx]
				if not bool(ch.get("disabled", false)):
					get_viewport().set_input_as_handled()
					_select_choice(ch.get("callback", Callable()))
		return

	var is_space: bool = is_key_press and (key.physical_keycode == KEY_SPACE or key.keycode == KEY_SPACE)
	var is_enter: bool = is_key_press and (key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER or key.keycode == KEY_ENTER)
	var is_advance: bool = is_space or is_enter or event.is_action_pressed("interact") or event.is_action_pressed("attack")

	if is_advance:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		_dlg_index += 1
		if _dlg_index >= _dlg_lines.size():
			if not _pending_choices.is_empty():
				_dlg_index = _dlg_lines.size() - 1
				_show_choice_panel()
			else:
				_close_dialogue()
		else:
			_dlg_text.text = str(_dlg_lines[_dlg_index])
			if _dlg_index >= _dlg_lines.size() - 1 and not _pending_choices.is_empty():
				_show_choice_panel()
			else:
				_dlg_hint.text = ""
				_dlg_hint.visible = false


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
		_end_title.text = "伤重倒下"
		_end_sub.text = "先退回休整，养好伤再查。"
		_end_body.text = "按 [Tab] 可以随时喝药水补血；如果夜里暗伏太凶，回酒馆歇到白昼再走会稳妥些。"
		_end_stats_lbl.text = "当前位置：%s  |  已查线索：%d 条  |  银币：%d 枚" % [
			GameManager.get_region_name(GameManager.current_zone), GameManager.clues_found.size(), GameManager.silver_coins
		]
		if _end_reload_btn:
			_end_reload_btn.text = "读取上次存档" if GameManager.has_save_file() else "重新开始"
		_end_overlay.visible = true


func _on_ending_triggered(ed: Dictionary) -> void:
	AudioManager.play_sfx("victory", -2.0)
	_menus.close_all()
	_dlg_root.visible = false
	_choice_frame.visible = false
	_end_title.text = "%s  %s" % [str(ed.get("code", "终局")), str(ed.get("title", ""))]
	_end_sub.text = str(ed.get("subtitle", ""))
	_end_body.text = str(ed.get("epilogue", ""))
	if _end_reload_btn:
		_end_reload_btn.text = "读取上次存档" if GameManager.has_save_file() else "重新开始"
	var st: Dictionary = ed.get("stats", {})
	var wits: Array = st.get("witnesses", [])
	_end_stats_lbl.text = "主角：%s  |  核心铁证：%d 项（总线索 %d 条）  |  完成任务：%d/%d\n同行队伍：%d 人  |  关停气阀：%d/3  |  青铜鹿像：%s  |  存活证人：%d 人" % [
		str(st.get("protagonist", "")),
		int(st.get("evidence_count", 0)),
		int(st.get("total_clues", 0)),
		int(st.get("completed_quests", 0)),
		int(st.get("total_quests", 0)),
		int(st.get("party_count", 1)),
		int(st.get("valves_closed", 0)),
		"已击倒" if bool(st.get("boss_defeated", false)) else "未击倒",
		wits.size(),
	]
	_end_overlay.visible = true
