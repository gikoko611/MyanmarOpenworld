extends Node
## Global event bus (autoload "Events").
## Keeps gameplay systems decoupled: systems emit, UI/missions listen.

signal notify(text: String)
signal inventory_changed
signal item_added(item_id: String, count: int)
signal item_removed(item_id: String, count: int)
signal money_changed(amount: int)
signal money_earned(amount: int)
signal stats_changed
signal mission_started(mission_id: String)
signal mission_updated(mission_id: String)
signal mission_completed(mission_id: String)
signal npc_talked(npc_id: String)
signal location_visited(location_id: String)
signal region_changed(region_id: String)
signal fish_caught(fish_id: String)
signal crop_planted(crop_id: String)
signal crop_watered(crop_id: String)
signal crop_harvested(crop_id: String)
signal item_crafted(item_id: String)
signal item_sold(item_id: String, count: int)
signal item_bought(item_id: String, count: int)
signal vehicle_entered(vehicle_id: String, category: String)
signal animal_observed(animal_id: String)
signal building_placed(item_id: String)
signal time_changed(hour: float, day: int)
signal weather_changed(weather: String)
signal request_open_ui(ui_name: String)
signal game_loaded
signal saved(slot: int)

# Remembered recent pickup counts for mission "collect" refresh safety.
var last_pickup_item: String = ""
