# BUILD GUIDE — GitHub Actions Only

**Important:** No development tools are installed on the user's phone. Godot, export templates, JDK, Android SDK and all builds run on GitHub-hosted runners.

## Workflows

| Workflow | File | Trigger | What it does |
|---|---|---|---|
| Validate Project | `.github/workflows/validate-project.yml` | push to `main`, PR, manual | Data validation, GDScript load check, automated gameplay tests, headless main-scene smoke test. Uploads `validation-report` artifact. |
| Android Build | `.github/workflows/android-build.yml` | push to `main`, PR, manual | Installs toolchain, validates, tests, exports **ARMv7 debug APK** and **Universal debug APK**, checks ARMv7 native library + package metadata + signature, uploads artifacts. |
| Android Release | `.github/workflows/release.yml` | manual (`workflow_dispatch`) | Runs validation/tests, exports release-signed APK if signing secrets exist, else debug-signed preview, optionally publishes a GitHub Release. |
| Shared setup action | `.github/actions/setup-godot-android/action.yml` | used by build/release | JDK 17, Android SDK packages, cached Godot 4.5.1 editor + export templates, debug keystore, Godot editor settings. |

## Toolchain Versions (pinned)
- **Godot:** `4.5.1-stable` (Linux x86_64 editor + matching `Godot_v4.5.1-stable_export_templates.tpz`)
- **JDK:** Temurin 17 (`actions/setup-java@v5`)
- **Android SDK:** official command-line tools `11076708` downloaded from `dl.google.com`, `sdkmanager` installs `platform-tools`, `platforms;android-34`, `build-tools;34.0.0` (cached under `~/android-sdk`)
- **Runner:** `ubuntu-22.04`
- **Actions:** `actions/checkout@v4`, `actions/setup-python@v5`, `actions/setup-java@v5`, `actions/cache@v4`, `actions/upload-artifact@v4`, `softprops/action-gh-release@v2`

## Why Godot 4.5.1?
- Godot 4.5.x official Android export templates include the **arm32 / armeabi-v7a** native library, which the Redmi 9A (Android 10, 32-bit userspace) requires.
- GL Compatibility renderer is the safest, lightest renderer for the Helio G25 / PowerVR GE8320.
- Godot 4.5.x uses JDK 17 and Android SDK platform/build-tools 34 for the standard prebuilt-template APK export (`gradle_build/use_gradle_build=false`), so no Gradle build template needs to be committed. This keeps the APK smaller and the build faster and more reliable in CI.

## Export Presets
`export_presets.cfg` contains:
1. **Android ARMv7** — `architectures/armeabi-v7a=true`, others false → `export/MyanmarOpenworld-Android-ARMv7-debug.apk`
2. **Android Universal** — `armeabi-v7a=true`, `arm64-v8a=true` → `export/MyanmarOpenworld-Android-debug.apk`

Both use package `com.gikoko.myanmaropenworld`, `package/signed=true`, landscape default (from project settings), immersive mode enabled.

## CI Export Details
- Import: `godot --headless --path . --import`
- Tests: `godot --headless --path . res://tests/run_tests.tscn`
- Smoke: `godot --headless --path . --quit-after 90 -- --smoke`
- Export: `godot --headless --path . --export-debug "Android ARMv7" export/MyanmarOpenworld-Android-ARMv7-debug.apk`
- Debug keystore: generated per-run with `keytool`, provided through `GODOT_ANDROID_KEYSTORE_DEBUG_PATH/USER/PASSWORD` and Godot `editor_settings-4.tres` (`export/android/android_sdk_path`, `export/android/java_sdk_path`, `export/android/debug_keystore*`).
- APK verification checks:
  - file exists and is > 1 MB
  - `unzip -l` contains `lib/armeabi-v7a/libgodot_android.so` and `assets/`
  - `aapt2 dump badging` reports package `com.gikoko.myanmaropenworld` and `armeabi-v7a` in `native-code`
  - `apksigner verify --verbose` succeeds
- Reports/logs uploaded as `android-build-report` (also on failure).

## Downloading the APK (phone only)
1. GitHub → repository → **Actions** → **Android Build** → latest green run.
2. Under **Artifacts**, download `MyanmarOpenworld-Android-ARMv7-debug` (a `.zip`).
3. Extract the APK on the phone and install it (allow "Install unknown apps" for the file manager).
4. No Termux packages, Godot installs or compilers are needed on the phone.

## Release Signing (GitHub Secrets only)
Never commit keystores or passwords. To enable signed release builds, add repository secrets:
- `ANDROID_KEYSTORE_BASE64` — base64 of your release `.jks`/`.keystore`
- `ANDROID_KEYSTORE_PASSWORD` — store password
- `ANDROID_KEY_ALIAS` — key alias
- `ANDROID_KEY_PASSWORD` — key password (optional if same as store password)

Then run **Actions → Android Release → Run workflow** with `version` (e.g. `v0.1.0`) and `publish_release` / `prerelease` options.
Without these secrets the workflow still succeeds, producing `MyanmarOpenworld-Android-release-preview-debug.apk` (debug-signed preview) and clearly notes this in the report and release body.

## Modifying the Project
- Content changes: edit JSON under `data/` (the validator catches broken references).
- Code changes: edit GDScript under `scripts/`; the `Validate Project` workflow loads every script and runs the test suite to catch parse/runtime errors.
- Commit and push to `main`; the workflows run automatically. Artifacts are stored in GitHub Actions storage (never committed to git). `.gitignore` excludes `.godot/`, APKs, AABs, keystores, caches.

## Local Commands (Reference Only — CI Does These)
```bash
python3 tools/validate_data.py
godot --headless --path . --import
godot --headless --path . res://tests/run_tests.tscn
godot --headless --path . --quit-after 90 -- --smoke
godot --headless --path . --export-debug "Android ARMv7" export/MyanmarOpenworld-Android-ARMv7-debug.apk
```
