# ROADMAP — MYANMAR OPEN WORLD: THE LAST FRONTIER

Status legend: ✅ implemented in code · 🟡 implemented, pending CI/device verification · ⬜ planned

## Phase 1 — Project Foundation ✅
- ✅ Repository audit (empty repo, created from scratch)
- ✅ Godot 4.5.1 project, main scene, autoloads
- ✅ Player controller + third-person camera
- ✅ Touch controls
- ✅ Basic terrain + world height system
- ✅ Android CI/CD workflows
- ✅ First APK build (Android Build run #2: ARMv7 + Universal debug APKs built, verified and uploaded)

## Phase 2 — First Playable World ✅ (CI-verified prototype; content polish ongoing)
- ✅ Green Valley region data + flattened village pad
- ✅ Village houses, market stalls, dock, totem
- ✅ River channel + lake + water plane
- ✅ Farm plots + field area
- ✅ Player interaction (pickups, NPC, vehicle, plot, fishing, buildings)
- ✅ NPCs with schedules + 1+ animal ecosystem (13 species)
- ✅ Basic crafting (16 recipes)

## Phase 3 — Gameplay Core ✅ (CI-verified)
- ✅ Inventory with stacking
- ✅ Item pickup
- ✅ Dialogue UI + quest accept
- ✅ Mission system + 20 missions (12 categories)
- ✅ Economy + shops
- ✅ Save/load with backup recovery
- ✅ Farming
- ✅ Fishing

## Phase 4 — World Systems 🟡
- ✅ 8 regions + 22 locations
- ✅ Chunk streaming (25 chunks max)
- ✅ World map + minimap + waypoints
- ✅ Weather system
- ✅ Day/night cycle
- ✅ Wildlife ecosystem
- ✅ NPC schedules + distance activation

## Phase 5 — Vehicles, Crafting, Building, Survival 🟡
- ✅ 8 vehicles with enter/exit/fuel/damage/ownership
- ✅ Vehicle sounds
- ✅ Crafting (tools, food, medicine, building kits)
- ✅ Building placement + validation + persistence
- ✅ Survival: hunger, thirst, stamina, health, weather, rest, gathering

## Phase 6 — Story and Content 🟡 (first pass)
- ✅ Main story chain (Homecoming → First Harvest → River Feast → Market Day → Engine Trouble → Trail of Gold)
- ✅ Regional/side content batch 2: Golden Harvest Order, Catfish for the Kitchen, Highland Herbs Run, Jungle Survival Test, Nyaung Market Mechanic, Market Trade Route, Heart of the Village, Inle Lake Lookout (20 missions total, 12 categories)
- ✅ Side missions (lost goat, herbal remedy, wild observer, riverside camp, misty path)
- ✅ Hidden endgame mission (Golden Trail's End)
- ✅ Regional storyline seeds + original Burmese/English text stored in data
- ⬜ More story chapters, character arcs and regional questlines
- ⬜ Burmese font integration + language toggle

## Phase 7 — World Expansion 🟡 (data + basic clusters)
- ✅ Misty Mountains, Deep Jungle, River Lands, Golden Fields, Market Town, Highland Frontier, Wild Frontier data
- ✅ Basic landmark/village clusters per region
- ✅ Region-specific resource pickups, animals, vehicles, mission targets
- ⬜ Handcrafted regional locations, caves, waterfalls, unique NPCs per region

## Phase 8 — Mobile Optimization 🟡
- ✅ Chunk streaming, distance activation, low-poly meshes, MultiMesh trees, low graphics preset flag
- ✅ Quality setting (shadows/fog/rain density)
- ⬜ On-device profiling on Redmi 9A, adaptive resolution, draw-distance setting in UI
- ⬜ Texture atlas pass when real art assets are introduced

## Phase 9 — Content Completion ⬜
- ⬜ Expand missions in batches toward 500+ (framework already supports it)
- ⬜ More NPCs, animals, vehicles, items, activities
- ⬜ More crops, recipes, dishes, fish species
- ⬜ Localization pipeline (English + Burmese)

## Phase 10 — Release 🟡
- ✅ Release workflow with optional GitHub Secrets signing — first pre-release `v0.1.0` published (debug-signed preview APK)
- ✅ Release notes and installation instructions in workflow body
- ✅ Versioned save format + version in project.godot/export presets
- ⬜ Tagged v1.0 release after device testing and content completion
- ⬜ Optional AAB export

## Immediate Next Steps
1. Confirm the follow-up fix commit passes both workflows with clean smoke/test logs.
2. Run `Android Release` (workflow_dispatch) to create the first GitHub Release with APK.
3. Continue content: Burmese font + language switch, more missions, regional storylines, device tuning.
