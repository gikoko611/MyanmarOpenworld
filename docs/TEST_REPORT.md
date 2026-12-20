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
| 15 | `test_earn_money_objective` | Accepting a trading mission, `earn_money` objective completion from earned money, `sell_item any` objective after 5 sales, mission completion + reward, 20 missions present. |

## Data Validation (`tools/validate_data.py`)
Runs without Godot. Checks JSON validity, required files/fields, duplicate IDs (items, recipes, missions, NPCs, animals, vehicles, regions, locations), unknown references (mission objectives, givers, prerequisites, rewards, shops, recipe inputs/outputs, animal habitats, NPC quests), mission content requirements and required locations.

**Latest verified CI result (Android Build run #3, commit ee8553f):**
- 236 checks passed, 0 failed (all 14 test groups PASS); import/test/smoke/export logs clean (no ERROR lines).
- Data validation at that commit: 12 missions (11 categories), 39 items, 16 recipes, 10 NPCs, 13 animals, 8 vehicles, 8 regions, 22 locations; 0 warnings, 0 errors.
- Post-release content batch (pending run #4): missions expanded to 20 across 12 categories; Test #15 added; validator passes locally with 0 errors/0 warnings.
- Import log: no errors. Export log: no errors.
- APK verification: ARMv7 APK 31,890,947 bytes; `lib/armeabi-v7a/libgodot_android.so` present; `native-code: 'armeabi-v7a'`; package `com.gikoko.myanmaropenworld` versionName 0.1.0, sdkVersion 24, targetSdkVersion 35; `apksigner verify` passed.
- Headless smoke test run #2 exposed 2 runtime errors (duplicate add_child on Crouch button; HUD signal callback arg mismatch). Both were fixed after run #2, and the workflows now fail if `SCRIPT ERROR` or `ERROR:` appears in smoke/test logs. Re-verification pending in run #3.

## Headless Main Scene Smoke Test
`godot --headless --path . --quit-after 90 -- --smoke` boots `Main.tscn`, auto-starts a new game, builds the world/UI/player/NPCs/animals/vehicles and runs 90 frames to catch startup runtime errors.

## CI Status
- **Validate Project:** PASS (run #2).
- **Android Build:** PASS (run #2) — APK artifacts uploaded.
- **APK ARMv7 architecture verification:** PASS (run #2) — `lib/armeabi-v7a/libgodot_android.so` present, `native-code: 'armeabi-v7a'`.
- **Clean-log re-verification after HUD/smoke fixes:** PASS (run #3).
- **Android Release workflow:** PASS (run #1) — GitHub Release `v0.1.0` published with `MyanmarOpenworld-Android-release-preview-debug.apk` (debug-signed preview; ARMv7 native code verified).
- **Run #4 (20 missions / earn_money test):** pending.
- **Physical device testing (Redmi 9A):** NOT performed. Do not treat CI architecture checks as a substitute for device testing.

_Update this file after every CI run with the commit SHA, run URL, pass/fail counts and artifact names._
