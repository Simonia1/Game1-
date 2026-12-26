extends Node

signal stats_changed(hp: int, max_hp: int, starlight: float, max_starlight: float, braziers: int, total_braziers: int)
signal objective_changed(text: String)
signal dialogue_started(speaker: String, lines: Array)
signal dialogue_ended()
signal boss_status_changed(active: bool, boss_name: String, hp: float, max_hp: float, phase: int)
signal zone_transition_requested(target_zone: String)
signal toast_requested(text: String)
signal damage_number_requested(world_pos: Vector3, amount: int, is_crit: bool, is_heal: bool)
signal game_state_changed(state: String)

var player_hp: int = 120
var player_max_hp: int = 120
var starlight: float = 50.0
var max_starlight: float = 100.0
var current_zone: String = "village"
var braziers_lit: Dictionary = {}
var total_braziers: int = 4
var boss_defeated: bool = false
var dialogue_active: bool = false
var game_started: bool = false
var game_over: bool = false
var current_objective: String = "Explore Aldervale Haven, speak with the townsfolk, and rekindle the Astral Braziers."


func reset_run() -> void:
	player_hp = player_max_hp
	starlight = 50.0
	braziers_lit.clear()
	boss_defeated = false
	dialogue_active = false
	game_over = false
	current_objective = "Explore Aldervale Haven, speak with Elder Orin, and light the Astral Braziers."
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
	toast_requested.emit("Astral Brazier Rekindled! (%d/%d)" % [braziers_lit.size(), total_braziers])
	if braziers_lit.size() >= 2 and current_zone == "village":
		set_objective("Enter the glowing Moon-Gate in North Aldervale to face Aurelion in the Eclipse Sanctum.")
	emit_stats()
	return true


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
	set_objective("The Hollow Eclipse is broken! Dawn returns to Aldervale.")
	boss_status_changed.emit(false, "", 0.0, 1.0, 2)
	game_state_changed.emit("victory")


func travel_to(zone_name: String) -> void:
	current_zone = zone_name
	zone_transition_requested.emit(zone_name)
