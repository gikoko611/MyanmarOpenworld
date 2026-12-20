class_name FarmingSystem
extends RefCounted
## Farming: tilled soil, planting, watering, growth stages, harvesting.
## Plot state is persisted in GameState.farm_plots.

const GROWTH_SECONDS := 45.0
const DEFAULT_PLOT_COUNT := 8
const FARM_CENTER := Vector2(-34, 18)


func ensure_default_plots() -> void:
	if not GameState.farm_plots.is_empty():
		return
	for i in range(DEFAULT_PLOT_COUNT):
		var gx: int = i % 4
		var gz: int = int(i / 4)
		var px: float = FARM_CENTER.x - 8.0 + float(gx) * 4.0
		var pz: float = FARM_CENTER.y + 10.0 + float(gz) * 4.0
		var pid: String = "plot_" + str(i)
		GameState.farm_plots[pid] = {
			"id": pid, "x": px, "z": pz, "tilled": false,
			"crop": "", "growth": 0.0, "watered": false, "ready": false
		}


func get_plots() -> Array:
	ensure_default_plots()
	return GameState.farm_plots.values()


func get_plot(plot_id: String) -> Dictionary:
	return GameState.farm_plots.get(plot_id, {})


func get_plot_position(plot_id: String) -> Vector3:
	var plot: Dictionary = get_plot(plot_id)
	if plot.is_empty():
		return Vector3.ZERO
	var x: float = float(plot.get("x", 0))
	var z: float = float(plot.get("z", 0))
	return Vector3(x, WorldInfo.get_height(x, z), z)


func _pick_seed() -> String:
	for seed_id in ["rice_seed", "vegetable_seed"]:
		if GameState.inventory.has_item(seed_id, 1):
			return seed_id
	return ""


func interact_plot(plot_id: String) -> String:
	## Returns a short feedback message (also emits mission events).
	ensure_default_plots()
	if not GameState.farm_plots.has(plot_id):
		return "No plot here."
	var plot: Dictionary = GameState.farm_plots[plot_id]
	if bool(plot.get("ready", false)):
		var crop_id: String = str(plot.get("crop", "rice"))
		var item_id: String = "rice" if crop_id == "rice" else ("vegetable" if crop_id == "vegetable" else "tea_leaf")
		GameState.add_item(item_id, 2)
		plot["ready"] = false
		plot["crop"] = ""
		plot["growth"] = 0.0
		plot["watered"] = false
		plot["tilled"] = true
		Events.crop_harvested.emit(crop_id)
		var msg: String = "Harvested " + DataDB.get_item_name(item_id) + " x2"
		Events.notify.emit(msg)
		return msg

	if str(plot.get("crop", "")) == "":
		if not bool(plot.get("tilled", false)):
			if not GameState.inventory.has_item("hoe", 1):
				return "You need a hoe to prepare the soil."
			plot["tilled"] = true
			Events.notify.emit("Soil prepared")
			return "Soil prepared"
		var seed_id: String = _pick_seed()
		if seed_id == "":
			return "You need seeds to plant."
		GameState.remove_item(seed_id, 1)
		var seed_data: Dictionary = DataDB.get_item(seed_id)
		var crop_id: String = str(seed_data.get("seed_crop", "rice"))
		plot["crop"] = crop_id
		plot["growth"] = 0.0
		plot["watered"] = false
		plot["ready"] = false
		Events.crop_planted.emit(crop_id)
		Events.notify.emit("Planted " + crop_id)
		return "Planted " + crop_id

	if not bool(plot.get("watered", false)):
		if not GameState.inventory.has_item("watering_can", 1):
			return "You need a watering can."
		plot["watered"] = true
		Events.crop_watered.emit(str(plot.get("crop", "")))
		Events.notify.emit("Crops watered")
		return "Crops watered"

	return "Crops are growing..."


func update(delta: float, raining: bool = false) -> void:
	for pid in GameState.farm_plots.keys():
		var plot: Dictionary = GameState.farm_plots[pid]
		if str(plot.get("crop", "")) == "" or bool(plot.get("ready", false)):
			continue
		if not bool(plot.get("watered", false)) and not raining:
			continue
		var rate: float = 100.0 / GROWTH_SECONDS
		if raining:
			rate *= 0.8
		plot["growth"] = min(100.0, float(plot.get("growth", 0.0)) + delta * rate)
		if float(plot["growth"]) >= 100.0:
			plot["ready"] = true


func get_stage(plot: Dictionary) -> int:
	if bool(plot.get("ready", false)):
		return 3
	var g: float = float(plot.get("growth", 0.0))
	if g >= 66.0:
		return 2
	if g >= 33.0:
		return 1
	if str(plot.get("crop", "")) != "":
		return 0
	return -1


func find_nearest_plot(pos: Vector3, max_dist: float = 3.0) -> String:
	ensure_default_plots()
	var best_id: String = ""
	var best_d: float = max_dist
	for pid in GameState.farm_plots.keys():
		var plot: Dictionary = GameState.farm_plots[pid]
		var dx: float = float(plot.get("x", 0)) - pos.x
		var dz: float = float(plot.get("z", 0)) - pos.z
		var d: float = sqrt(dx * dx + dz * dz)
		if d < best_d:
			best_d = d
			best_id = pid
	return best_id
