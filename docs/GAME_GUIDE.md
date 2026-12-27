# GAME GUIDE — Hero Brick Breaker (คู่มือผู้ดูแลเกม)

แผนที่โค้ดสำหรับ AI หรือคนที่จะมาปรับสมดุลสกิล (nerf/buff) แก้แอนิเมชัน/คัตซีน หรือแก้อะไรก็ตามในเกม
ทุก path และค่าในไฟล์นี้ตรวจจากโค้ดจริงใน repo แล้ว (main ที่ `35d6df0`) ถ้าโค้ดกับเอกสารขัดกัน ให้ยึดโค้ด
ประวัติงานเก่าอยู่ใน `docs/AI_HANDOFF.md` และ `PROJECT_MEMORY.md`

## สารบัญ
1. สถานะปัจจุบัน
2. โครงสร้างโค้ด
3. ข้อมูลฮีโร่ และวิธี nerf/buff สกิล
4. โค้ดสกิล/พลัง
5. แอนิเมชัน คัตซีน และโมเดล
6. บอสและด่าน
7. กาชาและเศรษฐกิจ
8. ระบบขาย (Monetization)
9. เซฟผู้เล่น
10. ขั้นตอนทำงาน
11. กฎของโปรเจกต์ และปัญหาที่ยังค้าง

---

## 1. สถานะปัจจุบัน (27 ธ.ค. 2026)
| เรื่อง | สถานะ |
|---|---|
| เกมจริง | "[🆕RELEASE] Hero Brick Breaker" · https://www.roblox.com/games/135855008121793/Hero-Brick-Breaker |
| ID | universe `10793132297` · root place `135855008121793` · บัญชีเจ้าของ hotdogter313 |
| เวอร์ชันที่ Publish | **v365** (26 ธ.ค. 2026 23:28 น. เวลาไทย) · commit โค้ดล่าสุดใน repo คือ `6551980` (ข้อความ commit ระบุ v363) · ผมไม่ได้ตรวจใน Studio ว่า v365 ต่างจาก v363 อย่างไร |
| โหมดทีม | เทาจางเฉพาะ **ไม้ตีกับตัวผู้เล่น** ของเพื่อน · ลูกบอลฮีโร่และเอฟเฟกต์สกิลของเพื่อนเป็นสีเต็ม (`Client/MateGrey`, `Client/MatchExitAndFocus`) |
| ของขวัญผู้เล่นใหม่ | สุ่มการันตี Legendary ขึ้นไป 1 ครั้ง (ไม่รวมตัวอีเวนต์ CurseTyrant และ HauntedSwordsman) + ตั๋ว `GiftTickets` 10 ใบ · ให้ย้อนหลังครั้งเดียวต่อบัญชีด้วยธง `StarterGiftV1` |
| ผมฮีโร่ | แก้ผมบาง/หัวล้านจากมุมกล้องบนแล้ว 30 ตัว และแก้ผมหลุดในคัตซีน R ของ SilverAssassin กับตราดาวของ StarDelinquent (commit `610b996`) |
| TEST_MODE | `GameConfig.TEST_MODE = false` |
| ชื่อ/คำอธิบายเกม | ล็อกถึง 25 ม.ค. 2027 |
| กลุ่มอายุ | เปิดให้ 16+ เท่านั้น (ดูเงื่อนไขในข้อ 11) |
| คลิปหน้าเกม | **ยังไม่ได้อัป** เหลือโควตาอัป 2 จาก 3 ครั้งต่อเดือน · บอสอัปเอง |

---

## 2. โครงสร้างโค้ด

### 2.1 `src/` ไปอยู่ตรงไหนใน Studio
ไม่มีไฟล์โปรเจกต์ Rojo ใน repo การซิงก์ทำผ่าน Studio MCP (ดูข้อ 10)

| โฟลเดอร์ใน repo | ที่อยู่ใน Studio | ชนิดสคริปต์ |
|---|---|---|
| `src/Shared/*.luau` | `ReplicatedStorage.Shared` | ModuleScript |
| `src/Server/*.luau` | `ServerScriptService.Server` | ModuleScript (ยกเว้น `Main.server.luau` = Script) |
| `src/Client/*.luau` | `StarterPlayer.StarterPlayerScripts.Client` | ModuleScript หรือ LocalScript (ไฟล์ลงท้าย `.client.luau`) |
| `src/World/*.luau` | สคริปต์สร้างฉาก รันใน Edit mode (เช่น `BuildWorld` สร้าง `Workspace.World`, `BuildStage2` สร้าง `ReplicatedStorage.StageSets.Stage2`) | ไม่ได้อยู่ในเกมที่รัน |
| `src/Blender/*.py` | สคริปต์ปั้นโมเดล (ดูข้อ 5.4) | — |

ชื่อใน Studio คือชื่อไฟล์ตัดนามสกุล `.luau`, `.client.luau`, `.server.luau` ออก เช่น `src/Client/PowerFX.client.luau` → `...Client.PowerFX`

