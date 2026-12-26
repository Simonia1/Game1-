extends Node3D
class_name UndergroundSewerZone

## 3D Vaulted Underground Sewer, Marsh-Gas Conduits, Sealed Ossuary & Murder Wine Cellar!
## Spatially aligned 1:1 with the Aldervale surface hatches above:
##  - tavern_cellar  (-20, +14) : Martha's Tavern Cellar + Overhead Eavesdropping Grate
##  - mill_sluice    (+22, +6)  : Miller Greg's Waterwheel Drain + Valve #2
##  - graveyard_well (-20, -14) : Under-River Tunnel -> North Graveyard Dry Well
##  - priory_cellar  (+16, -26) : Mathias Murder Wine Cellar + One-Way Iron Shortcut Gate

var _torch_lights: Array[OmniLight3D] = []
var _time: float = 0.0


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "tavern_cellar") -> void:
	_create_sewer_environment()

	# =========================================================================
	# 1. INTERCONNECTED UNDERGROUND CHAMBERS & VAULTED BLENDER TUNNELS
	# =========================================================================
	# Continuous underground stone floor slab with smooth collision across all rooms/corridors
	# (Walls carve out exact walkable chambers & tunnels so player never falls into void!)
	HD2DSceneHelper.add_ground_slab(self, "SewerBaseFloor", Vector3(56.0, 0.8, 56.0), Vector3(0.0, -0.4, -6.0), "res://assets/textures/sanctum_floor.png", 0.22, true)

	# Glowing murky subterranean water channels running beneath the grates
	_add_canal_water(Vector3(0.0, -0.18, 6.0), Vector2(46.0, 1.8))
	_add_canal_water(Vector3(-20.0, -0.18, -4.0), Vector2(1.8, 22.0))

	# --- A. South-West Tavern Cellar Room (X: -24..-15, Z: +10..+18) ---
	_add_stone_wall(Vector3(-24.5, 1.8, 14.0), Vector3(1.2, 3.6, 9.0))
	_add_stone_wall(Vector3(-14.5, 1.8, 14.0), Vector3(1.2, 3.6, 9.0))
	_add_cutaway_south_wall(Vector3(-19.5, 0.0, 18.5), Vector3(11.0, 0.52, 1.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-22.2, 0.0, 15.8), 90.0, Vector3.ONE)
	# Real vertical iron wall ladder mounted on West stone wall climbing up to Tavern backyard!
	_spawn_hatch(Vector3(-23.7, 0.0, 13.0), "village", "tavern_cellar", "沿墙梯爬回玛莎酒馆后院（地表）", "res://assets/models/wall_ladder.glb", 90.0)
	_add_torch(Vector3(-23.2, 2.3, 14.2), Color(1.0, 0.72, 0.34))
	_spawn_clue(Vector3(-17.2, 0.05, 13.5), "tavern_eavesdrop", "酒馆地板透气铁栅", [], Color(1.0, 0.84, 0.44), _on_tavern_eavesdrop)

	# --- B. Main South East-West Vaulted Sewer Conduit (Z = +6, X = -18..+22) ---
	for x in [-12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_tunnel_ew.glb", Vector3(x, 0.0, 6.0), 0.0, Vector3.ONE)
	# North wall stays tall (frames back cleanly); South wall is cutaway curb so HD-2D camera sees inside!
	_add_cutaway_south_wall(Vector3(1.0, 0.0, 9.8), Vector3(31.0, 0.55, 1.0))
	_add_stone_wall(Vector3(3.0, 1.8, 2.2), Vector3(39.0, 3.6, 1.0))

	# Valve #1 directly under Town Plaza Fountain (X = 0, Z = +7.8)
	_spawn_valve(Vector3(0.0, 0.0, 3.8), "valve_plaza", "广场喷泉下方的地气总阀", 0.0)
	_add_torch(Vector3(-6.0, 2.4, 3.0), Color(1.0, 0.68, 0.30))
	_add_torch(Vector3(6.0, 2.4, 3.0), Color(0.32, 0.90, 1.0))

	# --- C. South-East Mill Sluice Drain Chamber (X: +19..+26, Z: +2..+10) ---
	_add_stone_wall(Vector3(26.5, 1.8, 6.0), Vector3(1.2, 3.6, 9.0))
	_add_cutaway_south_wall(Vector3(22.0, 0.0, 10.2), Vector3(9.0, 0.55, 1.2))
	_add_stone_wall(Vector3(22.0, 1.8, 1.8), Vector3(9.0, 3.6, 1.2))
	_spawn_valve(Vector3(23.5, 0.0, 3.5), "valve_mill", "磨坊水车泄压阀", 0.0)
	_spawn_hatch(Vector3(25.7, 0.0, 6.2), "village", "mill_sluice", "沿墙梯爬出磨坊水车暗闸（地表）", "res://assets/models/wall_ladder.glb", -90.0)
	_add_torch(Vector3(22.0, 2.4, 2.8), Color(1.0, 0.72, 0.34))

	# --- D. Under-River North-South Vaulted Passage (X = -20, Z = +4..-14) ---
	for z in [0.0, -6.0, -12.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_tunnel_straight.glb", Vector3(-20.0, 0.0, z), 0.0, Vector3.ONE)
	_add_stone_wall(Vector3(-24.2, 1.8, -6.0), Vector3(1.2, 3.6, 26.0))
	_add_stone_wall(Vector3(-15.8, 1.8, -4.5), Vector3(1.2, 3.6, 14.0))
	_add_torch(Vector3(-22.8, 2.4, -3.0), Color(0.35, 0.92, 1.0))
	_add_torch(Vector3(-22.8, 2.4, -10.5), Color(1.0, 0.70, 0.32))

	# --- E. North-West Graveyard Dry Well Shaft (Vertical iron wall ladder going UP!) ---
	_add_stone_wall(Vector3(-20.0, 1.8, -24.5), Vector3(10.0, 3.6, 1.2))
	_spawn_hatch(Vector3(-23.4, 0.0, -15.5), "village", "graveyard_well", "沿井壁铁梯爬出北岸墓园枯井（地表）", "res://assets/models/wall_ladder.glb", 90.0)

	# --- F. North Crypt & Sealed Ossuary Corridor (Z = -20, X = -18..+18) ---
	for x in [-12.0, -6.0, 0.0, 6.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_tunnel_ew.glb", Vector3(x, 0.0, -20.0), 0.0, Vector3.ONE)
	_add_cutaway_south_wall(Vector3(-1.5, 0.0, -16.0), Vector3(28.0, 0.55, 1.0))
	_add_stone_wall(Vector3(-3.0, 1.8, -24.0), Vector3(26.0, 3.6, 1.0))

	# Sealed White-Rust Ossuary Wall Clue + Valve #3 (Under Sanctum!)
	_spawn_clue(Vector3(-8.0, 0.05, -22.2), "ossuary_wall", "砌死的旧砖墙", [
		"砖缝里长出不少灰白色的硬壳，墙角丢着几把沾满干石灰的旧铁铲。",
		"从塌开的一道砖缝往里细数，里面叠着整整六具穿北境护矿队钢蓝战袍的骸骨——奇怪，账册上说三年前调下来的是七个人，第七个人去哪了？"
	], Color(0.45, 0.96, 1.0))
	_spawn_valve(Vector3(-1.0, 0.0, -22.2), "valve_sanctum", "古坛主地气阀", 0.0)
	_add_torch(Vector3(-8.0, 2.4, -22.8), Color(0.32, 0.92, 1.0))

	# Classic One-Way Iron Portcullis Shortcut Gate at X = +8.5, Z = -20.0!
	var gate := WorldInteractable.new()
	gate.position = Vector3(8.5, 0.0, -20.0)
	gate.add_to_group("interactables")
	add_child(gate)
	gate.setup_shortcut_gate("sewer_cellar_gate", "修道院酒窖铁栅门", 8.8, 90.0)

	# --- G. North-East Murder Wine Cellar (X: +10..+21, Z: -29..-16) ---
	_add_stone_wall(Vector3(21.5, 1.8, -22.5), Vector3(1.2, 3.6, 15.0))
	_add_stone_wall(Vector3(15.5, 1.8, -29.5), Vector3(13.0, 3.6, 1.2))
	_add_cutaway_south_wall(Vector3(15.5, 0.0, -15.5), Vector3(13.0, 0.55, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(17.5, 0.0, -27.2), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(12.5, 0.0, -27.2), 180.0, Vector3.ONE)
	_add_torch(Vector3(15.5, 2.5, -28.0), Color(1.0, 0.65, 0.28))

	_spawn_clue(Vector3(16.2, 0.05, -24.2), "murder_barrel", "翻倒的红酒桶", [
		"酒桶边上留着暗红酒渍，酒桶缝里卡着一枚旧守备队黄铜袖扣。",
		"酒窖正门确实从外面反锁着，东边酒架后头有道沾着河岸白灰鞋印的运酒暗门，直通石桥北坡。"
	], Color(0.98, 0.45, 0.42), _on_murder_barrel)
	_spawn_hatch(Vector3(20.6, 0.0, -22.0), "village", "priory_cellar", "沿石壁爬梯回到修道院院落（地表）", "res://assets/models/wall_ladder.glb", -90.0)

	# =========================================================================
	# 2. UNDERGROUND GUARDIANS & SPORE PARTICLES
	# =========================================================================
	var wolf := CorruptedEnemy.new()
	wolf.setup(CorruptedEnemy.EnemyType.STALKER, Vector3(-20.0, 0.3, -5.5))
	add_child(wolf)

	var knight := CorruptedEnemy.new()
	knight.setup(CorruptedEnemy.EnemyType.SENTINEL, Vector3(-4.0, 0.3, -20.0))
	add_child(knight)

	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 1.8, -6.0), Vector3(24.0, 2.0, 22.0), Color(0.38, 0.94, 1.0), 75)

	# =========================================================================
	# 3. SPAWN PLAYER AT EXACT ENTRY HATCH
	# =========================================================================
	var spawn_pos := Vector3(-19.5, 0.35, 13.8)
	match spawn_id:
		"tavern_cellar":
			spawn_pos = Vector3(-19.5, 0.35, 13.8)
		"mill_sluice":
			spawn_pos = Vector3(20.8, 0.35, 6.0)
		"graveyard_well":
			spawn_pos = Vector3(-19.5, 0.35, -14.8)
		"priory_cellar":
			spawn_pos = Vector3(15.5, 0.35, -20.5)
		"plaza_valve":
			spawn_pos = Vector3(0.0, 0.35, 6.0)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_sanctum")


func _create_sewer_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.28, 0.34)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_strength = 0.85
	env.glow_bloom = 0.20
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.08, 0.16, 0.20)
	env.fog_density = 0.022
	we.environment = env
	add_child(we)

	var dir := DirectionalLight3D.new()
	dir.rotation_degrees = Vector3(-62.0, -25.0, 0.0)
	dir.light_color = Color(0.55, 0.78, 0.88)
	dir.light_energy = 0.55
	dir.shadow_enabled = true
	add_child(dir)


