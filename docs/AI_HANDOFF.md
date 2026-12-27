## สถานะปัจจุบัน (27 ธ.ค. 2026 · Save **v445** · `Studio == src` 118/118 · `TEST_MODE = false`)
> **เริ่มที่ [`docs/GAME_GUIDE.md`](GAME_GUIDE.md)** — แผนที่โค้ดสำหรับปรับสมดุลสกิล แก้แอนิเมชัน/คัตซีน และงานดูแลเกมอื่น ๆ
> **โหมดสั่งงาน Claude Code 5.6 เริ่มต้น = `Lean Brief` (`tools/claude_runs/LEAN_BRIEF_TEMPLATE.md` + `tools/claude_runs/capture_hero.py`)** เว้นแต่บอสจะสั่งขอ Full Brief เป็นพิเศษ (ประหยัดโทเคน ~71–80%: เหลือ ~20–31 เทิร์น / ~4.3–6.6 นาที / ~\$1.66–\$2.68 ต่อตัว จากเดิม 95 เทิร์น / ~\$7–\$8.5)
> **ภาษาในเกม = English-First (0 ข้อความไทยใน `src/`, คงคันจิตกแต่งพร้อม `AutoLocalize = false`)** — บอสจะเปิด Roblox Cloud Automatic Translation ใน Creator Dashboard ตอน Publish

- **งานรีเวิร์กฮีโร่ & แปลภาษาที่เสร็จและตรวจผ่านแล้ว (v382 → v445, เซฟใน Studio แล้ว, ยังไม่ Publish):**
  - `RubberCaptain` Q (v385, Gear-2 steam crouch + 4s blink-warp) · `BossHP` & `FusionCall` HUD redesign (v386–v387)
  - `OrangeFighter` Q/E/R (v393) · `BlindfoldMage` R 5-shot merge (v396) · `FoxRascal` Q/E/R + 3D Nine-Tailed Fox & Fusion (v400) · `CrimsonMoon` Q/E/R (v408)
  - `OrangeReaper` Q/E/R (v422: แก้คลื่นดาบกลับด้าน 180°, Flash-Step E + จังหวะวาร์ปสุดท้ายฟันเข้าบอส `85 * pow`, R สวมหน้ากากครึ่งหน้าตาทอง + ค้างบนบอล 6 วิ)
  - `MaskedNinja` Q/E/R (v429: Q ตัดสายฟ้าโดนบอสก่อนพุ่งทะลุ, E 4 หลุมดำคามุยวนขาว-ดำแกนตาแดงหลังแป้น `Z=37.5` กันตก 20 วิ วาร์ปขึ้นอัดหน้าบอส `HeroPowers.CheckVoidSave` + `Client/MaskedVoidNetFX.luau`, R ไททันซามูไรปีกฟ้าแขนไขว้ X จับดาวกระจายคู่ `Client/WingedTitanRig.luau`)
  - `WallBreaker` Q/E/R (v431–v434, Lean Brief): Q ไททันต่อยบอส `65 * pow` ทิ้งบอลยักษ์หน้าบอส (`EndStrike` + `frontZ`), E ไททันยกหินยักษ์ทุ่มบอส `85 * pow` + บล็อกรัศมี 9, R ขบวนไททันกำแพงสโลว์โมชัน (`Cast 4.55 / Hit 2.98`, บอสโดน 34% ทันทีที่ Impact Frame + 66% ระหว่างเดิน)
  - `CrimsonCaptain` Q/E/R (v436, Lean Brief): Q จ้องราชันทำลายบล็อก 1-HP + `65 * pow` + ดีบัฟบล็อก `x2`, E คลื่นดาบคู่แดง-ดำระเบิดกากบาท X (`95 * pow`), R ผ่าฟ้าทแยง 5.6 วิ สโลว์โมชันแหวกเมฆพายุ
  - `CheckeredBlade` E/R (v437, Lean Brief): E ฟันวงไฟสุริยัน 360° ทันที (`75 * pow` + รัศมี 8.5 + วงไฟหน้าบอส + กล้องหมุน 360°), R 50% BossDamage ทันทีที่ Impact Frame + กล้องตามหัวมังกรไฟ
  - **English-First Global Localization (v438):** แปลข้อความผู้เล่นครบ 31 ไฟล์ / 1,134 จุด (`TOTAL_STRINGS: 0` ภาษาไทย, 0 compile/runtime errors)
  - `SpinningCaptain` ODM Grapple-Wire Q/E/R (v439, Lean Brief): แยกโมดูลใหม่ `src/Client/AnimeScenesSpinningCaptain.luau`; Q ยิงสลิงคู่ควงสว่านพุ่งอัดบอส (`60 * pow`), E โหนสลิงชิ่งกำแพงซิกแซกพร้อมยิงเส้นสลิงสดทุกครั้งที่เด้งกำแพง (`75 * pow`), R โหนสลิงข้ามตึกปักไหล่บอส + Impact Frame มังงะขาว-ดำ/เงิน
  - **Read-Only Balance & Anti-Immortality Audit (v445):** ย้อนโค้ดจากการลองแก้ v444 กลับมาตรง v439 เป๊ะ 100% (`BreakoutEngine`, `HeroPowers`, `Roster`) แล้วรันซิมเทส Read-Only ครบ 36 ตัว × 4 แผนจริง (`Q / E / R / Mix` = 432 แมตช์ บน LV3 Endless) บันทึกผลจริงที่ `tools/claude_runs/balance_36_baseline_v445.txt` (สคริปต์: `tools/claude_runs/bench_36_strategies.py`)