### 2.2 โมดูลหลัก
**Shared**
| ไฟล์ | หน้าที่ |
|---|---|
| `src/Shared/Roster.luau` | ฮีโร่ทั้ง 36 ตัว: ชื่อ กลุ่ม ความแรร์ สกิล Q/E/R (ดูข้อ 3) |
| `src/Shared/GameConfig.luau` | ค่ากลาง: สนาม บอล ไม้ พลังงาน บอสทั้ง 3 ตัว บล็อก พลังบอล ตู้สุ่ม `Banners` `TEST_MODE` |
| `src/Shared/HeroPowers.luau` | ผลของสกิลแต่ละตัวต่อเกม (หนึ่งฟังก์ชันต่อ Skill Id) รันบนเซิร์ฟเวอร์ และบนถนนซ้อมของ `SkillPreview` |
| `src/Shared/Awakening.luau` | ปลุกพลัง A1–A6: ราคาเป็นสำเนา และค่าที่แต่ละระดับให้ |
| `src/Shared/Fusion.luau` | ท่า F ของทีม: คู่ฮีโร่ ดาเมจ กติกา |
| `src/Shared/Stages.luau` | ด่าน LV1–LV3: เลือดบอส ความเร็วบอลสูงสุด เหรียญที่ได้เมื่อชนะ |
| `src/Shared/TeamRules.luau` | กติกาตามจำนวนผู้เล่น (1–4) และด่าน: หัวใจ ความกว้างไม้ เลือดบอส |
| `src/Shared/BannerTarget.luau` | ตู้เลือกเป้าหมาย (Target Selector) ของตู้ Standard |
| `src/Shared/StarterGift.luau` | ของขวัญผู้เล่นใหม่: จำนวนตั๋ว และโอกาสสุ่มการันตี |
| `src/Shared/ShopConfig.luau` | สินค้าและ ID ของ Game Pass / Developer Product / Subscription |
| `src/Shared/Daily.luau` | เควสรายวันและเพดานเหรียญต่อวัน |
| `src/Shared/Remotes.luau` | สร้าง/รอ `ReplicatedStorage.Remotes` |
| `src/Shared/MatchClock.luau` | เวลาของแมตช์ ซึ่งหยุดระหว่างคัตซีน |
| `src/Shared/SceneLook.luau` | หน้าตาฉาก |

**Server**
| ไฟล์ | หน้าที่ |
|---|---|
| `src/Server/Main.server.luau` | จุดเริ่มฝั่งเซิร์ฟเวอร์ |
| `src/Server/MatchManager.luau` | ล็อบบี้ วงรวมทีม QuickStartSolo วงจรแมตช์ ส่งสถานะ รางวัล |
| `src/Server/BreakoutEngine.luau` | ฟิสิกส์บอล/บล็อก เรียกคัตซีน (`PlayScene`) และให้สกิลออกผล (`LandSkill` → `HeroPowers.Land`) |
| `src/Server/BossAI.luau` | บอส LV1 Yomigura และส่วนที่บอสทุกตัวใช้ร่วมกัน |
| `src/Server/Shirogane.luau` / `src/Server/Verdan.luau` | บอส LV2 / LV3 |
| `src/Server/PlayerDataManager.luau` | เซฟผู้เล่น การสุ่ม ร้านค้า `ProcessReceipt` ของขวัญผู้เล่นใหม่ |
| `src/Server/TeamFusion.luau` / `src/Server/FusionSpecials.luau` | ท่า F ในแมตช์ / ผลพิเศษของคู่ที่ออกแบบไว้ |
| `src/Server/UltimateQueue.luau` | คิวท่า R ในทีม และโบนัสเมื่อ R ต่อกัน |
| `src/Server/Leaderboard.luau`, `MatchStats.luau`, `PartyCircles.luau`, `RaidServers.luau` | กระดานคะแนน สถิติ วงทีม เซิร์ฟเวอร์เรด |

**Client (ที่เกี่ยวกับภาพ/สกิล)**
| ไฟล์ | หน้าที่ |
|---|---|
| `src/Client/BallView.client.luau` | วาดบอลของเซิร์ฟเวอร์เป็นตัวฮีโร่ และส่งการร่ายสกิลไปที่ตัวกำกับคัตซีน |
| `src/Client/OrbHero.luau` | ตัวฮีโร่ทรงกลม: ตาราง `FORMS` ต่อฮีโร่ (ผม หมวก สี `cap` ขนาดผม `hairScale`) ใช้ชิ้นส่วนจาก `ReplicatedStorage.Kit` |
| `src/Client/SkillShow.luau` | ตัวกำกับคัตซีน: `SkillShow.Play` เลือกฉากจาก Skill Id |
| `src/Client/AnimeScenes.luau` + `src/Client/AnimeScenes<HeroId>.luau` (19 ไฟล์) | คัตซีนของสกิล |
| `src/Client/PowerFX.client.luau` | ภาพตอนสกิลออกผลในสนาม (คู่กับ `HeroPowers` ฝั่งเซิร์ฟเวอร์) |
| `src/Client/AwakeningFX.luau` | ภาพของฮีโร่ที่ปลุกพลัง A1–A6 (ตาราง `TIERS`, `LOOKS`) |
| `src/Client/Motion.luau`, `CameraRig.luau`, `FX.luau`, `Rig.luau` | น้ำหนักการเคลื่อนไหว กล้องคัตซีน กล่องเครื่องมือเอฟเฟกต์ หุ่นจากชิ้นส่วน Kit |
| `src/Client/MobileHud.luau` | HUD ในแมตช์บนจอมือถือ: เลย์เอาต์ย่อ (`Attach`, `Scale`) และปุ่มซ้าย/ขวาแบบกดค้าง (`Direction`) · จอคอมใช้ค่าเดิมทั้งหมด (`Dress` จำและคืนค่าให้) · `ArenaController` ปิดจอยของ Roblox ในแมตช์ด้วย `GuiService.TouchControlsEnabled` และเปิดคืนในล็อบบี้ |
| `src/Client/HUDController.client.luau` | HUD หลัก · `playCutIn` = แถบดำ + การ์ดชื่อท่าของฮีโร่ · ฉากของฝั่งบอส (`CutsceneEvent` ที่มี `Boss` หรือ `Helper`) แสดงแค่ชื่อท่า ไม่มีแถบดำและพื้นดำ |
| `src/Client/MateGrey.luau`, `MatchExitAndFocus.client.luau` | โหมดทีม: เทาจางไม้/ตัวผู้เล่นของเพื่อน (`FADE` = 0.4 ใน MateGrey, `MATE_FADE` = 0.3 ใน MatchExitAndFocus) และปุ่มออก |
| `src/Client/GachaPanel.luau`, `StarterPopup.luau`, `ShopUI.client.luau`, `AwakeningUI.luau` | หน้าโอกาสสุ่ม/เลือกเป้าหมาย ป๊อปอัปของขวัญ ร้านค้า หน้าปลุกพลัง |
| `src/Client/SkillPreview.luau` | ถนนซ้อมดูสกิลก่อนสุ่ม (ใช้ `HeroPowers` ตัวเดียวกัน) |

