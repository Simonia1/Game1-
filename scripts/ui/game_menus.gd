extends Control
class_name GameMenus

## 100% OPAQUE Handcrafted Pixel-Art JRPG Menus:
##  - [M]   Full Parchment Map (Aldervale Surface / Underground Sewer / 5-Region Fast Travel)
##  - [Tab] Party Overview (Member Portraits, Stats, Equip Weapons/Charms, Drink Potions)
##  - [0]   Quest Journal (重要任务·影响结局 vs 普通任务·道具/支线)
##  - [Esc] Pause Menu + Shared Settings Panel (BGM / SFX / Camera Height / Key Hints)

var player_ref: Node3D
var ui_theme: Theme
var serif_font: Font

# [M] Map
var _map_panel: OctopathFrame
var _map_canvas: Control
var _map_tab: int = 0  # 0=Aldervale, 1=Sewer, 2=Province World Map + Fast Travel
var _map_tab_btns: Array[Button] = []
var _travel_box: HBoxContainer
var _travel_note_lbl: Label

# [Tab] Party
var _party_panel: OctopathFrame
var _selected_idx: int = 0
var _roster_box: VBoxContainer
var _detail_portrait: TextureRect
var _detail_name: Label
var _detail_role: Label
var _detail_stats: Label
var _detail_equip: Label
var _detail_bio: Label
var _bag_equip_box: VBoxContainer
var _bag_potion_box: VBoxContainer
var _silver_lbl: Label

# [0] Quest Journal
var _quest_panel: OctopathFrame
var _quest_filter: String = "main"  # "main", "side", "all"
var _quest_tab_btns: Array[Button] = []
var _quest_list_box: VBoxContainer
var _quest_selected_id: String = ""
var _q_detail_title: Label
var _q_detail_meta: Label
var _q_detail_reward: Label
var _q_detail_entries: Label

# [Esc] Pause Menu & Settings Panel
var _pause_panel: OctopathFrame
var _settings_panel: OctopathFrame
var _settings_return_to_pause: bool = false
var _bgm_val_lbl: Label
var _sfx_val_lbl: Label
var _cam_val_lbl: Label
var _hints_val_lbl: Label


class MapBoardCanvas extends Control:
	var parent_menu: GameMenus

	func _draw() -> void:
		if parent_menu == null:
			return
		parent_menu.draw_map_board(self)


func setup(theme_ref: Theme, font_ref: Font) -> void:
	ui_theme = theme_ref
	serif_font = font_ref
	theme = ui_theme
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_map_overlay()
	_build_party_overlay()
	_build_quest_overlay()
	_build_pause_overlay()
	_build_settings_overlay()
	GameManager.party_changed.connect(_refresh_party_ui)
	GameManager.quests_changed.connect(_refresh_quest_ui)


func _make_btn_style(tex_path: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(tex_path)
	sb.texture_margin_left = 10
	sb.texture_margin_right = 10
	sb.texture_margin_top = 10
	sb.texture_margin_bottom = 10
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


func _style_btn(btn: Button, sz: int = 13) -> void:
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.add_theme_font_size_override("font_size", sz)
	btn.add_theme_color_override("font_color", Color(0.97, 0.93, 0.82))
	btn.add_theme_stylebox_override("normal", _make_btn_style("res://assets/ui/btn_normal.png"))
	btn.add_theme_stylebox_override("hover", _make_btn_style("res://assets/ui/btn_hover.png"))
	btn.add_theme_stylebox_override("pressed", _make_btn_style("res://assets/ui/btn_hover.png"))


func _style_lbl(lbl: Label, sz: int, col: Color, shadow: Color = Color(0.06, 0.04, 0.03, 1.0)) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", shadow)
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)


# =============================================================================
# [M] PARCHMENT MAP & 5-REGION FAST TRAVEL OVERLAY
# =============================================================================
func _build_map_overlay() -> void:
	_map_panel = OctopathFrame.new()
	_map_panel.variant = OctopathFrame.Variant.BRASS
	_map_panel.set_anchors_preset(Control.PRESET_CENTER)
	_map_panel.offset_left = -380
	_map_panel.offset_right = 380
	_map_panel.offset_top = -275
	_map_panel.offset_bottom = 275
	_map_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_panel.visible = false
	add_child(_map_panel)

	var title := Label.new()
	title.text = "舆图卷宗"
	title.position = Vector2(24, 16)
	_style_lbl(title, 20, Color(0.98, 0.90, 0.66))
	_map_panel.add_child(title)

	var tabs := ["地表 · 桤木谷", "地下 · 暗渠网", "灰水流域（传送）"]
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(150, 14)
	tab_row.add_theme_constant_override("separation", 10)
	_map_panel.add_child(tab_row)
	_map_tab_btns.clear()
	for i in range(tabs.size()):
		var b := Button.new()
		b.text = tabs[i]
		_style_btn(b, 13)
		var idx := i
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -6.0)
			_map_tab = idx
			_update_map_tabs()
			_map_canvas.queue_redraw()
		)
		tab_row.add_child(b)
		_map_tab_btns.append(b)

	var close_hint := Label.new()
	close_hint.text = "[M / Esc] 关闭"
	close_hint.position = Vector2(616, 20)
	_style_lbl(close_hint, 13, Color(0.85, 0.78, 0.62))
	_map_panel.add_child(close_hint)

	var board_frame := OctopathFrame.new()
	board_frame.variant = OctopathFrame.Variant.PARCHMENT
	board_frame.position = Vector2(24, 58)
	board_frame.size = Vector2(712, 412)
	_map_panel.add_child(board_frame)

	var mc := MapBoardCanvas.new()
	mc.parent_menu = self
	mc.position = Vector2(14, 14)
	mc.size = Vector2(684, 384)
	board_frame.add_child(mc)
	_map_canvas = mc

	# Fast-Travel Bar (visible on Tab 2: 灰水流域)
	_travel_box = HBoxContainer.new()
	_travel_box.position = Vector2(26, 476)
	_travel_box.size = Vector2(708, 36)
	_travel_box.add_theme_constant_override("separation", 8)
	_travel_box.visible = false
	_map_panel.add_child(_travel_box)

	_travel_note_lbl = Label.new()
	_travel_note_lbl.position = Vector2(26, 514)
	_travel_note_lbl.size = Vector2(708, 22)
	_style_lbl(_travel_note_lbl, 12, Color(0.88, 0.80, 0.62))
	_travel_note_lbl.visible = false
	_map_panel.add_child(_travel_note_lbl)

	# Colored pixel-swatch legend row (visible on Tabs 0 & 1)
	var leg_row := HBoxContainer.new()
	leg_row.name = "LegendRow"
	leg_row.position = Vector2(26, 488)
	leg_row.add_theme_constant_override("separation", 18)
	_map_panel.add_child(leg_row)
	var leg_items := [
		[Color(0.88, 0.20, 0.18), "当前位置"],
		[Color(0.18, 0.78, 0.88), "暗渠入口 / 爬梯 / 渡船"],
		[Color(0.95, 0.56, 0.16), "灯台 / 地气阀"],
		[Color(0.28, 0.78, 0.36), "镇上人物"],
	]
	for item in leg_items:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 6)
		var sw := ColorRect.new()
		sw.color = item[0]
		sw.custom_minimum_size = Vector2(12, 12)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pair.add_child(sw)
		var ll := Label.new()
		ll.text = item[1]
		_style_lbl(ll, 13, Color(0.92, 0.86, 0.72))
		pair.add_child(ll)
		leg_row.add_child(pair)


