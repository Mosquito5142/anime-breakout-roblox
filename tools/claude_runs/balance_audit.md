# Anime Breakout — 36-Hero Anti-Immortality & Skill-Loop Exploit Audit

**Scope:** Read-only audit of all 36 heroes (108 skills + Awakening A1–A6) across:
- `src/Server/BreakoutEngine.luau`
- `src/Shared/HeroPowers.luau`
- `src/Shared/Roster.luau`
- `src/Shared/Awakening.luau`

---

## 1. Critical Engine-Level Loopholes & Partial-Fix Bugs

### E1. `RubberCaptain` Q Permanently Bricks Energy & R (`ball.blinkAt` Leak) — **BUG**
- **Where:** `BreakoutEngine.luau:421-440` (`ClearBallTransform`), `BreakoutEngine.luau:863` (`IsInActiveSkillForm`), `HeroPowers.luau:500` (`StretchPunchChain`).
- **Root Cause:** `IsInActiveSkillForm` checks `or b.blinkAt ~= nil`, but `ClearBallTransform` **never clears** `ball.blinkAt` (nor `blinkTo`, `blinkRound`, `homingUntil`, `homingBolt`, `wire`, `orbitLoop`, `twinBlades`).
- **Impact:** After `RubberCaptain` casts Q once, `IsInActiveSkillForm` returns `true` **forever** until the ball dies — permanently blocking energy gain from blocks/boss and permanently locking out R!
- **Fix:** In `ClearBallTransform`, explicitly nil out `blinkAt`, `blinkTo`, `blinkRound`, `homingUntil`, `homingBolt`, `wire`, `orbitLoop`, `twinBlades`, `strikeHold`.

### E2. `_formEndCd` & `IsInActiveSkillForm` Only Block `R` — Q/E Spam Bypass + Accidental Non-Form R Lock
- **Where:** `BreakoutEngine.luau:1098-1100` (`TriggerUltimate`), `BreakoutEngine.luau:430-433` (`ClearBallTransform`).
- **Root Cause:**
  1. `TriggerUltimate` only checks `_formEndCd` and `IsInActiveSkillForm` when `skill.Key == "R"`. Players can recast **Q or E** *during* an active form or 0.01s *after* a form ends — looping Q-forms/E-forms forever (`ActiveForm% > 70%`).
  2. Conversely, `ClearBallTransform` unconditionally sets `_formEndCd = now + 2.5` even when `ball.transformBehavior == nil`, and is called inside `PlayScene`, `QuickCast`, and `BeginTransform` — accidentally locking R for 2.5s after plain non-form Q/E casts.
- **Fix:**
  1. Only set `_formEndCd` inside `ClearBallTransform` when a real form/control state was active (`wasActive`) and NOT when called from `BeginTransform` (pass `endingForm: boolean?`).
  2. In `TriggerUltimate`, block **Q, E, and R** while `IsInActiveSkillForm(player)` is true (except `CastWhileStunned` cleanses when actually stunned), and enforce `_formEndCd` (`2.5s`) on **Q/E/R** (or at minimum on all form/control/save skills).

