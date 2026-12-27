extends Node3D
class_name UndergroundSewerZone

## Expanded 88m x 76m 3D Underground Sewer, Smuggler Vault, Collapsed Cistern Hall & Murder Wine Cellar!
## Interconnected Chambers:
##  A. South-West Tavern Cellar (-20, +14)       + Overhead Eavesdropping / Night Stealth Cup
##  B. Far-West Smuggler Salt Vault (-34, +14)   + Underground Black-Market Dealer "瘸腿巴克" (Buys/Sells Potions & Intel)
##  C. South East-West Drainage Conduit (Z=+6)   + Plaza Gas Valve #1
##  D. Central Collapsed Cistern Hall (0, -7)    + Refugee Miner "老霍克" (Quarry Ore Proof) & Canal Orphan "小雀" (Crowbar!)
##  E. South-East Mill Sluice & East Gallery     + Valve #2 + Corrupt Tax Clerk "瘦子皮特" (Day) / Orin Check (Night)
##  F. West Under-River Tunnel -> Graveyard Well (-20, -15)
##  G. North Crypt & Ossuary Corridor (Z=-20)    + 6-Skeleton Wall + Valve #3 + Portcullis Gate (Crowbar or East side!)
##  H. North-East Murder Wine Cellar (+16, -24)  + Cellar Ladder + Cufflink Clue

var _torch_lights: Array[OmniLight3D] = []
var _time: float = 0.0