---

## 3. ข้อมูลฮีโร่ และวิธี nerf/buff สกิล

### 3.1 ฮีโร่อยู่ที่ไหน
- `src/Shared/Roster.luau` — ตาราง `HEROES` สร้างด้วยฟังก์ชัน `hero(id, crew, rarity, name, kanji, tagline, c1, c2, skills)` มี 36 ตัว
- `GameConfig.Heroes` / `GameConfig.HeroById` ใน `src/Shared/GameConfig.luau` ชี้มาที่ `Roster.Heroes`
- รายชื่อและชื่อสกิลอ่านง่ายใน `docs/ROSTER.md`

### 3.2 ค่าที่กำหนดใน Roster
ฟังก์ชัน `hero()` เติมค่าให้อัตโนมัติ:
- `sk.Cost` = `COST[key]` คือ **Q = 35, E = 55, R = 80** (พลังงาน ไม่ใช่คูลดาวน์) ใส่ `Cost` ในสกิลเพื่อกำหนดเองได้ ตอนนี้มี 2 ตัว: SpottedSurgeon E = 65 และ WindProdigy E = 75
- `sk.CastTime` = `Cast`, `sk.HitAt` = `Hit` (วินาที): ความยาวคัตซีน และจังหวะที่สกิลออกผล
- `sk.Power` = ตัวคูณตามความแรร์ `POWER[rarity].Mult`
- `sk.BossDamage` ของ R = `POWER[rarity].Boss` ถ้าไม่ได้ใส่เอง

| ความแรร์ | Boss (ดาเมจ R ใส่บอส) | Mult (`Power`) |
|---|---|---|
| Common | 240 | 1.00 |
| Rare | 345 | 1.18 |
| Epic | 430 | 1.32 |
| Legendary | 540 | 1.52 |
| Mythic | 670 | 1.75 |
| Prism | 800 | 2.00 |

ฟิลด์ในแต่ละสกิล: `Id` (ตัวเลือกผลใน HeroPowers และคัตซีน), `Behavior` (ถ้ามี ใช้เลือกคัตซีนของ 3 ตัวแรก), `Name`, `Kanji`, `Cast`, `Hit`, `Color`, `Blurb` และบางตัวมี `Cost`, `RadiusMult`, `BossDamage`, `CastWhileStunned`
- มี `BossDamage` เขียนเองตัวเดียว: SpottedSurgeon R = 440
- **ไม่มีคูลดาวน์รายสกิล** การใช้สกิลถูกจำกัดด้วยพลังงาน (`GameConfig.ENERGY_MAX = 100`) ค่าพลังงานจริงหลังปลุกพลังมาจาก `Awakening.SkillCost`
- ปุ่ม **SPC** บน HUD คือการพุ่งหลบ (Dash) ค่าอยู่ที่ `GameConfig.DASH_COOLDOWN` (2.5), `DASH_DISTANCE`, `DASH_DURATION`, `DASH_IFRAMES` ไม่ใช่สกิลของฮีโร่

### 3.3 ตัวเลขดาเมจส่วนใหญ่อยู่ใน HeroPowers
ดาเมจใส่บล็อกและดาเมจใส่บอสของ Q/E (และบางส่วนของ R) เป็นตัวเลขในฟังก์ชัน `cast.<SkillId>` ของ `src/Shared/HeroPowers.luau`
- `c.pow` = `Power` ตามความแรร์
- `boss(c, amount)` ตีบอส โดยคูณ `bossMult` = ตัวคูณปลุกพลัง × ตัวคูณพลังบอล × ตัวคูณบอสอ่อนแอ × ตัวคูณฟิวชัน
- `ult(c, share)` ตีบอสเป็นส่วนของ `sk.BossDamage`
- หลายค่าอ่านจากปลุกพลังแบบ `aw(c).<ชื่อ> or <ค่าเริ่มต้น>` เช่น `aw(c).KickWidth or 2.4`

### 3.4 ขั้นตอน nerf/buff สกิล
1. หาฮีโร่และ Skill `Id` ใน `src/Shared/Roster.luau` (หรือ `docs/ROSTER.md`)
2. เลือกสิ่งที่จะปรับ
   - **พลังงานที่ใช้:** ใส่/แก้ `Cost` ของสกิลนั้นใน Roster
   - **ความยาว/จังหวะคัตซีน:** แก้ `Cast` / `Hit` ใน Roster (มีผลกับภาพและเวลาที่เกมหยุดด้วย)
   - **ดาเมจ R ใส่บอส:** ใส่ `BossDamage` ในสกิล R ของฮีโร่นั้น (ถ้าไม่ใส่ จะใช้ค่าตามความแรร์) หรือแก้ตาราง `POWER` ถ้าจะปรับทั้งระดับ
   - **ดาเมจ/ขนาด/จำนวนครั้งของสกิล:** แก้ตัวเลขใน `cast.<SkillId>` ของ `src/Shared/HeroPowers.luau`
   - **ค่าที่เปลี่ยนตามระดับปลุกพลัง:** แก้ `Mods` ใน `Awakening.Heroes[heroId].Levels` ของ `src/Shared/Awakening.luau` และค่าเริ่มต้นใน HeroPowers
