extends Node3D
## Entry point for MYANMAR OPEN WORLD: THE LAST FRONTIER.
## Boots the main menu, builds the world and connects all gameplay / UI systems.

var world: GameWorld = null
var player: Player = null
var hud_layer: CanvasLayer = null
var ui_layer: CanvasLayer = null
var menu_layer: CanvasLayer = null
var hud: GameHUD = null
var touch: TouchControls = null
var main_menu: MainMenu = null
var dialogue_ui: DialogueUI = null
var shop_ui: ShopUI = null
var inventory_ui: InventoryUI = null
var craft_ui: CraftUI = null
var map_ui: MapUI = null
var pause_ui: PauseUI = null
var _touch_enabled: bool = false
var _world_started: bool = false


func _ready() -> void:
	_setup_input_map()
	player = Player.new()
	player.name = "Player"
	add_child(player)
	player.world = null
	player.visible = false

	world = GameWorld.new()
	world.name = "World"
	add_child(world)
	player.world = world

	_build_ui()
	_show_main_menu()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--smoke"):
		print("[SMOKE] Starting new game automatically for headless smoke test")
		call_deferred("_start_new_game")


func _setup_input_map() -> void:
	GameState.setup_input_map()


func _build_ui() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)

	hud = GameHUD.new()
	hud.name = "HUD"
	hud_layer.add_child(hud)

	touch = TouchControls.new()
	touch.name = "TouchControls"
	hud_layer.add_child(touch)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	add_child(ui_layer)

	dialogue_ui = DialogueUI.new()
	dialogue_ui.name = "DialogueUI"
	ui_layer.add_child(dialogue_ui)

	shop_ui = ShopUI.new()
	shop_ui.name = "ShopUI"
	ui_layer.add_child(shop_ui)

	inventory_ui = InventoryUI.new()
	inventory_ui.name = "InventoryUI"
	ui_layer.add_child(inventory_ui)

	craft_ui = CraftUI.new()
	craft_ui.name = "CraftUI"
	ui_layer.add_child(craft_ui)

	map_ui = MapUI.new()
	map_ui.name = "MapUI"
	ui_layer.add_child(map_ui)

	pause_ui = PauseUI.new()
	pause_ui.name = "PauseUI"
	ui_layer.add_child(pause_ui)

	menu_layer = CanvasLayer.new()
	menu_layer.layer = 30
	add_child(menu_layer)

	main_menu = MainMenu.new()
	main_menu.name = "MainMenu"
	menu_layer.add_child(main_menu)

	# Signals.
	main_menu.new_game_requested.connect(_start_new_game)
	main_menu.load_slot_requested.connect(_load_game)
	world.npc_interaction.connect(_on_npc_interaction)
	dialogue_ui.shop_requested.connect(_on_shop_requested)
	dialogue_ui.closed.connect(_on_overlay_closed)
	shop_ui.closed.connect(_on_overlay_closed)
	inventory_ui.closed.connect(_on_overlay_closed)
	craft_ui.closed.connect(_on_overlay_closed)
	map_ui.closed.connect(_on_overlay_closed)
	pause_ui.closed.connect(_on_overlay_closed)
	pause_ui.main_menu_requested.connect(_show_main_menu)
	pause_ui.load_requested.connect(_load_game)
	Events.request_open_ui.connect(_on_request_open_ui)
	Events.game_loaded.connect(_on_game_loaded)

	hud.visible = false
	touch.visible = false


func _show_main_menu() -> void:
	GameState.in_game = false
	GameState.paused = false
	player.visible = false
	hud.visible = false
	_set_touch_enabled(false)
	for overlay in [dialogue_ui, shop_ui, inventory_ui, craft_ui, map_ui, pause_ui]:
		overlay.visible = false
	main_menu.visible = true
	main_menu.refresh()


func _start_new_game() -> void:
	GameState.reset_new_game()
	_enter_game()


func _load_game(slot: int) -> void:
	var loaded: bool = GameState.load_game(slot)
	if not loaded:
		Events.notify.emit("No save data in slot " + str(slot))
		main_menu.refresh()
		return
	_enter_game()


