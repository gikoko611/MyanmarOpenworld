extends Node
## World math and region queries (autoload "WorldInfo").
## Provides deterministic terrain height so every system (player, NPC, animals,
## vehicles, chunks) agrees on the ground level without loading the whole map.

var world_seed: int = 20260214
var water_level: float = -1.0
var world_size: float = 1800.0
var spawn_point: Vector2 = Vector2(0, 6)

var _noise_big: FastNoiseLite
var _noise_detail: FastNoiseLite
var _region_list: Array = []
var _locations: Array = []
var _chunk_cache: Dictionary = {}


func _ready() -> void:
	configure(world_seed)


func configure(new_seed: int) -> void:
	world_seed = new_seed
	_chunk_cache.clear()
	_noise_big = FastNoiseLite.new()
	_noise_big.seed = world_seed
	_noise_big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise_big.frequency = 0.006
	_noise_big.fractal_octaves = 3
	_noise_big.fractal_gain = 0.45

	_noise_detail = FastNoiseLite.new()
	_noise_detail.seed = world_seed + 77
	_noise_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise_detail.frequency = 0.025
	_noise_detail.fractal_octaves = 2

	_region_list = DataDB.region_list
	_locations = []
	for reg in _region_list:
		for loc in reg.get("locations", []):
			_locations.append(loc)

	var w: Dictionary = DataDB.world
	water_level = float(w.get("water_level", -1.0))
	world_size = float(w.get("world_size", 1800))
	var sp: Dictionary = w.get("spawn", {"x": 0, "z": 6})
	spawn_point = Vector2(float(sp.get("x", 0)), float(sp.get("z", 6)))


func get_height(x: float, z: float) -> float:
	var total_w: float = 0.0
	var elevation: float = 0.0
	var amplitude: float = 0.0
	var river_factor: float = 0.0

	for reg in _region_list:
		var center: Dictionary = reg.get("center", {})
		var dx: float = x - float(center.get("x", 0))
		var dz: float = z - float(center.get("z", 0))
		var dist: float = sqrt(dx * dx + dz * dz)
		var radius: float = float(reg.get("radius", 200))
		if dist > radius * 1.6:
			continue
		var influence: float = 1.0 - smoothstep(radius * 0.75, radius * 1.6, dist)
		if influence <= 0.001:
			continue
		total_w += influence
		elevation += float(reg.get("elevation", 0.0)) * influence
		amplitude += float(reg.get("amplitude", 1.0)) * influence
		if str(reg.get("biome", "")) == "river":
			river_factor = max(river_factor, influence)

	if total_w <= 0.001:
		total_w = 1.0
	elevation /= total_w
	amplitude /= total_w

	var base: float = _noise_big.get_noise_2d(x, z)
	var detail: float = _noise_detail.get_noise_2d(x, z)
	var h: float = elevation + base * (0.7 + amplitude * 0.6) + detail * 0.35

	# River channel winding through Green Valley down to the south-east.
	var river_center: float = -62.0 + sin(z * 0.018) * 22.0 + sin(z * 0.05) * 5.0
	var rd: float = abs(x - river_center)
	var river_width: float = 20.0
	if z > -260.0 and z < 520.0 and rd < river_width:
		var rt: float = 1.0 - rd / river_width
		h -= rt * rt * 4.5

	# Lake basin in River Lands.
	var lake_x: float = -320.0
	var lake_z: float = 170.0
	var ld: float = sqrt((x - lake_x) * (x - lake_x) + (z - lake_z) * (z - lake_z))
	if ld < 62.0:
		var lt: float = 1.0 - smoothstep(30.0, 62.0, ld)
		h = lerp(h, -3.2, lt)

	# Flatten village and landmark pads AFTER water carving so settlements stay dry.
	for loc in _locations:
		if not bool(loc.get("flatten", false)):
			continue
		var lx: float = float(loc.get("x", 0))
		var lz: float = float(loc.get("z", 0))
		var fr: float = float(loc.get("flatten_radius", 20))
		var d: float = sqrt((x - lx) * (x - lx) + (z - lz) * (z - lz))
		if d < fr:
			var t: float = 1.0 - smoothstep(fr * 0.55, fr, d)
			h = lerp(h, float(loc.get("elevation", 0.0)), t)

	# Safety clamp to keep walkable world within reasonable bounds.
	if x < -world_size * 0.5 or x > world_size * 0.5 or z < -world_size * 0.5 or z > world_size * 0.5:
		h = max(h, 18.0)
	return h


func get_region_at(x: float, z: float) -> Dictionary:
	var best: Dictionary = {}
	var best_dist: float = 1e9
	for reg in _region_list:
		var center: Dictionary = reg.get("center", {})
		var dx: float = x - float(center.get("x", 0))
		var dz: float = z - float(center.get("z", 0))
		var dist: float = sqrt(dx * dx + dz * dz)
		if dist <= float(reg.get("radius", 200)):
			return reg
		if dist < best_dist:
			best_dist = dist
			best = reg
	return best


func get_region_id_at(x: float, z: float) -> String:
	var reg: Dictionary = get_region_at(x, z)
	return str(reg.get("id", "green_valley"))


func get_region_center(region_id: String) -> Vector2:
	var reg: Dictionary = DataDB.get_region(region_id)
	var c: Dictionary = reg.get("center", {"x": 0, "z": 0})
	return Vector2(float(c.get("x", 0)), float(c.get("z", 0)))


func get_location(id: String) -> Dictionary:
	return DataDB.get_location(id)


func get_location_pos(id: String) -> Vector3:
	var loc: Dictionary = DataDB.get_location(id)
	if loc.is_empty():
		return Vector3.ZERO
	var x: float = float(loc.get("x", 0))
	var z: float = float(loc.get("z", 0))
	return Vector3(x, get_height(x, z), z)


func get_all_locations() -> Array:
	return _locations


func is_water(x: float, z: float) -> bool:
	return get_height(x, z) < water_level - 0.15


func is_in_bounds(x: float, z: float) -> bool:
	var half: float = world_size * 0.5
	return x > -half and x < half and z > -half and z < half
