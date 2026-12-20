class_name Animal
extends Node3D
## Habitat-based wildlife / domestic animal AI with distance activation.

var animal_id: String = ""
var data: Dictionary = {}
var player: Node3D = null
var active: bool = false
var habitat: Dictionary = {}
var home_pos: Vector2 = Vector2.ZERO
var state: String = "graze"
var target_pos: Vector2 = Vector2.ZERO
var speed: float = 1.2
var flee_distance: float = 0.0
var observe_distance: float = 5.0
var observe_timer: float = 0.0
var observe_cooldown: float = 0.0
var state_timer: float = 0.0
var body: Node3D
var _anim_time: float = 0.0
var _is_active_time: bool = true


func setup(animal_data: Dictionary, habitat_data: Dictionary, index: int, player_ref: Node3D) -> void:
	data = animal_data
	animal_id = str(data.get("id", ""))
	habitat = habitat_data
	player = player_ref
	speed = float(data.get("speed", 1.2))
	flee_distance = float(data.get("flee_distance", 0.0))
	observe_distance = float(data.get("observe_distance", 5.0))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(animal_id + str(index) + str(habitat_data.get("x", 0)))
	var hx: float = float(habitat_data.get("x", 0))
	var hz: float = float(habitat_data.get("z", 0))
	var radius: float = float(habitat_data.get("radius", 10))
	var ang: float = rng.randf_range(0.0, TAU)
	var rad: float = rng.randf_range(0.0, radius * 0.7)
	home_pos = Vector2(hx + cos(ang) * rad, hz + sin(ang) * rad)
	target_pos = home_pos
	global_position = Vector3(home_pos.x, WorldInfo.get_height(home_pos.x, home_pos.y), home_pos.y)
	_build_visual()
	name = "Animal_" + animal_id + "_" + str(index)
	_update_active_time()


func _build_visual() -> void:
	body = Node3D.new()
	add_child(body)
	var size: float = float(data.get("size", 0.6))
	var color: Color = Color(str(data.get("color", "#8a6a4a")))

	var torso: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.32 * size + 0.1
	cap.height = 1.0 * size + 0.25
	torso.mesh = cap
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	torso.material_override = mat
	torso.rotation.x = PI * 0.5
	torso.position = Vector3(0, 0.55 * size + 0.15, 0)
	body.add_child(torso)

	var head: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.22 * size + 0.06
	sph.height = 0.44 * size + 0.12
	head.mesh = sph
	head.material_override = mat
	head.position = Vector3(0, 0.8 * size + 0.2, -0.55 * size - 0.2)
	body.add_child(head)

	if animal_id in ["chicken", "duck", "bird"]:
		var wing: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.5 * size + 0.2, 0.08, 0.4 * size + 0.2)
		wing.mesh = box
		wing.material_override = mat
		wing.position = Vector3(0, 0.65 * size + 0.25, 0.05)
		body.add_child(wing)


func set_active(is_active: bool) -> void:
	active = is_active
	visible = is_active
	set_process(is_active)


func _is_day() -> bool:
	return GameState.hour >= 6.0 and GameState.hour < 18.5


func _update_active_time() -> void:
	var act: String = str(data.get("active", "day"))
	match act:
		"day":
			_is_active_time = _is_day()
		"night":
			_is_active_time = not _is_day()
		"dawn_dusk":
			_is_active_time = GameState.hour < 9.0 or GameState.hour > 16.5
		_:
			_is_active_time = true


func _pick_wander_target() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var hx: float = float(habitat.get("x", home_pos.x))
	var hz: float = float(habitat.get("z", home_pos.y))
	var radius: float = float(habitat.get("radius", 10)) * 0.85
	var ang: float = rng.randf_range(0.0, TAU)
	var rad: float = rng.randf_range(radius * 0.2, radius)
	target_pos = Vector2(hx + cos(ang) * rad, hz + sin(ang) * rad)


func _process(delta: float) -> void:
	if not GameState.in_game or GameState.paused:
		return
	_anim_time += delta
	if observe_cooldown > 0.0:
		observe_cooldown -= delta
	state_timer += delta
	if int(state_timer * 2.0) % 8 == 0:
		_update_active_time()

	var dist_player: float = 9999.0
	if player != null and is_instance_valid(player):
		dist_player = global_position.distance_to(player.global_position)

	if not _is_active_time:
		# Rest at home during inactive hours.
		var d_home: float = Vector2(global_position.x, global_position.z).distance_to(home_pos)
		if d_home > 1.5:
			_move_toward(home_pos, speed * 0.6 * delta)
		else:
			body.rotation.x = lerp(body.rotation.x, 0.0, 0.1)
		state = "rest"
		return

	# Flee from player when they get too close.
	if flee_distance > 0.0 and dist_player < flee_distance:
		state = "flee"
		var away: Vector3 = global_position - player.global_position
		away.y = 0
		if away.length() < 0.1:
			away = Vector3(1, 0, 0)
		away = away.normalized()
		var nx: float = global_position.x + away.x * speed * 1.7 * delta
		var nz: float = global_position.z + away.z * speed * 1.7 * delta
		var radius: float = float(habitat.get("radius", 12)) * 1.6
		var hx: float = float(habitat.get("x", 0))
		var hz: float = float(habitat.get("z", 0))
		if Vector2(nx - hx, nz - hz).length() <= radius:
			var ny: float = WorldInfo.get_height(nx, nz)
			if ny > WorldInfo.water_level - 0.1:
				global_position = Vector3(nx, ny, nz)
				rotation.y = atan2(-away.x, -away.z)
		body.position.y = abs(sin(_anim_time * 12.0)) * 0.06 * float(data.get("size", 0.6))
		return

	# Observation for wildlife spotting missions.
	if dist_player < observe_distance and state != "flee":
		observe_timer += delta
		if observe_timer >= 1.5 and observe_cooldown <= 0.0:
			observe_cooldown = 45.0
			observe_timer = 0.0
			Events.animal_observed.emit(animal_id)
			Events.notify.emit("Observed: " + str(data.get("name", animal_id)))
	else:
		observe_timer = max(0.0, observe_timer - delta)

	if state == "flee":
		state = "graze"
		state_timer = 0.0
	var d_target: float = Vector2(global_position.x, global_position.z).distance_to(target_pos)
	if state == "graze":
		body.rotation.x = lerp(body.rotation.x, -0.12, 0.05)
		body.position.y = sin(_anim_time * 1.6) * 0.015
		if state_timer > 2.5 or d_target < 0.6:
			state = "wander"
			state_timer = 0.0
			_pick_wander_target()
	else:
		body.rotation.x = lerp(body.rotation.x, 0.0, 0.1)
		body.position.y = abs(sin(_anim_time * 8.0)) * 0.03
		if d_target > 0.5:
			_move_toward(target_pos, speed * delta)
		else:
			state = "graze"
			state_timer = 0.0


func _move_toward(target: Vector2, step: float) -> void:
	var dx: float = target.x - global_position.x
	var dz: float = target.y - global_position.z
	var dist: float = sqrt(dx * dx + dz * dz)
	if dist < 0.001:
		return
	var nx: float = global_position.x + dx / dist * min(step, dist)
	var nz: float = global_position.z + dz / dist * min(step, dist)
	var ny: float = WorldInfo.get_height(nx, nz)
	if ny < WorldInfo.water_level - 0.5:
		# Avoid deep water for land animals.
		_pick_wander_target()
		return
	global_position = Vector3(nx, ny, nz)
	rotation.y = lerp_angle(rotation.y, atan2(-dx, -dz), 0.2)
