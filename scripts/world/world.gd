class_name GameWorld
extends Node3D
## Builds and streams the open world: terrain chunks, water, villages, pickups,
## NPCs, wildlife, vehicles, farming plots, placed buildings, weather and time.

signal npc_interaction(npc_id: String)

var player: Player = null
var chunks: ChunkManager = null
var farming: FarmingSystem = null
var fishing: FishingSystem = null
var world_env: WorldEnvironment = null
var env: Environment = null
var sky_mat: ProceduralSkyMaterial = null
var sun: DirectionalLight3D = null
var water_mesh: MeshInstance3D = null
var rain_particles: CPUParticles3D = null
var _pickup_player: AudioStreamPlayer = null

var npcs: Dictionary = {}         # npc_id -> NPC
var animals: Array = []
var vehicles: Dictionary = {}     # vehicle_id -> Vehicle
var pickups: Array = []           # {item, x, z, node, available, respawn}
var plot_nodes: Dictionary = {}   # pid -> Node3D
var building_nodes: Dictionary = {}  # uid -> Node3D
var region_roots: Dictionary = {} # region_id -> Node3D

var fishing_timer: float = 0.0
var prompt_text: String = ""
var _interaction: Dictionary = {}

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _update_accum: float = 0.0
var _env_accum: float = 0.0
var _loc_accum: float = 0.0
var _prompt_accum: float = 0.0
var _weather_timer: float = 120.0
var _current_location: String = ""
var _last_day: int = 1
var _built: bool = false


func setup(player_ref: Player) -> void:
	player = player_ref
	if _built:
		on_game_loaded()
		return
	_built = true
	_rng.seed = 90210 + GameState.world_seed
	_last_day = GameState.day
	farming = FarmingSystem.new()
	fishing = FishingSystem.new()
	farming.ensure_default_plots()

	_build_environment()
	_build_water()
	chunks = ChunkManager.new()
	chunks.name = "Chunks"
	add_child(chunks)
	_build_village()
	_build_region_clusters()
	_spawn_pickups()
	_build_plot_visuals()
	_spawn_npcs()
	_spawn_animals()
	_spawn_vehicles()
	_rebuild_buildings()
	_build_rain()
	if ResourceLoader.exists("res://assets/audio/pickup.wav"):
		_pickup_player = AudioStreamPlayer.new()
		_pickup_player.stream = load("res://assets/audio/pickup.wav")
		_pickup_player.volume_db = -6.0
		add_child(_pickup_player)

	Events.building_placed.connect(_on_building_placed)
	Events.game_loaded.connect(on_game_loaded)
	Events.time_changed.connect(_on_time_changed)
	_update_environment()
	chunks.update_center(player.global_position)


func _make_material(color: Color, emission: Color = Color(0, 0, 0)) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if emission.r + emission.g + emission.b > 0.01:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.4
	return m


func _add_box(parent: Node3D, size: Vector3, color: Color, pos: Vector3, emission: Color = Color(0, 0, 0)) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _make_material(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_cone(parent: Node3D, radius: float, height: float, color: Color, pos: Vector3, segments: int = 8) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mi.mesh = mesh
	mi.material_override = _make_material(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky: Sky = Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.5, 0.82)
	sky_mat.sky_horizon_color = Color(0.72, 0.8, 0.88)
	sky_mat.ground_bottom_color = Color(0.2, 0.25, 0.2)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.6)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.7, 0.85)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.78, 0.85)
	env.fog_density = 0.002
	env.fog_sky_affect = 0.35
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.96, 0.85)
	sun.shadow_enabled = GameState.quality != "low"
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	apply_quality()


func apply_quality() -> void:
	if sun != null:
		sun.shadow_enabled = GameState.quality != "low"
	if rain_particles != null:
		match GameState.quality:
			"low":
				rain_particles.amount = 70
			"medium":
				rain_particles.amount = 120
			_:
				rain_particles.amount = 180
	if env != null:
		env.fog_enabled = true


func _build_water() -> void:
	water_mesh = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(WorldInfo.world_size, WorldInfo.world_size)
	plane.subdivide_width = 1
	plane.subdivide_depth = 1
	water_mesh.mesh = plane
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.42, 0.55, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	mat.metallic = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_mesh.material_override = mat
	water_mesh.position = Vector3(0, WorldInfo.water_level, 0)
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_mesh)


func _build_rain() -> void:
	rain_particles = CPUParticles3D.new()
	rain_particles.amount = 70
	rain_particles.lifetime = 0.9
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(16, 0.2, 16)
	rain_particles.direction = Vector3(0, -1, 0)
	rain_particles.spread = 6.0
	rain_particles.initial_velocity_min = 9.0
	rain_particles.initial_velocity_max = 14.0
	rain_particles.gravity = Vector3(0, -8, 0)
	rain_particles.scale_amount_min = 0.6
	rain_particles.scale_amount_max = 1.2
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.03
	drop.height = 0.14
	drop.radial_segments = 4
	drop.rings = 2
	var drop_mat: StandardMaterial3D = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.7, 0.82, 0.95, 0.75)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = drop_mat
	rain_particles.mesh = drop
	rain_particles.emitting = false
	rain_particles.visible = false
	add_child(rain_particles)


