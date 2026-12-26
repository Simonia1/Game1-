extends Control
class_name GameMenus

## 100% OPAQUE Handcrafted Pixel-Art JRPG Menus:
##  - [M]   Full Parchment Map (Aldervale Surface / Underground Sewer / 5-Region World Map)
##  - [Tab] Party Overview (Member Portraits, Stats, Equip Weapons/Charms, Drink Potions)

var player_ref: Node3D
var ui_theme: Theme
var serif_font: Font

var _map_panel: OctopathFrame
var _map_canvas: Control
var _map_tab: int = 0  # 0=Aldervale, 1=Sewer, 2=Province World Map
var _map_tab_btns: Array[Button] = []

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
	GameManager.party_changed.connect(_refresh_party_ui)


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
# [M] PARCHMENT MAP OVERLAY
# =============================================================================
func _build_map_overlay() -> void:
	_map_panel = OctopathFrame.new()
	_map_panel.variant = OctopathFrame.Variant.BRASS
	_map_panel.set_anchors_preset(Control.PRESET_CENTER)
	_map_panel.offset_left = -380
	_map_panel.offset_right = 380
	_map_panel.offset_top = -265
	_map_panel.offset_bottom = 265
	_map_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_panel.visible = false
	add_child(_map_panel)

	var title := Label.new()
	title.text = "舆图卷宗"
	title.position = Vector2(24, 16)
	_style_lbl(title, 20, Color(0.98, 0.90, 0.66))
	_map_panel.add_child(title)

	var tabs := ["地表 · 桤木谷", "地下 · 暗渠网", "灰水流域（五区）"]
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(160, 14)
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

	# Solid aged parchment map drawing surface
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

	# Colored pixel-swatch legend row
	var leg_row := HBoxContainer.new()
	leg_row.position = Vector2(26, 480)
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


func _update_map_tabs() -> void:
	for i in range(_map_tab_btns.size()):
		var style_path := "res://assets/ui/btn_hover.png" if i == _map_tab else "res://assets/ui/btn_normal.png"
		_map_tab_btns[i].add_theme_stylebox_override("normal", _make_btn_style(style_path))


