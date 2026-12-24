# Project Memory — Anime Breakout (Roblox)

> อ่านหัวข้อ "สถานะล่าสุด" ก่อน ส่วนที่อยู่ใต้ "ประวัติเก่า" เป็นบันทึกของเวอร์ชันก่อนๆ บางอย่างเปลี่ยนไปแล้ว

## สถานะล่าสุด (2026-12-24)

### เปิดทำต่อที่เครื่องอื่น

1. ล็อกอิน Roblox Studio ด้วยบัญชีเจ้าของเกม แล้วเปิดเกม `ทดสอบ` (placeId `135855008121793`, universeId `10793132297`) ตัวเกมทั้งหมดอยู่บน Roblox ไม่ต้องย้ายไฟล์ กด Play เทสได้เลย (เซฟล่าสุดเวอร์ชัน 126)
2. `git clone https://github.com/Mosquito5142/anime-breakout-roblox.git` ได้โค้ดสำเนา สคริปต์ปั้นโมเดล ไฟล์โมเดล และเอกสาร
3. Studio คือของจริง ส่วน `src/` เป็นสำเนา แก้ใน Studio แล้วต้องแก้ไฟล์ให้ตรงกัน
   - `src/Shared` → `ReplicatedStorage.Shared`
   - `src/Server` → `ServerScriptService.Server`
   - `src/Client` → `StarterPlayer.StarterPlayerScripts.Client`
   - `src/World/*.luau` คือโค้ดสร้างฉาก รันในโหมด Edit ครั้งเดียว ฉากอยู่ใน `ReplicatedStorage.StageSets`
4. ใน Studio ข้อมูลผู้เล่นไม่ถูกเซฟ (ปิดสิทธิ์ data store ไว้) คะแนนและกระดานจะเริ่มใหม่ทุกครั้งที่กด Play เป็นเรื่องปกติ

### เสร็จแล้ว

- ล็อบบี้: วงรวมทีม 1–4 คน เลือกด่าน LV1–3 เควสรายวัน สุ่มทีละ 1/10 คะแนนบนหัว ตั้งค่าเสียง
- เล่นทีม 1–4 คน ท่าไม้ตายเข้าคิวไม่ทับกัน ท่า F (Fusion) รวม Duo พิเศษ 4 คู่ หน้าสรุป MVP
- LV1 Yomigura, LV2 Shirogane, LV3 Verdan (เลือดไม่จำกัด คะแนน = ดาเมจ)
- กระดาน Top 10 เดี่ยว/ทีม ข้างประตูสถานี (`Server/Leaderboard`, `Client/TopBoard`) ตอน TEST_MODE คะแนนเก็บแยกจากกระดานจริง
- โมเดลที่อัปโหลดแล้ว (ชิ้นส่วนอยู่ใน `ReplicatedStorage.Kit` ชื่อ `<ตัว>_<ข้อต่อ>`)

| ด่าน | ตัว | Asset ID |
|---|---|---|
| LV2 | Shirogane | 110635124281737 |
| LV2 | Utsuro | 108181611265104 |
| LV2 | Yukihana | 135809662599186 |
| LV2 | Dondoro | 98017608176454 |
| LV3 | Verdan | 139951356624900 |
| LV3 | Carmine | 97809702207486 |
| LV3 | Mauve | 125775001631577 |
| LV3 | Fern | 81796996167868 |

### ลูกน้อง ท่าบอส และข้อความไทย (เสร็จ 2026-12-24)