func _make_house(pos: Vector2, size: Vector3, wall_color: Color, roof_color: Color, yaw: float = 0.0) -> Node3D:
	var house: Node3D = Node3D.new()
	var h: float = WorldInfo.get_height(pos.x, pos.y)
	house.position = Vector3(pos.x, h, pos.y)
	house.rotation.y = yaw
	add_child(house)
	_add_box(house, size, wall_color, Vector3(0, size.y * 0.5, 0))
	_add_cone(house, max(size.x, size.z) * 0.82, 1.8, roof_color, Vector3(0, size.y + 0.9, 0), 4).rotation.y = PI * 0.25
	# Doorway and window accents.
	_add_box(house, Vector3(1.0, 1.8, 0.12), Color(0.25, 0.17, 0.1), Vector3(0, 0.9, size.z * 0.5 + 0.02))
	_add_box(house, Vector3(0.8, 0.8, 0.12), Color(0.85, 0.75, 0.45, 1.0), Vector3(size.x * 0.28, 1.6, size.z * 0.5 + 0.02))
	return house


func _make_stall(pos: Vector2, color: Color) -> Node3D:
	var stall: Node3D = Node3D.new()
	stall.position = Vector3(pos.x, WorldInfo.get_height(pos.x, pos.y), pos.y)
	add_child(stall)
	for corner in [Vector3(-1.3, 0, -1.0), Vector3(1.3, 0, -1.0), Vector3(-1.3, 0, 1.0), Vector3(1.3, 0, 1.0)]:
		_add_box(stall, Vector3(0.12, 2.2, 0.12), Color(0.42, 0.3, 0.18), corner + Vector3(0, 1.1, 0))
	_add_box(stall, Vector3(3.2, 0.14, 2.6), color, Vector3(0, 2.3, 0))
	_add_box(stall, Vector3(2.8, 0.8, 1.6), Color(0.55, 0.4, 0.25), Vector3(0, 0.45, 0))
	_add_box(stall, Vector3(0.6, 0.25, 0.6), Color(0.9, 0.75, 0.3), Vector3(-0.6, 0.98, 0.2))
	_add_box(stall, Vector3(0.6, 0.25, 0.6), Color(0.7, 0.35, 0.25), Vector3(0.5, 0.98, 0.0))
	return stall


func _build_village() -> void:
	var houses: Array = [
		[Vector2(-12, -10), Vector3(5, 2.8, 4), Color(0.55, 0.4, 0.26), Color(0.45, 0.22, 0.12)],
		[Vector2(12, -12), Vector3(5, 3.0, 4), Color(0.62, 0.48, 0.32), Color(0.5, 0.26, 0.14)],
		[Vector2(-18, 8), Vector3(4.5, 2.8, 3.8), Color(0.52, 0.38, 0.24), Color(0.4, 0.2, 0.1)],
		[Vector2(14, 12), Vector3(5, 3.0, 4.2), Color(0.6, 0.45, 0.3), Color(0.48, 0.24, 0.12)],
		[Vector2(28, 4), Vector3(5.5, 3.0, 4.4), Color(0.58, 0.44, 0.3), Color(0.45, 0.22, 0.11)],
		[Vector2(-8, -20), Vector3(4.6, 2.8, 4), Color(0.56, 0.42, 0.28), Color(0.42, 0.2, 0.1)],
		[Vector2(-24, -4), Vector3(5, 2.8, 4), Color(0.54, 0.4, 0.26), Color(0.44, 0.22, 0.12)]
	]
	for h_data in houses:
		_make_house(h_data[0], h_data[1], h_data[2], h_data[3], _rng.randf_range(-0.2, 0.2))

	# Market stalls in Kyauktan Village.
	_make_stall(Vector2(18, -14), Color(0.8, 0.6, 0.2))
	_make_stall(Vector2(24, -12), Color(0.7, 0.3, 0.25))
	_make_stall(Vector2(22, -19), Color(0.3, 0.55, 0.35))

	# Wooden dock reaching toward the river.
	var dock: Node3D = Node3D.new()
	var dock_loc: Dictionary = DataDB.get_location("river_dock")
	var dx: float = float(dock_loc.get("x", -48))
	var dz: float = float(dock_loc.get("z", 10))
	dock.position = Vector3(dx, WorldInfo.get_height(dx, dz) + 0.15, dz)
	add_child(dock)
	for i in range(6):
		_add_box(dock, Vector3(1.6, 0.14, 3.2), Color(0.45, 0.32, 0.2), Vector3(-float(i) * 1.8, 0.05, 0))
	for i in range(4):
		_add_box(dock, Vector3(0.16, 1.4, 0.16), Color(0.35, 0.24, 0.14), Vector3(-float(i) * 2.6, -0.5, 1.4))

	# Kiln / village landmark totem.
	var totem: Node3D = Node3D.new()
	totem.position = Vector3(2, WorldInfo.get_height(2, 0), 0)
	add_child(totem)
	_add_box(totem, Vector3(0.5, 3.2, 0.5), Color(0.75, 0.58, 0.2), Vector3(0, 1.6, 0), Color(0.35, 0.25, 0.05))
	_add_cone(totem, 0.9, 0.9, Color(0.85, 0.68, 0.25), Vector3(0, 3.6, 0), 6)


