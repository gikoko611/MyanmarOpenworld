class_name PauseUI
extends OverlayBase
## Pause menu: resume, save/load, graphics quality, sensitivity, touch toggle.

signal main_menu_requested
signal load_requested(slot: int)

var quality_btn: Button = null
var sens_label: Label = null
var touch_btn: Button = null
var slots_box: VBoxContainer = null
var info_label: Label = null


func _ready() -> void:
	_init_overlay("Paused", Vector2(660, 620))
	visible = false

	info_label = UITheme.make_label("", 15, UITheme.CHAMPAGNE)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(info_label)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(vb)

	var resume: Button = UITheme.make_button("RESUME", Vector2(360, 50), 20)
	resume.pressed.connect(close_overlay)
	vb.add_child(resume)

	var save_btn: Button = UITheme.make_button("SAVE GAME (SLOT 1)", Vector2(360, 48), 18)
	save_btn.pressed.connect(_on_save_pressed)
	vb.add_child(save_btn)

	slots_box = VBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 6)
	vb.add_child(slots_box)

	quality_btn = UITheme.make_button("", Vector2(360, 46), 17)
	quality_btn.pressed.connect(_cycle_quality)
	vb.add_child(quality_btn)

	sens_label = UITheme.make_label("", 15, UITheme.CHAMPAGNE)
	sens_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sens_label)
	var sens_row: HBoxContainer = HBoxContainer.new()
	sens_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sens_row.add_theme_constant_override("separation", 8)
	var sens_minus: Button = UITheme.make_button("SENS -", Vector2(170, 42), 16)
	sens_minus.pressed.connect(func(): _change_sensitivity(-0.1))
	sens_row.add_child(sens_minus)
	var sens_plus: Button = UITheme.make_button("SENS +", Vector2(170, 42), 16)
	sens_plus.pressed.connect(func(): _change_sensitivity(0.1))
	sens_row.add_child(sens_plus)
	vb.add_child(sens_row)

	touch_btn = UITheme.make_button("", Vector2(360, 46), 17)
	touch_btn.pressed.connect(_toggle_touch)
	vb.add_child(touch_btn)

	var menu_btn: Button = UITheme.make_button("SAVE & MAIN MENU", Vector2(360, 48), 18)
	menu_btn.pressed.connect(_on_menu_pressed)
	vb.add_child(menu_btn)

	add_footer()


func open() -> void:
	visible = true
	GameState.paused = true
	_refresh_info()
	_refresh_settings()


func close_overlay() -> void:
	visible = false
	GameState.paused = false
	closed.emit()


func _on_save_pressed() -> void:
	GameState.save_game(1)
	_refresh_info()


func _on_menu_pressed() -> void:
	GameState.save_game(1)
	visible = false
	GameState.paused = false
	main_menu_requested.emit()


func _refresh_info() -> void:
	info_label.text = "Day " + str(GameState.day) + "  |  $" + str(GameState.money) + "  |  " + str(DataDB.get_region(WorldInfo.get_region_id_at(float(GameState.player_pos[0]), float(GameState.player_pos[2]))).get("name", "Green Valley"))
	for c in slots_box.get_children():
		slots_box.remove_child(c)
		c.queue_free()
	slots_box.add_child(UITheme.make_label("LOAD A SAVE SLOT", 13, UITheme.TEXT_DIM))
	for s in SaveSystem.list_saves():
		var slot: int = int(s["slot"])
		var btn: Button = UITheme.make_button("LOAD SLOT " + str(slot) + " - " + str(s.get("summary", "Empty")), Vector2(360, 42), 14)
		btn.disabled = not bool(s.get("exists", false))
		btn.pressed.connect(_request_load.bind(slot))
		slots_box.add_child(btn)


func _request_load(slot: int) -> void:
	visible = false
	GameState.paused = false
	load_requested.emit(slot)


func _refresh_settings() -> void:
	if quality_btn != null:
		quality_btn.text = "GRAPHICS: " + GameState.quality.to_upper()
	if sens_label != null:
		sens_label.text = "LOOK SENSITIVITY: " + str(snappedf(GameState.sensitivity, 0.1))
	if touch_btn != null:
		touch_btn.text = "TOUCH CONTROLS: " + ("ON" if GameState.show_touch else "OFF")


func _cycle_quality() -> void:
	var order: Array = ["low", "medium", "high"]
	var idx: int = order.find(GameState.quality)
	GameState.quality = order[(idx + 1) % order.size()]
	GameState.save_settings()
	_refresh_settings()


func _change_sensitivity(delta: float) -> void:
	GameState.sensitivity = clamp(snappedf(GameState.sensitivity + delta, 0.1), 0.3, 3.0)
	GameState.save_settings()
	_refresh_settings()


func _toggle_touch() -> void:
	GameState.show_touch = not GameState.show_touch
	GameState.save_settings()
	_refresh_settings()