func _add_stone_wall(pos: Vector3, sz: Vector3) -> void:
	HD2DSceneHelper.add_ground_slab(self, "SewerWall", sz, pos, "res://assets/textures/stone_brick.png", 0.35, true)


func _add_cutaway_south_wall(pos: Vector3, sz: Vector3) -> void:
	# Low visual stone curb so angled HD-2D camera sees cleanly inside every chamber, plus full invisible collider!
	HD2DSceneHelper.add_ground_slab(self, "SewerCutawayCurb", sz, Vector3(pos.x, sz.y * 0.5, pos.z), "res://assets/textures/stone_brick.png", 0.38, false)
	var body := StaticBody3D.new()
	body.position = Vector3(pos.x, 1.8, pos.z)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(sz.x, 3.6, sz.z)
	col.shape = box
	body.add_child(col)
	add_child(body)


func _add_canal_water(pos: Vector3, sz: Vector2) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = sz
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/hd2d_water.gdshader")
	p.material = sm
	m.mesh = p
	m.position = pos
	add_child(m)


func _add_torch(pos: Vector3, col: Color) -> void:
	var l := HD2DSceneHelper.add_warm_lantern_light(self, pos, col, 3.6, 12.0)
	_torch_lights.append(l)


func _spawn_hatch(pos: Vector3, zone_dest: String, spawn_id: String, label_text: String, glb: String, rot_y: float) -> void:
	var h := WorldInteractable.new()
	h.position = pos
	h.add_to_group("interactables")
	add_child(h)
	h.setup_hatch(zone_dest, spawn_id, label_text, glb, rot_y)


