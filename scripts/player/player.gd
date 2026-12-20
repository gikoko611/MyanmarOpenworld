class_name Player
extends CharacterBody3D
## Third-person / first-person player controller with touch-friendly input,
## terrain following, swimming, jump, crouch, sprint stamina and emotes.

const WALK_SPEED := 4.2
const SPRINT_SPEED := 6.4
const CROUCH_SPEED := 2.2
const SWIM_SPEED := 2.4
const JUMP_VELOCITY := 5.8
const GRAVITY := 14.0
const TURN_LERP := 10.0

var world: Node = null
var camera_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var visual: Node3D
var head_mesh: MeshInstance3D
var arm_l: Node3D
var arm_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var name_label: Label3D

var yaw: float = 0.0
var pitch: float = -0.22
var camera_mode: String = "third"
var grounded: bool = true
var vertical_velocity: float = 0.0
var swimming: bool = false
var crouching: bool = false
var sprinting: bool = false
var current_vehicle: Variant = null
var control_enabled: bool = true

# Touch / external input overrides.
var move_override: Vector2 = Vector2.ZERO
var use_override: bool = false
var sprint_override: bool = false
var jump_queued: bool = false
var interact_queued: bool = false
var action_queued: bool = false
var crouch_queued: bool = false
var emote_queued: bool = false

var anim_time: float = 0.0
var emote_timer: float = 0.0
var _last_ground_y: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	_build_collision()
	_build_visual()
	_build_camera()
	if Engine.is_editor_hint():
		return


func _build_collision() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0, 0.9, 0)
	add_child(shape)