3. ถ้าแก้ตัวเลขที่มีผลกับภาพ ให้เช็กว่าภาพใน `PowerFX` / คัตซีนยังตรงกัน
4. push ขึ้น Studio, รัน `sync_check`, เพลย์เทสต์ Q/E/R ของตัวนั้น (ข้อ 10) ใช้ `tools/BalanceSim.luau` จำลองแมตช์ด้วยบอทได้
5. ทำภาพก่อน/หลังให้บอสดูถ้ามีการเปลี่ยนภาพ แล้ว `save_place` · **Publish ให้บอสกดเอง**

### 3.5 ตัวอย่างจริง: FlameChef (Flame Kick Chef, Common)
ใน `src/Shared/Roster.luau`:
```lua
Q = { Id = "BlazingHeelCrush", Name = "Blazing Heel Crush", ..., Cast = 1.6, Hit = 1.25, ... }
```
ใน `src/Shared/HeroPowers.luau` ฟังก์ชัน `cast.BlazingHeelCrush`:
```lua
cut(c, c.x0, c.z0, x, z, aw(c).KickWidth or 2.4, 3, "kick")
...
boss(c, 60 * c.pow)
```
- ลดความกว้างแนวฟัน: ลด `2.4` (และเช็ก A1 ของ FlameChef ใน `Awakening.luau` ที่ตั้ง `KickWidth = 2.8`)
- ลดดาเมจใส่บอสของ Q: ลด `60`
- ให้ใช้พลังงานมากขึ้น: เพิ่ม `Cost = 40` ใน Q ของ FlameChef (ค่าเดิม 35)
- ดาเมจใส่บล็อกของ `cut` คืออาร์กิวเมนต์ `3`

---

## 4. โค้ดสกิล/พลัง
| ส่วน | ที่อยู่ |
|---|---|
| ผลของสกิล (เซิร์ฟเวอร์) | `src/Shared/HeroPowers.luau` — `cast.<SkillId>` ถูกเรียกจาก `HeroPowers.Land` |
| เริ่มคัตซีน / ให้สกิลออกผล | `BreakoutEngine:PlayScene` (หยุดเกม `CastTime`, ส่ง `Remotes.CutsceneEvent`) และ `BreakoutEngine:LandSkill` |
| ภาพตอนออกผลในสนาม | `src/Client/PowerFX.client.luau` (หนึ่งรายการต่อชนิดภาพที่เซิร์ฟเวอร์ส่งมา) |
| คัตซีน | `SkillShow` + `AnimeScenes*` (ข้อ 5) |
| ผลที่ค้างอยู่ระหว่างเล่น | `HeroPowers.Step`, `BlockHit`, `BlockBroken`, `BallHitMult` ฯลฯ |
| ฟิวชัน | `Shared/Fusion.luau`, `Server/TeamFusion.luau`, `Server/FusionSpecials.luau`, ภาพ `Client/FusionShow*.luau` |

ในทีม มีแค่ R ที่มีคัตซีน ส่วน Q และ E ออกผลโดยไม่หยุดเกม (ตามหัวไฟล์ `BreakoutEngine`)

---

## 5. แอนิเมชัน คัตซีน และโมเดล

### 5.1 คัตซีนอยู่ที่ไหน
- `src/Client/SkillShow.luau`: `SkillShow.Play` เลือกฉากจาก `roster[data.SkillId] or scenes[data.Behavior]`
  - ฉากของ 3 ตัวแรก (RubberCaptain, TriplePirate, BlindfoldMage) อยู่ใน `SkillShow` เอง โดยใช้ `Behavior` เช่น `BandanaDashSlash`, `SwordTornado`, `PhantomNineBlades`, `GravityPull`, `RepulsionBlast`, `InflatedGiantForm`, `SkyfallGiantFist`
