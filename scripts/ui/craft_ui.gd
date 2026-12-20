class_name CraftUI
extends OverlayBase
## Crafting and building-kit production from data-driven recipes.

var world: GameWorld = null
var list_box: VBoxContainer = null
var info_label: Label = null


func _ready() -> void:
	_init_overlay("Crafting & Building Kits", Vector2(940, 620))
	visible = false

	info_label = UITheme.make_label("", 14, UITheme.TEXT_DIM)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(info_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)

	add_footer()


func open(p_world: GameWorld) -> void:
	world = p_world
	visible = true
	GameState.paused = true
	_rebuild()


func _has_campfire() -> bool:
	if world == null:
		return false
	var player_pos: Vector3 = Vector3(float(GameState.player_pos[0]), float(GameState.player_pos[1]), float(GameState.player_pos[2]))
	return world.has_campfire_near(player_pos)


func _rebuild() -> void:
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	var campfire: bool = _has_campfire()
	info_label.text = "Craft tools, food, medicine and placeable building kits. Campfire station: " + ("nearby" if campfire else "not nearby (place a Campfire Kit for cooking recipes).")
	var order: Array = ["tool", "material", "building", "food", "medicine"]
	for cat in order:
		for recipe in DataDB.recipes.values():
			if str(recipe.get("category", "")) != str(cat):
				continue
			list_box.add_child(_build_recipe_row(recipe, campfire))


func _build_recipe_row(recipe: Dictionary, campfire: bool) -> Control:
	var rid: String = str(recipe.get("id", ""))
	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", UITheme.flat_style(Color(0.08, 0.065, 0.04, 0.85), Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.35), 1, 10, 8))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row_panel.add_child(row)

	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	var name_lbl: Label = UITheme.make_label(str(recipe.get("name", rid)), 17, UITheme.GOLD_BRIGHT)
	left.add_child(name_lbl)
	var desc_lbl: Label = UITheme.make_label(str(recipe.get("description", "")), 13, UITheme.TEXT_DIM)
	left.add_child(desc_lbl)

	var inputs_parts: Array = []
	for inp in recipe.get("inputs", []):
		var iid: String = str(inp.get("item", ""))
		var need: int = int(inp.get("count", 1))
		var have: int = GameState.inventory.count_item(iid)
		inputs_parts.append(DataDB.get_item_name(iid) + " " + str(have) + "/" + str(need))
	var inputs_lbl: Label = UITheme.make_label("Needs: " + ", ".join(inputs_parts) + ("   [Campfire]" if Crafting.needs_campfire(rid) else ""), 14, UITheme.CHAMPAGNE)
	left.add_child(inputs_lbl)

	var outputs_parts: Array = []
	for outp in recipe.get("outputs", []):
		outputs_parts.append(DataDB.get_item_name(str(outp.get("item", ""))) + " x" + str(int(outp.get("count", 1))))
	var out_lbl: Label = UITheme.make_label("Makes: " + ", ".join(outputs_parts), 14, UITheme.GOLD)
	left.add_child(out_lbl)

	var craft_btn: Button = UITheme.make_button("CRAFT", Vector2(110, 46), 17)
	craft_btn.disabled = not Crafting.can_craft(rid, campfire)
	craft_btn.pressed.connect(_craft.bind(rid))
	row.add_child(craft_btn)
	return row_panel


func _craft(rid: String) -> void:
	var campfire: bool = _has_campfire()
	if Crafting.craft(rid, campfire):
		_rebuild()
