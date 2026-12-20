# PROJECT STATUS — MYANMAR OPEN WORLD: THE LAST FRONTIER

_Last updated: after CI run #4 (content batch 2 verified: 20 missions, 302 checks), GitHub Release v0.1.0 published._

## Current Phase
- **Phase 1 (Foundation) — implemented and CI-verified (Godot 4.5.1 import, 236/236 automated checks, headless smoke test, ARMv7 debug APK built and validated).**
- **Phase 2 (First Playable World) — implemented in code (Green Valley village, houses, market, road/dock, river, fields, player interaction, NPCs, animals, basic crafting).**
- **Phase 3 (Gameplay Core) — implemented (inventory, pickup, dialogue, mission system, economy/shops, save/load, farming, fishing).**
- **Phase 4 (World Systems) — implemented (8 regions, chunk streaming, world map, weather, day/night, wildlife, NPC schedules).**
- **Phase 5 (Vehicles & Crafting/Building/Survival) — implemented (8 vehicle types, ownership state, crafting, building placement, survival stats).**

## Completed Features (code written)
- Godot 4.5.1 project, GL Compatibility renderer, landscape orientation, 1280x720 canvas-items stretch.
- Data-driven content: 39 items, 16 recipes, 20 missions (12 categories), 10 NPCs, 13 animal species, 8 vehicle types, 8 regions, 22 locations.
- Autoloads: `DataDB`, `Events`, `GameState`, `WorldInfo`.
- Player: third/first person, run/sprint/crouch/jump/swim, stamina, procedural limbed animation, emote, touch + keyboard input.
- Touch controls: joystick, look area, 5 bottom action buttons, 5 top utility buttons, toggle sprint.
- World: chunk streaming terrain (25-chunk window, MultiMesh trees), water plane, river carve, lake, floating-point-village flattening, 7 village houses + 3 market stalls + dock + totem, region landmark clusters, resource pickups, farm plots, placed buildings.
- NPCs: 10 roles with schedules, dialogue, trust, shops, quest offers, distance activation, `!`/`?` markers.
- Animals: domestic + wild, habitats, wander/graze/flee/rest, observation events, distance activation.
- Vehicles: bicycle, motorcycle, car, pickup, jeep, tractor, truck, boat; enter/exit, fuel, damage, ownership, engine audio.
- Systems: stacked inventory, pickups, shops with dynamic stock & restock, crafting with campfire station, building placement + validation, farming growth stages, fishing weighted table, survival stats + collapse recovery.
- Missions: objective types talk_npc, collect_item, deliver_item, visit_location, catch_fish, plant_crop, water_crop, harvest_crop, craft_item, sell_item, buy_item, enter_vehicle, observe_animal, place_building, earn_money (fully wired, incl. one-bump-per-event targeting); rewards money/items/relationship; prerequisites; hidden/auto-start chain; optional objectives; persistence.
- UI: Midnight Gold theme, main menu (New/Continue/Slots/Settings), HUD (stat bars, money, time/weather/region, minimap, tracker, prompt, notifications, waypoint), dialogue, shop, inventory, crafting, world map, pause.
- Save system: 3 slots, versioned JSON, atomic write + verified parse, `.bak` recovery, autosave every 120s, settings file.
- Tests: 15 test groups in `tests/run_tests.gd` (including earn-money/sell mission flow); data validator `tools/validate_data.py`.
- Audio: pickup chime wired on item collection; vehicle engine loop wired while driving.
- CI/CD: `validate-project.yml`, `android-build.yml`, `release.yml`, composite setup action with Godot 4.5.1 + templates + JDK 17 + Android SDK (platform 34, build-tools 34.0.0).

## In Progress / Pending Verification
- First GitHub Actions run of validation and Android export has not yet completed at time of writing.
- APK ARMv7 native library verification depends on the CI check step.
- Physical Redmi 9A device testing has NOT been done (CI verifies architecture and package metadata only).

- **GitHub Release v0.1.1 (pre-release) — PUBLISHED** via Android Release workflow run #2: https://github.com/gikoko611/MyanmarOpenworld/releases/tag/v0.1.1
  - Asset: `MyanmarOpenworld-Android-release-preview-debug.apk` (31,895,043 bytes), debug-signed preview (no signing secrets configured), contains `lib/armeabi-v7a/libgodot_android.so`.
- **Validate Project run #5 and Android Build run #5 — SUCCESS** (docs-only commit `cee2795`).

## Next Implementation Task
1. Continue content batches (more regional missions, NPCs, crops, buildings, story chapters); add bundled Myanmar font + language toggle.
3. On-device testing on Redmi 9A and performance tuning; configure release signing secrets for signed release APK.

## Latest Commit
- See `git log -1` (initial foundation + playable prototype commit).

## Latest Build Result
- **Android Build run #2 — SUCCESS.**
  - `MyanmarOpenworld-Android-ARMv7-debug.apk` (31,890,947 bytes, sha256 d83de57a…e72cff) — contains `lib/armeabi-v7a/libgodot_android.so`; package `com.gikoko.myanmaropenworld` v0.1.0, minSdk 24, targetSdk 35; `apksigner verify` passed.
  - `MyanmarOpenworld-Android-debug.apk` (universal ARMv7+ARM64, 57,056,926 bytes) also built.
  - Artifacts uploaded: `MyanmarOpenworld-Android-ARMv7-debug`, `MyanmarOpenworld-Android-Universal-debug`, `android-build-report`.
- **Run #3 (commit ee8553f) — SUCCESS:** clean logs (no ERROR/SCRIPT ERROR), 236 checks passed, smoke test clean.
- **GitHub Release v0.1.0 (pre-release) — PUBLISHED** via Android Release workflow run #1: https://github.com/gikoko611/MyanmarOpenworld/releases/tag/v0.1.0
  - Asset: `MyanmarOpenworld-Android-release-preview-debug.apk` (31,890,947 bytes, sha256 8f37465a…cae2), debug-signed preview because release signing secrets are not configured.
  - `native-code: 'armeabi-v7a'`, package `com.gikoko.myanmaropenworld` v0.1.0, minSdk 24, targetSdk 35.
- **Run #4 (commit b94f58e) — SUCCESS:** 302 checks passed, 0 failed; import/test/smoke/export logs clean; 20 missions across 12 categories; ARMv7 + Universal debug APKs rebuilt and uploaded.

## Latest Test Result
- **Validate Project run #4 — SUCCESS.**
- **Android Build run #4 — SUCCESS: 302 passed, 0 failed, 15 test groups PASS, clean logs.**
- Data validation: 20 missions (12 categories), 39 items, 16 recipes, 10 NPCs, 13 animals, 8 vehicles, 8 regions, 22 locations; 0 warnings, 0 errors.
- Data validation: 12 missions / 11 categories, 39 items, 16 recipes, 10 NPCs, 13 animals, 8 vehicles, 8 regions, 22 locations; 0 errors, 0 warnings.
- Headless smoke test exposed two non-fatal runtime errors (now fixed in the follow-up commit; run #3 will verify a clean log).

## Known Blockers
- No local Godot binary on the user's phone (by design); all validation feedback comes from GitHub Actions logs.
- Burmese localization strings are stored in data (`name_my`, `title_my`, etc.) but a Myanmar-capable font is not yet bundled; UI currently shows English to avoid missing-glyph boxes.