- `src/Client/SteamForm.luau`: ฉากและร่างไอน้ำของ Q RubberCaptain (`StretchPunchChain`) ทั้งท่าหมอบ ตัวชมพู ถอดหมวก ภาพติดตา และการคืนร่าง ผิวชมพูใช้ `ReplicatedStorage.Kit.SteamSkin` ส่วนกติกาวาร์ปอยู่ใน `HeroPowers` (ค่า `BLINK_*`) และ `BreakoutEngine`
- `src/Client/AnimeScenesBlindfoldMage.luau`: ฉาก R ของ BlindfoldMage (`VioletErasure`) 5 ช็อต `SkillShow` เรียกใช้โดยตรง ส่วน Q และ E ยังอยู่ใน `SkillShow`
- `src/Client/AnimeScenesFoxRascal.luau`: ฉาก Q/E/R ของ FoxRascal (`MirrorCloneRush`, `SpiralBladeBurst`, `FoxSpiritOrb`) `SkillShow` เรียกใช้โดยตรง
- `src/Client/SpiritFoxRig.luau`: โมเดลจิ้งจอกยักษ์เก้าหางแบบขยับได้ ใช้ทั้งใน R ของ FoxRascal และท่าผสาน `FoxSpiritArrow` (`SpiritFoxRig.new(parent)`, `rig:Pose(cf, scale, t, {...})`, `rig:Pose()` ซ่อน, `rig:Destroy()`)
- `src/Client/AnimeScenesCrimsonMoon.luau`: ฉาก Q/E/R ของ CrimsonMoon (`GreatFireWave`, `TimberSerpent`, `TwinMeteorFall`) `SkillShow` เรียกใช้โดยตรง เวลาอุกกาบาตลูกที่สองในฉาก (`SECOND`) ต้องตรงกับ `METEOR_GAP` ใน `HeroPowers`
- `src/Client/SpiritFoxArmor.luau`: เกราะน้ำเงินกับดาบคู่ที่สวมทับ `SpiritFoxRig` ใช้ใน E ของ CrimsonMoon (`SpiritFoxArmor.new(rig)`, `armor:Pose(k, t, arms?)` หลัง `rig:Pose`, `armor:Destroy()`)
- `src/Client/CrimsonFX.luau`: กำแพงไฟ รอยฟันดาบ และเปลวไฟบนบล็อกที่กำลังไหม้ (เซิร์ฟเวอร์ติด attribute `MoonBurn` ที่บล็อก) ความกว้างของทางไฟคือ `LANE_HALF` และตัวเลขการไหม้และลามคือ `BURN_*` ใน `src/Shared/HeroPowers.luau`
- `src/Client/AnimeScenes.luau`: ฉากของฮีโร่หลายตัว และรวมฉากจากโมดูลลูก 19 ไฟล์ (ท้ายไฟล์มีรายชื่อ)
- โมดูลลูก `src/Client/AnimeScenes<HeroId>.luau`: AntiMagicBoy, CheckeredBlade, CrimsonCaptain, GoldenDancer, GoldenNightLord, HauntedSwordsman, Heir, OrangeFighter, OrangeReaper, PolearmFighter, RoyalPrince, Shadow, SilverAssassin, SleepyThunder, SnowMaiden, SpikyAngler, SpottedSurgeon, WallBreaker, WindProdigy
- หาไฟล์ของสกิล: `grep -n "function scenes.<SkillId>" src/Client/*.luau`

### 5.2 วิธีแก้หรือเปลี่ยนจังหวะคัตซีน
- ความยาวฉากมาจาก `Cast` และจังหวะออกผลจาก `Hit` ใน Roster (ส่งมาเป็น `Duration` / `HitAt`) ถ้าเปลี่ยนเวลา ให้เช็กทั้งตัวเลขในฉากและใน `HeroPowers`
- ในฉาก ใช้ `run(c, untilT, fn)` วนทุกเฟรมจนถึงวินาที `untilT` นับจากเริ่มฉาก โดย `t` คือเวลา และ `p` คือ 0→1 ในช่วงนั้น
- ท่าทางเขียนลง `rig.pose` แล้ว `Motion` ทำให้นุ่ม กล้องสั่งผ่าน `CameraRig.Override`
- ฉากต้องเก็บกวาดของที่สร้างเอง (`keep(c, ...)`) และต้องไม่ error ถ้าบอลหายกลางฉาก (ดูปัญหา PolearmFighter ในข้อ 11)
- คัตซีนใหม่ให้แยกเป็นโมดูล `AnimeScenes<HeroId>` เพราะ `AnimeScenes` ยาวมากแล้ว
- หลังแก้ ให้ถ่ายภาพก่อน/หลังเป็นชีตให้บอสดู และเช็กว่าตัวละครหันหน้าถูกทาง

### 5.3 ตัวฮีโร่และผม
- `src/Client/OrbHero.luau` ตาราง `FORMS`: `extra` (ชิ้นส่วนเสริม เช่น Hair, Hat), `cap` (สีผม/หมวก), `hairLift`, `hairScale`
- งานแก้ผม (commit `610b996`) แก้ที่ `OrbHero`, `AnimeScenes`, `AnimeScenesSilverAssassin` และชิ้นส่วนใน `Kit` 30 ชิ้น (ชิ้นส่วน Kit อยู่ในไฟล์เพลส ไม่ได้อยู่ใน repo) สคริปต์ตรวจ/ถ่ายภาพของงานนี้อยู่ที่ `tools/claude_runs/hf_*.py`

### 5.4 โมเดลและ Blender
- ชิ้นส่วนตัวฮีโร่อยู่ใน `ReplicatedStorage.Kit` ชื่อ `<ตัว>_<ข้อต่อ>` · รูปปั้นประกอบฉากอยู่ใน `ReplicatedStorage.BlenderWeapons`
- ไฟล์ต้นทางที่ export แล้ว: `assets/blender/` (`.glb`), `assets/blender/heroes_batch1/` (โมเดลฮีโร่ `.glb` + `.json`), `assets/blender/stages/`
- สคริปต์ปั้น: `src/Blender/orbkit.py` (ชุดปั้นฮีโร่ทรงกลม ใช้ numpy ไม่ต้องมี Blender), `src/Blender/sculpt.py`, `build_heroes_batchA–D.py`, `build_ball_heroes.py`, `build_weapon_assets.py`, `build_stage2.py`, `build_stage3.py`
  - ตัวอย่างการรัน (จากหัวไฟล์ `build_heroes_batchD.py`): `blender -noaudio --background --python src/Blender/build_heroes_batchD.py -- <out folder> <picture folder> [figure ...]`
- เครื่องบ้าน (`mos`) ไม่มี Blender (ตาม `docs/AI_HANDOFF.md` ข้อ 2)

---

## 6. บอสและด่าน
| ด่าน | บอส | key ใน `GameConfig.Boss` | โค้ด AI |
|---|---|---|---|
| LV1 | Yomigura | `ShadowShogun` (ชื่อ key เดิม คงไว้เพื่อความเข้ากันได้ของเซฟ/สคริปต์) | `src/Server/BossAI.luau` |
| LV2 | Shirogane | `Shirogane` | `src/Server/Shirogane.luau` |
| LV3 | Verdan | `Verdan` | `src/Server/Verdan.luau` |

