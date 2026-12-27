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
signal load_save_requested()
signal settings_changed()
signal toast_requested(text: String)
signal damage_number_requested(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool)
signal game_state_changed(state: String)
signal ending_triggered(ending_data: Dictionary)

const SAVE_PATH := "user://aldervale_save.json"
const SETTINGS_PATH := "user://aldervale_settings.json"

var player_hp: int = 120
var player_max_hp: int = 120
var starlight: float = 50.0
var max_starlight: float = 100.0
var silver_coins: int = 45
var current_zone: String = "village"
var pending_spawn_id: String = ""
var last_saved_player_pos: Vector3 = Vector3.ZERO
var has_pending_load_pos: bool = false

# --- TIME OF DAY (Manual tavern rest only, NEVER auto-changes!) ---
var is_night: bool = false

# --- 4-STAGE WORLD EVOLUTION & PERSISTENT FLAGS ---
var world_stage: int = 1  # 1=暗流初起, 2=风声走漏, 3=封口反扑, 4=冬至摊牌
var world_flags: Dictionary = {}
var unlocked_waypoints: Dictionary = {"village": true, "sewer": true}

# --- SETTINGS ---
var show_key_hints: bool = true
var camera_height_preset: int = 1  # 0=标准, 1=高俯角(默认), 2=宽视野

var braziers_lit: Dictionary = {}
var total_braziers: int = 4
var valves_closed: Dictionary = {}
var shortcuts_unlocked: Dictionary = {}
var clues_found: Dictionary = {}

# --- DATA-DRIVEN TABLES LOADED FROM res://data/*.json ---
var characters_db: Dictionary = {}
var regions_db: Dictionary = {}
var regions_order: Array[String] = []
var quests_db: Dictionary = {}
var endings_db: Dictionary = {}

# --- QUEST LOG ([0] Quest Panel: "main"=重要任务影响结局, "side"=普通任务道具/支线) ---
var quests: Dictionary = {}
var quest_order: Array[String] = []

var boss_defeated: bool = false
var dialogue_active: bool = false
var menu_open: bool = false
var game_started: bool = false
var game_over: bool = false
var active_ending_id: String = ""
var current_objective: String = "在灰水流域查明司铎命案的底细与上游矿场排污真相。"

# --- 4-POV PROTAGONIST SELECTION & PARTY ROSTER ---
var selected_protagonist_id: String = "lyra"
var active_member_idx: int = 0
var party_members: Array[Dictionary] = []

var item_catalog: Dictionary = {
	"old_dagger": {"name": "旧短剑", "slot": "weapon", "atk": 6, "def": 0, "hp": 0, "sp": 0, "desc": "刀刃卷了口，勉强防身。"},
	"iron_knife": {"name": "铁制猎刀", "slot": "weapon", "atk": 12, "def": 0, "hp": 0, "sp": 0, "desc": "北林猎户常用的厚背直刀。"},
	"silver_stiletto": {"name": "银柄细刺", "slot": "weapon", "atk": 18, "def": 0, "hp": 0, "sp": 0, "desc": "轻巧锋利，擅长刺穿甲缝。"},
	"north_steel_blade": {"name": "北境精钢直剑", "slot": "weapon", "atk": 22, "def": 2, "hp": 10, "sp": 0, "desc": "护矿小队旧制精钢长剑，沉稳锋利。"},
	"archive_cane": {"name": "档案室铜杖", "slot": "weapon", "atk": 8, "def": 2, "hp": 0, "sp": 10, "desc": "包铁木杖，敲人很疼。"},
	"guard_halberd": {"name": "旧制铁戟", "slot": "weapon", "atk": 16, "def": 3, "hp": 0, "sp": 0, "desc": "北境守备队制式长戟。"},
	"wrench_hammer": {"name": "铸铁管钳", "slot": "weapon", "atk": 11, "def": 2, "hp": 10, "sp": 0, "desc": "拧水闸阀门的沉手铁钳。"},
	"brass_lamp": {"name": "旧铜油灯", "slot": "charm", "atk": 0, "def": 1, "hp": 0, "sp": 20, "desc": "装有夜光硝油，灵力上限+20。"},
	"leather_bracer": {"name": "厚皮护腕", "slot": "charm", "atk": 0, "def": 4, "hp": 25, "sp": 0, "desc": "缝着铁片的旧护腕，生命上限+25。"},
	"bridge_badge": {"name": "石桥铁徽", "slot": "charm", "atk": 2, "def": 5, "hp": 10, "sp": 0, "desc": "旧守备队徽记，攻防微增。"},
	"audit_seal": {"name": "审计署公文匣", "slot": "charm", "atk": 0, "def": 2, "hp": 0, "sp": 25, "desc": "盖有主教城审计印鉴的铜匣。"},
	"quarry_charm": {"name": "矿工铜护符", "slot": "charm", "atk": 2, "def": 4, "hp": 30, "sp": 10, "desc": "老矿工相赠的厚铜护符，防尘护身。"},
	"herb_salve": {"name": "止血草药膏", "slot": "potion", "heal_hp": 45, "heal_sp": 0, "desc": "恢复 45 点生命。"},
	"wormwood_flask": {"name": "苦艾提神酒", "slot": "potion", "heal_hp": 0, "heal_sp": 40, "desc": "恢复 40 点灵力。"},
	"lime_tonic": {"name": "阿格尼丝清毒散", "slot": "potion", "heal_hp": 35, "heal_sp": 30, "desc": "恢复 35 生命与 30 灵力。"},
	"oil_bomb": {"name": "炼金火油弹", "slot": "potion", "heal_hp": 20, "heal_sp": 55, "desc": "科林铺子秘制硝油，激荡灵力恢复 55 灵力与 20 生命。"},
}
var inventory: Dictionary = {}


