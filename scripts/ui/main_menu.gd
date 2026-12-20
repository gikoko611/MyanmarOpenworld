class_name MainMenu
extends Control
## Title screen with premium Midnight Gold branding, New Game, Continue,
## save slots and settings.

signal new_game_requested
signal load_slot_requested(slot: int)

var slots_panel: VBoxContainer = null
var settings_panel: VBoxContainer = null
var main_buttons: VBoxContainer = null
var quality_btn: Button = null
var sens_label: Label = null
var touch_btn: Button = null
var continue_btn: Button = null
var menu_title: Label = null


func _ready() -> void:
	theme = UITheme.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg: ColorRect = ColorRect.new()
	bg.color = UITheme.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Gold decorative frame.
	var frame: Panel = Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 18
	frame.offset_top = 18
	frame.offset_right = -18
	frame.offset_bottom = -18
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UITheme.flat_style(Color(0.03, 0.025, 0.018, 0.75), Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.55), 2, 18, 8))
	add_child(frame)

	# Subtle amber glow accents.
	for i in range(3):
		var line: ColorRect = ColorRect.new()
		line.color = Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.08 + float(i) * 0.03)
		line.anchor_left = 0.0
		line.anchor_right = 1.0
		line.anchor_top = 0.36 + float(i) * 0.08
		line.anchor_bottom = 0.36 + float(i) * 0.08
		line.offset_left = 30
		line.offset_right = -30
		line.offset_top = 0
		line.offset_bottom = 2
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)

	var center: VBoxContainer = VBoxContainer.new()
	center.anchor_left = 0.5
	center.anchor_top = 0.0
	center.anchor_right = 0.5
	center.anchor_bottom = 1.0
	center.offset_left = -330
	center.offset_right = 330
	center.offset_top = 48
	center.offset_bottom = -40
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 10)
	add_child(center)

	var brand_top: Label = UITheme.make_label("G.I KO KO", 18, UITheme.GOLD)
	brand_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(brand_top)

	menu_title = UITheme.make_label("MYANMAR OPEN WORLD", 58, UITheme.GOLD_BRIGHT)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_color_override("font_outline_color", Color(0.3, 0.18, 0.04, 0.9))
	menu_title.add_theme_constant_override("outline_size", 8)
	center.add_child(menu_title)

	var subtitle: Label = UITheme.make_label("THE LAST FRONTIER", 26, UITheme.CHAMPAGNE)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(subtitle)

	var tagline: Label = UITheme.make_label("Open world survival - life simulation - Myanmar inspired", 15, UITheme.TEXT_DIM)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(tagline)

	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	center.add_child(spacer)

	main_buttons = VBoxContainer.new()
	main_buttons.add_theme_constant_override("separation", 12)
	main_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(main_buttons)

	var new_btn: Button = UITheme.make_button("NEW GAME", Vector2(320, 54), 22)
	new_btn.pressed.connect(func(): new_game_requested.emit())
	main_buttons.add_child(new_btn)

	continue_btn = UITheme.make_button("CONTINUE", Vector2(320, 54), 22)
	continue_btn.pressed.connect(_on_continue)
	main_buttons.add_child(continue_btn)

	var slots_btn: Button = UITheme.make_button("SAVE SLOTS", Vector2(320, 54), 22)
	slots_btn.pressed.connect(_toggle_slots)
	main_buttons.add_child(slots_btn)

	var settings_btn: Button = UITheme.make_button("SETTINGS", Vector2(320, 54), 22)
	settings_btn.pressed.connect(_toggle_settings)
	main_buttons.add_child(settings_btn)

	var quit_btn: Button = UITheme.make_button("QUIT", Vector2(320, 54), 22)
	quit_btn.pressed.connect(func(): get_tree().quit())
	main_buttons.add_child(quit_btn)

	slots_panel = VBoxContainer.new()
	slots_panel.add_theme_constant_override("separation", 8)
	slots_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slots_panel.visible = false
	center.add_child(slots_panel)

	settings_panel = VBoxContainer.new()
	settings_panel.add_theme_constant_override("separation", 8)
	settings_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_panel.visible = false
	center.add_child(settings_panel)

	quality_btn = UITheme.make_button("", Vector2(320, 46), 18)
	quality_btn.pressed.connect(_cycle_quality)
	settings_panel.add_child(quality_btn)
	sens_label = UITheme.make_label("", 16, UITheme.CHAMPAGNE)
	sens_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_panel.add_child(sens_label)
	var sens_row: HBoxContainer = HBoxContainer.new()
	sens_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sens_row.add_theme_constant_override("separation", 10)
	var sens_minus: Button = UITheme.make_button("SENS -", Vector2(150, 44), 17)
	sens_minus.pressed.connect(func(): _change_sensitivity(-0.1))
	sens_row.add_child(sens_minus)
	var sens_plus: Button = UITheme.make_button("SENS +", Vector2(150, 44), 17)
	sens_plus.pressed.connect(func(): _change_sensitivity(0.1))
	sens_row.add_child(sens_plus)
	settings_panel.add_child(sens_row)
	touch_btn = UITheme.make_button("", Vector2(320, 46), 18)
	touch_btn.pressed.connect(_toggle_touch)
	settings_panel.add_child(touch_btn)

	var brand_bottom: Label = UITheme.make_label("Powered by I KO KO", 15, UITheme.GOLD)
	brand_bottom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(brand_bottom)

	refresh()


