# DREAMLAND RUSH — Godot starter project

A playable 3D endless-runner prototype built for Godot 4.x using only built-in meshes and GDScript.

## Included
- Exactly five lanes with bounded left/right movement
- Swipe left/right, up to jump, down to slide
- Automatic forward-running score/distance
- Random obstacle and star spawns
- Collision/game-over, pause, restart
- Flower garden scenery, floating islands, rainbow and simple flying-cat characters
- Mobile-friendly GL Compatibility renderer

## Open
1. Install/open Godot 4.x (the project was authored for Godot 4.x).
2. Import `project.godot` from this folder.
3. Open the project and press Play (F6/F5).
4. On desktop, use arrow keys or WASD/Space. On touchscreen, swipe.

## Export Android APK
An APK is not included: Android export requires Godot's Android build templates, Android SDK, Java, and signing/export setup.
In Godot: Editor > Manage Export Templates, install matching templates; then Project > Export > Add Android. Configure SDK paths and export a debug APK.

## Important
This is a functional prototype foundation, not a finished commercial-quality game. It uses procedural primitive art rather than high-detail imported 3D assets, and audio, character selection, multiple biome transitions, and advanced power-ups are not yet implemented. The project is deliberately lightweight for testing on a modest phone.


## Build an Android APK using GitHub (phone-friendly)
This project includes `.github/workflows/android-apk.yml` and `export_presets.cfg`.

1. Sign in to GitHub and create a **new public repository** (a private repository also works if Actions are enabled).
2. Upload the contents of this ZIP to the repository (not the ZIP file itself).
3. Open the repository's **Actions** tab and allow workflows if GitHub asks.
4. Open **Build DREAMLAND RUSH Android APK** and tap **Run workflow** (or wait for the first push build).
5. When the run finishes successfully, open that run, scroll to **Artifacts**, and download `Dreamland-Rush-Android-APK`.
6. Extract the downloaded artifact ZIP; it contains `DreamlandRush.apk`.

This workflow builds a debug APK for 64-bit ARM Android devices. It is not signed for Play Store release. GitHub account/repository setup and a successful Actions run are required; this ZIP itself is not an APK.
