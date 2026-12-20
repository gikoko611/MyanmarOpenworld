class_name GameHUD
extends Control
## In-game HUD: survival stats, money, time/weather, region, minimap, mission
## tracker, interaction prompt, waypoint distance and notifications.

var player: Player = null
var world: GameWorld = null
var minimap: MinimapControl = null
var prompt_panel: PanelContainer = null
var prompt_label: Label = null
var tracker_label: Label = null
var region_label: Label = null
var time_label: Label = null
var money_label: Label = null
var waypoint_label: Label = null
var notif_box: VBoxContainer = null
var bars: Dictionary = {}
var _hud_accum: float = 0.0


func _ready() -> void:
	theme = UITheme.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_stats_panel()
	_build_minimap()
	_build_tracker_panel()
	_build_prompt()
	_build_notifications()

	Events.stats_changed.connect(_refresh_stats)
	Events.money_changed.connect(_refresh_money)
	Events.notify.connect(_on_notify)
	Events.mission_started.connect(_refresh_tracker)
	Events.mission_updated.connect(_refresh_tracker)
	Events.mission_completed.connect(_refresh_tracker)
	Events.region_changed.connect(_on_region_changed)
	Events.saved.connect(func(_slot): _on_notify("Progress saved"))
	_refresh_stats()
	_refresh_money()
	_refresh_tracker()