func _rebuild_fast_travel_buttons() -> void:
	for c in _travel_box.get_children():
		c.queue_free()

	var nodes := [
		{"id": "village", "name": "桤木谷·石碑", "zone": "village", "spawn": "default", "ready": true, "note": "已激活，可随时传送。"},
		{"id": "sanctum", "name": "北林古坛·石阶", "zone": "sanctum", "spawn": "", "ready": true, "note": "已激活，可随时传送。"},
		{"id": "sewer", "name": "地下暗渠·酒馆梯", "zone": "sewer", "spawn": "tavern_cellar", "ready": true, "note": "可经暗窖竖梯直入暗渠。"},
		{"id": "port", "name": "灰水渡口·盐仓", "zone": "", "spawn": "", "ready": false, "note": "下游商港将在后续地图开放，当前河运船班暂歇。"},
		{"id": "quarry", "name": "白石矿场·骡坪", "zone": "", "spawn": "", "ready": false, "note": "西山矿道驿坪盘查极严，将在后续地图开放。"},
		{"id": "city", "name": "圣多马主教城", "zone": "", "spawn": "", "ready": false, "note": "东境城门正在核查冬至税册，将在后续地图开放。"},
	]
	_travel_note_lbl.text = "点击已激活的路标可直接黑屏传送；也可沿道路与渡口步行前往。"
	for n in nodes:
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 32)
		b.clip_text = true
		var unlocked: bool = bool(n["ready"]) and (GameManager.unlocked_waypoints.has(n["id"]) or n["id"] == "village" or n["id"] == "sewer")
		b.text = n["name"] if unlocked else (n["name"] + "(未通)")
		_style_btn(b, 11)
		if not unlocked:
			b.modulate = Color(0.72, 0.70, 0.66, 1.0)
		var nd: Dictionary = n
		var is_ok: bool = unlocked
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -4.0)
			if is_ok and nd["zone"] != "":
				close_all()
				GameManager.travel_to(nd["zone"], nd["spawn"])
			else:
				_travel_note_lbl.text = nd["note"]
		)
		_travel_box.add_child(b)


func _update_map_tabs() -> void:
	for i in range(_map_tab_btns.size()):
		var style_path := "res://assets/ui/btn_hover.png" if i == _map_tab else "res://assets/ui/btn_normal.png"
		_map_tab_btns[i].add_theme_stylebox_override("normal", _make_btn_style(style_path))
	var leg := _map_panel.get_node_or_null("LegendRow")
	if leg:
		leg.visible = (_map_tab != 2)
	_travel_box.visible = (_map_tab == 2)
	_travel_note_lbl.visible = (_map_tab == 2)
	if _map_tab == 2:
		_rebuild_fast_travel_buttons()


