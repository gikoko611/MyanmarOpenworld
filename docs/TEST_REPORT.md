# TEST REPORT — MYANMAR OPEN WORLD

## Automated Test Suite (`tests/run_tests.gd`, headless Godot)

Run by CI with:
```bash
godot --headless --path . res://tests/run_tests.tscn
```
Exit code 0 = all checks passed. The runner prints `PASS`/`FAIL` per test and a final summary.

| # | Test group | What is verified |
|---|---|---|
| 1 | `test_data_validation` | Cross-references across items, recipes, missions, NPCs, animals, vehicles, regions; counts (30+ items, 5+ missions, 8+ NPCs, 8 regions, 10+ animals, 8+ vehicles). |
| 2 | `test_scripts_load` | Every `.gd` under `res://scripts` loads without parse errors; `Main.tscn` and `Player.tscn` load. |
| 3 | `test_inventory_stacking` | Stack size limits, overflow stacks, partial removal, over-removal clamp, full inventory rejection. |
| 4 | `test_item_pickup_and_mission` | Starting mission auto-start, item pickup progress, talk + location objectives, completion, money/item rewards, next mission unlock. |
| 5 | `test_farming_mission_chain` | Accepting a mission, tilling/planting/watering via inventory tools, growth over time, harvest yields, mission completion through farming events. |
| 6 | `test_economy` | Buying deducts money and stock, selling adds money and removes item, stock increases on sale, unaffordable purchases blocked, quest items unsellable. |
| 7 | `test_crafting` | Recipe inputs consumed, outputs added, campfire-station recipes blocked without campfire and allowed with one, missing materials blocked. |
| 8 | `test_fishing` | Water/dock detection, rod + bait requirement, bait consumed, valid fish added to inventory, dry land blocked. |
| 9 | `test_building` | Placing consumes item and persists, water/too-close placement rejected, multiple placements allowed with spacing. |
| 10 | `test_save_load_and_recovery` | Save slot write, state mutation, load restores inventory/money/flags/day/hour/missions; corrupted main save recovers previous data from `.bak`. |
| 11 | `test_world_regions_and_chunks` | Region detection for Green Valley, Golden Fields, Misty Mountains, Wild Frontier; non-flat terrain; river below water level; bounds; chunk loading count stays bounded when moving and far chunks unload. |
| 12 | `test_npc_activation` | Schedule lookup by hour, activation visibility, interaction raises trust. |
| 13 | `test_vehicle_interactions` | Vehicle spawn position, enter sets player vehicle + emits event, exit clears state, fuel capacity and ownership persistence. |
| 14 | `test_mission_content_requirements` | Unique IDs, titles/descriptions/objectives/rewards present, objective counts positive, 5+ missions across 4+ categories. |

## Data Validation (`tools/validate_data.py`)
Runs without Godot. Checks JSON validity, required files/fields, duplicate IDs (items, recipes, missions, NPCs, animals, vehicles, regions, locations), unknown references (mission objectives, givers, prerequisites, rewards, shops, recipe inputs/outputs, animal habitats, NPC quests), mission content requirements and required locations.

**Latest local result (before first CI run):**
- missions: 12 (11 categories: main, farming, fishing, trading, vehicle, exploration, village, survival, wildlife, delivery, hidden)
- items: 39 · recipes: 16 · NPCs: 10 · animals: 13 · vehicles: 8 · regions: 8 · locations: 22
- warnings: 0 · errors: 0

## Headless Main Scene Smoke Test
`godot --headless --path . --quit-after 90 -- --smoke` boots `Main.tscn`, auto-starts a new game, builds the world/UI/player/NPCs/animals/vehicles and runs 90 frames to catch startup runtime errors.

## CI Status
- **Validate Project:** pending first run.
- **Android Build:** pending first run.
- **APK ARMv7 architecture verification:** pending first run (`unzip -l` check for `lib/armeabi-v7a/libgodot_android.so` + `aapt2` badging `native-code`).
- **Physical device testing (Redmi 9A):** NOT performed. Do not treat CI architecture checks as a substitute for device testing.

_Update this file after every CI run with the commit SHA, run URL, pass/fail counts and artifact names._