### E3. Blanket Boss-Homing (`homing = 2.5`) Levitates 11 Cheap Q-Forms & 4 E-Forms Above the Paddle
- **Where:** `BreakoutEngine.luau:1572-1577`, `HeroPowers.luau:3514-3516` (`ball.transformUntil += 1`).
- **Root Cause:** Line 1577 falls back to `or ball.transformBehavior and 2.5` for **every** transformed ball, and `BeginStrike` adds `+1s` to every `transformUntil`. With `steerAt = now + 0.4`, `homing = 2.5` flips `vz` back upward around `Z = -5..+5` — the ball **never reaches the paddle (`Z = 34`)** for 5.5–7.5s!
- **Affected cheap Q/E skills (cost 35–55):** `TriplePirate` Q (`homing=11`, 6s) & E (`homing=4`, 5.5s), `MaskedNinja` Q (`homing=11`, 6s), `PinkBrawler` Q (7–7.5s!), `WallBreaker` Q (6–6.5s), `SilverAssassin` Q (6–6.5s) & E (5.5–6s), `OrangeFighter` Q (6–6.5s), `CheckeredBlade` Q (6–6.5s), `AntiMagicBoy` Q (6–6.5s), `SpinningCaptain` E (6–6.5s), `RubberCaptain` E (6–6.5s), `PolearmFighter` Q (3.5–4s), `SpikyAngler` Q (3–3.5s), plus `GoldenDancer` R (6–6.5s) & `WindProdigy` R (5–5.5s).
- **Fix:**
  1. Remove the blanket `or ball.transformBehavior and 2.5` fallback! Only keep homing on explicit chase/cyclone forms (`BandanaDashSlash`, `SwordTornado`, `PhantomNineBlades`, `StretchPunchChain`), and tone `BandanaDashSlash` homing from `11 -> 3.5` (and trim Q form durations from `5s -> 3.5–4.0s`, removing the hidden `+1s` in `BeginStrike` or capping it at `+0.4s`).
  2. Normal ball-empowerment buffs (`DelayedEchoPunch`, `AssassinsClaw`, `LightningReflex`, `ArmorBreakingBlackBlade`, `CrimsonPowerSurge`, `RipplingWaterSlash`, `LightningGiantForm`, `InflatedGiantForm`, `ThreeSectionStaff`, `FistGameRock`, `DanceOfLight`, `GaleArrowDive`) should bounce normally and require real paddle catches!

