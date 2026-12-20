# KNOWN ISSUES & LIMITATIONS

## Build / Device
- **Not device-tested.** CI has confirmed Godot 4.5.1 Android export, ARMv7 library inclusion and a clean automated smoke test after the post-run-#2 fixes; CI can only verify APK structure and headless startup, not runtime FPS/touch feel on the Redmi 9A.
- Debug APK is debug-signed. Release signing needs GitHub Secrets (see `docs/BUILD_GUIDE.md`).
- App size: export templates + Godot runtime produce a relatively large debug APK (~40–80 MB expected); release build with signing can be smaller. No AAB output yet.
- On-device performance (30 FPS target on Helio G25) is unmeasured. Low quality already disables shadows and uses lightweight visuals.

## Content / Polish
- Visuals are intentionally simple procedural primitives (no imported 3D models or textures yet) to keep the repository small and the prototype runnable on low-end hardware.
- Burmese (`*_my`) text is stored in data files, but no Myanmar font is bundled; the UI currently displays English to avoid tofu boxes. Next step: bundle a licensed Myanmar font (e.g. Noto Sans Myanmar) and add a language toggle.
- Story currently has 20 missions (6 main-chain, 13 side/regional including farming, fishing, trading, vehicle, survival, relationship, delivery, exploration, and 1 hidden endgame). The mission framework supports 500+ but content expansion is ongoing.
- Regional landmarks outside Green Valley are simple clusters, not full handcrafted settlements yet.
- Animal sound data exists (`sound` field) but animal audio is not wired up yet; vehicle engine loop and pickup chime are wired; UI click sound exists but is not triggered yet.
- Storage chest UI is a placeholder message; shelter rest, campfire cooking station and building placement work.
- Combat/attack is not implemented; the Action button is used for fishing/gathering/emote, which matches the non-combat mission design.
- Fishing is a simple timed catch (1.8 s) with a weighted fish table, not a full minigame.
- Boats can only move on water; exiting near deep water searches for the nearest shore within 12 m, so pressing exit in the middle of a wide lake may leave you swimming.
- Terrain has no collision mesh by design; the player/animal/vehicle controllers follow `WorldInfo.get_height`, so world geometry can't block movement (buildings aren't solid obstacles yet).
- Mobile back button is not mapped yet; use the on-screen MENU button.
- English-only UI strings for now; save/settings are device-local (`user://`).

## Known Risks to Watch in First CI Run
- Godot `editor_settings-4.tres` Android SDK/JDK/keystore properties may differ slightly by version; workflow prints the settings and export logs to help diagnose.
- If `--export-debug` with prebuilt templates requires an additional SDK component, the Android Build logs will show it and the workflow will be adjusted.
- GDScript strict typing issues can surface at import/test time; the Validate Project workflow reports the exact script and line.