- **สิ่งที่ต้องทำต่อที่บ้าน (Next Steps — เรียงลำดับความสำคัญ):**
  1. **[บอสอนุมัติแนวทางแล้ว] แก้ลูปอมตะ `SpinningCaptain` (Epic) แบบตรงธีม ODM (ทั้ง E และ R):**
     - ให้ทั้ง **E (`SpinningSlash`) และ R (`SpinningSlashBarrage`)** โหนสลิง **ข้ามบล็อก** พุ่งตรงไปเชือดบอสเลย (ไม่ไถชนบล็อกระหว่างทาง)
     - **สำคัญ (บอสย้ำ):** หลังจากกดสกิลและจบคัตซีนแล้ว **ช่วงดีบัพ/บัพติดตัวหลังใช้สกิล ลูกบอลยังคงลอยและเคลื่อนที่ด้วยเส้นสลิง (ODM wire) อยู่เหมือนเดิม** — แค่ไม่ไถฟาร์มมานาจากบล็อกระหว่างทาง + คุมมานาระหว่างร่างไม่ให้กดวนอมตะซ้ำได้ทันที
  2. **[รอบอสเลือกข้อที่จะทำที่บ้าน] แก้ลูปอมตะตัวที่เหลือ & ปรับสมดุลพลังตามระดับ (อ้างอิงผลจริง v445 ใน `tools/claude_runs/balance_36_baseline_v445.txt` — ห้ามแก้เหมารวมโดยบอสยังไม่สั่ง):**
     - **กติกาแกนกลางที่เสนอไว้:** (ก) ระหว่างบอลอยู่ในร่างสกิล / หยุดเวลา ไม่เก็บมานาเพิ่ม (`0%` หรือ `20–25%`) + บล็อกแตกจากสกิลระเบิดทั้งจอโดยตรงให้มานา `25–30%` (แก้ `SnowMaiden` R และสกิลเคลียร์จอ), (ข) เอา `homing = 2.5` เหมารวมออกจากท่าบัฟบอลธรรมดา (`PinkBrawler` Q, `AntiMagicBoy` Q, `SpikyAngler` Q, `OrangeFighter` Q, `CheckeredBlade` Q, `WallBreaker` Q, `SilverAssassin` Q/E, `GoldenDancer` R) ให้บอลบัฟตกลงมาหาไม้ตีปกติ
     - **ไอเดียตามธีมรายตัว (รอบอสเคาะทีละตัว):**
       - `TriplePirate` (Q พุ่งฟันครบ 3 เป้าแล้วตก / E พายุหมุนตกตามฟิสิกส์ / R 0% มานาระหว่าง 6 จังหวะ)
       - `RubberCaptain` (Q เกียร์ 2 แก้ล้าง `blinkAt` ตอนจบ + พักหอบ 2 วิ / E บอลยักษ์หนักตกลงมาตีเอง)
       - `MaskedNinja` & `WindProdigy` (E ม่านกันตก CD 22 วิ vs อยู่นาน 20 วิ; `MaskedNinja` Q ซิกแซก 2–3 จังหวะแล้วตก; `WindProdigy` R ยิงธนูตรงไม่ลอยค้าง)
       - `WallBreaker` Q (ไททันต่อยเสร็จบอลยักษ์ตกลงมาหาไม้ตีปกติ) · `PolearmFighter` Q/R · `CheckeredBlade` Q/R · `SilverAssassin` Q/E/R
       - `HauntedSwordsman` E (CD ทุ่งดาบ ~20 วิ + ดาบสุ่มเฉพาะสกิลโจมตีไม่สุ่มม่านกันตก/วาร์ป)
       - `SpottedSurgeon` (คงโดมพินบอล+ฮีล+Q ล้างสตั๊นไว้ แค่ลด/ถอดโบนัสมานา `+30%` ในโดม)
       - `GoldenNightLord` / `StarDelinquent` R (ไม่เก็บมานาเพิ่มระหว่างเวลาหยุด)
     - **สมดุลระดับพลัง (ทำหลังแก้ลูป):** บนโค้ด v445 ตอนนี้ `Mythic` เฉลี่ย `59.3s` ช้าพอๆ กับ `Legendary` (`60.7s`) และช้ากว่าตัวท็อป `Epic` (`53.8–56.8s`) ส่วน `Prism` (`31.4s`) เร็วเกือบ 2 เท่าของ Mythic
  3. **งานก่อน Publish อื่น ๆ:**
     - แก้บั๊กคัตซีน `PolearmFighter` ค้างถ้าบอลถูกทำลายกลางคัตซีน
     - รัน Batch Regression ตรวจหน้าดูตัวอย่างสกิล (`SkillPreview`) + `HauntedSwordsman` ก๊อปสกิล (0 โทเคน Claude)
     - เทสต์มือถือและโหมดทีม 3–4 คน · ตรวจเช็กลิสต์ก่อนเปิดขาย (`MONETIZATION_PLAN.md` ข้อ 8)
     - เปิด Roblox Cloud Automatic Translation (ไทย + ภาษาอื่น) ใน Creator Dashboard ตอนบอสกด Publish · อัปคลิปหน้าเกม & ทำคลิปโปรโมต
- เกมจริง: "[🆕RELEASE] Hero Brick Breaker" · https://www.roblox.com/games/135855008121793/Hero-Brick-Breaker · universe `10793132297` · place `135855008121793`
- Publish ล่าสุด **v365** (26 ธ.ค. 2026 23:28 น. เวลาไทย) · `TEST_MODE = false` · ชื่อ/คำอธิบายเกมล็อกถึง 25 ม.ค. 2027 · เกมเปิดให้ 16+ เท่านั้น
- **MobileUX (v375 ยังไม่ Publish):** ฉากฝั่งบอสไม่มีแถบ/กล่องดำแล้ว · HUD มือถือแบบย่อ + ปุ่มซ้าย/ขวา (`Client/MobileHud`) · จอย Roblox ซ่อนเฉพาะในแมตช์ · ภาพอยู่ใน `tools/claude_runs/mobile_ux/`
- commit/push ขึ้น `main` ทำได้เมื่อบอสสั่ง แต่ **Publish บอสกดเองเสมอ**

