# Project Memory — Anime Breakout (Roblox)

> อ่านหัวข้อ "สถานะล่าสุด" ก่อน ส่วนที่อยู่ใต้ "ประวัติเก่า" เป็นบันทึกของเวอร์ชันก่อนๆ บางอย่างเปลี่ยนไปแล้ว

> **Creative Direction:** All 36 heroes, 12 crews, and 108 skills in this project are original heroes of this game, with their own names, identities, and abilities. See `docs/ROSTER.md` for the authoritative roster.

## สถานะล่าสุด (2026-12-27 · Place **v445** · `Studio == src` 118/118 · `TEST_MODE = false`)

- **เซฟล่าสุดบน Roblox Cloud:** เวอร์ชัน **v445** (`Studio == src` 118/118, `0` script errors, Zero-Neon, `GameConfig.TEST_MODE = false`, ยังไม่ Publish)
- **โหมดสั่งงาน Claude Code 5.6 เริ่มต้น:** `Lean Brief` (`tools/claude_runs/LEAN_BRIEF_TEMPLATE.md` + `tools/claude_runs/capture_hero.py`) ประหยัดโทเคน 71–80% (`$1.66–$2.68` / 20–31 เทิร์น)
- **อัปเกรดล่าสุดที่เสร็จและตรวจผ่านแล้ว (v366 → v445):**
  - ครบ 36/36 Originality Pass, 30/30 Fusion Pairs, 36/36 Awakening A1–A6, Monetization + Target Selector + Security Hardening, Spectate + LeaveMatch + MobileUX (v375)
  - รีเวิร์กสกิล/คัตซีนคุณภาพอนิเมะ: `RubberCaptain` Q เกียร์ 2 (v385), `OrangeFighter` (v393), `BlindfoldMage` R (v396), `FoxRascal` (v400), `CrimsonMoon` (v408), `OrangeReaper` (v422), `MaskedNinja` (v429), `WallBreaker` Q/E/R (v431–v434), `CrimsonCaptain` Q/E/R (v436), `CheckeredBlade` E/R (v437), `SpinningCaptain` ODM Grapple-Wire Q/E/R (v439)
  - **English-First Global Localization (v438):** แปลข้อความผู้เล่นครบ 31 ไฟล์ / 1,134 จุด เป็นอังกฤษล้วน (คงคันจิตกแต่ง `AutoLocalize = false`) พร้อมเปิด Roblox Cloud Automatic Translation ตอน Publish
  - **Read-Only 36-Hero Baseline Report (v445):** บันทึกผลเทสจริงบนโค้ดเดิม 36 ตัว × 4 แผน (`Q / E / R / Mix` = 432 แมตช์ บน LV3 Endless) ที่ `tools/claude_runs/balance_36_baseline_v445.txt` (สคริปต์: `tools/claude_runs/bench_36_strategies.py`)
- **สิ่งที่ต้องทำต่อที่บ้าน (Next Steps — ห้ามแก้เหมารวม ทำตามที่บอสสั่งทีละข้อ):**
  1. **`SpinningCaptain` (Epic) — บอสอนุมัติแล้ว:** ทั้ง **E และ R** ให้โหนสลิง **ข้ามบล็อก** ไปหาบอสเลยตามธีม ODM และ **ช่วงดีบัพ/บัพติดตัวหลังใช้สกิลยังคงลอยและเคลื่อนที่ด้วยสลิงอยู่เหมือนเดิม** (ไม่ไถฟาร์มมานาจากบล็อกระหว่างทาง)
  2. **ลูปอมตะตัวที่เหลือ & สมดุลระดับพลัง (อ้างอิง `balance_36_baseline_v445.txt` — รอบอสเคาะทีละตัว):** ดูรายละเอียดครบใน `docs/AI_HANDOFF.md` หัวข้อ "สิ่งที่ต้องทำต่อที่บ้าน" (กติกาแกนกลาง 2 ข้อ + ไอเดียตามธีมรายตัว + ปรับสมดุล Mythic/Epic/Prism)
  3. **งานก่อน Publish:** แก้บั๊กคัตซีน `PolearmFighter` · Batch Regression หน้าดูตัวอย่างสกิล + `HauntedSwordsman` ก๊อปสกิล · เทสต์มือถือ/3–4 คน · เช็กลิสต์เปิดขาย (`MONETIZATION_PLAN.md` ข้อ 8) · เปิด Roblox Auto-Translate ตอน Publish

