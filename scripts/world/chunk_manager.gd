class_name ChunkManager
extends Node3D
## Streaming terrain chunks around the player. Each chunk is a low-poly
## vertex-coloured height mesh with a small MultiMesh tree scatter.
## Only chunks within VIEW_RADIUS are loaded in memory.

const CHUNK_SIZE := 64.0
const CHUNK_CELLS := 12
const VIEW_RADIUS := 2
const MAX_BUILDS_PER_FRAME := 1

var chunks: Dictionary = {}          # Vector2i -> Node3D
var _queue: Array = []
var _center_key: Vector2i = Vector2i(9999, 9999)
var _terrain_material: StandardMaterial3D
var _tree_material: StandardMaterial3D
var _tree_mesh: CylinderMesh


func _ready() -> void:
	_terrain_material = StandardMaterial3D.new()
	_terrain_material.vertex_color_use_as_albedo = true
	_terrain_material.roughness = 0.95
	_terrain_material.metallic = 0.0
	_terrain_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	_tree_material = StandardMaterial3D.new()
	_tree_material.albedo_color = Color(0.16, 0.36, 0.14)
	_tree_material.roughness = 1.0
	_tree_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	_tree_mesh = CylinderMesh.new()
	_tree_mesh.top_radius = 0.0
	_tree_mesh.bottom_radius = 1.35
	_tree_mesh.height = 3.6
	_tree_mesh.radial_segments = 6
	_tree_mesh.rings = 1


func update_center(pos: Vector3) -> void:
	var cx: int = int(round(pos.x / CHUNK_SIZE))
	var cz: int = int(round(pos.z / CHUNK_SIZE))
	var key: Vector2i = Vector2i(cx, cz)
	if key == _center_key:
		return
	_center_key = key
	_queue.clear()
	var needed: Dictionary = {}
	for dz in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
		for dx in range(-VIEW_RADIUS, VIEW_RADIUS + 1):
			var k: Vector2i = Vector2i(cx + dx, cz + dz)
			needed[k] = true
			if not chunks.has(k) and not _queue.has(k):
				_queue.append(k)
	# Remove far chunks to keep memory low.
	for k in chunks.keys():
		if not needed.has(k):
			var node: Node3D = chunks[k]
			node.queue_free()
			chunks.erase(k)
	# Sort nearest first.
	_queue.sort_custom(func(a, b): return Vector2(a.x - cx, a.y - cz).length_squared() < Vector2(b.x - cx, b.y - cz).length_squared())


func update_now(pos: Vector3) -> void:
	update_center(pos)
	while not _queue.is_empty():
		_build_chunk(_queue.pop_front())


func clear_all() -> void:
	for k in chunks.keys():
		var node: Node3D = chunks[k]
		node.queue_free()
	chunks.clear()
	_queue.clear()
	_center_key = Vector2i(9999, 9999)


func _process(_delta: float) -> void:
	var built: int = 0
	while built < MAX_BUILDS_PER_FRAME and not _queue.is_empty():
		_build_chunk(_queue.pop_front())
		built += 1


func _build_chunk(key: Vector2i) -> void:
	if chunks.has(key):
		return
	var chunk: Node3D = Node3D.new()
	chunk.name = "Chunk_" + str(key.x) + "_" + str(key.y)
	var center_x: float = float(key.x) * CHUNK_SIZE
	var center_z: float = float(key.y) * CHUNK_SIZE
	chunk.position = Vector3(center_x, 0, center_z)
	add_child(chunk)

	var mesh: ArrayMesh = _build_terrain_mesh(center_x, center_z)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _terrain_material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mi)

	_add_trees(chunk, key, center_x, center_z)
	chunks[key] = chunk