---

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
5. **ท่า Fusion (ท่าคู่) แบบทยอยปล่อย:** ทำทีละเวฟเล็ก ๆ ไม่ทำทั้งหมดพร้อมกัน จะได้เข้าเกมเร็วขึ้น ทำหลังบอสอนุมัติ `docs/FUSION_DESIGN.md`
   - **เวฟ 1:** หน้า Fusion Codex ในล็อบบี้ + คู่ประมาณ 3–5 คู่ เริ่มจากคู่เดิมใน `Fusion.luau` ทั้ง 4 คู่ (คู่ 1–4) แต่ละคู่มีผลพิเศษ
   - **เวฟถัดไป:** เวฟละประมาณ 4–6 คู่ ตามตารางเวฟใน `docs/FUSION_DESIGN.md` ข้อ 7 (เวฟ 2: คู่ 5–9, เวฟ 3: คู่ 10–15, เวฟ 4: คู่ 16–19, เวฟ 5: คู่ 20–24, เวฟ 6: คู่ 25–30)
   - **หลังทุกเวฟ:** เพลย์เทสต์ แล้ว save_place ให้บอสตรวจ บอสเลือก Publish เวฟนั้นได้
6. **[สำคัญ แก้เร็ว] LV3: หัวใจหายได้เฉพาะตอนรับบอลไม่ได้เท่านั้น** (บอสสั่ง 25 ธ.ค. 2026 — LV3 เล่นแล้วยากเกินไปเพราะมีท่าบอสที่หักหัวใจ)
   - **กติกาใหม่:** ใน LV3 หัวใจทีมลดได้ทางเดียว คือบอลหลักหลุดหลังแป้น (`BreakoutEngine.luau` บรรทัด 1467 ใน `DeductHeart`) ท่าของบอสหรือลูกน้องห้ามหักหัวใจ
   - **จุดที่ต้องแก้ (LV3):** ท่าหนามผุดของ Verdan (`Thorns`) เรียก `TriggerHeavyShadowLaser()` ที่ `src/Server/Verdan.luau:165` (ฟังก์ชัน `Verdan:Thorns` บรรทัด 161) แล้วไปเข้าเส้นทางลำแสงหนักที่ใช้ร่วมกันทุกด่าน:
     - `src/Server/BossAI.luau:605` `BossAI:TriggerHeavyShadowLaser` สร้างลำแสง
     - `src/Server/BossAI.luau:406-410` ตอนลำแสงลง เรียก `ResolvePlayerHit(..., self.engine.hearts == heartsBefore, self.config.LaserLook or "ShadowSlashLaser")` ส่ง `isHeavyLaser = true` ให้คนแรกที่โดนในลำแสงนั้น
     - `src/Server/BossAI.luau:265-266` ใน `BossAI:ResolvePlayerHit` (บรรทัด 240) ถ้า `isHeavyLaser` จะ `self.engine:DeductHeart(1)`
     - `src/Server/BossAI.luau:262` ส่ง `Heart = isHeavyLaser` ให้ `Client/HitNote.client.luau:67` ใช้กันแฟลชซ้ำ
     - `src/Shared/GameConfig.luau:202` คอมเมนต์ `LaserLook = "Thorns"` เขียนว่า "this one takes a heart"
   - **วิธีแก้ที่แนะนำ:** เพิ่มค่าตั้งต่อบอส เช่น `HeartOnHeavy = false` ใน `GameConfig.Boss.Verdan` แล้วให้บรรทัด 410 ส่ง `isHeavyLaser` เป็นจริงเฉพาะเมื่อบอสนั้นหักหัวใจได้ อย่าลบเส้นทางลำแสงทิ้ง เพราะ LV1/LV2 ยังใช้อยู่
   - **คงไว้:** สตัน ดูดพลังงาน สลับซ้ายขวา (Carmine) เถาวัลย์รัด (Fern) บอลปลอมและดูดพลัง (Mauve) ประตูมิติ โล่รูน และสัญญาณเตือนทั้งหมด ยังต้องทำตามกติกาความแฟร์เดิม (มีสัญญาณเตือน เดินหลบได้ ไม่โดนสตันซ้ำใน 1 วิ) ท่าหนามยังสตันสั้น 0.6 วิ (`LaserStunDuration`) และดูดพลังงานเหมือนเดิม แค่ไม่หักหัวใจ
   - **LV1 และ LV2 (บอสยังไม่ได้สั่ง แค่เสนอ ห้ามเปลี่ยนจนกว่าบอสตัดสิน):** ใช้เส้นทางเดียวกัน
     - LV1 Yomigura: ลำแสงหนักช่วงที่ 2 เรียกที่ `BossAI.luau:457`
     - LV2 Shirogane: หอกแขน (`Lance`) เรียกที่ `Shirogane.luau:278` (ช่วงที่ 2 ตาม `PLAN` บรรทัด 23) คอมเมนต์ `GameConfig.luau:152` "this one takes a heart"
     - ท่าอื่นของทุกด่านไม่หักหัวใจ: โซนของ LV2/LV3 เรียก `ResolvePlayerHit(..., false, ...)` ที่ `Shirogane.luau:209` คลื่นและเศษหินเรียกแบบไม่หักหัวใจ
   - **ทดสอบ:**
     - เพลย์เทสต์ LV3 คนเดียว ตั้งใจยืนให้โดนหนามผุดหลายครั้ง หัวใจต้องไม่ลด และยังโดนสตันสั้นกับเสียพลังงาน
     - ตั้งใจปล่อยบอลหลุด หัวใจต้องลด 1 ดวงต่อการหลุดของบอลหลัก
     - เล่นจนหัวใจหมด ต้องแพ้ตามเดิม
     - เล่นทีม 2 คนใน LV3 โดนหนามพร้อมกัน หัวใจต้องไม่ลด
     - LV1 และ LV2 ลำแสง/หอกแขนยังหักหัวใจเหมือนเดิม (ถ้าบอสไม่สั่งเปลี่ยน)
     - ไม่มี error ใน Output แล้ว `save_place` ส่งผลให้บอสตรวจ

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
   - **แบบร่างท่าคู่:** `docs/FUSION_DESIGN.md` (30 คู่ + หน้า Fusion Codex + แผนทยอยปล่อย 6 เวฟ) ใช้เป็นแบบที่จะทำหลังบอสอนุมัติ

