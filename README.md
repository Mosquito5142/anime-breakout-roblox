# Anime Breakout: Ninja Valley (Roblox + Blender 3D)

A stylized anime-themed Breakout / Arkanoid Boss Raid game built for **Roblox Studio** using **Luau**, **Roblox Studio MCP**, and **Blender 5.3.1** 3D assets.

> Current state and how to continue on another computer: see the top of `PROJECT_MEMORY.md` (Thai).

## Features
- **Three stages**: LV1 Yomigura, LV2 Shirogane, LV3 Verdan (endless health, score = damage), solo or teams of 1-4
- **Helpers** drop in with a short scene, use one heavy technique and leap out again; every hit is explained on screen in Thai
- **3 Unique Anime Heroes (Ball-Transform Skills `Q / E / R`)**
  - **Zoro (`Santoryu`)**: Bandana Oni Giri (`Q`), Dragon Twister (`E`), Asura 9-Sword 2.5s 3D Cutscene (`R`)
  - **Gojo (`Infinity`)**: Lapse Blue Gravity Pull (`Q`), Reversal Red Repulsion Blast (`E`), Hollow Purple 2.5s 3D Cutscene (`R`)
  - **Luffy Gear 5 (`SunGod`)**: Gomu Rubber Whip Ricochet (`Q`), Gum-Gum Giant Balloon (`E`), Bajrang Gun 2.5s 3D Cutscene (`R`)
- **Active 3D Boss Combat (`ShadowShogun`)**: Fires 3D slash waves, falling shadow meteors, and Phase 2 shadow lasers with Perfect Dodge (`Space`) & Stun mechanics.
- **Zero-Neon Anime Cel-Shaded Visuals**: Wano Golden-Hour lighting, `Highlight` ink outlines, `ParticleEmitter` anime bursts, and sculpted Blender 5.3.1 `.glb` models (`ShadowShogunBoss`, `AnimeToriiGate`, `SantoryuKatana`, `NichirinBlade`, `BajrangFist`).

## Structure
- `src/Shared/` — `GameConfig.luau`, `Remotes.luau`
- `src/Server/` — `Main.server.luau`, `MatchManager.luau`, `BreakoutEngine.luau`, `BossAI.luau`, `PlayerDataManager.luau`
- `src/Client/` — `ArenaController.client.luau`, `VFXController.client.luau`, `HUDController.client.luau`
- `src/Blender/` — Headless Blender 5.3.1 Python sculpting scripts
- `assets/blender/` — Exported `.glb` 3D assets
- `PROJECT_MEMORY.md` — Persistent project architecture & Asset ID memory