func draw_map_board(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var ink := Color(0.18, 0.13, 0.09, 1.0)
	var ink_soft := Color(0.32, 0.25, 0.18, 0.85)
	var water := Color(0.30, 0.48, 0.56, 0.85)
	var road := Color(0.68, 0.60, 0.45, 1.0)
	var terrace := Color(0.56, 0.48, 0.36, 0.85)

	if _map_tab == 0:
		var to_px := func(wx: float, wz: float) -> Vector2:
			return Vector2(((wx + 48.0) / 96.0) * w, ((wz + 43.0) / 82.0) * h)

		var r0: Vector2 = to_px.call(-48.0, -1.6)
		var r1: Vector2 = to_px.call(48.0, 4.6)
		c.draw_rect(Rect2(r0.x, r0.y, r1.x - r0.x, r1.y - r0.y), water, true)
		c.draw_line(Vector2(r0.x, r0.y), Vector2(r1.x, r0.y), ink_soft, 2.0)
		c.draw_line(Vector2(r0.x, r1.y), Vector2(r1.x, r1.y), ink_soft, 2.0)

		var p_plaza0: Vector2 = to_px.call(-10.0, 5.0)
		var p_plaza1: Vector2 = to_px.call(10.0, 18.0)
		c.draw_rect(Rect2(p_plaza0, p_plaza1 - p_plaza0), road, true)
		c.draw_rect(Rect2(to_px.call(-2.5, -39.0), to_px.call(2.5, 34.0) - to_px.call(-2.5, -39.0)), road, true)
		c.draw_rect(Rect2(to_px.call(-38.0, 10.5), to_px.call(36.0, 14.0) - to_px.call(-38.0, 10.5)), road, true)
		c.draw_rect(Rect2(to_px.call(-28.0, -14.0), to_px.call(20.0, -11.0) - to_px.call(-28.0, -14.0)), road, true)
		c.draw_rect(Rect2(to_px.call(-2.6, -3.5), to_px.call(2.6, 6.5) - to_px.call(-2.6, -3.5)), Color(0.54, 0.44, 0.32), true)
		c.draw_rect(Rect2(to_px.call(34.0, -2.5), to_px.call(38.0, 5.5) - to_px.call(34.0, -2.5)), Color(0.54, 0.44, 0.32), true)
		c.draw_line(to_px.call(-41.0, 6.0), to_px.call(-41.0, -3.5), Color(0.14, 0.32, 0.42), 3.0)

		var wt0: Vector2 = to_px.call(-36.0, 8.5)
		var wt1: Vector2 = to_px.call(-14.0, 24.5)
		c.draw_rect(Rect2(wt0, wt1 - wt0), terrace, true)
		c.draw_rect(Rect2(wt0, wt1 - wt0), ink, false, 2.0)

		var pt0: Vector2 = to_px.call(14.0, -31.0)
		var pt1: Vector2 = to_px.call(33.0, -13.0)
		c.draw_rect(Rect2(pt0, pt1 - pt0), terrace, true)
		c.draw_rect(Rect2(pt0, pt1 - pt0), ink, false, 2.0)

		var labels := [
			["北林古坛入口", Vector2(0, -37.0)],
			["北岸墓园 / 枯井", Vector2(-24, -21.0)],
			["修道院钟楼高台", Vector2(23.5, -18.5)],
			["西暗码头", Vector2(-41.5, -6.5)],
			["中央喷泉广场", Vector2(0, 12.0)],
			["酒馆与教区高台", Vector2(-25.5, 21.0)],
			["水车磨坊 / 暗闸", Vector2(22.0, 11.5)],
			["东河湾草屋", Vector2(31.0, 26.0)],
			["巡礼营地", Vector2(-24.0, 33.0)],
			["东木板桥", Vector2(36.0, -4.5)],
		]
		for lb in labels:
			var pt: Vector2 = to_px.call(lb[1].x, lb[1].y)
			c.draw_string(serif_font, pt + Vector2(-42, 4), lb[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)

		for np in [
			Vector2(-4.5, 11.5), Vector2(4.8, 11.5), Vector2(3.2, 6.2), Vector2(-25.0, 14.0),
			Vector2(-28.0, 30.0), Vector2(18.0, 10.0), Vector2(31.0, 22.0), Vector2(-38.0, 5.5),
			Vector2(-24.0, -11.5), Vector2(22.0, -24.0), Vector2(-4.0, -25.0), Vector2(8.0, -10.0),
		]:
			var pt: Vector2 = to_px.call(np.x, np.y)
			c.draw_rect(Rect2(pt - Vector2(4, 4), Vector2(8, 8)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.28, 0.78, 0.36), true)

		for bp in [Vector2(-11.0, 13.0), Vector2(12.0, -8.0), Vector2(-8.0, -27.0)]:
			var pt: Vector2 = to_px.call(bp.x, bp.y)
			c.draw_rect(Rect2(pt - Vector2(4.5, 4.5), Vector2(9, 9)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.95, 0.56, 0.16), true)

		for hp in [Vector2(-20.0, 15.8), Vector2(21.5, 6.0), Vector2(-23.0, -14.5), Vector2(18.0, -26.0), Vector2(-41.0, 4.5)]:
			var pt: Vector2 = to_px.call(hp.x, hp.y)
			c.draw_rect(Rect2(pt - Vector2(5, 5), Vector2(10, 10)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), Color(0.18, 0.78, 0.88), true)

		if GameManager.current_zone == "village" and player_ref and is_instance_valid(player_ref):
			var pp: Vector2 = to_px.call(player_ref.global_position.x, player_ref.global_position.z)
			c.draw_rect(Rect2(pp - Vector2(6, 6), Vector2(12, 12)), ink, true)
			c.draw_rect(Rect2(pp - Vector2(4, 4), Vector2(8, 8)), Color(0.88, 0.20, 0.18), true)

	elif _map_tab == 1:
		var to_px := func(wx: float, wz: float) -> Vector2:
			return Vector2(((wx + 28.0) / 56.0) * w, ((wz + 32.0) / 52.0) * h)

		var tun_col := Color(0.36, 0.42, 0.44, 0.90)
		c.draw_rect(Rect2(to_px.call(-24, 10), to_px.call(-15, 18) - to_px.call(-24, 10)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(-22, 3), to_px.call(26, 9) - to_px.call(-22, 3)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(-23, -22), to_px.call(-17, 10) - to_px.call(-23, -22)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(-22, -23), to_px.call(21, -17) - to_px.call(-22, -23)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(10, -29), to_px.call(21, -16) - to_px.call(10, -29)), tun_col, true)

		var gpos: Vector2 = to_px.call(8.5, -20.0)
		var gcol := Color(0.28, 0.72, 0.36) if GameManager.shortcuts_unlocked.has("sewer_cellar_gate") else Color(0.82, 0.24, 0.20)
		c.draw_rect(Rect2(gpos - Vector2(4, 12), Vector2(8, 24)), gcol, true)

		for lp in [Vector2(-22.5, 14.0), Vector2(23.5, 6.0), Vector2(-20.0, -14.5), Vector2(15.5, -27.0)]:
			var pt: Vector2 = to_px.call(lp.x, lp.y)
			c.draw_rect(Rect2(pt - Vector2(5, 5), Vector2(10, 10)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), Color(0.18, 0.78, 0.88), true)

		for vp in [Vector2(0.0, 6.0), Vector2(18.0, 6.0), Vector2(-1.0, -20.0)]:
			var pt: Vector2 = to_px.call(vp.x, vp.y)
			c.draw_rect(Rect2(pt - Vector2(5, 5), Vector2(10, 10)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), Color(0.95, 0.56, 0.16), true)

		var slabels := [
			["酒馆暗窖 (爬梯)", Vector2(-19.5, 17.8)],
			["广场地气阀 #1", Vector2(0, 10.5)],
			["磨坊暗闸 / 阀 #2", Vector2(17, 10.5)],
			["潜穿河底暗道", Vector2(-14.5, -4.0)],
			["墓园枯井爬梯", Vector2(-13.5, -14.5)],
			["白锈封墙", Vector2(-9, -24.5)],
			["古坛主气阀 #3", Vector2(-1, -24.5)],
			["案发酒窖 / 修道院爬梯", Vector2(13.5, -30.0)],
		]
		for lb in slabels:
			var pt: Vector2 = to_px.call(lb[1].x, lb[1].y)
			c.draw_string(serif_font, pt + Vector2(-46, 4), lb[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)

		if GameManager.current_zone == "sewer" and player_ref and is_instance_valid(player_ref):
			var pp: Vector2 = to_px.call(player_ref.global_position.x, player_ref.global_position.z)
			c.draw_rect(Rect2(pp - Vector2(6, 6), Vector2(12, 12)), ink, true)
			c.draw_rect(Rect2(pp - Vector2(4, 4), Vector2(8, 8)), Color(0.88, 0.20, 0.18), true)

	else:
		# 5-REGION PROVINCE WORLD MAP (灰水流域)
		c.draw_line(Vector2(60, 210), Vector2(620, 210), water, 14.0)
		c.draw_line(Vector2(340, 210), Vector2(340, 95), ink_soft, 3.0)
		c.draw_line(Vector2(490, 210), Vector2(595, 125), ink_soft, 3.0)
		var regions := [
			["白石矿场（上游）", Vector2(95, 210), false, false],
			["桤木谷（石碑路标）", Vector2(340, 210), true, GameManager.current_zone == "village"],
			["北林与旧修道院", Vector2(340, 95), GameManager.unlocked_waypoints.has("sanctum"), GameManager.current_zone == "sanctum"],
			["灰水渡口（下游商港）", Vector2(490, 210), false, false],
			["圣多马主教城（东境）", Vector2(595, 125), false, false],
		]
		for rg in regions:
			var pt: Vector2 = rg[1]
			var unlocked: bool = rg[2]
			var here: bool = rg[3]
			c.draw_rect(Rect2(pt - Vector2(11, 11), Vector2(22, 22)), ink, true)
			var fill := Color(0.88, 0.22, 0.18) if here else (Color(0.24, 0.72, 0.82) if unlocked else Color(0.62, 0.56, 0.44))
			c.draw_rect(Rect2(pt - Vector2(8, 8), Vector2(16, 16)), fill, true)
			c.draw_string(serif_font, pt + Vector2(-56, 28), rg[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
		c.draw_string(serif_font, Vector2(24, 345), "灰水河自西山矿场流经桤木谷沉砂湾与灰水渡口，最终通往圣多马主教城。", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_soft)
		c.draw_string(serif_font, Vector2(24, 368), "当前时段：%s  |  使用下方路标按钮可直接黑屏传送。" % GameManager.get_time_label(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)


# =============================================================================
# [Tab] PARTY OVERVIEW, EQUIPMENT & POTIONS MENU
# =============================================================================
func _build_party_overlay() -> void:
	_party_panel = OctopathFrame.new()
	_party_panel.variant = OctopathFrame.Variant.BRASS
	_party_panel.set_anchors_preset(Control.PRESET_CENTER)
	_party_panel.offset_left = -410
	_party_panel.offset_right = 410
	_party_panel.offset_top = -265
	_party_panel.offset_bottom = 265
	_party_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_party_panel.visible = false
	add_child(_party_panel)

	var title := Label.new()
	title.text = "队伍总览 · 装备与行囊"
	title.position = Vector2(24, 16)
	_style_lbl(title, 20, Color(0.98, 0.90, 0.66))
	_party_panel.add_child(title)

	_silver_lbl = Label.new()
	_silver_lbl.position = Vector2(460, 20)
	_style_lbl(_silver_lbl, 14, Color(0.96, 0.86, 0.52))
	_party_panel.add_child(_silver_lbl)

	var hint := Label.new()
	hint.text = "[Tab / Esc] 关闭"
	hint.position = Vector2(675, 20)
	_style_lbl(hint, 13, Color(0.84, 0.78, 0.64))
	_party_panel.add_child(hint)

	_roster_box = VBoxContainer.new()
	_roster_box.position = Vector2(24, 58)
	_roster_box.size = Vector2(212, 444)
	_roster_box.add_theme_constant_override("separation", 10)
	_party_panel.add_child(_roster_box)

	var mid := OctopathFrame.new()
	mid.variant = OctopathFrame.Variant.BOSS
	mid.position = Vector2(250, 58)
	mid.size = Vector2(266, 444)
	_party_panel.add_child(mid)

	var pbox := OctopathFrame.new()
	pbox.variant = OctopathFrame.Variant.PORTRAIT
	pbox.position = Vector2(18, 18)
	pbox.size = Vector2(76, 76)
	mid.add_child(pbox)

	_detail_portrait = TextureRect.new()
	_detail_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_portrait.position = Vector2(10, 10)
	_detail_portrait.size = Vector2(56, 56)
	pbox.add_child(_detail_portrait)

	_detail_name = Label.new()
	_detail_name.position = Vector2(106, 22)
	_style_lbl(_detail_name, 20, Color(0.98, 0.94, 0.82))
	mid.add_child(_detail_name)

	_detail_role = Label.new()
	_detail_role.position = Vector2(106, 52)
	_style_lbl(_detail_role, 13, Color(0.84, 0.76, 0.58))
	mid.add_child(_detail_role)

	_detail_stats = Label.new()
	_detail_stats.position = Vector2(20, 108)
	_detail_stats.size = Vector2(226, 110)
	_style_lbl(_detail_stats, 14, Color(0.94, 0.92, 0.84))
	mid.add_child(_detail_stats)

	_detail_equip = Label.new()
	_detail_equip.position = Vector2(20, 226)
	_detail_equip.size = Vector2(226, 90)
	_detail_equip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_detail_equip, 13, Color(0.95, 0.86, 0.58))
	mid.add_child(_detail_equip)

	_detail_bio = Label.new()
	_detail_bio.position = Vector2(20, 326)
	_detail_bio.size = Vector2(226, 96)
	_detail_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_detail_bio, 13, Color(0.84, 0.82, 0.76))
	mid.add_child(_detail_bio)

	var right := OctopathFrame.new()
	right.variant = OctopathFrame.Variant.BOSS
	right.position = Vector2(530, 58)
	right.size = Vector2(266, 444)
	_party_panel.add_child(right)

	var eq_hdr := Label.new()
	eq_hdr.text = "点击更换装备："
	eq_hdr.position = Vector2(18, 16)
	_style_lbl(eq_hdr, 14, Color(0.96, 0.86, 0.56))
	right.add_child(eq_hdr)

	_bag_equip_box = VBoxContainer.new()
	_bag_equip_box.position = Vector2(16, 44)
	_bag_equip_box.size = Vector2(234, 178)
	_bag_equip_box.add_theme_constant_override("separation", 6)
	right.add_child(_bag_equip_box)

	var pot_hdr := Label.new()
	pot_hdr.text = "点击喝药水 / 使用："
	pot_hdr.position = Vector2(18, 232)
	_style_lbl(pot_hdr, 14, Color(0.62, 0.92, 0.68))
	right.add_child(pot_hdr)

	_bag_potion_box = VBoxContainer.new()
	_bag_potion_box.position = Vector2(16, 260)
	_bag_potion_box.size = Vector2(234, 164)
	_bag_potion_box.add_theme_constant_override("separation", 6)
	right.add_child(_bag_potion_box)

	_refresh_party_ui()


func _refresh_party_ui() -> void:
	if _roster_box == null:
		return
	_silver_lbl.text = "银币：%d 枚    线索：%d 条" % [GameManager.silver_coins, GameManager.clues_found.size()]

	for child in _roster_box.get_children():
		child.queue_free()

	for i in range(GameManager.party_members.size()):
		var m: Dictionary = GameManager.party_members[i]
		var st := GameManager.get_member_stats(i)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(210, 98)
		_style_btn(btn, 13)
		var tag := "【队内】" if m["in_party"] else "【未入队】"
		if i == _selected_idx:
			btn.add_theme_stylebox_override("normal", _make_btn_style("res://assets/ui/btn_hover.png"))
		var idx := i
		btn.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -6.0)
			_selected_idx = idx
			_refresh_party_ui()
		)
		_roster_box.add_child(btn)

		var row := HBoxContainer.new()
		row.position = Vector2(10, 12)
		row.size = Vector2(190, 74)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		btn.add_child(row)

		var icon := TextureRect.new()
		icon.texture = load(m["portrait"])
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(52, 52)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

		var txt := Label.new()
		txt.text = "%s %s\nHP %d/%d\nSP %d/%d" % [m["name"], tag, int(m["hp"]), st["max_hp"], int(m["sp"]), st["max_sp"]]
		txt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_lbl(txt, 12, Color(0.96, 0.94, 0.86) if m["in_party"] else Color(0.68, 0.66, 0.62))
		row.add_child(txt)

	var cur: Dictionary = GameManager.party_members[_selected_idx]
	var cst := GameManager.get_member_stats(_selected_idx)
	_detail_portrait.texture = load(cur["portrait"])
	_detail_name.text = cur["name"]
	_detail_role.text = cur["role"] + ("（在队）" if cur["in_party"] else "（未入队）")
	_detail_stats.text = "生命：%d / %d\n灵力：%d / %d\n攻击：%d    防御：%d\n专长：%s" % [
		int(cur["hp"]), cst["max_hp"], int(cur["sp"]), cst["max_sp"], cst["atk"], cst["def"], cur["skill"]
	]
	var w_name := "无" if cur["weapon"] == "" else str(GameManager.item_catalog[cur["weapon"]]["name"])
	var c_name := "无" if cur["charm"] == "" else str(GameManager.item_catalog[cur["charm"]]["name"])
	_detail_equip.text = "当前武器：%s\n当前饰品：%s" % [w_name, c_name]
	_detail_bio.text = cur["bio"]

	for ch in _bag_equip_box.get_children():
		ch.queue_free()
	for ch in _bag_potion_box.get_children():
		ch.queue_free()

	for iid in GameManager.inventory.keys():
		var cnt: int = int(GameManager.inventory[iid])
		if cnt <= 0 or not GameManager.item_catalog.has(iid):
			continue
		var it: Dictionary = GameManager.item_catalog[iid]
		var slot: String = it["slot"]
		var b := Button.new()
		b.custom_minimum_size = Vector2(234, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_btn(b, 12)
		var item_key: String = iid
		if slot == "weapon" or slot == "charm":
			var tag_s := "武" if slot == "weapon" else "饰"
			var bonus_parts: Array[String] = []
			if int(it.get("atk", 0)) > 0:
				bonus_parts.append("+%d攻" % int(it["atk"]))
			if int(it.get("def", 0)) > 0:
				bonus_parts.append("+%d防" % int(it["def"]))
			if int(it.get("hp", 0)) > 0:
				bonus_parts.append("+%d命" % int(it["hp"]))
			if int(it.get("sp", 0)) > 0:
				bonus_parts.append("+%d灵" % int(it["sp"]))
			b.text = "[%s] %s (%s) ×%d" % [tag_s, it["name"], "/".join(bonus_parts), cnt]
			b.tooltip_text = it["desc"]
			b.pressed.connect(func():
				AudioManager.play_sfx("ui_blip", -3.0)
				GameManager.equip_item(_selected_idx, item_key)
			)
			_bag_equip_box.add_child(b)
		elif slot == "potion":
			var p_parts: Array[String] = []
			if int(it.get("heal_hp", 0)) > 0:
				p_parts.append("+%d命" % int(it["heal_hp"]))
			if int(it.get("heal_sp", 0)) > 0:
				p_parts.append("+%d灵" % int(it["heal_sp"]))
			b.text = "%s (%s) ×%d" % [it["name"], "/".join(p_parts), cnt]
			b.tooltip_text = it["desc"]
			b.pressed.connect(func():
				AudioManager.play_sfx("brazier", -5.0)
				GameManager.use_potion(_selected_idx, item_key)
			)
			_bag_potion_box.add_child(b)


# =============================================================================
# [0] QUEST JOURNAL PANEL (重要任务·影响结局 vs 普通任务·道具/支线)
# =============================================================================
func _build_quest_overlay() -> void:
	_quest_panel = OctopathFrame.new()
	_quest_panel.variant = OctopathFrame.Variant.BRASS
	_quest_panel.set_anchors_preset(Control.PRESET_CENTER)
	_quest_panel.offset_left = -390
	_quest_panel.offset_right = 390
	_quest_panel.offset_top = -260
	_quest_panel.offset_bottom = 260
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_quest_panel.visible = false
	add_child(_quest_panel)

	var title := Label.new()
	title.text = "任务卷宗"
	title.position = Vector2(24, 16)
	_style_lbl(title, 20, Color(0.98, 0.90, 0.66))
	_quest_panel.add_child(title)

	var tabs := [
		["main", "重要任务（影响结局）"],
		["side", "普通任务（道具/支线）"],
		["all", "全部"],
	]
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(142, 14)
	tab_row.add_theme_constant_override("separation", 10)
	_quest_panel.add_child(tab_row)
	_quest_tab_btns.clear()
	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		_style_btn(b, 13)
		var filter_key: String = t[0]
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -6.0)
			_quest_filter = filter_key
			_refresh_quest_ui()
		)
		tab_row.add_child(b)
		_quest_tab_btns.append(b)

	var close_hint := Label.new()
	close_hint.text = "[0 / Esc] 关闭"
	close_hint.position = Vector2(648, 20)
	_style_lbl(close_hint, 13, Color(0.85, 0.78, 0.62))
	_quest_panel.add_child(close_hint)

	# Left Column: Quest List
	var left_frame := OctopathFrame.new()
	left_frame.variant = OctopathFrame.Variant.BOSS
	left_frame.position = Vector2(24, 60)
	left_frame.size = Vector2(290, 434)
	_quest_panel.add_child(left_frame)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(14, 14)
	scroll.size = Vector2(262, 406)
	left_frame.add_child(scroll)

	_quest_list_box = VBoxContainer.new()
	_quest_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_quest_list_box)

	# Right Column: Aged Parchment Quest Record
	var right_frame := OctopathFrame.new()
	right_frame.variant = OctopathFrame.Variant.PARCHMENT
	right_frame.position = Vector2(328, 60)
	right_frame.size = Vector2(428, 434)
	_quest_panel.add_child(right_frame)

	_q_detail_title = Label.new()
	_q_detail_title.position = Vector2(22, 20)
	_q_detail_title.size = Vector2(384, 34)
	_style_lbl(_q_detail_title, 20, Color(0.18, 0.12, 0.08), Color(0.94, 0.88, 0.72, 0.7))
	right_frame.add_child(_q_detail_title)

	_q_detail_meta = Label.new()
	_q_detail_meta.position = Vector2(22, 58)
	_q_detail_meta.size = Vector2(384, 26)
	_style_lbl(_q_detail_meta, 13, Color(0.42, 0.24, 0.14), Color(0.94, 0.88, 0.72, 0.5))
	right_frame.add_child(_q_detail_meta)

	_q_detail_reward = Label.new()
	_q_detail_reward.position = Vector2(22, 86)
	_q_detail_reward.size = Vector2(384, 40)
	_q_detail_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_q_detail_reward, 13, Color(0.20, 0.34, 0.22), Color(0.94, 0.88, 0.72, 0.5))
	right_frame.add_child(_q_detail_reward)

	var det_scroll := ScrollContainer.new()
	det_scroll.position = Vector2(22, 134)
	det_scroll.size = Vector2(384, 276)
	right_frame.add_child(det_scroll)

	_q_detail_entries = Label.new()
	_q_detail_entries.custom_minimum_size = Vector2(372, 0)
	_q_detail_entries.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_q_detail_entries, 14, Color(0.18, 0.14, 0.10), Color(0.94, 0.88, 0.72, 0.45))
	det_scroll.add_child(_q_detail_entries)


