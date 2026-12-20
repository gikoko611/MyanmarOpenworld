class_name SaveSystem
extends RefCounted
## Versioned offline save files with atomic write and corrupted-file recovery.
## Location: user://saves/slot_<n>.json (+ .bak backup of previous good save)

const SAVE_DIR := "user://saves"
const MAX_SLOTS := 3


static func slot_path(slot: int) -> String:
	return SAVE_DIR + "/slot_" + str(slot) + ".json"


static func backup_path(slot: int) -> String:
	return slot_path(slot) + ".bak"


static func _ensure_dir() -> void:
	var abs_path: String = ProjectSettings.globalize_path(SAVE_DIR)
	if not DirAccess.dir_exists_absolute(abs_path):
		DirAccess.make_dir_recursive_absolute(abs_path)


static func save_slot(slot: int, data: Dictionary) -> bool:
	_ensure_dir()
	var path: String = slot_path(slot)
	var tmp_path: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

	# Verify the written file parses before replacing the real save.
	var check: FileAccess = FileAccess.open(tmp_path, FileAccess.READ)
	if check == null:
		return false
	var text: String = check.get_as_text()
	check.close()
	if JSON.parse_string(text) == null:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		return false

	var abs_dir: String = ProjectSettings.globalize_path(SAVE_DIR)
	var abs_path: String = ProjectSettings.globalize_path(path)
	var abs_bak: String = ProjectSettings.globalize_path(backup_path(slot))
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)
	var dir: DirAccess = DirAccess.open(abs_dir)
	if dir == null:
		return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup_path(slot)):
			DirAccess.remove_absolute(abs_bak)
		dir.copy(abs_path, abs_bak)
		DirAccess.remove_absolute(abs_path)
	var err: int = dir.rename(abs_tmp, abs_path)
	if err != OK:
		return false
	return true


static func load_slot(slot: int) -> Dictionary:
	var path: String = slot_path(slot)
	var data: Dictionary = _read_json(path)
	if not data.is_empty():
		return data
	# Recovery path: corrupted or missing main save -> try backup.
	var bak: Dictionary = _read_json(backup_path(slot))
	if not bak.is_empty():
		return bak
	return {}


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	if text.strip_edges() == "":
		return {}
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.data
	if parsed is Dictionary:
		return parsed
	return {}


static func list_saves() -> Array:
	var out: Array = []
	for slot in range(1, MAX_SLOTS + 1):
		var data: Dictionary = load_slot(slot)
		if data.is_empty():
			out.append({"slot": slot, "exists": false, "summary": "Empty slot"})
		else:
			var summary: String = "Day " + str(int(data.get("day", 1)))
			summary += " - " + str(data.get("region_name", "Green Valley"))
			summary += " - Lv $" + str(int(data.get("money", 0)))
			out.append({"slot": slot, "exists": true, "summary": summary, "saved_at": str(data.get("saved_at", "")), "version": int(data.get("version", 1))})
	return out


static func delete_slot(slot: int) -> void:
	for path in [slot_path(slot), backup_path(slot)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