### E4. 16 Direct `DamageBlock` Call Sites Bypass `_inSkillDamage` (100% Energy Instead of 20–30%)
- **Where:** Only `HeroPowers.luau:hit()` (lines 101–104) wraps `DamageBlock` with `_inSkillDamage = true`. All of these bypass it:
  - **Base Q/E/R skills (huge energy loops!):**
    1. `HeroPowers.luau:967` — `CrimsonMoon` Q (`GreatFireWave`) direct lane hits -> **100% energy** (35-cost Q refunds 35–60+ energy!).
    2. `HeroPowers.luau:936` — `CrimsonMoon` Q (`stepMoonFire`) burning spread ticks -> **100% energy**.
    3. `BreakoutEngine.luau:1345` — `BlindfoldMage` Q (`StepSingularities` / `AzureVortex`) -> **100% energy** on up to 16–18 radius of pulled blocks (35-cost Q refunds 50–80+ energy!).
    4. `BreakoutEngine.luau:1409` — `TriplePirate` E (`StepBallTransformAura` / `SwordTornado`) -> bypasses `_inSkillDamage` (100% energy to teammate if `lastHitBy ~= owner` in co-op).
    5. `BreakoutEngine.luau:1047` — `RubberCaptain` E (`TriggerBalloonShockwave`) -> bypasses `_inSkillDamage` (co-op `lastHitBy` leak).
    6. `HeroPowers.luau:3564` — `StepStrike` (99-dmg lane wipe on every skill's strike; currently blocked for `s.player` via `b.strike ~= nil`, but should still set `_inSkillDamage = true`).
  - **Awakening A6 procs (all fire post-skill/post-form for 100% energy!):**
    7. `HeroPowers.luau:90` — `BlastHothead` A6 `chainBurst` (called on line 106 *after* `_inSkillDamage` was restored to `prev`!).
    8. `HeroPowers.luau:383` — `aftermath` (`TriplePirate` A6, `CrimsonMoon` A6, `CurseTyrant` A6).
    9. `HeroPowers.luau:566` — `BlindfoldMage` A6 `limitless`.
    10. `HeroPowers.luau:680` — `BlazingBrother` A6 `SecondSun`.
    11. `HeroPowers.luau:1336` — `FrostfireProdigy` A6 `frostBurst`.
    12. `HeroPowers.luau:1541` — `segment` (`OrangeReaper` A6 `TwinCrescents`, `GoldenDancer` A6 `LightCross`).
    13. `HeroPowers.luau:2676` — `SleepyThunder` A6 `Thunderbolts`.
    14. `HeroPowers.luau:3840` — `ShadowSovereign` A6 `shadowBurst`.
    15. `HeroPowers.luau:3858` — `FlameChef` A6 `_awBurning`.
    16. `HeroPowers.luau:4109, 4139, 4473` — `SilverAssassin` A6 `AssassinBolt`, `SpinningCaptain` A6 `twinBlades`, `PolearmFighter` A6 `WallBlades` (delayed 0.2s can land after form ends!).
- **Fix:** Add a small helper in `HeroPowers.luau` (`skillDamage(e, block, dmg, pl, fromBomb)`) that wraps `e:DamageBlock` with `_inSkillDamage = true`, use it for all 14 `HeroPowers` sites, and wrap `StepSingularities`, `StepBallTransformAura`, and `TriggerBalloonShockwave` in `BreakoutEngine.luau`. Also tune `_inSkillDamage` scale to `0.25–0.30` and apply the same scale to `AddTeamGauge` (currently unscaled, feeding F-Fusion loops!).

### E5. Direct `pState.energy +=` Mutations Bypass `AddEnergy` & `IsInActiveSkillForm`
- **Where:**
  - `HeroPowers.luau:1251` (`GoldenChampion` A6 `AllOutFinalPunch` `+15` energy)
  - `HeroPowers.luau:2080` (`SpottedSurgeon` A6 `TryAutoHeal` `+20` energy)
  - `HeroPowers.luau:2123, 2155` (`SpottedSurgeon` Q `PositionSwap` calls `AddEnergy(player, 10/14)` before `strike` is set -> net Q cost drops to `25/21`!)
  - *(Note outside scope: `FusionSpecials.luau:183, 501, 824` also directly mutate `pState.energy`.)*
- **Fix:** Route `GoldenChampion` A6 and `SpottedSurgeon` A6 through `AddEnergy` (respecting active forms / scaled or capped), and reduce/remove `PositionSwap`'s self-energy refund (keep refund only for rescuing a *teammate's* ball, or reduce to `0` self / `5` ally).

### E6. Universal Falling-Ball Rescue via `BeginStrike` on Any Q/E/R
- **Where:** `BreakoutEngine.luau:1309-1313` + `HeroPowers.luau:3500-3577`.
- **Root Cause:** In Solo mode, pressing ANY 35-energy Q when the ball is at `Z = 35..39.5` (already past the paddle at `Z = 34`!) freezes the ball in place and `BeginStrike` rockets it straight up to the boss at `62` studs/s.
- **Fix:** In `TriggerUltimate`, disallow casting non-rescue skills when `primaryBall.z > GameConfig.PADDLE_Z + 1.0 and primaryBall.vz > 0` (allow `PositionSwap` explicitly as a rescue skill under its cooldown).

---

## 2. Hero-Specific Immortality & Loop Loopholes (High Priority)

