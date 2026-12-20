class_name MissionSystem
extends RefCounted
## Data-driven mission engine. Mission definitions live in
## res://data/missions/missions.json; this class tracks progress, objectives,
## rewards and persistence. Scales to hundreds of missions without new code.

var active: Dictionary = {}      # mission_id -> {"objectives": {id: {progress, done}}, "optional": {...}}
var completed: Array = []
var failed: Array = []
var _connected: bool = false


func setup() -> void:
	if _connected:
		return
	_connected = true
	Events.item_added.connect(_on_item_added)
	Events.item_removed.connect(_on_item_removed)
	Events.npc_talked.connect(_on_npc_talked)
	Events.location_visited.connect(_on_location_visited)
	Events.fish_caught.connect(_on_fish_caught)
	Events.crop_planted.connect(_on_crop_planted)
	Events.crop_watered.connect(_on_crop_watered)
	Events.crop_harvested.connect(_on_crop_harvested)
	Events.item_crafted.connect(_on_item_crafted)
	Events.item_sold.connect(_on_item_sold)
	Events.item_bought.connect(_on_item_bought)
	Events.vehicle_entered.connect(_on_vehicle_entered)
	Events.animal_observed.connect(_on_animal_observed)
	Events.building_placed.connect(_on_building_placed)


func reset() -> void:
	active.clear()
	completed.clear()
	failed.clear()
	if not _connected:
		setup()


func can_accept(mission_id: String) -> bool:
	if not DataDB.missions.has(mission_id):
		return false
	var m: Dictionary = DataDB.get_mission(mission_id)
	if active.has(mission_id):
		return false
	if completed.has(mission_id) and not bool(m.get("repeatable", false)):
		return false
	for pre in m.get("prerequisites", []):
		if not completed.has(str(pre)):
			return false
	return true


func start_mission(mission_id: String, silent: bool = false) -> bool:
	if not can_accept(mission_id):
		return false
	var m: Dictionary = DataDB.get_mission(mission_id)
	var state: Dictionary = {"objectives": {}, "optional": {}}
	for obj in m.get("objectives", []):
		state["objectives"][str(obj.get("id", ""))] = {"progress": 0, "done": false}
	for obj in m.get("optional_objectives", []):
		state["optional"][str(obj.get("id", ""))] = {"progress": 0, "done": false}
	active[mission_id] = state

	for grant in m.get("start_items", []):
		var item_id: String = str(grant.get("item", ""))
		if item_id != "" and not GameState.inventory.has_item(item_id, 1):
			GameState.add_item(item_id, int(grant.get("count", 1)))

	if not silent:
		Events.notify.emit("New objective: " + str(m.get("title", mission_id)))
	Events.mission_started.emit(mission_id)
	refresh_inventory_objectives()
	_check_completion(mission_id, true)
	return true


func refresh_inventory_objectives() -> void:
	for mission_id in active.keys():
		var m: Dictionary = DataDB.get_mission(mission_id)
		var st: Dictionary = active[mission_id]
		for obj in m.get("objectives", []):
			if str(obj.get("type", "")) != "collect_item":
				continue
			var oid: String = str(obj.get("id", ""))
			var target: String = str(obj.get("target", ""))
			var need: int = int(obj.get("count", 1))
			var have: int = GameState.inventory.count_item(target)
			var ostate: Dictionary = st["objectives"].get(oid, {"progress": 0, "done": false})
			if not bool(ostate.get("done", false)):
				ostate["progress"] = min(have, need)
				ostate["done"] = int(ostate["progress"]) >= need
				st["objectives"][oid] = ostate
				Events.mission_updated.emit(mission_id)
		_check_completion(mission_id, true)


func _bump(mission_id: String, otype: String, target: String, amount: int = 1, optional: bool = false) -> void:
	if not active.has(mission_id):
		return
	var m: Dictionary = DataDB.get_mission(mission_id)
	var st: Dictionary = active[mission_id]
	var list_key: String = "optional" if optional else "objectives"
	var source_list: Array = m.get("optional_objectives", []) if optional else m.get("objectives", [])
	var changed: bool = false
	for obj in source_list:
		if str(obj.get("type", "")) != otype:
			continue
		var obj_target: String = str(obj.get("target", "any"))
		if obj_target != "any" and obj_target != target:
			continue
		var oid: String = str(obj.get("id", ""))
		var need: int = int(obj.get("count", 1))
		var ostate: Dictionary = st[list_key].get(oid, {"progress": 0, "done": false})
		if bool(ostate.get("done", false)):
			continue
		ostate["progress"] = min(int(ostate.get("progress", 0)) + amount, need)
		ostate["done"] = int(ostate["progress"]) >= need
		st[list_key][oid] = ostate
		changed = true
	if changed:
		Events.mission_updated.emit(mission_id)
		_check_completion(mission_id)