func _refresh_quest_ui() -> void:
	if _quest_list_box == null:
		return

	var filter_keys := ["main", "side", "all"]
	for i in range(_quest_tab_btns.size()):
		var sp := "res://assets/ui/btn_hover.png" if filter_keys[i] == _quest_filter else "res://assets/ui/btn_normal.png"
		_quest_tab_btns[i].add_theme_stylebox_override("normal", _make_btn_style(sp))

	for c in _quest_list_box.get_children():
		c.queue_free()

	var visible_ids: Array[String] = []
	for qid in GameManager.quest_order:
		var q: Dictionary = GameManager.quests[qid]
		if _quest_filter == "all" or q["category"] == _quest_filter:
			visible_ids.append(qid)

	if visible_ids.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "尚未接取此类任务。\n\n在镇上与不同人物交谈，或在酒馆切换昼夜后再四处转转，便能触发新委托。"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.custom_minimum_size = Vector2(246, 80)
		_style_lbl(empty_lbl, 13, Color(0.76, 0.72, 0.64))
		_quest_list_box.add_child(empty_lbl)
		_q_detail_title.text = "暂无记录"
		_q_detail_meta.text = ""
		_q_detail_reward.text = ""
		_q_detail_entries.text = "与镇上关键人物交谈开启任务后，重要任务（影响结局）与普通任务（道具/支线）会自动分门别类记录于此。"
		return

	if not visible_ids.has(_quest_selected_id):
		_quest_selected_id = visible_ids[0]

	for qid in visible_ids:
		var q: Dictionary = GameManager.quests[qid]
		var b := Button.new()
		b.custom_minimum_size = Vector2(248, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_btn(b, 13)
		var cat_tag := "【重要】" if q["category"] == "main" else "【普通】"
		var st_tag := ""
		if q["status"] == "completed":
			st_tag = " · 已结"
		elif q["status"] == "failed":
			st_tag = " · 生变"
		b.text = "%s%s%s" % [cat_tag, q["title"], st_tag]
		if q["category"] == "main":
			b.add_theme_color_override("font_color", Color(1.0, 0.84, 0.56))
		else:
			b.add_theme_color_override("font_color", Color(0.74, 0.94, 0.82))
		if qid == _quest_selected_id:
			b.add_theme_stylebox_override("normal", _make_btn_style("res://assets/ui/btn_hover.png"))
		var target_qid := qid
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -6.0)
			_quest_selected_id = target_qid
			_refresh_quest_ui()
		)
		_quest_list_box.add_child(b)

	var sel: Dictionary = GameManager.quests[_quest_selected_id]
	var cat_name := "重要任务 · 影响结局" if sel["category"] == "main" else "普通任务 · 道具/支线"
	var st_name := "进行中"
	if sel["status"] == "completed":
		st_name = "已完成"
	elif sel["status"] == "failed":
		st_name = "已生变/错失"
	_q_detail_title.text = sel["title"]
	_q_detail_meta.text = "%s  |  来源：%s  |  状态：%s" % [cat_name, sel["giver"], st_name]
	_q_detail_reward.text = ("关联/回报：" + str(sel["reward_hint"])) if str(sel["reward_hint"]) != "" else ""
	var lines: Array[String] = []
	for idx in range(sel["entries"].size()):
		lines.append("• " + str(sel["entries"][idx]))
	_q_detail_entries.text = "\n\n".join(lines)


