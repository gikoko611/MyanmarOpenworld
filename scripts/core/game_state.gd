extends Node
## Persistent game state (autoload "GameState").
## Owns inventory, stats, wallet, missions, world state and save/load.

const SAVE_VERSION := 1
const SETTINGS_PATH := "user://settings.json"
const DAY_LENGTH_SECONDS := 960.0
const MAX_STAT := 100.0

var inventory: Inventory
var missions: MissionSystem
var money: int = 50
var stats: Dictionary = {"health": 100.0, "stamina": 100.0, "hunger": 80.0, "thirst": 80.0}
var relationships: Dictionary = {}
var flags: Dictionary = {}
var discovered_locations: Array = []
var day: int = 1
var hour: float = 8.0
var weather: String = "sunny"
var world_seed: int = 20260214
var player_pos: Array = [0.0, 0.0, 6.0]
var player_yaw: float = 0.0
var camera_mode: String = "third"
var quality: String = "low"
var sensitivity: float = 1.0
var show_touch: bool = true
var farm_plots: Dictionary = {}
var buildings: Array = []
var vehicle_state: Dictionary = {}
var shop_stock: Dictionary = {}
var collected_stats: Dictionary = {}
var play_time: float = 0.0
var in_game: bool = false
var paused: bool = false
var current_region: String = "green_valley"

var _time_emit_accum: float = 0.0
var _autosave_accum: float = 0.0
var _stat_accum: float = 0.0
var _input_ready: bool = false


func _ready() -> void:
	setup_input_map()
	inventory = Inventory.new(30)
	missions = MissionSystem.new()
	missions.setup()
	WorldInfo.configure(world_seed)
	load_settings()


func setup_input_map() -> void:
	if _input_ready:
		return
	_input_ready = true
	var actions: Dictionary = {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"crouch": [KEY_C],
		"interact": [KEY_E],
		"action": [KEY_F],
		"camera_toggle": [KEY_V],
		"pause": [KEY_ESCAPE],
		"inventory": [KEY_I, KEY_TAB],
		"map": [KEY_M],
		"craft": [KEY_B],
		"brake": [KEY_CTRL],
		"emote": [KEY_Q]
	}
	for action in actions.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in actions[action]:
			var ev: InputEventKey = InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)


func reset_new_game() -> void:
	world_seed = 20260214
	WorldInfo.configure(world_seed)
	inventory = Inventory.new(30)
	money = 50
	stats = {"health": 100.0, "stamina": 100.0, "hunger": 80.0, "thirst": 80.0}
	relationships = {}
	flags = {}
	discovered_locations = []
	day = 1
	hour = 8.0
	weather = "sunny"
	camera_mode = "third"
	farm_plots = {}
	buildings = []
	vehicle_state = {}
	shop_stock = {}
	collected_stats = {}
	play_time = 0.0
	current_region = "green_valley"
	var sp: Vector2 = WorldInfo.spawn_point
	player_pos = [sp.x, WorldInfo.get_height(sp.x, sp.y) + 1.0, sp.y]
	player_yaw = 0.0

	if missions == null:
		missions = MissionSystem.new()
		missions.setup()
	else:
		missions.reset()
	if not missions.completed.has("main_01_homecoming") and not missions.active.has("main_01_homecoming"):
		missions.start_mission("main_01_homecoming")

	# Starting kit for the journey.
	add_item("water_bottle", 1)
	add_item("rice_ball", 2)
	add_item("bamboo", 1)
	add_item("wood", 2)
	add_item("rice_seed", 2)
	add_item("campfire_kit", 1)
	_init_vehicle_defaults()
	Events.notify.emit("Welcome to Kyauktan Village")
	in_game = true


func _init_vehicle_defaults() -> void:
	for v in DataDB.vehicle_list:
		var vid: String = str(v.get("id", ""))
		if vid == "":
			continue
		vehicle_state[vid] = {
			"fuel": float(v.get("fuel_capacity", 0)),
			"damage": 0.0,
			"owned": bool(v.get("owned_by_default", false))
		}


func ensure_vehicle_state() -> void:
	for v in DataDB.vehicle_list:
		var vid: String = str(v.get("id", ""))
		if not vehicle_state.has(vid):
			vehicle_state[vid] = {
				"fuel": float(v.get("fuel_capacity", 0)),
				"damage": 0.0,
				"owned": bool(v.get("owned_by_default", false))
			}