func _build_region_clusters() -> void:
	for reg in DataDB.region_list:
		var rid: String = str(reg.get("id", ""))
		if rid == "green_valley":
			continue
		var root: Node3D = Node3D.new()
		root.name = "Region_" + rid
		add_child(root)
		region_roots[rid] = root
		for loc in reg.get("locations", []):
			var ltype: String = str(loc.get("type", ""))
			var lx: float = float(loc.get("x", 0))
			var lz: float = float(loc.get("z", 0))
			if ltype in ["village", "town", "camp"]:
				for i in range(4):
					var ang: float = float(i) * TAU / 4.0 + 0.4
					var hx: float = lx + cos(ang) * 9.0
					var hz: float = lz + sin(ang) * 9.0
					_add_static_house(root, hx, hz, Color(0.58, 0.44, 0.3))
				_add_box(root, Vector3(1.2, 2.0, 1.2), Color(0.4, 0.45, 0.5), Vector3(lx, WorldInfo.get_height(lx, lz) + 1.0, lz))
			elif ltype in ["cave", "landmark", "hidden", "endgame"]:
				_add_box(root, Vector3(1.4, 4.5, 1.4), Color(0.5, 0.5, 0.52), Vector3(lx, WorldInfo.get_height(lx, lz) + 2.2, lz))
				_add_box(root, Vector3(0.4, 0.4, 0.4), Color(1.0, 0.75, 0.3), Vector3(lx + 2.0, WorldInfo.get_height(lx + 2, lz) + 1.2, lz), Color(0.8, 0.5, 0.1))
			elif ltype in ["garage", "plantation", "fishing", "dock"]:
				_add_box(root, Vector3(4.0, 2.4, 4.0), Color(0.5, 0.42, 0.3), Vector3(lx, WorldInfo.get_height(lx, lz) + 1.2, lz))
			elif ltype == "lake":
				# Small pier at the lake edge.
				_add_box(root, Vector3(2.0, 0.15, 4.0), Color(0.45, 0.32, 0.2), Vector3(lx, WorldInfo.water_level + 0.15, lz))


func _add_static_house(root: Node3D, x: float, z: float, color: Color) -> void:
	var y: float = WorldInfo.get_height(x, z)
	var house: Node3D = Node3D.new()
	house.position = Vector3(x, y, z)
	root.add_child(house)
	_add_box(house, Vector3(4.4, 2.6, 3.8), color, Vector3(0, 1.3, 0))
	_add_cone(house, 3.4, 1.6, Color(0.42, 0.21, 0.11), Vector3(0, 3.4, 0), 4).rotation.y = PI * 0.25


func _pickup_mesh(item_id: String) -> MeshInstance3D:
	var it: Dictionary = DataDB.get_item(item_id)
	var category: String = str(it.get("category", "material"))
	var color: Color = Color(str(it.get("color", "#c9a227")))
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: Mesh
	if category in ["food", "crop", "seed", "material", "quest"]:
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.26
		sph.height = 0.52
		sph.radial_segments = 6
		sph.rings = 3
		mesh = sph
	else:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.42, 0.42, 0.42)
		mesh = box
	mi.mesh = mesh
	mi.material_override = _make_material(color, Color(color.r * 0.25, color.g * 0.25, color.b * 0.15))
	return mi


func _add_pickup(item_id: String, x: float, z: float, unique: bool = false) -> void:
	if WorldInfo.is_water(x, z):
		x += 6.0
	var node: Node3D = Node3D.new()
	node.position = Vector3(x, WorldInfo.get_height(x, z) + 0.45, z)
	var mi: MeshInstance3D = _pickup_mesh(item_id)
	node.add_child(mi)
	add_child(node)
	pickups.append({"item": item_id, "x": x, "z": z, "node": node, "available": true, "respawn": 0.0, "unique": unique})


func _scatter_pickups(item_id: String, center_x: float, center_z: float, count: int, radius: float, unique: bool = false) -> void:
	for i in range(count):
		var ang: float = _rng.randf_range(0.0, TAU)
		var rad: float = _rng.randf_range(radius * 0.35, radius)
		var x: float = center_x + cos(ang) * rad
		var z: float = center_z + sin(ang) * rad
		if WorldInfo.is_water(x, z):
			x = center_x - cos(ang) * rad * 0.6
			z = center_z - sin(ang) * rad * 0.6
		_add_pickup(item_id, x, z, unique)


