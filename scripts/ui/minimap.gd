class_name MinimapControl
extends Control
## Lightweight local minimap drawn with _draw(). Shows the player, NPCs,
## mission markers, discovered locations and the active waypoint.

var player: Node3D = null
var view_range: float = 130.0
var _accum: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _process(delta: float) -> void:
	_accum += delta
	if _accum >= 0.2:
		_accum = 0.0
		queue_redraw()


func _world_to_map(pos: Vector2) -> Vector2:
	var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.5)
	var rel: Vector2 = pos - _player_pos()
	var scale_f: float = (size.x * 0.5) / view_range
	return center + rel * scale_f


func _player_pos() -> Vector2:
	if player != null and is_instance_valid(player):
		return Vector2(player.global_position.x, player.global_position.z)
	return WorldInfo.spawn_point


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.04, 0.035, 0.025, 0.88), true)
	draw_rect(rect, Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.6), false, 2.0)

	var ppos: Vector2 = _player_pos()
	var scale_f: float = (size.x * 0.5) / view_range

	# Water hint: draw river strip when in Green Valley area.
	var river_center: float = -62.0 + sin(ppos.y * 0.018) * 22.0
	var points: PackedVector2Array = PackedVector2Array()
	for i in range(9):
		var dz: float = -view_range + float(i) * (view_range * 2.0 / 8.0)
		var rz: float = ppos.y + dz
		var rx: float = -62.0 + sin(rz * 0.018) * 22.0
		points.append(_world_to_map(Vector2(rx, rz)))
	if points.size() > 1:
		draw_polyline(points, Color(0.25, 0.55, 0.72, 0.75), 5.0)

	# Regions faint outline when nearby.
	for reg in DataDB.region_list:
		var c: Dictionary = reg.get("center", {})
		var center: Vector2 = Vector2(float(c.get("x", 0)), float(c.get("z", 0)))
		if center.distance_to(ppos) < view_range + float(reg.get("radius", 100)):
			var mp: Vector2 = _world_to_map(center)
			draw_circle(mp, float(reg.get("radius", 100)) * scale_f, Color(0.83, 0.63, 0.23, 0.05))

	# Locations discovered.
	for loc_id in GameState.discovered_locations:
		var loc: Dictionary = DataDB.get_location(loc_id)
		if loc.is_empty():
			continue
		var lp: Vector2 = _world_to_map(Vector2(float(loc.get("x", 0)), float(loc.get("z", 0))))
		if lp.x < -10 or lp.y < -10 or lp.x > size.x + 10 or lp.y > size.y + 10:
			continue
		var loc_type: String = str(loc.get("type", ""))
		var col: Color = UITheme.CHAMPAGNE
		if loc_type in ["village", "town"]:
			col = UITheme.GOLD_BRIGHT
		elif loc_type in ["fishing", "dock", "lake"]:
			col = UITheme.BLUE
		elif loc_type in ["cave", "hidden", "endgame"]:
			col = UITheme.AMBER
		draw_circle(lp, 3.5, col)

	# Mission markers from active missions.
	for mid in GameState.missions.active.keys():
		var m: Dictionary = DataDB.get_mission(mid)
		var mpos: Dictionary = m.get("location", {})
		if mpos.is_empty():
			continue
		var mp2: Vector2 = _world_to_map(Vector2(float(mpos.get("x", 0)), float(mpos.get("z", 0))))
		if mp2.x > 4 and mp2.y > 4 and mp2.x < size.x - 4 and mp2.y < size.y - 4:
			draw_line(mp2 + Vector2(-4, 0), mp2 + Vector2(4, 0), UITheme.AMBER, 2.0)
			draw_line(mp2 + Vector2(0, -4), mp2 + Vector2(0, 4), UITheme.AMBER, 2.0)

	# Waypoint.
	var waypoint_id: String = str(GameState.flags.get("waypoint", ""))
	if waypoint_id != "":
		var wloc: Dictionary = DataDB.get_location(waypoint_id)
		if not wloc.is_empty():
			var wp: Vector2 = _world_to_map(Vector2(float(wloc.get("x", 0)), float(wloc.get("z", 0))))
			var clamped: Vector2 = Vector2(clamp(wp.x, 8.0, size.x - 8.0), clamp(wp.y, 8.0, size.y - 8.0))
			draw_circle(clamped, 4.0, UITheme.AMBER)

	# Player arrow.
	var center: Vector2 = size * 0.5
	var yaw: float = 0.0
	if player != null and is_instance_valid(player):
		yaw = player.yaw
	var fwd: Vector2 = Vector2(-sin(yaw), -cos(yaw))
	var right: Vector2 = Vector2(cos(yaw), -sin(yaw))
	var p1: Vector2 = center + fwd * 8.0
	var p2: Vector2 = center - fwd * 4.0 + right * 4.0
	var p3: Vector2 = center - fwd * 4.0 - right * 4.0
	draw_colored_polygon(PackedVector2Array([p1, p2, p3]), UITheme.GOLD_BRIGHT)

	# North marker.
	draw_line(Vector2(size.x - 14, 10), Vector2(size.x - 14, 22), UITheme.GOLD, 2.0)
	draw_line(Vector2(size.x - 14, 10), Vector2(size.x - 18, 15), UITheme.GOLD, 2.0)
	draw_line(Vector2(size.x - 14, 10), Vector2(size.x - 10, 15), UITheme.GOLD, 2.0)