# =============================================================================
# [Esc] PAUSE MENU & SHARED SETTINGS PANEL
# =============================================================================
func _build_pause_overlay() -> void:
	_pause_panel = OctopathFrame.new()
	_pause_panel.variant = OctopathFrame.Variant.BRASS
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.offset_left = -190
	_pause_panel.offset_right = 190
	_pause_panel.offset_top = -195
	_pause_panel.offset_bottom = 195
	_pause_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_panel.visible = false
	add_child(_pause_panel)

	var title := Label.new()
	title.text = "旅 途 暂 停"
	title.position = Vector2(20, 22)
	title.size = Vector2(340, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(title, 24, Color(0.98, 0.90, 0.66))
	_pause_panel.add_child(title)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(46, 74)
	vbox.size = Vector2(288, 286)
	vbox.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(vbox)

	var on_return_title := func():
		close_all()
		GameManager.return_to_title_requested.emit()
	var items := [
		["继续旅途", func(): close_all()],
		["游戏设置", func(): open_settings(true)],
		["保存进度（暂未开放）", func(): GameManager.toast_requested.emit("存档系统将在后续版本开放。")],
		["返回主菜单", on_return_title],
		["退出游戏", func(): get_tree().quit()],
	]
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.custom_minimum_size = Vector2(288, 44)
		_style_btn(b, 15)
		var cb: Callable = it[1]
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_blip", -5.0)
			cb.call()
		)
		vbox.add_child(b)