### ก่อนเปิดเกมจริงหรือก่อนขาย
8. ทำระบบขาย **HauntedSwordsman** ผ่าน Game Pass หรือ Developer Product และเอาตัวนี้ออกจากตู้สุ่มปกติ
9. **ต้องปิด TEST_MODE ที่แจกเหรียญเริ่มต้น 99,999** ใน `PlayerDataManager` ก่อน Publish ทุกครั้ง
10. ล้างชื่อเก่าที่ยังหลงเหลือ: คอมเมนต์ "Shibuya" ใน `GameConfig` และ `Main.server`, ชื่อตัวแปร `_jotaroStopUntil` และ `_yutaLast`, ป้ายในรูป `overview.jpg` และโฟลเดอร์สำรองเก่าใน ServerStorage
11. ย้อนเทสต์ทุกตัวอีกรอบเมื่อเสร็จทั้งหมด แล้วสำรองเกมใหม่ด้วย Studio → ไฟล์ → ดาวน์โหลดสำเนา และเก็บไฟล์สำรองไว้นอกเครื่องด้วย

### เฟสถัดไป (หลังเวฟท่า Fusion)
12. **ระบบปลุกพลังฮีโร่ (Awakening):** บอสสั่ง 25 ธ.ค. 2026 ให้ตัวซ้ำจากการสุ่มใช้ปลุกพลังฮีโร่ตัวนั้นได้ แบบร่างอยู่ที่ `docs/AWAKENING_DESIGN.md`
   - 6 ระดับ A1–A6 สลับ Stat / Ability และ A6 เป็นท่าปลุกพลังประจำตัว มีตารางอัปเกรดครบ 36 ตัว
   - ทำหลังเวฟท่า Fusion ครบ และ **ทำหลังบอสอนุมัติแบบร่างเท่านั้น**
   - ทยอยทำเป็นเวฟตามข้อ 11 ของเอกสาร: เวฟ 1 = ระบบ + UI + 6 ตัว จากนั้นเวฟละ 7–8 ตัว หลังทุกเวฟเพลย์เทสต์แล้ว `save_place` ให้บอสตรวจ
   - เรื่องที่ยังรอบอสตัดสินใจอยู่ในข้อ 13 ของเอกสาร
13. **ระบบขายในเกม (Monetization):** บอสสั่ง 26 ธ.ค. 2026 ให้ออกแบบระบบธุรกิจ ราคา และสินค้าในเกม แผนอยู่ที่ `docs/MONETIZATION_PLAN.md`
   - ขายผ่าน Game Pass, Developer Product และ Subscription รายเดือน · HauntedSwordsman ตัวแรกเป็น Game Pass ตัวซ้ำสำหรับปลุกพลังเป็น Developer Product
   - ถ้าขายแพ็กเหรียญหรือให้ตั๋วสุ่มจากรายเดือน การสุ่มจะเป็น "ของสุ่มที่จ่ายเงิน" ต้องแสดงโอกาสและใช้ `PolicyService.ArePaidRandomItemsRestricted` ตามข้อ 5 ของแผน
   - ทยอยทำ 3 เฟส (เฟส 1 พาส + HauntedSwordsman + แพ็กเหรียญ, เฟส 2 รายเดือน, เฟส 3 อีเวนต์) และทำเช็กลิสต์ก่อนเปิดขายในข้อ 8 ของแผน
   - เป็นงานถัดไปของระบบขาย **ทำหลังบอสอนุมัติแผนเท่านั้น** เรื่องที่ยังรอบอสตัดสินใจอยู่ในข้อ 9 ของแผน


## 9. อัปเดต 26 ธ.ค. 2026 เช้า (07:55 น. · เพลสเวอร์ชัน `v282` · ส่งต่อไปเครื่องที่ทำงาน)
> อ่าน `tools/claude_runs/progress.md` บรรทัดล่าสุดควบคู่ทุกครั้ง · ล่าสุด `Studio == src/` ตรงกันครบ **87 / 87 ไฟล์**

