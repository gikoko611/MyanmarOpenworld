# ARCHITECTURE — MYANMAR OPEN WORLD

## Engine & Rendering
- **Godot 4.5.1-stable**, GDScript only (no C#), GL Compatibility renderer (`renderer/rendering_method="gl_compatibility"`) for the Helio G25 / ARMv7 target.
- Landscape default, 1280x720 viewport with `canvas_items` stretch + `expand` aspect so phones of different aspect ratios get consistent touch UI.
- 30 physics ticks/sec, no MSAA, no screen-space AA, low-res directional shadow (disabled on Low quality), fog instead of heavy post-processing.

## Entry Flow
```
Main.tscn (scripts/main.gd)
 ├─ Player (scenes/player/Player.tscn, class_name Player)
 ├─ GameWorld (scripts/world/world.gd, class_name GameWorld)
 ├─ CanvasLayer 10: GameHUD + TouchControls
 ├─ CanvasLayer 20: DialogueUI, ShopUI, InventoryUI, CraftUI, MapUI, PauseUI
 └─ CanvasLayer 30: MainMenu
```
- `main.gd` creates the player and world, shows the main menu, and only calls `world.setup(player)` after New Game / Load Slot so startup is fast.
- Headless smoke test: `godot --headless --path . --quit-after 90 -- --smoke` auto-starts a new game.

## Autoloads
| Autoload | File | Responsibility |
|---|---|---|
| `DataDB` | `scripts/core/data_db.gd` | Loads all JSON from `res://data`, exposes lookups, cross-reference validation (`validate_data()`). |
| `Events` | `scripts/core/event_bus.gd` | Global signals decoupling systems and UI (`item_added`, `npc_talked`, `location_visited`, `mission_updated`, `notify`, ...). |
| `GameState` | `scripts/core/game_state.gd` | Player stats, inventory wrapper, money, missions, relationships, time/weather, farm plots, buildings, vehicle state, shop stock, save/load, input map. |
| `WorldInfo` | `scripts/core/world_info.gd` | Deterministic terrain height function, region/location queries, water/bounds checks. Shared by player, chunks, NPCs, animals, vehicles, placement. |

Load order: DataDB → Events → GameState → WorldInfo (WorldInfo reads DataDB world settings).

## Player & Input
- `Player` is a `CharacterBody3D` with a manual terrain-following controller: it samples `WorldInfo.get_height(x,z)` for ground height, jumping/gravity, climb limit, swimming at `water_level`, and world bounds. No terrain collision mesh is needed, which saves memory and physics cost on low-end phones.
- Camera: `CameraPivot → SpringArm3D → Camera3D`. Yaw/pitch are camera-only; the player visual rotates toward movement so the camera never inherits body rotation. First-person hides the visual and shortens the spring arm.
- Touch: `TouchControls` owns a custom joystick (touch + mouse drag) and `LookArea`; buttons call player methods directly. Keyboard actions are created by `GameState.setup_input_map()`.
- `TouchControls` sets `player.use_override`, `move_override`, `sprint_override`; player methods queue jump/interact/action/crouch/emote.

## World Streaming
- `ChunkManager` (child of `GameWorld`) builds 64 m chunks around the player within `VIEW_RADIUS = 2` (5x5 = 25 loaded chunks max), at most 1 chunk per frame. Far chunks are freed.
- Each chunk: 12x12-cell vertex-coloured `ArrayMesh` generated with `SurfaceTool` (heights from `WorldInfo.get_height`) + a `MultiMeshInstance3D` tree scatter (density from region data, skipped near flattened settlements/water).
- `WorldInfo.get_height` blends region elevation/amplitude weights, FastNoiseLite base + detail noise, a river channel, a lake basin, then flattens settlement pads **after** water carving.
- A single large water plane at `water_level = -1.0` renders the river/lake where terrain dips below it.
- Region clusters, NPCs, animals, vehicles and pickups are toggled active/visible by distance in `GameWorld._update_activation` every 0.25 s. Pickups respawn daily or after 150 s (quest items are unique).

## Gameplay Systems
| System | File | Notes |
|---|---|---|
| Inventory | `scripts/systems/inventory.gd` | Slot stacks respecting per-item `stack_size`; capacity 30 stacks. |
| Missions | `scripts/systems/mission_system.gd` | Data-driven; connects to `Events`; objective state map; prerequisites; deliveries consume items; rewards; hidden/auto-start chain; serialize/deserialize. |
| Economy | `scripts/systems/economy.gd` | Shop stock persisted in `GameState.shop_stock`; per-shop price/sell multiplier; buy/sell emit events; daily restock. |
| Crafting | `scripts/systems/crafting.gd` | Recipe inputs/outputs; `campfire` station check; emits `item_crafted`. |
| Farming | `scripts/systems/farming.gd` | 8 default plots stored in `GameState.farm_plots`; till (hoe) → plant (seed) → water (watering can) → grow (45 s watered/rain) → harvest (2 crop items). |
| Fishing | `scripts/systems/fishing.gd` | Near water/dock/lake check; rod + bait required; weighted fish table; emits `fish_caught`. |
| Building | `scripts/systems/building.gd` | Placeable definitions (campfire, chest, shelter, fence); validates bounds/water/steepness/spacing; persists in `GameState.buildings`; shelter rest advances to morning and autosaves. |

## NPCs, Animals, Vehicles
- `NPC` (`scripts/npc/npc.gd`): schedule lookup by hour, movement toward scheduled spot, sleeping state, name label, quest marker `!`/`?`, `interact()` emits `Events.npc_talked` and raises trust.
- `Animal` (`scripts/animals/animal.gd`): habitat anchor, deterministic spawn offset, graze/wander/flee states, day/night activity, water avoidance, observation timer emits `Events.animal_observed`.
- `Vehicle` (`scripts/vehicles/vehicle.gd`): kinematic arcade driving (yaw + speed), fuel drain, damage, boat water constraint, exit finds shore for boats, engine `AudioStreamPlayer3D`, persists state per vehicle id.

## Data Files (all under `data/`, no code changes needed to add content)
- `items/items.json` (39 items; includes `name_my`)
- `recipes/recipes.json` (16 recipes)
- `missions/missions.json` (12 missions / 11 categories, optional objectives, rewards, start items)
- `npc/npcs.json` (10 NPCs with schedules, dialogue, shops, quest lists)
- `animals/animals.json` (13 species with habitats)
- `vehicles/vehicles.json` (8 vehicle types with stats/spawns)
- `regions/regions.json` (8 regions + 22 locations, world size, water level, spawn)

## UI
- `UITheme` (`scripts/ui/ui_theme.gd`) builds the shared Theme and helper constructors for buttons, labels, bars and glass panels (Midnight Gold palette: #080705, #1c1409, #d4a13a, #ffe9a8, #ffb347).
- `OverlayBase` provides the dimmed full-screen overlay + centered panel + footer CLOSE button; Shop/Inventory/Craft/Map/Pause extend it.
- `GameHUD` listens to `Events` and polls `GameWorld.get_prompt()`; `MinimapControl` and `MapCanvas` draw with `_draw()` (no textures).
- Overlays set `GameState.paused = true`, which pauses GameState time/survival drain, player, world, NPC, animal and vehicle updates.

## Save Format (version 1)
`user://saves/slot_<1..3>.json`
```json
{
  "version": 1,
  "world_seed": 20260214,
  "day": 1, "hour": 8.0, "weather": "sunny",
  "money": 50,
  "stats": {"health": 100, "stamina": 100, "hunger": 80, "thirst": 80},
  "inventory": [{"id": "bamboo", "count": 1}],
  "missions": {"active": {}, "completed": [], "failed": []},
  "relationships": {}, "flags": {}, "discovered_locations": [],
  "player_pos": [x, y, z], "player_yaw": 0.0, "camera_mode": "third",
  "farm_plots": {}, "buildings": [], "vehicle_state": {}, "shop_stock": {},
  "collected_stats": {}, "region_name": "Green Valley"
}
```
- Writes go to `.tmp`, are parsed back to verify JSON, then the previous save is copied to `.bak` and the temp file is renamed into place.
- `SaveSystem.load_slot` falls back to `.bak` when the main file is missing or corrupted.

## CI/CD Pipeline
- `.github/actions/setup-godot-android/action.yml`: JDK 17 (Temurin), `android-actions/setup-android@v3`, `sdkmanager` packages `platform-tools`, `platforms;android-34`, `build-tools;34.0.0`, cached Godot 4.5.1 editor + export templates, debug keystore via `keytool`, Godot `editor_settings-4.tres` pointing at the SDK/JDK/keystore.
- `validate-project.yml`: data validator, Godot headless import, `res://tests/run_tests.tscn`, `--smoke` main scene run, report artifact.
- `android-build.yml`: same validation + import + tests, then exports `"Android ARMv7"` and `"Android Universal"` debug APKs with `--export-debug`, verifies APK size, `lib/armeabi-v7a/libgodot_android.so`, Godot assets, `aapt2` badging package + native-code, `apksigner verify`, writes build report, uploads artifacts.
- `release.yml`: manual dispatch; uses `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, optional `ANDROID_KEY_PASSWORD` secrets for `--export-release`; falls back to a debug-signed preview APK when secrets are absent; optionally publishes a GitHub Release.

## Performance Techniques Applied
Chunk streaming, distance activation (NPC 90 m, animals 95 m, vehicles 170 m, pickups 120 m, region clusters 330 m), MultiMesh trees, shared materials, procedural primitives instead of imported models, single water plane, low-poly terrain (12x12 cells/chunk), thruster-free UI, throttled prompt/location/activation checks (0.15–0.4 s), shadows off on Low, no glow/MSAA, manual controller without heavy physics collision.