func _build_settings_overlay() -> void:
	_settings_panel = OctopathFrame.new()
	_settings_panel.variant = OctopathFrame.Variant.BRASS
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -250
	_settings_panel.offset_right = 250
	_settings_panel.offset_top = -185
	_settings_panel.offset_bottom = 185
	_settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_panel.visible = false
	add_child(_settings_panel)

	var title := Label.new()
	title.text = "游 戏 设 置"
	title.position = Vector2(24, 20)
	title.size = Vector2(452, 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(title, 22, Color(0.98, 0.90, 0.66))
	_settings_panel.add_child(title)

	var vbox := VBoxContainer.new()
	vbox.position = Vector2(36, 72)
	vbox.size = Vector2(428, 210)
	vbox.add_theme_constant_override("separation", 16)
	_settings_panel.add_child(vbox)

	_bgm_val_lbl = _add_setting_row(vbox, "背景音乐", func(delta_step: int):
		AudioManager.set_bgm_volume(AudioManager.bgm_volume + float(delta_step) * 0.1)
		_refresh_settings_ui()
	)
	_sfx_val_lbl = _add_setting_row(vbox, "音效音量", func(delta_step: int):
		AudioManager.set_sfx_volume(AudioManager.sfx_volume + float(delta_step) * 0.1)
		_refresh_settings_ui()
	)
	_cam_val_lbl = _add_setting_row(vbox, "视角高度", func(delta_step: int):
		GameManager.camera_height_preset = (GameManager.camera_height_preset + delta_step + 3) % 3
		GameManager.settings_changed.emit()
		_refresh_settings_ui()
	)
	_hints_val_lbl = _add_setting_row(vbox, "按键提示", func(_delta_step: int):
		GameManager.show_key_hints = not GameManager.show_key_hints
		GameManager.settings_changed.emit()
		_refresh_settings_ui()
	)

	var back_btn := Button.new()
	back_btn.text = "确认返回"
	back_btn.position = Vector2(160, 302)
	back_btn.size = Vector2(180, 44)
	_style_btn(back_btn, 15)
	back_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -5.0)
		_settings_panel.visible = false
		if _settings_return_to_pause:
			_pause_panel.visible = true
		else:
			GameManager.menu_open = false
	)
	_settings_panel.add_child(back_btn)
	_refresh_settings_ui()


