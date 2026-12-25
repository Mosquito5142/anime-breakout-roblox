# AI Handoff — Anime Breakout (Roblox)

คู่มือสำหรับ AI ตัวถัดไปที่จะมารับช่วงงานต่อ อ่านไฟล์นี้ก่อนเริ่มทุกครั้ง
เจ้าของโปรเจกต์คือ "บอส" ตอบเป็นภาษาไทย สรุปสั้นก่อนแล้วค่อยลงรายละเอียด และห้ามแต่งข้อมูล

## 1. ภาพรวม
- เกมแนว Arkanoid / Breakout แบบ co-op raid บน Roblox ตัวผู้เล่นคือไม้ตี มีฮีโร่ "ลูกบอล" ที่ใช้สกิล Q/E/R เปลี่ยนสภาพลูกบอล และสกิล R มีคัตซีน
- ฮีโร่ทั้งหมดเป็น **ตัวละครต้นฉบับของเกมนี้** ใช้ชื่อตามไฟล์ `docs/ROSTER.md` เท่านั้น ห้ามใส่ชื่อตัวละครหรือชื่อเรื่องจากที่อื่นลงในโค้ด เอกสาร หรือในเกม
- เพลสที่ใช้ทำงานคือ **"ทดสอบ"** (placeId `135855008121793`, universeId `10793132297`) เป็น Team Create
- **ใน Studio คือของจริง** ส่วน `src/` เป็นสำเนา ทุกครั้งที่แก้สคริปต์ใน Studio ต้องเขียนเนื้อหาเดียวกันลง `src/` ด้วย
- กฎ:
  - ห้าม Publish
  - ห้าม commit หรือ push จนกว่าบอสจะสั่ง
  - สไตล์ภาพเป็น Zero-Neon cel-shaded ห้ามใช้ `Enum.Material.Neon`

## 2. เครื่องที่ใช้ทำงาน
| เครื่อง | Repo | หมายเหตุ |
|---|---|---|
| เครื่องที่ทำงาน (Windows user `PC`) | `C:\Users\PC\Desktop\CODE\MCPROBLOX` | ล็อกอิน Claude Code แล้ว (25 ธ.ค. 2026) |
| เครื่องบ้าน (Windows user `mos`) | `C:\Users\mos\Documents\GitHub\anime-breakout-roblox` | ไม่มี Blender |

ทั้งสองเครื่องต่อ remote เดียวกัน: `https://github.com/Mosquito5142/anime-breakout-roblox` (branch `main`)

## 3. Roblox Studio MCP
- `.mcp.json` ที่ root ชี้ไปที่ `%LOCALAPPDATA%\Roblox\mcp.bat` ซึ่งจะเรียก `StudioMCP.exe` (เป็น MCP แบบ stdio)
- ถ้าจะเรียกจาก Python ให้ใช้ `tools/studiomcp/mcp_helper.py`
  - ตัวนี้หา `StudioMCP.exe` ตัวใหม่สุดใน `%LOCALAPPDATA%\Roblox\Versions\*` ให้เอง
  - ส่งคำสั่ง `initialize` → `tools/call` ให้อัตโนมัติ
- `tools/studiomcp/studio_sync.py` ใช้ดึงสคริปต์จาก Studio มาเทียบกับ `src/` หรือ push จาก `src/` ขึ้น Studio
- `tools/studiomcp/pull_chunked.py` ใช้กับสคริปต์ที่ใหญ่เกิน 98KB เพราะ `execute_luau` จะตัดข้อความยาวทิ้ง
- เครื่องมือที่ใช้บ่อย: `search_game_tree`, `script_read`, `multi_edit`, `execute_luau`, `start_stop_play`, `get_console_output`, `screen_capture`, `video_capture`, `save_place`, `list_roblox_skills` และ `get_roblox_skill` (ควรโหลด skill ที่เกี่ยวข้องก่อนเขียนสคริปต์)
- ถ้า `screen_capture` ได้ภาพขาวโพลน ให้ดู `tools/claude_runs/diag_render.py` และ `diag_client.py`
- ฮีโร่ทดสอบในเพลย์เทสต์:
  1. ปลดล็อกชั่วคราวในหน่วยความจำเท่านั้น ห้ามเซฟลงเซฟผู้เล่น
  2. `EquipHero` → `QuickStartSolo(1)` → `TestEnergy(true)`
  3. กด Q/E/R
  4. ดู `get_console_output` ต้องได้ 0 error