| Hero | Skill(s) | Loophole / Exploit Mechanism | Recommended Fix |
|---|---|---|---|
| **StarDelinquent** (Epic) | **R** `FrozenMoment` | Stops boss & all projectiles for 3.0–3.5s + 99-dmg piercing (`_timeStopPierceUntil`), **NOT in `IsInActiveSkillForm`**! Ball pierces blocks at 100% energy + hits boss every 0.3s -> refills 80–100 energy *during* Time Stop -> **infinite Time Stop loop**. | Add `self:IsTimeStopped()` (or `_timeStopPierceUntil > now`) check to `AddEnergy` (0–10% energy gain during Time Stop) + add `15s` `_skillCd` on `FrozenMoment` + set `_formEndCd` when Time Stop ends. |
| **GoldenNightLord** (Rare) | **R** `StoppedTimeRoadRoller` | Same: freezes boss & projectiles for 2.5–3.0s (`_timeStopUntil`), **NOT in `IsInActiveSkillForm`**! Ball farms 100% energy safely during Time Stop with no CD. | Same Time Stop energy gate (`IsTimeStopped()` -> 0–10% energy) + `15s` `_skillCd` on `StoppedTimeRoadRoller`. |
| **SpottedSurgeon** (Prism) | **Q** `PositionSwap`, **E** `PiercingZone`, **R** `LevitatingSlashZone` | **Triple synergy loop:** (1) E (8.5–9.5s) & R (6s) dome is **NOT in `IsInActiveSkillForm`**, keeps ball pinballing into boss 4–5 times without dropping, AND grants **+30% bonus energy** (`1.3x` on blocks & boss hits!). (2) Q (cost 35, refunds 10–14 -> net 21–25, 10s CD) cleanses + gives 2–2.5s full boss attack immunity (`Spared` ignores all attacks!) + warps ball right back inside the dome (`Z=-23`), resetting pinball bounces! (3) Auto-heals +1 Heart (+20 energy & 3s immunity at A6). | (1) Remove `+30%` dome energy bonus (set to `1.0x`, or `0.5x` during pinball rebounds) and reduce dome pinball bounces `4->2` (A4 `5->3`). (2) Add `14s` `_skillCd` on `PiercingZone` and raise `PositionSwap` CD `10s -> 14s`, removing caster self-refund. (3) Route A6 `HealEnergy` through `AddEnergy`. |
| **HauntedSwordsman** (Prism) | **Q** `MimicCopy`, **E** `SwordDomain` | **Massive AFK loop:** E lasts 20–25s with **no CD** and spawns 4–8 (up to 10–14) swords. Touching a sword casts a **free Q/E** at 100% power without paying energy, without `_skillCd`, and without checking `IsInActiveSkillForm`! In Solo, `PlayCopied` triggers full cutscenes (freezing boss + free `BeginStrike` rescue) 4–8 times per E! `swordPool` also still includes `PositionSwap`, `TailwindRescue`, `SpiralVoidPull`, `BlinkStep`, `LightningGiantForm`. | (1) Add `22s` `_skillCd` on `SwordDomain`. (2) Exclude rescue/save/teleport skills (`PositionSwap`, `TailwindRescue`, `SpiralVoidPull`, `BlinkStep`, `LightningGiantForm`) from `swordPool` (or apply `_skillCd` on mimic). (3) Require `not e:IsInActiveSkillForm(pl)` in `stepDomain` before popping queued swords. (4) In Solo, execute sword-triggered copies via non-freezing quick-cast (keep cutscenes for Q `MimicCopy` only) and mark sword-copied skill energy at `0.25x` (`_inSkillDamage`). |
| **MaskedNinja** (Epic) | **Q** `LightningBladeDash`, **E** `SpiralVoidPull` | Q maps to `BandanaDashSlash` (`homing=11` + snap-to-boss on every hit for 6–6.5s, 35 energy; A6 adds free post-form warp strike). E sets a **20s** warp net on only a **12s** CD — allowing near-100% uptime safety net! | Reduce `BandanaDashSlash` homing (`11 -> 3.5`), Q duration `5->3.5s`, add `6s` Q CD. Raise `SpiralVoidPull` CD `12s -> 22s` (or cut net duration `20s -> 10s` with `18s` CD). |
| **WindProdigy** (Common) | **Q** `ToweringTornado`, **E** `TailwindRescue`, **R** `GaleArrowDive` | E sets a **20–24s** safety curtain (2 saves at A4, cost 68 at A5) on only a **12s** CD -> permanent drop immunity! Q holds ball in air for 1.2s + `BeginStrike` (no CD). R has 5–5.5s `homing=2.5`. | Raise `TailwindRescue` CD `12s -> 22s` (or cut duration `20s -> 10s` with `18s` CD). Add `6s` CD on Q `ToweringTornado`. Remove blanket `homing=2.5` from R `GaleArrowDive`. |
| **TriplePirate** (Legendary) | **Q**, **E**, **R** | All 3 skills are levitating forms (`homing` 11 / 4 / 4, 5.5–6.5s each); no `_formEndCd` on Q/E -> infinite Q/E/R form cycling. | Apply `_formEndCd` (2.5s) to Q/E/R + add `6s` CD on Q/E, cut Q homing `11 -> 3.5` and Q duration `5 -> 3.5s`. Fix `StepBallTransformAura` `_inSkillDamage` + A6 `aftermath`. |
| **SpinningCaptain** (Epic) | **Q**, **E**, **R** | Q (`wire`, 1.2–1.6s) + `BeginStrike`, E (`homing=2.5` + wall-bounce homing, 6–6.5s), R (`homingUntil` every 0.6s, 5.5–6s) all keep ball above paddle; Q/E have no `_formEndCd` or CD. | Apply `_formEndCd` to Q/E/R + `6s` CD on Q & E; remove blanket `homing=2.5` on E (keep wall-bounce aim only); wrap A6 `twinBlades` in `_inSkillDamage`. |
| **SilverAssassin** (Rare) | **Q**, **E**, **R** | All 3 skills call `transform` (6–6.5s / 5.5–6s / 5–5.5s) and inherit `homing=2.5` (+ R `homingUntil` every 0.35s). | Remove blanket `homing=2.5` on Q & E (they are melee cleave & sharp-bounce buffs, not homing forms!); apply `_formEndCd` to Q/E/R; wrap A6 `AssassinBolt` in `_inSkillDamage`. |
| **CheckeredBlade** (Epic) | **Q** `RipplingWaterSlash`, **R** `FigureEightFlameWyrm` | Q inherits 6–6.5s `homing=2.5` with no CD. R (`figure8`) locks ball on fixed path for 5.5–6s (already in `IsInActiveSkillForm`). | Remove blanket `homing=2.5` from Q (keep wave wiggle only) + apply `_formEndCd` to Q/E/R. |
| **WallBreaker** (Epic) | **Q** `LightningGiantForm` | Teleports ball directly to boss + 6–6.5s `homing=2.5` for 35 energy with no CD! | Remove blanket `homing=2.5` from Q + add `7s` CD (or only enlarge ball in-place without boss teleport). |
| **PinkBrawler** (Common) | **Q** `DelayedEchoPunch` | 7.0–7.5s `homing=2.5` for 35 energy with no CD! | Remove blanket `homing=2.5` from Q (pure echo-punch buff) + apply `_formEndCd`. |
| **OrangeFighter** (Mythic) | **Q** `CrimsonPowerSurge`, **E** `BlinkStep` | Q has 6–6.5s `homing=2.5` (35 energy). E teleports ball straight to boss + double-strikes with `BeginStrike` (no CD). | Remove blanket `homing=2.5` from Q; add `7s` CD on `BlinkStep` and skip redundant `BeginStrike` after `BlinkStep`. |
| **OrangeReaper** (Legendary) | **E** `TripleBlinkDash`, **R** A6 | E holds & blinks ball 3–4 times straight up to boss + `BeginStrike` (no CD). R A6 `segment` bypasses `_inSkillDamage`. | Add `7s` CD on `TripleBlinkDash`; wrap `segment` in `_inSkillDamage`. |
| **SleepyThunder** (Rare) | **Q**, **E**, **R** `ThunderWyrmZigzag` | R bounces off invisible floor `PADDLE_Z - 4` (already in `IsInActiveSkillForm`); Q/E teleport upward with no CD; Q A6 `Thunderbolts` bypasses `_inSkillDamage`. | Apply `_formEndCd` to Q/E/R; add `6s` CD on E `SixfoldLightningDash`; wrap A6 `Thunderbolts` in `_inSkillDamage`. |
| **PolearmFighter** (Common) | **Q**, **R** `RicochetBladeDance` | Q inherits `homing=2.5`; R keeps ball locked around boss for 6–6.5s (already in `IsInActiveSkillForm`); A6 `WallBlades` bypasses `_inSkillDamage`. | Remove blanket `homing=2.5` on Q; apply `_formEndCd` to Q/E/R; wrap A6 `WallBlades` in `_inSkillDamage`. |
| **ShadowSovereign** (Legendary) | **E** `RiseShadows`, **R** A6 | `addWalker` has **no cap** — spamming E stacks unlimited simultaneous shadow soldiers! A6 `shadowBurst` bypasses `_inSkillDamage`. | Cap/replace `"seek"` walkers per caster (max 3, or 4 at A2) + `8s` CD on E; wrap `shadowBurst` in `_inSkillDamage`. |
| **CrimsonMoon** (Legendary) | **Q** `GreatFireWave`, **R** A6 | Q (`HeroPowers.luau:967`) & `stepMoonFire` (`936`) + A6 `aftermath` (`383`) all bypass `_inSkillDamage` -> **100% energy spam loop**. | Wrap all 3 in `_inSkillDamage = true`. |
| **BlindfoldMage** (Mythic) | **Q** `AzureVortex`, **E** A6 | `StepSingularities` (`BreakoutEngine.luau:1345`) + A6 `limitless` (`566`) bypass `_inSkillDamage` -> **100% energy spam loop**. | Wrap `StepSingularities` and `limitless` in `_inSkillDamage = true`. |
| **GoldenDancer** (Common) | **R** `DanceOfLight` | Inherits 6–6.5s `homing=2.5`; A6 `LightCross` (`segment`) bypasses `_inSkillDamage`. | Remove blanket `homing=2.5` from R; wrap `segment` in `_inSkillDamage`. |
| **AntiMagicBoy** (Rare) | **Q** `ArmorBreakingBlackBlade` | Inherits 6–6.5s `homing=2.5` for 35 energy. | Remove blanket `homing=2.5` from Q. |
| **SpikyAngler** (Rare) | **Q** `FistGameRock` | Inherits 3–3.5s `homing=2.5` for 35 energy. | Remove blanket `homing=2.5` from Q. |
| **RubberCaptain** (Mythic) | **Q**, **E**, **R** | **Q `blinkAt` leak permanently bricks hero** (see E1); E inherits 6–6.5s `homing=2.5` + `TriggerBalloonShockwave` co-op `_inSkillDamage` bypass. | Fix `ClearBallTransform` (`blinkAt = nil`), remove blanket `homing=2.5` from E, wrap `TriggerBalloonShockwave` in `_inSkillDamage`, apply `_formEndCd` to Q/E/R. |