func _spawn_pickups() -> void:
	# Green Valley starter resources.
	_scatter_pickups("bamboo", 48, 34, 7, 15)
	_scatter_pickups("bamboo", -30, 26, 3, 10)
	_scatter_pickups("wood", 34, 22, 6, 14)
	_scatter_pickups("wood", -12, -16, 4, 10)
	_scatter_pickups("stone", -38, -10, 6, 12)
	_scatter_pickups("stone", 20, 24, 4, 10)
	_scatter_pickups("herb", -22, 36, 7, 15)
	_scatter_pickups("herb", 6, 32, 4, 10)
	_scatter_pickups("clay", -44, 22, 5, 8)
	_scatter_pickups("iron_scrap", 40, -8, 4, 9)
	_scatter_pickups("banana", 24, 26, 4, 10)
	_scatter_pickups("mango", 32, 8, 4, 10)
	_scatter_pickups("water_bottle", 14, 6, 2, 4)

	# Resource pickups around every other region so exploring is rewarding.
	for reg in DataDB.region_list:
		var rid: String = str(reg.get("id", ""))
		if rid == "green_valley":
			continue
		var c: Dictionary = reg.get("center", {"x": 0, "z": 0})
		var cx: float = float(c.get("x", 0))
		var cz: float = float(c.get("z", 0))
		_scatter_pickups("wood", cx, cz, 6, 45)
		_scatter_pickups("stone", cx, cz, 5, 45)
		_scatter_pickups("herb", cx, cz, 6, 45)
		_scatter_pickups("bamboo", cx, cz, 5, 45)
		_scatter_pickups("iron_scrap", cx, cz, 3, 45)
		_scatter_pickups("clay", cx, cz, 3, 45)
		if rid == "deep_jungle":
			_scatter_pickups("banana", 330, -190, 5, 40)
			_scatter_pickups("mango", 330, -190, 5, 40)

	# Quest item in Echo Cave.
	var cave: Dictionary = DataDB.get_location("echo_cave")
	if not cave.is_empty():
		_add_pickup("grandfather_journal", float(cave.get("x", 0)) + 2.0, float(cave.get("z", 0)) + 1.0, true)


func _on_building_placed(_item_id: String) -> void:
	_rebuild_buildings()


func _rebuild_buildings() -> void:
	for uid in building_nodes.keys():
		var n: Node3D = building_nodes[uid]
		n.queue_free()
	building_nodes.clear()
	for b in GameState.buildings:
		_spawn_building_visual(b)


func _spawn_building_visual(b: Dictionary) -> void:
	var item_id: String = str(b.get("item", ""))
	var def: Dictionary = BuildingSystem.PLACEABLES.get(item_id, {})
	var node: Node3D = Node3D.new()
	var x: float = float(b.get("x", 0))
	var z: float = float(b.get("z", 0))
	node.position = Vector3(x, WorldInfo.get_height(x, z), z)
	node.rotation.y = float(b.get("rot", 0))
	add_child(node)
	match item_id:
		"campfire_kit":
			_add_box(node, Vector3(0.9, 0.25, 0.9), Color(0.4, 0.26, 0.14), Vector3(0, 0.15, 0))
			var flame: MeshInstance3D = _add_cone(node, 0.35, 0.7, Color(1.0, 0.55, 0.15), Vector3(0, 0.6, 0), 5)
			flame.material_override = _make_material(Color(1.0, 0.5, 0.1), Color(1.0, 0.45, 0.08))
		"chest":
			_add_box(node, Vector3(0.9, 0.7, 0.6), Color(0.55, 0.37, 0.2), Vector3(0, 0.35, 0))
			_add_box(node, Vector3(0.95, 0.12, 0.65), Color(0.3, 0.2, 0.1), Vector3(0, 0.62, 0))
		"shelter":
			for corner in [Vector3(-1.6, 0, -1.3), Vector3(1.6, 0, -1.3), Vector3(-1.6, 0, 1.3), Vector3(1.6, 0, 1.3)]:
				_add_box(node, Vector3(0.14, 2.2, 0.14), Color(0.55, 0.44, 0.22), corner + Vector3(0, 1.1, 0))
			_add_cone(node, 2.6, 1.2, Color(0.68, 0.58, 0.32), Vector3(0, 2.7, 0), 4).rotation.y = PI * 0.25
			_add_box(node, Vector3(2.4, 0.15, 1.8), Color(0.45, 0.35, 0.2), Vector3(0, 0.15, 0))
		"fence":
			_add_box(node, Vector3(1.6, 0.12, 0.12), Color(0.65, 0.52, 0.28), Vector3(0, 0.7, 0))
			_add_box(node, Vector3(0.12, 1.0, 0.12), Color(0.65, 0.52, 0.28), Vector3(-0.7, 0.5, 0))
			_add_box(node, Vector3(0.12, 1.0, 0.12), Color(0.65, 0.52, 0.28), Vector3(0.7, 0.5, 0))
		_:
			_add_box(node, Vector3(0.8, 0.8, 0.8), Color(0.6, 0.5, 0.3), Vector3(0, 0.4, 0))
	building_nodes[str(b.get("uid", ""))] = node


