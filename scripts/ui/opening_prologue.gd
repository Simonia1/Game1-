extends Control
class_name OpeningPrologueCG

## Cinematic 4-Slide Illustrated HD-2D Opening Prologue CG Sequence
## Plays on New Game for all 4 protagonists with Ken Burns pan/zoom,
## cinema letterbox bars, bgm_prologue rain-and-harp overture, and crisp serif captions.
## Controls: [Space / Enter / Click] Next slide, [Esc] Skip prologue.

signal finished()

var _slides: Array[Dictionary] = []
var _idx: int = 0
var _active: bool = false
var _opened_msec: int = 0
var _pan_tween: Tween

var _bg_rect: TextureRect
var _portrait_frame: OctopathFrame
var _portrait_rect: TextureRect
var _chapter_lbl: Label
var _title_lbl: Label
var _caption_frame: OctopathFrame
var _caption_lbl: Label
var _hint_lbl: Label
var _skip_btn: Button
var _fade_veil: ColorRect
var _font: Font


func setup(theme_ref: Theme, font_ref: Font) -> void:
	theme = theme_ref
	_font = font_ref
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# Solid obsidian cinema backdrop
	var back := ColorRect.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.color = Color(0.03, 0.03, 0.04, 1.0)
	add_child(back)

	# Clipped widescreen illustration viewport (for smooth Ken Burns pan & zoom)
	var stage_clip := Control.new()
	stage_clip.clip_contents = true
	stage_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_clip.offset_top = 42
	stage_clip.offset_bottom = -172
	add_child(stage_clip)

	_bg_rect = TextureRect.new()
	_bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg_rect.modulate = Color(0.96, 0.94, 0.90, 1.0)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_clip.add_child(_bg_rect)

	# Dark subtle bottom edge gradient for readable top header
	var top_bar := ColorRect.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 42
	top_bar.color = Color(0.04, 0.04, 0.05, 1.0)
	add_child(top_bar)

	_chapter_lbl = Label.new()
	_chapter_lbl.position = Vector2(28, 10)
	_chapter_lbl.add_theme_font_size_override("font_size", 14)
	_chapter_lbl.add_theme_color_override("font_color", Color(0.88, 0.78, 0.56))
	add_child(_chapter_lbl)

	_title_lbl = Label.new()
	_title_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_title_lbl.offset_left = -240
	_title_lbl.offset_right = 240
	_title_lbl.offset_top = 8
	_title_lbl.offset_bottom = 36
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.92, 0.76))
	add_child(_title_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "跳过序幕 [Esc]"
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.offset_left = -168
	_skip_btn.offset_right = -20
	_skip_btn.offset_top = 6
	_skip_btn.offset_bottom = 36
	_skip_btn.add_theme_font_size_override("font_size", 13)
	_skip_btn.add_theme_color_override("font_color", Color(0.92, 0.86, 0.72))
	_skip_btn.flat = true
	_skip_btn.pressed.connect(_finish_prologue)
	add_child(_skip_btn)

	# Bottom opaque cinema narration box (100% solid pixel brass border, zero glass!)
	var bot_bar := ColorRect.new()
	bot_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_bar.offset_top = -172
	bot_bar.color = Color(0.04, 0.04, 0.05, 1.0)
	add_child(bot_bar)

	_caption_frame = OctopathFrame.new()
	_caption_frame.variant = OctopathFrame.Variant.BRASS
	_caption_frame.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption_frame.offset_left = -460
	_caption_frame.offset_right = 460
	_caption_frame.offset_top = -156
	_caption_frame.offset_bottom = -18
	add_child(_caption_frame)

	_portrait_frame = OctopathFrame.new()
	_portrait_frame.variant = OctopathFrame.Variant.PORTRAIT
	_portrait_frame.position = Vector2(20, 18)
	_portrait_frame.size = Vector2(102, 102)
	_portrait_frame.visible = false
	_caption_frame.add_child(_portrait_frame)

	_portrait_rect = TextureRect.new()
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.position = Vector2(9, 9)
	_portrait_rect.size = Vector2(84, 84)
	_portrait_frame.add_child(_portrait_rect)

	_caption_lbl = Label.new()
	_caption_lbl.position = Vector2(30, 20)
	_caption_lbl.size = Vector2(860, 82)
	_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_lbl.add_theme_font_size_override("font_size", 17)
	_caption_lbl.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	_caption_lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.04, 0.03, 1.0))
	_caption_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_caption_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_caption_frame.add_child(_caption_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(680, 104)
	_hint_lbl.size = Vector2(214, 22)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", Color(0.88, 0.78, 0.56))
	_caption_frame.add_child(_hint_lbl)

	_fade_veil = ColorRect.new()
	_fade_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_veil.color = Color(0.02, 0.02, 0.03, 0.0)
	_fade_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_veil)