- ค่าปรับบอส: `GameConfig.Boss.<key>` ใน `src/Shared/GameConfig.luau` เช่น จังหวะโจมตี (`Phase1Cadence`, `Cadence`), เวลาเตือน, ความกว้างท่า, `Summon` (สิ่งกีดขวางที่บอสเรียก), `HeartOnHeavy = false` ของ Verdan (LV3 เสียหัวใจเฉพาะตอนบอลตก)
- ค่าด่าน: `Stages.List` ใน `src/Shared/Stages.luau`
  - LV1 HP 2500, BallMax = `BALL_MAX_SPEED`, Coins 20
  - LV2 HP 5000, BallMax 68, Coins 35
  - LV3 HP ไม่จำกัด, BallMax 80, Coins 15 ต่อขั้น `Step` = 2500 ดาเมจ
- กติกาตามจำนวนผู้เล่น: `src/Shared/TeamRules.luau` (`MAX_PLAYERS = 4`, ตาราง `HEARTS`, `WIDTH`, `GAUGE`, `BOSS_HP`)
- ตัวช่วยที่กระโดดเข้ามาช่วยสู้บอส: `GameConfig.Helpers`
- ฉากด่าน: `src/Client/Stage2.luau`, `Stage3.luau`, `StageKit.luau`, `StageProps.luau`, `src/World/BuildStage2.luau`, `BuildStage3.luau`

---

## 7. กาชาและเศรษฐกิจ
| เรื่อง | ที่อยู่ / ค่า |
|---|---|
| ตู้สุ่มฮีโร่ | `GameConfig.Banners` ใน `src/Shared/GameConfig.luau` |
| ราคาต่อครั้ง | `GameConfig.HeroBanner.ROLL_COST = 150` |
| ตู้ Event "ตัวใหม่" | ตัวเด่น `EVENT_HERO = "CurseTyrant"` · Pity 120 ได้ตัวเด่นแน่นอน · ระดับ: Common 55 / Rare 32 / Epic 10 / Legendary 2.0 / Mythic 0.5 / Prism 0.1 + ตัวเด่น 0.4 |
| ตู้ Standard "ทุกตัว" | Pity 40 ได้ Legendary ขึ้นไป (`PityRank = 4`) · Common 55 / Rare 32 / Epic 10 / Legendary 2.2 / Mythic 0.65 / Prism 0.15 |
| โอกาสรายตัว | ฟังก์ชัน `odds()` แบ่งโอกาสของระดับให้สมาชิกเท่ากัน เซิร์ฟเวอร์สุ่มจากรายการนี้ และหน้าร้านพิมพ์จากรายการเดียวกัน |
| ตัวนับการันตี | `profile.Pity` ต่อตู้ · ตรรกะใน `summon()` ของ `PlayerDataManager` |
| Target Selector | `src/Shared/BannerTarget.luau`: ตู้ Standard, ระดับ Epic/Legendary/Mythic/Prism, `CHANCE = 0.5` (ถ้าพลาด ครั้งถัดไปของระดับนั้นได้ตัวเป้าหมายแน่นอน) · บันทึกใน `BannerTarget`, `TargetGuaranteed` |
| ของขวัญผู้เล่นใหม่ | `src/Shared/StarterGift.luau`: `TICKETS = 10`, `BANNER = "Standard"`, `MIN_RARITY = "Legendary"` ตัดตัวอีเวนต์ ตัว `Premium` และตัวที่ขายเป็นพาส · ให้ของใน `giveStarterGift` / ใช้สิทธิ์ใน `ClaimStarterPull` ของ `PlayerDataManager` · ป๊อปอัป `Client/StarterPopup.luau` |
| ตั๋วของขวัญ | `GiftTickets` ใช้กับการสุ่มทีละครั้งในตู้ Standard เท่านั้น และผ่าน `summon()` จึงนับการันตีตามปกติ |
| สุ่มพลังบอล | `GameConfig.GachaPool` และ `PlayerDataManager.RollGacha` |
| เหรียญเริ่มต้น | ผู้เล่นใหม่ได้ 250 (`STARTING_COINS` ใน `PlayerDataManager` เมื่อ `TEST_MODE = false`) · `GameConfig.STARTING_COINS = 150` ใช้เป็นค่าแสดงผลสำรองฝั่งหน้าจอ |
| เหรียญจากด่าน | `Stages.List[].Coins` และ `PlayerDataManager.FinishMatch` |
| เควสรายวัน | `src/Shared/Daily.luau`: `MATCH_CAP = 80`, `BONUS = 50`, `LOSS_SHARE = 0.35` |
| ปลุกพลัง | `src/Shared/Awakening.luau` (`Costs` เป็นจำนวนสำเนา, `MAX_LEVEL = 6`) · รายละเอียด `docs/AWAKENING_DESIGN.md` |
| ฟิวชัน | `src/Shared/Fusion.luau` (`WINDOW`, `DUO_BOSS`, `PAIR_BOSS`, `Pairs`) · รายละเอียด `docs/FUSION_DESIGN.md` |

กฎ: **ไม่ทำระบบกันสุ่มซ้ำ** ตัวซ้ำกลายเป็นสำเนาไว้ปลุกพลัง

---

## 8. ระบบขาย (Monetization)
- สินค้าและ ID: `src/Shared/ShopConfig.luau` · ตาราง ID ที่สร้างจริง: `docs/MONETIZATION_PLAN.md` ข้อ 12