func _build_plot_visuals() -> void:
	farming.ensure_default_plots()
	for pid in plot_nodes.keys():
		var old: Node3D = plot_nodes[pid]
		old.queue_free()
	plot_nodes.clear()
	for pid in GameState.farm_plots.keys():
		var plot: Dictionary = GameState.farm_plots[pid]
		var x: float = float(plot.get("x", 0))
		var z: float = float(plot.get("z", 0))
		var node: Node3D = Node3D.new()
		node.position = Vector3(x, WorldInfo.get_height(x, z) + 0.06, z)
		add_child(node)
		var soil: MeshInstance3D = _add_box(node, Vector3(3.2, 0.16, 3.2), Color(0.35, 0.25, 0.16), Vector3(0, 0, 0))
		soil.name = "Soil"
		var plant: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.12
		cyl.bottom_radius = 0.18
		cyl.height = 0.9
		cyl.radial_segments = 5
		plant.mesh = cyl
		plant.position = Vector3(0, 0.45, 0)
		plant.material_override = _make_material(Color(0.3, 0.62, 0.25))
		node.add_child(plant)
		plot_nodes[pid] = node
	_refresh_plot_visuals()


func _refresh_plot_visuals() -> void:
	for pid in plot_nodes.keys():
		var node: Node3D = plot_nodes[pid]
		var plot: Dictionary = GameState.farm_plots.get(pid, {})
		var soil: Node3D = node.get_node_or_null("Soil")
		if soil != null:
			var tilled: bool = bool(plot.get("tilled", false)) or str(plot.get("crop", "")) != ""
			soil.visible = tilled
		var plant: MeshInstance3D = null
		for child in node.get_children():
			if child is MeshInstance3D and child != soil:
				plant = child
		if plant == null:
			continue
		var crop_id: String = str(plot.get("crop", ""))
		if crop_id == "":
			plant.visible = false
			continue
		plant.visible = true
		var stage: int = farming.get_stage(plot)
		var scale_y: float = 0.35 + float(stage) * 0.35
		plant.scale = Vector3(0.7 + float(stage) * 0.25, scale_y, 0.7 + float(stage) * 0.25)
		var mat: StandardMaterial3D = plant.material_override
		if stage >= 3:
			mat.albedo_color = Color(0.9, 0.78, 0.25)
		else:
			mat.albedo_color = Color(0.3, 0.62, 0.25)


func _spawn_npcs() -> void:
	for npc_data in DataDB.npc_list:
		var npc: NPC = NPC.new()
		add_child(npc)
		npc.setup(npc_data, player)
		npc.set_active(false)
		npcs[str(npc_data.get("id", ""))] = npc


func _spawn_animals() -> void:
	for animal_data in DataDB.animal_list:
		var habitats: Array = animal_data.get("habitats", [])
		var per_habitat: int = int(animal_data.get("count", 2))
		for h_index in range(habitats.size()):
			var habitat: Dictionary = habitats[h_index]
			# Keep low-end devices light: cap total instances per habitat.
			var actual_count: int = min(per_habitat, 3)
			for i in range(actual_count):
				var animal: Animal = Animal.new()
				add_child(animal)
				animal.setup(animal_data, habitat, h_index * 10 + i, player)
				animal.set_active(false)
				animals.append(animal)


func _spawn_vehicles() -> void:
	for v_data in DataDB.vehicle_list:
		var vid: String = str(v_data.get("id", ""))
		var vehicle: Vehicle = Vehicle.new()
		add_child(vehicle)
		vehicle.setup(v_data)
		vehicle.set_active(false)
		vehicles[vid] = vehicle


func _on_time_changed(hour: float, day: int) -> void:
	_env_accum = 99.0
	if day != _last_day:
		_last_day = day
		Economy.restock_all()
		# Respawn gathered resources for the new day.
		for p in pickups:
			if not bool(p["unique"]) and not bool(p["available"]):
				p["available"] = true
				p["respawn"] = 0.0
				p["node"].visible = true


func on_game_loaded() -> void:
	_last_day = GameState.day
	if farming == null:
		return
	farming.ensure_default_plots()
	_build_plot_visuals()
	_rebuild_buildings()
	for p in pickups:
		if not bool(p["unique"]):
			p["available"] = true
			p["respawn"] = 0.0
			p["node"].visible = true
	for vid in vehicles.keys():
		var v: Vehicle = vehicles[vid]
		if v.driver == null:
			v.fuel = float(GameState.vehicle_state.get(vid, {}).get("fuel", v.fuel_capacity))
			v.damage = float(GameState.vehicle_state.get(vid, {}).get("damage", 0.0))
			v.owned = bool(GameState.vehicle_state.get(vid, {}).get("owned", false))
	_update_environment()


