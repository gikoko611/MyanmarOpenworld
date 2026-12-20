# MYANMAR OPEN WORLD — THE LAST FRONTIER

**Developer / Brand:** G.I KO KO  
**Powered by:** I KO KO

An original, offline open-world survival and life-simulation RPG inspired by Myanmar's countryside, landscapes, villages, wildlife and everyday rural life. Built with **Godot 4.5.1** (GL Compatibility renderer) and designed for low-end Android phones — especially the **Xiaomi Redmi 9A (Android 10, 32-bit ARMv7 / armeabi-v7a)**.

> This is an original project. No GTA or third-party copyrighted assets, maps, characters, missions or trademarks are used.

---

## Current State (Playable Prototype)

- **3D open world** streamed in 64 m terrain chunks (25 chunks max in memory), 8 regions, procedural terrain, water, river, lake, village, market, dock and region landmarks.
- **Player controller**: third-person + first-person camera switch, walk / run / sprint / crouch / jump / swim, stamina, procedural animation, emote, health / hunger / thirst survival stats.
- **Touch controls**: virtual joystick, drag-look area, Interact, Action, Jump, Run toggle, Crouch, Camera, Bag, Map, Craft, Pause. All buttons repositioned for small landscape screens.
- **NPC ecosystem**: 10 data-driven NPCs with roles, daily schedules, home locations, dialogue, trust, shops and quests; distance-based activation.
- **Wildlife**: 13 animal species (domestic + wild) with habitats, wandering, grazing, fleeing, day/night activity and observation missions.
- **Vehicles**: 8 vehicle types (bicycle, motorcycle, car, pickup, jeep, tractor, truck, river boat) with enter/exit, steering, acceleration, braking, fuel, damage, ownership and engine audio.
- **Gameplay systems**: inventory with stacking, item pickups, shops/economy with dynamic stock, crafting, building placement, farming (till/plant/water/grow/harvest), fishing, cooking, resting at shelters.
- **Missions**: 20 complete data-driven missions across 12 categories (main story, farming, fishing, trading, vehicle, exploration, village, survival, wildlife, delivery, relationship, hidden), including main story chain, regional tasks and a hidden endgame mission. The engine supports hundreds more missions with no code changes.
- **World systems**: day/night cycle, weather (sunny/cloudy/rain/heavy rain/fog/storm), minimap, world map with discovery + waypoints, region discovery, mission tracker.
- **Offline saves**: 3 slots, atomic versioned writes, backup recovery from corrupted saves, autosave.
- **UI**: MIDNIGHT GOLD / LUXURY GOLD CYBER theme, main menu, dialogue, shop, inventory, crafting, map, pause.
- **CI/CD**: all build tools run on GitHub Actions runners — Godot, export templates, JDK 17, Android SDK, build-tools — producing downloadable APK artifacts. Nothing needs to be installed on the phone.

First preview release: **https://github.com/gikoko611/MyanmarOpenworld/releases/tag/v0.1.0** (debug-signed preview APK, ARMv7 verified).

See `docs/PROJECT_STATUS.md` for live status and known blockers.

---

## Downloading the Game (No Tools Needed on Your Phone)

1. Open the repository on GitHub → **Actions** → **Android Build**.
2. Open the latest successful run on `main`.
3. Download the artifact **`MyanmarOpenworld-Android-ARMv7-debug`**.
4. Unzip it (GitHub downloads artifacts as `.zip`), copy `MyanmarOpenworld-Android-ARMv7-debug.apk` to your phone.
5. Allow "Install unknown apps" for your file manager when prompted, then install.
6. The game runs fully offline. Landscape orientation is used by default.

A release-signed APK can be produced with the **Android Release** workflow once signing secrets are configured (see `docs/BUILD_GUIDE.md`).

---

## Controls

### Touch (Android)
| Control | Action |
|---|---|
| Left joystick | Move |
| Right side drag | Look / rotate camera |
| TALK / USE | Interact with NPCs, pickups, farm plots, vehicles, fishing |
| ACT | Use tool / gather / fish / wave |
| JUMP | Jump (or swim hop) |
| RUN (toggle) | Sprint while stamina allows |
| CROUCH | Toggle crouch |
| CAM | Switch third-person / first-person |
| BAG / MAP / CRAFT / MENU | Open inventory, map, crafting, pause |

### Keyboard (desktop testing)
`WASD` move · `Shift` sprint · `Space` jump · `C` crouch · `E` interact · `F` action · `V` camera · `I`/`Tab` inventory · `M` map · `B` craft · `Esc` pause · `Q` emote.

---

## Repository Layout

```
project.godot            Godot project (GL Compatibility, landscape)
export_presets.cfg       Android ARMv7 + Universal presets
scenes/main/Main.tscn    Entry scene
scenes/player/Player.tscn
scripts/core/            DataDB, Events, GameState, SaveSystem, WorldInfo
scripts/player/          Player controller
scripts/world/           World builder + chunk streaming
scripts/npc/             NPC AI + schedule
scripts/animals/         Animal ecosystem AI
scripts/vehicles/        Modular vehicle controller
scripts/systems/         Inventory, missions, economy, crafting, farming, fishing, building
scripts/ui/              Theme, HUD, minimap, touch controls, menus, overlays
data/                    Data-driven items, missions, NPCs, animals, vehicles, regions, recipes
assets/                  Original SVG icons/splash and generated WAV audio
tests/                   Headless Godot automated test suite
tools/validate_data.py   Standalone JSON/data validator
.github/workflows/       validate-project, android-build, release
.github/actions/         Composite setup action (Godot + Android SDK + JDK)
docs/                    Persistent development memory
```

---

## Development Workflow

All development tools run in GitHub Actions. The development machine only edits repository files.

- `validate-project.yml` — data validation, GDScript load check, automated gameplay tests, headless main-scene smoke test.
- `android-build.yml` — installs pinned Godot 4.5.1 + export templates + JDK 17 + Android SDK, validates, tests, exports ARMv7 and Universal debug APKs, verifies `lib/armeabi-v7a/libgodot_android.so` and package metadata, uploads artifacts and reports.
- `release.yml` — manual release builds; uses GitHub Secrets for signing when present, otherwise produces a clearly labelled debug-signed preview.

See `docs/BUILD_GUIDE.md` for full details.

---

## License

Code and original content © 2026 G.I KO KO (Powered by I KO KO). Released under the MIT License (see `LICENSE`). Asset provenance is recorded in `docs/ASSET_LICENSES.md`.
