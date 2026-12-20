class_name Economy
extends RefCounted
## Shop economy: buy/sell with dynamic stock stored in GameState.shop_stock.


static func _ensure_stock(shop_id: String) -> Dictionary:
	var shop: Dictionary = DataDB.get_shop(shop_id)
	if shop.is_empty():
		return {}
	if not GameState.shop_stock.has(shop_id):
		var stock: Dictionary = {}
		for entry in shop.get("items", []):
			stock[str(entry.get("item", ""))] = int(entry.get("count", 0))
		GameState.shop_stock[shop_id] = stock
	return GameState.shop_stock[shop_id]


static func get_stock(shop_id: String) -> Dictionary:
	return _ensure_stock(shop_id)


static func get_stock_count(shop_id: String, item_id: String) -> int:
	var stock: Dictionary = _ensure_stock(shop_id)
	return int(stock.get(item_id, 0))


static func get_buy_price(shop_id: String, item_id: String) -> int:
	var shop: Dictionary = DataDB.get_shop(shop_id)
	for entry in shop.get("items", []):
		if str(entry.get("item", "")) == item_id:
			return int(entry.get("price", DataDB.get_item_price(item_id)))
	return int(round(float(DataDB.get_item_price(item_id)) * 1.25))


static func get_sell_price(shop_id: String, item_id: String) -> int:
	var base: int = DataDB.get_item_price(item_id)
	if base <= 0:
		return 0
	var shop: Dictionary = DataDB.get_shop(shop_id)
	var mult: float = float(shop.get("sell_multiplier", 1.0))
	return max(1, int(round(float(base) * mult)))


static func can_buy(shop_id: String, item_id: String, count: int = 1) -> bool:
	if count <= 0 or not DataDB.item_exists(item_id):
		return false
	if get_stock_count(shop_id, item_id) < count:
		return false
	return GameState.money >= get_buy_price(shop_id, item_id) * count


static func buy(shop_id: String, item_id: String, count: int = 1) -> bool:
	if not can_buy(shop_id, item_id, count):
		return false
	var cost: int = get_buy_price(shop_id, item_id) * count
	if not GameState.spend_money(cost):
		return false
	var stock: Dictionary = _ensure_stock(shop_id)
	stock[item_id] = int(stock.get(item_id, 0)) - count
	var added: int = GameState.add_item(item_id, count)
	if added < count:
		# Inventory full: refund missing items and stock.
		var missing: int = count - added
		stock[item_id] = int(stock.get(item_id, 0)) + missing
		GameState.add_money(get_buy_price(shop_id, item_id) * missing)
		Events.notify.emit("Inventory full!")
		return added > 0
	Events.item_bought.emit(item_id, count)
	Events.notify.emit("Bought " + DataDB.get_item_name(item_id) + " x" + str(count))
	return true


static func sell(shop_id: String, item_id: String, count: int = 1) -> bool:
	if count <= 0 or not DataDB.item_exists(item_id):
		return false
	if get_sell_price(shop_id, item_id) <= 0:
		Events.notify.emit("This item cannot be sold.")
		return false
	if not GameState.inventory.has_item(item_id, count):
		return false
	var removed: int = GameState.remove_item(item_id, count)
	if removed <= 0:
		return false
	var earned: int = get_sell_price(shop_id, item_id) * removed
	GameState.add_money(earned, true)
	var stock: Dictionary = _ensure_stock(shop_id)
	stock[item_id] = int(stock.get(item_id, 0)) + removed
	Events.item_sold.emit(item_id, removed)
	Events.notify.emit("Sold " + DataDB.get_item_name(item_id) + " x" + str(removed) + " for $" + str(earned))
	return true


static func restock_all() -> void:
	## Called on a new day: shops slowly replenish sold goods.
	for shop_id in DataDB.shops.keys():
		var shop: Dictionary = DataDB.shops[shop_id]
		var stock: Dictionary = _ensure_stock(shop_id)
		for entry in shop.get("items", []):
			var iid: String = str(entry.get("item", ""))
			var base_count: int = int(entry.get("count", 0))
			stock[iid] = min(base_count, int(stock.get(iid, 0)) + max(1, int(ceil(float(base_count) * 0.5))))