func _ready() -> void:
	_load_json_databases()
	load_settings()
	_init_party_and_bag("lyra")


func _read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Missing data JSON: " + path)
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed
	return {}


func _load_json_databases() -> void:
	var cdata := _read_json_file("res://data/characters.json")
	characters_db.clear()
	for p in cdata.get("protagonists", []):
		if p is Dictionary and p.has("id"):
			characters_db[str(p["id"])] = p

	var rdata := _read_json_file("res://data/regions.json")
	regions_db.clear()
	regions_order.clear()
	for r in rdata.get("regions", []):
		if r is Dictionary and r.has("id"):
			var rid := str(r["id"])
			regions_db[rid] = r
			regions_order.append(rid)

	var qdata := _read_json_file("res://data/quests.json")
	quests_db = qdata.get("quests", {})

	var edata := _read_json_file("res://data/endings.json")
	endings_db = edata.get("endings", {})


func get_character_data(pid: String) -> Dictionary:
	if characters_db.has(pid):
		return characters_db[pid]
	if characters_db.has("lyra"):
		return characters_db["lyra"]
	return {}


func get_region_name(zone_id: String) -> String:
	if regions_db.has(zone_id):
		return str(regions_db[zone_id].get("name", zone_id))
	match zone_id:
		"village": return "桤木谷"
		"sewer": return "地下暗渠"
		"sanctum": return "北林古坛"
		"port": return "灰水渡口"
		"quarry": return "白石矿场"
		"city": return "圣多马主教城"
	return "桤木谷"


func get_start_zone_and_spawn(protagonist_id: String) -> Dictionary:
	var cd := get_character_data(protagonist_id)
	if not cd.is_empty():
		return {
			"zone": str(cd.get("start_zone", "village")),
			"spawn": str(cd.get("start_spawn", "default")),
			"night": bool(cd.get("start_night", false)),
		}
	return {"zone": "village", "spawn": "default", "night": false}


func _init_party_and_bag(protagonist_id: String = "lyra") -> void:
	selected_protagonist_id = protagonist_id
	var order := ["lyra", "ada", "orin", "vael"]
	party_members = []
	for pid in order:
		var cd := get_character_data(pid)
		if cd.is_empty():
			continue
		party_members.append({
			"id": pid,
			"name": str(cd.get("name", pid)),
			"role": str(cd.get("role", "")),
			"portrait": str(cd.get("portrait", "res://assets/sprites/lyra_portrait.png")),
			"in_party": protagonist_id == pid,
			"base_hp": int(cd.get("base_hp", 110)),
			"hp": int(cd.get("base_hp", 110)),
			"base_sp": int(cd.get("base_sp", 80)),
			"sp": float(cd.get("base_sp", 80)) * 0.72,
			"base_atk": int(cd.get("base_atk", 11)),
			"base_def": int(cd.get("base_def", 5)),
			"weapon": str(cd.get("weapon", "")),
			"charm": str(cd.get("charm", "")),
			"skill": str(cd.get("skill", "")),
			"start_blurb": str(cd.get("start_blurb", "")),
			"bio": str(cd.get("bio", "")),
		})

	active_member_idx = 0
	for i in range(party_members.size()):
		if party_members[i]["id"] == protagonist_id:
			active_member_idx = i
			break

	var start_cd := get_character_data(protagonist_id)
	silver_coins = int(start_cd.get("start_silver", 45))

	inventory = {
		"iron_knife": 1,
		"silver_stiletto": 1,
		"leather_bracer": 1,
		"herb_salve": 3,
		"wormwood_flask": 2,
		"lime_tonic": 2,
	}
	_sync_leader_stats()


