class_name TouchControls
extends Control
## On-screen touch controls: virtual joystick, camera look area, action buttons
## and menu shortcuts. Comfortable on small landscape phone screens.

var player: Player = null
var joystick: Joystick = null
var look_area: LookArea = null
var btn_interact: Button = null
var btn_action: Button = null
var btn_jump: Button = null
var btn_run: Button = null
var btn_crouch: Button = null
var btn_cam: Button = null
var btn_bag: Button = null
var btn_map: Button = null
var btn_craft: Button = null
var btn_menu: Button = null


class Joystick:
	extends Control
	var radius: float = 82.0
	var knob: Vector2 = Vector2.ZERO
	var value: Vector2 = Vector2.ZERO
	var touch_index: int = -1
	var mouse_active: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(220, 220)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and touch_index == -1:
				touch_index = event.index
				_update_knob(event.position)
				accept_event()
			elif not event.pressed and event.index == touch_index:
				touch_index = -1
				_reset()
				accept_event()
		elif event is InputEventScreenDrag:
			if event.index == touch_index:
				_update_knob(event.position)
				accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			mouse_active = event.pressed
			if event.pressed:
				_update_knob(event.position)
			else:
				_reset()
			accept_event()
		elif event is InputEventMouseMotion and mouse_active:
			_update_knob(event.position)
			accept_event()

	func _update_knob(local_pos: Vector2) -> void:
		var center: Vector2 = size * 0.5
		var delta: Vector2 = local_pos - center
		if delta.length() > radius:
			delta = delta.normalized() * radius
		knob = delta
		value = delta / radius
		queue_redraw()

	func _reset() -> void:
		knob = Vector2.ZERO
		value = Vector2.ZERO
		queue_redraw()

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		draw_circle(center, radius + 6.0, Color(0.04, 0.035, 0.025, 0.42))
		draw_arc(center, radius, 0.0, TAU, 40, Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.65), 2.5, true)
		var knob_pos: Vector2 = center + knob
		draw_circle(knob_pos, 32.0, Color(0.83, 0.63, 0.23, 0.55))
		draw_arc(knob_pos, 32.0, 0.0, TAU, 28, UITheme.GOLD_BRIGHT, 2.0, true)


class LookArea:
	extends Control
	var touch_index: int = -1
	var mouse_down: bool = false
	var last_mouse: Vector2 = Vector2.ZERO
	var target_player: Player = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if target_player == null:
			return
		if event is InputEventScreenTouch:
			if event.pressed and touch_index == -1:
				touch_index = event.index
			elif not event.pressed and event.index == touch_index:
				touch_index = -1
			accept_event()
		elif event is InputEventScreenDrag:
			if event.index == touch_index:
				target_player.apply_look(event.relative.x, event.relative.y)
				accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = event.pressed
			last_mouse = event.position
			accept_event()
		elif event is InputEventMouseMotion and mouse_down:
			var rel: Vector2 = event.position - last_mouse
			last_mouse = event.position
			target_player.apply_look(rel.x, rel.y)
			accept_event()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	look_area = LookArea.new()
	look_area.name = "LookArea"
	add_child(look_area)
	look_area.anchor_left = 0.3
	look_area.anchor_right = 1.0
	look_area.anchor_top = 0.0
	look_area.anchor_bottom = 1.0
	look_area.mouse_filter = Control.MOUSE_FILTER_STOP

	joystick = Joystick.new()
	joystick.name = "Joystick"
	add_child(joystick)
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_right = 0.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 20
	joystick.offset_top = -250
	joystick.offset_right = 240
	joystick.offset_bottom = -30

	btn_interact = _make_action_button("TALK / USE", Vector2(126, 108), 17)
	_place(btn_interact, -160, -150, -34, -42)
	btn_interact.pressed.connect(_on_interact)

	btn_action = _make_action_button("ACT", Vector2(86, 86), 17)
	_place(btn_action, -256, -116, -166, -30)
	btn_action.pressed.connect(_on_action)

	btn_jump = _make_action_button("JUMP", Vector2(86, 86), 17)
	_place(btn_jump, -128, -252, -38, -166)
	btn_jump.pressed.connect(_on_jump)

	btn_run = _make_action_button("RUN", Vector2(86, 86), 17)
	btn_run.toggle_mode = true
	_place(btn_run, -256, -232, -166, -146)
	btn_run.pressed.connect(_on_run)

	btn_crouch = _make_action_button("CROUCH", Vector2(110, 44), 14)
	btn_crouch.anchor_left = 0.0
	btn_crouch.anchor_top = 1.0
	btn_crouch.anchor_right = 0.0
	btn_crouch.anchor_bottom = 1.0
	btn_crouch.offset_left = 24
	btn_crouch.offset_top = -304
	btn_crouch.offset_right = 134
	btn_crouch.offset_bottom = -260
	add_child(btn_crouch)
	btn_crouch.pressed.connect(_on_crouch)

	# Top-right utility buttons.
	btn_menu = _make_top_button("MENU")
	_place_top(btn_menu, 0)
	btn_menu.pressed.connect(func(): Events.request_open_ui.emit("pause"))
	btn_bag = _make_top_button("BAG")
	_place_top(btn_bag, 1)
	btn_bag.pressed.connect(func(): Events.request_open_ui.emit("inventory"))
	btn_map = _make_top_button("MAP")
	_place_top(btn_map, 2)
	btn_map.pressed.connect(func(): Events.request_open_ui.emit("map"))
	btn_craft = _make_top_button("CRAFT")
	_place_top(btn_craft, 3)
	btn_craft.pressed.connect(func(): Events.request_open_ui.emit("craft"))
	btn_cam = _make_top_button("CAM")
	_place_top(btn_cam, 4)
	btn_cam.pressed.connect(_on_camera)