func _build_terrain_mesh(center_x: float, center_z: float) -> ArrayMesh:
	var n: int = CHUNK_CELLS
	var cell: float = CHUNK_SIZE / float(n)
	var half: float = CHUNK_SIZE * 0.5
	var region: Dictionary = WorldInfo.get_region_at(center_x, center_z)
	var grass: Color = Color(str(region.get("grass_color", "#6f9a4a")))
	var soil: Color = Color(str(region.get("soil_color", "#7a6448")))

	# Sample heights once per vertex.
	var heights: Array = []
	var colors: Array = []
	var min_h: float = 9999.0
	var max_h: float = -9999.0
	for j in range(n + 1):
		var row: Array = []
		for i in range(n + 1):
			var lx: float = -half + float(i) * cell
			var lz: float = -half + float(j) * cell
			var h: float = WorldInfo.get_height(center_x + lx, center_z + lz)
			row.append(h)
			min_h = min(min_h, h)
			max_h = max(max_h, h)
		heights.append(row)

	for j in range(n + 1):
		var row_c: Array = []
		for i in range(n + 1):
			var h: float = heights[j][i]
			var t: float = 0.0
			if max_h - min_h > 0.01:
				t = clamp((h - min_h) / (max_h - min_h), 0.0, 1.0)
			var c: Color = grass.lerp(soil, t * 0.55)
			if h < WorldInfo.water_level + 0.4:
				c = c.lerp(Color(0.32, 0.36, 0.28), 0.6)
			# Subtle height-based brightness variation.
			c = c.lightened(clamp(t * 0.18, 0.0, 0.18))
			row_c.append(c)
		colors.append(row_c)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(n):
		for i in range(n):
			var p00: Vector3 = Vector3(-half + float(i) * cell, heights[j][i], -half + float(j) * cell)
			var p10: Vector3 = Vector3(-half + float(i + 1) * cell, heights[j][i + 1], -half + float(j) * cell)
			var p01: Vector3 = Vector3(-half + float(i) * cell, heights[j + 1][i], -half + float(j + 1) * cell)
			var p11: Vector3 = Vector3(-half + float(i + 1) * cell, heights[j + 1][i + 1], -half + float(j + 1) * cell)
			var c00: Color = colors[j][i]
			var c10: Color = colors[j][i + 1]
			var c01: Color = colors[j + 1][i]
			var c11: Color = colors[j + 1][i + 1]
			st.set_color(c00)
			st.add_vertex(p00)
			st.set_color(c10)
			st.add_vertex(p10)
			st.set_color(c01)
			st.add_vertex(p01)
			st.set_color(c10)
			st.add_vertex(p10)
			st.set_color(c11)
			st.add_vertex(p11)
			st.set_color(c01)
			st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _add_trees(chunk: Node3D, key: Vector2i, center_x: float, center_z: float) -> void:
	var region: Dictionary = WorldInfo.get_region_at(center_x, center_z)
	var density: float = float(region.get("tree_density", 0.3))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(key.x * 7919 + key.y * 104729 + 17)
	var count: int = int(clamp(density * 16.0, 0.0, 18.0))
	if count <= 0:
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _tree_mesh
	mm.instance_count = count
	var placed: int = 0
	var attempts: int = 0
	while placed < count and attempts < count * 4:
		attempts += 1
		var lx: float = rng.randf_range(-CHUNK_SIZE * 0.48, CHUNK_SIZE * 0.48)
		var lz: float = rng.randf_range(-CHUNK_SIZE * 0.48, CHUNK_SIZE * 0.48)
		var gx: float = center_x + lx
		var gz: float = center_z + lz
		if WorldInfo.is_water(gx, gz):
			continue
		if _near_settlement(gx, gz):
			continue
		var h: float = WorldInfo.get_height(gx, gz)
		var scale_v: float = rng.randf_range(0.9, 2.0)
		var basis: Basis = Basis.IDENTITY.scaled(Vector3(scale_v, scale_v, scale_v))
		var xform: Transform3D = Transform3D(basis, Vector3(lx, h + 1.5 * scale_v, lz))
		mm.set_instance_transform(placed, xform)
		placed += 1
	if placed == 0:
		return
	mm.instance_count = placed
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _tree_material
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mmi)


func _near_settlement(x: float, z: float) -> bool:
	for reg in DataDB.region_list:
		for loc in reg.get("locations", []):
			if not bool(loc.get("flatten", false)):
				continue
			var dx: float = x - float(loc.get("x", 0))
			var dz: float = z - float(loc.get("z", 0))
			var r: float = float(loc.get("flatten_radius", 16)) * 0.8
			if dx * dx + dz * dz < r * r:
				return true
	return false