- อัปโหลดโมเดล `.glb` ต้องอนุญาตโฟลเดอร์ใน Studio ที่ Start Page → Background agents → Permissions → upload directories

## 4. วิธีคุม Claude Code (ให้ Claude เป็นคนแก้ เราเป็นคนสั่งงานและตรวจ)
Claude Code (รุ่น `claude-opus-5-6`) ทำอนิเมชันกับคัตซีนออกมาดี เราจึงทำหน้าที่ producer/reviewer

**ตัวโปรแกรม:** `claude.exe` ติดมากับแอป Claude และอยู่ที่ `%LOCALAPPDATA%\Claude-Data\claude_*\claude-code\<version>\<hash>\claude.exe` ให้ใช้เวอร์ชันใหม่สุด เพราะแอปอัปเดตตัวเองบ่อย

**ถ้าขึ้น "Not logged in" หรือ "login reached its time limit":** บอสต้องรัน `& "<path>\claude.exe" auth login` ใน PowerShell ด้วยตัวเอง แล้วล็อกอินในเบราว์เซอร์
- ห้ามรัน `claude.exe` เปล่าๆ ใน `C:\Windows\system32` เพราะมันจะถามว่าจะ trust folder นี้ไหม ซึ่งไม่ควรตอบตกลง

**ขั้นตอนการรัน:**
1. เขียน brief ลงไฟล์ `tools/claude_runs/brief_<Name>_r<n>.txt` ตั้งชื่อตามฮีโร่หรือตามงาน
2. รัน `powershell -File tools\claude_runs\launch.ps1 -Hero <Name> -Round <n>`
   - สคริปต์จะหาที่อยู่ของ repo กับ `claude.exe` ให้เอง
   - รันแบบ headless ด้วย `-p --model claude-opus-5-6 --dangerously-skip-permissions --output-format json`
   - ใช้ไฟล์ brief เป็น stdin และเขียน log ลง `log_<Name>_r<n>.json` / `err_...txt`
   - ถ้าเป็นรอบที่ 2 ขึ้นไป จะ `--resume` session เดิมให้อัตโนมัติ
3. รอให้รันจบ ใช้ `tools/claude_runs/wait_run.ps1` ได้ และห้ามรันซ้อนกันสองตัว
4. ตรวจงาน:
   - อ่าน log และดู `git diff --stat`
   - รัน `python tools/claude_runs/review_hero_v2.py <HeroId> r<n>` ซึ่งจะเพลย์เทสต์ Q/E/R และเก็บเฟรมไว้ให้ดู
   - เทียบผลกับสตอรีบอร์ดใน `docs/superpowers/specs/`
5. ถ้ายังไม่ผ่าน ให้เขียน brief รอบถัดไปโดยบอกให้ชัดว่าผิดตรงไหนและต้องแก้อะไร (ไม่เกิน 3 รอบต่อตัว)
6. ทุกครั้งที่เสร็จหนึ่งตัว ให้ต่อท้าย `tools/claude_runs/progress.md` หนึ่งบรรทัด รูปแบบ: เวลา | ฮีโร่ | จำนวนรอบ | error | เวอร์ชันเพลส | สถานะ
7. ทุกครั้งที่เสร็จครบ 3 ตัว ให้รัน `python tools/claude_runs/regression.py` เพื่อย้อนเทสต์ทุกตัวที่เกลาแล้ว (Q/E/R ต้อง 0 error และเฟรม R ต้องตรงกับที่ผ่านไว้)