func _add_setting_row(parent: VBoxContainer, label_text: String, on_step: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)

	var name_l := Label.new()
	name_l.text = label_text
	name_l.custom_minimum_size = Vector2(130, 34)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_lbl(name_l, 15, Color(0.95, 0.92, 0.84))
	row.add_child(name_l)

	var minus_b := Button.new()
	minus_b.text = "◀"
	minus_b.custom_minimum_size = Vector2(44, 34)
	_style_btn(minus_b, 14)
	minus_b.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -6.0)
		on_step.call(-1)
	)
	row.add_child(minus_b)

	var val_l := Label.new()
	val_l.custom_minimum_size = Vector2(170, 34)
	val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_lbl(val_l, 15, Color(0.98, 0.88, 0.56))
	row.add_child(val_l)

	var plus_b := Button.new()
	plus_b.text = "▶"
	plus_b.custom_minimum_size = Vector2(44, 34)
	_style_btn(plus_b, 14)
	plus_b.pressed.connect(func():
		AudioManager.play_sfx("ui_blip", -6.0)
		on_step.call(1)
	)
	row.add_child(plus_b)
	return val_l


func _refresh_settings_ui() -> void:
	if _bgm_val_lbl == null:
		return
	_bgm_val_lbl.text = "%d%%" % int(round(AudioManager.bgm_volume * 100.0))
	_sfx_val_lbl.text = "%d%%" % int(round(AudioManager.sfx_volume * 100.0))
	var cam_names := ["标准俯角", "高俯角（默认）", "广角远景"]
	_cam_val_lbl.text = cam_names[clampi(GameManager.camera_height_preset, 0, 2)]
	_hints_val_lbl.text = "显示" if GameManager.show_key_hints else "隐藏"


