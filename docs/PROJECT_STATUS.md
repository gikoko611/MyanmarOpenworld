# PROJECT STATUS — MYANMAR OPEN WORLD: THE LAST FRONTIER

_Last updated: after CI run #2 fixes (commit with HUD signal fix + smoke error gating)._

## Current Phase
- **Phase 1 (Foundation) — implemented and CI-verified (Godot 4.5.1 import, 236/236 automated checks, headless smoke test, ARMv7 debug APK built and validated).**
- **Phase 2 (First Playable World) — implemented in code (Green Valley village, houses, market, road/dock, river, fields, player interaction, NPCs, animals, basic crafting).**
- **Phase 3 (Gameplay Core) — implemented (inventory, pickup, dialogue, mission system, economy/shops, save/load, farming, fishing).**
- **Phase 4 (World Systems) — implemented (8 regions, chunk streaming, world map, weather, day/night, wildlife, NPC schedules).**
- **Phase 5 (Vehicles & Crafting/Building/Survival) — implemented (8 vehicle types, ownership state, crafting, building placement, survival stats).**

## Completed Features (code written)
- Godot 4.5.1 project, GL Compatibility renderer, landscape orientation, 1280x720 canvas-items stretch.
- Data-driven content: 39 items, 16 recipes, 12 missions (11 categories), 10 NPCs, 13 animal species, 8 vehicle types, 8 regions, 22 locations.
- Autoloads: `DataDB`, `Events`, `GameState`, `WorldInfo`.
- Player: third/first person, run/sprint/crouch/jump/swim, stamina, procedural limbed animation, emote, touch + keyboard input.
- Touch controls: joystick, look area, 5 bottom action buttons, 5 top utility buttons, toggle sprint.
- World: chunk streaming terrain (25-chunk window, MultiMesh trees), water plane, river carve, lake, floating-point-village flattening, 7 village houses + 3 market stalls + dock + totem, region landmark clusters, resource pickups, farm plots, placed buildings.
- NPCs: 10 roles with schedules, dialogue, trust, shops, quest offers, distance activation, `!`/`?` markers.
- Animals: domestic + wild, habitats, wander/graze/flee/rest, observation events, distance activation.
- Vehicles: bicycle, motorcycle, car, pickup, jeep, tractor, truck, boat; enter/exit, fuel, damage, ownership, engine audio.
- Systems: stacked inventory, pickups, shops with dynamic stock & restock, crafting with campfire station, building placement + validation, farming growth stages, fishing weighted table, survival stats + collapse recovery.
- Missions: objective types talk_npc, collect_item, deliver_item, visit_location, catch_fish, plant_crop, water_crop, harvest_crop, craft_item, sell_item, buy_item, enter_vehicle, observe_animal, place_building, earn_money; rewards money/items/relationship; prerequisites; hidden/auto-start chain; optional objectives; persistence.
- UI: Midnight Gold theme, main menu (New/Continue/Slots/Settings), HUD (stat bars, money, time/weather/region, minimap, tracker, prompt, notifications, waypoint), dialogue, shop, inventory, crafting, world map, pause.
- Save system: 3 slots, versioned JSON, atomic write + verified parse, `.bak` recovery, autosave every 120s, settings file.
- Tests: 14 test groups in `tests/run_tests.gd`; data validator `tools/validate_data.py`.
- CI/CD: `validate-project.yml`, `android-build.yml`, `release.yml`, composite setup action with Godot 4.5.1 + templates + JDK 17 + Android SDK (platform 34, build-tools 34.0.0).

## In Progress / Pending Verification
- First GitHub Actions run of validation and Android export has not yet completed at time of writing.
- APK ARMv7 native library verification depends on the CI check step.
- Physical Redmi 9A device testing has NOT been done (CI verifies architecture and package metadata only).

## Next Implementation Task
1. Re-run Validate Project + Android Build on the follow-up fix commit and confirm zero errors in smoke log.
2. Run the Android Release workflow to publish the first GitHub Release with the APK.
3. Then: expand mission content batches toward 500+ missions, add Burmese font (Noto Sans Myanmar) for localization, on-device performance tuning, more regional story content.

## Latest Commit
- See `git log -1` (initial foundation + playable prototype commit).

## Latest Build Result
- **Android Build run #2 — SUCCESS.**
  - `MyanmarOpenworld-Android-ARMv7-debug.apk` (31,890,947 bytes, sha256 d83de57a…e72cff) — contains `lib/armeabi-v7a/libgodot_android.so`; package `com.gikoko.myanmaropenworld` v0.1.0, minSdk 24, targetSdk 35; `apksigner verify` passed.
  - `MyanmarOpenworld-Android-debug.apk` (universal ARMv7+ARM64, 57,056,926 bytes) also built.
  - Artifacts uploaded: `MyanmarOpenworld-Android-ARMv7-debug`, `MyanmarOpenworld-Android-Universal-debug`, `android-build-report`.
- Follow-up fix commit after run #2: removed duplicate `add_child` on Crouch button, fixed HUD signal callback signatures (`_refresh_money`, `_refresh_tracker`), and made CI fail on any `SCRIPT ERROR`/`ERROR:` in smoke/test logs. Pending verification run #3.

## Latest Test Result
- **Validate Project run #2 — SUCCESS.**
- **Android Build run #2 tests — SUCCESS: 236 passed, 0 failed.**
- Data validation: 12 missions / 11 categories, 39 items, 16 recipes, 10 NPCs, 13 animals, 8 vehicles, 8 regions, 22 locations; 0 errors, 0 warnings.
- Headless smoke test exposed two non-fatal runtime errors (now fixed in the follow-up commit; run #3 will verify a clean log).

## Known Blockers
- No local Godot binary on the user's phone (by design); all validation feedback comes from GitHub Actions logs.
- Burmese localization strings are stored in data (`name_my`, `title_my`, etc.) but a Myanmar-capable font is not yet bundled; UI currently shows English to avoid missing-glyph boxes.
