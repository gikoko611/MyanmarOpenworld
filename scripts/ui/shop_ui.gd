class_name ShopUI
extends OverlayBase
## Shop overlay: buy from shop stock, sell from inventory.

var shop_id: String = ""
var shop_data: Dictionary = {}
var tab: String = "buy"
var list_box: VBoxContainer = null
var money_label: Label = null
var buy_tab_btn: Button = null
var sell_tab_btn: Button = null
var info_label: Label = null


func _ready() -> void:
	_init_overlay("Shop", Vector2(920, 610))
	visible = false

	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	content.add_child(header_row)
	buy_tab_btn = UITheme.make_button("BUY", Vector2(140, 44), 18)
	buy_tab_btn.pressed.connect(func(): _set_tab("buy"))
	header_row.add_child(buy_tab_btn)
	sell_tab_btn = UITheme.make_button("SELL", Vector2(140, 44), 18)
	sell_tab_btn.pressed.connect(func(): _set_tab("sell"))
	header_row.add_child(sell_tab_btn)
	money_label = UITheme.make_label("Money: $0", 20, UITheme.GOLD_BRIGHT)
	money_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(money_label)

	info_label = UITheme.make_label("", 14, UITheme.TEXT_DIM)
	content.add_child(info_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)

	add_footer()


func open(p_shop_id: String) -> void:
	shop_id = p_shop_id
	shop_data = DataDB.get_shop(shop_id)
	if shop_data.is_empty():
		Events.notify.emit("This shop is closed.")
		return
	title_label.text = str(shop_data.get("name", "Shop"))
	tab = "buy"
	visible = true
	GameState.paused = true
	_rebuild()


func _set_tab(new_tab: String) -> void:
	tab = new_tab
	_rebuild()


func _clear_list() -> void:
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()


func _rebuild() -> void:
	_clear_list()
	money_label.text = "Money: $" + str(GameState.money)
	buy_tab_btn.disabled = tab == "buy"
	sell_tab_btn.disabled = tab == "sell"
	if tab == "buy":
		info_label.text = "Buy supplies. Shops restock every morning and prices differ between traders."
		for entry in shop_data.get("items", []):
			var item_id: String = str(entry.get("item", ""))
			var price: int = Economy.get_buy_price(shop_id, item_id)
			var stock: int = Economy.get_stock_count(shop_id, item_id)
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var name_lbl: Label = UITheme.make_label(DataDB.get_item_name(item_id), 17, UITheme.TEXT_COLOR)
			name_lbl.custom_minimum_size = Vector2(300, 0)
			row.add_child(name_lbl)
			var desc_lbl: Label = UITheme.make_label(str(DataDB.get_item(item_id).get("description", "")).substr(0, 46), 13, UITheme.TEXT_DIM)
			desc_lbl.custom_minimum_size = Vector2(320, 0)
			row.add_child(desc_lbl)
			var price_lbl: Label = UITheme.make_label("$" + str(price), 17, UITheme.GOLD)
			price_lbl.custom_minimum_size = Vector2(70, 0)
			price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(price_lbl)
			var stock_lbl: Label = UITheme.make_label("x" + str(stock), 15, UITheme.TEXT_DIM)
			stock_lbl.custom_minimum_size = Vector2(50, 0)
			row.add_child(stock_lbl)
			var buy_btn: Button = UITheme.make_button("BUY", Vector2(88, 42), 16)
			buy_btn.disabled = stock <= 0 or GameState.money < price
			buy_btn.pressed.connect(_do_buy.bind(item_id))
			row.add_child(buy_btn)
			list_box.add_child(row)
	else:
		info_label.text = "Sell crops, fish, crafts and surplus supplies. Good traders pay better rates."
		var totals: Dictionary = {}
		for s in GameState.inventory.stacks:
			var iid: String = str(s["id"])
			totals[iid] = int(totals.get(iid, 0)) + int(s["count"])
		var any: bool = false
		for item_id in totals.keys():
			var price: int = Economy.get_sell_price(shop_id, str(item_id))
			if price <= 0:
				continue
			any = true
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var name_lbl: Label = UITheme.make_label(DataDB.get_item_name(str(item_id)), 17, UITheme.TEXT_COLOR)
			name_lbl.custom_minimum_size = Vector2(360, 0)
			row.add_child(name_lbl)
			var count_lbl: Label = UITheme.make_label("x" + str(int(totals[item_id])), 16, UITheme.CHAMPAGNE)
			count_lbl.custom_minimum_size = Vector2(80, 0)
			row.add_child(count_lbl)
			var price_lbl: Label = UITheme.make_label("$" + str(price) + " each", 16, UITheme.GOLD)
			price_lbl.custom_minimum_size = Vector2(120, 0)
			price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(price_lbl)
			var sell_btn: Button = UITheme.make_button("SELL 1", Vector2(100, 42), 16)
			sell_btn.pressed.connect(_do_sell.bind(str(item_id)))
			row.add_child(sell_btn)
			list_box.add_child(row)
		if not any:
			list_box.add_child(UITheme.make_label("Nothing to sell.", 16, UITheme.TEXT_DIM))


func _do_buy(item_id: String) -> void:
	Economy.buy(shop_id, item_id, 1)
	_rebuild()


func _do_sell(item_id: String) -> void:
	Economy.sell(shop_id, item_id, 1)
	_rebuild()