func start_new_game(protagonist_id: String) -> Dictionary:
	braziers_lit.clear()
	valves_closed.clear()
	shortcuts_unlocked.clear()
	clues_found.clear()
	world_flags.clear()
	quests.clear()
	quest_order.clear()
	active_ending_id = ""
	has_pending_load_pos = false

	var start_info := get_start_zone_and_spawn(protagonist_id)
	var start_zone: String = start_info["zone"]
	var start_spawn: String = start_info["spawn"]
	unlocked_waypoints = {"village": true, "sewer": true}
	unlocked_waypoints[start_zone] = true

	world_stage = 1
	is_night = bool(start_info["night"])
	boss_defeated = false
	dialogue_active = false
	menu_open = false
	game_over = false
	game_started = true

	_init_party_and_bag(protagonist_id)

	match protagonist_id:
		"lyra":
			start_quest_by_id("pov_lyra", true)
			set_objective("在灰水渡口稳住师父科林的修灯铺，搭罗德的船或走河岸官道北上桤木谷讨账。")
		"ada":
			start_quest_by_id("pov_ada", true)
			set_objective("在圣多马审计署核对残缺旧档后，西行前往桤木谷追查恩师马提亚下落。")
		"vael":
			start_quest_by_id("pov_vael", true)
			set_objective("趁夜色摸清修道院酒窖袖扣与北林旧同袍的底细，设法摆脱马尔科灭口局。")
		"orin":
			start_quest_by_id("pov_orin", true)
			set_objective("核对白石矿场抽水泵里的白蚀矿泥，赶回桤木谷关闭地下三处地气总阀。")

	emit_stats()
	party_changed.emit()
	quests_changed.emit()
	time_of_day_changed.emit(is_night)
	world_stage_changed.emit(world_stage)
	game_state_changed.emit("playing")
	return {"zone": start_zone, "spawn": start_spawn}


func get_active_member() -> Dictionary:
	if party_members.is_empty():
		return {}
	return party_members[clampi(active_member_idx, 0, party_members.size() - 1)]


func is_member_in_party(member_id: String) -> bool:
	for m in party_members:
		if m["id"] == member_id:
			return bool(m["in_party"])
	return false


func get_party_ally_count() -> int:
	var c := 0
	for m in party_members:
		if bool(m["in_party"]):
			c += 1
	return c


func get_member_stats(idx: int) -> Dictionary:
	var m: Dictionary = party_members[clampi(idx, 0, party_members.size() - 1)]
	var max_h: int = int(m["base_hp"])
	var max_s: int = int(m["base_sp"])
	var atk: int = int(m["base_atk"])
	var df: int = int(m["base_def"])
	for slot_key in ["weapon", "charm"]:
		var iid: String = str(m[slot_key])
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
	m["hp"] = clampi(int(m["hp"]), 0, player_max_hp)
	m["sp"] = clampf(float(m["sp"]), 0.0, max_starlight)
	player_hp = int(m["hp"])
	starlight = float(m["sp"])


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
	var prev: String = str(m[slot])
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
			toast_requested.emit("%s 加入了队伍" % m["name"])
			return true
	return false


func remove_member_from_party(member_id: String, reason: String = "") -> void:
	for m in party_members:
		if m["id"] == member_id and m["id"] != selected_protagonist_id and bool(m["in_party"]):
			m["in_party"] = false
			world_flags["betrayed_" + member_id] = true
			party_changed.emit()
			toast_requested.emit("%s 与你分道扬镳%s" % [m["name"], ("：" + reason) if reason != "" else ""])