func _spawn_valve(pos: Vector3, vid: String, label_text: String, rot_y: float) -> void:
	var v := WorldInteractable.new()
	v.position = pos
	v.add_to_group("interactables")
	add_child(v)
	v.setup_valve(vid, label_text, rot_y)


func _spawn_clue(pos: Vector3, cid: String, title_text: String, lines: Array[String], col: Color, cb: Callable = Callable()) -> void:
	var c := WorldInteractable.new()
	c.position = pos
	c.add_to_group("interactables")
	add_child(c)
	c.setup_clue(cid, title_text, lines, col, cb)


func _on_tavern_eavesdrop() -> void:
	GameManager.start_quest("martha_cup", "酒馆里的残酒银杯", "main", "酒馆暗窖偷听",
		"玛莎在柜台暗格里藏着案发夜马提亚喝过的银边酒杯。可以白昼找她花钱买、交易或挑拨，也可以趁深夜酒馆打烊后从地下暗窖摸走。",
		"证明苦艾安神草并非致死原因的关键物证")
	if GameManager.world_flags.get("martha_cup_obtained", false):
		GameManager.start_dialogue("酒馆地板透气铁栅", ["楼上只剩木椅挪动的闷响，那只银边酒杯已经拿到手了。"])
	elif GameManager.is_night:
		var cb_steal := func():
			GameManager.world_flags["martha_cup_obtained"] = true
			GameManager.world_flags["martha_cup_stolen"] = true
			GameManager.record_clue("silver_cup", "残存苦艾草的银边酒杯")
			GameManager.update_quest("martha_cup", "深夜趁打烊从酒馆地下暗窖摸走了银边酒杯，杯底只剩少量苦艾安神草渣。", "completed")
			GameManager.start_dialogue("潜行得手", ["你轻轻推开松动木板，摸出那只裹在布里的银边酒杯，又原样合上。杯底有很淡的苦艾草气味，这剂量顶多让人昏睡，根本毒不死壮年人。"])
		var cb_wait := func():
			GameManager.start_dialogue("酒馆地板透气铁栅", ["楼上传来几声轻咳，像是玛莎正在吹灭桌上的油灯。"])
		GameManager.start_dialogue_with_choices("酒馆地板透气铁栅（深夜）", [
			"楼上已经打烊熄灯，玛莎正在后屋算账，柜台底下那块松动的木板刚好伸手够得到。"
		], [
			{"label": "趁夜撬开暗板，悄悄摸走残酒银杯", "callback": cb_steal},
			{"label": "先不动手，继续听动静", "callback": cb_wait}
		])
	else:
		GameManager.start_dialogue("酒馆地板透气铁栅（白昼）", [
			"贴近头顶铁栅，楼上格雷格压低声音和玛莎争执的动静漏了下来。",
			"格雷格：那点苦艾安神草顶多让人睡到天亮，谁知道他半夜会死在修道院酒窖里！",
			"玛莎：少跟我喊，那只银边酒杯我还锁在柜台暗格里。白天酒客多不好下手，想偷走得等深夜打烊再来。"
		])


func _on_murder_barrel() -> void:
	GameManager.advance_world_stage(2)
	GameManager.start_dialogue("调查记录 · 翻倒的红酒桶", [
		"酒桶边上留着暗红酒渍，酒桶缝里卡着一枚旧守备队黄铜袖扣。",
		"酒窖正门确实从外面反锁着，东边酒架后头有道沾着白灰鞋印的运酒暗门，直通石桥北坡。"
	])


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var l := _torch_lights[i]
		if is_instance_valid(l):
			l.light_energy = 3.4 + sin(_time * 5.0 + float(i) * 1.9) * 0.35