func draw_map_board(c: Control) -> void:
	var w := c.size.x
	var h := c.size.y
	var ink := Color(0.18, 0.13, 0.09, 1.0)
	var ink_soft := Color(0.32, 0.25, 0.18, 0.85)
	var water := Color(0.30, 0.48, 0.56, 0.85)
	var road := Color(0.68, 0.60, 0.45, 1.0)
	var terrace := Color(0.56, 0.48, 0.36, 0.85)

	if _map_tab == 0:
		# SURFACE ALDERVALE MAP (X: -48..+48, Z: -43..+39)
		var to_px := func(wx: float, wz: float) -> Vector2:
			return Vector2(((wx + 48.0) / 96.0) * w, ((wz + 43.0) / 82.0) * h)

		# River band
		var r0: Vector2 = to_px.call(-48.0, -1.6)
		var r1: Vector2 = to_px.call(48.0, 4.6)
		c.draw_rect(Rect2(r0.x, r0.y, r1.x - r0.x, r1.y - r0.y), water, true)
		c.draw_line(Vector2(r0.x, r0.y), Vector2(r1.x, r0.y), ink_soft, 2.0)
		c.draw_line(Vector2(r0.x, r1.y), Vector2(r1.x, r1.y), ink_soft, 2.0)

		# Main Roads & Crossings
		var p_plaza0: Vector2 = to_px.call(-10.0, 5.0)
		var p_plaza1: Vector2 = to_px.call(10.0, 18.0)
		c.draw_rect(Rect2(p_plaza0, p_plaza1 - p_plaza0), road, true)
		# North-South avenue & East-West lanes
		c.draw_rect(Rect2(to_px.call(-2.5, -39.0), to_px.call(2.5, 34.0) - to_px.call(-2.5, -39.0)), road, true)
		c.draw_rect(Rect2(to_px.call(-38.0, 10.5), to_px.call(36.0, 14.0) - to_px.call(-38.0, 10.5)), road, true)
		c.draw_rect(Rect2(to_px.call(-28.0, -14.0), to_px.call(20.0, -11.0) - to_px.call(-28.0, -14.0)), road, true)
		# Central bridge + East wooden bridge + West barge route
		c.draw_rect(Rect2(to_px.call(-2.6, -3.5), to_px.call(2.6, 6.5) - to_px.call(-2.6, -3.5)), Color(0.54, 0.44, 0.32), true)
		c.draw_rect(Rect2(to_px.call(34.0, -2.5), to_px.call(38.0, 5.5) - to_px.call(34.0, -2.5)), Color(0.54, 0.44, 0.32), true)
		c.draw_line(to_px.call(-41.0, 6.0), to_px.call(-41.0, -3.5), Color(0.14, 0.32, 0.42), 3.0)

		# Elevated Terraces (West Tavern & North-East Priory)
		var wt0: Vector2 = to_px.call(-36.0, 8.5)
		var wt1: Vector2 = to_px.call(-14.0, 24.5)
		c.draw_rect(Rect2(wt0, wt1 - wt0), terrace, true)
		c.draw_rect(Rect2(wt0, wt1 - wt0), ink, false, 2.0)

		var pt0: Vector2 = to_px.call(14.0, -31.0)
		var pt1: Vector2 = to_px.call(33.0, -13.0)
		c.draw_rect(Rect2(pt0, pt1 - pt0), terrace, true)
		c.draw_rect(Rect2(pt0, pt1 - pt0), ink, false, 2.0)

		# District Labels (positioned away from marker squares)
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

		# Town NPCs (green dots)
		for np in [
			Vector2(-4.5, 11.5), Vector2(4.8, 11.5), Vector2(3.2, 6.2), Vector2(-25.0, 14.0),
			Vector2(-28.0, 30.0), Vector2(18.0, 10.0), Vector2(31.0, 22.0), Vector2(-38.0, 5.5),
			Vector2(-24.0, -11.5), Vector2(22.0, -24.0), Vector2(-4.0, -25.0), Vector2(8.0, -10.0),
		]:
			var pt: Vector2 = to_px.call(np.x, np.y)
			c.draw_rect(Rect2(pt - Vector2(4, 4), Vector2(8, 8)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.28, 0.78, 0.36), true)

		# Braziers / Lantern Shrines (orange dots)
		for bp in [Vector2(-11.0, 13.0), Vector2(12.0, -8.0), Vector2(-8.0, -27.0)]:
			var pt: Vector2 = to_px.call(bp.x, bp.y)
			c.draw_rect(Rect2(pt - Vector2(4.5, 4.5), Vector2(9, 9)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(2.5, 2.5), Vector2(5, 5)), Color(0.95, 0.56, 0.16), true)

		# Underground Hatch & Ferry markers (cyan squares)
		for hp in [Vector2(-20.0, 15.8), Vector2(21.5, 6.0), Vector2(-23.0, -14.5), Vector2(18.0, -26.0), Vector2(-41.0, 4.5)]:
			var pt: Vector2 = to_px.call(hp.x, hp.y)
			c.draw_rect(Rect2(pt - Vector2(5, 5), Vector2(10, 10)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), Color(0.18, 0.78, 0.88), true)

		# Live Player Position on Surface
		if GameManager.current_zone == "village" and player_ref and is_instance_valid(player_ref):
			var pp: Vector2 = to_px.call(player_ref.global_position.x, player_ref.global_position.z)
			c.draw_rect(Rect2(pp - Vector2(6, 6), Vector2(12, 12)), ink, true)
			c.draw_rect(Rect2(pp - Vector2(4, 4), Vector2(8, 8)), Color(0.88, 0.20, 0.18), true)

	elif _map_tab == 1:
		# UNDERGROUND SEWER NETWORK (X: -28..+28, Z: -32..+20)
		var to_px := func(wx: float, wz: float) -> Vector2:
			return Vector2(((wx + 28.0) / 56.0) * w, ((wz + 32.0) / 52.0) * h)

		var tun_col := Color(0.36, 0.42, 0.44, 0.90)
		# Main corridors
		c.draw_rect(Rect2(to_px.call(-24, 10), to_px.call(-15, 18) - to_px.call(-24, 10)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(-22, 3), to_px.call(26, 9) - to_px.call(-22, 3)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(-23, -22), to_px.call(-17, 10) - to_px.call(-23, -22)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(-22, -23), to_px.call(21, -17) - to_px.call(-22, -23)), tun_col, true)
		c.draw_rect(Rect2(to_px.call(10, -29), to_px.call(21, -16) - to_px.call(10, -29)), tun_col, true)

		# Shortcut gate marker
		var gpos: Vector2 = to_px.call(8.5, -20.0)
		var gcol := Color(0.28, 0.72, 0.36) if GameManager.shortcuts_unlocked.has("sewer_cellar_gate") else Color(0.82, 0.24, 0.20)
		c.draw_rect(Rect2(gpos - Vector2(4, 12), Vector2(8, 24)), gcol, true)

		# Wall Ladder exits (cyan squares)
		for lp in [Vector2(-22.5, 14.0), Vector2(23.5, 6.0), Vector2(-20.0, -14.5), Vector2(15.5, -27.0)]:
			var pt: Vector2 = to_px.call(lp.x, lp.y)
			c.draw_rect(Rect2(pt - Vector2(5, 5), Vector2(10, 10)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(3, 3), Vector2(6, 6)), Color(0.18, 0.78, 0.88), true)

		# Gas Valves (orange dots)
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
		var regions := [
			["白石矿场（上游·规划中）", Vector2(95, 210), false],
			["桤木谷（当前所在）", Vector2(340, 210), true],
			["北林与旧修道院（可前往）", Vector2(340, 95), true],
			["灰水渡口（下游商港·规划中）", Vector2(490, 210), false],
			["圣多马主教城（东境·规划中）", Vector2(600, 125), false],
		]
		c.draw_line(Vector2(490, 210), Vector2(600, 125), ink_soft, 3.0)
		for rg in regions:
			var pt: Vector2 = rg[1]
			var active: bool = rg[2]
			c.draw_rect(Rect2(pt - Vector2(10, 10), Vector2(20, 20)), ink, true)
			c.draw_rect(Rect2(pt - Vector2(7, 7), Vector2(14, 14)), Color(0.86, 0.26, 0.22) if active else Color(0.62, 0.56, 0.44), true)
			c.draw_string(serif_font, pt + Vector2(-58, 28), rg[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
		c.draw_string(serif_font, Vector2(24, 355), "灰水河自西山矿场流经桤木谷与灰水渡口，最终汇入东境主教城。", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink_soft)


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

	# Left Column: 4 Party Member Roster Buttons
	_roster_box = VBoxContainer.new()
	_roster_box.position = Vector2(24, 58)
	_roster_box.size = Vector2(212, 444)
	_roster_box.add_theme_constant_override("separation", 10)
	_party_panel.add_child(_roster_box)

	# Middle Column: Selected Character Details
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

	# Right Column: Equipment Bag & Potions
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

	# Selected Character Details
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

	# Rebuild Equipment & Potion Buttons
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
			var bonus_str := "/".join(bonus_parts)
			b.text = "[%s] %s (%s) ×%d" % [tag_s, it["name"], bonus_str, cnt]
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


func open_map() -> void:
	_party_panel.visible = false
	_map_panel.visible = true
	_map_tab = 1 if GameManager.current_zone == "sewer" else 0
	GameManager.menu_open = true
	_update_map_tabs()
	_map_canvas.queue_redraw()


func open_party() -> void:
	_map_panel.visible = false
	_party_panel.visible = true
	GameManager.menu_open = true
	_refresh_party_ui()


func close_all() -> void:
	_map_panel.visible = false
	_party_panel.visible = false
	GameManager.menu_open = false


func _input(event: InputEvent) -> void:
	if not GameManager.game_started or GameManager.game_over or GameManager.dialogue_active:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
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
	elif (key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE) and GameManager.menu_open:
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_blip", -6.0)
		close_all()