func _process(delta: float) -> void:
	if not GameState.in_game or player == null or GameState.paused:
		return
	var pos: Vector3 = player.global_position
	chunks.update_center(pos)

	_update_accum += delta
	if _update_accum >= 0.25:
		_update_accum = 0.0
		_update_activation(pos)
		_refresh_plot_visuals()

	_loc_accum += delta
	if _loc_accum >= 0.4:
		_loc_accum = 0.0
		_update_location(pos)

	_env_accum += delta
	if _env_accum >= 0.5:
		_env_accum = 0.0
		_update_environment()

	farming.update(delta, GameState.weather == "rain" or GameState.weather == "heavy_rain" or GameState.weather == "storm")
	_update_weather(delta)

	if fishing_timer > 0.0:
		fishing_timer -= delta
		if fishing_timer <= 0.0:
			fishing_timer = 0.0
			if player.current_vehicle == null:
				fishing.catch_fish(player.global_position)

	_prompt_accum += delta
	if _prompt_accum >= 0.15:
		_prompt_accum = 0.0
		_interaction = _find_interaction()
		prompt_text = str(_interaction.get("prompt", ""))


func _update_activation(pos: Vector3) -> void:
	for npc_id in npcs.keys():
		var npc: NPC = npcs[npc_id]
		var d: float = npc.global_position.distance_to(pos)
		npc.set_active(d < 90.0)
		if d < 90.0:
			npc.refresh_marker()
	for animal in animals:
		var d2: float = animal.global_position.distance_to(pos)
		animal.set_active(d2 < 95.0)
	for vid in vehicles.keys():
		var v: Vehicle = vehicles[vid]
		var d3: float = v.global_position.distance_to(pos)
		v.set_active(d3 < 170.0 or v.driver != null)
	for rid in region_roots.keys():
		var root: Node3D = region_roots[rid]
		var center: Vector2 = WorldInfo.get_region_center(rid)
		var d4: float = Vector2(pos.x, pos.z).distance_to(center)
		root.visible = d4 < 330.0
	for i in range(pickups.size()):
		var p: Dictionary = pickups[i]
		var d5: float = Vector2(pos.x, pos.z).distance_to(Vector2(float(p["x"]), float(p["z"])))
		var node: Node3D = p["node"]
		node.visible = bool(p["available"]) and d5 < 120.0
		if not bool(p["available"]) and float(p["respawn"]) > 0.0:
			p["respawn"] = float(p["respawn"]) - 0.05
			if float(p["respawn"]) <= 0.0:
				p["available"] = true
				node.visible = true


func _update_location(pos: Vector3) -> void:
	var region_id: String = WorldInfo.get_region_id_at(pos.x, pos.z)
	if region_id != GameState.current_region:
		GameState.current_region = region_id
		var reg: Dictionary = DataDB.get_region(region_id)
		Events.region_changed.emit(region_id)
		Events.notify.emit("Entering " + str(reg.get("name", region_id)))

	var found_id: String = ""
	for loc in WorldInfo.get_all_locations():
		var lx: float = float(loc.get("x", 0))
		var lz: float = float(loc.get("z", 0))
		var r: float = float(loc.get("radius", 10)) + 6.0
		var dx: float = pos.x - lx
		var dz: float = pos.z - lz
		if dx * dx + dz * dz <= r * r:
			found_id = str(loc.get("id", ""))
			break
	if found_id != _current_location:
		_current_location = found_id
		if found_id != "":
			GameState.discover_location(found_id)
			var loc_data: Dictionary = DataDB.get_location(found_id)
			Events.location_visited.emit(found_id)
			if not bool(loc_data.get("hidden", false)):
				Events.notify.emit("Location: " + str(loc_data.get("name", found_id)))


func _update_weather(delta: float) -> void:
	if float(GameState.hour) < 0.0:
		return
	_weather_timer -= delta
	if _weather_timer <= 0.0:
		_weather_timer = _rng.randf_range(100.0, 220.0)
		var roll: int = _rng.randi_range(1, 100)
		var new_weather: String = "sunny"
		if roll <= 42:
			new_weather = "sunny"
		elif roll <= 68:
			new_weather = "cloudy"
		elif roll <= 86:
			new_weather = "rain"
		elif roll <= 93:
			new_weather = "heavy_rain"
		elif roll <= 98:
			new_weather = "fog"
		else:
			new_weather = "storm" if GameState.quality != "low" else "heavy_rain"
		if new_weather != GameState.weather:
			GameState.weather = new_weather
			Events.weather_changed.emit(new_weather)
			Events.notify.emit("Weather: " + new_weather.capitalize())