### เสร็จสมบูรณ์แล้วทั้งหมดในรอบคืนนี้ (v242 → v282)
- **LV3 Heart Rule (`v242`)**: `GameConfig.Boss.Verdan.HeartOnHeavy = false` — ท่าหนาม Verdan ไม่หักหัวใจ (เหลือสตั้น 0.6 วิ + ดูดพลังงาน −15), เสียหัวใจเฉพาะบอลหลักตก
- **เกลาอนิเมชัน 20 ตัวใหม่ครบ 20/20**: `SnowMaiden` (`v244`), `PolearmFighter` Q ท่าตีเบสบอล (`v246`), และ `SkillDeliveryFix` แก้จังหวะพุ่ง/การชิ่งรอบบอสของ `PolearmFighter` Q/R + audit ทั้งหมด
- **ปรับดีไซน์เลี่ยงลิขสิทธิ์ครบ 36/36 ตัว**: Batch 3–6 (`v255`, `v258`, `v260`, `v263`) พร้อมล้างคอมเมนต์ "Shibuya" และ `_jotaroStopUntil` + ยกทรงผมและใส่หมวกคลุมหัว `Cap` ครบ 36/36 ตัวใน `src/Client/OrbHero.luau` (`v266`)
- **Ball Styles 19 แบบ 6 ระดับ (`v251`)**: ขยายจาก 5 → 19 แบบ (Common–Prism) พร้อม 3D mesh Zero-Neon ใน `StyleOrb.luau` และ ScrollingFrame ใน `HUDController.client.luau`
- **SpottedSurgeon รีเวิร์คซัพพอร์ตเต็มตัว + อัปเป็น Prism + เกลาคัตซีนระดับ Prism (`v267`, `v269`, `v271`)**:
  - Q กดได้แม้โดนสตั้น (`CastWhileStunned = true`) ล้างดีบัฟทั้งทีม + วาร์ปบอลหลักที่ใกล้ตก 1 ลูกขึ้นอัดบอส
  - E กางโดมครอบบอส `(0, -26)` 8.5 วิ เด้งรัวรอบบอส + เปิดเกจฮีลหัวใจ +1 (ไม่จำกัดเวลา)
  - คัตซีน Q/E/R + โดมครอบบอสอัปเกรดระดับ Prism เรียบร้อย (`v271`, 0 Neon)
- **ปรับระดับพีระมิด 36 ตัว (`9 / 8 / 7 / 6 / 4 / 2`) + กาชา + สมดุลด่าน LV2 Shirogane (`v268`, `v269`)**:
  - `9 Common / 8 Rare / 7 Epic / 6 Legendary / 4 Mythic / 2 Prism` (มีเฉพาะ `HauntedSwordsman` กับ `SpottedSurgeon` ในระดับ Prism; ตั้ง `EVENT_HERO = "SpottedSurgeon"` · ทั้ง 2 ตู้รวมโอกาส 100.0000%, Standard Pity 70 Leg+, Event Pity 120)
  - ผลซิม LV2 Shirogane (`tools/BalanceSim.luau`, 5 รอบ/ตัว): Common 79.2s → Rare 66.5s → Epic 55.0s → Legendary 49.0s → Mythic 40.8s → Prism 29.8s (`HauntedSwordsman` 28.4s, `SpottedSurgeon` 31.3s)
- **ระบบผสานท่าคู่ Fusion ครบ 30/30 คู่ (ครอบคลุม 36/36 ฮีโร่, `Fusion.WAVE = 6`, `v248`–`v282`)**:
  - `FusionCodex.luau` ไม่มีปุ่มดูตัวอย่างคัตซีนตามคำสั่งบอส (**ห้ามใส่ปุ่มนี้กลับเข้าไป**)
  - คัตซีนแยกไฟล์ `FusionShowW2..W6.luau` และเอฟเฟกต์ในสนามอยู่ใน `FusionStreet.luau` (**ข้อควรระวัง:** `PowerFX.client.luau` ใกล้เต็มลิมิต 200,000 ตัวอักษรของ Studio แล้ว ห้ามยัดเอฟเฟกต์ใหม่ลง `PowerFX` ให้แยกไฟล์เช่น `AwakeningFX.luau`)

### งานถัดไปที่พร้อมรันทันที (Claude Code รีเซ็ตโควต้า **08:20 น.**)
1. **`AwakeningWave1` → `AwakeningWave5` (ครบระบบปลุกพลัง + 36/36 ตัว)** — เขียนบรีฟและอัปเดตระดับพีระมิดใหม่ครบทุกไฟล์แล้ว:
   - `tools/claude_runs/brief_AwakeningWave1_r1.txt` (ระบบกลาง + PlayerData + AwakeningUI + 6 ตัวแรก; แยก VFX A6 ไป `Client/AwakeningFX.luau`)
   - `tools/claude_runs/brief_AwakeningWave2_r1.txt` (7 ตัว)
   - `tools/claude_runs/brief_AwakeningWave3_r1.txt` (7 ตัว)
   - `tools/claude_runs/brief_AwakeningWave4_r1.txt` (8 ตัว)
   - `tools/claude_runs/brief_AwakeningWave5_r1.txt` (8 ตัว — ครบ 36/36 ตัว)
2. หลังจบ Awakening ครบ 5 เวฟ → ตรวจ `Studio == src`, Zero-Neon, 0 script errors, `save_place`
3. งานก่อนเปิดขายจริง (ข้อ 8–11 ด้านบน): Game Pass `HauntedSwordsman`, ปิด `TEST_MODE`, สำรอง `.rbxl`


## 10. อัปเดต 26 ธ.ค. 2026 สาย (10:55 น. · เพลสเวอร์ชัน `v301` · ส่งต่อให้ AI ตัวถัดไป)
> อ่าน `tools/claude_runs/progress.md` ควบคู่ทุกครั้ง · ยืนยันแล้ว `Studio == src/` ตรงกันครบ **90 / 90 ไฟล์** · ยังไม่ Publish, ยังไม่ commit/push, `TEST_MODE` คงเดิม

