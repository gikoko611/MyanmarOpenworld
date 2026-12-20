class_name BuildingSystem
extends RefCounted
## Player building placement, validation and persistence.

const PLACEABLES := {
	"campfire_kit": {"name": "Campfire", "radius": 0.8, "height": 0.5, "color": "#e67e22", "rest": false},
	"chest": {"name": "Storage Chest", "radius": 0.7, "height": 0.9, "color": "#8b5e34", "rest": false},
	"shelter": {"name": "Bamboo Shelter", "radius": 2.2, "height": 2.4, "color": "#b8a15e", "rest": true},
	"fence": {"name": "Bamboo Fence", "radius": 0.8, "height": 1.2, "color": "#c9b271", "rest": false}
}


static func is_placeable(item_id: String) -> bool:
	return PLACEABLES.has(item_id)


static func can_place(item_id: String, pos: Vector3) -> Dictionary:
	if not PLACEABLES.has(item_id):
		return {"ok": false, "reason": "This item cannot be placed."}
	if not GameState.inventory.has_item(item_id, 1):
		return {"ok": false, "reason": "You do not have this item."}
	if not WorldInfo.is_in_bounds(pos.x, pos.z):
		return {"ok": false, "reason": "Outside the world boundary."}
	if WorldInfo.is_water(pos.x, pos.z):
		return {"ok": false, "reason": "Cannot build on water."}
	var def: Dictionary = PLACEABLES[item_id]
	var radius: float = float(def.get("radius", 1.0))
	for b in GameState.buildings:
		var dx: float = float(b.get("x", 0)) - pos.x
		var dz: float = float(b.get("z", 0)) - pos.z
		if sqrt(dx * dx + dz * dz) < radius + 1.2:
			return {"ok": false, "reason": "Too close to another structure."}
	var h: float = WorldInfo.get_height(pos.x, pos.z)
	if abs(h - WorldInfo.get_height(pos.x + 1.0, pos.z)) > 1.5 or abs(h - WorldInfo.get_height(pos.x, pos.z + 1.0)) > 1.5:
		return {"ok": false, "reason": "Ground is too steep."}
	return {"ok": true, "reason": ""}


static func place(item_id: String, pos: Vector3, yaw: float = 0.0) -> bool:
	var check: Dictionary = can_place(item_id, pos)
	if not bool(check.get("ok", false)):
		Events.notify.emit(str(check.get("reason", "Cannot build here.")))
		return false
	GameState.remove_item(item_id, 1)
	var uid: String = item_id + "_" + str(GameState.buildings.size()) + "_" + str(int(pos.x * 10)) + "_" + str(int(pos.z * 10))
	GameState.buildings.append({
		"uid": uid, "item": item_id,
		"x": pos.x, "y": WorldInfo.get_height(pos.x, pos.z), "z": pos.z,
		"rot": yaw, "storage": {}
	})
	Events.building_placed.emit(item_id)
	Events.notify.emit("Placed: " + str(PLACEABLES[item_id]["name"]))
	return true


static func find_nearest_building(pos: Vector3, max_dist: float = 3.0, rest_only: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = max_dist
	for b in GameState.buildings:
		var def: Dictionary = PLACEABLES.get(str(b.get("item", "")), {})
		if rest_only and not bool(def.get("rest", false)):
			continue
		var dx: float = float(b.get("x", 0)) - pos.x
		var dz: float = float(b.get("z", 0)) - pos.z
		var d: float = sqrt(dx * dx + dz * dz)
		if d < best_d:
			best_d = d
			best = b
	return best


static func remove_building(uid: String) -> bool:
	for i in range(GameState.buildings.size()):
		if str(GameState.buildings[i].get("uid", "")) == uid:
			var item_id: String = str(GameState.buildings[i].get("item", ""))
			GameState.buildings.remove_at(i)
			GameState.add_item(item_id, 1)
			return true
	return false
