class_name MapUI
extends OverlayBase
## Full world map with discovered locations, mission markers and waypoints.

var canvas: MapCanvas = null
var locations_box: VBoxContainer = null
var region_info: Label = null


class MapCanvas:
	extends Control
	var _accum: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(delta: float) -> void:
		_accum += delta
		if _accum >= 0.3:
			_accum = 0.0
			queue_redraw()

	func world_to_map(world_pos: Vector2, map_size: Vector2) -> Vector2:
		var half_world: float = WorldInfo.world_size * 0.5
		var scale_f: float = min(map_size.x, map_size.y) / (WorldInfo.world_size * 1.05)
		return map_size * 0.5 + world_pos * scale_f

	func _draw() -> void:
		var map_size: Vector2 = size
		draw_rect(Rect2(Vector2.ZERO, map_size), Color(0.04, 0.035, 0.02, 0.95), true)
		draw_rect(Rect2(Vector2.ZERO, map_size), Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.6), false, 2.0)

		# Regions.
		for reg in DataDB.region_list:
			var c: Dictionary = reg.get("center", {})
			var center: Vector2 = world_to_map(Vector2(float(c.get("x", 0)), float(c.get("z", 0))), map_size)
			var radius_px: float = float(reg.get("radius", 150)) * (min(map_size.x, map_size.y) / (WorldInfo.world_size * 1.05))
			var discovered_count: int = 0
			for loc in reg.get("locations", []):
				if GameState.discovered_locations.has(str(loc.get("id", ""))):
					discovered_count += 1
			var known: bool = discovered_count > 0 or str(reg.get("id", "")) == "green_valley"
			var fill_col: Color = Color(0.83, 0.63, 0.23, 0.10) if known else Color(0.4, 0.4, 0.4, 0.08)
			draw_circle(center, radius_px, fill_col)
			draw_arc(center, radius_px, 0.0, TAU, 32, Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.35 if known else 0.15), 1.5, true)
			if known:
				var fname: String = str(reg.get("name", ""))
				draw_string(ThemeDB.fallback_font, center - Vector2(60, -radius_px - 6), fname, HORIZONTAL_ALIGNMENT_CENTER, 120, 13, UITheme.GOLD)

		# Roads between region centers (stylised dashed lines).
		var centers: Array = []
		for reg in DataDB.region_list:
			var c2: Dictionary = reg.get("center", {})
			centers.append(world_to_map(Vector2(float(c2.get("x", 0)), float(c2.get("z", 0))), map_size))
		if centers.size() > 1:
			for i in range(centers.size() - 1):
				draw_dashed_line(centers[i], centers[i + 1], Color(0.83, 0.63, 0.23, 0.4), 2.0, 8.0)

		# Discovered locations.
		for loc_id in GameState.discovered_locations:
			var loc: Dictionary = DataDB.get_location(loc_id)
			if loc.is_empty():
				continue
			var lp: Vector2 = world_to_map(Vector2(float(loc.get("x", 0)), float(loc.get("z", 0))), map_size)
			var ltype: String = str(loc.get("type", ""))
			var col: Color = UITheme.CHAMPAGNE
			if ltype in ["village", "town"]:
				col = UITheme.GOLD_BRIGHT
			elif ltype in ["fishing", "dock", "lake"]:
				col = UITheme.BLUE
			elif ltype in ["cave", "hidden", "endgame"]:
				col = UITheme.AMBER
			draw_circle(lp, 4.0, col)
			draw_string(ThemeDB.fallback_font, lp + Vector2(7, 4), str(loc.get("name", loc_id)), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UITheme.TEXT_COLOR)

		# Mission markers.
		for mid in GameState.missions.active.keys():
			var m: Dictionary = DataDB.get_mission(mid)
			var mloc: Dictionary = m.get("location", {})
			if mloc.is_empty():
				continue
			var mp: Vector2 = world_to_map(Vector2(float(mloc.get("x", 0)), float(mloc.get("z", 0))), map_size)
			draw_line(mp + Vector2(-5, 0), mp + Vector2(5, 0), UITheme.AMBER, 2.5)
			draw_line(mp + Vector2(0, -5), mp + Vector2(0, 5), UITheme.AMBER, 2.5)

		# Waypoint.
		var wid: String = str(GameState.flags.get("waypoint", ""))
		if wid != "":
			var wloc: Dictionary = DataDB.get_location(wid)
			if not wloc.is_empty():
				var wp: Vector2 = world_to_map(Vector2(float(wloc.get("x", 0)), float(wloc.get("z", 0))), map_size)
				draw_arc(wp, 7.0, 0.0, TAU, 16, UITheme.AMBER, 2.5, true)

		# Player.
		var ppos: Vector2 = Vector2(float(GameState.player_pos[0]), float(GameState.player_pos[2]))
		var pp: Vector2 = world_to_map(ppos, map_size)
		draw_circle(pp, 5.0, UITheme.GOLD_BRIGHT)
		draw_arc(pp, 9.0, 0.0, TAU, 16, UITheme.GOLD_BRIGHT, 1.5, true)


func _ready() -> void:
	_init_overlay("World Map - The Last Frontier", Vector2(1120, 620))
	visible = false

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)

	canvas = MapCanvas.new()
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.custom_minimum_size = Vector2(700, 450)
	body.add_child(canvas)

	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size = Vector2(260, 0)
	side.add_theme_constant_override("separation", 6)
	body.add_child(side)
	side.add_child(UITheme.make_label("DISCOVERED PLACES", 14, UITheme.GOLD))
	region_info = UITheme.make_label("", 13, UITheme.TEXT_DIM)
	region_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(region_info)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	locations_box = VBoxContainer.new()
	locations_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locations_box.add_theme_constant_override("separation", 4)
	scroll.add_child(locations_box)

	add_footer()


func open() -> void:
	visible = true
	GameState.paused = true
	_rebuild()


func _rebuild() -> void:
	for c in locations_box.get_children():
		locations_box.remove_child(c)
		c.queue_free()
	var total_loc: int = WorldInfo.get_all_locations().size()
	region_info.text = "Discovered " + str(GameState.discovered_locations.size()) + " / " + str(total_loc) + " places. Tap a place to set a waypoint."
	for loc_id in GameState.discovered_locations:
		var loc: Dictionary = DataDB.get_location(loc_id)
		if loc.is_empty():
			continue
		var btn: Button = UITheme.make_button(str(loc.get("name", loc_id)), Vector2(240, 40), 14)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_set_waypoint.bind(str(loc_id)))
		locations_box.add_child(btn)
	var clear_btn: Button = UITheme.make_button("CLEAR WAYPOINT", Vector2(240, 40), 14)
	clear_btn.pressed.connect(func(): _set_waypoint(""))
	locations_box.add_child(clear_btn)


func _set_waypoint(loc_id: String) -> void:
	GameState.flags["waypoint"] = loc_id
	if loc_id == "":
		Events.notify.emit("Waypoint cleared")
	else:
		Events.notify.emit("Waypoint set: " + str(DataDB.get_location(loc_id).get("name", loc_id)))
	_rebuild()
