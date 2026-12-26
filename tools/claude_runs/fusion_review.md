# Director Critique — Anime Breakout Fusion Cutscenes (All 30 Pairs)

Reviewed against `docs/FUSION_DESIGN.md` via:
1. Live Studio video captures & contact sheets of the 4 signature pairs (`NineSwordFist`, `FoxSpiritArrow`, `DomainClash`, `DoubleSmash`).
2. Full quantitative camera/shake/flash/Zero-Neon audit across all 30 scenes (`FusionShow.luau` + `FusionShowW2..W6.luau`).

## Systemic Issues Across All 30 Fusions
1. **Excessive Camera Shake (`Shake >= 2.0` up to `3.0`)**:
   - `TwinLegend` (max 3.0), `BlackBladeGale` (2.8), `FoxSpiritArrow` (2.6), `DoubleSmash` (2.4), `TwinCaptains` (2.4), `FlashFreeze` (2.4), `CrimsonMoonfall` (7 shakes, max 2.2), `ColossusSpin` (6 shakes, max 2.2), plus `RedDiagnosis`, `PerfectLesson`, `GaleBlast`, `WishBeam`, `BlueFlameFeast`, `RingCovenant`, `RicochetCross`, `ThunderWaterWyrm` (2.0–2.2).
   - **Fix:** Cap buildup rumble at `0.3–0.6` and major impact shakes at `0.9–1.35` max. Consolidate noisy multi-shake scenes (`CrimsonMoonfall`, `ColossusSpin`) into 3–4 intentional beats.
2. **Zero-Neon Violation in Wave 1 (`FusionShow.luau`)**:
   - `FusionShowW2..W6.luau` wrap scenes in `painted()` to strip `Enum.Material.Neon`, but `FusionShow.luau` (the 4 original signature pairs) does NOT — causing neon-glowing floor rings, glowing stretched arms, and blinding bloom whiteouts.
   - **Fix:** Apply `painted()` Zero-Neon wrapping to all scenes in `FusionShow.luau`.
3. **Missing Impact Punch / Hit-Stop on 9 Fusions**:
   - `NineSwordFist`, `FoxSpiritArrow`, `DoubleSmash`, `GoldenPressure`, `CrimsonMoonfall`, `ShadowLegion`, `GoldenEclipse`, `FlameWheel`, `ShadowLightDuet` lack a crisp hit-stop + readable impact frame/ring.
   - **Fix:** Add `CameraRig.Hit(0.9..1.1)` + crisp cel-shaded impact burst (no full-screen whiteout that hides the boss).

## Signature Pair Critiques (from Live Captures)
- **NineSwordFist (RubberCaptain + TriplePirate):**
  - *Good:* Iconic concept (slingshot into 9-sword spiral).
  - *Issues:* Dark hero faces in buildup; wide/loose mid & climax framing crops RubberCaptain at bottom-right and makes TriplePirate tiny; stark white Neon stretched arm; pale-mint full-screen whiteout washes out boss on impact; 0 hit-stop.
  - *Fix:* Apply `painted()`, tighten mid/climax framing to keep both heroes & boss readable, cel-shade the stretched arm with wind rings, replace whiteout with `CameraRig.Hit(1.0)` + emerald/gold cross-slash shockwave.
- **FoxSpiritArrow (FoxRascal + CrimsonAvenger):**
  - *Good:* Purple ribcage + golden fox aura contrast.
  - *Issues:* Buildup camera is behind their dark backs (boss hidden, unreadable); giant yellow fox head is half-cropped off right edge in climax and arrow aims sideways instead of toward the boss; stray translucent sphere clips left edge of lens on impact; maxShake 2.6; 0 impact flash.
  - *Fix:* Move buildup camera to 3/4 hero front-side angle; frame fox head + bow cleanly inside viewport aiming down-street at the boss; remove lens-clipping sphere; add crisp `CameraRig.Hit(1.0)` + orange/violet impact burst; cap shake <= 1.25.
- **DomainClash (BlindfoldMage + CurseTyrant):**
  - *Good:* Split-screen Void Sun vs Crimson Shrine mid shot is awesome and super readable!
  - *Issues:* Buildup camera is slightly low behind foreground blocks; climax/impact are two plain flat spheres that block the boss with weak collision spectacle; lacks `painted()`.
  - *Fix:* Keep the mid split-screen! Lift buildup camera slightly; add layered cel-shaded energy rings, space-rift arcs, brief high-contrast `FX.ImpactFrame`, and concentric domain-shatter burst around the boss; apply `painted()`.