func _build_stats_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.offset_left = 12
	panel.offset_top = 12
	panel.offset_right = 300
	panel.offset_bottom = 240
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	region_label = UITheme.make_label("Green Valley", 20, UITheme.GOLD_BRIGHT)
	vb.add_child(region_label)
	time_label = UITheme.make_label("Day 1 - 08:00 - Sunny", 15, UITheme.CHAMPAGNE)
	vb.add_child(time_label)
	money_label = UITheme.make_label("$50", 17, UITheme.GOLD)
	vb.add_child(money_label)

	for stat_info in [["health", "HEALTH", UITheme.RED], ["stamina", "STAMINA", UITheme.GREEN], ["hunger", "HUNGER", UITheme.AMBER], ["thirst", "THIRST", UITheme.BLUE]]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl: Label = UITheme.make_label(str(stat_info[1]), 12, UITheme.TEXT_DIM)
		lbl.custom_minimum_size = Vector2(66, 0)
		row.add_child(lbl)
		var bar: ProgressBar = UITheme.make_bar(stat_info[2], 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		bars[str(stat_info[0])] = bar
		vb.add_child(row)


func _build_minimap() -> void:
	minimap = MinimapControl.new()
	minimap.name = "Minimap"
	minimap.anchor_left = 1.0
	minimap.anchor_top = 0.0
	minimap.anchor_right = 1.0
	minimap.anchor_bottom = 0.0
	minimap.offset_left = -174
	minimap.offset_top = 64
	minimap.offset_right = -14
	minimap.offset_bottom = 224
	add_child(minimap)


func _build_tracker_panel() -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_top = 0.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -294
	panel.offset_top = 232
	panel.offset_right = -14
	panel.offset_bottom = 388
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	panel.add_child(vb)
	vb.add_child(UITheme.make_label("MISSIONS", 13, UITheme.GOLD))
	tracker_label = UITheme.make_label("", 14, UITheme.TEXT_COLOR)
	tracker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tracker_label.custom_minimum_size = Vector2(260, 0)
	vb.add_child(tracker_label)
	waypoint_label = UITheme.make_label("", 13, UITheme.AMBER)
	vb.add_child(waypoint_label)


func _build_prompt() -> void:
	prompt_panel = PanelContainer.new()
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_left = -230
	prompt_panel.offset_right = 230
	prompt_panel.offset_top = -168
	prompt_panel.offset_bottom = -122
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.visible = false
	add_child(prompt_panel)
	prompt_label = UITheme.make_label("", 18, UITheme.GOLD_BRIGHT)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_panel.add_child(prompt_label)


func _build_notifications() -> void:
	notif_box = VBoxContainer.new()
	notif_box.anchor_left = 0.5
	notif_box.anchor_top = 0.0
	notif_box.anchor_right = 0.5
	notif_box.anchor_bottom = 0.0
	notif_box.offset_left = -260
	notif_box.offset_right = 260
	notif_box.offset_top = 14
	notif_box.offset_bottom = 200
	notif_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	notif_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(notif_box)


func bind(player_ref: Player, world_ref: GameWorld) -> void:
	player = player_ref
	world = world_ref
	if minimap != null:
		minimap.player = player_ref


func _on_notify(text: String) -> void:
	if notif_box == null:
		return
	while notif_box.get_child_count() >= 5:
		var old: Node = notif_box.get_child(0)
		notif_box.remove_child(old)
		old.queue_free()
	var lbl: Label = UITheme.make_label(text, 16, UITheme.GOLD_BRIGHT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl.add_theme_constant_override("outline_size", 4)
	notif_box.add_child(lbl)
	var tween: Tween = create_tween()
	tween.tween_interval(3.2)
	tween.tween_property(lbl, "modulate:a", 0.0, 0.6)
	tween.tween_callback(lbl.queue_free)


func _refresh_stats() -> void:
	for key in bars.keys():
		var bar: ProgressBar = bars[key]
		bar.value = float(GameState.stats.get(key, 0.0))


func _refresh_money(_amount: int = 0) -> void:
	if money_label != null:
		money_label.text = "$" + str(GameState.money)


func _refresh_tracker(_mission_id: String = "") -> void:
	if tracker_label == null:
		return
	var ids: Array = GameState.missions.active.keys()
	if ids.is_empty():
		tracker_label.text = "No active missions.\nTalk to villagers (look for ! markers)."
		return
	var lines: Array = []
	var shown: int = 0
	for mid in ids:
		if shown >= 2:
			break
		lines.append(GameState.missions.get_tracker_text(str(mid)))
		shown += 1
	tracker_label.text = "\n\n".join(lines)


func _on_region_changed(_rid: String) -> void:
	_update_region_label()


func _update_region_label() -> void:
	var reg: Dictionary = DataDB.get_region(WorldInfo.get_region_id_at(float(GameState.player_pos[0]), float(GameState.player_pos[2])))
	if player != null and is_instance_valid(player):
		reg = DataDB.get_region(WorldInfo.get_region_id_at(player.global_position.x, player.global_position.z))
	region_label.text = str(reg.get("name", "Green Valley"))


func _process(delta: float) -> void:
	if not GameState.in_game:
		return
	_hud_accum += delta
	if _hud_accum < 0.15:
		return
	_hud_accum = 0.0
	if player != null and is_instance_valid(player):
		GameState.player_pos = [player.global_position.x, player.global_position.y, player.global_position.z]
	if not is_equal_approx(minimap.view_range, 130.0):
		pass
	_update_region_label()
	var reg: Dictionary = DataDB.get_region(WorldInfo.get_region_id_at(float(GameState.player_pos[0]), float(GameState.player_pos[2])))
	var hour_i: int = int(GameState.hour)
	var minute_i: int = int((GameState.hour - float(hour_i)) * 60.0)
	time_label.text = "Day " + str(GameState.day) + " - " + "%02d:%02d" % [hour_i, minute_i] + " - " + str(GameState.weather.capitalize()).replace("_", " ")
	minimap.view_range = 130.0
	if world != null:
		var prompt: String = world.get_prompt()
		prompt_label.text = prompt
		prompt_panel.visible = prompt != ""
	var waypoint_id: String = str(GameState.flags.get("waypoint", ""))
	if waypoint_id != "" and not DataDB.get_location(waypoint_id).is_empty():
		var loc: Dictionary = DataDB.get_location(waypoint_id)
		var ppos: Vector2 = Vector2(float(GameState.player_pos[0]), float(GameState.player_pos[2]))
		var dist: float = ppos.distance_to(Vector2(float(loc.get("x", 0)), float(loc.get("z", 0))))
		waypoint_label.text = "Waypoint: " + str(loc.get("name", waypoint_id)) + " (" + str(int(dist)) + "m)"
	else:
		waypoint_label.text = ""
	if region_label.text == "":
		region_label.text = str(reg.get("name", "Green Valley"))