---

## 3. Clean Heroes (No Base Immortality Loops; A6 `_inSkillDamage` Notes Only)

The remaining 13 heroes have no base-kit zero-risk/AFK loops (aside from universal E6 `BeginStrike` rescue and the A6 `_inSkillDamage` bypasses noted in E4/E5):
- **Clean base + A6 `_inSkillDamage` / direct energy fix needed (6):**
  `FlameChef` (A6 `_awBurning`), `BlazingBrother` (A6 `SecondSun`), `CurseTyrant` (A6 `aftermath`), `BlastHothead` (A6 `chainBurst`), `FrostfireProdigy` (A6 `frostBurst`), `GoldenChampion` (A6 direct `pState.energy += 15`).
- **Completely clean base & A6 (7):**
  `CrimsonAvenger`, `FoxRascal`, `ShadowSummoner`, `GreenHeir` (A6 3s form cleaned once blanket `homing=2.5` is removed), `CrimsonCaptain`, `RoyalPrince`, `SnowMaiden`.

---

## 4. Prioritized Fix Checklist for `@balance-tuner`

1. **`BreakoutEngine.luau` — `ClearBallTransform`:**
   - Clear `blinkAt`, `blinkTo`, `blinkRound`, `homingUntil`, `homingBolt`, `wire`, `orbitLoop`, `twinBlades`, `strikeHold`.
   - Only set `_formEndCd = now + 2.5` when actually ending an active form (not when clearing a normal ball before a cast!).
