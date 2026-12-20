class_name Crafting
extends RefCounted
## Data-driven crafting. Recipes live in res://data/recipes/recipes.json.


static func can_craft(recipe_id: String, has_campfire: bool = true) -> bool:
	if not DataDB.recipes.has(recipe_id):
		return false
	var recipe: Dictionary = DataDB.get_recipe(recipe_id)
	if str(recipe.get("station", "none")) == "campfire" and not has_campfire:
		return false
	for inp in recipe.get("inputs", []):
		if not GameState.inventory.has_item(str(inp.get("item", "")), int(inp.get("count", 1))):
			return false
	return true


static func craft(recipe_id: String, has_campfire: bool = true) -> bool:
	if not can_craft(recipe_id, has_campfire):
		return false
	var recipe: Dictionary = DataDB.get_recipe(recipe_id)
	for inp in recipe.get("inputs", []):
		GameState.remove_item(str(inp.get("item", "")), int(inp.get("count", 1)))
	var first_output: String = ""
	for outp in recipe.get("outputs", []):
		var out_id: String = str(outp.get("item", ""))
		var added: int = GameState.add_item(out_id, int(outp.get("count", 1)))
		if added > 0 and first_output == "":
			first_output = out_id
	if first_output != "":
		Events.item_crafted.emit(first_output)
		Events.notify.emit("Crafted: " + DataDB.get_item_name(first_output))
	return first_output != ""


static func get_recipes_by_category(category: String) -> Array:
	var out: Array = []
	for r in DataDB.recipes.values():
		if category == "all" or str(r.get("category", "")) == category:
			out.append(r)
	return out


static func needs_campfire(recipe_id: String) -> bool:
	var recipe: Dictionary = DataDB.get_recipe(recipe_id)
	return str(recipe.get("station", "none")) == "campfire"
