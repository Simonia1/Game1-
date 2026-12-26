extends Node

signal stats_changed(hp: int, max_hp: int, starlight: float, max_starlight: float, braziers: int, total_braziers: int)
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
var current_zone: String = "village"
var pending_spawn_id: String = ""

var braziers_lit: Dictionary = {}
var total_braziers: int = 4
var valves_closed: Dictionary = {}
var shortcuts_unlocked: Dictionary = {}
var clues_found: Dictionary = {}

var boss_defeated: bool = false
var dialogue_active: bool = false
var game_started: bool = false
var game_over: bool = false
var current_objective: String = "调查桤木谷的司铎命案，探索地上各区与地下暗渠，揭开北林古坛真相。"


func reset_run() -> void:
	player_hp = player_max_hp
	starlight = 50.0
	braziers_lit.clear()
	valves_closed.clear()
	shortcuts_unlocked.clear()
	clues_found.clear()
	boss_defeated = false
	dialogue_active = false
	game_over = false
	pending_spawn_id = ""
	current_objective = "调查桤木谷的司铎命案，探索地上各区与地下暗渠。"
	emit_stats()
	objective_changed.emit(current_objective)
	game_state_changed.emit("playing")


func emit_stats() -> void:
	stats_changed.emit(player_hp, player_max_hp, starlight, max_starlight, braziers_lit.size(), total_braziers)


func damage_player(amount: int, world_pos: Vector3) -> void:
	if game_over or boss_defeated:
		return
	player_hp = max(0, player_hp - amount)
	damage_number_requested.emit(world_pos + Vector3(0, 1.4, 0), amount, false, false)
	emit_stats()
	if player_hp <= 0:
		game_over = true
		game_state_changed.emit("game_over")


func heal_player(amount: int, world_pos: Vector3) -> void:
	player_hp = min(player_max_hp, player_hp + amount)
	damage_number_requested.emit(world_pos + Vector3(0, 1.5, 0), amount, false, true)
	emit_stats()


func add_starlight(amount: float) -> void:
	starlight = clamp(starlight + amount, 0.0, max_starlight)
	emit_stats()


func consume_starlight(amount: float) -> bool:
	if starlight < amount:
		return false
	starlight -= amount
	emit_stats()
	return true


func light_brazier(brazier_id: String, world_pos: Vector3) -> bool:
	if braziers_lit.has(brazier_id):
		return false
	braziers_lit[brazier_id] = true
	heal_player(30, world_pos)
	add_starlight(35.0)
	toast_requested.emit("古灯台已点燃（%d/%d），生命与灵力已恢复" % [braziers_lit.size(), total_braziers])
	emit_stats()
	return true


func close_gas_valve(valve_id: String) -> bool:
	if valves_closed.has(valve_id):
		return false
	valves_closed[valve_id] = true
	toast_requested.emit("已关闭地下地气阀（%d/3）—— 北林古坛青铜鹿灵的地气供给已削弱！" % valves_closed.size())
	return true


func record_clue(clue_id: String, title: String) -> void:
	if not clues_found.has(clue_id):
		clues_found[clue_id] = title
		toast_requested.emit("记录线索：%s（%d）" % [title, clues_found.size()])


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
	set_objective("青铜鹿灵归于沉寂，审讯团的号角已在谷口响起。")
	boss_status_changed.emit(false, "", 0.0, 1.0, 2)
	game_state_changed.emit("victory")


func travel_to(zone_name: String, spawn_id: String = "") -> void:
	current_zone = zone_name
	pending_spawn_id = spawn_id
	zone_transition_requested.emit(zone_name, spawn_id)
