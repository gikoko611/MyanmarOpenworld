class_name NPC
extends Node3D
## Data-driven NPC with daily schedule, distance activation and dialogue.

var npc_id: String = ""
var data: Dictionary = {}
var player: Node3D = null
var active: bool = false
var activity: String = "idle"
var body: MeshInstance3D
var label: Label3D
var marker: Label3D
var target_pos: Vector2 = Vector2.ZERO
var _anim_time: float = 0.0
var _schedule_check: float = 0.0


func setup(npc_data: Dictionary, player_ref: Node3D) -> void:
	data = npc_data
	npc_id = str(data.get("id", ""))
	player = player_ref
	name = "NPC_" + npc_id
	_build_visual()
	var home: Dictionary = data.get("home", {"x": 0, "z": 0})
	global_position = _ground_pos(float(home.get("x", 0)), float(home.get("z", 0)))
	_update_schedule()


func _build_visual() -> void:
	var color_hex: String = str(data.get("color", "#c9a227"))
	var color: Color = Color(color_hex)
	body = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.4
	body.mesh = cap
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	body.material_override = mat
	body.position = Vector3(0, 0.9, 0)
	add_child(body)

	var head: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.2
	sph.height = 0.4
	head.mesh = sph
	var head_mat: StandardMaterial3D = StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.84, 0.65, 0.48)
	head.material_override = head_mat
	head.position = Vector3(0, 1.72, 0)
	add_child(head)

	label = Label3D.new()
	label.text = str(data.get("name", npc_id))
	label.font_size = 30
	label.pixel_size = 0.004
	label.position = Vector3(0, 2.15, 0)
	label.modulate = Color(1.0, 0.9, 0.55)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)

	marker = Label3D.new()
	marker.text = ""
	marker.font_size = 40
	marker.pixel_size = 0.005
	marker.position = Vector3(0, 2.5, 0)
	marker.modulate = Color(1.0, 0.82, 0.3)
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	add_child(marker)


func _ground_pos(x: float, z: float) -> Vector3:
	return Vector3(x, WorldInfo.get_height(x, z), z)


func set_active(is_active: bool) -> void:
	active = is_active
	visible = is_active
	set_process(is_active)


func current_schedule_slot() -> Dictionary:
	var h: float = GameState.hour
	var schedule: Array = data.get("schedule", [])
	for slot in schedule:
		var from_h: float = float(slot.get("from", 0))
		var to_h: float = float(slot.get("to", 24))
		if from_h <= to_h:
			if h >= from_h and h < to_h:
				return slot
		else:
			if h >= from_h or h < to_h:
				return slot
	return {}


func _update_schedule() -> void:
	var slot: Dictionary = current_schedule_slot()
	if slot.is_empty():
		var home: Dictionary = data.get("home", {"x": 0, "z": 0})
		target_pos = Vector2(float(home.get("x", 0)), float(home.get("z", 0)))
		activity = "idle"
	else:
		target_pos = Vector2(float(slot.get("x", 0)), float(slot.get("z", 0)))
		activity = str(slot.get("activity", "idle"))


func _process(delta: float) -> void:
	if GameState.paused:
		return
	_anim_time += delta
	_schedule_check += delta
	if _schedule_check >= 1.0:
		_schedule_check = 0.0
		_update_schedule()

	if activity == "sleeping":
		return
	var dx: float = target_pos.x - global_position.x
	var dz: float = target_pos.y - global_position.z
	var dist: float = sqrt(dx * dx + dz * dz)
	if dist > 1.2:
		var speed: float = 1.5 if activity != "patrolling" else 1.1
		var step: float = min(dist, speed * delta)
		var nx: float = global_position.x + dx / dist * step
		var nz: float = global_position.z + dz / dist * step
		var ny: float = WorldInfo.get_height(nx, nz)
		if ny > WorldInfo.water_level - 0.2:
			global_position = Vector3(nx, ny, nz)
			rotation.y = atan2(-dx, -dz)
			body.position.y = 0.9 + abs(sin(_anim_time * 6.0)) * 0.03
	else:
		body.position.y = 0.9 + sin(_anim_time * 1.5) * 0.01


func refresh_marker() -> void:
	var available: Array = GameState.missions.available_for_npc(npc_id)
	if available.is_empty():
		marker.text = ""
	else:
		marker.text = "!"
	# Active mission turn-in marker.
	for mid in GameState.missions.active.keys():
		var m: Dictionary = DataDB.get_mission(mid)
		for obj in m.get("objectives", []):
			if str(obj.get("type", "")) == "deliver_item" and str(obj.get("target", "")) == npc_id:
				marker.text = "?"
				return
			if str(obj.get("type", "")) == "talk_npc" and str(obj.get("target", "")) == npc_id:
				var ostate: Dictionary = GameState.missions.get_objective_state(mid, str(obj.get("id", "")))
				if not bool(ostate.get("done", false)):
					marker.text = "?"


func interact() -> Dictionary:
	GameState.add_relationship(npc_id, 1)
	Events.npc_talked.emit(npc_id)
	return data