func play_for_protagonist(pid: String) -> void:
	_slides = [
		{
			"chapter": "序幕  一 / 四",
			"title": "灰 水 流 域",
			"image": "res://assets/ui/cg_basin_overview.png",
			"portrait": "",
			"text": "灰水河从西山白石矿场奔涌而下，在中游桤木谷的百年石闸前滞留回湾，再经灰水渡口注入东境海湾。三年前起，河谷低洼处的穷人陆续咳血起白痂，主教城传言那是修道院假神迹招来的天谴。"
		},
		{
			"chapter": "序幕  二 / 四",
			"title": "七 天 前 的 雨 夜",
			"image": "res://assets/ui/cg_rain_bridge.png",
			"portrait": "",
			"text": "七天前的暴雨夜，奉命核查旧账的审计老司铎马提亚在橡木桶酒馆喝下半杯温红酒，步入石桥北坡后便再未归来。次日一早，反锁的修道院酒窖里躺着一具冰冷尸身，一封『抗税暴乱』急报快马送往东境。"
		},
		{
			"chapter": "序幕  三 / 四",
			"title": "冬 至 钟 声 将 近",
			"image": "res://assets/ui/cg_cellar_seal.png",
			"portrait": "",
			"text": "被裁纸刀齐根切走的调防卷宗、酒桶缝里掉落的黄铜袖扣、东侧大闸下冲不走的灰白淤泥……审讯裁判官卡西乌斯已在圣多马主教城整军，冬至大审一开，整座河谷的生死便将定音。"
		},
	]

	match pid:
		"lyra":
			_slides.append({
				"chapter": "序幕  四 / 四  莱拉篇",
				"title": "灰水渡口  修灯巷",
				"image": "res://assets/ui/cg_basin_overview.png",
				"portrait": "res://assets/portraits/lyra.png",
				"text": "灰水渡口雾气未散。师父科林卧病在床，师兄加文又企图出卖铺子。二十岁的修灯学徒莱拉提上旧铜油灯：趁官兵封谷之前，她必须保住师父的铺子、北上讨回那笔六十枚银币的硝油欠账。"
			})
		"ada":
			_slides.append({
				"chapter": "序幕  四 / 四  艾达篇",
				"title": "圣多马主教城  审计署",
				"image": "res://assets/ui/cg_solstice_dusk.png",
				"portrait": "res://assets/portraits/ada.png",
				"text": "圣多马大教堂的暮钟敲过三响。三十五岁的资深文书艾达合上残缺的旧档，收好上司范伦丁签发的搜查令。恩师马提亚绝不会平白死于醉酒——她要亲自西行入谷，把账本与尸体一页页翻个明白。"
			})
		"vael":
			_slides.append({
				"chapter": "序幕  四 / 四  维尔篇",
				"title": "桤木谷  南石桥夜班",
				"image": "res://assets/ui/cg_rain_bridge.png",
				"portrait": "res://assets/portraits/vael.png",
				"text": "深夜的灰水河雾冷得刺骨。守桥兵维尔攥紧铁戟，脑子里挥之不去的是周二夜里被副执事威逼着搬尸进酒窖时掉落的那枚黄铜袖扣，以及北岸雾里那个死去三年的旧班长背影。"
			})
		_:
			_slides.append({
				"chapter": "序幕  四 / 四  老奥林篇",
				"title": "白石矿场  外围工棚",
				"image": "res://assets/ui/cg_solstice_dusk.png",
				"portrait": "res://assets/portraits/orin.png",
				"text": "西山寒风卷着细白石粉掠过矿坑。老水利机械匠奥林被矿监哈尔收走了腰牌，袖口还沾着从抽水泵叶轮里抠出的灰白矿泥——那玩意儿，跟桤木谷暗渠底下淤了三年的毒泥一模一样。"
			})

	_idx = 0
	_active = true
	visible = true
	AudioManager.play_bgm("bgm_prologue")
	_show_slide(0)


