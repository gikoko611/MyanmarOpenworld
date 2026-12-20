class_name Inventory
extends RefCounted
## Slot-based inventory with stackable items.

var stacks: Array = []
var capacity: int = 30


func _init(p_capacity: int = 30) -> void:
	capacity = p_capacity


func add_item(item_id: String, count: int) -> int:
	if item_id == "" or count <= 0:
		return 0
	if not DataDB.item_exists(item_id):
		return 0
	var max_stack: int = max(1, DataDB.get_stack_size(item_id))
	var remaining: int = count

	for s in stacks:
		if s["id"] == item_id and int(s["count"]) < max_stack:
			var space: int = max_stack - int(s["count"])
			var moved: int = min(space, remaining)
			s["count"] = int(s["count"]) + moved
			remaining -= moved
			if remaining <= 0:
				break

	while remaining > 0 and stacks.size() < capacity:
		var moved_new: int = min(max_stack, remaining)
		stacks.append({"id": item_id, "count": moved_new})
		remaining -= moved_new

	return count - remaining


func remove_item(item_id: String, count: int) -> int:
	if count <= 0:
		return 0
	var remaining: int = count
	var removed: int = 0
	for i in range(stacks.size() - 1, -1, -1):
		var s: Dictionary = stacks[i]
		if s["id"] != item_id:
			continue
		var take: int = min(int(s["count"]), remaining)
		s["count"] = int(s["count"]) - take
		remaining -= take
		removed += take
		if int(s["count"]) <= 0:
			stacks.remove_at(i)
		if remaining <= 0:
			break
	return removed


func count_item(item_id: String) -> int:
	var total: int = 0
	for s in stacks:
		if s["id"] == item_id:
			total += int(s["count"])
	return total


func has_item(item_id: String, count: int = 1) -> bool:
	return count_item(item_id) >= count


func get_used_slots() -> int:
	return stacks.size()


func is_full() -> bool:
	return stacks.size() >= capacity


func clear() -> void:
	stacks.clear()


func serialize() -> Array:
	var out: Array = []
	for s in stacks:
		out.append({"id": s["id"], "count": int(s["count"])})
	return out


func deserialize(data: Variant) -> void:
	stacks.clear()
	if not (data is Array):
		return
	for entry in data:
		if entry is Dictionary and entry.has("id"):
			var c: int = int(entry.get("count", 0))
			if c > 0 and DataDB.item_exists(str(entry["id"])):
				stacks.append({"id": str(entry["id"]), "count": c})