func _process(delta: float) -> void:
	if not in_game or paused:
		return
	play_time += delta
	var prev_hour: float = hour
	hour += delta * (24.0 / DAY_LENGTH_SECONDS)
	if hour >= 24.0:
		hour -= 24.0
		day += 1
		_on_new_day()
	_time_emit_accum += delta
	if _time_emit_accum >= 1.0:
		_time_emit_accum = 0.0
		Events.time_changed.emit(hour, day)

	_stat_accum += delta
	if _stat_accum >= 1.0:
		_stat_accum = 0.0
		var drain_scale: float = 1.4 if weather == "sunny" else 1.0
		change_stat("hunger", -0.05 * 1.0)
		change_stat("thirst", -0.06 * drain_scale)
		if float(stats["hunger"]) <= 0.0 or float(stats["thirst"]) <= 0.0:
			change_stat("health", -0.4)
		if float(stats["health"]) <= 0.0:
			_handle_collapse()

	_autosave_accum += delta
	if _autosave_accum >= 120.0:
		_autosave_accum = 0.0
		save_game(1)


func _on_new_day() -> void:
	Events.notify.emit("A new day dawns in the frontier - Day " + str(day))


func _handle_collapse() -> void:
	Events.notify.emit("You collapsed from exhaustion... and woke at the village.")
	stats["health"] = 50.0
	stats["hunger"] = 40.0
	stats["thirst"] = 40.0
	var sp: Vector2 = WorldInfo.spawn_point
	player_pos = [sp.x, WorldInfo.get_height(sp.x, sp.y) + 1.0, sp.y]
	Events.stats_changed.emit()


func add_item(item_id: String, count: int) -> int:
	var added: int = inventory.add_item(item_id, count)
	if added > 0:
		collected_stats[item_id] = int(collected_stats.get(item_id, 0)) + added
		Events.item_added.emit(item_id, added)
		Events.inventory_changed.emit()
		missions.refresh_inventory_objectives()
	return added


func remove_item(item_id: String, count: int) -> int:
	var removed: int = inventory.remove_item(item_id, count)
	if removed > 0:
		Events.item_removed.emit(item_id, removed)
		Events.inventory_changed.emit()
	return removed


func count_item(item_id: String) -> int:
	return inventory.count_item(item_id)


func has_item(item_id: String, count: int = 1) -> bool:
	return inventory.has_item(item_id, count)


func add_money(amount: int, earned: bool = false) -> void:
	money += amount
	if money < 0:
		money = 0
	Events.money_changed.emit(money)
	if earned and amount > 0:
		Events.money_earned.emit(amount)


func spend_money(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false
	money -= amount
	Events.money_changed.emit(money)
	return true


func change_stat(stat_name: String, delta: float) -> void:
	if not stats.has(stat_name):
		return
	var value: float = float(stats[stat_name]) + delta
	stats[stat_name] = clamp(value, 0.0, MAX_STAT)
	Events.stats_changed.emit()


func get_stat(stat_name: String) -> float:
	return float(stats.get(stat_name, 0.0))


func consume_item(item_id: String) -> bool:
	var it: Dictionary = DataDB.get_item(item_id)
	if it.is_empty() or not inventory.has_item(item_id, 1):
		return false
	var food: Dictionary = it.get("food", {})
	var category: String = str(it.get("category", ""))
	if food.is_empty() and category != "food" and category != "medicine":
		return false
	remove_item(item_id, 1)
	change_stat("hunger", float(food.get("hunger", 0)))
	change_stat("thirst", float(food.get("thirst", 0)))
	change_stat("health", float(food.get("health", 0)))
	Events.notify.emit("Used: " + str(it.get("name", item_id)))
	return true


func add_relationship(npc_id: String, amount: int) -> void:
	relationships[npc_id] = int(relationships.get(npc_id, 0)) + amount


func get_relationship(npc_id: String) -> int:
	return int(relationships.get(npc_id, 0))


func discover_location(location_id: String) -> bool:
	if discovered_locations.has(location_id):
		return false
	discovered_locations.append(location_id)
	var loc: Dictionary = DataDB.get_location(location_id)
	if not loc.is_empty():
		Events.notify.emit("Discovered: " + str(loc.get("name", location_id)))
	return true


func get_storage_for_building(uid: String) -> Dictionary:
	for b in buildings:
		if str(b.get("uid", "")) == uid:
			if not b.has("storage"):
				b["storage"] = {}
			return b["storage"]
	return {}


func save_game(slot: int = 1) -> bool:
	var reg: Dictionary = DataDB.get_region(WorldInfo.get_region_id_at(float(player_pos[0]), float(player_pos[2])))
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"world_seed": world_seed,
		"play_time": play_time,
		"day": day,
		"hour": hour,
		"weather": weather,
		"money": money,
		"stats": stats,
		"inventory": inventory.serialize(),
		"missions": missions.serialize(),
		"relationships": relationships,
		"flags": flags,
		"discovered_locations": discovered_locations,
		"player_pos": player_pos,
		"player_yaw": player_yaw,
		"camera_mode": camera_mode,
		"farm_plots": farm_plots,
		"buildings": buildings,
		"vehicle_state": vehicle_state,
		"shop_stock": shop_stock,
		"collected_stats": collected_stats,
		"region_name": str(reg.get("name", "Green Valley"))
	}
	var ok: bool = SaveSystem.save_slot(slot, data)
	if ok:
		Events.saved.emit(slot)
		Events.notify.emit("Game saved (Slot " + str(slot) + ")")
	else:
		Events.notify.emit("Save failed!")
	return ok


