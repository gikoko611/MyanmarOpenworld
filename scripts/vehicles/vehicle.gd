class_name Vehicle
extends Node3D
## Modular arcade vehicle: enter/exit, steering, acceleration, braking,
## fuel, damage and ownership. Supports boats as well as land vehicles.

var vehicle_id: String = ""
var data: Dictionary = {}
var driver: Variant = null
var speed: float = 0.0
var yaw: float = 0.0
var max_speed: float = 8.0
var reverse_speed: float = 1.5
var acceleration: float = 2.5
var brake: float = 6.0
var turn_speed: float = 1.2
var fuel: float = 0.0
var fuel_capacity: float = 0.0
var fuel_use: float = 0.0
var damage: float = 0.0
var owned: bool = false
var is_boat: bool = false
var active: bool = false
var visual: Node3D
var _wheels: Array = []
var _prompt_label: Label3D
var _wheel_spin: float = 0.0
var _engine_player: AudioStreamPlayer3D = null


func setup(vehicle_data: Dictionary) -> void:
	data = vehicle_data
	vehicle_id = str(data.get("id", ""))
	name = "Vehicle_" + vehicle_id
	max_speed = float(data.get("max_speed", 8.0))
	reverse_speed = float(data.get("reverse_speed", 1.5))
	acceleration = float(data.get("acceleration", 2.5))
	brake = float(data.get("brake", 6.0))
	turn_speed = float(data.get("turn_speed", 1.2))
	fuel_capacity = float(data.get("fuel_capacity", 0))
	fuel_use = float(data.get("fuel_use", 0))
	is_boat = bool(data.get("boat", false))
	var spawn: Dictionary = data.get("spawn", {"x": 0, "z": 0})
	var sx: float = float(spawn.get("x", 0))
	var sz: float = float(spawn.get("z", 0))
	var sy: float = WorldInfo.water_level + 0.15 if is_boat else WorldInfo.get_height(sx, sz)
	global_position = Vector3(sx, sy, sz)

	GameState.ensure_vehicle_state()
	var st: Dictionary = GameState.vehicle_state.get(vehicle_id, {})
	fuel = float(st.get("fuel", fuel_capacity))
	damage = float(st.get("damage", 0.0))
	owned = bool(st.get("owned", bool(data.get("owned_by_default", false))))
	_build_visual()


func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)
	var size: Dictionary = data.get("size", {"x": 1.2, "y": 1.2, "z": 2.4})
	var sx: float = float(size.get("x", 1.2))
	var sy: float = float(size.get("y", 1.2))
	var sz: float = float(size.get("z", 2.4))
	var color: Color = Color(str(data.get("color", "#4a6a4a")))
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	mat.metallic = 0.2

	var chassis: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(sx, sy * 0.55, sz)
	chassis.mesh = box
	chassis.material_override = mat
	chassis.position = Vector3(0, sy * 0.55, 0)
	visual.add_child(chassis)

	if not is_boat and vehicle_id != "bicycle":
		var cabin: MeshInstance3D = MeshInstance3D.new()
		var cbox: BoxMesh = BoxMesh.new()
		cbox.size = Vector3(sx * 0.86, sy * 0.42, sz * 0.45)
		cabin.mesh = cbox
		var cabin_mat: StandardMaterial3D = StandardMaterial3D.new()
		cabin_mat.albedo_color = Color(0.2, 0.26, 0.3)
		cabin_mat.roughness = 0.3
		cabin.material_override = cabin_mat
		cabin.position = Vector3(0, sy * 1.05, -sz * 0.05)
		visual.add_child(cabin)

	if vehicle_id == "bicycle" or vehicle_id == "motorcycle":
		visual.rotation.x = 0.0

	if not is_boat and vehicle_id != "bicycle":
		var wheel_mat: StandardMaterial3D = StandardMaterial3D.new()
		wheel_mat.albedo_color = Color(0.08, 0.08, 0.08)
		var wheel_positions: Array = [
			Vector3(-sx * 0.55, sy * 0.32, -sz * 0.32),
			Vector3(sx * 0.55, sy * 0.32, -sz * 0.32),
			Vector3(-sx * 0.55, sy * 0.32, sz * 0.32),
			Vector3(sx * 0.55, sy * 0.32, sz * 0.32)
		]
		for wp in wheel_positions:
			var wheel: MeshInstance3D = MeshInstance3D.new()
			var cyl: CylinderMesh = CylinderMesh.new()
			cyl.top_radius = sy * 0.32
			cyl.bottom_radius = sy * 0.32
			cyl.height = 0.22
			wheel.mesh = cyl
			wheel.material_override = wheel_mat
			wheel.rotation.z = PI * 0.5
			wheel.position = wp
			visual.add_child(wheel)
			_wheels.append(wheel)

	_prompt_label = Label3D.new()
	_prompt_label.text = str(data.get("name", vehicle_id))
	_prompt_label.font_size = 28
	_prompt_label.pixel_size = 0.004
	_prompt_label.position = Vector3(0, sy * 1.6 + 0.6, 0)
	_prompt_label.modulate = Color(1.0, 0.85, 0.4)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_prompt_label)

	if vehicle_id != "bicycle" and ResourceLoader.exists("res://assets/audio/engine_loop.wav"):
		var stream: AudioStream = load("res://assets/audio/engine_loop.wav")
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
			(stream as AudioStreamWAV).loop_end = int((stream as AudioStreamWAV).get_length() * (stream as AudioStreamWAV).mix_rate)
		_engine_player = AudioStreamPlayer3D.new()
		_engine_player.stream = stream
		_engine_player.unit_size = 8.0
		_engine_player.max_db = -6.0
		_engine_player.volume_db = -12.0
		add_child(_engine_player)