### สรุปงานที่เสร็จแล้วในรอบนี้ (v282 → v301)
1. **แก้บัคคัตซีน/VFX หลุดเข้าล็อบบี้ (`v287`) — เสร็จสมบูรณ์:**
   - ฝั่งเซิร์ฟเวอร์เปลี่ยนทุกจุดจาก `FireAllClients` เป็น `BreakoutEngine:FireMatch` ส่งเฉพาะ `activePlayers` (รวม `Shared/HeroPowers.luau` ด้วย — เหลือ `FireAllClients` 0 จุดใน `src/`)
   - ฝั่งไคลเอนต์ทั้ง 11 สคริปต์เช็ก `LobbyShow.InMatch` และล้าง tint/flash/shake/camera ตอนกลับล็อบบี้ (`FX.Settle`, `SkillShow.Stop`)
   - ทดสอบจริงแบบ 2 ไคลเอนต์ (`tools/claude_runs/lobbyleak_two.py`): คนเล่น `HauntedSwordsman` Q/E/R ในด่าน 1–3 ปกติ, เพื่อนในล็อบบี้ได้ 0 อีเวนต์ 0 tint 0 แฟลช 0 กล้องขยับ
2. **เกลาท่าผสาน FusionPolish (`v294`) — แก้โค้ดและ sync ครบแล้ว · รอตรวจภาพหลังแก้:**
   - แก้ครบทั้ง 6 ไฟล์ (`FusionShow.luau`, `FusionShowW2..W6.luau`): เพิ่ม `painted()` Zero-Neon ให้ 4 คู่แรก, ลด `Shake` เกิน 1.35 ลงทั้งหมด, เพิ่ม `CameraRig.Hit` / impact ring, ปรับมุมกล้อง/เฟรม `NineSwordFist`, `FoxSpiritArrow`, `DomainClash`, `DoubleSmash`
   - **สิ่งที่ยังค้าง:** ถ่ายภาพหลังแก้และทำภาพเทียบก่อน/หลังตามรายการใน `tools/claude_runs/fusion_review.md` (ภาพก่อนแก้อยู่ที่ `tools/claude_runs/fusion_frames_before/`)
3. **ระบบปลุกพลัง Awakening Wave 1 — r1 เสร็จ (`v298`) + r2 ลงโค้ดครบและ Save ที่ `v301`:**
   - ฮีโร่เวฟ 1 ครบ 6 ตัว: `FlameChef`, `PinkBrawler`, `BlazingBrother`, `GreenHeir`, `MaskedNinja`, `HauntedSwordsman`
   - ไฟล์ใหม่: `src/Shared/Awakening.luau`, `src/Client/AwakeningUI.luau`, `src/Client/AwakeningFX.luau` (ไม่ยัดลง `PowerFX.client.luau` ซึ่งอยู่ที่ 194,221 ไบต์ ใกล้ลิมิต 200KB)

### การตัดสินใจล่าสุดของบอสเรื่อง Awakening (บังคับใช้แล้วใน r2 · `v301`)
- **ใช้เฉพาะสำเนาตัวซ้ำเท่านั้น ห้ามมีค่าเหรียญ/เงินตอนกดปลุก:** ลบ `PREMIUM_ITEM_COST`, `BuyPremiumAwakenItem` และปุ่มซื้อไอเทม 400 เหรียญออกแล้ว (เศษปลุกพลังมาจากสำเนาของตัวที่ A6 แล้วเท่านั้น)
- **Common และ Rare ใช้สำเนาเพิ่มเป็น 2 เท่า:**
  - `Common = { 2, 2, 4, 4, 6, 6 }` (รวม 24 ชิ้น) · `Rare = { 2, 2, 2, 4, 4, 6 }` (รวม 20 ชิ้น)
  - Epic 9 / Legendary 8 / Mythic 7 / Prism 6 คงเดิม
- **HauntedSwordsman (พรีเมียม) ปลุกด้วยสำเนาจากการซื้อ Developer Product ซ้ำได้:**
  - `Awakening.HAUNTED_COPY_PRODUCT_ID = 0` (placeholder — **บอสต้องสร้าง Developer Product ใน Roblox Creator Dashboard แล้วนำ Product ID มาใส่ที่นี่**)
  - `PlayerDataManager.ProcessReceipt` เพิ่ม `Dupes.HauntedSwordsman += 1` แบบ idempotent ตาม `PurchaseId`
  - ใน `AwakeningUI` มีปุ่ม **`"ซื้อเพิ่ม"`** เฉพาะ `HauntedSwordsman`
- **ทุกขั้น A1–A6 ต้องเพิ่มความอลังการของสกิล ไม่ใช่แค่ตัวเลข (Zero-Neon):**
  - ทำตาราง data-driven `AwakeningFX.Tiers` + `LOOKS` ใน `src/Client/AwakeningFX.luau` ให้เวฟถัดไปต่อยอดง่าย
  - A1–A5 เพิ่มเลเยอร์วงแหวน/อนุภาค/ออร่าบนลูกบอล/impact frame ตามลำดับ และ A6 เปลี่ยนโทนสี+ออร่า+ท่าจบ R อลังการ (มีภาพเทียบ `FlameChef R` A0/A3/A6 แล้วที่ `tools/claude_runs/awakening_wave1/awaken_vfx_progression.jpg`)

### สถานะ r2 ที่ยังค้างเล็กน้อย (ใช้เวลาทำต่อสั้นมาก)
- อัปเดตเอกสาร `docs/AWAKENING_DESIGN.md` ให้ตรงกับกติกาใหม่ (Common 24 / Rare 20 + ตารางจำนวนวัน, ลบไอเทม 400 เหรียญ, ใส่ Developer Product `HAUNTED_COPY_PRODUCT_ID`, เพิ่มหัวข้อ `AwakenFX` A1–A6)
- ถ่ายภาพ `awaken_page_mobile.jpg` ใหม่ให้เห็นปุ่ม `"ซื้อเพิ่ม"` (ภาพเดสก์ท็อป `awaken_page_desktop.jpg` อัปเดตแล้ว) และรัน regression test หลัง r2