2. **`BreakoutEngine.luau` — `TriggerUltimate`:**
   - Block **Q, E, and R** while `IsInActiveSkillForm(player)` is true (except `CastWhileStunned` when stunned) and while `(pState._formEndCd or 0) > now` (for form/control skills or globally).
   - Block non-rescue casts when `primaryBall.z > GameConfig.PADDLE_Z + 1.0 and primaryBall.vz > 0`.
   - Expand `_skillCd`: `PositionSwap` 14s, `PiercingZone` 14s, `TailwindRescue` 22s, `SpiralVoidPull` 22s, `FrozenMoment` 15s, `StoppedTimeRoadRoller` 15s, `SwordDomain` 22s, `RiseShadows` 8s, `BlinkStep`/`TripleBlinkDash`/`LightningGiantForm`/`CableHookLaunch`/`ToweringTornado`/`SixfoldLightningDash` 6–7s, Q/E forms 6s.
3. **`BreakoutEngine.luau` — `Step` (Homing), `AddEnergy`, `AddTeamGauge`, `StepSingularities`, `StepBallTransformAura`, `TriggerBalloonShockwave`:**
   - Remove blanket `or ball.transformBehavior and 2.5`! Keep homing only on `BandanaDashSlash` (lower `11 -> 3.5`), `SwordTornado` (`4 -> 2.5`), `PhantomNineBlades` (`4 -> 2.5`), `StretchPunchChain`.
   - In `AddEnergy`: also block/cap to `0–10%` during `self:IsTimeStopped()` (for all players) and when a ball is inside a `SurgeonDome` pinball bounce; tune `_inSkillDamage` scale to `0.25–0.30` and apply it to `AddTeamGauge` too.
   - Wrap `StepSingularities`, `StepBallTransformAura`, and `TriggerBalloonShockwave` with `_inSkillDamage = true` (prevents `BlindfoldMage` Q 100% energy loop + co-op `lastHitBy` leaks).