func _update_environment() -> void:
	if env == null:
		return
	var hour: float = GameState.hour
	var daylight: float = sin((hour - 6.0) / 12.0 * PI)
	daylight = clamp(daylight, -1.0, 1.0)
	var day_factor: float = clamp(daylight, 0.0, 1.0)
	var dusk_factor: float = clamp(1.0 - abs(daylight) * 4.0, 0.0, 1.0) * (1.0 if daylight > -0.2 else 0.0)
	var weather: String = GameState.weather

	var sun_energy: float = 0.05 + day_factor * 1.15
	var sun_elev: float = -daylight * 70.0
	sun.rotation_degrees = Vector3(sun_elev, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.85).lerp(Color(1.0, 0.62, 0.35), dusk_factor * 0.7)
	sun.light_energy = sun_energy * (0.55 if weather in ["cloudy", "rain", "heavy_rain", "storm"] else (0.75 if weather == "fog" else 1.0))

	# Sky palette.
	var top_day: Color = Color(0.28, 0.52, 0.84)
	var top_dusk: Color = Color(0.42, 0.3, 0.44)
	var top_night: Color = Color(0.02, 0.03, 0.08)
	var top: Color = top_night.lerp(top_day, day_factor)
	if dusk_factor > 0.0:
		top = top.lerp(top_dusk, dusk_factor * 0.7)
	var horizon: Color = Color(0.72, 0.8, 0.88).lerp(Color(0.9, 0.55, 0.35), dusk_factor * 0.75)
	horizon = Color(0.08, 0.1, 0.16).lerp(horizon, clamp(day_factor + dusk_factor * 0.4, 0.0, 1.0))
	if weather in ["cloudy", "rain", "heavy_rain", "storm"]:
		top = top.lerp(Color(0.3, 0.34, 0.4), 0.55)
		horizon = horizon.lerp(Color(0.45, 0.48, 0.52), 0.55)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = horizon
	sky_mat.ground_horizon_color = horizon.darkened(0.15)

	env.ambient_light_energy = 0.14 + day_factor * 0.42
	env.ambient_light_color = Color(0.2, 0.25, 0.4).lerp(Color(0.65, 0.72, 0.85), day_factor)

	var fog_density: float = 0.0018
	if weather == "fog":
		fog_density = 0.02
	elif weather == "heavy_rain":
		fog_density = 0.009
	elif weather == "rain":
		fog_density = 0.005
	elif weather == "storm":
		fog_density = 0.011
	elif weather == "cloudy":
		fog_density = 0.003
	if float(GameState.hour) < 5.5 or float(GameState.hour) > 19.5:
		fog_density += 0.001
	env.fog_density = fog_density
	env.fog_light_color = horizon

	if rain_particles != null:
		var raining: bool = weather in ["rain", "heavy_rain", "storm"]
		rain_particles.emitting = raining
		rain_particles.visible = raining
		if raining and player != null:
			rain_particles.global_position = player.global_position + Vector3(0, 12, 0)


func _update_rain_position() -> void:
	pass


func _find_interaction() -> Dictionary:
	if player == null:
		return {}
	if player.current_vehicle != null and is_instance_valid(player.current_vehicle):
		return {"type": "exit_vehicle", "prompt": "Exit " + player.current_vehicle.get_display_name()}
	var pos: Vector3 = player.global_position

	# NPCs.
	var best_npc: NPC = null
	var best_npc_d: float = 3.4
	for npc_id in npcs.keys():
		var npc: NPC = npcs[npc_id]
		if not npc.active:
			continue
		var d: float = npc.global_position.distance_to(pos)
		if d < best_npc_d:
			best_npc_d = d
			best_npc = npc
	if best_npc != null:
		return {"type": "npc", "id": best_npc.npc_id, "prompt": "Talk to " + str(best_npc.data.get("name", best_npc.npc_id))}

	# Vehicles.
	var best_vehicle: Vehicle = null
	var best_vehicle_d: float = 3.6
	for vid in vehicles.keys():
		var v: Vehicle = vehicles[vid]
		if v.driver != null:
			continue
		var d: float = v.global_position.distance_to(pos)
		if d < best_vehicle_d:
			best_vehicle_d = d
			best_vehicle = v
	if best_vehicle != null:
		return {"type": "vehicle", "id": best_vehicle.vehicle_id, "prompt": "Enter " + best_vehicle.get_display_name()}

	# Pickups.
	var best_pickup: int = -1
	var best_pickup_d: float = 2.8
	for i in range(pickups.size()):
		var p: Dictionary = pickups[i]
		if not bool(p["available"]):
			continue
		var d: float = Vector2(pos.x, pos.z).distance_to(Vector2(float(p["x"]), float(p["z"])))
		if d < best_pickup_d:
			best_pickup_d = d
			best_pickup = i
	if best_pickup >= 0:
		return {"type": "pickup", "index": best_pickup, "prompt": "Gather " + DataDB.get_item_name(str(pickups[best_pickup]["item"]))}

	# Farm plots.
	var plot_id: String = farming.find_nearest_plot(pos, 3.0)
	if plot_id != "":
		var plot: Dictionary = farming.get_plot(plot_id)
		var prompt: String = "Tend plot"
		if bool(plot.get("ready", false)):
			prompt = "Harvest " + str(plot.get("crop", ""))
		elif str(plot.get("crop", "")) == "":
			if not bool(plot.get("tilled", false)):
				prompt = "Till soil (Hoe)"
			else:
				prompt = "Plant seed"
		elif not bool(plot.get("watered", false)):
			prompt = "Water crops"
		else:
			prompt = "Crops growing..."
		return {"type": "plot", "id": plot_id, "prompt": prompt}

	# Placed buildings.
	var b: Dictionary = BuildingSystem.find_nearest_building(pos, 3.2, false)
	if not b.is_empty():
		var item_id: String = str(b.get("item", ""))
		var def: Dictionary = BuildingSystem.PLACEABLES.get(item_id, {})
		if bool(def.get("rest", false)):
			return {"type": "building_rest", "id": str(b.get("uid", "")), "prompt": "Rest at Shelter"}
		elif item_id == "chest":
			return {"type": "building_chest", "id": str(b.get("uid", "")), "prompt": "Check Storage Chest"}
		elif item_id == "campfire_kit":
			return {"type": "building_campfire", "id": str(b.get("uid", "")), "prompt": "Warm hands at Campfire"}

	# Fishing.
	if fishing_timer > 0.0:
		return {"type": "fishing", "prompt": "Fishing..."}
	var fish_check: Dictionary = fishing.can_fish_at(pos)
	if bool(fish_check.get("ok", false)):
		return {"type": "fishing", "prompt": "Cast line (Fish)"}
	return {}