func set_active(is_active: bool) -> void:
	active = is_active
	if driver == null:
		visible = is_active
		set_process(is_active)


func enter(player: Variant) -> void:
	if driver != null:
		return
	driver = player
	player.set_in_vehicle(self)
	Events.vehicle_entered.emit(vehicle_id, str(data.get("category", vehicle_id)))
	if fuel <= 0.0 and fuel_capacity > 0.0:
		if GameState.inventory.has_item("fuel_can", 1):
			GameState.remove_item("fuel_can", 1)
			fuel = min(fuel_capacity, fuel + fuel_capacity * 0.5)
			Events.notify.emit("Refueled " + str(data.get("name", vehicle_id)))
		else:
			Events.notify.emit("Out of fuel! Buy or find a Fuel Can.")
	else:
		Events.notify.emit("Entered " + str(data.get("name", vehicle_id)))
	Events.notify.emit("Use Run to accelerate, Interact to exit.")


func exit() -> void:
	if driver == null:
		return
	var p: Variant = driver
	driver = null
	var side: Vector3 = global_position + global_transform.basis.x * 2.0
	var h: float = WorldInfo.get_height(side.x, side.z)
	if WorldInfo.is_water(side.x, side.z):
		side = global_position + global_transform.basis.x * -2.0
		h = WorldInfo.get_height(side.x, side.z)
	if is_boat and h < WorldInfo.water_level:
		# Find nearby shore.
		for dist in [3.0, 5.0, 8.0, 12.0]:
			for ang in [0.0, PI * 0.5, PI, -PI * 0.5]:
				var probe: Vector3 = global_position + Vector3(cos(ang), 0, sin(ang)) * dist
				if not WorldInfo.is_water(probe.x, probe.z):
					side = probe
					h = WorldInfo.get_height(probe.x, probe.z)
					break
			if h >= WorldInfo.water_level:
				break
	var out_pos: Vector3 = Vector3(side.x, h, side.z)
	p.global_position = out_pos
	p.set_in_vehicle(null)
	if _engine_player != null:
		_engine_player.stop()
	_save_state()
	Events.notify.emit("Exited " + str(data.get("name", vehicle_id)))


func _save_state() -> void:
	GameState.vehicle_state[vehicle_id] = {"fuel": fuel, "damage": damage, "owned": owned}


func _input_vector() -> Vector2:
	if driver != null and is_instance_valid(driver):
		var v: Vector2 = driver.call("get_move_vector")
		return v
	return Vector2.ZERO


func _physics_process(delta: float) -> void:
	if not GameState.in_game or GameState.paused:
		return
	if driver == null:
		# Re-apply persisted state if another system changed it.
		return
	var input: Vector2 = _input_vector()
	var throttle: float = -input.y  # forward is negative y in input vector
	var steer: float = input.x

	if throttle > 0.1:
		if fuel_capacity <= 0.0 or fuel > 0.0:
			speed += acceleration * throttle * delta
		else:
			speed = move_toward(speed, 0.0, brake * delta)
	elif throttle < -0.1:
		speed += acceleration * 0.7 * throttle * delta
	else:
		speed = move_toward(speed, 0.0, 1.6 * delta)

	if InputMap.has_action("brake") and Input.is_action_pressed("brake"):
		speed = move_toward(speed, 0.0, brake * delta)

	if InputMap.has_action("jump") and Input.is_action_just_pressed("jump"):
		speed = move_toward(speed, 0.0, brake * 2.0 * delta)

	speed = clamp(speed, -reverse_speed, max_speed)
	if abs(speed) > 0.05:
		yaw -= steer * turn_speed * delta * (1.0 if speed > 0 else -1.0) * clamp(abs(speed) / (max_speed * 0.4), 0.25, 1.0)
		if fuel_capacity > 0.0 and fuel > 0.0:
			fuel = max(0.0, fuel - fuel_use * delta * (abs(speed) / max_speed + 0.15))

	rotation.y = yaw
	var forward: Vector3 = Vector3(-sin(yaw), 0, -cos(yaw))
	var next: Vector3 = global_position + forward * speed * delta
	var half: float = WorldInfo.world_size * 0.46
	next.x = clamp(next.x, -half, half)
	next.z = clamp(next.z, -half, half)
	var ground_h: float = WorldInfo.get_height(next.x, next.z)

	if is_boat:
		if ground_h < WorldInfo.water_level + 0.35:
			global_position.x = next.x
			global_position.z = next.z
		else:
			speed = 0.0
		global_position.y = WorldInfo.water_level + 0.15 + sin(Time.get_ticks_msec() * 0.0015) * 0.04
	else:
		var current_h: float = WorldInfo.get_height(global_position.x, global_position.z)
		if abs(ground_h - current_h) > 1.8:
			speed = 0.0
		else:
			global_position.x = next.x
			global_position.z = next.z
		global_position.y = ground_h + 0.15

	# Wheel spin animation and engine audio.
	_wheel_spin += speed * delta * 2.0
	for w in _wheels:
		w.rotation.x = _wheel_spin
	if _engine_player != null:
		if not _engine_player.playing:
			_engine_player.play()
		_engine_player.pitch_scale = 0.7 + clamp(abs(speed) / max(0.1, max_speed), 0.0, 1.0) * 1.1
		_engine_player.volume_db = -18.0 + clamp(abs(speed) / max(0.1, max_speed), 0.0, 1.0) * 12.0

	# Runtime damage from rough water/terrain.
	if abs(speed) > max_speed * 0.85:
		damage = min(100.0, damage + delta * 0.5)


func get_display_name() -> String:
	return str(data.get("name", vehicle_id))