func _enter_game() -> void:
	main_menu.visible = false
	player.visible = true
	player.control_enabled = true
	player.set_in_vehicle(null)
	player.camera_mode = GameState.camera_mode
	player.yaw = GameState.player_yaw
	player.pitch = -0.22
	player._apply_camera_transform()
	player.rotation.y = 0.0
	if player.visual != null:
		player.visual.rotation.y = GameState.player_yaw
	var pp: Array = GameState.player_pos
	player.global_position = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))

	world.setup(player)
	_world_started = true
	hud.bind(player, world)
	hud.visible = true
	hud.set_process(true)
	_set_touch_enabled(true)
	touch.bind_player(player)
	Events.notify.emit("Welcome to Green Valley, Traveler")


func _on_npc_interaction(npc_id: String) -> void:
	# Dialogue opens paused; objectives update through Events.npc_talked.
	_show_overlay(dialogue_ui)
	dialogue_ui.open(npc_id)


func _on_shop_requested(shop_id: String) -> void:
	if shop_ui.visible:
		return
	# Close dialogue first.
	for overlay in [dialogue_ui, shop_ui, inventory_ui, craft_ui, map_ui, pause_ui]:
		overlay.visible = false
	shop_ui.open(shop_id)


func _on_request_open_ui(ui_name: String) -> void:
	if not GameState.in_game:
		return
	# If any overlay is open, only pause toggle is handled.
	if _any_overlay_open():
		if ui_name == "pause":
			_close_all_overlays()
		return
	match ui_name:
		"inventory":
			_show_overlay(inventory_ui)
			inventory_ui.open()
		"map":
			_show_overlay(map_ui)
			map_ui.open()
		"craft":
			_show_overlay(craft_ui)
			craft_ui.open(world)
		"pause":
			_show_overlay(pause_ui)
			pause_ui.open()
		_:
			pass


func _any_overlay_open() -> bool:
	for overlay in [dialogue_ui, shop_ui, inventory_ui, craft_ui, map_ui, pause_ui]:
		if overlay.visible:
			return true
	return false


func _show_overlay(overlay: Control) -> void:
	for other in [dialogue_ui, shop_ui, inventory_ui, craft_ui, map_ui, pause_ui]:
		if other != overlay:
			other.visible = false
	overlay.visible = true
	GameState.paused = true
	player.control_enabled = false
	_set_touch_enabled(false)


func _close_all_overlays() -> void:
	for overlay in [dialogue_ui, shop_ui, inventory_ui, craft_ui, map_ui, pause_ui]:
		overlay.visible = false
	GameState.paused = false
	if player.current_vehicle == null:
		player.control_enabled = true
	_set_touch_enabled(true)


func _on_overlay_closed() -> void:
	if _any_overlay_open():
		return
	GameState.paused = false
	if GameState.in_game and player.current_vehicle == null:
		player.control_enabled = true
	if GameState.in_game:
		_set_touch_enabled(true)


func _set_touch_enabled(enabled: bool) -> void:
	var desired: bool = enabled and GameState.in_game and GameState.show_touch
	if touch != null:
		if desired == _touch_enabled and touch.visible == desired:
			return
		_touch_enabled = desired
		touch.set_controls_enabled(desired)


func _on_game_loaded() -> void:
	if _world_started:
		# Reload happens through Pause/Map -> Main repositions the player.
		pass


func _process(_delta: float) -> void:
	if not GameState.in_game:
		return
	if Input.is_action_just_pressed("pause"):
		if _any_overlay_open():
			_close_all_overlays()
		else:
			_on_request_open_ui("pause")
	if Input.is_action_just_pressed("inventory"):
		_on_request_open_ui("inventory")
	if Input.is_action_just_pressed("map"):
		_on_request_open_ui("map")
	if Input.is_action_just_pressed("craft"):
		_on_request_open_ui("craft")
	var desired_touch: bool = GameState.show_touch and not GameState.paused and not _any_overlay_open()
	if desired_touch != _touch_enabled:
		_set_touch_enabled(desired_touch)
