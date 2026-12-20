extends Node
## Data database (autoload "DataDB").
## Loads all JSON content from res://data and exposes lookups + validation.

var items: Dictionary = {}
var recipes: Dictionary = {}
var regions: Dictionary = {}
var region_list: Array = []
var locations: Dictionary = {}
var missions: Dictionary = {}
var mission_list: Array = []
var npcs: Dictionary = {}
var npc_list: Array = []
var animals: Dictionary = {}
var animal_list: Array = []
var vehicles: Dictionary = {}
var vehicle_list: Array = []
var shops: Dictionary = {}
var world: Dictionary = {}
var load_errors: Array = []


func _ready() -> void:
	reload()


func reload() -> void:
	load_errors.clear()
	items.clear()
	recipes.clear()
	regions.clear()
	region_list.clear()
	locations.clear()
	missions.clear()
	mission_list.clear()
	npcs.clear()
	npc_list.clear()
	animals.clear()
	animal_list.clear()
	vehicles.clear()
	vehicle_list.clear()
	shops.clear()
	world.clear()

	var items_data: Variant = _load_json("res://data/items/items.json")
	if items_data is Dictionary:
		for entry in items_data.get("items", []):
			if entry is Dictionary and entry.has("id"):
				items[entry["id"]] = entry

	var recipes_data: Variant = _load_json("res://data/recipes/recipes.json")
	if recipes_data is Dictionary:
		for entry in recipes_data.get("recipes", []):
			if entry is Dictionary and entry.has("id"):
				recipes[entry["id"]] = entry

	var regions_data: Variant = _load_json("res://data/regions/regions.json")
	if regions_data is Dictionary:
		world = regions_data
		for entry in regions_data.get("regions", []):
			if entry is Dictionary and entry.has("id"):
				regions[entry["id"]] = entry
				region_list.append(entry)
				for loc in entry.get("locations", []):
					if loc is Dictionary and loc.has("id"):
						var copy: Dictionary = loc.duplicate(true)
						copy["region"] = entry["id"]
						copy["region_name"] = entry.get("name", entry["id"])
						locations[loc["id"]] = copy

	var missions_data: Variant = _load_json("res://data/missions/missions.json")
	if missions_data is Dictionary:
		for entry in missions_data.get("missions", []):
			if entry is Dictionary and entry.has("id"):
				missions[entry["id"]] = entry
				mission_list.append(entry)

	var npcs_data: Variant = _load_json("res://data/npc/npcs.json")
	if npcs_data is Dictionary:
		for entry in npcs_data.get("npcs", []):
			if entry is Dictionary and entry.has("id"):
				npcs[entry["id"]] = entry
				npc_list.append(entry)
				if entry.get("shop") != null and entry["shop"] is Dictionary:
					var shop: Dictionary = entry["shop"].duplicate(true)
					shop["npc_id"] = entry["id"]
					shops[shop.get("id", entry["id"] + "_shop")] = shop

	var animals_data: Variant = _load_json("res://data/animals/animals.json")
	if animals_data is Dictionary:
		for entry in animals_data.get("animals", []):
			if entry is Dictionary and entry.has("id"):
				animals[entry["id"]] = entry
				animal_list.append(entry)

	var vehicles_data: Variant = _load_json("res://data/vehicles/vehicles.json")
	if vehicles_data is Dictionary:
		for entry in vehicles_data.get("vehicles", []):
			if entry is Dictionary and entry.has("id"):
				vehicles[entry["id"]] = entry
				vehicle_list.append(entry)


func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		load_errors.append("Missing data file: " + path)
		return null
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		load_errors.append("Invalid JSON: " + path)
		return null
	return parsed


func get_item(id: String) -> Dictionary:
	return items.get(id, {})


func get_item_name(id: String) -> String:
	var it: Dictionary = items.get(id, {})
	return str(it.get("name", id))


func get_stack_size(id: String) -> int:
	var it: Dictionary = items.get(id, {})
	return int(it.get("stack_size", 1))


func get_item_price(id: String) -> int:
	var it: Dictionary = items.get(id, {})
	return int(it.get("base_price", 1))


func item_exists(id: String) -> bool:
	return items.has(id)


func get_mission(id: String) -> Dictionary:
	return missions.get(id, {})


func get_npc(id: String) -> Dictionary:
	return npcs.get(id, {})


func get_animal(id: String) -> Dictionary:
	return animals.get(id, {})


func get_vehicle(id: String) -> Dictionary:
	return vehicles.get(id, {})


func get_recipe(id: String) -> Dictionary:
	return recipes.get(id, {})


func get_region(id: String) -> Dictionary:
	return regions.get(id, {})


func get_location(id: String) -> Dictionary:
	return locations.get(id, {})


func get_shop(id: String) -> Dictionary:
	return shops.get(id, {})