### ลำดับคิวงานถัดไป
1. **ปิดงาน Awakening Wave 1 r2:** อัปเดต `docs/AWAKENING_DESIGN.md`, ตรวจภาพ A0/A3/A6 ครบทุกตัวในเวฟ 1 + ถ่าย `awaken_page_mobile.jpg` ใหม่ + รัน `regression.py`
2. **ตรวจภาพ FusionPolish หลังแก้:** ถ่ายภาพหลังแก้และทำแผ่นเทียบก่อน/หลังตาม `tools/claude_runs/fusion_review.md` (แก้รอบ 2 เฉพาะคู่ที่ยังต้องเกลา)
3. **Awakening Wave 2 → Wave 5** (`brief_AwakeningWave2..5_r1.txt` — ปรับบรีฟให้ใช้ตาราง `AwakeningFX` และกติกา Common×2/Rare×2 ไม่มีค่าเหรียญด้วย)
4. **งานก่อนเปิดขายจริง:** ใส่ `HAUNTED_COPY_PRODUCT_ID` จริง + Game Pass `HauntedSwordsman`, ปิด `TEST_MODE`, ย้อนเทสต์ทุกตัว, สำรอง `.rbxl`


## 11. อัปเดต 26 ธ.ค. 2026 · Awakening Wave 2 เสร็จ (เพลสเวอร์ชัน `v306`)
- `Awakening.WAVE = 2` · เพิ่ม 7 ตัว: `RubberCaptain`, `TriplePirate`, `SpottedSurgeon`, `CrimsonCaptain`, `CrimsonAvenger`, `FoxRascal`, `CrimsonMoon` (รวม 13/36 ตัว) · `Studio == src/` 90/90 · ยังไม่ Publish ยังไม่ commit
- ค่าอัปเกรดอยู่ใน `Shared/Awakening.luau`, ผลของท่าอยู่ใน `Shared/HeroPowers.luau` + `BreakoutEngine` + `MatchManager`, ภาพทั้งหมดอยู่ใน `Client/AwakeningFX.luau` (ไม่ได้แตะ `PowerFX.client.luau`)
- **R ของ `CrimsonCaptain` แรงขึ้นตั้งแต่ A0:** โบนัสบอส ×1.2 เดิมไม่เคยทำงาน (แนวฟันห่างบอส 18.4 แต่ระยะตรวจ 17) แก้แล้ว ดาเมจบอส A0 497 → 596
- คลื่นดาบข้างของ `CrimsonCaptain` E ต้องคง `Width = 2.6` เพราะ `PowerFX` ใช้ค่านี้จำแนกท่า
- เนตรเพลิงดำของ `CrimsonAvenger` แทบไม่มีผลต่อบล็อกใน LV1 เพราะบล็อกส่วนใหญ่แตกตั้งแต่โดนท่าแรก
- ยังไม่ได้เทสต์: co-op หลายคนจริง, มือถือ/จอย, แมตช์จริง LV2/LV3, หน้าปลุกพลังของ 7 ตัวใหม่
- เทสต์: `aw1_unit.py <Hero...>`, `aw3_match.py <Hero> QER`, `aw_sync_all.py` (เทียบทุกไฟล์ อ่านอย่างเดียว) · ไฟล์ `aw3_patch*.py` / `aw3_fix*.py` เป็นแพตช์ครั้งเดียว ห้ามรันซ้ำ
- ภาพ: `tools/claude_runs/awakening_wave2/` · งานถัดไป: `brief_AwakeningWave3_r1.txt`

## 12. อัปเดต 26 ธ.ค. 2026 ค่ำ · ไม้เพื่อนสีเทา + ของขวัญผู้เล่นใหม่ (เพลสเวอร์ชัน `v352` · ยังไม่ Publish ยังไม่ commit)
- **ไม้ในโหมดทีม** (`Client/MatchExitAndFocus`): ตัดป้าย "▼ คุณ" ออกแล้ว ไม้เพื่อนเป็นสีเทาเฉพาะบนเครื่องเรา ไม้เราสีเดิมกับขอบทองนิ่งๆ เซิร์ฟเวอร์ตั้งสีใหม่หรือสร้างไม้ใหม่ก็ยังเทา และคืนสีเดิมเมื่อออกจากแมตช์
- **ของขวัญ** (`Shared/StarterGift`, `Client/StarterPopup`, `PlayerDataManager`): ให้ครั้งเดียวต่อบัญชี รวมเซฟเก่า ช่องใหม่ในเซฟ: `StarterGiftV1` (ให้แล้ว), `StarterPull` (สุ่มการันตีค้างอยู่), `GiftTickets`
  - สุ่มการันตีผ่าน `Remotes.ClaimStarterPull` (ไม่มีพารามิเตอร์) ได้ Legendary+ ตามสัดส่วนตู้ Standard ไม่รวมตัวเด่นของอีเวนต์และตัวพรีเมียม/ตัวที่ขายเป็นพาส ไม่แตะ pity และไม่ใช้ตัวเป้าหมาย
  - คนที่ยังไม่มีฮีโร่ กดสุ่มฟรีตัวแรกที่ตู้ไหนก็ได้ผลเป็นการสุ่มการันตีนี้
  - ตั๋วฟรี 10 ใบ ใช้เฉพาะสุ่มเดี่ยวตู้ Standard นับ pity ปกติ ใช้ก่อนตั๋ว Hero Pass และใช้ได้ทุกภูมิภาค **ปุ่ม x10 ไม่ใช้ตั๋ว** ส่วนสุ่มอัตโนมัติใช้ตั๋วแต่ไม่ใช้สิทธิ์การันตีของคนที่มีฮีโร่แล้ว