| ชนิด | Id ในเกม | ID | ราคา (Robux) |
|---|---|---|---|
| Game Pass | HauntedSwordsman | 2133782486 | 799 |
| Game Pass | DoubleCoins | 2133598637 | 399 |
| Game Pass | VIP | 2133493586 | 299 |
| Game Pass | AutoSummon | 2133726388 | 149 |
| Product | StarterPack | 3752623351 | 79 · 1,500 เหรียญ + พลังบอล Rare/Epic |
| Product | Coins1–Coins5 | 3752622817, 3752623044, 3752623119, 3752623187, 3752623302 | 49 / 99 / 199 / 399 / 799 |
| Subscription | MonthlyHeroPass | EXP-6555774495018320361 | 199/เดือน |

- Ball Trail Pack (`2133264003`) ปิดขายแล้ว ไม่อยู่ใน `ShopConfig.GamePasses`
- `ShopConfig.FIRST_COIN_MULT = 2` (แพ็กเหรียญแรกของบัญชีได้ 2 เท่า) · `VIP_DAILY_COINS = 100`
- การจ่ายของที่ซื้อ: `PlayerDataManager.ProcessReceipt` · ใบเสร็จที่จ่ายแล้วเก็บใน `profile.Receipts`
- ผู้เล่นที่ถูกจำกัดของสุ่มแบบจ่ายเงิน: `restricted` จาก PolicyService ใน `PlayerDataManager`

---

## 9. เซฟผู้เล่น
- ไฟล์: `src/Server/PlayerDataManager.luau`
- DataStore: `AnimeBreakout_PlayerData_Live1` (เมื่อ `TEST_MODE = false`) หรือ `AnimeBreakout_PlayerData_v1` (โหมดทดสอบ) · key `Player_<UserId>`
- กระดานคะแนน: `AnimeBreakout_Top_<kind>_<VERSION>` ใน `Leaderboard.luau` (`VERSION` = `v1` เมื่อไม่ใช่โหมดทดสอบ)
- เซฟมี Lock ต่อเซิร์ฟเวอร์ เซิร์ฟเวอร์ที่เสีย Lock จะไม่เขียนทับ และเซฟที่อ่านไม่สำเร็จจะไม่ถูกเขียนทับ (`readOnly`)
- ฟิลด์ของโปรไฟล์อยู่ใน `export type PlayerProfile` เช่น `Coins`, `UnlockedHeroes`, `Pity`, `Awaken`, `Dupes`, `Shards`, `Receipts`, `BannerTarget`, `StarterGiftV1`, `StarterPull`, `GiftTickets`
- ตัวแปลง id เก่าเป็น id ใหม่อยู่ใน `sanitizeProfile` **ห้ามลบ**

### เพิ่มฟิลด์เซฟใหม่ให้ปลอดภัย
1. เพิ่มฟิลด์ใน `PlayerProfile` และค่าเริ่มต้นใน `createDefaultProfile()`
2. อ่านค่าใน `sanitizeProfile()` พร้อมตรวจชนิด ถ้าไม่มีให้ใช้ค่าเริ่มต้น (เพิ่มอย่างเดียว ไม่เปลี่ยนชื่อ/ความหมายฟิลด์เดิม)
3. เขียนค่าใน `cloneProfile()` ด้วย ไม่งั้นค่าจะไม่ถูกบันทึก
4. ถ้าเป็นของที่ให้ครั้งเดียว ให้ใช้ธงแบบ `StarterGiftV1` และตั้งธงพร้อมให้ของในล็อกเดียวกัน
5. เทสต์ด้วย `python tools/claude_runs/cs_push.py mock` แล้ว **`restore` ก่อน save ทุกครั้ง**
6. ก่อน Publish ให้ทุกคนออกจากเกม: เซิร์ฟเวอร์เก่ายังรันโค้ดเก่า และเมื่อเซฟจะเขียนเฉพาะฟิลด์ที่มันรู้จัก ฟิลด์ใหม่อาจหาย แล้วของที่ให้ครั้งเดียวอาจถูกให้อีก

---

## 10. ขั้นตอนทำงาน

### 10.1 แก้โค้ดและซิงก์กับ Studio
- Studio MCP ผ่าน `tools/studiomcp/mcp_helper.py`
- `tools/studiomcp/studio_sync.py [diff|push|pull] [StudioPath]` ครอบคลุมเฉพาะสคริปต์ใน `MAP` ของไฟล์
- `python tools/claude_runs/cs_push.py push [ชื่อ...]` push src → Studio และสร้างโมดูลใหม่ถ้ายังไม่มี (รายชื่อใน `F` ของไฟล์)
- ตรวจว่า Studio ตรงกับ src ทุกสคริปต์: `python tools/claude_runs/sync_check.py` หรือแบบเร็ว `python tools/claude_runs/sync_fast.py` (ดู Shared, Server, Client)
- สคริปต์ใหญ่เกิน 98KB ใช้ `tools/studiomcp/pull_chunked.py`
- ถ้าแก้ใน Studio ต้องเขียนเนื้อหาเดียวกันลง `src/` ด้วย