1. **ลูกน้อง LV2/LV3 ไม่ยืนค้างสนาม**: โผล่ทีละตัวพร้อมคัตซีน 2.7 วิ ใช้ท่าหนักหนึ่งชุด แล้วโดดออกไป (ครั้งแรกราววินาทีที่ 15 แล้วเว้นราว 26 วิ) ภาพอยู่ใน `Client/Helpers` กติกาอยู่ใน `Server/Shirogane` (`Visit`) และ `Server/Verdan` (`Spell`)
2. **ท่าบอสใหม่**: Shirogane กำปั้นรัว (`FistMarch`) สองแขนหนีบ (`ArmClose`) / Verdan พัดกระสุน (`BoltFan`) กรงราก (`Cage`) และคัตซีนคลั่งตอนเลือดครึ่ง/ขึ้นเลเวล
3. **ข้อความในเกมเป็นไทย** ชื่อท่าและชื่อตัวละครคงเดิม
4. **การ์ด "โดนอะไร"** (`Client/HitNote`): ชื่อท่า ผล วิธีหลบ แถบเวลา และแสงขอบจอ ถ้าเพิ่มท่าบอสใหม่ ให้ส่ง `Cause` แล้วเพิ่มข้อความในตาราง `STUNS`
- ตัวเลขทั้งหมดปรับได้ที่ `Shared/GameConfig` (`Boss.Shirogane`, `Boss.Verdan`, `Helpers`)
- ผลบอท: ตัว Common ที่เล่นดีชนะ LV2 ได้ 14 จาก 18 ตา ฝีมือกลางๆ ใช้ตัว Common ยังแพ้ LV2 / LV3 ตัว Common ที่เล่นดีได้ราว 5,000–7,800

### ก่อนเปิดให้คนเล่นจริง

- ปิด `GameConfig.TEST_MODE` (ตอนนี้เปิดทุกตัวละครทุกด่าน และมีปุ่ม "พลังเต็มตลอด")
- ยังไม่เคย publish ให้ทำเมื่อเจ้าของเกมสั่งเท่านั้น

### กติกาของเจ้าของเกม

- ห้ามแก้ เปลี่ยนสี หรือปรับหน้าตาโมเดลที่คอนเฟิร์มแล้ว เห็นอะไรผิดให้บอกก่อน
- โมเดลใหม่ส่งรูปให้ดูก่อนใส่เกม
- ผู้เล่นใหม่ต้องสุ่มตัวแรกก่อนเล่น ลูฟี่ โซโล โกโจ เป็นตัวเก่งระดับ Mythic
- เงินมาจากเควสเป็นหลัก สุ่ม 10 ได้ราว 2 รอบต่อวัน
- ยากได้แต่ห้ามโกงหรือบังคับแพ้: ทุกท่ามีสัญญาณเตือนและเดินหลบทัน (รายละเอียดใน `docs/superpowers/specs/2026-12-24-three-stages-design.md`)
- ตอบเจ้าของเกมเป็นภาษาไทยง่ายๆ

### เครื่องมือ

- `tools/BalanceSim.luau` บอทเล่นทั้งแมตช์เพื่อวัดความสมดุล วิธีใช้อยู่หัวไฟล์
- `src/Blender/build_stage2.py`, `build_stage3.py` + `sculpt.py` ปั้นโมเดล → `assets/blender/stages`

---

# ประวัติเก่า

> Persistent memory file maintained automatically so no key decisions, IDs, or progress are lost after `/compact`.

## 1. Environment & Connected Roblox Studio

- **Workspace Path:** `c:\Users\PC\Desktop\CODE\MCPROBLOX`
- **Connected Roblox Place:** `ทดสอบ`
  - `placeId`: `135855008121793`
  - `universeId`: `10793132297`
- **Installed Custom Skills:**
  - `stud-model-craft` (installed in workspace `.agents/skills/stud-model-craft`, global `~/.gemini/config/skills/stud-model-craft`, and Roblox Studio Assistant Personal Skills)
- **Existing Test Assets in Place:**
  - `workspace.SanctumSanctorum` (532 parts, Classic Stud style)

## 2. Game Concept (Initial Pitch)

- **Genre:** Anime Breakout / Arkanoid on Roblox
- **Core Loop:** Paddle at the bottom bounces an "Energy Orb" (ลูกพลัง เช่น กระสุนวงจักร, บอลเก็งกิ) inside a rectangular arena to smash "Bosses" or "Enemy Armies" at the top.
- **Anime Ultimate Skills (Examples):**
  - Split into 50 balls (Multi-Ball Barrage)
  - Fire Lasers from paddle
  - Enlarge ball to Giant Spirit Bomb size
