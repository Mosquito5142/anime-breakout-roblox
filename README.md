# Hero Brick Breaker (Roblox + Blender 3D)

A stylized cel-shaded Brick Breaker / Arkanoid Co-op Boss Raid game built for **Roblox Studio** using **Luau**, **Roblox Studio MCP**, and **Blender 5.3.1** 3D assets.

> Current state and how to continue on another computer: see the top of `PROJECT_MEMORY.md` (Thai).
> Maintainer guide / แผนที่โค้ด (ปรับสกิล แก้คัตซีน ขั้นตอนซิงก์และ Publish): [`docs/GAME_GUIDE.md`](docs/GAME_GUIDE.md)

## Features
- **Three stages**: LV1 Yomigura, LV2 Shirogane, LV3 Verdan (endless health, score = damage), solo or teams of 1-4
- **Helpers** drop in with a short scene, use one heavy technique and leap out again; every hit is explained on screen in Thai
- **3 Unique Anime Heroes (Ball-Transform Skills `Q / E / R`)**
  - **Triple Blade Pirate (`TriplePirate`)**: Bandana Triple Slash (`Q`), Blade Cyclone (`E`), Phantom Nine-Blade 9-Sword 2.5s 3D Cutscene (`R`)
  - **Blindfold Sorcerer (`BlindfoldMage`)**: Lapse Blue Gravity Pull (`Q`), Reversal Red Repulsion Blast (`E`), Violet Erasure 2.5s 3D Cutscene (`R`)
  - **Rubber Laugh Captain Awakened (`RubberCaptain`)**: Stretch Punch Chain steam-pump blink-warp punches (`Q`), Inflated Giant Form Balloon (`E`), Skyfall Giant Fist 2.5s 3D Cutscene (`R`)
- **Active 3D Boss Combat (`ShadowShogun`)**: Fires 3D slash waves, falling shadow meteors, and Phase 2 shadow lasers with Perfect Dodge (`Space`) & Stun mechanics.
- **Zero-Neon Anime Cel-Shaded Visuals**: Wano Golden-Hour lighting, `Highlight` ink outlines, `ParticleEmitter` anime bursts, and sculpted Blender 5.3.1 `.glb` models (`ShadowShogunBoss`, `CrimsonToriiGate`, `TripleBladeKatana`, `SunforgedBlade`, `SkyfallFist`).

## Structure
- `src/Shared/` — `GameConfig.luau`, `Remotes.luau`
- `src/Server/` — `Main.server.luau`, `MatchManager.luau`, `BreakoutEngine.luau`, `BossAI.luau`, `PlayerDataManager.luau`
- `src/Client/` — `ArenaController.client.luau`, `VFXController.client.luau`, `HUDController.client.luau`
- `src/Blender/` — Headless Blender 5.3.1 Python sculpting scripts
- `assets/blender/` — Exported `.glb` 3D assets
- `PROJECT_MEMORY.md` — Persistent project architecture & Asset ID memory