---

## สถานะก่อนหน้า (2026-12-25 · Place v236 · `Studio == src`)

- **เซฟล่าสุดบน Roblox Cloud:** เวอร์ชัน **236** (`0 script errors`, Zero-Neon, ยังไม่ Publish / ยังไม่ git commit)
- **สำรองข้อมูลในเครื่อง:** `C:\Users\PC\Documents\AnimeBreakout_Backups\AnimeBreakout_backup_20261225-1639.zip` (`1,304` ไฟล์, `251.24 MB`)
- **เกลาสกิล & คัตซีนฮีโร่ชุดใหม่ 20 ตัว:** เสร็จแล้ว **19 / 20** ตัว (เหลือ `SnowMaiden` ตัวสุดท้ายใน `tools/claude_runs/brief_SnowMaiden_r1.txt`) + คิวแก้ Q `PolearmFighter` เป็นท่าหวดเบสบอล (`brief_PolearmFighter_r2.txt`)
- **Copyright-Safe Originality Pass:**
  - Batch 1 (`RubberCaptain`, `TriplePirate`, `FoxRascal`, `BlindfoldMage`, `CurseTyrant`, `OrangeFighter`) — ผ่านการอนุมัติแล้ว (v214, หมวกครีม-ทีลสำหรับ `RubberCaptain`)
  - Batch 2 (`RoyalPrince`, `CheckeredBlade`, `CrimsonCaptain`, `SpottedSurgeon`, `StarDelinquent`, `GoldenNightLord`) — ผ่านการอนุมัติแล้ว (v218)
  - คิวถัดไปหลัง `SnowMaiden` + `PolearmFighter r2` (รอโทเคน Claude รีเซ็ต 17:10): Batch 3 (`OrangeReaper`, `SpinningCaptain`, `SpikyAngler`, `HauntedSwordsman`, `GoldenChampion`, `FrostfireProdigy`)
- **อัปเกรดเกมเพลย์ & UI ล่าสุด (v198–v234):**
  - ลบการ์ดข้อความ "โดนอะไร" ด้านซ้ายออก เหลือแค่แฟลชขอบจอ + เสียง (`HitNote.client.luau`, v198)
  - แก้บั๊กสกิลไม่โดนบอส/บล็อกตอนกดใกล้บอส (`HeroPowers.luau`: `LANE=22`, `castZ0`, `ThunderWyrmZigzag`, `FigureEightFlameWyrm`, v225)
  - `WindProdigy` E (`TailwindRescue`): เพิ่มเวลา `8วิ → 20วิ`, พลังงาน `55 → 75`, แสดงม่านลม + ภูตลมบินลาดตระเวนที่ `Z = 23.5` เหนือแถบสกิล (v226/v232)
  - แก้หัวล้านกลางกระหม่อม & หน้าม้า + แก้กล่องดำใน `Thumb.luau` ด้วย `Enum.PartType.Ball` ครบทุกตัวที่มีรอยต่อ (`SpinningCaptain`, `ShadowSovereign`, `HauntedSwordsman`, `CheckeredBlade`, `OrangeReaper`, `SnowMaiden`, `AntiMagicBoy`, `WindProdigy`, `PolearmFighter`, `WallBreaker`) + แก้หันหน้า `SnowMaiden` (v230)
  - **Combat HUD ใหม่ (v233–v234):** ถอดกล่องกลางล่างออก เปลี่ยนเป็นรางพลังงาน+ท่ารวมบาง `18px` ชิดขอบล่าง + ปุ่มสกิลวงกลมขวาล่าง (`Dash` ใหญ่สุด, `Q/E/R/F` โค้งรอบๆ, สีเทาเมื่อยังไม่พร้อม) + ไอคอนธีมครบ 108/108 สกิลใน `Client/SkillArt` + ต่อจอยสติ๊กมือถือของ Roblox โดยตรงใน `ArenaController`

---

## สถานะก่อนหน้า (2026-12-24)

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

