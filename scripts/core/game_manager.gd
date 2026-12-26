extends Node

signal stats_changed(hp: int, max_hp: int, starlight: float, max_starlight: float, braziers: int, total_braziers: int)
signal party_changed()
signal quests_changed()
signal objective_changed(text: String)
signal dialogue_started(speaker: String, lines: Array)
signal dialogue_choices_started(speaker: String, lines: Array, choices: Array)
signal dialogue_ended()
signal boss_status_changed(active: bool, boss_name: String, hp: float, max_hp: float, phase: int)
signal zone_transition_requested(target_zone: String, spawn_id: String)
signal time_toggle_requested(target_spawn_id: String)
signal time_of_day_changed(is_night: bool)
signal world_stage_changed(stage: int)
signal return_to_title_requested()
signal settings_changed()
signal toast_requested(text: String)
signal damage_number_requested(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool)
signal game_state_changed(state: String)

var player_hp: int = 120
var player_max_hp: int = 120
var starlight: float = 50.0
var max_starlight: float = 100.0
var silver_coins: int = 45
var current_zone: String = "village"
var pending_spawn_id: String = ""

# --- TIME OF DAY (Manual tavern rest only, NEVER auto-changes!) ---
var is_night: bool = false

# --- 4-STAGE WORLD EVOLUTION & PERSISTENT FLAGS ---
var world_stage: int = 1  # 1=暗流初起, 2=风声走漏, 3=封口反扑, 4=冬至摊牌
var world_flags: Dictionary = {}
var unlocked_waypoints: Dictionary = {"village": true}

# --- SETTINGS ---
var show_key_hints: bool = true
var camera_height_preset: int = 1  # 0=标准, 1=高俯角(默认), 2=宽视野

var braziers_lit: Dictionary = {}
var total_braziers: int = 4
var valves_closed: Dictionary = {}
var shortcuts_unlocked: Dictionary = {}
var clues_found: Dictionary = {}

# --- QUEST LOG ([0] Quest Panel: "main"=重要任务影响结局, "side"=普通任务道具/支线) ---
var quests: Dictionary = {}
var quest_order: Array[String] = []

var boss_defeated: bool = false
var dialogue_active: bool = false
var menu_open: bool = false
var game_started: bool = false
var game_over: bool = false
var current_objective: String = "在桤木谷打听司铎命案的底细，查清地下暗渠和北林的异常。"

# --- 4-POV PROTAGONIST SELECTION & PARTY ROSTER ---
var selected_protagonist_id: String = "lyra"
var active_member_idx: int = 0
var party_members: Array[Dictionary] = []

var item_catalog: Dictionary = {
	"old_dagger": {"name": "旧短剑", "slot": "weapon", "atk": 6, "def": 0, "hp": 0, "sp": 0, "desc": "刀刃卷了口，勉强防身。"},
	"iron_knife": {"name": "铁制猎刀", "slot": "weapon", "atk": 12, "def": 0, "hp": 0, "sp": 0, "desc": "北林猎户常用的厚背直刀。"},
	"silver_stiletto": {"name": "银柄细刺", "slot": "weapon", "atk": 18, "def": 0, "hp": 0, "sp": 0, "desc": "轻巧锋利，擅长刺穿甲缝。"},
	"archive_cane": {"name": "档案室铜杖", "slot": "weapon", "atk": 8, "def": 2, "hp": 0, "sp": 10, "desc": "包铁木杖，敲人很疼。"},
	"guard_halberd": {"name": "旧制铁戟", "slot": "weapon", "atk": 16, "def": 3, "hp": 0, "sp": 0, "desc": "北境守备队制式长戟。"},
	"wrench_hammer": {"name": "铸铁管钳", "slot": "weapon", "atk": 11, "def": 2, "hp": 10, "sp": 0, "desc": "拧水闸阀门的沉手铁钳。"},
	"brass_lamp": {"name": "旧铜油灯", "slot": "charm", "atk": 0, "def": 1, "hp": 0, "sp": 20, "desc": "装有夜光硝油，灵力上限+20。"},
	"leather_bracer": {"name": "厚皮护腕", "slot": "charm", "atk": 0, "def": 4, "hp": 25, "sp": 0, "desc": "缝着铁片的旧护腕，生命上限+25。"},
	"bridge_badge": {"name": "石桥铁徽", "slot": "charm", "atk": 2, "def": 5, "hp": 10, "sp": 0, "desc": "旧守备队徽记，攻防微增。"},
	"audit_seal": {"name": "审计署公文匣", "slot": "charm", "atk": 0, "def": 2, "hp": 0, "sp": 25, "desc": "盖有主教城审计印鉴的铜匣。"},
	"herb_salve": {"name": "止血草药膏", "slot": "potion", "heal_hp": 45, "heal_sp": 0, "desc": "恢复 45 点生命。"},
	"wormwood_flask": {"name": "苦艾提神酒", "slot": "potion", "heal_hp": 0, "heal_sp": 40, "desc": "恢复 40 点灵力。"},
	"lime_tonic": {"name": "阿格尼丝清毒散", "slot": "potion", "heal_hp": 35, "heal_sp": 30, "desc": "恢复 35 生命与 30 灵力。"},
}
var inventory: Dictionary = {}