4. **`HeroPowers.luau` — Unified `_inSkillDamage`, Direct Energy & Kit Caps:**
   - Wrap all 14 direct `e:DamageBlock(...)` calls (`GreatFireWave`, `stepMoonFire`, `StepStrike`, `chainBurst`, `aftermath`, `limitless`, `SecondSun`, `frostBurst`, `segment`, `Thunderbolts`, `shadowBurst`, `_awBurning`, `AssassinBolt`, `twinBlades`, `WallBlades`) with `_inSkillDamage = true`.
   - Replace direct `pState.energy +=` (`GoldenChampion` A6, `SpottedSurgeon` A6) with `AddEnergy`; remove `PositionSwap` caster self-refund.
   - `SpottedSurgeon`: dome bounces `4 -> 2` (A4 `5 -> 3`), remove `+30%` dome energy multiplier (`1.3 -> 1.0`).
   - `HauntedSwordsman`: exclude save/teleport skills from `swordPool`, check `not e:IsInActiveSkillForm(pl)` in `stepDomain`, avoid Solo cutscene-freeze spam on sword-triggered copies.
   - `ShadowSovereign`: replace/cap `"seek"` walkers per caster (max 3 / A2: 4).
   - `HeroPowers.BeginStrike`: remove `ball.transformUntil += 1` (or reduce to `+0.35s`) and skip redundant `BeginStrike` after `BlinkStep`.