### ชั้นแอนิเมชันของคัตซีน (2026-12-24)

- `Client/Motion` อยู่ระหว่างฉากกับการวาด: ฉากเขียนท่าลง `rig.pose` เหมือนเดิม แล้ว Motion เชื่อมท่าระหว่างช่วง ใส่สปริงให้มือเท้า ยืดหดตามความเร็ว และวาดเส้นลากตามหมัด เท้า ดาบ
- `OrbHero:Sway` ทำให้ผม หมวก และของที่สะพายเหวี่ยงตามหลัง / `CameraRig.Hit` ค้างภาพสั้นๆ ตอนปะทะ (เรียกจาก `FX.ImpactFrame`)
- `FX.Rubble`, `FX.Scorch`, `FX.Glow` คือเศษถนน รอยไหม้ และแสงวาบของท่าใน `PowerFX`
- `AnimeScenes` ใน Studio (1,787 บรรทัด) กับใน `src/` (2,005 บรรทัด) ไม่ตรงกัน ต้องเลือกก่อนว่าจะใช้ฉบับไหน
- ฮีโร่ชุดใหม่ 20 ตัวมีแค่โมเดลใน `Kit` ยังไม่มีใน Roster, OrbHero และยังไม่มีสกิล

### ก่อนเปิดให้คนเล่นจริง

- ปิด `GameConfig.TEST_MODE` (ตอนนี้เปิดทุกตัวละครทุกด่าน และมีปุ่ม "พลังเต็มตลอด")
- ยังไม่เคย publish ให้ทำเมื่อเจ้าของเกมสั่งเท่านั้น

### กติกาของเจ้าของเกม

- ห้ามแก้ เปลี่ยนสี หรือปรับหน้าตาโมเดลที่คอนเฟิร์มแล้ว เห็นอะไรผิดให้บอกก่อน
- โมเดลใหม่ส่งรูปให้ดูก่อนใส่เกม
- ผู้เล่นใหม่ต้องสุ่มตัวแรกก่อนเล่น กัปตันยาง โจรสลัดสามดาบ นักเวทผ้าปิดตา เป็นตัวเก่งระดับ Mythic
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
  - Enlarge ball to Gathered Star Orb size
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
- **Ultimate System:** **Energy Gauge** fills on block hits & combos → triggers 3 Starter Ultimates (`Mirror Clone Rush 50-Ball`, `SolarWaveBeam Laser`, `Gathered Star Orb Piercing`) + `Dash` button to save balls / dodge attacks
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