- **Key Goal:** Design compelling **Multiplayer / Co-op / PvP** modes so players can play with friends and other players!

## 3. Design Decisions (Grill-Me Tree)

### Round 1 (Settled)

- **Multiplayer Mode:** Hybrid — **Co-op Boss Raid (2–4 players)** + **PvP 1v1/2v2** (breaking blocks sends hazard/obstacle waves to the opponent's board)
- **Perspective & Art Style:** **3D Angled Top-Down** in **Classic Stud Style** (`stud-model-craft`) + glowing **Neon Anime VFX**
- **Paddle Control:** **Avatar-as-Paddle** — Roblox character runs/dashes left-right holding an Energy Shield/Paddle (supports A/D, Arrow keys, Mouse follow, and Touch drag)
- **Progression Loop:** **Anime Ability Gacha / Loadout + Multi-World Boss Stages** (unlock & equip Ball Styles + Active Ultimates using earned Coins/Gems)

### Round 2 (Settled)

- **Co-op Coordination:** Shared wide arena (all 2–4 players run freely across the bottom rail) + **Alley-Oop Pass** (bouncing a teammate's orb buffs its speed & damage) + **Shared Team Sync Gauge**
- **Boss Mechanics:** Interactive Boss attacks with **red floor telegraph warnings** (meteors / laser beams to dash-dodge) + Boss spawns armored shield blocks
- **Ultimate System:** **Energy Gauge** fills on block hits & combos → triggers 3 Starter Ultimates (`Shadow Clone 50-Ball`, `Kamehameha Laser`, `Giant Spirit Bomb Piercing`) + `Dash` button to save balls / dodge attacks
- **Phase 1 MVP Scope:** Complete playable **Vertical Slice**:
  - Lobby (join queue pad for 1–4 players, Shop/Gacha & Loadout UI)
  - Co-op Boss Raid Arena (1–4 players, Classic Stud style)
  - Full Breakout Physics + Destructible Enemy Blocks + Boss AI with telegraphed attacks
  - 3 Starter Anime Ultimates + Dash + Alley-Oop Pass + Team Sync
  - Coin rewards + Free In-Game Coin Ability Roll (Gacha) & Loadout equip
  - _Phase 2 (later):_ PvP 1v1/2v2 mode & additional Worlds

### Round 3 (Settled)

- **World 1 & Boss 1 Theme:** **World 1: Ninja Valley (หุบเขานินจา)** — Boss: **Shadow Shogun (จักรพรรดิเงาอสูร)** - **Ball Loss & Lives:** **Shared Team Hearts (5 Hearts)** — clone balls from Multi-Ball Barrage do NOT cost hearts when dropped; only dropping the last primary ball costs 1 heart and respawns a fresh ball
- **Existing Place Cleanup:** Delete `workspace.SanctumSanctorum` to start with a clean map for the new Lobby + Ninja Valley Boss Raid Arena

## 4. Implementation Status

- **Phase:** Phase 1 MVP **COMPLETE & VERIFIED** in Roblox Studio (`ทดสอบ`, `placeId: 135855008121793`)!
- **Deployed Studio Hierarchy:**
  - `Workspace.World.Lobby` (Ninja Dojo Plaza, Torii Gate, 4 Sakura Trees, Stone Lanterns, `QueuePad`, `GachaShrine` [`OpenGacha`], `LoadoutStand` [`OpenLoadout`])
  - `Workspace.World.Arena` (60×84 Classic Stud Board, Neon Bumpers, `PaddleRail` Z=34, `DangerStrip` Z=40, `BossThrone` Z=-34, `ShadowShogun` 18-stud Samurai Boss, `Blocks`/`Balls`/`Effects` folders)
  - `ReplicatedStorage.Shared.{GameConfig, Remotes}`
  - `ServerScriptService.Server.{Main, PlayerDataManager, BreakoutEngine, BossAI, MatchManager}`
  - `StarterPlayer.StarterPlayerScripts.Client.{ArenaController, VFXController, HUDController}`
- **Local Source Mirror:** `c:\Users\PC\Desktop\CODE\MCPROBLOX\src\` (all 11 `.luau` files in sync with Studio)
- **Playtest Verification:**
  - Zero script errors on Server & Client (`get_console_output` verified)
  - Active gameplay verified: Energy Orb smashed 19 blocks in 1.2s, triggered Bomb AoE, dealt Boss damage (`2375/2500 HP`), built `18x COMBO`, filled `ENERGY 100/100` & `TEAM SYNC 82%`
  - Fixed `ScreenGui.IgnoreGuiInset = false` so top HUD sits cleanly below Roblox's topbar
- **3D Sculpted Mesh Assets (`generate_mesh` Upgraded):**
  - `ShadowShogun` Boss: Asset ID `136796595337717` (19.5 studs tall, obsidian/crimson samurai + twin katanas)
  - `ToriiGate`: Asset ID `92925742018852` (21 studs tall, curved tiled eaves)
  - `DojoPavilion`: Asset ID `90076413427373` (20 studs tall, glowing shoji screens + sweeping roof)
  - `SakuraTree`: Asset ID `135125748852063` (8 organic cherry blossom trees across Lobby & Ninja Valley)
  - `GachaShrine`: Asset ID `127709722917165` (13.5 studs tall, mystical purple crystal altar w/ `OpenGacha` prompt)
  - Floor/Wall PBR upgraded from flat Plastic → `Cobblestone`, `WoodPlanks`, `Basalt`, `Slate`, `Grass`
- **Next Planned Phase (Phase 2):**
  - PvP 1v1 / 2v2 Split-Board Mode (breaking blocks sends obstacle/curse waves to opponent's side)
  - Additional Worlds & Bosses + more Anime Ultimates

## 5. Major Visual & Gameplay Pivot (COMPLETED & VERIFIED — 2026-12-23)

- **Blender 5.3.1 Installed & 4 Stylized Anime `.glb` Models Exported** (`src/Blender/build_anime_assets.py` → `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender\`):
  - `SantoryuKatana.glb` (4,312 tris) — curved blade + gold tsuba + wrapped tsuka
  - `NichirinBlade.glb` (3,696 tris) — flame tsuba + crimson-black blade
  - `AnimeToriiGate.glb` (2,972 tris) — curved Japanese Torii gate
  - `ShadowShogunBoss.glb` (6,936 tris) — horned kabuto + armored samurai boss
  - _Note on Studio Open Cloud import:_ `asset:read`/`asset:write` scopes are allowed, `upload_directories` is currently empty — user can either approve `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender` in Studio MCP Permissions or drag-drop the 4 `.glb` files straight into Studio's Asset Manager (`Import 3D`).
- **Anime Hero Kit System (DEPLOYED & VERIFIED IN PLAYTEST):**
  1. **Santoryu Swordsman (Zoro — 3 Katanas welded incl. Mouth Katana!):** `Q` Oni Giri / `E` 1080 Pound Phoenix / `R` Asura: 9-Sword Awakening
  2. **Hinokami Slayer (Tanjiro — Nichirin Blade!):** `Q` Water Surface Slash / `E` Hinokami Kagura / `R` Sun Halo Dragon Dance
  3. **Infinity Sorcerer (Gojo — Orbiting Blue & Red Orbs!):** `Q` Lapse: Blue / `E` Reversal: Red / `R` Hollow Purple (Blue+Red merge → giant 5x purple sphere!)
- **Cinematic Slow-Paced Gameplay (DEPLOYED & VERIFIED):**
  - `BALL_RADIUS = 2.6` (`5.2`-stud diameter verified), `BALL_BASE_SPEED = 24`, `BALL_MAX_SPEED = 40`, `HITSTOP_BOUNCE = 0.06s`, `HITSTOP_ULTIMATE = 0.45s`
  - **Pure `A / D` (and Arrow keys) ONLY** — MouseMovement hijacking completely removed! `PADDLE_MOVE_SPEED = 24` with strafe lean, procedural anime skill poses, camera zoom-in, and full-screen Kanji Cut-In Banner!

## 6. Update v2 Design (Locked via `/grill-me` — 2026-12-23)

- **3 Truly Unique Ball-Transform Anime Heroes (Zero Copy-Paste Mechanics!):**
  1. **Gojo (`Infinity` — Limitless Sorcerer):**
     - `Q` **Lapse: Blue (อาโอะ)** — Ball transforms into a **Gravity Vortex** for 4.5s that physically **PULLS nearby blocks inward** and crushes them!
     - `E` **Reversal: Red (อาคา)** — Ball violently **DETONATES & PUSHES blocks outward** (knocked blocks collide with other blocks & Boss for chain damage!).
     - `R` **Hollow Purple (虚式「茈」)** — **2.5s Full-Arena 3D Cutscene** (Blue + Red orbit & collide) → fires colossal slow-moving Void Sphere erasing everything!
  2. **Zoro (`Santoryu` — 3-Sword Style):**
     - `Q` **Bandana + Oni Giri (โพกหัว + พุ่งฟัน 3 ดาบ)** — Ball **ties a Samurai Bandana around itself** + sprouts **3 spinning Katanas** and dashes through the nearest block cluster with X-slash cuts!
     - `E` **Dragon Twister (พายุมังกร 3 ดาบ)** — Ball becomes a **Spinning Emerald Sword-Tornado** for 4.5s with wide shredding radius & flying wind slashes!
     - `R` **Asura: 9-Sword Awakening (鬼気九刀流 • 阿修羅)** — **2.5s Full-Arena 3D Cutscene** (demonic sky + 9 spectral blades erupt) → launches 3 giant homing Asura Slash-Blades!
  3. **Luffy Gear 5 (`SunGod` — Rubber Awakening):**
     - `Q` **Rubber Pinball Whip (ยางยืดเด้งคลั่ง)** — Ball becomes a white-cloud **Gear 5 Rubber Orb** that auto-ricochets/snaps between up to 6 nearby blocks like a cartoon pinball!
     - `E` **Gum-Gum Giant Balloon (ลูกโป่งยักษ์กระเด้ง)** — Ball inflates to `3x` bouncy rubber balloon with cartoon smoke rings & shockwave slams on every bounce!
     - `R` **Bajrang Gun (ゴムゴムの猿神銃)** — **2.5s Full-Arena 3D Cutscene** (white clouds + cartoon lightning) → colossal Haki-coated fist slams down from the sky smashing all blocks & Boss!
- **Interactive Boss Combat + Perfect Dodge / Parry:**
  - Shadow Shogun fires visible **3D Dark Katana Slash Waves** and **Falling Meteors** every `5–6s` (faster in Phase 2!).
  - Getting hit **stuns player for 1.5s + drains 15 Energy** (and Phase 2 Heavy Shadow Laser costs **1 Team Heart**!).
  - Pressing `Space` Dash right before impact triggers **PERFECT DODGE / PARRY** (`+25 Energy`, slow-mo flash, floating `"PERFECT DODGE!"` VFX!).
- **3D Cutscenes & Blender Import:**
  - Full-arena 2.5s freeze + 3D camera swoop cutscene on every `R` Ultimate.
  - Request Studio `upload_directories` permission for `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender` to import all Blender `.glb` assets via Open Cloud (`rbx-import-asset`).

- **Last Updated:** 2026-12-23

---

## Plan v2 Deployment & Verification (Completed)

- **Status:** ALL Plan v2 scripts (`GameConfig`, `Remotes`, `BossAI`, `MatchManager`, `BreakoutEngine`, `ArenaController`, `VFXController`, `HUDController`) are deployed to Roblox Studio (`ทดสอบ`, `placeId: 135855008121793`, `CreatorId: 4168570635`).
- **Live Playtest Verification:** Passed with **0 script errors**!
  - Verified giant `5.2x5.2x5.2` Energy Orb, `A/D` + Arrow-only slow-paced movement (`PADDLE_MOVE_SPEED = 24`, `BALL_BASE_SPEED = 24`), and dynamic Q/E/R Hero Skill Dock (`Santoryu`, `Infinity`, `SunGod`).
  - Verified **Shadow Shogun Boss 3D Projectiles** actively firing (`DarkKatanaSlashWave` visible in `Workspace.World.Arena.Effects` and live screenshot).
  - Verified **2.5s Full-Arena 3D Cutscene (`CutsceneEvent`)** firing cleanly with zero runtime errors, plus Defeat/Coin Reward overlay flow.
- **Blender 5.3.1 `.glb` Assets (`assets/blender/`):**
  - 4 stylized `.glb` models exported: `ShadowShogunBoss.glb`, `AnimeToriiGate.glb`, `SantoryuKatana.glb`, `NichirinBlade.glb`.
  - **Open Cloud Upload Note:** `asset:read` and `asset:write` are allowed, but `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender` is not yet added under Studio **Assistant Settings → MCP Permissions → Local file access**. User can either add that folder and ask us to upload automatically, or use Studio's **Import 3D** button directly.

### Blender 5.3.1 Open Cloud Imported Asset IDs (Active & Placed in Studio)

- `ShadowShogunBoss_Blender` (`95267760104016`) → `Workspace.World.Arena.ShadowShogun` (16.5 studs tall, obsidian metal + gold kabuto horns + glowing crimson neon visor, facing `+Z`).
- `AnimeToriiGate_Blender` (`139141633681750`) → `Workspace.World.Lobby.ToriiGate` (18 studs tall, vermilion shrine red + basalt pillar bases + charcoal lacquer cap).
- `SantoryuKatana_Blender` (`90586558455579`) → Lobby showcase + `ReplicatedStorage.BlenderWeapons.SantoryuKatana` (chrome/emerald neon edge + gold tsuba).
- `NichirinBlade_Blender` (`91603359975485`) → Lobby showcase + `ReplicatedStorage.BlenderWeapons.NichirinBlade` (fiery orange-crimson edge + gold flame tsuba).

### Zero-Neon Anime Cel-Shaded Visual Overhaul (Completed)

- **Blender 5.3.1 `BajrangFist.glb` (`107405741358362`)**: Sculpted 7,996-tri clenched Haki fist (curled fingers, knuckles, forearm, Gear 5 white cloud wrap) imported to `ReplicatedStorage.BlenderWeapons.BajrangFist` with SmoothPlastic Cel-Shaded colors + dark ink `Highlight` outline.
- **Zero-Neon World & Lighting**: Converted 29 harsh Neon parts in `World.Arena` & `World.Lobby` to Japanese shrine wood (`WoodPlanks`) / `SmoothPlastic`; set Wano Golden-Hour Lighting (`ClockTime = 16.6`, low Bloom `0.14`, warm `ColorCorrection` & `Atmosphere`); added crisp anime ink `Highlight` outlines; removed all `PackageLink` instances.
- **Zero-Neon Anime VFX & Cutscenes**: Rewrote `VFXController.client.luau` + stripped `Enum.Material.Neon` from `BreakoutEngine`, `BossAI`, `MatchManager`, and `ArenaController`. Cutscenes now use real Blender meshes (`BajrangFist` & 9x `SantoryuKatana`) + `ParticleEmitter` smoke/sparks + jagged comic lightning + auto-hiding `MatchHUD` during 2.5s Letterbox Cutscenes.

## 0. Creative Direction (Owner Decision — 2026-12-24)

- Full-fidelity anime homage is APPROVED by the project owner: heroes may use the original character names, likeness (hair, outfit, colors, weapons, accessories), signature move names, poses, and catchphrases from their source anime (One Piece, Jujutsu Kaisen, Demon Slayer, Dragon Ball, etc.).
- Do NOT rename, genericize, or "make copyright-safe" any character, skill, VFX, or model unless the owner asks. Aim for maximum recognizability and faithfulness.
- The owner has acknowledged the IP/DMCA risk and accepts it (current target: private/test place).


---

## Plan v3 — 16 Anime Heroes Across 4 Franchises (Completed & Verified)
- **Status:** Deployed to Roblox Studio (`ทดสอบ`, `placeId: 135855008121793`) and verified in Live Playtest (`TotalHeroes=16`, `OnePiece=4`, `Naruto=4`, `JujutsuKaisen=4`, `MyHeroAcademia=4`, `Tabs=4`, `HeroCards=16`, `EquipSukuna=true`, **0 Plan v3 script errors**).
- **16 Heroes (all `UnlockedByDefault = true`, 48 unique Q/E/R behaviors, 16 Zero-Neon 3D character props, 16 full 2.5s 3D Cutscenes):**
  1. **One Piece (`OnePiece`)**: `SunGod` (Luffy Gear 5), `Santoryu` (Zoro), `BlackLeg` (Sanji), `FlameFist` (Ace)
  2. **Naruto (`Naruto`)**: `NineTails` (Naruto), `Sharingan` (Sasuke), `CopyNinja` (Kakashi), `UchihaLegend` (Madara)
  3. **Jujutsu Kaisen (`JujutsuKaisen`)**: `Infinity` (Gojo), `KingOfCurses` (Sukuna), `BlackFlash` (Yuji), `TenShadows` (Megumi)
  4. **My Hero Academia (`MyHeroAcademia`)**: `OneForAll` (Deku), `SymbolOfPeace` (All Might), `ExplosionKing` (Bakugo), `HalfColdHalfHot` (Todoroki)
- **New Blender 5.3.1 Cutscene Models Imported to `ReplicatedStorage.BlenderWeapons` (Zero-Neon Cel-Shaded + Ink Outline):**
  - `MalevolentShrine` (`78171051111133`) — Sukuna `R` Domain Expansion Cutscene
  - `TengaiMeteor` (`131782825899365`) — Madara `R` Double Meteor Cutscene
  - `MahoragaWheel` (`76439243830597`) — Megumi `R` Dharma Wheel Cutscene
  - *(Plus existing `BajrangFist` `107405741358362`, `SantoryuKatana` `90586558455579`, `ShadowShogunBoss` `95267760104016`, `AnimeToriiGate` `139141633681750`)*
- **GitHub:** https://github.com/Mosquito5142/anime-breakout-roblox

---

## Plan v3 Continuation — 13 Custom Ball-Hero Models, 39 Skills & 39 Full Cutscenes (`AnimeScenes`) (Deployed & Verified — 2026-12-24)

- **Status:** Deployed 100% into Roblox Studio (`ทดสอบ`, `placeId: 135855008121793`) + synced to `c:\Users\PC\Desktop\CODE\MCPROBLOX\src\` + pushed to GitHub.
- **What Was Deployed & Synced (9 updated modules + cleanup):**
  - `Client/AnimeScenes.luau` (2,002 lines, 39 unique 3D anime cutscenes for the 13 roster heroes, using `ReplicatedStorage.Kit` + 3 Blender statues: `MalevolentShrine`, `TengaiMeteor`, `MahoragaWheel`)
  - `Client/SkillShow.luau` (routed roster cutscenes to `AnimeScenes`; deleted obsolete `HeroScenes` & `MarlowScenes` from Studio)
  - `Shared/Roster.luau`, `Shared/GameConfig.luau`, `Shared/HeroPowers.luau` (all 13 new anime heroes + 39 unique Q/E/R skill implementations across `OnePiece`, `Naruto`, `JujutsuKaisen`, `MyHeroAcademia`, with `KingOfCurses` featured on Event Banner)
  - `Client/OrbHero.luau`, `Client/PowerFX.client.luau`, `Client/SkillPreview.luau`, `Server/BreakoutEngine.luau` (wired all 13 custom ball-hero hair/body/wear forms, in-play VFX kinds, practice-street preview, and server skill execution)
- **Verification Results:**
  - `Edit`-mode compile & asset audit: **0 compile errors**, **39/39 `AnimeScenes` matched**, **16/16 heroes present**, **0 missing `Kit` parts**, **0 missing `BlenderWeapons` statues**.
  - Live Playtest (`start_stop_play`): Solo raid (`QuickStartSolo`) + live `KingOfCurses` `MalevolentShrine` cutscene fired cleanly with **0 runtime errors** in `get_console_output`.