- **ตอน Publish ต้องปิดเซิร์ฟเวอร์เก่าทั้งหมด:** โค้ดเก่าไม่รู้จักช่องใหม่และจะลบทิ้งตอนเซฟ ถ้าผู้เล่นกลับไปเซิร์ฟเวอร์เก่าแล้วเข้าใหม่ จะได้ของขวัญซ้ำ
- **ระวัง:** Studio ต่อ DataStore จริงได้ กด Play เฉยๆ จะโหลดและเขียนเซฟจริงของบัญชีที่ล็อกอิน ให้ใช้ `cs_push.py mock` ก่อน Play และ `cs_push.py restore` ก่อน save ทุกครั้ง
- เทสต์: `cs_unit.py` (ข้อมูล 37 + เงิน/ตั๋วเดิม 45), `cs_play.py fresh|old`, `cs_coop.py` (2 ไคลเอนต์), `cs_solo.py` · `cs_patch.py` ห้ามรันซ้ำ · ภาพ: `tools/claude_runs/coop_starter/`

## 13. อัปเดต 26 ธ.ค. 2026 ดึก · แก้ผมบาง/ผมหลุดในคัตซีน (เพลสเวอร์ชัน `v359` · ยังไม่ Publish ยังไม่ commit)
- **ผมบางมุมบน:** ไม่ใช่หนังหัวโผล่ แต่ผมใช้เท็กซ์เจอร์ atlas รวมกับชิ้นอื่น พอมองไกล mip ย่อเอาสีทั้ง atlas มาเฉลี่ยเป็นสีเทา แก้โดยทำเท็กซ์เจอร์เฉพาะผม (เมชและ UV เดิม) ใส่ `TextureID` ใหม่ 28 ชิ้นใน `ReplicatedStorage.Kit` เลขอยู่ใน `tools/claude_runs/hf_ids.json`
  - **ทำฮีโร่ใหม่:** พื้นที่ว่างใน atlas ของผมต้องถมด้วยสีผม ไม่งั้นอาการเดิมกลับมา (`hf_tex.py`; ของ AntiMagicBoy ถมด้วยสีดำล้วนแยกต่างหาก อย่ารัน `hf_tex.py` แล้วอัปทับ)
  - ผมของ FrostfireProdigy ทั้งสองข้างเปิด `DoubleSided` · ถอด `hairLift/hairScale` ของ FlameChef, GreenHeir, GoldenChampion, FrostfireProdigy · ปรับของ RubberCaptain · แก้สี cap ของ PinkBrawler
  - ของเดิมสำรองที่ `ServerStorage["Backup_2026-12-26_HairFix"]`
- **คัตซีน R:** SilverAssassin (`bristle` ยืดผมจากกลางก้อนจนลอย → ยืดจากแนวไรผม; ท่า E ใช้ฟังก์ชันเดียวกัน) และ StarDelinquent (ตราดาวไม่หมุนตามหมวก + ฟิลด์ `badge` ใน `OrbHero`)
- **บั๊กที่เจอแต่ยังไม่แก้ (นอกขอบเขต):** ถ้าลูกบอลของ PolearmFighter ถูกทำลายกลางคัตซีน ตัวเก็บกวาดใน `AnimeScenesPolearmFighter.luau` (`rig.model.Parent = FX.Folder`) จะ error แล้ว `SkillShow.Active` ค้าง คัตซีนถัดไปในเครื่องนั้นไม่เล่นจนกว่าจะเข้าเกมใหม่
- เครื่องมือ: `hf_scene.py <tag> start|stop|<Hero...>` เล่น R ด้วยสโตร์จำลอง (จบแล้วต้อง `stop` ก่อน save) · ภาพ: `tools/claude_runs/hairfix_sheets/`

## 14. อัปเดต 26 ธ.ค. 2026 ดึก · โหมดทีม: เทาจางเฉพาะไม้กับตัวผู้เล่นของเพื่อน (เพลสเวอร์ชัน `v363` · ยังไม่ Publish ยังไม่ commit)
- **กติกาจากบอส (รอบ 2):** ไม้และตัวผู้เล่นที่ยืนบนไม้ของเพื่อนเป็นสีเทาจาง ส่วน **ลูกบอลฮีโร่ ออร่า หาง แสง โคลน ป้ายชื่อ และเอฟเฟกต์สกิลของเพื่อนต้องสีเต็ม** อย่าทาเทาอีก (รอบ 1 `60a8a84`/`v362` เคยทำแล้วบอสไม่ชอบ เพราะความสวยของสกิลหายไป)
- `BallView`, `PowerFX`, `VFXController`, `AwakeningFX` กลับเป็นเหมือน `610b996` ทุกตัวอักษร
- `Client/MateGrey` เหลือเฉพาะส่วนทาเทา/คืนสี ใช้โดย `MatchExitAndFocus` ที่เดียว ความจางของตัวผู้เล่นปรับที่ `FADE` (0.4) ของไม้ปรับที่ `MATE_FADE` (0.3)
- ตัวผู้เล่นได้สีจริงคืนระหว่างคัตซีน (`MateGrey.On()`) และเมื่อออกจากแมตช์
- เทสต์: `cg2_coop.py` (2 ไคลเอนต์), `cg2_solo.py` · ภาพ: `tools/claude_runs/coop_grey2/` · `cg_coop.py` เป็นของรอบ 1 จะไม่ผ่านกับกติกาใหม่ และ `cg_patch.py` ห้ามรันซ้ำ