func build_zone(player: PlayerController, cam: HD2DCamera, spawn_id: String = "tavern_cellar") -> void:
	_create_sewer_environment()

	# Massive continuous 88m x 76m subterranean stone floor + 220m x 200m dark bedrock surround (ZERO floating edge!)
	HD2DSceneHelper.add_ground_slab(self, "SewerBedrockSurround", Vector3(220.0, 1.2, 200.0), Vector3(0.0, -1.0, -2.0), "res://assets/textures/ruin_stone.png", 0.16, false)
	HD2DSceneHelper.add_ground_slab(self, "SewerBaseFloor", Vector3(88.0, 0.8, 76.0), Vector3(0.0, -0.4, -2.0), "res://assets/textures/sanctum_floor.png", 0.22, true)

	# Murky subterranean water drainage canals cleanly raised 0.09m above stone floor (zero Z-fighting!)
	_add_canal_water(Vector3(6.0, 0.09, 6.0), Vector2(62.0, 1.6))
	_add_canal_water(Vector3(-20.0, 0.09, -4.0), Vector2(1.6, 22.0))
	_add_canal_water(Vector3(0.0, 0.09, -6.8), Vector2(10.4, 7.0))   # Central Cistern Pool (clearly visible!)
	_add_canal_water(Vector3(31.0, 0.09, -6.0), Vector2(1.6, 26.0)) # East Bypass Canal!

	# =========================================================================
	# A. South-West Tavern Cellar Room (X: -24..-15, Z: +10..+18)
	# =========================================================================
	_add_stone_wall(Vector3(-14.5, 1.8, 14.0), Vector3(1.2, 3.6, 9.0))
	_add_cutaway_south_wall(Vector3(-19.5, 0.0, 18.5), Vector3(11.0, 0.52, 1.0))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-22.2, 0.0, 16.5), 90.0, Vector3.ONE)
	_spawn_hatch(Vector3(-23.2, 0.0, 11.2), "village", "tavern_cellar", "爬回酒馆后院", "res://assets/models/wall_ladder.glb", 90.0)
	_add_torch(Vector3(-22.8, 2.3, 12.6), Color(1.0, 0.72, 0.34))
	_spawn_clue(Vector3(-17.2, 0.05, 13.5), "tavern_eavesdrop", "酒馆地板透气铁栅", [], Color(1.0, 0.84, 0.44), _on_tavern_eavesdrop)

	# =========================================================================
	# B. NEW FAR-WEST SMUGGLER SALT VAULT (X: -41..-24, Z: +10..+19)
	# =========================================================================
	_add_stone_wall(Vector3(-41.5, 1.8, 14.5), Vector3(1.2, 3.6, 10.0))
	_add_stone_wall(Vector3(-32.5, 1.8, 9.5), Vector3(18.0, 3.6, 1.2))
	_add_cutaway_south_wall(Vector3(-32.5, 0.0, 19.2), Vector3(19.0, 0.55, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-38.5, 0.0, 12.2), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(-31.0, 0.0, 11.8), 180.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-38.0, 0.0, 16.2), 40.0, Vector3(0.85, 0.85, 0.85), Vector3(2.4, 1.8, 2.0))
	_add_torch(Vector3(-34.5, 2.3, 11.0), Color(1.0, 0.68, 0.30))
	_add_torch(Vector3(-27.0, 2.3, 11.0), Color(1.0, 0.72, 0.34))

	# Underground NPC 1: Black-Market Smuggler Dealer "瘸腿巴克" + 5th Ladder up to NW Watchtower!
	_spawn_npc(Vector3(-34.2, 0.08, 14.2), "瘸腿巴克", 0, [], "res://assets/sprites/npcs_fringe.png", _on_buck_talk)
	_spawn_hatch(Vector3(-40.6, 0.0, 14.2), "village", "watchtower_dungeon", "爬上西北高地瞭望塔", "res://assets/models/wall_ladder.glb", 90.0)

	# =========================================================================
	# C. Main South East-West Vaulted Sewer Conduit (Z = +6, X = -18..+26)
	# =========================================================================
	# Leave X = 0.0 open as a clear archway into the Central Collapsed Cistern Hall!
	for x in [-12.0, -6.0, 6.0, 12.0, 18.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_tunnel_ew.glb", Vector3(x, 0.0, 6.0), 0.0, Vector3.ONE)
	_add_cutaway_south_wall(Vector3(4.0, 0.0, 9.8), Vector3(38.0, 0.55, 1.0))
	# Low cutaway south curbs flanking the Cistern doorway so HD-2D camera has 100% unobstructed view!
	_add_cutaway_south_wall(Vector3(-7.0, 0.0, 2.2), Vector3(8.0, 0.55, 1.0))
	_add_cutaway_south_wall(Vector3(7.0, 0.0, 2.2), Vector3(8.0, 0.55, 1.0))

	_spawn_valve(Vector3(-5.5, 0.0, 3.6), "valve_plaza", "广场喷泉下方的地气总阀", 0.0)
	_add_torch(Vector3(-8.0, 2.4, 3.0), Color(1.0, 0.68, 0.30))
	_add_torch(Vector3(8.0, 2.4, 3.0), Color(0.32, 0.90, 1.0))

	# =========================================================================
	# D. NEW CENTRAL COLLAPSED CISTERN HALL & REFUGE (X: -11..+11, Z: -14..+2)
	# =========================================================================
	_add_stone_wall(Vector3(-11.5, 1.8, -6.0), Vector3(1.2, 3.6, 17.0))
	_add_stone_wall(Vector3(11.5, 1.8, -6.0), Vector3(1.2, 3.6, 17.0))
	# North wall split at X=0 connecting straight up into the North Crypt!
	_add_stone_wall(Vector3(-6.5, 1.8, -14.5), Vector3(9.0, 3.6, 1.2))
	_add_stone_wall(Vector3(6.5, 1.8, -14.5), Vector3(9.0, 3.6, 1.2))
	# Walkable wooden planks bridging across the glowing underground cistern pool
	HD2DSceneHelper.add_ground_slab(self, "CisternWalkwayW", Vector3(3.2, 0.22, 14.0), Vector3(-6.8, 0.06, -6.2), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "CisternWalkwayE", Vector3(3.2, 0.22, 14.0), Vector3(6.8, 0.06, -6.2), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "CisternBridgeMid", Vector3(15.0, 0.22, 2.8), Vector3(0.0, 0.08, -1.8), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.add_ground_slab(self, "CisternBridgeN", Vector3(15.0, 0.22, 2.8), Vector3(0.0, 0.08, -11.5), "res://assets/textures/wood_planks.png", 0.5, true)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/pilgrim_tent.glb", Vector3(-8.2, 0.0, -7.8), 85.0, Vector3(0.82, 0.82, 0.82), Vector3(2.2, 1.8, 2.0))
	_add_torch(Vector3(-6.8, 2.2, -5.0), Color(1.0, 0.64, 0.28))
	_add_torch(Vector3(7.2, 2.2, -9.0), Color(0.40, 0.88, 1.0))

	# Underground NPC 2: Escaped White Stone Quarry Miner "老霍克"
	_spawn_npc(Vector3(-6.6, 0.12, -5.4), "老霍克", 1, [], "res://assets/sprites/npcs_fringe.png", _on_hawk_talk)
	# Underground NPC 3: Canal Orphan "小雀" (Toby's friend who sells Rusty Crowbar!)
	_spawn_npc(Vector3(6.8, 0.12, -9.8), "小雀", 2, [], "res://assets/sprites/npcs_fringe.png", _on_sparrow_talk)

	# =========================================================================
	# E. South-East Mill Sluice & NEW EAST BYPASS GALLERY (X: +20..+36, Z: -22..+10)
	# =========================================================================
	_add_cutaway_south_wall(Vector3(28.0, 0.0, 10.2), Vector3(17.0, 0.55, 1.2))
	_add_stone_wall(Vector3(36.5, 1.8, -6.0), Vector3(1.2, 3.6, 33.0))
	_add_stone_wall(Vector3(25.5, 1.8, -7.0), Vector3(1.2, 3.6, 18.0))
	_add_stone_wall(Vector3(31.0, 1.8, -22.8), Vector3(12.0, 3.6, 1.2))
	_spawn_valve(Vector3(23.5, 0.0, 3.5), "valve_mill", "磨坊水车泄压阀", 0.0)
	_spawn_hatch(Vector3(35.6, 0.0, 6.2), "village", "mill_sluice", "爬出磨坊暗闸", "res://assets/models/wall_ladder.glb", -90.0)
	_add_torch(Vector3(22.0, 2.4, 2.8), Color(1.0, 0.72, 0.34))
	_add_torch(Vector3(34.2, 2.4, -5.0), Color(1.0, 0.70, 0.34))
	_add_torch(Vector3(34.2, 2.4, -15.0), Color(0.38, 0.90, 1.0))

	# Underground NPC 4: Corrupt Tax Clerk "瘦子皮特" (Day) OR Old Orin checking valves (Night)!
	if GameManager.is_night:
		_spawn_npc(Vector3(30.5, 0.08, -7.2), "老奥林", 0, [], "res://assets/sprites/npcs.png", _on_orin_sewer_talk)
	else:
		_spawn_npc(Vector3(30.5, 0.08, -7.2), "瘦子皮特", 1, [], "res://assets/sprites/npcs_church.png", _on_pete_talk)

	# =========================================================================
	# F. Under-River North-South Vaulted Passage -> Graveyard Dry Well Shaft
	# =========================================================================
	for z in [0.0, -6.0, -12.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_tunnel_straight.glb", Vector3(-20.0, 0.0, z), 0.0, Vector3.ONE)
	_add_stone_wall(Vector3(-24.2, 1.8, -6.0), Vector3(1.2, 3.6, 26.0))
	_add_stone_wall(Vector3(-15.8, 1.8, -4.5), Vector3(1.2, 3.6, 14.0))
	_add_torch(Vector3(-22.8, 2.4, -3.0), Color(0.35, 0.92, 1.0))
	_add_torch(Vector3(-22.8, 2.4, -10.5), Color(1.0, 0.70, 0.32))

	_add_stone_wall(Vector3(-20.0, 1.8, -24.5), Vector3(10.0, 3.6, 1.2))
	_spawn_hatch(Vector3(-23.4, 0.0, -15.5), "village", "graveyard_well", "爬出墓园枯井", "res://assets/models/wall_ladder.glb", 90.0)

	# =========================================================================
	# G. North Crypt & Sealed Ossuary Corridor (Z = -20, X = -18..+18)
	# =========================================================================
	for x in [-12.0, -6.0, 0.0, 6.0]:
		HD2DSceneHelper.spawn_glb(self, "res://assets/models/sewer_tunnel_ew.glb", Vector3(x, 0.0, -20.0), 0.0, Vector3.ONE)
	_add_cutaway_south_wall(Vector3(-8.5, 0.0, -16.0), Vector3(14.0, 0.55, 1.0))
	_add_cutaway_south_wall(Vector3(7.5, 0.0, -16.0), Vector3(11.0, 0.55, 1.0))
	_add_stone_wall(Vector3(-3.0, 1.8, -24.0), Vector3(26.0, 3.6, 1.0))

	_spawn_clue(Vector3(-8.0, 0.05, -22.2), "ossuary_wall", "砌死的旧砖墙", [
		"砖缝里长出不少灰白色的硬壳，墙角丢着几把沾满干石灰的旧铁铲。",
		"从塌开的一道砖缝往里细数，里面叠着整整六具穿北境护矿队钢蓝战袍的骸骨——账册上说三年前调下来的是七个人，第七个人去哪了？"
	], Color(0.45, 0.96, 1.0))
	_spawn_valve(Vector3(-1.0, 0.0, -22.2), "valve_sanctum", "古坛主地气阀", 0.0)
	_add_torch(Vector3(-8.0, 2.4, -22.8), Color(0.32, 0.92, 1.0))

	# One-Way Iron Portcullis Gate (opens from East side OR with Sparrow's Rusty Crowbar!)
	var gate := WorldInteractable.new()
	gate.position = Vector3(8.5, 0.0, -20.0)
	gate.add_to_group("interactables")
	add_child(gate)
	gate.setup_shortcut_gate("sewer_cellar_gate", "修道院酒窖铁栅门", 8.8, 90.0)

	# =========================================================================
	# H. North-East Murder Wine Cellar (X: +10..+24, Z: -29..-16)
	# =========================================================================
	_add_stone_wall(Vector3(17.5, 1.8, -29.5), Vector3(16.0, 3.6, 1.2))
	_add_cutaway_south_wall(Vector3(17.5, 0.0, -15.5), Vector3(15.0, 0.55, 1.2))
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(17.5, 0.0, -27.2), 0.0, Vector3.ONE)
	HD2DSceneHelper.spawn_glb(self, "res://assets/models/wine_barrel_rack.glb", Vector3(12.5, 0.0, -27.2), 180.0, Vector3.ONE)
	_add_torch(Vector3(15.5, 2.5, -28.0), Color(1.0, 0.65, 0.28))

	_spawn_clue(Vector3(16.2, 0.05, -24.2), "murder_barrel", "翻倒的红酒桶", [], Color(0.98, 0.45, 0.42), _on_murder_barrel)
	_spawn_hatch(Vector3(23.5, 0.0, -26.5), "village", "priory_cellar", "爬回修道院院落", "res://assets/models/wall_ladder.glb", -90.0)

	# =========================================================================
	# 2. UNDERGROUND GUARDIANS & ATMOSPHERE
	# =========================================================================
	var wolf := CorruptedEnemy.new()
	wolf.setup(CorruptedEnemy.EnemyType.STALKER, Vector3(-20.0, 0.3, -5.5))
	add_child(wolf)

	var knight := CorruptedEnemy.new()
	knight.setup(CorruptedEnemy.EnemyType.SENTINEL, Vector3(-4.0, 0.3, -20.0))
	add_child(knight)

	var east_stalker := CorruptedEnemy.new()
	east_stalker.setup(CorruptedEnemy.EnemyType.STALKER, Vector3(31.0, 0.3, -15.5))
	add_child(east_stalker)

	HD2DSceneHelper.add_fireflies(self, Vector3(0.0, 1.8, -4.0), Vector3(36.0, 2.0, 26.0), Color(0.38, 0.94, 1.0), 95)

	# =========================================================================
	# 3. SPAWN PLAYER AT EXACT ENTRY HATCH
	# =========================================================================
	var spawn_pos := Vector3(-19.5, 0.35, 13.8)
	match spawn_id:
		"tavern_cellar":
			spawn_pos = Vector3(-19.5, 0.35, 13.8)
		"mill_sluice":
			spawn_pos = Vector3(31.8, 0.35, 6.2)
		"graveyard_well":
			spawn_pos = Vector3(-19.5, 0.35, -14.8)
		"priory_cellar":
			spawn_pos = Vector3(16.5, 0.35, -20.5)
		"plaza_valve":
			spawn_pos = Vector3(0.0, 0.35, 6.0)
		"watchtower_dungeon":
			spawn_pos = Vector3(-38.0, 0.35, 14.2)
		"cistern":
			spawn_pos = Vector3(0.0, 0.35, -1.8)

	player.global_position = spawn_pos
	player.velocity = Vector3.ZERO
	cam.set_target(player)
	AudioManager.play_bgm("bgm_sewer")


# =============================================================================
# UNDERGROUND NPC INTERACTIONS & QUESTS
# =============================================================================
func _on_buck_talk() -> void:
	var cb_buy_hp := func():
		if GameManager.spend_silver(12):
			GameManager.add_item("herb_salve", 1)
			GameManager.start_dialogue("瘸腿巴克", ["拿好，比上面阿格尼丝草屋卖得还新鲜。"])
	var cb_buy_sp := func():
		if GameManager.spend_silver(15):
			GameManager.add_item("lime_tonic", 1)
			GameManager.start_dialogue("瘸腿巴克", ["清毒散，钻北边那堆灰白砖渣前记得喝一口。"])
	var cb_intel := func():
		GameManager.start_quest("smuggler_oil", "暗渠走私单", "side", "瘸腿巴克",
			"巴克说下游灰水渡口科林铺子发往修道院的硝油已经有十一年账根，最近教区里有人想把空油桶全灭了口。",
			"查清十一年硝油底账，拆穿天谴栽赃")
		GameManager.start_dialogue("瘸腿巴克", [
			"别拿那种眼神盯我。我在这地下盐窖倒腾药草和硝油好几年了，上面大人物谁手脚干净？",
			"科林铺子卖给修道院的夜光硝油，十一年前我就帮着搬过桶。真要是硝油招来的天谴，早八年前就该出事了，哪会等到三年前才死人？"
		])
	GameManager.start_dialogue_with_choices("瘸腿巴克", [
		"稀客啊，居然有人摸到西边盐窖来了。要买点补给，还是打听水路上的风声？"
	], [
		{"label": "买止血草药膏  12 银币", "disabled": GameManager.silver_coins < 12, "callback": cb_buy_hp},
		{"label": "买阿格尼丝清毒散  15 银币", "disabled": GameManager.silver_coins < 15, "callback": cb_buy_sp},
		{"label": "打听灰水渡口硝油船的事", "callback": cb_intel},
		{"label": "先逛逛", "callback": Callable()}
	])


func _on_hawk_talk() -> void:
	GameManager.start_quest("quarry_fugitive", "矿坑逃兵的口信", "main", "老霍克",
		"躲在地下旧蓄水大厅的老矿工霍克是从上游白石矿场逃出来的。他胳膊上长着灰白硬痂，手里藏着一块刚从矿场深坑带出来的白蚀矿渣样本。",
		"证明河谷淤泥与上游矿场同源的关键物证")
	if not GameManager.world_flags.get("hawk_sample_got", false):
		GameManager.world_flags["hawk_sample_got"] = true
		GameManager.record_clue("quarry_ore_sample", "白石矿场白蚀矿渣样本")
		GameManager.update_quest("quarry_fugitive", "从老霍克手里拿到了白石矿场深坑的白蚀矿渣样本，和暗渠砖缝里的灰白硬壳一模一样。", "completed")
		GameManager.start_dialogue("老霍克", [
			"（他剧烈咳嗽两声，把缠着烂布的胳膊往火堆边缩了缩）别靠太近，我身上这石癣不传人，就是看着吓人。",
			"我是从西山白石矿场逃出来的。五年前矿监逼着往下挖穿了老银洞，渗出这堆白粉，全拿抽水机排进了灰水河。这一包是我拼命带出来的矿渣，你拿去跟这暗渠壁上的白痂比一比，一模一样。"
		])
	else:
		GameManager.start_dialogue("老霍克", [
			"我在这蓄水池底下烤火挺好，至少矿场那帮打手找不到这儿。你要是真能去白石矿场，帮我瞧瞧老监工哈尔是不是把塌方活口关在工具窑里了。"
		])


func _on_sparrow_talk() -> void:
	if GameManager.world_flags.get("has_crowbar", false):
		GameManager.start_dialogue("小雀", [
			"撬棍拿去用吧。托比这两天不敢在钟楼呆了，天黑了总钻河东老太婆屋后的干草垛。"
		])
		return
	var cb_buy := func():
		if GameManager.spend_silver(10):
			GameManager.world_flags["has_crowbar"] = true
			GameManager.shortcuts_unlocked["sewer_cellar_gate"] = true
			GameManager.toast_requested.emit("拿到生锈撬棍，可直接撬开北侧酒窖铁栅门")
			GameManager.start_dialogue("小雀", ["嘿嘿，成交！北边那道铁栅门插销早锈松了，拿这根撬棍从西边一别就开。"])
	var cb_toby := func():
		GameManager.start_dialogue("小雀", ["托比怕穿黑袍的大人。白天还敢在钟楼底下蹭热饭，一到天黑或者听见风声，就溜去河东草屋后面躲着。"])
	GameManager.start_dialogue_with_choices("小雀", [
		"嘘，小声点。我在暗渠缝里捡到根挺顺手的铁撬棍，能别开北边通往修道院酒窖那道锈铁门。十枚银币卖给你，干不干？"
	], [
		{"label": "花 10 银币买下生锈撬棍", "disabled": GameManager.silver_coins < 10, "callback": cb_buy},
		{"label": "打听托比的下落", "callback": cb_toby},
		{"label": "不用了", "callback": Callable()}
	])


func _on_pete_talk() -> void:
	GameManager.start_quest("moldy_grain", "发霉的救济麦", "side", "瘦子皮特",
		"教区抄税吏瘦子皮特白天偷偷钻进磨坊暗闸清点格雷格藏起来的假麦账本。",
		"拿到掺灰假账，坐实磨坊主把矿渣石膏掺进穷人黑麦")
	if GameManager.world_flags.get("mill_ledger_got", false):
		GameManager.start_dialogue("瘦子皮特", ["账页都给你了，求你别跟格雷格说是我漏出去的……"])
		return
	var cb_intimidate := func():
		GameManager.world_flags["mill_ledger_got"] = true
		GameManager.record_clue("mill_fake_ledger", "磨坊掺灰假账残页")
		GameManager.update_quest("moldy_grain", "在地下东廊截住瘦子皮特，逼他交出了格雷格收购矿场废石膏粉的暗账残页。", "completed")
		GameManager.start_dialogue("瘦子皮特", ["别动手别动手！这页账单你拿走，上面写着格雷格去年从上游矿场废渣堆拉了十二车白石膏粉，全掺进救济黑麦里了！"])
	var cb_bribe := func():
		if GameManager.spend_silver(15):
			GameManager.world_flags["mill_ledger_got"] = true
			GameManager.record_clue("mill_fake_ledger", "磨坊掺灰假账残页")
			GameManager.update_quest("moldy_grain", "花 15 银币从瘦子皮特手里买下了磨坊掺灰暗账残页。", "completed")
			GameManager.start_dialogue("瘦子皮特", ["爽快，拿着这页账单赶紧走，别让格雷格撞见。"])
	GameManager.start_dialogue_with_choices("瘦子皮特", [
		"谁？！吓我一跳……我只是奉命来查水车暗闸的湿气，手里这本册子跟你没关系！"
	], [
		{"label": "压住他逼出怀里的磨坊暗账", "callback": cb_intimidate},
		{"label": "塞 15 银币买下账页", "disabled": GameManager.silver_coins < 15, "callback": cb_bribe},
		{"label": "懒得理他", "callback": Callable()}
	])


func _on_orin_sewer_talk() -> void:
	GameManager.start_dialogue("老奥林", [
		"半夜这水闸压得咯吱响，再拖几天东廊墙砖都得崩。你顺着这条东廊往北能直接绕去修道院酒窖外侧，省得硬碰北边那具锈甲死兵。"
	])


func _create_sewer_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.30, 0.36)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_strength = 0.85
	env.glow_bloom = 0.20
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.06, 0.14, 0.18)
	env.fog_density = 0.014
	we.environment = env
	add_child(we)

	var dir := DirectionalLight3D.new()
	dir.rotation_degrees = Vector3(-55.0, 20.0, 0.0)
	dir.light_color = Color(0.50, 0.72, 0.82)
	dir.light_energy = 0.45
	add_child(dir)


