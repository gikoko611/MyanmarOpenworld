class_name InventoryUI
extends OverlayBase
## Inventory panel: browse stacks, use consumables, drop items, quick eat.

var list_box: VBoxContainer = null
var summary_label: Label = null
var stats_label: Label = null


func _ready() -> void:
	_init_overlay("Inventory & Supplies", Vector2(860, 600))
	visible = false

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	content.add_child(top_row)
	summary_label = UITheme.make_label("", 17, UITheme.CHAMPAGNE)
	summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(summary_label)
	var eat_btn: Button = UITheme.make_button("EAT BEST FOOD", Vector2(190, 42), 16)
	eat_btn.pressed.connect(_eat_best)
	top_row.add_child(eat_btn)

	stats_label = UITheme.make_label("", 14, UITheme.TEXT_DIM)
	content.add_child(stats_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 5)
	scroll.add_child(list_box)

	add_footer()


func open() -> void:
	visible = true
	GameState.paused = true
	_rebuild()


func _rebuild() -> void:
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	summary_label.text = "Money: $" + str(GameState.money) + "    Slots: " + str(GameState.inventory.get_used_slots()) + "/" + str(GameState.inventory.capacity)
	stats_label.text = "HP " + str(int(GameState.get_stat("health"))) + "  |  Stamina " + str(int(GameState.get_stat("stamina"))) + "  |  Hunger " + str(int(GameState.get_stat("hunger"))) + "  |  Thirst " + str(int(GameState.get_stat("thirst")))
	if GameState.inventory.stacks.is_empty():
		list_box.add_child(UITheme.make_label("Your pack is empty. Gather resources around the village.", 16, UITheme.TEXT_DIM))
		return
	for i in range(GameState.inventory.stacks.size()):
		var s: Dictionary = GameState.inventory.stacks[i]
		var item_id: String = str(s["id"])
		var count: int = int(s["count"])
		var it: Dictionary = DataDB.get_item(item_id)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var swatch: ColorRect = ColorRect.new()
		swatch.color = Color(str(it.get("color", "#c9a227")))
		swatch.custom_minimum_size = Vector2(14, 30)
		row.add_child(swatch)
		var name_lbl: Label = UITheme.make_label(str(it.get("name", item_id)), 17, UITheme.TEXT_COLOR)
		name_lbl.custom_minimum_size = Vector2(220, 0)
		row.add_child(name_lbl)
		var desc_lbl: Label = UITheme.make_label(str(it.get("description", "")).substr(0, 54), 13, UITheme.TEXT_DIM)
		desc_lbl.custom_minimum_size = Vector2(330, 0)
		row.add_child(desc_lbl)
		var count_lbl: Label = UITheme.make_label("x" + str(count), 17, UITheme.GOLD_BRIGHT)
		count_lbl.custom_minimum_size = Vector2(60, 0)
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(count_lbl)
		var cat: String = str(it.get("category", ""))
		var food_data: Dictionary = it.get("food", {})
		var consumable: bool = cat == "food" or cat == "medicine" or not food_data.is_empty()
		var use_btn: Button = UITheme.make_button("USE", Vector2(80, 40), 15)
		use_btn.disabled = not consumable
		use_btn.pressed.connect(_use_item.bind(item_id))
		row.add_child(use_btn)
		var drop_btn: Button = UITheme.make_button("DROP", Vector2(86, 40), 15)
		drop_btn.pressed.connect(_drop_item.bind(item_id))
		row.add_child(drop_btn)
		list_box.add_child(row)


func _use_item(item_id: String) -> void:
	GameState.consume_item(item_id)
	_rebuild()


func _drop_item(item_id: String) -> void:
	if GameState.remove_item(item_id, 1) > 0:
		Events.notify.emit("Dropped " + DataDB.get_item_name(item_id))
	_rebuild()


func _eat_best() -> void:
	# Prefer food that restores the most hunger.
	var best_id: String = ""
	var best_value: float = -1.0
	var seen: Dictionary = {}
	for s in GameState.inventory.stacks:
		var iid: String = str(s["id"])
		if seen.has(iid):
			continue
		seen[iid] = true
		var it: Dictionary = DataDB.get_item(iid)
		var food: Dictionary = it.get("food", {})
		if food.is_empty():
			continue
		var value: float = float(food.get("hunger", 0)) + float(food.get("thirst", 0)) * 0.5 + float(food.get("health", 0)) * 0.3
		if value > best_value:
			best_value = value
			best_id = iid
	if best_id != "":
		GameState.consume_item(best_id)
	else:
		Events.notify.emit("No food in your pack.")
	_rebuild()