func validate_data() -> Array:
	## Static content validation (also mirrored by tools/validate_data.py).
	var errors: Array = []
	errors.append_array(load_errors)

	var seen_missions: Dictionary = {}
	for m in mission_list:
		var mid: String = str(m.get("id", ""))
		if mid == "":
			errors.append("Mission without id")
		if seen_missions.has(mid):
			errors.append("Duplicate mission id: " + mid)
		seen_missions[mid] = true
		if str(m.get("title", "")) == "":
			errors.append("Mission missing title: " + mid)
		if not m.has("objectives") or m["objectives"].is_empty():
			errors.append("Mission has no objectives: " + mid)
		for pre in m.get("prerequisites", []):
			if not missions.has(pre):
				errors.append("Mission " + mid + " has unknown prerequisite: " + str(pre))
		for obj in m.get("objectives", []):
			errors.append_array(_validate_objective(mid, obj))
		for obj in m.get("optional_objectives", []):
			errors.append_array(_validate_objective(mid, obj))
		var rewards: Dictionary = m.get("rewards", {})
		for reward_item in rewards.get("items", []):
			if not items.has(reward_item.get("item", "")):
				errors.append("Mission " + mid + " rewards unknown item: " + str(reward_item.get("item", "")))
		var giver: Variant = m.get("giver")
		if giver != null and not npcs.has(giver):
			errors.append("Mission " + mid + " has unknown giver: " + str(giver))

	for r in recipes.values():
		for inp in r.get("inputs", []):
			if not items.has(inp.get("item", "")):
				errors.append("Recipe " + str(r.get("id", "?")) + " input unknown item: " + str(inp.get("item", "")))
		for outp in r.get("outputs", []):
			if not items.has(outp.get("item", "")):
				errors.append("Recipe " + str(r.get("id", "?")) + " output unknown item: " + str(outp.get("item", "")))

	for n in npc_list:
		var nid: String = str(n.get("id", ""))
		if str(n.get("name", "")) == "":
			errors.append("NPC missing name: " + nid)
		for q in n.get("quests", []):
			if not missions.has(q):
				errors.append("NPC " + nid + " references unknown mission: " + str(q))
		var shop: Variant = n.get("shop")
		if shop != null and shop is Dictionary:
			for s in shop.get("items", []):
				if not items.has(s.get("item", "")):
					errors.append("Shop " + str(shop.get("id", nid)) + " sells unknown item: " + str(s.get("item", "")))

	for a in animal_list:
		for h in a.get("habitats", []):
			if not regions.has(h.get("region", "")):
				errors.append("Animal " + str(a.get("id", "?")) + " habitat unknown region: " + str(h.get("region", "")))

	for v in vehicle_list:
		if str(v.get("name", "")) == "":
			errors.append("Vehicle missing name: " + str(v.get("id", "?")))

	for reg in region_list:
		for loc in reg.get("locations", []):
			if str(loc.get("id", "")) == "":
				errors.append("Region " + str(reg.get("id", "?")) + " location missing id")

	if not locations.has("kyauktan_village"):
		errors.append("Required starting location kyauktan_village missing")
	return errors


func _validate_objective(mission_id: String, obj: Variant) -> Array:
	var errors: Array = []
	if not (obj is Dictionary):
		return ["Mission " + mission_id + " has non-dictionary objective"]
	var otype: String = str(obj.get("type", ""))
	var target: String = str(obj.get("target", ""))
	var valid_types: Array = ["talk_npc", "collect_item", "deliver_item", "visit_location", "catch_fish", "plant_crop", "water_crop", "harvest_crop", "craft_item", "sell_item", "buy_item", "enter_vehicle", "observe_animal", "place_building", "earn_money"]
	if not valid_types.has(otype):
		errors.append("Mission " + mission_id + " has unknown objective type: " + otype)
	if otype == "talk_npc" or otype == "deliver_item":
		if not npcs.has(target):
			errors.append("Mission " + mission_id + " objective targets unknown NPC: " + target)
	elif otype == "visit_location":
		if not locations.has(target):
			errors.append("Mission " + mission_id + " objective targets unknown location: " + target)
	elif otype == "observe_animal":
		if not animals.has(target):
			errors.append("Mission " + mission_id + " objective targets unknown animal: " + target)
	elif otype == "collect_item" or otype == "craft_item":
		if not items.has(target):
			errors.append("Mission " + mission_id + " objective targets unknown item: " + target)
	elif otype == "enter_vehicle":
		if target != "any" and not vehicles.has(target):
			errors.append("Mission " + mission_id + " objective targets unknown vehicle: " + target)
	if otype == "deliver_item":
		if not items.has(str(obj.get("item", ""))):
			errors.append("Mission " + mission_id + " deliver objective has unknown item: " + str(obj.get("item", "")))
	if int(obj.get("count", 1)) < 1:
		errors.append("Mission " + mission_id + " objective count must be >= 1")
	return errors