func _make_mat(color: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	m.metallic = 0.0
	return m


func _mesh_box(size: Vector3, color: Color, parent: Node3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = _make_mat(color)
	parent.add_child(mi)
	return mi


func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var body: MeshInstance3D = MeshInstance3D.new()
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.1
	body.mesh = cap
	body.material_override = _make_mat(Color(0.78, 0.55, 0.22))
	body.position = Vector3(0, 1.0, 0)
	visual.add_child(body)

	head_mesh = MeshInstance3D.new()
	var head: SphereMesh = SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	head_mesh.mesh = head
	head_mesh.material_override = _make_mat(Color(0.86, 0.66, 0.48))
	head_mesh.position = Vector3(0, 1.72, 0)
	visual.add_child(head_mesh)

	arm_l = Node3D.new()
	arm_l.position = Vector3(-0.4, 1.42, 0)
	visual.add_child(arm_l)
	_mesh_box(Vector3(0.14, 0.62, 0.14), Color(0.72, 0.5, 0.2), arm_l).position = Vector3(0, -0.28, 0)

	arm_r = Node3D.new()
	arm_r.position = Vector3(0.4, 1.42, 0)
	visual.add_child(arm_r)
	_mesh_box(Vector3(0.14, 0.62, 0.14), Color(0.72, 0.5, 0.2), arm_r).position = Vector3(0, -0.28, 0)

	leg_l = Node3D.new()
	leg_l.position = Vector3(-0.17, 0.72, 0)
	visual.add_child(leg_l)
	_mesh_box(Vector3(0.17, 0.72, 0.2), Color(0.25, 0.28, 0.34), leg_l).position = Vector3(0, -0.36, 0)

	leg_r = Node3D.new()
	leg_r.position = Vector3(0.17, 0.72, 0)
	visual.add_child(leg_r)
	_mesh_box(Vector3(0.17, 0.72, 0.2), Color(0.25, 0.28, 0.34), leg_r).position = Vector3(0, -0.36, 0)

	name_label = Label3D.new()
	name_label.text = "You"
	name_label.position = Vector3(0, 2.15, 0)
	name_label.font_size = 36
	name_label.modulate = Color(1, 0.9, 0.6)
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	visual.add_child(name_label)


func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.55, 0)
	add_child(camera_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.name = "SpringArm"
	spring_arm.spring_length = 5.0
	spring_arm.margin = 0.25
	spring_arm.collision_mask = 0
	camera_pivot.add_child(spring_arm)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.current = true
	camera.fov = 70.0
	camera.near = 0.1
	camera.far = 600.0
	spring_arm.add_child(camera)
	_apply_camera_transform()


func _apply_camera_transform() -> void:
	camera_pivot.rotation.y = yaw
	spring_arm.rotation.x = pitch
	if camera_mode == "first":
		spring_arm.spring_length = 0.05
		if visual != null:
			visual.visible = false
	else:
		spring_arm.spring_length = 5.0
		if visual != null:
			visual.visible = true
			name_label.visible = true


func apply_look(dx: float, dy: float) -> void:
	var sens: float = 0.0032 * GameState.sensitivity
	yaw -= dx * sens
	pitch = clamp(pitch - dy * sens, -1.15, 0.55)
	_apply_camera_transform()


func toggle_camera_mode() -> void:
	camera_mode = "first" if camera_mode == "third" else "third"
	GameState.camera_mode = camera_mode
	_apply_camera_transform()


func request_jump() -> void:
	jump_queued = true


func request_interact() -> void:
	interact_queued = true


func request_action() -> void:
	action_queued = true


func request_crouch() -> void:
	crouch_queued = true


func request_emote() -> void:
	emote_queued = true


func get_move_vector() -> Vector2:
	if use_override and move_override.length() > 0.05:
		return move_override.limit_length(1.0)
	if not control_enabled:
		return Vector2.ZERO
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return v.limit_length(1.0)


func is_sprint_pressed() -> bool:
	if not control_enabled:
		return false
	return sprint_override or Input.is_action_pressed("sprint")


func set_in_vehicle(vehicle: Variant) -> void:
	current_vehicle = vehicle
	if vehicle != null:
		control_enabled = false
		move_override = Vector2.ZERO
		if visual != null:
			visual.visible = false
	else:
		control_enabled = true
		if visual != null:
			visual.visible = camera_mode != "first"


func face_direction(dir: Vector3) -> void:
	if dir.length_squared() < 0.0001 or visual == null:
		return
	var target_yaw: float = atan2(-dir.x, -dir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if not control_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_look(event.relative.x, event.relative.y)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pass
		elif event.keycode == KEY_V:
			toggle_camera_mode()
		elif event.keycode == KEY_E:
			interact_queued = true
		elif event.keycode == KEY_F:
			action_queued = true
		elif event.keycode == KEY_Q:
			emote_queued = true


func _physics_process(delta: float) -> void:
	if not GameState.in_game or GameState.paused:
		return
	if current_vehicle != null:
		# Camera rides along; vehicle handles movement.
		if is_instance_valid(current_vehicle):
			var target: Vector3 = current_vehicle.global_position + Vector3(0, 1.2, 0)
			global_position = global_position.lerp(target, clamp(delta * 12.0, 0.0, 1.0))
		return

	if not control_enabled:
		return

	if crouch_queued:
		crouch_queued = false
		crouching = not crouching
	if emote_queued:
		emote_queued = false
		emote_timer = 1.4
	if Input.is_action_just_pressed("crouch") and use_override == false:
		crouching = not crouching
	if Input.is_action_just_pressed("camera_toggle"):
		toggle_camera_mode()
	if Input.is_action_just_pressed("jump"):
		jump_queued = true
	if Input.is_action_just_pressed("interact"):
		interact_queued = true
	if Input.is_action_just_pressed("action"):
		action_queued = true

	var input: Vector2 = get_move_vector()
	var yaw_forward: Vector3 = Vector3(-sin(yaw), 0, -cos(yaw))
	var yaw_right: Vector3 = Vector3(cos(yaw), 0, -sin(yaw))
	var move_dir: Vector3 = yaw_right * input.x + yaw_forward * (-input.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var ground_y: float = WorldInfo.get_height(global_position.x, global_position.z)
	var water_depth: float = WorldInfo.water_level - ground_y
	swimming = water_depth > 0.55 and global_position.y <= WorldInfo.water_level + 0.35

	var want_sprint: bool = is_sprint_pressed() and input.length() > 0.1 and not crouching and not swimming
	if want_sprint and float(GameState.stats["stamina"]) > 1.0:
		sprinting = true
	else:
		sprinting = false

	var speed: float = WALK_SPEED
	if swimming:
		speed = SWIM_SPEED
	elif crouching:
		speed = CROUCH_SPEED
	elif sprinting:
		speed = SPRINT_SPEED

	if sprinting:
		GameState.change_stat("stamina", -5.0 * delta)
	elif swimming:
		GameState.change_stat("stamina", -2.5 * delta)
	else:
		GameState.change_stat("stamina", 9.0 * delta)

	if move_dir.length() > 0.01:
		var next_x: float = global_position.x + move_dir.x * speed * delta
		var next_z: float = global_position.z + move_dir.z * speed * delta
		var half: float = WorldInfo.world_size * 0.47
		next_x = clamp(next_x, -half, half)
		next_z = clamp(next_z, -half, half)
		var next_ground: float = WorldInfo.get_height(next_x, next_z)
		var climb_ok: bool = swimming or abs(next_ground - ground_y) <= 1.6 * (delta * 30.0 + 1.0)
		if climb_ok:
			global_position.x = next_x
			global_position.z = next_z
		face_direction(move_dir)

	if swimming:
		grounded = false
		vertical_velocity = 0.0
		global_position.y = lerp(global_position.y, WorldInfo.water_level - 0.35, clamp(delta * 6.0, 0.0, 1.0))
		# Give a small hop out of the water.
		if jump_queued:
			vertical_velocity = 3.5
			grounded = false
	else:
		ground_y = WorldInfo.get_height(global_position.x, global_position.z)
		if grounded and jump_queued:
			vertical_velocity = JUMP_VELOCITY
			grounded = false
		if not grounded:
			vertical_velocity -= GRAVITY * delta
			global_position.y += vertical_velocity * delta
		if global_position.y <= ground_y:
			global_position.y = ground_y
			vertical_velocity = 0.0
			grounded = true
		elif grounded:
			global_position.y = ground_y
	jump_queued = false
	_last_ground_y = ground_y

	if interact_queued:
		interact_queued = false
		if world != null and world.has_method("try_interact"):
			world.try_interact(self)
	if action_queued:
		action_queued = false
		if world != null and world.has_method("try_action"):
			world.try_action(self)

	_animate(delta, move_dir.length(), speed)


func _animate(delta: float, move_amount: float, speed: float) -> void:
	anim_time += delta
	if emote_timer > 0.0:
		emote_timer -= delta
	if visual == null:
		return
	if emote_timer > 0.0:
		arm_r.rotation.z = sin(anim_time * 14.0) * 0.6 + 0.4
		arm_r.rotation.x = -2.4
	else:
		arm_r.rotation.x = 0.0
		arm_r.rotation.z = 0.0
	if move_amount > 0.05:
		var freq: float = speed * 2.0
		var swing: float = sin(anim_time * freq) * 0.55
		leg_l.rotation.x = swing
		leg_r.rotation.x = -swing
		arm_l.rotation.x = -swing * 0.8
		arm_r.rotation.x = swing * 0.8
		visual.position.y = abs(sin(anim_time * freq)) * 0.04
	else:
		leg_l.rotation.x = lerp(leg_l.rotation.x, 0.0, 0.2)
		leg_r.rotation.x = lerp(leg_r.rotation.x, 0.0, 0.2)
		arm_l.rotation.x = lerp(arm_l.rotation.x, 0.0, 0.2)
		arm_r.rotation.x = lerp(arm_r.rotation.x, 0.0, 0.2)
		visual.position.y = sin(anim_time * 2.0) * 0.01
	visual.position.y -= 0.35 if crouching else 0.0
	if name_label != null:
		name_label.visible = camera_mode == "third"