func _bump_all(otype: String, target: String, amount: int = 1) -> void:
	for mission_id in active.keys():
		_bump(mission_id, otype, target, amount, false)


func _on_item_added(_item_id: String, _count: int) -> void:
	refresh_inventory_objectives()


func _on_item_removed(_item_id: String, _count: int) -> void:
	pass


func _on_npc_talked(npc_id: String) -> void:
	for mission_id in active.keys():
		_bump(mission_id, "talk_npc", npc_id, 1, false)
		_process_deliveries(mission_id, npc_id)
	refresh_inventory_objectives()


func _process_deliveries(mission_id: String, npc_id: String) -> void:
	if not active.has(mission_id):
		return
	var m: Dictionary = DataDB.get_mission(mission_id)
	var st: Dictionary = active[mission_id]
	for obj in m.get("objectives", []):
		if str(obj.get("type", "")) != "deliver_item":
			continue
		if str(obj.get("target", "")) != npc_id:
			continue
		var oid: String = str(obj.get("id", ""))
		var ostate: Dictionary = st["objectives"].get(oid, {"progress": 0, "done": false})
		if bool(ostate.get("done", false)):
			continue
		var need: int = int(obj.get("count", 1))
		var remaining: int = need - int(ostate.get("progress", 0))
		var item_id: String = str(obj.get("item", ""))
		var available: int = GameState.inventory.count_item(item_id)
		var take: int = min(remaining, available)
		if take > 0:
			GameState.remove_item(item_id, take)
			ostate["progress"] = int(ostate.get("progress", 0)) + take
			ostate["done"] = int(ostate["progress"]) >= need
			st["objectives"][oid] = ostate
			Events.mission_updated.emit(mission_id)
			if bool(ostate["done"]):
				Events.notify.emit("Delivered " + DataDB.get_item_name(item_id) + " to " + str(DataDB.get_npc(npc_id).get("name", npc_id)))
	_check_completion(mission_id)


func _on_location_visited(location_id: String) -> void:
	_bump_all("visit_location", location_id, 1)


func _on_fish_caught(fish_id: String) -> void:
	for mission_id in active.keys():
		_bump(mission_id, "catch_fish", fish_id, 1, false)
		_bump(mission_id, "catch_fish", "any", 1, false)


func _on_crop_planted(crop_id: String) -> void:
	_bump_all("plant_crop", crop_id, 1)


func _on_crop_watered(crop_id: String) -> void:
	_bump_all("water_crop", crop_id, 1)


func _on_crop_harvested(crop_id: String) -> void:
	_bump_all("harvest_crop", crop_id, 1)


func _on_item_crafted(item_id: String) -> void:
	_bump_all("craft_item", item_id, 1)


func _on_item_sold(item_id: String, count: int) -> void:
	for mission_id in active.keys():
		_bump(mission_id, "sell_item", item_id, count, false)
		_bump(mission_id, "sell_item", "any", count, false)


func _on_item_bought(item_id: String, count: int) -> void:
	for mission_id in active.keys():
		_bump(mission_id, "buy_item", item_id, count, false)
		_bump(mission_id, "buy_item", "any", count, false)


func _on_vehicle_entered(vehicle_id: String, category: String) -> void:
	for mission_id in active.keys():
		_bump(mission_id, "enter_vehicle", vehicle_id, 1, false)
		_bump(mission_id, "enter_vehicle", category, 1, false)
		_bump(mission_id, "enter_vehicle", "any", 1, false)


func _on_animal_observed(animal_id: String) -> void:
	_bump_all("observe_animal", animal_id, 1)


func _on_building_placed(item_id: String) -> void:
	for mission_id in active.keys():
		_bump(mission_id, "place_building", item_id, 1, false)
		_bump(mission_id, "place_building", "any", 1, false)