func _make_action_button(text: String, sz: Vector2, font_size: int) -> Button:
	var b: Button = UITheme.make_button(text, sz, font_size)
	b.size = sz
	b.custom_minimum_size = sz
	b.add_theme_stylebox_override("normal", UITheme.flat_style(Color(0.06, 0.05, 0.03, 0.62), Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.8), 2, 16, 6))
	b.add_theme_stylebox_override("hover", UITheme.flat_style(Color(0.16, 0.12, 0.06, 0.8), UITheme.GOLD_BRIGHT, 2, 16, 6))
	b.add_theme_stylebox_override("pressed", UITheme.flat_style(Color(0.3, 0.22, 0.1, 0.9), UITheme.GOLD_BRIGHT, 2, 16, 6))
	b.anchor_left = 1.0
	b.anchor_top = 1.0
	b.anchor_right = 1.0
	b.anchor_bottom = 1.0
	add_child(b)
	return b


func _place(ctrl: Control, left: float, top: float, right: float, bottom: float) -> void:
	ctrl.offset_left = left
	ctrl.offset_top = top
	ctrl.offset_right = right
	ctrl.offset_bottom = bottom


func _make_top_button(text: String) -> Button:
	var b: Button = UITheme.make_button(text, Vector2(74, 42), 14)
	b.add_theme_stylebox_override("normal", UITheme.flat_style(Color(0.06, 0.05, 0.03, 0.72), Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.75), 1, 10, 4))
	add_child(b)
	return b


func _place_top(btn: Button, index: int) -> void:
	btn.anchor_left = 1.0
	btn.anchor_top = 0.0
	btn.anchor_right = 1.0
	btn.anchor_bottom = 0.0
	var right: float = -12.0 - float(index) * 80.0
	btn.offset_left = right - 74.0
	btn.offset_right = right
	btn.offset_top = 12.0
	btn.offset_bottom = 56.0


func bind_player(p: Player) -> void:
	player = p
	if look_area != null:
		look_area.target_player = p
	p.use_override = true


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	player.use_override = true
	player.move_override = joystick.value
	player.sprint_override = btn_run.button_pressed if btn_run != null else false
	if btn_run != null:
		if btn_run.button_pressed:
			btn_run.text = "RUN ON"
			btn_run.modulate = Color(1.0, 0.85, 0.5)
		else:
			btn_run.text = "RUN"
			btn_run.modulate = Color(1, 1, 1)


func _on_interact() -> void:
	if player != null:
		player.request_interact()


func _on_action() -> void:
	if player != null:
		player.request_action()


func _on_jump() -> void:
	if player != null:
		player.request_jump()


func _on_run() -> void:
	if btn_run != null and player != null:
		player.sprint_override = btn_run.button_pressed


func _on_crouch() -> void:
	if player != null:
		player.request_crouch()


func _on_camera() -> void:
	if player != null:
		player.toggle_camera_mode()


func set_controls_enabled(enabled: bool) -> void:
	visible = enabled
	if not enabled:
		if player != null and is_instance_valid(player):
			player.use_override = false
			player.move_override = Vector2.ZERO
			player.sprint_override = false
		if joystick != null:
			joystick._reset()
		if btn_run != null:
			btn_run.button_pressed = false