- **DoubleSmash (GreenHeir + GoldenChampion):**
  - *Good:* Side-by-side duo punch energy.
  - *Issues:* Neon floor rings and blinding whiteout on impact; GreenHeir's face/hair too dark in buildup; maxShake 2.4; needs clearer anticipation wind-up before twin lunge.
  - *Fix:* Apply `painted()`, brighten buildup key light, add crisp pullback anticipation + FOV tighten before lunge, replace whiteout with `CameraRig.Hit(1.1)` + twin green/gold shockwave rings, cap shake <= 1.3.

## Final Sign-off (Post-FusionPolish Verification)

Verified against live contact sheets (`fusionpolish_w1b`, `fusionpolish_w26`, compared against `fusionpolish_before`), runtime telemetry (`fusionpolish_final_a/b/c`, `fusionpolish_w1b`, `fusionpolish_w26`; note `fusionpolish_final_d` was empty), and static audit of all 6 `src/Client/FusionShow*.luau` files.

### Signature Pair Sign-off
- **NineSwordFist:** **PASS** — `painted()` eliminated Neon (2068 -> 0) and floor glow; hero faces bright and readable; tightened mid/climax framing keeps RubberCaptain, TriplePirate's 9-sword spiral, and the boss cleanly in frame; stretched arm cel-shaded with wind rings; mint whiteout replaced by crisp emerald/gold X cross-slash + `CameraRig.Hit` (2 hits, maxShake 1.20).
- **FoxSpiritArrow:** **PASS** — Buildup camera moved to 3/4 hero front-side angle (both heroes + spirits readable); golden fox head and giant violet bow framed cleanly inside viewport aiming down-street at the boss; lens-clipping sphere removed; orange/violet X impact burst + `CameraRig.Hit` (1 hit, maxShake 1.20, neon 0).
- **DomainClash:** **PASS** — Preserved crisp split-screen Void Sun vs Crimson Shrine; lifted buildup/convergence framing with layered spiky cel-shaded domain rings; added high-contrast `FX.ImpactFrame` (`t=4.18`) and concentric violet/crimson domain-shatter X-burst around the boss (`CameraRig.Hit` 2 hits, maxShake 1.20, neon 0).
- **DoubleSmash:** **PASS** — Neon floor rings and whiteout removed (`neon = 0`); bright, clear side-by-side wind-up with cel-shaded green/gold anticipation arcs; concentric green/gold shockwave rings during twin lunge; crisp X shockwave + `CameraRig.Hit` (1 hit, maxShake 1.20).

### Systemic Audit Results (All 6 `src/Client/FusionShow*.luau` + 25 Runtime-Verified Scenes)
1. **Camera Shake Cap (`<= 1.35`):** **PASS** — Static maxShake across W1–W6 is `1.20 / 1.30 / 1.30 / 1.30 / 1.35 / 1.25` (0 calls > 1.35). All 25 runtime-verified scenes stayed `<= 1.35`. Multi-shake scenes consolidated (`CrimsonMoonfall`: 7 -> 4 shakes, max 1.25; `ColossusSpin`: 6 -> 2 shakes, max 1.25).
2. **Zero-Neon (`painted()` across W1–W6):** **PASS** — `painted()` is defined and applied across Wave 1 (`FusionShow.luau`) and W2–W6; 0 unstripped `Enum.Material.Neon` assignments; `neon = 0` across all 25/25 runtime-verified scenes (down from `2068` on `NineSwordFist` pre-polish).
3. **Impact Punch / Hit-Stop (`CameraRig.Hit`):** **PASS** — All 9 previously missing fusions (`NineSwordFist`, `FoxSpiritArrow`, `DoubleSmash`, `GoldenPressure`, `CrimsonMoonfall`, `ShadowLegion`, `GoldenEclipse`, `FlameWheel`, `ShadowLightDuet`) now invoke `CameraRig.Hit` via `finish()` / `punch()`, and all 25/25 runtime-verified scenes logged `nHits >= 1` with `done = true`. Spot-checked W2–W6 contact sheets (`CrimsonMoonfall`, `GoldenPressure`, `TwinLegend`) confirm crisp high-contrast impact frames and readable boss hits.
