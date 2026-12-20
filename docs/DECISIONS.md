# DECISIONS LOG

## D-001: Godot 4.5.1-stable with GL Compatibility renderer
- **Context:** Target is Xiaomi Redmi 9A (Helio G25, PowerVR GE8320, Android 10, 32-bit ARMv7 userspace, 3 GB RAM), and the user does not want dev tools installed on the phone.
- **Decision:** Godot 4.5.1-stable, `gl_compatibility` renderer for mobile, no MSAA, low-res shadows off on Low quality.
- **Reason:** 4.5.x official Android export templates include `armeabi-v7a` (32-bit ARM) native libraries; GL Compatibility is the lightest renderer for old PowerVR GPUs; 4.5.x is a stable release with JDK 17 / Android SDK 34 support.
- **Alternative considered:** Godot 3.5 (smaller, ARMv7 proven) rejected because the project benefits from Godot 4 APIs and 4.5.x now ships arm32 support.

## D-002: All tooling in GitHub Actions, prebuilt APK export (no Gradle build)
- **Context:** Phone storage/RAM limited; no local installs allowed. Godot 4 Android export supports prebuilt templates (`use_gradle_build=false`) or Gradle custom builds.
- **Decision:** Use prebuilt template export with `architectures/armeabi-v7a=true` and a debug keystore generated in CI. Do not commit `android/build` template.
- **Reason:** Avoids committing ~200 MB Android build template, reduces build time, works with JDK 17 + build-tools 34, and still produces an installable ARMv7 APK. Release signing handled via GitHub Secrets/environment variables (`GODOT_ANDROID_KEYSTORE_RELEASE_*`).

## D-003: Terrain height function instead of physics terrain collision
- **Context:** Low-end device, chunk-streamed procedural terrain, many moving agents.
- **Decision:** Deterministic `WorldInfo.get_height(x,z)` shared by player (CharacterBody3D with manual terrain following), NPCs, animals, vehicles, placement checks, chunk mesh generator. No collision mesh per chunk.
- **Reason:** Saves memory/collision overhead and avoids falling through unloaded chunks. Trade-off: no building collision yet (documented in KNOWN_ISSUES).

## D-004: Programmatic primitives + data-driven JSON content
- **Context:** Building a large game through text-only CI commits; repository size should stay small.
- **Decision:** Scenes are minimal (Main.tscn, Player.tscn, test runner) and build their node trees in code. All content (items, missions, NPCs, animals, vehicles, regions, recipes) lives in JSON under `data/` with cross-reference validation.
- **Reason:** Makes content expansion safe (validators catch broken references), keeps diffs readable, avoids binary asset bloat, and lets the mission framework scale to hundreds of missions without new code.

## D-005: Autoload architecture with global Events bus
- **Decision:** `DataDB`, `Events`, `GameState`, `WorldInfo` autoloads; systems emit/listen on `Events`; UI reacts to signals and polls only lightweight prompts.
- **Reason:** Decouples gameplay from UI, enables headless tests, and keeps a single source of truth for saves.

## D-006: MissionSystem reused across new game/load
- **Decision:** `MissionSystem.setup()` is called once; `reset()` clears state instead of replacing the object.
- **Reason:** Avoids leaving stale signal connections to the global `Events` bus across New Game / Load transitions.

## D-007: Save safety
- **Decision:** Versioned JSON in `user://saves/slot_N.json`, write to `.tmp`, verify parse, backup previous file to `.bak`, atomic rename; load falls back to `.bak`.
- **Reason:** Phones can kill apps at any time; corrupted saves must not wipe progress.

## D-008: Splash/icon and audio assets are original and generated in-repo
- **Decision:** SVG icon/splash authored as text; WAV engine/pickup/UI sounds synthesized by script and small (~55 KB total).
- **Reason:** Original, license-clean, tiny repository footprint.

## D-009: Input actions created at runtime
- **Decision:** `GameState.setup_input_map()` registers keyboard actions programmatically (guarded so tests work without the main scene).
- **Reason:** Keeps `project.godot` small and guarantees actions exist in headless tests.

## D-010: Quality presets
- **Decision:** `GameState.quality` = low / medium / high. Low disables sun shadows, medium enables shadows, high increases rain particle count; all selectable from menu/pause and persisted in `user://settings.json`.
- **Reason:** Redmi 9A first, future stronger devices get better visuals.