**สิ่งที่ brief ต้องมีทุกครั้ง:**
- เขียนด้วยชื่อในเกม (จาก `ROSTER.md`) บรรยายท่าทาง จังหวะ มุมกล้อง และเอฟเฟกต์ให้เป็นรูปธรรม
- ทำ Q/E/R ให้มีจังหวะง้าง กระแทก และท่าจบ พร้อม screen-shake และ hit-stop
- ทำคัตซีน R ใหม่ทีละช็อตตามสตอรีบอร์ด
- ร่างพิเศษหรือตัวช่วยต้องสร้างจากชิ้นส่วนจริง ไม่ใช่เอาตัวฮีโร่มาขยาย
- เช็กว่าโมเดลหันหน้าถูกทาง เพราะหลายตัวหันกลับหลัง 180°
- ห้ามแตะกลไก ตัวเลข หรือฮีโร่ตัวอื่น
- เพลย์เทสต์ เขียนสำเนาลง `src/` แล้ว `save_place` ห้าม Publish
- คัตซีนให้แยกเป็นโมดูล `AnimeScenes<HeroId>` เพราะ `AnimeScenes` ใกล้เต็มลิมิต 200,000 ตัวอักษรแล้ว

**ลิมิตการใช้งาน:** Claude มีลิมิตทุก 5 ชั่วโมง ถ้าใน log ขึ้นว่า "You've hit your 5-hour limit · resets <เวลา>":
- อย่าวนรันซ้ำ
- ทำให้ Studio กับ `src/` ตรงกัน
- จดจุดที่หยุดลง `progress.md`
- รอจนถึงเวลาที่มันบอกว่าจะรีเซ็ต แล้วค่อยทำต่อ

## 5. สถานะงาน (ณ 25 ธ.ค. 2026 09:00 น.)
### เกลาอนิเมชันและคัตซีนฮีโร่ 20 ตัวใหม่
- เสร็จและผ่านการตรวจแล้ว ได้แก่ SpinningCaptain, StarDelinquent, ShadowSovereign, WallBreaker, SpikyAngler, SilverAssassin, GoldenDancer, OrangeFighter, RoyalPrince, CrimsonCaptain และ OrangeReaper (บวก GreenHeir ซึ่งเป็นตัวเก่า)
- **CheckeredBlade:** ทำรอบ 1 เสร็จแล้ว (เพลส v180) แต่ยังไม่ได้ตรวจ ให้รัน `review_hero_v2.py CheckeredBlade r1` ก่อน
- ยังไม่ได้เริ่ม: AntiMagicBoy, GoldenNightLord, SleepyThunder, SpottedSurgeon, HauntedSwordsman, PolearmFighter, WindProdigy, SnowMaiden
- เทสต์ย้อนหลังล่าสุดผ่านที่ v174 (04:28) ยังไม่ได้รวม OrangeReaper กับ CheckeredBlade

### งานถัดไปที่บอสสั่ง: เพิ่มการเรียกสิ่งกีดขวางของบอส LV2–LV3
- **ปัญหา:** บอส LV2 (Shirogane) กับ LV3 (Verdan) ไม่เรียกบล็อกหรือสิ่งกีดขวางเลย บอลเลยไม่มีอะไรให้ชน พลังไม่ขึ้น ด่านยืดยาวและไม่สนุก
- **ตัวอย่างจาก LV1:** ใน `src/Server/BossAI.luau` บอสขว้างรถลงมาค้างเป็นบล็อก ด้วย `ThrowCars((phase==2 or GetActiveBlockCount()<14) and 2 or 1)`
- brief พร้อมใช้แล้วที่ `tools/claude_runs/brief_LV23Obstacles_r1.txt` รันด้วย `launch.ps1 -Hero LV23Obstacles -Round 1`
- **ไอเดียเสริมที่บอสยังไม่ได้ตัดสินใจ:**
  - ตีโดนบอสแล้วได้พลังเล็กน้อย
  - บล็อกบางก้อนดรอปลูกบอลพิเศษ
  - ลูกน้องที่ล้มแล้วให้พลังมากขึ้น