func _ready() -> void:
	_init_party_and_bag("lyra")


func _init_party_and_bag(protagonist_id: String = "lyra") -> void:
	selected_protagonist_id = protagonist_id
	party_members = [
		{
			"id": "lyra",
			"name": "莱拉",
			"role": "商队修灯学徒",
			"portrait": "res://assets/sprites/lyra_portrait.png",
			"in_party": protagonist_id == "lyra",
			"base_hp": 120,
			"hp": 120,
			"base_sp": 80,
			"sp": 55.0,
			"base_atk": 12,
			"base_def": 5,
			"weapon": "old_dagger",
			"charm": "brass_lamp",
			"skill": "拆验 / 潜听（查暗格、听密谈）",
			"start_blurb": "从灰水渡口北上讨债的学徒。只想在官兵封镇前要回 60 枚银币、毁掉带铺子印记的走私硝油桶。",
			"bio": "从灰水渡口北上讨债的学徒，腰间挂着科林铺子里的旧铜灯。"
		},
		{
			"id": "ada",
			"name": "艾达",
			"role": "教区审计文书",
			"portrait": "res://assets/sprites/sera_portrait.png",
			"in_party": protagonist_id == "ada",
			"base_hp": 95,
			"hp": 95,
			"base_sp": 110,
			"sp": 90.0,
			"base_atk": 9,
			"base_def": 4,
			"weapon": "archive_cane",
			"charm": "audit_seal",
			"skill": "核档 / 对质（比对账簿、亮公文压人）",
			"start_blurb": "恩师马提亚失联一周，城里传回抗税暴乱急报。她带着搜查令赶赴桤木谷，起初以为全镇都在合谋害人。",
			"bio": "奉圣多马主教城公文前来查账的文书，随身带着税册抄本。"
		},
		{
			"id": "orin",
			"name": "老奥林",
			"role": "水利机械匠",
			"portrait": "res://assets/sprites/orin_portrait.png",
			"in_party": protagonist_id == "orin",
			"base_hp": 105,
			"hp": 105,
			"base_sp": 90,
			"sp": 65.0,
			"base_atk": 10,
			"base_def": 6,
			"weapon": "wrench_hammer",
			"charm": "",
			"skill": "水闸 / 做局（关暗渠阀门、买通底层人）",
			"start_blurb": "刚从上游白石矿场逃回来的修泵匠。他想趁官兵到来前把十一年前自己改过的地下气阀全焊死。",
			"bio": "熟悉全镇水车与地下暗渠结构的老匠人，也在上游矿场修过抽水机。"
		},
		{
			"id": "vael",
			"name": "维尔",
			"role": "石桥守卫",
			"portrait": "res://assets/sprites/vael_portrait.png",
			"in_party": protagonist_id == "vael",
			"base_hp": 145,
			"hp": 145,
			"base_sp": 60,
			"sp": 45.0,
			"base_atk": 15,
			"base_def": 9,
			"weapon": "guard_halberd",
			"charm": "bridge_badge",
			"skill": "威吓 / 盘查（强行搜身、套问老兵与船工）",
			"start_blurb": "案发夜被副执事威逼帮着搬了尸体，又在夜雾里撞见三年前死去的老班长。他只想弄清底细保命脱身。",
			"bio": "驻守石桥南端的老兵，三年前曾被迫参与北林封坑。"
		}
	]

	active_member_idx = 0
	for i in range(party_members.size()):
		if party_members[i]["id"] == protagonist_id:
			active_member_idx = i
			break

	match protagonist_id:
		"ada":
			silver_coins = 65
		"orin":
			silver_coins = 80
		"vael":
			silver_coins = 35
		_:
			silver_coins = 45

	inventory = {
		"iron_knife": 1,
		"silver_stiletto": 1,
		"leather_bracer": 1,
		"herb_salve": 3,
		"wormwood_flask": 2,
		"lime_tonic": 2,
	}
	_sync_leader_stats()