func load_game(slot: int = 1) -> bool:
	var data: Dictionary = SaveSystem.load_slot(slot)
	if data.is_empty():
		return false
	world_seed = int(data.get("world_seed", 20260214))
	WorldInfo.configure(world_seed)
	play_time = float(data.get("play_time", 0.0))
	day = int(data.get("day", 1))
	hour = float(data.get("hour", 8.0))
	weather = str(data.get("weather", "sunny"))
	money = int(data.get("money", 50))
	var st: Variant = data.get("stats", {})
	if st is Dictionary:
		stats = {
			"health": clamp(float(st.get("health", 100.0)), 0.0, MAX_STAT),
			"stamina": clamp(float(st.get("stamina", 100.0)), 0.0, MAX_STAT),
			"hunger": clamp(float(st.get("hunger", 80.0)), 0.0, MAX_STAT),
			"thirst": clamp(float(st.get("thirst", 80.0)), 0.0, MAX_STAT)
		}
	inventory.deserialize(data.get("inventory", []))
	missions.deserialize(data.get("missions", {}))
	relationships = {}
	var rel: Variant = data.get("relationships", {})
	if rel is Dictionary:
		for k in rel.keys():
			relationships[str(k)] = int(rel[k])
	flags = data.get("flags", {}) if data.get("flags", {}) is Dictionary else {}
	discovered_locations = []
	for loc in data.get("discovered_locations", []):
		discovered_locations.append(str(loc))
	var pp: Variant = data.get("player_pos", [0.0, 0.0, 6.0])
	if pp is Array and pp.size() >= 3:
		player_pos = [float(pp[0]), float(pp[1]), float(pp[2])]
	player_yaw = float(data.get("player_yaw", 0.0))
	camera_mode = str(data.get("camera_mode", "third"))
	farm_plots = data.get("farm_plots", {}) if data.get("farm_plots", {}) is Dictionary else {}
	buildings = []
	for b in data.get("buildings", []):
		if b is Dictionary:
			buildings.append(b)
	vehicle_state = data.get("vehicle_state", {}) if data.get("vehicle_state", {}) is Dictionary else {}
	shop_stock = data.get("shop_stock", {}) if data.get("shop_stock", {}) is Dictionary else {}
	collected_stats = data.get("collected_stats", {}) if data.get("collected_stats", {}) is Dictionary else {}
	ensure_vehicle_state()
	in_game = true
	Events.game_loaded.emit()
	Events.notify.emit("Game loaded (Slot " + str(slot) + ")")
	return true


func save_settings() -> void:
	var data: Dictionary = {"quality": quality, "sensitivity": sensitivity, "show_touch": show_touch}
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		quality = str(parsed.get("quality", "low"))
		sensitivity = float(parsed.get("sensitivity", 1.0))
		show_touch = bool(parsed.get("show_touch", true))