## 6. เอกสารสำคัญ
- `docs/ROSTER.md` — ฮีโร่ 36 ตัว ระดับความแรร์ กลุ่ม และชื่อสกิล
- `docs/superpowers/specs/2026-12-24-new-heroes-batch1.md` — กลไกสกิล ตัวเลข สตอรีบอร์ดคัตซีน และ motion design ของ 20 ตัวใหม่
- `docs/superpowers/specs/2026-12-24-three-stages-design.md` — ด่าน LV1–3 กติกาความแฟร์ และระบบเงินกับการสุ่ม
- `PROJECT_MEMORY.md` — ประวัติการตัดสินใจ
- **กาชา:** บอสตัดสินแล้วว่า **ไม่ทำระบบกันสุ่มซ้ำ** อัตราสุ่มให้คงเดิม
- **เซฟผู้เล่น:** มีตัวแปลง id เก่าเป็น id ใหม่อยู่ใน `PlayerDataManager.sanitizeProfile` ห้ามลบออก

### งานถัดไป: ปรับ HauntedSwordsman เป็นฮีโร่พรีเมียม (บอสอนุมัติ 25 ธ.ค. 2026)
- คำสั่งงานอยู่ที่ `tools/claude_runs/brief_HauntedSwordsmanPremium_r1.txt` สั่งรันด้วย `launch.ps1 -Hero HauntedSwordsmanPremium -Round 1`
- Q: สุ่มใช้ท่า Q/E ของตัวอื่น (ไม่เอา R) ใช้ท่าคัดลอกแบบสั้นแทนการทำอนิเมชันใหม่ทุกท่า
- E: อาณาเขตดาบ ไม่มีดาเมจ มีดาบ 6 เล่ม เก็บได้ไม่เกิน 8 เล่ม บอลชนดาบแล้วสุ่มใช้ท่า เว้นระยะแต่ละท่า 0.6 วินาที คิวรอได้สูงสุด 3 ท่า กดซ้ำจะต่อเวลา ไม่ซ้อนอาณาเขต
- R: สวมแหวนเรียกวิญญาณยักษ์ยิงลำแสง พร้อมคัตซีนใหม่ระดับพรีเมียม
- ระบบขายเป็นตัวเติมเงินหรือพาส (Game Pass / Developer Product) ยังไม่ได้ทำ ให้แยกเป็นอีกงาน

## 7. อัปเดต 25 ธ.ค. 2026 บ่าย (ส่งต่อให้ AI ตัวถัดไป)
อ่าน `tools/claude_runs/progress.md` บรรทัดล่าสุดก่อนทุกครั้ง ไฟล์นี้คือบันทึกสถานะจริง

### เสร็จแล้ว
- **HauntedSwordsman พรีเมียม** (v208): ปรับเป็น Mythic และใส่ `Premium = true`
  - Q: สุ่มก๊อปท่า Q/E จากฮีโร่อื่น พูล 70 ท่า สร้างพูลอัตโนมัติ ไม่มีท่า R เล่นฉากเต็มของตัวต้นฉบับผ่าน `Client/MimicLook`
  - E: อาณาเขตดาบ 20 วินาที ดาบปักพื้น 6 เล่ม สูงสุด 8 เล่ม (โหมดทีม 12 เล่ม) คิวรอใช้ท่าห่างกัน 0.6 วินาที รอคิวได้สูงสุด 3 ท่า กดซ้ำจะต่อเวลา ไม่ซ้อนวง
  - R: คัตซีน 5 ช็อตกับลำแสงกว้าง 12 studs
  - ยังไม่ได้ทดสอบโหมดเล่นหลายคน
