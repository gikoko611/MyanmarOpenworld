extends Node
## Automated gameplay test suite. Run headless:
##   godot --headless --path . res://tests/run_tests.tscn
## Exits with code 0 when all checks pass, 1 otherwise.

var passed: int = 0
var failed: int = 0
var failures: Array = []
var _events_log: Array = []


func _ready() -> void:
	print("=== MYANMAR OPEN WORLD - TEST SUITE ===")
	var tests: Array = [
		"test_data_validation",
		"test_scripts_load",
		"test_inventory_stacking",
		"test_item_pickup_and_mission",
		"test_farming_mission_chain",
		"test_economy",
		"test_crafting",
		"test_fishing",
		"test_building",
		"test_save_load_and_recovery",
		"test_world_regions_and_chunks",
		"test_npc_activation",
		"test_vehicle_interactions",
		"test_mission_content_requirements",
		"test_earn_money_objective"
	]
	for t in tests:
		var fail_before: int = failed
		call(t)
		if failed == fail_before:
			print("PASS  " + str(t))
		else:
			print("FAIL  " + str(t))
	print("=== TEST SUMMARY: " + str(passed) + " passed, " + str(failed) + " failed ===")
	for f in failures:
		printerr("  - " + str(f))
	await get_tree().process_frame
	get_tree().quit(1 if failed > 0 else 0)


func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		failures.append(message)
		printerr("  ASSERT FAILED: " + message)


func _complete_main_01() -> void:
	GameState.add_item("bamboo", 4)
	Events.npc_talked.emit("u_ba")
	Events.location_visited.emit("player_farm")


func test_data_validation() -> void:
	var errors: Array = DataDB.validate_data()
	check(errors.is_empty(), "Data validation errors: " + str(errors))
	check(DataDB.items.size() >= 30, "Expected 30+ items, got " + str(DataDB.items.size()))
	check(DataDB.mission_list.size() >= 5, "Expected 5+ missions, got " + str(DataDB.mission_list.size()))
	check(DataDB.npc_list.size() >= 8, "Expected 8+ NPCs, got " + str(DataDB.npc_list.size()))
	check(DataDB.region_list.size() == 8, "Expected 8 regions, got " + str(DataDB.region_list.size()))
	check(DataDB.animal_list.size() >= 10, "Expected 10+ animals, got " + str(DataDB.animal_list.size()))
	check(DataDB.vehicle_list.size() >= 8, "Expected 8+ vehicle types, got " + str(DataDB.vehicle_list.size()))