func _add_stone_wall(pos: Vector3, sz: Vector3) -> void:
	HD2DSceneHelper.add_ground_slab(self, "SewerWall", sz, pos, "res://assets/textures/stone_brick.png", 0.42, true)


func _add_cutaway_south_wall(pos: Vector3, sz: Vector3) -> void:
	HD2DSceneHelper.add_ground_slab(self, "SewerSouthCurb", Vector3(sz.x, sz.y, sz.z), Vector3(pos.x, sz.y * 0.5, pos.z), "res://assets/textures/stone_brick.png", 0.42, false)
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


func _spawn_npc(pos: Vector3, npc_name: String, frame_idx: int, lines: Array[String], sheet_path: String, cb: Callable = Callable()) -> void:
	var n := WorldInteractable.new()
	n.position = pos
	n.add_to_group("interactables")
	add_child(n)
	n.setup_npc(npc_name, frame_idx, lines, sheet_path, cb)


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
	GameManager.start_quest("martha_cup", "酒馆里的残酒银杯", "main", "酒馆暗窖",
		"玛莎在柜台暗格里藏着案发夜马提亚喝过的银边酒杯。白昼可找她交易，深夜可趁打烊从暗窖摸走。",
		"查清马提亚真实死因的关键物证")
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
		GameManager.start_dialogue_with_choices("酒馆地板透气铁栅", [
			"楼上已经打烊熄灯，玛莎正在后屋算账，柜台底下那块松动的木板刚好伸手够得到。"
		], [
			{"label": "趁夜撬开暗板，悄悄摸走残酒银杯", "callback": cb_steal},
			{"label": "先不动手", "callback": cb_wait}
		])
	else:
		GameManager.start_dialogue("酒馆地板透气铁栅", [
			"贴近头顶铁栅，楼上格雷格压低声音和玛莎争执的动静漏了下来。",
			"格雷格：那点苦艾安神草顶多让人睡到天亮，谁知道他半夜会死在修道院酒窖里！",
			"玛莎：少跟我喊，那只银边酒杯我还锁在柜台暗格里。白天人多不好动手，想偷走得等深夜打烊再来。"
		])


func _on_murder_barrel() -> void:
	GameManager.start_quest_by_id("priory_cellar", true)
	GameManager.advance_world_stage(2)
	GameManager.record_clue("murder_cufflink", "酒窖桶缝里的旧守备队黄铜袖扣")
	GameManager.update_quest("priory_cellar", "勘查翻倒红酒桶、旧守备队黄铜袖扣与沾白灰的运酒暗门，四条调查线正式汇聚。", "completed")
	if GameManager.has_quest("pov_vael"):
		GameManager.update_quest("pov_vael", "找回掉在酒桶缝里的黄铜袖扣，并发现了直通石桥北坡的白灰鞋印。", "completed")
	GameManager.start_dialogue("翻倒的红酒桶", [
		"酒桶边上留着暗红酒渍，酒桶缝里卡着一枚旧守备队黄铜袖扣。",
		"酒窖正门确实从外面反锁着，东边酒架后头有道沾着白灰鞋印的运酒暗门，直通石桥北坡。"
	])


func _process(delta: float) -> void:
	_time += delta
	for i in range(_torch_lights.size()):
		var l := _torch_lights[i]
		if is_instance_valid(l):
			l.light_energy = 3.4 + sin(_time * 5.0 + float(i) * 1.9) * 0.35