func _show_slide(i: int) -> void:
	_idx = i
	_opened_msec = Time.get_ticks_msec()
	var s: Dictionary = _slides[_idx]
	_chapter_lbl.text = str(s["chapter"])
	_title_lbl.text = str(s["title"])
	_caption_lbl.text = str(s["text"])
	_hint_lbl.text = "空格 / 点击 启程" if _idx >= _slides.size() - 1 else "空格 / 点击 继续  (%d/%d)" % [_idx + 1, _slides.size()]

	var ppath: String = str(s.get("portrait", ""))
	if ppath != "" and ResourceLoader.exists(ppath):
		_portrait_frame.visible = true
		_portrait_rect.texture = load(ppath)
		_caption_lbl.position = Vector2(138, 18)
		_caption_lbl.size = Vector2(752, 82)
	else:
		_portrait_frame.visible = false
		_caption_lbl.position = Vector2(30, 20)
		_caption_lbl.size = Vector2(860, 82)

	var ipath: String = str(s["image"])
	if ResourceLoader.exists(ipath):
		_bg_rect.texture = load(ipath)
		# Crisp Ken Burns subtle slow zoom & pan
		if _pan_tween and _pan_tween.is_valid():
			_pan_tween.kill()
		_bg_rect.pivot_offset = Vector2(640, 250)
		_bg_rect.scale = Vector2(1.02, 1.02)
		_bg_rect.position = Vector2(0, 0)
		_pan_tween = create_tween().set_parallel(true)
		_pan_tween.tween_property(_bg_rect, "scale", Vector2(1.10, 1.10), 9.0).set_trans(Tween.TRANS_SINE)
		_pan_tween.tween_property(_bg_rect, "position", Vector2(-18 if i % 2 == 0 else 18, -8), 9.0).set_trans(Tween.TRANS_SINE)

	_fade_veil.color.a = 0.75
	var ftw := create_tween()
	ftw.tween_property(_fade_veil, "color:a", 0.0, 0.35)


func _advance() -> void:
	if not _active:
		return
	if Time.get_ticks_msec() - _opened_msec < 160:
		return
	AudioManager.play_sfx("ui_blip", -5.0)
	if _idx + 1 < _slides.size():
		_show_slide(_idx + 1)
	else:
		_finish_prologue()


func _finish_prologue() -> void:
	if not _active:
		return
	_active = false
	if _pan_tween and _pan_tween.is_valid():
		_pan_tween.kill()
	visible = false
	finished.emit()


func _input(event: InputEvent) -> void:
	if not _active:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.physical_keycode == KEY_ESCAPE or key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_finish_prologue()
			return
		if key.physical_keycode == KEY_SPACE or key.keycode == KEY_SPACE or key.physical_keycode == KEY_ENTER or key.physical_keycode == KEY_KP_ENTER or key.keycode == KEY_ENTER:
			get_viewport().set_input_as_handled()
			_advance()
			return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		if not _skip_btn.get_global_rect().has_point(mb.position):
			get_viewport().set_input_as_handled()
			_advance()