# =============================================================================
# QUEST LOG API (Unified JSON-Backed & Direct Creation)
# =============================================================================
func start_quest_by_id(qid: String, silent: bool = false) -> bool:
	if quests.has(qid) or not quests_db.has(qid):
		return false
	var qdef: Dictionary = quests_db[qid]
	return start_quest(
		qid,
		str(qdef.get("title", qid)),
		str(qdef.get("category", "side")),
		str(qdef.get("giver", "")),
		str(qdef.get("summary", "")),
		str(qdef.get("reward_hint", "")),
		silent
	)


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
		toast_requested.emit("%s：%s" % [tag, title])
	return true


func update_quest(qid: String, entry_text: String, new_status: String = "") -> void:
	if not quests.has(qid):
		if quests_db.has(qid):
			start_quest_by_id(qid, true)
		else:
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
		toast_requested.emit("任务生变：%s" % q["title"])
	else:
		toast_requested.emit("任务更新：%s" % q["title"])


func has_quest(qid: String) -> bool:
	return quests.has(qid)


func get_completed_quest_count() -> int:
	var n := 0
	for qid in quests.keys():
		if str(quests[qid].get("status", "")) == "completed":
			n += 1
	return n


# =============================================================================
# 4-STAGE WORLD EVOLUTION & 5-ENDING MATRIX EVALUATOR
# =============================================================================
func advance_world_stage(target_stage: int) -> void:
	if target_stage > world_stage:
		world_stage = clampi(target_stage, 1, 4)
		world_stage_changed.emit(world_stage)
		var stage_names := {
			1: "阶段一 暗流初起",
			2: "阶段二 风声走漏",
			3: "阶段三 封口反扑",
			4: "阶段四 冬至摊牌",
		}
		toast_requested.emit("局势推进：%s" % stage_names.get(world_stage, ""))
		if world_stage == 3:
			# In T3, if Toby wasn't rescued/protected by Martha or player, he faces danger!
			if not world_flags.get("toby_ring_got", false) and not world_flags.get("martha_ally", false):
				world_flags["toby_endangered"] = true
			start_quest_by_id("solstice_showdown", false)
		elif world_stage == 4:
			start_quest_by_id("solstice_showdown", false)
			set_objective("冬至大审已启！前往圣多马主教城大教堂广场直面卡西乌斯与范伦丁。")


func get_stage_label() -> String:
	match world_stage:
		1: return "暗流初起"
		2: return "风声走漏"
		3: return "封口反扑"
		4: return "冬至摊牌"
	return "暗流初起"


func get_core_evidence_list() -> Array[String]:
	var core_keys := [
		"silver_cup",          # 酒馆残酒银杯（证伪毒酒）
		"ossuary_wall",        # 暗渠六具护矿兵骸骨
		"quarry_ore_sample",   # 老霍克矿渣样本
		"colin_oil_ledger",    # 渡口十一年硝油底账
		"settling_pond_proof", # 矿场山后沉降池与排污改道图
		"hal_secret_roster",   # 哈尔私藏七人调令与死伤名录
		"valentin_sealed_order", # 范伦丁封谷灭口亲笔密令
		"mathias_ring",        # 托比交出的染血审计印戒（双签批文）
		"mathias_will",        # 城西孤儿院马提亚遗嘱信
	]
	var found: Array[String] = []
	for k in core_keys:
		if clues_found.has(k):
			found.append(k)
	return found


func get_surviving_witnesses() -> Array[String]:
	var wits: Array[String] = []
	if world_flags.get("toby_ring_got", false) or world_flags.get("martha_ally", false) or not world_flags.get("toby_endangered", false):
		wits.append("哑童托比")
	if not world_flags.get("agnes_silenced", false):
		wits.append("产婆阿格尼丝")
	if not world_flags.get("bridge_knocked_out", false):
		wits.append("卫兵维尔")
	if world_flags.get("quarry_survivor_freed", false):
		wits.append("矿场塌方活口")
	if world_flags.get("colin_protected", false):
		wits.append("修灯老板科林")
	if world_flags.get("martha_husband_solved", false):
		wits.append("老板娘玛莎")
	return wits


func can_win_public_trial() -> bool:
	var ev_cnt := get_core_evidence_list().size()
	var cassius_trust := bool(world_flags.get("cassius_trust_high", false))
	var threshold := 3 if cassius_trust else 4
	return ev_cnt >= threshold and get_surviving_witnesses().size() >= 3