### 10.2 เทสต์
- **ใน Studio การกด Play ใช้เซฟจริงของบัญชีที่ล็อกอิน** เทสต์ที่แตะข้อมูลผู้เล่นให้ใช้ `python tools/claude_runs/cs_push.py mock` แล้ว `restore` ก่อน save
- เทสต์ฮีโร่: `python tools/claude_runs/review_hero_v2.py <HeroId> r<n>` · ย้อนเทสต์: `python tools/claude_runs/regression.py`
- มือถือ: `mu_phone.py` (ปุ่มเดิน/ล็อบบี้) `mu_boss.py` (ฉากบอส LV2/LV3) `mu_sizes.py` (HUD ไม่ทับกันหลายขนาดจอ) `mu_pc.py before|after` (จอคอมเหมือนเดิม)
- งานล่าสุด: ของขวัญ/ไม้เพื่อน `cs_unit.py`, `cs_solo.py`, `cs_coop.py` · เทาจางรอบ 2 `cg2_coop.py`, `cg2_solo.py` · ผม `hf_*.py`
- จำลองสมดุล: `tools/BalanceSim.luau` (วิธีใช้อยู่ในหัวไฟล์)
- ดู error ฝั่งผู้เล่นในเกมจริง: กด F9

### 10.3 สั่ง Claude Code
1. เขียน brief ที่ `tools/claude_runs/brief_<Name>_r<n>.txt`
2. รัน `powershell -File tools\claude_runs\launch.ps1 -Hero <Name> -Round <n>` (รอบ 2 ขึ้นไป resume session เดิม)
3. รอด้วย `tools/claude_runs/wait_run.ps1` ห้ามรันซ้อน
4. ตรวจ log `log_<Name>_r<n>.json`, `git diff`, ผลเทสต์ และภาพ
5. จดผลต่อท้าย `tools/claude_runs/progress.md`
รายละเอียดและสิ่งที่ brief ต้องมี: `docs/AI_HANDOFF.md` ข้อ 4

### 10.4 Save กับ Publish
- **Save** (Ctrl+S / `save_place`) เก็บเวอร์ชันใน Studio เท่านั้น ผู้เล่นยังไม่ได้ของใหม่
- **Publish** (File → Publish to Roblox) ส่งขึ้นเซิร์ฟเวอร์จริง · **บอสกดเอง**
- สำรองก่อนแก้ใหญ่: Studio → File → Download a Copy

### 10.5 เช็กลิสต์ก่อน Publish
- [ ] `sync_check` ได้ different: 0
- [ ] `TEST_MODE = false`
- [ ] ถ้าใช้ mock แล้ว ต้อง `restore` แล้ว
- [ ] เทสต์ผ่าน ไม่มี error ใหม่ และมีภาพก่อน/หลังให้บอสดูถ้าเปลี่ยนภาพ
- [ ] commit และ push ขึ้น main แล้ว
- [ ] ทุกคนออกจากเกม (รวมเพื่อน)
- [ ] บอสกด File → Publish to Roblox
- [ ] รอ 1–2 นาทีแล้วค่อยเข้าใหม่ (เซิร์ฟเวอร์เก่ายังรันโค้ดเก่า)

---

## 11. กฎของโปรเจกต์ และปัญหาที่ยังค้าง

### กฎ
- ฮีโร่ทั้ง 36 ตัวใช้ **ชื่อต้นฉบับ** ทุกที่ (ตาม `docs/ROSTER.md`) ห้ามใช้ชื่อจากเรื่องอื่น
- งานออกแบบใหม่ต้องได้ระดับเดียวกับรอบที่ 1 ของงานเลี่ยงลิขสิทธิ์ (`docs/COPYRIGHT_SAFE_PLAN.md`)
- ไม่ทำระบบกันสุ่มซ้ำ
- LV3 เสียหัวใจเฉพาะตอนบอลตก
- ปลุกพลังใช้สำเนาเท่านั้น
- สไตล์ภาพ Zero-Neon cel-shaded
- งานที่เปลี่ยนภาพ ต้องให้บอสอนุมัติจากภาพก่อน/หลัง และบอส Publish เอง
- ตอบบอสเป็นภาษาไทย สรุปสั้นก่อน ห้ามแต่งข้อมูล

### เปิดให้ต่ำกว่า 16 ปี
ต้องครบทุกข้อ: เจ้าของยืนยันตัวตนด้วยบัตร · เปิด 2-Step Verification · จ่ายค่าธรรมเนียม 1,000 Robux (ได้คืน) หรือสมัคร Plus/Premium ต่อกัน 2 เดือน · มีผู้เล่นจริงจัง 100 คนภายใน 60 วัน

### ปัญหาที่ยังค้าง
- คัตซีนของ PolearmFighter ค้าง ถ้าลูกบอลถูกทำลายกลางคัตซีน: ตัวเก็บกวาดใน `AnimeScenesPolearmFighter.luau` error แล้ว `SkillShow.Active` ค้าง ผู้เล่นคนนั้นไม่เห็นคัตซีนอีกจนกว่าจะเข้าเกมใหม่
- มือถือ: เทสต์ในจอจำลองของ Studio แล้ว (27 ธ.ค. 2026) ยังไม่ได้เทสต์บนเครื่องจริง รวมถึงการกดสองนิ้วพร้อมกัน · ยังไม่ได้เทสต์เล่นพร้อมกัน 3–4 คน
- ปุ่มพุ่งหลบ (SPC) แบบแตะ/คลิกบน HUD ส่งแค่ `TriggerDash` ไปเซิร์ฟเวอร์ ได้ช่วงอมตะและคูลดาวน์ แต่ไม้ไม่พุ่งเหมือนกดแป้นพิมพ์ (`performDash` ใน `ArenaController`)
- เช็กลิสต์ก่อนเปิดขาย (`docs/MONETIZATION_PLAN.md` ข้อ 8) ยังไม่ได้ตรวจครบ: ซื้อจริง, `ProcessReceipt` กันใบเสร็จซ้ำ, หน้าแสดงโอกาส, ข้อจำกัด PaidRandomItems, บันทึกใบเสร็จ
- คลิปหน้าเกมยังไม่ได้อัป (บอสอัปเอง)