func refresh() -> void:
	var saves: Array = SaveSystem.list_saves()
	var any_save: bool = false
	for s in saves:
		if bool(s.get("exists", false)):
			any_save = true
	continue_btn.disabled = not any_save
	_refresh_quality()
	_refresh_settings()


func _on_continue() -> void:
	var saves: Array = SaveSystem.list_saves()
	for s in saves:
		if bool(s.get("exists", false)):
			load_slot_requested.emit(int(s["slot"]))
			return


func _toggle_slots() -> void:
	slots_panel.visible = not slots_panel.visible
	settings_panel.visible = false
	if not slots_panel.visible:
		return
	for c in slots_panel.get_children():
		c.queue_free()
	slots_panel.add_child(UITheme.make_label("LOAD SAVE SLOT", 15, UITheme.GOLD))
	for s in SaveSystem.list_saves():
		var slot: int = int(s["slot"])
		var text: String = "Slot " + str(slot) + " - " + str(s.get("summary", "Empty"))
		if not bool(s.get("exists", false)):
			text = "Slot " + str(slot) + " - Empty"
		var btn: Button = UITheme.make_button(text, Vector2(460, 46), 16)
		btn.disabled = not bool(s.get("exists", false))
		btn.pressed.connect(load_slot_requested.emit.bind(slot))
		slots_panel.add_child(btn)


func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible
	slots_panel.visible = false
	_refresh_settings()


func _refresh_quality() -> void:
	if quality_btn != null:
		quality_btn.text = "GRAPHICS: " + GameState.quality.to_upper()


func _refresh_settings() -> void:
	if sens_label != null:
		sens_label.text = "LOOK SENSITIVITY: " + str(snappedf(GameState.sensitivity, 0.1))
	if touch_btn != null:
		touch_btn.text = "TOUCH CONTROLS: " + ("ON" if GameState.show_touch else "OFF")
	_refresh_quality()


func _cycle_quality() -> void:
	var order: Array = ["low", "medium", "high"]
	var idx: int = order.find(GameState.quality)
	GameState.quality = order[(idx + 1) % order.size()]
	GameState.save_settings()
	_refresh_quality()


func _change_sensitivity(delta: float) -> void:
	GameState.sensitivity = clamp(snappedf(GameState.sensitivity + delta, 0.1), 0.3, 3.0)
	GameState.save_settings()
	_refresh_settings()


func _toggle_touch() -> void:
	GameState.show_touch = not GameState.show_touch
	GameState.save_settings()
	_refresh_settings()
