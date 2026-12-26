# Lanternbound: Ashes of the Astral Grove (提灯者：星穹圣林)

An **HD-2D Real-Time Fantasy Action-Adventure** built with **Godot 4.8 (Forward+)** and **Blender 4.3**, adopting the iconic *Octopath Traveler*-inspired **HD-2D visual craft** (true 3D pixel-textured worlds + 2D pixel sprites + tilt-shift DoF bokeh + warm/cool lighting & fog) paired with an **original fantasy story and real-time action combat system** (not turn-based).

---

## Live In-Engine Screenshots (Godot 4.8 Metal Forward+)

### Aldervale Haven — Twilight Riverside Village
![Aldervale Haven HD-2D](docs/screenshot_village.png)

### The Eclipse Sanctum — Real-Time Boss Arena (Aurelion, The Eclipse Warden)
![Eclipse Sanctum HD-2D](docs/screenshot_sanctum.png)

---

## HD-2D Visual Pipeline Highlights

Built following the true HD-2D production workflow:

1. **True 3D Pixel-Textured Architecture (`tools/build_blender_assets.py` -> Blender 4.3 `.glb`)**
   - Half-timbered cottages & tavern with **dark overhanging eaves** and **warm glowing emissive mullioned windows**
   - Arched stone bridge, spinning wooden waterwheel, octagonal town fountain, true-3D striped market stalls (perspective-safe from any camera angle), street lanterns, Astral Braziers, ruin pillars, and the glowing Moon-Gate portal
   - Strict **Nearest-Neighbor pixel filtering** and **matte roughness (`0.88–0.96`)** on cobblestones, stone bricks, wood planks, and grass (zero glossy plastic sheen)
2. **Curved Bowl-Shaped Layered Foliage 3D Trees**
   - Real 3D tapered bark trunks & diverging branches topped with staggered, convex bowl-curved pixel-art leaf cluster cards (`tree_emerald.glb`, `tree_autumn.glb`, `tree_blossom.glb`, `bush_cluster.glb`) with alpha-scissor cutout and double-sided shading
3. **2D Pixel-Art Characters & Colossal Boss (`assets/sprites/`)**
   - Crisp `Sprite3D` billboards with real dynamic 3D cast shadows (`Lyra` 4-direction walk + combat slash & lantern flare animations, 3 town NPCs, `Hollow Stalker`, `Eclipse Sentinel`, and colossal 160×160 animated boss `Aurelion, The Eclipse Warden`)
   - Includes `tools/import_nanobanana_sheet.py` for 1-command chroma-key slicing & foot-alignment of Nano Banana 3 generated sheets
4. **Cinematic HD-2D Camera, Shaders & Atmospheric Audio**
   - Telephoto `33°` FOV miniature diorama camera with live **Tilt-Shift Depth of Field (`CameraAttributesPractical`)**, exponential twilight mist, ACES Filmic tonemap, soft HDR glow bloom, floating fireflies, custom pixel-sparkle river water (`shaders/hd2d_water.gdshader`), and swirling portal vortex (`shaders/portal_vortex.gdshader`)
   - Original synthesized fantasy BGM loops (`bgm_village.wav`, `bgm_sanctum.wav`), **4 surface-aware footsteps** (stone, wood, grass, water), combat/spell SFX, and automatic BGM ducking (`-4.5 dB`) on dramatic abilities & boss phases

---

## Original Gameplay & Real-Time Action Combat

Unlike turn-based JRPGs, *Lanternbound* plays as a fast, tactile **real-time action-adventure**:

| Input | Action |
| :--- | :--- |
| **`W A S D` / Arrow Keys** | 8-directional 3D movement with surface-aware footsteps |
| **`J` / Left Click** | **3-Hit Arcane Blade Combo** (scaling damage, crescent slash VFX, micro hitstop, builds Starlight) |
| **`Space` / `Shift`** | **Astral Blink Dash** (invulnerability frames + cyan-gold ghost afterimage trail) |
| **`K` / Right Click** | **Lantern Flare** (35 Starlight — cinematic camera sweep, AoE starlight nova stun + ignites nearby Astral Braziers) |
| **`E` / `Enter`** | Speak with NPCs, rekindle **Astral Braziers** (+HP, +Starlight, weakens Boss), enter **Moon-Gate Portal** |
| **`Q`** | Cycle 3D diorama camera orbit angle (`-20° / 0° / +20°`) |

### Original Story & Progression
- You play as **Lyra**, Lantern-Bearer of **Aldervale Haven**, fighting back the **Hollow Eclipse**.
- Explore the twilight riverside town, speak with **Elder Orin**, **Captain Vael**, and **Sera the Star-Scholar**, battle patrolling **Hollow Stalkers** and **Eclipse Sentinels** across the northern bridge, rekindle **Astral Braziers** (each lit brazier heals you and permanently increases your damage against the Boss), and cross the **Moon-Gate** to defeat **Aurelion, The Eclipse Warden** in a 2-phase real-time boss battle featuring telegraphed star-pillars, radial orb barrages, and antler charges.

---

## How to Run Locally

1. Open `/Users/li/Desktop/Game1-/project.godot` in **Godot 4.8** (or any Godot 4.4+ Forward+ build), or launch directly from terminal:
   ```bash
   /Users/li/Desktop/downloads/Godot.app/Contents/MacOS/Godot --path /Users/li/Desktop/Game1-
   ```
2. *(Optional)* Regenerate textures, sprites, audio, or Blender 3D `.glb` assets from source scripts:
   ```bash
   python3 tools/generate_pixel_textures.py
   python3 tools/generate_hd2d_sprites.py
   python3 tools/generate_audio.py
   /Applications/Blender.app/Contents/MacOS/Blender --factory-startup --background --python tools/build_blender_assets.py
   ```
3. *(Optional)* Drop in custom **Nano Banana 3** sprite sheets (solid `#FF00FF` background):
   ```bash
   python3 tools/import_nanobanana_sheet.py raw_sheet.png assets/sprites/lyra_walk.png --rows 4 --cols 4 --cell 48
   ```

---

## Project Structure

```text
Game1-/
├── project.godot
├── scenes/Main.tscn
├── scripts/
│   ├── core/          # game_manager.gd, audio_manager.gd, main.gd
│   ├── player/        # player.gd (real-time combo, blink dash, lantern flare)
│   ├── enemies/       # enemy_base.gd, boss_aurelion.gd
│   ├── world/         # hd2d_camera.gd, hd2d_scene_helper.gd, interactable.gd, village_zone.gd, sanctum_zone.gd
│   └── ui/            # hud.gd (portrait, bars, dialogue, boss HUD, floating damage)
├── shaders/           # hd2d_water.gdshader, portal_vortex.gdshader
├── assets/
│   ├── models/        # 14 Blender 4.3 .glb 3D models (houses, bridge, stall, curved-leaf trees, moon gate...)
│   ├── textures/      # Matte pixel textures, emissive windows & 512px sanctum mosaic, foliage cards
│   ├── sprites/       # Pixel-art sprite sheets, boss animation strip, dialogue portrait
│   └── audio/         # Fantasy BGM loops, 4 surface footsteps, combat & UI SFX
├── docs/              # Live rendered Godot 4.8 screenshots
└── tools/             # Blender generator, pixel texture/sprite/audio generators & Nano Banana importer
```