func _scan_scripts(dir_path: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if dir.current_is_dir():
			if not fname.begins_with("."):
				_scan_scripts(dir_path.path_join(fname))
		elif fname.ends_with(".gd"):
			var full_path: String = dir_path.path_join(fname)
			var res: Variant = load(full_path)
			check(res != null and res.can_instantiate(), "GDScript loads cleanly: " + full_path)
		fname = dir.get_next()
	dir.list_dir_end()


func test_scripts_load() -> void:
	_scan_scripts("res://scripts")
	var main_scene: Variant = load("res://scenes/main/Main.tscn")
	check(main_scene != null, "Main.tscn loads")
	var player_scene: Variant = load("res://scenes/player/Player.tscn")
	check(player_scene != null, "Player.tscn loads")


func test_inventory_stacking() -> void:
	var inv: Inventory = Inventory.new(30)
	check(inv.add_item("rice", 25) == 25, "Add 25 rice")
	check(inv.stacks.size() == 1, "25 rice uses one stack")
	check(inv.add_item("rice", 10) == 10, "Add 10 more rice")
	check(inv.stacks.size() == 2, "Rice overflows into second stack (stack size 30)")
	check(inv.count_item("rice") == 35, "Total rice is 35")
	check(inv.remove_item("rice", 20) == 20, "Remove 20 rice")
	check(inv.count_item("rice") == 15, "Remaining rice is 15")
	check(inv.remove_item("rice", 100) == 15, "Removing more than owned returns owned count")
	check(inv.count_item("rice") == 0, "Rice is empty after removing all")
	var small: Inventory = Inventory.new(1)
	check(small.add_item("wood", 20) == 20, "Fill one stack")
	check(small.add_item("stone", 1) == 0, "Full inventory rejects new stacks")
	check(small.add_item("wood", 5) == 0, "Full inventory rejects overflow")


func test_item_pickup_and_mission() -> void:
	GameState.reset_new_game()
	check(GameState.missions.active.has("main_01_homecoming"), "Homecoming mission auto-starts")
	check(GameState.inventory.count_item("bamboo") == 1, "Start kit contains bamboo")
	GameState.add_item("bamboo", 4)
	var gather: Dictionary = GameState.missions.get_objective_state("main_01_homecoming", "gather_bamboo")
	check(bool(gather.get("done", false)), "Collect objective completes at 5 bamboo")
	check(not GameState.missions.completed.has("main_01_homecoming"), "Mission not complete before talking/visiting")
	Events.npc_talked.emit("u_ba")
	Events.location_visited.emit("player_farm")
	check(GameState.missions.completed.has("main_01_homecoming"), "Homecoming completes after talk + visit")
	check(GameState.money == 150, "Money reward applied (expected 150, got " + str(GameState.money) + ")")
	check(GameState.inventory.has_item("hoe", 1), "Reward hoe received")
	check(GameState.missions.can_accept("main_02_first_harvest"), "Next main mission unlocked")


func test_farming_mission_chain() -> void:
	GameState.reset_new_game()
	_complete_main_01()
	check(GameState.missions.start_mission("main_02_first_harvest"), "Accept First Harvest")
	Events.npc_talked.emit("daw_hla")
	var farming: FarmingSystem = FarmingSystem.new()
	farming.ensure_default_plots()
	var plot_ids: Array = GameState.farm_plots.keys()
	check(plot_ids.size() >= 2, "Farm has plots")
	for i in range(2):
		var pid: String = str(plot_ids[i])
		farming.interact_plot(pid)
		var plant_msg: String = farming.interact_plot(pid)
		check(plant_msg.begins_with("Planted"), "Plot " + pid + " planted: " + plant_msg)
		farming.interact_plot(pid)
		var plot: Dictionary = farming.get_plot(pid)
		check(bool(plot.get("watered", false)), "Plot " + pid + " watered")
		check(not bool(plot.get("ready", false)), "Plot " + pid + " not ready immediately")
	farming.update(60.0, false)
	for i in range(2):
		var pid2: String = str(plot_ids[i])
		check(bool(farming.get_plot(pid2).get("ready", false)), "Plot " + pid2 + " ripe after growth")
		farming.interact_plot(pid2)
	check(GameState.missions.completed.has("main_02_first_harvest"), "First Harvest mission completes")
	check(GameState.inventory.count_item("rice") >= 4, "Harvested rice added to inventory")
	check(GameState.inventory.has_item("watering_can", 1), "Watering can available during mission")


func test_economy() -> void:
	GameState.reset_new_game()
	check(GameState.money == 50, "Starting money is 50")
	var stock_before: int = Economy.get_stock_count("aye_general", "water_bottle")
	check(Economy.buy("aye_general", "water_bottle", 1), "Buy water bottle")
	check(GameState.money == 40, "Money deducted after purchase")
	check(GameState.inventory.count_item("water_bottle") == 2, "Water bottle added")
	check(Economy.get_stock_count("aye_general", "water_bottle") == stock_before - 1, "Shop stock decreased")
	var rice_before: int = GameState.inventory.count_item("rice_ball")
	check(Economy.sell("aye_general", "rice_ball", 1), "Sell rice ball")
	check(GameState.money == 70, "Money added after sale (got " + str(GameState.money) + ")")
	check(GameState.inventory.count_item("rice_ball") == rice_before - 1, "Sold item removed")
	check(not Economy.can_buy("aye_general", "tire", 1), "Cannot buy unaffordable item")
	check(not Economy.sell("aye_general", "grandfather_journal", 1), "Quest item has no sell price")


func test_crafting() -> void:
	GameState.reset_new_game()
	GameState.add_item("wood", 4)
	GameState.add_item("cloth", 2)
	GameState.add_item("iron_scrap", 4)
	var wood_before: int = GameState.inventory.count_item("wood")
	check(Crafting.craft("craft_boat_repair_kit", false), "Craft boat repair kit")
	check(GameState.inventory.has_item("boat_repair_kit", 1), "Boat repair kit in inventory")
	check(GameState.inventory.count_item("wood") == wood_before - 2, "Craft inputs consumed")
	GameState.add_item("rice", 1)
	var rice_balls_before: int = GameState.inventory.count_item("rice_ball")
	check(not Crafting.craft("craft_rice_ball", false), "Campfire recipe blocked without campfire")
	check(Crafting.craft("craft_rice_ball", true), "Campfire recipe works at campfire")
	check(GameState.inventory.count_item("rice_ball") == rice_balls_before + 2, "Cooked rice balls added")
	check(not Crafting.craft("craft_fishing_rod", true), "Missing materials cannot craft")


func test_fishing() -> void:
	GameState.reset_new_game()
	GameState.add_item("fishing_rod", 1)
	GameState.add_item("fishing_bait", 2)
	var fs: FishingSystem = FishingSystem.new()
	var pos: Vector3 = WorldInfo.get_location_pos("river_dock")
	var check_res: Dictionary = fs.can_fish_at(pos)
	check(bool(check_res.get("ok", false)), "Can fish at river dock: " + str(check_res.get("message", "")))
	var bait_before: int = GameState.inventory.count_item("fishing_bait")
	var fish: String = fs.catch_fish(pos)
	check(fish in ["rohu_fish", "catfish", "carp"], "Caught a valid fish: " + fish)
	check(GameState.inventory.count_item(fish) == 1, "Fish added to inventory")
	check(GameState.inventory.count_item("fishing_bait") == bait_before - 1, "Bait consumed")
	var far_pos: Vector3 = Vector3(20, WorldInfo.get_height(20, 20), 20)
	var land_fs: FishingSystem = FishingSystem.new()
	var far_check: Dictionary = land_fs.can_fish_at(far_pos)
	check(not bool(far_check.get("ok", false)), "Cannot fish on dry village ground")


func test_building() -> void:
	GameState.reset_new_game()
	check(GameState.inventory.has_item("campfire_kit", 1), "Start kit includes campfire kit")
	check(BuildingSystem.is_placeable("campfire_kit"), "Campfire is placeable")
	check(BuildingSystem.place("campfire_kit", Vector3(-20, 0, 20), 0.0), "Place campfire on village ground")
	check(GameState.buildings.size() == 1, "Building persisted in state")
	check(not GameState.inventory.has_item("campfire_kit", 1), "Placed building consumed from inventory")
	var water_pos: Vector3 = Vector3(-320, 0, 170)
	check(WorldInfo.is_water(water_pos.x, water_pos.z), "Lake test point is water")
	check(WorldInfo.is_water(-59, 8), "River boat spawn point is water")
	check(not bool(BuildingSystem.can_place("chest", water_pos).get("ok", false)), "Cannot build on water")
	check(not bool(BuildingSystem.can_place("campfire_kit", Vector3(-20, 0, 20)).get("ok", false)), "Cannot build on another structure")
	GameState.add_item("chest", 1)
	check(BuildingSystem.place("chest", Vector3(-16, 0, 20), 0.0), "Place chest away from campfire")
	check(GameState.buildings.size() == 2, "Two buildings saved")


func test_save_load_and_recovery() -> void:
	GameState.reset_new_game()
	GameState.add_item("bamboo", 3)
	GameState.add_money(25)
	GameState.flags["test_flag"] = "abc"
	GameState.day = 4
	GameState.hour = 13.5
	check(GameState.save_game(2), "Save slot 2 succeeds")
	GameState.remove_item("bamboo", 100)
	GameState.spend_money(60)
	GameState.flags["test_flag"] = "changed"
	GameState.day = 9
	check(GameState.load_game(2), "Load slot 2 succeeds")
	check(GameState.inventory.count_item("bamboo") == 4, "Inventory restored (bamboo 4)")
	check(GameState.money == 75, "Money restored (75)")
	check(str(GameState.flags.get("test_flag", "")) == "abc", "Flags restored")
	check(GameState.day == 4, "Day restored")
	check(abs(GameState.hour - 13.5) < 0.01, "Hour restored")
	check(GameState.missions.active.has("main_01_homecoming"), "Mission state restored")

	# Corrupted save recovery via .bak.
	SaveSystem.delete_slot(3)
	GameState.money = 777
	check(GameState.save_game(3), "Save slot 3 first write")
	GameState.money = 888
	check(GameState.save_game(3), "Save slot 3 second write creates backup")
	var f: FileAccess = FileAccess.open(SaveSystem.slot_path(3), FileAccess.WRITE)
	if f != null:
		f.store_string("{ this is not valid json !!!")
		f.close()
	var recovered: Dictionary = SaveSystem.load_slot(3)
	check(not recovered.is_empty(), "Corrupted save recovered from backup")
	check(int(recovered.get("money", 0)) == 777, "Backup holds previous good data (777)")
	SaveSystem.delete_slot(2)
	SaveSystem.delete_slot(3)


func test_world_regions_and_chunks() -> void:
	WorldInfo.configure(20260214)
	check(WorldInfo.get_region_id_at(0, 0) == "green_valley", "Spawn is in Green Valley")
	check(WorldInfo.get_region_id_at(240, 150) == "golden_fields", "Golden Fields center detected")
	check(WorldInfo.get_region_id_at(-330, -230) == "misty_mountains", "Misty Mountains center detected")
	check(WorldInfo.get_region_id_at(380, 350) == "wild_frontier", "Wild Frontier center detected")
	var village_h: float = WorldInfo.get_height(0, 0)
	var mountain_h: float = WorldInfo.get_height(-330, -230)
	check(abs(mountain_h - village_h) > 2.0, "Terrain is not one flat plane (mountains higher)")
	check(WorldInfo.get_height(-56, 10) < WorldInfo.water_level, "River channel is below water level")
	check(WorldInfo.is_in_bounds(0, 0), "Origin in bounds")
	check(not WorldInfo.is_in_bounds(99999, 0), "Far point out of bounds")

	var cm: ChunkManager = ChunkManager.new()
	add_child(cm)
	cm.update_now(Vector3(0, WorldInfo.get_height(0, 0), 0))
	var expected: int = (ChunkManager.VIEW_RADIUS * 2 + 1) * (ChunkManager.VIEW_RADIUS * 2 + 1)
	check(cm.chunks.size() == expected, "Chunk streaming loads expected count (" + str(cm.chunks.size()) + "/" + str(expected) + ")")
	var center_chunk: Variant = cm.chunks.get(Vector2i(0, 0))
	check(center_chunk != null, "Center chunk exists")
	cm.update_now(Vector3(64 * 3, 0, 0))
	check(cm.chunks.size() == expected, "Chunk count stays bounded after moving")
	check(not cm.chunks.has(Vector2i(-2, 0)), "Far chunk unloaded after moving")
	cm.clear_all()
	cm.queue_free()


func test_npc_activation() -> void:
	GameState.reset_new_game()
	GameState.hour = 10.0
	var npc: NPC = NPC.new()
	add_child(npc)
	var dummy: Node3D = Node3D.new()
	add_child(dummy)
	npc.setup(DataDB.get_npc("u_ba"), dummy)
	check(npc.current_schedule_slot().get("activity", "") == "greeting_villagers", "U Ba follows daily schedule")
	npc.set_active(true)
	check(npc.visible, "NPC visible when active")
	var trust_before: int = GameState.get_relationship("u_ba")
	npc.interact()
	check(GameState.get_relationship("u_ba") == trust_before + 1, "Talking raises relationship")
	npc.set_active(false)
	check(not npc.visible, "NPC hidden when inactive")
	npc.queue_free()
	dummy.queue_free()


func test_vehicle_interactions() -> void:
	GameState.reset_new_game()
	var player: Player = Player.new()
	add_child(player)
	var vehicle: Vehicle = Vehicle.new()
	add_child(vehicle)
	vehicle.setup(DataDB.get_vehicle("bicycle"))
	check(vehicle.global_position.distance_to(Vector3(12, WorldInfo.get_height(12, -6), -6)) < 1.0, "Bicycle spawns at village spawn point")
	var entered_log: Array = []
	Events.vehicle_entered.connect(func(vid, cat): entered_log.append([vid, cat]))
	vehicle.enter(player)
	check(player.current_vehicle == vehicle, "Player enters vehicle")
	check(not entered_log.is_empty(), "Vehicle entered event emitted")
	check(vehicle.driver == player, "Vehicle has driver")
	vehicle.exit()
	check(player.current_vehicle == null, "Player exits vehicle")
	check(vehicle.driver == null, "Vehicle has no driver after exit")
	# Fuel logic on a fuel vehicle.
	vehicle.setup(DataDB.get_vehicle("motorcycle"))
	check(vehicle.fuel_capacity > 0.0, "Motorcycle has fuel capacity")
	check(GameState.vehicle_state.has("motorcycle"), "Vehicle ownership persisted")
	player.queue_free()
	vehicle.queue_free()


func test_mission_content_requirements() -> void:
	check(DataDB.mission_list.size() >= 5, "At least five missions available")
	var seen_ids: Dictionary = {}
	var categories: Dictionary = {}
	for m in DataDB.mission_list:
		var mid: String = str(m.get("id", ""))
		check(not seen_ids.has(mid), "Unique mission id: " + mid)
		seen_ids[mid] = true
		categories[str(m.get("category", ""))] = true
		check(str(m.get("title", "")) != "", "Mission has title: " + mid)
		check(str(m.get("description", "")) != "", "Mission has description: " + mid)
		check(not m.get("objectives", []).is_empty(), "Mission has objectives: " + mid)
		check(m.has("rewards"), "Mission has rewards: " + mid)
		for obj in m.get("objectives", []):
			check(int(obj.get("count", 1)) >= 1, "Objective has positive count in " + mid)
	check(categories.size() >= 4, "Missions span multiple categories")
	check(DataDB.mission_list.size() >= 5, "Five complete playable missions present")


func test_earn_money_objective() -> void:
	GameState.reset_new_game()
	GameState.missions.completed.append("main_04_market_day")
	check(GameState.missions.start_mission("side_market_trade_route"), "Accept Market Trade Route mission")
	check(GameState.missions.active.has("side_market_trade_route"), "Trade mission is active")
	GameState.add_money(400, true)
	var earn_state: Dictionary = GameState.missions.get_objective_state("side_market_trade_route", "earn_400")
	check(bool(earn_state.get("done", false)), "Earn money objective completes at 400 earned")
	check(not GameState.missions.completed.has("side_market_trade_route"), "Mission waits for sell objective")
	GameState.add_item("rice", 5)
	for i in range(5):
		Economy.sell("aye_general", "rice", 1)
	check(GameState.missions.completed.has("side_market_trade_route"), "Trade mission completes after selling 5 goods")
	check(DataDB.mission_list.size() == 20, "Twenty missions available (got " + str(DataDB.mission_list.size()) + ")")