- **Blender 5.3.1 Installed & 4 Stylized Anime `.glb` Models Exported** (`src/Blender/build_weapon_assets.py` → `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender\`):
  - `TripleBladeKatana.glb` (4,312 tris) — curved blade + gold tsuba + wrapped tsuka
  - `SunforgedBlade.glb` (3,696 tris) — flame tsuba + crimson-black blade
  - `CrimsonToriiGate.glb` (2,972 tris) — curved Japanese Torii gate
  - `ShadowShogunBoss.glb` (6,936 tris) — horned kabuto + armored samurai boss
  - _Note on Studio Open Cloud import:_ `asset:read`/`asset:write` scopes are allowed, `upload_directories` is currently empty — user can either approve `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender` in Studio MCP Permissions or drag-drop the 4 `.glb` files straight into Studio's Asset Manager (`Import 3D`).
- **Anime Hero Kit System (DEPLOYED & VERIFIED IN PLAYTEST):**
  1. **Triple Blade Pirate (Triple Blade Pirate — 3 Katanas welded incl. Mouth Katana!):** `Q` Oni Giri / `E` 1080 Pound Phoenix / `R` Phantom Nine-Blade Awakening
  2. **Sunfire Slayer (CheckeredBlade — Sunforged Blade!):** `Q` Rippling Water Slash / `E` Sunfire Flame Dance / `R` Sun Halo Dragon Dance
  3. **Blindfold Sorcerer (Blindfold Sorcerer — Orbiting Blue & Red Orbs!):** `Q` Lapse: Blue / `E` Reversal: Red / `R` Violet Erasure (Blue+Red merge → giant 5x purple sphere!)
- **Cinematic Slow-Paced Gameplay (DEPLOYED & VERIFIED):**
  - `BALL_RADIUS = 2.6` (`5.2`-stud diameter verified), `BALL_BASE_SPEED = 24`, `BALL_MAX_SPEED = 40`, `HITSTOP_BOUNCE = 0.06s`, `HITSTOP_ULTIMATE = 0.45s`
  - **Pure `A / D` (and Arrow keys) ONLY** — MouseMovement hijacking completely removed! `PADDLE_MOVE_SPEED = 24` with strafe lean, procedural anime skill poses, camera zoom-in, and full-screen Kanji Cut-In Banner!

## 6. Update v2 Design (Locked via `/grill-me` — 2026-12-23)

- **3 Truly Unique Ball-Transform Anime Heroes (Zero Copy-Paste Mechanics!):**
  1. **Blindfold Sorcerer (`BlindfoldMage` — Limitless Sorcerer):**
     - `Q` **Lapse: Blue (อาโอะ)** — Ball transforms into a **Gravity Vortex** for 4.5s that physically **PULLS nearby blocks inward** and crushes them!
     - `E` **Reversal: Red (อาคา)** — Ball violently **DETONATES & PUSHES blocks outward** (knocked blocks collide with other blocks & Boss for chain damage!).
     - `R` **Violet Erasure (紫滅)** — **2.5s Full-Arena 3D Cutscene** (Blue + Red orbit & collide) → fires colossal slow-moving Void Sphere erasing everything!
  2. **Triple Blade Pirate (`TriplePirate` — 3-Sword Style):**
     - `Q` **Bandana + Oni Giri (โพกหัว + พุ่งฟัน 3 ดาบ)** — Ball **ties a Samurai Bandana around itself** + sprouts **3 spinning Katanas** and dashes through the nearest block cluster with X-slash cuts!
     - `E` **Blade Cyclone (พายุมังกร 3 ดาบ)** — Ball becomes a **Spinning Emerald Sword-Tornado** for 4.5s with wide shredding radius & flying wind slashes!
     - `R` **Phantom Nine-Blade Awakening (幻影九剣)** — **2.5s Full-Arena 3D Cutscene** (demonic sky + 9 spectral blades erupt) → launches 3 giant homing Phantom Nine-Blade Slash-Blades!
  3. **Rubber Laugh Captain Awakened (`RubberCaptain` — Rubber Awakening):**
     - `Q` **Rubber Pinball Whip (ยางยืดเด้งคลั่ง)** — Ball becomes a white-cloud **Awakened Rubber Orb** that auto-ricochets/snaps between up to 6 nearby blocks like a cartoon pinball!
     - `E` **Inflated Giant Form Balloon (ลูกโป่งยักษ์กระเด้ง)** — Ball inflates to `3x` bouncy rubber balloon with cartoon smoke rings & shockwave slams on every bounce!
     - `R` **Skyfall Giant Fist (天降巨拳)** — **2.5s Full-Arena 3D Cutscene** (white clouds + cartoon lightning) → colossal Pressure-coated fist slams down from the sky smashing all blocks & Boss!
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
  - Verified giant `5.2x5.2x5.2` Energy Orb, `A/D` + Arrow-only slow-paced movement (`PADDLE_MOVE_SPEED = 24`, `BALL_BASE_SPEED = 24`), and dynamic Q/E/R Hero Skill Dock (`TriplePirate`, `BlindfoldMage`, `RubberCaptain`).
  - Verified **Shadow Shogun Boss 3D Projectiles** actively firing (`DarkKatanaSlashWave` visible in `Workspace.World.Arena.Effects` and live screenshot).
  - Verified **2.5s Full-Arena 3D Cutscene (`CutsceneEvent`)** firing cleanly with zero runtime errors, plus Defeat/Coin Reward overlay flow.
- **Blender 5.3.1 `.glb` Assets (`assets/blender/`):**
  - 4 stylized `.glb` models exported: `ShadowShogunBoss.glb`, `CrimsonToriiGate.glb`, `TripleBladeKatana.glb`, `SunforgedBlade.glb`.
  - **Open Cloud Upload Note:** `asset:read` and `asset:write` are allowed, but `c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender` is not yet added under Studio **Assistant Settings → MCP Permissions → Local file access**. User can either add that folder and ask us to upload automatically, or use Studio's **Import 3D** button directly.

### Blender 5.3.1 Open Cloud Imported Asset IDs (Active & Placed in Studio)

- `ShadowShogunBoss_Blender` (`95267760104016`) → `Workspace.World.Arena.ShadowShogun` (16.5 studs tall, obsidian metal + gold kabuto horns + glowing crimson neon visor, facing `+Z`).
- `AnimeToriiGate_Blender` (`139141633681750`) → `Workspace.World.Lobby.ToriiGate` (18 studs tall, vermilion shrine red + basalt pillar bases + charcoal lacquer cap).
- `SantoryuKatana_Blender` (`90586558455579`) → Lobby showcase + `ReplicatedStorage.BlenderWeapons.TripleBladeKatana` (chrome/emerald neon edge + gold tsuba).
- `NichirinBlade_Blender` (`91603359975485`) → Lobby showcase + `ReplicatedStorage.BlenderWeapons.SunforgedBlade` (fiery orange-crimson edge + gold flame tsuba).

### Zero-Neon Anime Cel-Shaded Visual Overhaul (Completed)

- **Blender 5.3.1 `SkyfallFist.glb` (`107405741358362`)**: Sculpted 7,996-tri clenched Pressure fist (curled fingers, knuckles, forearm, Awakened white cloud wrap) imported to `ReplicatedStorage.BlenderWeapons.SkyfallFist` with SmoothPlastic Cel-Shaded colors + dark ink `Highlight` outline.
- **Zero-Neon World & Lighting**: Converted 29 harsh Neon parts in `World.Arena` & `World.Lobby` to Japanese shrine wood (`WoodPlanks`) / `SmoothPlastic`; set Wano Golden-Hour Lighting (`ClockTime = 16.6`, low Bloom `0.14`, warm `ColorCorrection` & `Atmosphere`); added crisp anime ink `Highlight` outlines; removed all `PackageLink` instances.
- **Zero-Neon Anime VFX & Cutscenes**: Rewrote `VFXController.client.luau` + stripped `Enum.Material.Neon` from `BreakoutEngine`, `BossAI`, `MatchManager`, and `ArenaController`. Cutscenes now use real Blender meshes (`SkyfallFist` & 9x `TripleBladeKatana`) + `ParticleEmitter` smoke/sparks + jagged comic lightning + auto-hiding `MatchHUD` during 2.5s Letterbox Cutscenes.


## Plan v3 — 16 Anime Heroes Across 4 Franchises (Completed & Verified)
- **Status:** Deployed to Roblox Studio (`ทดสอบ`, `placeId: 135855008121793`) and verified in Live Playtest (`TotalHeroes=16`, `SeaRovers=4`, `Leaf Village=4`, `CurseWardens=4`, `HeroAcademy=4`, `Tabs=4`, `HeroCards=16`, `EquipSukuna=true`, **0 Plan v3 script errors**).
- **16 Heroes (all `UnlockedByDefault = true`, 48 unique Q/E/R behaviors, 16 Zero-Neon 3D character props, 16 full 2.5s 3D Cutscenes):**
  1. **Sea Rovers (`SeaRovers`)**: `RubberCaptain` (Rubber Laugh Captain Awakened), `TriplePirate` (Triple Blade Pirate), `FlameChef` (Flame Kick Chef), `BlazingBrother` (Ace)
  2. **Leaf Village (`Leaf Village`)**: `FoxRascal` (Leaf Village), `CrimsonAvenger` (Crimson Eye Avenger), `MaskedNinja` (Masked Book Ninja), `CrimsonMoon` (Crimson Moon Legend)
  3. **Curse Wardens (`CurseWardens`)**: `BlindfoldMage` (Blindfold Sorcerer), `CurseTyrant` (Tattooed Curse Tyrant), `PinkBrawler` (Pink Fist Brawler), `ShadowSummoner` (Shadow Beast Summoner)
  4. **Hero Academy (`HeroAcademy`)**: `GreenHeir` (Green Spark Heir), `GoldenChampion` (Golden Smile Champion), `BlastHothead` (Blast Palm Hothead), `FrostfireProdigy` (Frostfire Prodigy)
- **New Blender 5.3.1 Cutscene Models Imported to `ReplicatedStorage.BlenderWeapons` (Zero-Neon Cel-Shaded + Ink Outline):**
  - `CursedShrineDomain` (`78171051111133`) — Tattooed Curse Tyrant `R` Domain Expansion Cutscene
  - `TwinMeteor` (`131782825899365`) — Crimson Moon Legend `R` Double Meteor Cutscene
  - `EightTurnWheel` (`76439243830597`) — Shadow Beast Summoner `R` Dharma Wheel Cutscene
  - *(Plus existing `SkyfallFist` `107405741358362`, `TripleBladeKatana` `90586558455579`, `ShadowShogunBoss` `95267760104016`, `CrimsonToriiGate` `139141633681750`)*
- **GitHub:** https://github.com/Mosquito5142/anime-breakout-roblox

---

## Plan v3 Continuation — 13 Custom Ball-Hero Models, 39 Skills & 39 Full Cutscenes (`AnimeScenes`) (Deployed & Verified — 2026-12-24)

- **Status:** Deployed 全力烈風拳 into Roblox Studio (`ทดสอบ`, `placeId: 135855008121793`) + synced to `c:\Users\PC\Desktop\CODE\MCPROBLOX\src\` + pushed to GitHub.
- **What Was Deployed & Synced (9 updated modules + cleanup):**
  - `Client/AnimeScenes.luau` (2,002 lines, 39 unique 3D anime cutscenes for the 13 roster heroes, using `ReplicatedStorage.Kit` + 3 Blender statues: `CursedShrineDomain`, `TwinMeteor`, `EightTurnWheel`)
  - `Client/SkillShow.luau` (routed roster cutscenes to `AnimeScenes`; deleted obsolete `HeroScenes` & `MarlowScenes` from Studio)
  - `Shared/Roster.luau`, `Shared/GameConfig.luau`, `Shared/HeroPowers.luau` (all 13 new anime heroes + 39 unique Q/E/R skill implementations across `SeaRovers`, `Leaf Village`, `CurseWardens`, `HeroAcademy`, with `CurseTyrant` featured on Event Banner)
  - `Client/OrbHero.luau`, `Client/PowerFX.client.luau`, `Client/SkillPreview.luau`, `Server/BreakoutEngine.luau` (wired all 13 custom ball-hero hair/body/wear forms, in-play VFX kinds, practice-street preview, and server skill execution)
- **Verification Results:**
  - `Edit`-mode compile & asset audit: **0 compile errors**, **39/39 `AnimeScenes` matched**, **16/16 heroes present**, **0 missing `Kit` parts**, **0 missing `BlenderWeapons` statues**.
  - Live Playtest (`start_stop_play`): Solo raid (`QuickStartSolo`) + live `CurseTyrant` `CursedShrineDomain` cutscene fired cleanly with **0 runtime errors** in `get_console_output`.


---

## Producer / Reviewer Run — LV2–LV3 Obstacles & 20-Hero Animation/Cutscene Polish (2026-12-25, Saved v197)

- **Workflow:** Acting as Producer/Reviewer driving headless **Claude Code (`claude-opus-5-6`)** via `tools/claude_runs/launch.ps1`, reviewing with `review_hero_v2.py` & `regression.py`, logging to `tools/claude_runs/progress.md`. All rules followed (original names from `docs/ROSTER.md`, Zero-Neon, Studio==`src/`, no publish, no commit/push).
- **Completed & Verified Today (0 script errors each, Studio==`src/`, saved v197):**
  - **LV2–LV3 Boss Obstacles (`LV23Obstacles`, v185):** Added `Client/StageProps.luau` + LV2 Shirogane (`PaperLantern`, `SpiritLantern`, `Stall`, `Cart`, `StoneLantern`) + LV3 Verdan (`CursedCrystal`, `ManaCrystal`, `VinePillar`, `RuneStone`); cadence 8s/6s, low<14 rush, cap 28, hit+break energy. Verified live playtest LV2 & LV3 (0 errors).
  - **5 Heroes Reviewed & Passed:** `CheckeredBlade` (r1), `AntiMagicBoy` (r1, v187), `GoldenNightLord` (r1, v190), `SleepyThunder` (r1, v193), `SpottedSurgeon` (r1, v197).
  - **14-Hero Regression PASS (v187):** `SpinningCaptain`, `StarDelinquent`, `ShadowSovereign`, `GreenHeir`, `WallBreaker`, `SpikyAngler`, `SilverAssassin`, `GoldenDancer`, `OrangeFighter`, `RoyalPrince`, `CrimsonCaptain`, `OrangeReaper`, `CheckeredBlade`, `AntiMagicBoy` (all 0 script errors).
- **Paused for Claude 5-hour Token Reset (`12:10` Asia/Bangkok):**
  - 4 remaining hero briefs are **already written and ready** under `tools/claude_runs/`: `HauntedSwordsman`, `PolearmFighter`, `WindProdigy`, `SnowMaiden`.
  - Next on resume: run 17-hero `regression.py`, then run the final 4 heroes + final 21-hero regression.

### Afternoon Session Update (2026-12-25 15:11, Saved v224)
- **Originality Batch 1 (v214, APPROVED):** Restored all 6 heroes (`RubberCaptain`, `TriplePirate`, `FoxRascal`, `BlindfoldMage`, `CurseTyrant`, `OrangeFighter`) to Round 1 level + changed `RubberCaptain`'s cap to cream-white crown / teal band / gold cord / burgundy visor peak (distinct from `StarDelinquent`).
- **Originality Batch 2 (v218, APPROVED):** Redesigned 6 high-risk heroes (`RoyalPrince`, `CheckeredBlade`, `CrimsonCaptain`, `SpottedSurgeon`, `StarDelinquent`, `GoldenNightLord`) at clear Round 1 level (`0 script errors`, `Backup_2026-12-25_OriginalityBatch2`). Boss also approved updating mismatched display names later without touching skill mechanics.
- **20-Hero Animation Polish (19/20 DONE!):**
  - `PolearmFighter` (r1, v221): PASS (`AnimeScenesPolearmFighter.luau`, 0 errors)
  - `WindProdigy` (r1, v224): PASS (`AnimeScenesWindProdigy.luau`, 0 errors)
  - **Only 1 hero left:** `SnowMaiden` (`tools/claude_runs/brief_SnowMaiden_r1.txt` ready)
- **Paused for Claude 5h reset (`17:10` Asia/Bangkok):** Next resume → `SnowMaiden` r1 → Originality Batch 3 (`OrangeReaper`, `SpinningCaptain`, `SpikyAngler`, `HauntedSwordsman`, `GoldenChampion`, `FrostfireProdigy`).


---

## Production Readiness & Feature Complete Update (2026-12-26 17:32, Saved v342 — `TEST_MODE = false`)

- **Current Studio Place Version:** **v342** (`Studio == src` **101 / 101 scripts**, Zero-Neon, `0` script errors, NOT published yet).
- **`GameConfig.TEST_MODE`:** Now set to **`false`** (Live DataStore `_Live1`, 250 starting coins, real leaderboards, all dev shortcuts / `TestEnergy` disabled).
- **Major Systems Completed (v225 → v342):**
  1. **20/20 Hero Polish + 36/36 Copyright-Safe Originality Pass + 30/30 Fusion Pairs + `FusionPolish` Sign-off** (`tools/claude_runs/fusion_review.md`: maxShake ≤ 1.35, 0 runtime Neon across W1–W6, `CameraRig.Hit` on all 9 previously missing fusions).
  2. **Awakening System 36/36 Heroes Complete (Waves 1–5, `Awakening.WAVE = 5`):** Zero coin cost, Common=24 / Rare=20 copies, progressive Zero-Neon A1–A6 VFX in `Client/AwakeningFX.luau` (`PowerFX.client.luau` kept under 200KB limit).
  3. **Security & Anti-Cheat Hardening (Swarm Pass 1 + Claude 5.6 Red-Team Pass 2, `tools/claude_runs/security_audit_report.md`):**
     - Fixed **16 vulnerabilities** (1 Critical permanent invulnerability via `PaddleInput` nil dash exploit, 5 High: summon save-scumming during teleport, stale save overwrite via `Owner` lock, quick rejoin save loss, DataStore flood via 8s save coalescing, Test vs Live DataStore separation).
     - Strict input validation (NaN/Inf/negative/type/bounds), in-flight dupe mutex, token-bucket rate limits, `SourcePlaceId` teleport check, character collision disabled in lobby, `Anchored` server-authoritative physics.
  4. **Monetization, Target Selector & Roblox PolicyService (`docs/MONETIZATION_PLAN.md`):**
     - All real Creator Dashboard IDs wired in `Shared/ShopConfig.luau` (5 Game Passes minus retired `BallTrailPack`, 6 Dev Products, 1 Monthly Hero Pass Subscription). `BallTrailPack` taken off-sale & `StarterPack` updated on Creator Dashboard.
     - Real perk delivery: `AutoSummon` continuous roll + stop-rarity selector, `VIP` (+10% coins, 100 daily coins, golden `[VIP]` lobby tag), `Monthly Hero Pass` (+25% coins stacking with 2x → 2.5x, 1 free daily Hero ticket, `[HERO]` tag), First-Time Coin Pack **2x bonus**, Starter Pack grants 1,500 coins + 1 unowned Rare/Epic Ball Style.
     - Standard Banner **Target Selector** (4 rarities: Epic/Legendary/Mythic/Prism, 50/50 + transferrable guarantee, Epic independent of Legendary+ Pity), **`EVENT_HERO = "CurseTyrant"`** (excluded from Standard), **Standard Pity = 40**.
     - `PolicyService` (`ArePaidRandomItemsRestricted`) compliance (hides coin packs/Starter Pack/Hero Pass/2x Coins & disables VIP coin bonus in restricted regions; `"รายละเอียดโอกาส"` details modal).
  5. **Lobby & Combat UX Upgrades:**
     - **Combat HUD Redesign:** Circular bottom-right skill orbs (`SkillArt.luau`, upgraded `SpottedSurgeon` Q/E/R icons) + slim bottom Energy/TeamSync rail + upgraded top-left Hearts (cracked state), anime Combo badge, and Surgeon Heal progress bar + cooldown.
     - **Lobby HUD Redesign:** Kid-friendly top-right icon bar (Bag, Shop, Audio, CoinPill — zero overlap, fixed SoundSettings `DisplayOrder` overlap) + compact circular bottom dock (Hero 3D, Ball 3D, Gacha) + slim Play/Stage selector.
     - **Inventory Bag (`Client/InventoryUI.client.luau`):** 3 tabs (My Heroes with virtualized/staggered 3D thumbs, Ball Styles, Passes & Stats).
     - **Gacha UX:** Full animation skip (`ข้ามอนิเมชั่น`) + direct `"+ เติมเหรียญ"` / out-of-coins Shop overlay jump.
     - **Spectator Mode (`Client/Spectate.client.luau`):** Watch active matches from Lobby without leaking VFX to non-spectating lobby players.
     - **`SpottedSurgeon` Balance & Dome Sync:** Heal rate nerfed + team heal cooldown + 4-Surgeon anti-stack; E Dome visual synced 100% to server expiry across cutscenes.
     - **In-Match Exit & Co-op Self-Paddle Focus (`Client/MatchExitAndFocus.client.luau`):** Top-right `"ออก"` button with confirmation + golden Highlight rim & bouncing `"▼ คุณ"` marker on local player's paddle while dimming teammates' paddles.
- **Backups:** `C:\Users\PC\Documents\AnimeBreakout_Backups\AnimeBreakout_backup_20261226-1654.zip` (`138.25 MB`).
- **TODO Next (At Home):**
  - **Promo Images & Trailer (`assets/promo/`):** Current thumbnails (`T1`–`T5`) and trailer (`roblox_trailer_30s.mp4`) are still **blurry/pixelated** because the Studio viewport during automated capture was smaller than true 1920×1080. Re-capture at native full-screen **1920×1080** (or OBS 1080p 60fps with UI hidden) and/or upscale/remaster with AI using prompts in `docs/PROMO_PLAN.md` §8 before uploading to Roblox Creator Dashboard!
  - Download a fresh `.rbxl` local copy from Studio (File → Download a Copy) before pressing Publish.