func evaluate_and_trigger_ending(mode: String) -> Dictionary:
	# mode: "trial" (公审揭发), "burn_sanctum" (火烧古坛突围), "deal" (接受范伦丁黑金), "walk_away" (独善其身), "flood" (大闸失守)
	var eid := "ending_d"
	match mode:
		"trial":
			if can_win_public_trial():
				eid = "ending_a"
			elif boss_defeated or valves_closed.size() >= 2:
				eid = "ending_b"
			else:
				eid = "ending_e"
		"burn_sanctum":
			eid = "ending_b" if (boss_defeated or valves_closed.size() >= 1 or get_core_evidence_list().size() >= 2) else "ending_e"
		"deal":
			world_flags["took_valentin_deal"] = true
			remove_member_from_party("ada", "拒不同流合污")
			remove_member_from_party("lyra", "拒绝出卖河谷")
			eid = "ending_c"
		"walk_away":
			eid = "ending_d"
		"flood":
			eid = "ending_e"
		_:
			eid = "ending_d"

	return trigger_ending(eid)


func trigger_ending(ending_id: String) -> Dictionary:
	active_ending_id = ending_id
	var edef: Dictionary = endings_db.get(ending_id, {
		"code": "结局",
		"title": "灰水终章",
		"subtitle": "冬至大审落幕",
		"epilogue": "冬至的风雪掠过灰水河谷，你的抉择已刻进这段历史。",
	}).duplicate(true)
	edef["id"] = ending_id
	edef["stats"] = {
		"protagonist": str(get_active_member().get("name", "莱拉")),
		"evidence_count": get_core_evidence_list().size(),
		"total_clues": clues_found.size(),
		"completed_quests": get_completed_quest_count(),
		"total_quests": quests.size(),
		"valves_closed": valves_closed.size(),
		"boss_defeated": boss_defeated,
		"party_count": get_party_ally_count(),
		"witnesses": get_surviving_witnesses(),
		"silver": silver_coins,
	}
	update_quest("solstice_showdown", "冬至摊牌落幕：%s %s。" % [edef["code"], edef["title"]], "completed")
	ending_triggered.emit(edef)
	return edef