func start_new_game(protagonist_id: String) -> String:
	braziers_lit.clear()
	valves_closed.clear()
	shortcuts_unlocked.clear()
	clues_found.clear()
	world_flags.clear()
	quests.clear()
	quest_order.clear()
	unlocked_waypoints = {"village": true}
	world_stage = 1
	is_night = (protagonist_id == "vael")  # Vael starts on night watch; others start in daylight!
	boss_defeated = false
	dialogue_active = false
	menu_open = false
	game_over = false
	game_started = true

	_init_party_and_bag(protagonist_id)

	var spawn_id := "default"
	match protagonist_id:
		"lyra":
			spawn_id = "west_dock"
			start_quest("pov_lyra", "六十枚银币与空油桶", "main", "师父科林的交代",
				"趁主教城的人把镇子翻个底朝天之前，讨回修道院欠的 60 枚银币，并毁掉带科林铺子火漆印的空硝油桶。",
				"影响莱拉线核心走向与铺子安危", true)
		"ada":
			spawn_id = "default"
			start_quest("pov_ada", "失联的恩师马提亚", "main", "圣多马审计署",
				"恩师马提亚来桤木谷查账后整整一周音讯全无，城里却传回抗税暴乱的急报。先去镇上摸清他最后落脚的酒馆与修道院酒窖。",
				"影响艾达线核心真相与终局公审", true)
		"vael":
			spawn_id = "bridge_south"
			start_quest("pov_vael", "夜雾里的旧铁戟", "main", "石桥夜班",
				"案发夜被副执事马尔科拉去抬了尸体进修道院酒窖，当时看见后墙砖缝裂开露出旧护矿队铁手套。得弄清马尔科到底打算怎么处置自己。",
				"影响维尔生死与是否洗脱帮凶罪名", true)
		"orin":
			spawn_id = "mill_sluice"
			start_quest("pov_orin", "堵死旧气阀与白矿泥", "main", "上游白石矿场见闻",
				"刚从白石矿场水泵里抠出灰白矿泥并被收走腰牌。赶紧检查桤木谷地下暗渠的三处地气阀，顺便比对暗渠淤泥是不是同一批东西。",
				"影响老奥林线核心真相与古坛决战", true)

	emit_stats()
	party_changed.emit()
	quests_changed.emit()
	time_of_day_changed.emit(is_night)
	game_state_changed.emit("playing")
	return spawn_id


func get_active_member() -> Dictionary:
	return party_members[clampi(active_member_idx, 0, party_members.size() - 1)]


func is_member_in_party(member_id: String) -> bool:
	for m in party_members:
		if m["id"] == member_id:
			return bool(m["in_party"])
	return false


func get_member_stats(idx: int) -> Dictionary:
	var m: Dictionary = party_members[clampi(idx, 0, party_members.size() - 1)]
	var max_h: int = m["base_hp"]
	var max_s: int = m["base_sp"]
	var atk: int = m["base_atk"]
	var df: int = m["base_def"]
	for slot_key in ["weapon", "charm"]:
		var iid: String = m[slot_key]
		if iid != "" and item_catalog.has(iid):
			var it: Dictionary = item_catalog[iid]
			max_h += int(it["hp"])
			max_s += int(it["sp"])
			atk += int(it["atk"])
			df += int(it["def"])
	return {"max_hp": max_h, "max_sp": max_s, "atk": atk, "def": df}


func get_active_atk() -> int:
	return int(get_member_stats(active_member_idx)["atk"])


func get_active_def() -> int:
	return int(get_member_stats(active_member_idx)["def"])


func _sync_leader_stats() -> void:
	if party_members.is_empty():
		return
	var m: Dictionary = party_members[active_member_idx]
	var st := get_member_stats(active_member_idx)
	player_max_hp = st["max_hp"]
	max_starlight = float(st["max_sp"])
	m["hp"] = clampi(m["hp"], 0, player_max_hp)
	m["sp"] = clampf(m["sp"], 0.0, max_starlight)
	player_hp = m["hp"]
	starlight = m["sp"]