- **ระบบขายเป็นตัวเติมเงิน** (Game Pass / Developer Product) ยังไม่ได้ทำ

### งานปรับดีไซน์เลี่ยงลิขสิทธิ์ (กำลังทำ)
- แผนอยู่ที่ `docs/COPYRIGHT_SAFE_PLAN.md` ครอบคลุม 36 ตัว แบ่งเป็นความเสี่ยงสูง 16 กลาง 15 ต่ำ 5 คำสั่งงานอยู่ที่ `tools/claude_runs/brief_OriginalityPass_r1.txt`
- **กติกาที่บอสอนุมัติแล้ว (ปรับแบบกลางๆ)** ต้องดูออกทันทีว่าเป็นตัวไหน แต่ตัดเครื่องหมายเฉพาะออก
  - **คงไว้:** ทรงตัว ทรงผมกับสีผมหลัก และรูปทรงของของประจำตัวหรืออาวุธ
  - **เปลี่ยน:** โลโก้ ตราสัญลักษณ์ (ใช้สัญลักษณ์ของเกมเราแทน) รอยแผลหรือลายบนหน้า (เอาออกหรือเปลี่ยนรูปทรง) สีรองของชุดและขลิบ (ขยับประมาณ 20–40% ห้ามเปลี่ยนสีทั้งหมด) ลายผ้า และรายละเอียดเล็กของอุปกรณ์
  - **ข้อห้าม:** ห้ามแก้ mesh กลไก ตัวเลข หรือจังหวะอนิเมชัน แก้ได้เฉพาะรูปพื้นผิวแล้วอัปโหลดเป็น asset ใหม่ ชิ้นส่วนอื่นแก้แค่สีกับวัสดุ
- **ชุดที่ 1:** RubberCaptain, TriplePirate, FoxRascal, BlindfoldMage, CurseTyrant, OrangeFighter
  - รอบ 1 (v211) ปรับห่างจากต้นฉบับเกินไป บอสไม่ผ่าน
  - รอบ 2 ปรับใหม่ตามกติกาข้างบน ทำจากรูปต้นฉบับ ภาพเทียบเก็บไว้ที่ `tools/claude_runs/originality_batch1*`
  - **รอบอสตรวจรอบ 2** ถ้ายังไม่ได้อนุมัติ ห้ามเริ่มชุดที่ 2
  - ของเดิมสำรองไว้ที่ `ServerStorage.Backup_2026-12-25_OriginalityBatch1`
- **ชุดถัดไป:** ทำกลุ่มเสี่ยงสูงที่เหลือ ชุดละประมาณ 6 ตัว ทุกชุดต้องส่งภาพก่อนกับหลังให้บอสอนุมัติก่อนทำชุดต่อไป HauntedSwordsman ต้องดูเป็นตัวของเกมเราชัดที่สุด เพราะเป็นตัวที่จะขาย
- **คำถามที่ยังค้าง:** จะเปลี่ยนชื่อ "Orange Gi Martial Artist" กับ "Blindfold Sorcerer" ไหม ถ้าหน้าตาเปลี่ยนจนชื่อไม่ตรง
- **ชื่อเก่าที่ยังหลงเหลือ:** ยังต้องล้าง
  - คอมเมนต์ "Shibuya" ใน `GameConfig` และ `Main.server`
  - ชื่อตัวแปร `_jotaroStopUntil` และ `_yutaLast`
  - ป้ายชื่อใน `overview.jpg`
  - โฟลเดอร์สำรองเก่าใน ServerStorage

### เกลาอนิเมชัน 20 ตัวใหม่
ดูสถานะล่าสุดใน `progress.md` ช่วงเช้ามี AI อีกตัวทำต่อถึง SpottedSurgeon (v197) ตัวที่เหลือคือ PolearmFighter, WindProdigy และ SnowMaiden