func try_interact(player_ref: Player) -> void:
	if not GameState.in_game:
		return
	var inter: Dictionary = _find_interaction()
	if inter.is_empty():
		Events.notify.emit("Nothing to interact with here.")
		return
	match str(inter.get("type", "")):
		"exit_vehicle":
			if player_ref.current_vehicle != null:
				player_ref.current_vehicle.exit()
		"npc":
			var npc_id: String = str(inter.get("id", ""))
			if npcs.has(npc_id):
				npcs[npc_id].interact()
				npc_interaction.emit(npc_id)
		"vehicle":
			var vid: String = str(inter.get("id", ""))
			if vehicles.has(vid):
				vehicles[vid].enter(player_ref)
		"pickup":
			_collect_pickup(int(inter.get("index", -1)))
		"plot":
			farming.interact_plot(str(inter.get("id", "")))
			_refresh_plot_visuals()
		"building_rest":
			_rest_at_shelter()
		"building_chest":
			Events.notify.emit("Your storage chest is safely kept at camp.")
		"building_campfire":
			Events.notify.emit("Campfire warmth restores your spirit. Cooking is available in Craft.")
		"fishing":
			if fishing_timer <= 0.0:
				var check: Dictionary = fishing.can_fish_at(player_ref.global_position)
				if bool(check.get("ok", false)):
					fishing_timer = 1.8
					Events.notify.emit(str(check.get("message", "Cast your line...")))
				else:
					Events.notify.emit(str(check.get("message", "Cannot fish here.")))


func try_action(player_ref: Player) -> void:
	if player_ref.current_vehicle != null:
		Events.notify.emit("Press Interact to leave the vehicle.")
		return
	var pos: Vector3 = player_ref.global_position
	var fish_check: Dictionary = fishing.can_fish_at(pos)
	if bool(fish_check.get("ok", false)):
		try_interact(player_ref)
		return
	var best_pickup: int = -1
	var best_d: float = 4.5
	for i in range(pickups.size()):
		var p: Dictionary = pickups[i]
		if not bool(p["available"]):
			continue
		var d: float = Vector2(pos.x, pos.z).distance_to(Vector2(float(p["x"]), float(p["z"])))
		if d < best_d:
			best_d = d
			best_pickup = i
	if best_pickup >= 0:
		_collect_pickup(best_pickup)
		return
	player_ref.request_emote()
	Events.notify.emit("You greet the valley.")


func _collect_pickup(index: int) -> void:
	if index < 0 or index >= pickups.size():
		return
	var p: Dictionary = pickups[index]
	if not bool(p["available"]):
		return
	var item_id: String = str(p["item"])
	var added: int = GameState.add_item(item_id, 1)
	if added <= 0:
		Events.notify.emit("Inventory full!")
		return
	p["available"] = false
	p["node"].visible = false
	p["respawn"] = -1.0 if bool(p["unique"]) else 150.0
	if _pickup_player != null:
		_pickup_player.play()
	Events.notify.emit("Collected " + DataDB.get_item_name(item_id))


func _rest_at_shelter() -> void:
	GameState.change_stat("health", 100.0)
	GameState.change_stat("stamina", 100.0)
	GameState.change_stat("hunger", 30.0)
	GameState.change_stat("thirst", 30.0)
	if GameState.hour < 6.0:
		GameState.hour = 6.0
	else:
		GameState.day += 1
		GameState.hour = 6.0
	Events.notify.emit("You rest until morning. Progress saved.")
	GameState.save_game(1)
	_update_environment()


func get_prompt() -> String:
	return prompt_text


func has_campfire_near(pos: Vector3, radius: float = 6.0) -> bool:
	for b in GameState.buildings:
		if str(b.get("item", "")) == "campfire_kit":
			var dx: float = float(b.get("x", 0)) - pos.x
			var dz: float = float(b.get("z", 0)) - pos.z
			if sqrt(dx * dx + dz * dz) <= radius:
				return true
	for reg in DataDB.region_list:
		for loc in reg.get("locations", []):
			if str(loc.get("type", "")) == "camp":
				var dx2: float = float(loc.get("x", 0)) - pos.x
				var dz2: float = float(loc.get("z", 0)) - pos.z
				if sqrt(dx2 * dx2 + dz2 * dz2) <= radius:
					return true
	return false