func add_item(item_id: String, count: int = 1) -> void:
	if not item_catalog.has(item_id) or count <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	party_changed.emit()
	toast_requested.emit("获得道具：%s ×%d" % [item_catalog[item_id]["name"], count])


func spend_silver(amount: int) -> bool:
	if silver_coins < amount:
		return false
	silver_coins -= amount
	party_changed.emit()
	return true


func add_silver(amount: int) -> void:
	silver_coins += amount
	party_changed.emit()


func equip_item(member_idx: int, item_id: String) -> bool:
	if member_idx < 0 or member_idx >= party_members.size():
		return false
	if not item_catalog.has(item_id) or int(inventory.get(item_id, 0)) <= 0:
		return false
	var m: Dictionary = party_members[member_idx]
	if not m["in_party"]:
		toast_requested.emit("%s 尚未入队，无法更换装备。" % m["name"])
		return false
	var it: Dictionary = item_catalog[item_id]
	var slot: String = it["slot"]
	if slot != "weapon" and slot != "charm":
		return false
	var prev: String = m[slot]
	if prev != "":
		inventory[prev] = int(inventory.get(prev, 0)) + 1
	m[slot] = item_id
	inventory[item_id] = int(inventory.get(item_id, 0)) - 1
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	_sync_leader_stats()
	emit_stats()
	party_changed.emit()
	toast_requested.emit("%s 装备了 %s。" % [m["name"], it["name"]])
	return true


func use_potion(member_idx: int, item_id: String) -> bool:
	if member_idx < 0 or member_idx >= party_members.size():
		return false
	if not item_catalog.has(item_id) or int(inventory.get(item_id, 0)) <= 0:
		return false
	var m: Dictionary = party_members[member_idx]
	if not m["in_party"]:
		toast_requested.emit("%s 尚未入队。" % m["name"])
		return false
	var it: Dictionary = item_catalog[item_id]
	if it["slot"] != "potion":
		return false
	var st := get_member_stats(member_idx)
	m["hp"] = mini(st["max_hp"], int(m["hp"]) + int(it["heal_hp"]))
	m["sp"] = minf(float(st["max_sp"]), float(m["sp"]) + float(it["heal_sp"]))
	inventory[item_id] = int(inventory.get(item_id, 0)) - 1
	if inventory[item_id] <= 0:
		inventory.erase(item_id)
	_sync_leader_stats()
	emit_stats()
	party_changed.emit()
	toast_requested.emit("%s 使用了 %s。" % [m["name"], it["name"]])
	return true


func recruit_member(member_id: String) -> bool:
	for m in party_members:
		if m["id"] == member_id and not m["in_party"]:
			m["in_party"] = true
			party_changed.emit()
			toast_requested.emit("%s 加入了队伍！按 [Tab] 可查看与配装。" % m["name"])
			return true
	return false


# =============================================================================
# QUEST LOG API ([0] Panel: "main" = 重要任务影响结局, "side" = 普通任务道具/支线)
# =============================================================================
func start_quest(qid: String, title: String, category: String, giver: String, summary: String, reward_hint: String = "", silent: bool = false) -> bool:
	if quests.has(qid):
		return false
	quests[qid] = {
		"id": qid,
		"title": title,
		"category": category,  # "main" or "side"
		"status": "active",    # "active", "completed", "failed"
		"giver": giver,
		"summary": summary,
		"reward_hint": reward_hint,
		"entries": [summary],
	}
	quest_order.append(qid)
	quests_changed.emit()
	if not silent:
		var tag := "新重要任务" if category == "main" else "新普通任务"
		toast_requested.emit("%s：%s（按 [0] 查看）" % [tag, title])
	return true


func update_quest(qid: String, entry_text: String, new_status: String = "") -> void:
	if not quests.has(qid):
		return
	var q: Dictionary = quests[qid]
	var entries: Array = q["entries"]
	if entry_text != "" and not entries.has(entry_text):
		entries.append(entry_text)
	if new_status != "":
		q["status"] = new_status
	quests_changed.emit()
	if new_status == "completed":
		toast_requested.emit("任务完成：%s" % q["title"])
	elif new_status == "failed":
		toast_requested.emit("任务生变：%s（按 [0] 查看）" % q["title"])
	else:
		toast_requested.emit("任务更新：%s" % q["title"])