# =============================================================================
# PUBLIC OPEN / CLOSE HELPERS & HOTKEYS ([M], [Tab], [0], [Esc])
# =============================================================================
func open_map() -> void:
	close_all()
	_map_panel.visible = true
	_map_tab = 1 if GameManager.current_zone == "sewer" else 0
	GameManager.menu_open = true
	_update_map_tabs()
	_map_canvas.queue_redraw()


func open_party() -> void:
	close_all()
	_party_panel.visible = true
	GameManager.menu_open = true
	_refresh_party_ui()


func open_quests() -> void:
	close_all()
	_quest_panel.visible = true
	GameManager.menu_open = true
	_refresh_quest_ui()


func open_pause() -> void:
	close_all()
	_pause_panel.visible = true
	GameManager.menu_open = true


func open_settings(return_to_pause: bool = false) -> void:
	close_all()
	_settings_return_to_pause = return_to_pause
	_settings_panel.visible = true
	GameManager.menu_open = true
	_refresh_settings_ui()


func is_any_open() -> bool:
	return _map_panel.visible or _party_panel.visible or _quest_panel.visible or _pause_panel.visible or _settings_panel.visible


func close_all() -> void:
	_map_panel.visible = false
	_party_panel.visible = false
	_quest_panel.visible = false
	_pause_panel.visible = false
	_settings_panel.visible = false
	GameManager.menu_open = false


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return

	# Allow closing settings from Title Screen with Esc too
	if not GameManager.game_started:
		if _settings_panel.visible and (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			AudioManager.play_sfx("ui_blip", -6.0)
			_settings_panel.visible = false
			GameManager.menu_open = false
		return

	if GameManager.game_over or GameManager.dialogue_active:
		return

	if key.physical_keycode == KEY_M or key.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -5.0)
		if _map_panel.visible:
			close_all()
		else:
			open_map()
	elif key.physical_keycode == KEY_TAB or key.keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -5.0)
		if _party_panel.visible:
			close_all()
		else:
			open_party()
	elif key.physical_keycode == KEY_0 or key.keycode == KEY_0 or key.physical_keycode == KEY_KP_0:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -5.0)
		if _quest_panel.visible:
			close_all()
		else:
			open_quests()
	elif key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		if _settings_panel.visible:
			_settings_panel.visible = false
			if _settings_return_to_pause:
				_pause_panel.visible = true
			else:
				GameManager.menu_open = false
		elif is_any_open():
			close_all()
		else:
			open_pause()