### ไฟล์สำรอง
อยู่ที่ `C:\Users\PC\Documents\AnimeBreakout_Backups\`
- `AnimeBreakout_backup_20261225-1209.zip` เก็บ repo กับไฟล์ .rbxm ทุกส่วนของเกม (v181) และ `README_RESTORE.txt`
- `AnimeBreakout_v181.rbxl` เป็นไฟล์เพลสเต็ม
- ไฟล์ .rbxl ไม่ได้เก็บตัวไฟล์ mesh และรูปพื้นผิว เก็บแค่ asset ID ไฟล์ต้นฉบับ .glb และ .png อยู่ใน `assets/`
- ควรสำรองซ้ำหลังทำงานใหญ่ทุกครั้ง โดยใช้ Studio → ไฟล์ → ดาวน์โหลดสำเนา (เพลสนี้เป็น Team Create จึงไม่มีปุ่ม Save to File)

- **อัปเดต 14:06:** ชุดที่ 1 รอบ 2 เสร็จแล้วที่ v213 ไม่มี error ย้อนเทสต์ผ่าน และ Studio ตรงกับ src ภาพเทียบอยู่ที่ `tools/claude_runs/originality_batch1_r2/` กำลังรอบอสอนุมัติ ยังไม่ได้ทดสอบโหมดทีม และ Fusion ระหว่าง RubberCaptain กับ TriplePirate (ชื่อชิ้นส่วนดาบเปลี่ยนไปแล้ว) ใน Workspace มีโมเดล `_Stage` ที่ไม่ใช่ของงานนี้ ให้ปล่อยไว้ตามเดิม

- **บอสตัดสินใจเมื่อ 25 ธ.ค. เวลา 14:07:** ใช้ดีไซน์ **รอบ 1 (v211)** ไม่ใช้รอบ 2 (v213) เพราะรอบ 2 แทบไม่ต่างจากต้นฉบับ
  - **งานถัดไป:** คืนหน้าตาชุดที่ 1 ทั้ง 6 ตัวกลับไปเป็นแบบรอบ 1 ใช้ asset ID รูปพื้นผิวของรอบ 1 จาก `tools/claude_runs/log_OriginalityPassBatch1_r1.json` และสคริปต์ `tools/claude_runs/orig_build.luau` ส่วนภาพอ้างอิงอยู่ที่ `tools/claude_runs/originality_batch1/`
  - **ข้อควรระวัง:** RubberCaptain รอบ 1 ใส่หมวกกรมท่าซึ่งไปคล้าย StarDelinquent ที่ใส่หมวกกรมท่าเหมือนกัน ให้เปลี่ยนสีหมวกหรือสีแถบหมวกให้แยกกันออก แล้วถามบอสก่อนว่าโอเคไหม
  - ชุดที่ 2 เป็นต้นไปให้ปรับระดับเดียวกับรอบ 1 (เปลี่ยนชัดเจน) และส่งภาพก่อนกับหลังให้บอสอนุมัติทุกชุด

## 8. งานที่เหลือ (บอสยืนยันแล้ว 25 ธ.ค. 2026 เวลา 17:30, เพลสเวอร์ชัน 238)
### คิวไว้แล้ว มีคำสั่งงานพร้อม
1. เกลาอนิเมชัน **SnowMaiden** ซึ่งเป็นตัวสุดท้ายของ 20 ตัวใหม่ คำสั่งงานอยู่ที่ `brief_SnowMaiden_r1.txt`
2. **PolearmFighter รอบ 2:** เปลี่ยน Q เป็นท่าหวดแบบตีเบสบอล คำสั่งงานอยู่ที่ `brief_PolearmFighter_r2.txt`
3. **ปรับดีไซน์ชุดที่ 3:** OrangeReaper, SpinningCaptain, SpikyAngler, HauntedSwordsman, GoldenChampion, FrostfireProdigy จากนั้นทำชุดที่เหลือจนครบ 36 ตัว
   - ปรับให้ต่างจากต้นฉบับชัดเจนระดับเดียวกับชุดที่ 1 รอบ 1 แล้วส่งภาพก่อนกับหลังให้บอสอนุมัติทุกชุด
4. ~~ด่าน LV2–3 ให้บอสเรียกสิ่งกีดขวาง~~ **เสร็จแล้ว** (บอสยืนยัน)

### ต้องเช็กหรือรอบอสตัดสินใจ
5. **ชุดที่ 1:** บอสเลือกแบบรอบ 1 (v211) ให้เช็กว่าคืนค่าแล้วหรือยัง ถ้ายัง ให้คืนค่าตามข้อ 7 ด้านบน
   - แก้หมวกของ RubberCaptain ไม่ให้ซ้ำกับ StarDelinquent แล้วให้บอสดูก่อน
6. ถามบอสว่าจะเปลี่ยนชื่อ "Orange Gi Martial Artist" กับ "Blindfold Sorcerer" หรือไม่
7. **ท่า Fusion (ท่าคู่) และหน้าดูข้อมูลท่าคู่** ตามที่บอสสั่ง
   - ทดสอบท่า Fusion ทุกคู่ในโหมดเล่นหลายคน เช่น RubberCaptain คู่ TriplePirate (`NineSwordFist`) ซึ่งตอนนี้ชิ้นส่วนดาบเปลี่ยนชื่อไปแล้ว
   - **เพิ่มหน้าดูท่าคู่ในล็อบบี้** ผู้เล่นกดดูได้ว่า:
     - ฮีโร่ตัวนี้ใช้ท่าคู่กับตัวไหนได้บ้าง
     - พอจับคู่แล้วสกิลจะเปลี่ยนเป็นท่าอะไร มีชื่อท่า คันจิ คำอธิบาย และภาพตัวอย่างหรือกดดูคัตซีนได้
     - ผลพิเศษของท่าคู่คืออะไร
   - **ท่าคู่ทุกท่าต้องมีผลพิเศษที่ท่าเดี่ยวไม่มี** เช่น ดาเมจรวมสูงกว่า เอฟเฟกต์สนามแบบใหม่ ทั้งทีมได้บัฟ ทำลายบล็อกเกราะ หรือคืนพลังให้ทั้งทีม ต้องเห็นชัดว่าคุ้มที่จะจับคู่
   - ใช้ข้อมูลจาก `src/Shared/Fusion.luau` ถ้าคู่ไหนยังไม่มีผลพิเศษ ให้ออกแบบเพิ่ม แล้วสรุปให้บอสดูก่อนเอาเข้าเกม

### ก่อนเปิดเกมจริงหรือก่อนขาย
8. ทำระบบขาย **HauntedSwordsman** ผ่าน Game Pass หรือ Developer Product และเอาตัวนี้ออกจากตู้สุ่มปกติ
9. **ต้องปิด TEST_MODE ที่แจกเหรียญเริ่มต้น 99,999** ใน `PlayerDataManager` ก่อน Publish ทุกครั้ง
10. ล้างชื่อเก่าที่ยังหลงเหลือ: คอมเมนต์ "Shibuya" ใน `GameConfig` และ `Main.server`, ชื่อตัวแปร `_jotaroStopUntil` และ `_yutaLast`, ป้ายในรูป `overview.jpg` และโฟลเดอร์สำรองเก่าใน ServerStorage
11. ย้อนเทสต์ทุกตัวอีกรอบเมื่อเสร็จทั้งหมด แล้วสำรองเกมใหม่ด้วย Studio → ไฟล์ → ดาวน์โหลดสำเนา และเก็บไฟล์สำรองไว้นอกเครื่องด้วย
