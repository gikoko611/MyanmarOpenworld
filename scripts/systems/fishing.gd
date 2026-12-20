class_name FishingSystem
extends RefCounted
## Fishing near water: requires a fishing rod and bait. Fish table is data-driven.

const FISH_TABLE := [
	{"id": "rohu_fish", "weight": 45},
	{"id": "catfish", "weight": 25},
	{"id": "carp", "weight": 30}
]

var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


func is_near_water(pos: Vector3) -> bool:
	if WorldInfo.is_water(pos.x, pos.z):
		return true
	for offset in [Vector3(3, 0, 0), Vector3(-3, 0, 0), Vector3(0, 0, 3), Vector3(0, 0, -3), Vector3(2, 0, 2), Vector3(-2, 0, -2)]:
		var p: Vector3 = pos + offset
		if WorldInfo.is_water(p.x, p.z):
			return true
	# Dock / lake / fishing camp areas also count as fishing spots.
	for loc_id in ["river_dock", "fishing_camp", "inle_lake"]:
		var loc: Dictionary = DataDB.get_location(loc_id)
		if loc.is_empty():
			continue
		var dx: float = pos.x - float(loc.get("x", 0))
		var dz: float = pos.z - float(loc.get("z", 0))
		if sqrt(dx * dx + dz * dz) <= float(loc.get("radius", 10)) + 6.0:
			return true
	return false


func can_fish_at(pos: Vector3) -> Dictionary:
	if not is_near_water(pos):
		return {"ok": false, "message": "Move closer to the water to fish."}
	if not GameState.inventory.has_item("fishing_rod", 1):
		return {"ok": false, "message": "You need a fishing rod."}
	if not GameState.inventory.has_item("fishing_bait", 1):
		return {"ok": false, "message": "You need fishing bait."}
	return {"ok": true, "message": "Cast your line..."}


func roll_fish() -> String:
	var total: int = 0
	for entry in FISH_TABLE:
		total += int(entry["weight"])
	var pick: int = rng.randi_range(1, total)
	var acc: int = 0
	for entry in FISH_TABLE:
		acc += int(entry["weight"])
		if pick <= acc:
			return str(entry["id"])
	return "rohu_fish"


func catch_fish(pos: Vector3) -> String:
	var check: Dictionary = can_fish_at(pos)
	if not bool(check.get("ok", false)):
		Events.notify.emit(str(check.get("message", "Cannot fish here.")))
		return ""
	GameState.remove_item("fishing_bait", 1)
	var fish_id: String = roll_fish()
	var added: int = GameState.add_item(fish_id, 1)
	if added <= 0:
		Events.notify.emit("Inventory full! The fish got away.")
		return ""
	Events.fish_caught.emit(fish_id)
	Events.notify.emit("Caught " + DataDB.get_item_name(fish_id) + "!")
	return fish_id