func has_quest(qid: String) -> bool:
	return quests.has(qid)


func advance_world_stage(target_stage: int) -> void:
	if target_stage > world_stage:
		world_stage = clampi(target_stage, 1, 4)
		world_stage_changed.emit(world_stage)


func unlock_waypoint(zone_id: String, label_name: String = "") -> void:
	if not unlocked_waypoints.has(zone_id):
		unlocked_waypoints[zone_id] = true
		if label_name != "":
			toast_requested.emit("已登记传送点：%s（按 [M] 可快速往返）" % label_name)


func request_toggle_time_of_day(spawn_id: String = "tavern_front") -> void:
	time_toggle_requested.emit(spawn_id)


func get_time_label() -> String:
	return "深夜" if is_night else "白昼"


func reset_run() -> void:
	start_new_game(selected_protagonist_id)


func emit_stats() -> void:
	stats_changed.emit(player_hp, player_max_hp, starlight, max_starlight, braziers_lit.size(), total_braziers)


func damage_player(amount: int, world_pos: Vector3) -> void:
	if game_over or boss_defeated:
		return
	var reduced := maxi(1, amount - int(get_active_def() * 0.4))
	player_hp = maxi(0, player_hp - reduced)
	party_members[active_member_idx]["hp"] = player_hp
	damage_number_requested.emit(world_pos + Vector3(0, 1.4, 0), reduced, false, false)
	emit_stats()
	party_changed.emit()
	if player_hp <= 0:
		game_over = true
		game_state_changed.emit("game_over")


func heal_player(amount: int, world_pos: Vector3) -> void:
	player_hp = mini(player_max_hp, player_hp + amount)
	party_members[active_member_idx]["hp"] = player_hp
	damage_number_requested.emit(world_pos + Vector3(0, 1.5, 0), amount, false, true)
	emit_stats()
	party_changed.emit()


func add_starlight(amount: float) -> void:
	starlight = clampf(starlight + amount, 0.0, max_starlight)
	party_members[active_member_idx]["sp"] = starlight
	emit_stats()


func consume_starlight(amount: float) -> bool:
	if starlight < amount:
		return false
	starlight -= amount
	party_members[active_member_idx]["sp"] = starlight
	emit_stats()
	return true


func light_brazier(brazier_id: String, world_pos: Vector3) -> bool:
	if braziers_lit.has(brazier_id):
		return false
	braziers_lit[brazier_id] = true
	heal_player(30, world_pos)
	add_starlight(35.0)
	toast_requested.emit("古灯台已点亮（%d/%d），生命与灵力已恢复。" % [braziers_lit.size(), total_braziers])
	emit_stats()
	return true


func close_gas_valve(valve_id: String) -> bool:
	if valves_closed.has(valve_id):
		return false
	valves_closed[valve_id] = true
	toast_requested.emit("关掉了地下地气阀（%d/3），古坛里的热气弱了不少。" % valves_closed.size())
	if has_quest("pov_orin"):
		update_quest("pov_orin", "已关掉地下地气阀（%d/3）。" % valves_closed.size(), "completed" if valves_closed.size() >= 3 else "")
	return true


func record_clue(clue_id: String, title: String) -> void:
	if not clues_found.has(clue_id):
		clues_found[clue_id] = title
		toast_requested.emit("记下线索：%s（共 %d 条）" % [title, clues_found.size()])


func set_objective(text: String) -> void:
	current_objective = text
	objective_changed.emit(text)


func start_dialogue(speaker: String, lines: Array) -> void:
	dialogue_active = true
	dialogue_started.emit(speaker, lines)


func start_dialogue_with_choices(speaker: String, lines: Array, choices: Array) -> void:
	dialogue_active = true
	dialogue_choices_started.emit(speaker, lines, choices)


func end_dialogue() -> void:
	dialogue_active = false
	dialogue_ended.emit()


func notify_boss_defeated() -> void:
	boss_defeated = true
	set_objective("青铜鹿像倒下了，冬至大审的日子越来越近。")
	boss_status_changed.emit(false, "", 0.0, 1.0, 2)
	game_state_changed.emit("victory")


func travel_to(zone_name: String, spawn_id: String = "") -> void:
	current_zone = zone_name
	pending_spawn_id = spawn_id
	zone_transition_requested.emit(zone_name, spawn_id)
