extends Node

signal stats_changed(hp: int, max_hp: int, starlight: float, max_starlight: float, braziers: int, total_braziers: int)
signal party_changed()
signal objective_changed(text: String)
signal dialogue_started(speaker: String, lines: Array)
signal dialogue_ended()
signal boss_status_changed(active: bool, boss_name: String, hp: float, max_hp: float, phase: int)
signal zone_transition_requested(target_zone: String, spawn_id: String)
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

var braziers_lit: Dictionary = {}
var total_braziers: int = 4
var valves_closed: Dictionary = {}
var shortcuts_unlocked: Dictionary = {}
var clues_found: Dictionary = {}

var boss_defeated: bool = false
var dialogue_active: bool = false
var menu_open: bool = false
var game_started: bool = false
var game_over: bool = false
var current_objective: String = "在桤木谷打听司铎命案的底细，查清地下暗渠和北林的异常。"

# --- PARTY ROSTER, EQUIPMENT & POTIONS (For [Tab] Party Overview Menu) ---
var active_member_idx: int = 0
var party_members: Array[Dictionary] = []
var item_catalog: Dictionary = {
	"old_dagger": {"name": "旧短剑", "slot": "weapon", "atk": 6, "def": 0, "hp": 0, "sp": 0, "desc": "刀刃卷了口，勉强防身。"},
	"iron_knife": {"name": "铁制猎刀", "slot": "weapon", "atk": 12, "def": 0, "hp": 0, "sp": 0, "desc": "北林猎户常用的厚背直刀。"},
	"silver_stiletto": {"name": "银柄细刺", "slot": "weapon", "atk": 18, "def": 0, "hp": 0, "sp": 0, "desc": "轻巧锋利，擅长刺穿甲缝。"},
	"archive_cane": {"name": "档案室铜杖", "slot": "weapon", "atk": 8, "def": 2, "hp": 0, "sp": 10, "desc": "包铁木杖，敲人很疼。"},
	"guard_halberd": {"name": "旧制铁戟", "slot": "weapon", "atk": 16, "def": 3, "hp": 0, "sp": 0, "desc": "北境守备队制式长戟。"},
	"brass_lamp": {"name": "旧铜油灯", "slot": "charm", "atk": 0, "def": 1, "hp": 0, "sp": 20, "desc": "装有夜光硝油，灵力上限+20。"},
	"leather_bracer": {"name": "厚皮护腕", "slot": "charm", "atk": 0, "def": 4, "hp": 25, "sp": 0, "desc": "缝着铁片的旧护腕，生命上限+25。"},
	"bridge_badge": {"name": "石桥铁徽", "slot": "charm", "atk": 2, "def": 5, "hp": 10, "sp": 0, "desc": "旧守备队徽记，攻防微增。"},
	"herb_salve": {"name": "止血草药膏", "slot": "potion", "heal_hp": 45, "heal_sp": 0, "desc": "恢复 45 点生命。"},
	"wormwood_flask": {"name": "苦艾提神酒", "slot": "potion", "heal_hp": 0, "heal_sp": 40, "desc": "恢复 40 点灵力。"},
	"lime_tonic": {"name": "阿格尼丝清毒散", "slot": "potion", "heal_hp": 35, "heal_sp": 30, "desc": "恢复 35 生命与 30 灵力。"},
}
var inventory: Dictionary = {}


func _ready() -> void:
	_init_party_and_bag()


func _init_party_and_bag() -> void:
	active_member_idx = 0
	silver_coins = 45
	party_members = [
		{
			"id": "lyra",
			"name": "莱拉",
			"role": "商队修灯学徒",
			"portrait": "res://assets/sprites/lyra_portrait.png",
			"in_party": true,
			"base_hp": 120,
			"hp": 120,
			"base_sp": 80,
			"sp": 50.0,
			"base_atk": 12,
			"base_def": 5,
			"weapon": "old_dagger",
			"charm": "brass_lamp",
			"skill": "拆验 / 潜听（查暗格、听密谈）",
			"bio": "从灰水渡口北上讨债的学徒，腰间挂着铺子里的旧铜灯。"
		},
		{
			"id": "sera",
			"name": "艾达",
			"role": "教区档案文书",
			"portrait": "res://assets/sprites/sera_portrait.png",
			"in_party": true,
			"base_hp": 95,
			"hp": 95,
			"base_sp": 110,
			"sp": 85.0,
			"base_atk": 9,
			"base_def": 4,
			"weapon": "archive_cane",
			"charm": "",
			"skill": "核档 / 对质（比对账簿、拆穿口供）",
			"bio": "奉圣多马主教城公文前来查账的文书，随身带着税册抄本。"
		},
		{
			"id": "orin",
			"name": "老奥林",
			"role": "水利机械匠",
			"portrait": "res://assets/sprites/orin_portrait.png",
			"in_party": false,
			"base_hp": 105,
			"hp": 105,
			"base_sp": 90,
			"sp": 60.0,
			"base_atk": 8,
			"base_def": 6,
			"weapon": "",
			"charm": "",
			"skill": "水闸 / 做局（关暗渠阀门、收买证人）",
			"bio": "熟悉全镇水车与地下暗渠结构的老匠人，可在广场交涉招募。"
		},
		{
			"id": "vael",
			"name": "维尔",
			"role": "桥头守卫",
			"portrait": "res://assets/sprites/vael_portrait.png",
			"in_party": false,
			"base_hp": 145,
			"hp": 145,
			"base_sp": 60,
			"sp": 40.0,
			"base_atk": 15,
			"base_def": 9,
			"weapon": "guard_halberd",
			"charm": "bridge_badge",
			"skill": "威吓 / 封桥（强行搜身、拦截夜逃）",
			"bio": "驻守石桥南端的老兵，可在桥头交涉后决定是否邀其入队。"
		}
	]
	inventory = {
		"iron_knife": 1,
		"silver_stiletto": 1,
		"leather_bracer": 1,
		"herb_salve": 3,
		"wormwood_flask": 2,
		"lime_tonic": 2,
	}
	_sync_leader_stats()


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
	# Return previous equipped item to bag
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


func reset_run() -> void:
	_init_party_and_bag()
	braziers_lit.clear()
	valves_closed.clear()
	shortcuts_unlocked.clear()
	clues_found.clear()
	boss_defeated = false
	dialogue_active = false
	menu_open = false
	game_over = false
	pending_spawn_id = ""
	emit_stats()
	party_changed.emit()
	game_state_changed.emit("playing")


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
	toast_requested.emit("关掉了地下地气阀（%d/3），古坛里的蓝火弱了不少。" % valves_closed.size())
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


func end_dialogue() -> void:
	dialogue_active = false
	dialogue_ended.emit()


func notify_boss_defeated() -> void:
	boss_defeated = true
	set_objective("青铜鹿像倒下了，审讯团的车马快到南门了。")
	boss_status_changed.emit(false, "", 0.0, 1.0, 2)
	game_state_changed.emit("victory")


func travel_to(zone_name: String, spawn_id: String = "") -> void:
	current_zone = zone_name
	pending_spawn_id = spawn_id
	zone_transition_requested.emit(zone_name, spawn_id)
