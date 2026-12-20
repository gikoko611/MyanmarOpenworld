class_name DialogueUI
extends Control
## NPC dialogue panel: greeting, quest offer/accept, shop entry, leave.

signal closed
signal shop_requested(shop_id: String)

var npc_id: String = ""
var npc_data: Dictionary = {}
var panel: PanelContainer = null
var name_label: Label = null
var text_label: Label = null
var quest_box: VBoxContainer = null
var button_row: HBoxContainer = null
var _greeting_index: int = 0


func _ready() -> void:
	theme = UITheme.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 1.0
	panel.anchor_right = 0.5
	panel.anchor_bottom = 1.0
	panel.offset_left = -420
	panel.offset_right = 420
	panel.offset_top = -330
	panel.offset_bottom = -26
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	name_label = UITheme.make_label("", 24, UITheme.GOLD_BRIGHT)
	vb.add_child(name_label)

	text_label = UITheme.make_label("", 17, UITheme.TEXT_COLOR)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(780, 54)
	vb.add_child(text_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 120)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	quest_box = VBoxContainer.new()
	quest_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_box.add_theme_constant_override("separation", 6)
	scroll.add_child(quest_box)

	button_row = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 10)
	vb.add_child(button_row)

	visible = false


func open(p_npc_id: String) -> void:
	npc_id = p_npc_id
	npc_data = DataDB.get_npc(npc_id)
	if npc_data.is_empty():
		return
	var greetings: Array = npc_data.get("dialogue", {}).get("greeting", ["Hello, traveler."])
	_greeting_index = randi() % max(1, greetings.size())
	name_label.text = str(npc_data.get("name", npc_id)) + "  -  " + str(npc_data.get("role", "")).capitalize().replace("_", " ") + "   (Trust " + str(GameState.get_relationship(npc_id)) + ")"
	text_label.text = str(greetings[_greeting_index % greetings.size()])
	_build_buttons()
	_build_quests()
	visible = true
	GameState.paused = true


func close() -> void:
	visible = false
	GameState.paused = false
	closed.emit()


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _build_buttons() -> void:
	_clear_children(button_row)
	var available: Array = GameState.missions.available_for_npc(npc_id)
	var has_active: bool = false
	for mid in GameState.missions.active.keys():
		if str(DataDB.get_mission(mid).get("giver", "")) == npc_id:
			has_active = true
	if not available.is_empty() or has_active:
		var quest_btn: Button = UITheme.make_button("QUESTS (" + str(available.size()) + ")", Vector2(170, 46), 17)
		quest_btn.pressed.connect(_build_quests)
		button_row.add_child(quest_btn)
	var shop: Variant = npc_data.get("shop")
	if shop != null and shop is Dictionary:
		var shop_btn: Button = UITheme.make_button("TRADE", Vector2(130, 46), 17)
		shop_btn.pressed.connect(_request_shop.bind(str(shop.get("id", ""))))
		button_row.add_child(shop_btn)
	var leave_btn: Button = UITheme.make_button("GOODBYE", Vector2(150, 46), 17)
	leave_btn.pressed.connect(close)
	button_row.add_child(leave_btn)


func _build_quests() -> void:
	_clear_children(quest_box)
	var available: Array = GameState.missions.available_for_npc(npc_id)
	var hint: String = str(npc_data.get("dialogue", {}).get("hint", ""))
	if not hint.is_empty():
		var hint_lbl: Label = UITheme.make_label("Hint: " + hint, 14, UITheme.TEXT_DIM)
		hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quest_box.add_child(hint_lbl)
	if available.is_empty():
		# Show active quests given by this NPC.
		var active_found: bool = false
		for mid in GameState.missions.active.keys():
			var m: Dictionary = DataDB.get_mission(mid)
			if str(m.get("giver", "")) != npc_id:
				continue
			active_found = true
			var lbl: Label = UITheme.make_label(GameState.missions.get_tracker_text(str(mid)), 14, UITheme.TEXT_COLOR)
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			quest_box.add_child(lbl)
		if not active_found:
			quest_box.add_child(UITheme.make_label("No quests available right now.", 15, UITheme.TEXT_DIM))
		return
	for m in available:
		var mid: String = str(m.get("id", ""))
		var btn: Button = UITheme.make_button("ACCEPT: " + str(m.get("title", mid)), Vector2(0, 48), 17)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_accept_mission.bind(mid))
		quest_box.add_child(btn)
		var desc: Label = UITheme.make_label(str(m.get("description", "")), 14, UITheme.TEXT_DIM)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(740, 0)
		quest_box.add_child(desc)


func _request_shop(shop_id: String) -> void:
	shop_requested.emit(shop_id)


func _accept_mission(mid: String) -> void:
	var m: Dictionary = DataDB.get_mission(mid)
	if GameState.missions.start_mission(mid):
		Events.npc_talked.emit(npc_id)
		Events.notify.emit("Accepted: " + str(m.get("title", mid)))
		text_label.text = "Thank you. " + str(m.get("description", ""))
		_build_buttons()
		_build_quests()
