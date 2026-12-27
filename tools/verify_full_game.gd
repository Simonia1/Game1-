extends RefCounted


static func run_all(main_node: Node3D, player: PlayerController, cam: HD2DCamera, hud: GameHUD) -> int:
	var failures: Array[String] = []
	var check := func(cond: bool, msg: String):
		if cond:
			print("[PASS] " + msg)
		else:
			print("[FAIL] " + msg)
			failures.append(msg)

	# 1. Data-driven JSON tables
	check.call(GameManager.characters_db.size() == 4, "Loaded 4 protagonists from data/characters.json")
	check.call(GameManager.regions_db.size() == 6, "Loaded 6 regions from data/regions.json")
	check.call(GameManager.quests_db.size() >= 22, "Loaded 22 canonical quests from data/quests.json")
	check.call(GameManager.endings_db.size() == 5, "Loaded 5 canonical endings from data/endings.json")

	# 2. All 4 protagonists start in canonical home region, time, walk/combat sheets & quest
	var expected_starts := {
		"lyra": ["port", false, "pov_lyra"],
		"ada": ["city", false, "pov_ada"],
		"vael": ["village", true, "pov_vael"],
		"orin": ["quarry", false, "pov_orin"],
	}
	for pid in expected_starts.keys():
		var info: Dictionary = GameManager.start_new_game(pid)
		var exp: Array = expected_starts[pid]
		check.call(info["zone"] == exp[0], "POV %s starts in canonical zone '%s'" % [pid, exp[0]])
		check.call(GameManager.is_night == exp[1], "POV %s starts with canonical is_night=%s" % [pid, str(exp[1])])
		check.call(GameManager.has_quest(exp[2]), "POV %s initializes starter quest '%s'" % [pid, exp[2]])
		player.apply_character(pid)
		check.call(player.walk_tex != null and player.walk_tex.get_width() == 192 and player.walk_tex.get_height() == 192, "POV %s walk sheet 192x192 loaded" % pid)
		check.call(player.combat_tex != null and player.combat_tex.get_width() == 256 and player.combat_tex.get_height() == 96, "POV %s combat sheet 256x96 loaded" % pid)

	# 3. Load ALL 6 live zones cleanly through main._load_zone (both Day & Night on surface!)
	for zdef in [
		["village", "default", false],
		["village", "bridge_south", true],
		["sewer", "tavern_cellar", true],
		["sanctum", "", true],
		["port", "lamp_shop", false],
		["port", "pier", true],
		["quarry", "orin_shed", false],
		["quarry", "east_gate", true],
		["city", "archive_plaza", false],
		["city", "cathedral_plaza", true],
	]:
		GameManager.is_night = bool(zdef[2])
		main_node.call("_load_zone", str(zdef[0]), str(zdef[1]))
		var zh := main_node.get_node("ZoneHolder")
		var active_z: Node = zh.get_child(zh.get_child_count() - 1) if zh.get_child_count() > 0 else null
		check.call(active_z != null and active_z.get_child_count() >= 10, "Loaded zone '%s' (%s) with %d nodes" % [zdef[0], "night" if zdef[2] else "day", active_z.get_child_count() if active_z else 0])

	# 4. Party recruit, equip, potion, valves & full Save/Load JSON roundtrip
	GameManager.start_new_game("lyra")
	check.call(GameManager.recruit_member("ada"), "Recruit Ada into party")
	check.call(GameManager.get_party_ally_count() == 2, "Party count is 2 after recruiting Ada")
	check.call(GameManager.equip_item(0, "iron_knife"), "Equip iron_knife on Lyra")
	GameManager.damage_player(20, Vector3.ZERO)
	check.call(GameManager.use_potion(0, "herb_salve"), "Use herb_salve potion on Lyra")
	GameManager.close_gas_valve("valve_plaza")
	GameManager.close_gas_valve("valve_mill")
	GameManager.record_clue("colin_oil_ledger", "渡口十一年硝油底账原件")
	GameManager.record_clue("settling_pond_proof", "山后封闭沉降池与排污改道铁证")
	GameManager.advance_world_stage(3)
	GameManager.current_zone = "quarry"
	var test_pos := Vector3(12.5, 0.35, -8.25)
	check.call(GameManager.save_game(test_pos), "Save game wrote JSON cleanly")
	check.call(GameManager.has_save_file(), "has_save_file() returns true")

	GameManager.start_new_game("vael")
	var loaded: Dictionary = GameManager.load_game()
	check.call(not loaded.is_empty(), "load_game() succeeded")
	check.call(GameManager.selected_protagonist_id == "lyra", "Loaded protagonist restored to 'lyra'")
	check.call(GameManager.current_zone == "quarry", "Loaded zone restored to 'quarry'")
	check.call(GameManager.world_stage == 3, "Loaded world_stage restored to 3")
	check.call(GameManager.valves_closed.size() == 2, "Loaded valves_closed count restored to 2")
	check.call(GameManager.clues_found.has("colin_oil_ledger"), "Loaded clues restored")
	check.call(GameManager.last_saved_player_pos.distance_to(test_pos) < 0.01, "Loaded player_pos restored accurately")

	# 5. All 5 Canonical Endings Matrix Verification
	GameManager.start_new_game("ada")
	GameManager.record_clue("silver_cup", "残存苦艾草的银边酒杯")
	GameManager.record_clue("quarry_ore_sample", "白石矿场白蚀矿渣样本")
	GameManager.record_clue("colin_oil_ledger", "渡口十一年硝油底账原件")
	GameManager.record_clue("valentin_sealed_order", "范伦丁亲笔封谷灭口密令")
	GameManager.world_flags["toby_ring_got"] = true
	var ea: Dictionary = GameManager.evaluate_and_trigger_ending("trial")
	check.call(ea["id"] == "ending_a", "Ending A (灰水公审) triggers with full evidence & witnesses")

	GameManager.start_new_game("orin")
	GameManager.boss_defeated = true
	var eb: Dictionary = GameManager.evaluate_and_trigger_ending("burn_sanctum")
	check.call(eb["id"] == "ending_b", "Ending B (火烧古坛) triggers on sanctum breakout")

	GameManager.start_new_game("vael")
	GameManager.recruit_member("ada")
	GameManager.recruit_member("lyra")
	var ec: Dictionary = GameManager.evaluate_and_trigger_ending("deal")
	check.call(ec["id"] == "ending_c", "Ending C (黑金封口) triggers on Valentin deal")
	check.call(not GameManager.is_member_in_party("ada") and not GameManager.is_member_in_party("lyra"), "Justice allies leave party on Ending C")

	GameManager.start_new_game("lyra")
	var ed: Dictionary = GameManager.evaluate_and_trigger_ending("walk_away")
	check.call(ed["id"] == "ending_d", "Ending D (盲人摸象) triggers on walk_away")

	GameManager.start_new_game("lyra")
	var ee: Dictionary = GameManager.evaluate_and_trigger_ending("trial")
	check.call(ee["id"] == "ending_e", "Ending E (谷沉灰水) triggers when trial fails unprepared")

	# 6. Verify all 5-Boss Ladder sprites & HumanoidBoss P1 -> P2 Abomination mutation!
	for b_tex in [
		"res://assets/sprites/boss_gavin.png", "res://assets/sprites/boss_hal.png",
		"res://assets/sprites/boss_aurelion.png", "res://assets/sprites/boss_marco.png",
		"res://assets/sprites/boss_valentin_p1.png", "res://assets/sprites/boss_valentin_abomination.png",
	]:
		check.call(ResourceLoader.exists(b_tex), "Boss sprite exists: " + b_tex)

	for bkind in [HumanoidBoss.BossKind.GAVIN, HumanoidBoss.BossKind.HAL, HumanoidBoss.BossKind.MARCO, HumanoidBoss.BossKind.VALENTIN]:
		var tb := HumanoidBoss.new()
		tb.setup(bkind, Vector3.ZERO, cam, 16.0)
		main_node.add_child(tb)
		check.call(tb.max_hp > 0.0 and tb.boss_name != "", "HumanoidBoss kind %d spawned as '%s' (HP %.0f)" % [int(bkind), tb.boss_name, tb.max_hp])
		if bkind == HumanoidBoss.BossKind.VALENTIN:
			check.call(tb.phase == 1 and tb.boss_name == "财务大司铎范伦丁", "Valentin starts in Phase 1 Humanoid form")
			tb.take_damage(int(tb.max_hp * 0.50))
			check.call(tb.phase == 2 and tb.boss_name == "白蚀圣骸 范伦丁", "Valentin mutates to Phase 2 Abomination below 55% HP")
		tb.queue_free()

	# 7. Verify all 6 new portraits + 7 regional maps load cleanly
	for p in [
		"res://assets/portraits/colin.png", "res://assets/portraits/gavin.png",
		"res://assets/portraits/hal.png", "res://assets/portraits/valentin.png",
		"res://assets/portraits/cassius.png", "res://assets/portraits/nun.png",
		"res://assets/ui/map_aldervale.png", "res://assets/ui/map_sewer.png",
		"res://assets/ui/map_province.png", "res://assets/ui/map_greywater_port.png",
		"res://assets/ui/map_white_stone_quarry.png", "res://assets/ui/map_st_thomas_city.png",
		"res://assets/ui/map_northwood_priory.png",
	]:
		check.call(ResourceLoader.exists(p), "Asset exists: " + p)

	# Clean up test save so fresh launch starts clean
	if FileAccess.file_exists(GameManager.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameManager.SAVE_PATH))

	print("=========================================")
	print("REGRESSION FAILURES: %d" % failures.size())
	if failures.is_empty():
		print("ALL REGRESSION CHECKS PASSED!")
		return 0
	return 1