# =============================================================================
# FULL JSON SAVE / LOAD & SETTINGS PERSISTENCE
# =============================================================================
func save_game(player_pos: Vector3 = Vector3.ZERO) -> bool:
	var data := {
		"version": 2,
		"saved_at": Time.get_datetime_string_from_system(),
		"selected_protagonist_id": selected_protagonist_id,
		"active_member_idx": active_member_idx,
		"current_zone": current_zone,
		"player_pos": [player_pos.x, player_pos.y, player_pos.z],
		"is_night": is_night,
		"world_stage": world_stage,
		"silver_coins": silver_coins,
		"boss_defeated": boss_defeated,
		"current_objective": current_objective,
		"party_members": party_members,
		"inventory": inventory,
		"braziers_lit": braziers_lit,
		"valves_closed": valves_closed,
		"shortcuts_unlocked": shortcuts_unlocked,
		"clues_found": clues_found,
		"world_flags": world_flags,
		"unlocked_waypoints": unlocked_waypoints,
		"quests": quests,
		"quest_order": quest_order,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		toast_requested.emit("保存失败：无法写入存档文件。")
		return false
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	toast_requested.emit("进度已保存（%s  %s）" % [get_region_name(current_zone), get_stage_label()])
	return true


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func get_save_summary() -> Dictionary:
	if not has_save_file():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		return {}
	var pid := str(parsed.get("selected_protagonist_id", "lyra"))
	var z := str(parsed.get("current_zone", "village"))
	var st := int(parsed.get("world_stage", 1))
	var pname := str(get_character_data(pid).get("name", pid))
	return {
		"protagonist": pname,
		"zone": get_region_name(z),
		"stage": st,
		"saved_at": str(parsed.get("saved_at", "")),
	}


func load_game() -> Dictionary:
	if not has_save_file():
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	selected_protagonist_id = str(d.get("selected_protagonist_id", "lyra"))
	active_member_idx = int(d.get("active_member_idx", 0))
	current_zone = str(d.get("current_zone", "village"))
	is_night = bool(d.get("is_night", false))
	world_stage = clampi(int(d.get("world_stage", 1)), 1, 4)
	silver_coins = int(d.get("silver_coins", 45))
	boss_defeated = bool(d.get("boss_defeated", false))
	current_objective = str(d.get("current_objective", ""))
	party_members = []
	for pm in d.get("party_members", []):
		if pm is Dictionary:
			party_members.append(pm)
	if party_members.is_empty():
		_init_party_and_bag(selected_protagonist_id)
	inventory = d.get("inventory", {}).duplicate(true)
	braziers_lit = d.get("braziers_lit", {}).duplicate(true)
	valves_closed = d.get("valves_closed", {}).duplicate(true)
	shortcuts_unlocked = d.get("shortcuts_unlocked", {}).duplicate(true)
	clues_found = d.get("clues_found", {}).duplicate(true)
	world_flags = d.get("world_flags", {}).duplicate(true)
	unlocked_waypoints = d.get("unlocked_waypoints", {"village": true, "sewer": true}).duplicate(true)
	quests = d.get("quests", {}).duplicate(true)
	quest_order.clear()
	for qid in d.get("quest_order", []):
		quest_order.append(str(qid))

	var ppos: Array = d.get("player_pos", [])
	if ppos.size() == 3:
		last_saved_player_pos = Vector3(float(ppos[0]), float(ppos[1]), float(ppos[2]))
		has_pending_load_pos = true
	else:
		has_pending_load_pos = false

	dialogue_active = false
	menu_open = false
	game_over = false
	game_started = true
	_sync_leader_stats()
	emit_stats()
	party_changed.emit()
	quests_changed.emit()
	time_of_day_changed.emit(is_night)
	world_stage_changed.emit(world_stage)
	game_state_changed.emit("playing")
	return {"zone": current_zone, "spawn": "default"}


func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	var cfg := {
		"bgm_volume": AudioManager.bgm_volume,
		"sfx_volume": AudioManager.sfx_volume,
		"camera_height_preset": camera_height_preset,
		"show_key_hints": show_key_hints,
	}
	f.store_string(JSON.stringify(cfg, "  "))
	f.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if not (parsed is Dictionary):
		return
	AudioManager.set_bgm_volume(float(parsed.get("bgm_volume", 0.80)))
	AudioManager.set_sfx_volume(float(parsed.get("sfx_volume", 0.85)))
	camera_height_preset = clampi(int(parsed.get("camera_height_preset", 1)), 0, 2)
	show_key_hints = bool(parsed.get("show_key_hints", true))


func unlock_waypoint(zone_id: String, label_name: String = "") -> void:
	if not unlocked_waypoints.has(zone_id):
		unlocked_waypoints[zone_id] = true
		if label_name != "":
			toast_requested.emit("已记下路标：%s" % label_name)


func request_toggle_time_of_day(spawn_id: String = "tavern_front") -> void:
	time_toggle_requested.emit(spawn_id)


func get_time_label() -> String:
	return "深夜" if is_night else "白昼"


func reset_run() -> void:
	start_new_game(selected_protagonist_id)


func emit_stats() -> void:
	stats_changed.emit(player_hp, player_max_hp, starlight, max_starlight, braziers_lit.size(), total_braziers)


func damage_player(amount: int, world_pos: Vector3) -> void:
	if game_over or active_ending_id != "":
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
	if has_quest("sewer_valves"):
		update_quest("sewer_valves", "已关掉地下地气阀（%d/3）。" % valves_closed.size(), "completed" if valves_closed.size() >= 3 else "")
	return true


func record_clue(clue_id: String, title: String) -> void:
	if not clues_found.has(clue_id):
		clues_found[clue_id] = title
		toast_requested.emit("记下线索：%s（共 %d 条）" % [title, clues_found.size()])
		# Automatically advance world stage when major cross-region evidence accumulates
		var core_n := get_core_evidence_list().size()
		if core_n >= 4 and world_stage < 4:
			advance_world_stage(4)
		elif core_n >= 2 and world_stage < 3:
			advance_world_stage(3)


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
	world_flags["sanctum_boss_defeated"] = true
	record_clue("bronze_stag_core", "青铜鹿像炉芯白蚀晶渣")
	advance_world_stage(maxi(world_stage, 3))
	set_objective("青铜鹿像倒下了，携证据前往圣多马主教城迎接冬至大审。")
	boss_status_changed.emit(false, "", 0.0, 1.0, 2)
	toast_requested.emit("青铜鹿像已停转，古林重归沉寂。可继续前往其他区域取证或赴冬至大审。")


func travel_to(zone_name: String, spawn_id: String = "") -> void:
	current_zone = zone_name
	pending_spawn_id = spawn_id
	zone_transition_requested.emit(zone_name, spawn_id)