func _check_completion(mission_id: String, silent: bool = false) -> void:
	if not active.has(mission_id):
		return
	var m: Dictionary = DataDB.get_mission(mission_id)
	var st: Dictionary = active[mission_id]
	for obj in m.get("objectives", []):
		var oid: String = str(obj.get("id", ""))
		var ostate: Dictionary = st["objectives"].get(oid, {"progress": 0, "done": false})
		if not bool(ostate.get("done", false)):
			return
	complete_mission(mission_id)


func complete_mission(mission_id: String) -> void:
	if not active.has(mission_id):
		return
	var m: Dictionary = DataDB.get_mission(mission_id)
	active.erase(mission_id)
	if not completed.has(mission_id):
		completed.append(mission_id)
	_grant_rewards(m)
	Events.notify.emit("Mission complete: " + str(m.get("title", mission_id)))
	Events.mission_completed.emit(mission_id)
	_auto_start_chain()


func _grant_rewards(m: Dictionary) -> void:
	var rewards: Dictionary = m.get("rewards", {})
	var money_reward: int = int(rewards.get("money", 0))
	if money_reward > 0:
		GameState.add_money(money_reward, true)
	for reward_item in rewards.get("items", []):
		GameState.add_item(str(reward_item.get("item", "")), int(reward_item.get("count", 1)))
	var rel: Dictionary = rewards.get("relationship", {})
	for npc_id in rel.keys():
		GameState.add_relationship(str(npc_id), int(rel[npc_id]))


func _auto_start_chain() -> void:
	var changed: bool = true
	var guard: int = 0
	while changed and guard < 20:
		changed = false
		guard += 1
		for m in DataDB.mission_list:
			var mid: String = str(m.get("id", ""))
			if active.has(mid) or completed.has(mid):
				continue
			var is_auto: bool = bool(m.get("auto_start", false))
			var is_hidden: bool = bool(m.get("hidden", false))
			if not is_auto and not is_hidden:
				continue
			if can_accept(mid):
				if start_mission(mid):
					changed = true


func available_for_npc(npc_id: String) -> Array:
	var out: Array = []
	for m in DataDB.mission_list:
		if str(m.get("giver", "")) != npc_id:
			continue
		if bool(m.get("hidden", false)):
			continue
		var mid: String = str(m.get("id", ""))
		if can_accept(mid):
			out.append(m)
	return out


func get_objective_state(mission_id: String, obj_id: String, optional: bool = false) -> Dictionary:
	if not active.has(mission_id):
		return {}
	var st: Dictionary = active[mission_id]
	var key: String = "optional" if optional else "objectives"
	return st[key].get(obj_id, {})


func get_tracker_text(mission_id: String) -> String:
	var m: Dictionary = DataDB.get_mission(mission_id)
	if m.is_empty():
		return ""
	if not active.has(mission_id):
		return str(m.get("title", mission_id))
	var st: Dictionary = active[mission_id]
	var lines: Array = [str(m.get("title", mission_id))]
	for obj in m.get("objectives", []):
		var oid: String = str(obj.get("id", ""))
		var ostate: Dictionary = st["objectives"].get(oid, {"progress": 0, "done": false})
		var mark: String = "[x]" if bool(ostate.get("done", false)) else "[ ]"
		var desc: String = str(obj.get("description", oid))
		if int(obj.get("count", 1)) > 1:
			desc = desc + " (" + str(int(ostate.get("progress", 0))) + "/" + str(int(obj.get("count", 1))) + ")"
		lines.append(mark + " " + desc)
	return "\n".join(lines)


func serialize() -> Dictionary:
	return {"active": active.duplicate(true), "completed": completed.duplicate(), "failed": failed.duplicate()}


func deserialize(data: Variant) -> void:
	active.clear()
	completed.clear()
	failed.clear()
	if not (data is Dictionary):
		return
	var act: Variant = data.get("active", {})
	if act is Dictionary:
		for mission_id in act.keys():
			var st_in: Variant = act[mission_id]
			if not (st_in is Dictionary):
				continue
			var st_out: Dictionary = {"objectives": {}, "optional": {}}
			for key in ["objectives", "optional"]:
				var inner: Variant = st_in.get(key, {})
				if inner is Dictionary:
					for oid in inner.keys():
						var os: Variant = inner[oid]
						if os is Dictionary:
							st_out[key][str(oid)] = {"progress": int(os.get("progress", 0)), "done": bool(os.get("done", false))}
			active[str(mission_id)] = st_out
	for c in data.get("completed", []):
		completed.append(str(c))
	for f in data.get("failed", []):
		failed.append(str(f))
