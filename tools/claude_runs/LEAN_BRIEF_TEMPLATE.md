# Lean Brief Template — Claude Code 5.6 (Default Mode)

Use this template by default for all hero skill / cutscene / VFX reworks unless Boss explicitly asks for a Full Brief.
Measured savings vs Full Brief: **24 turns / 5.4 min / ~$2.01** vs **95 turns / 23–29 min / ~$6.95–$8.53** (**~71–76% lower token usage**).

## Rules for Writing a Lean Brief (`tools/claude_runs/brief_<Name>_r1.txt`)
1. **Pin exact files & line ranges** (e.g., `src/Client/AnimeScenes<Hero>.luau` lines X–Y, `src/Shared/HeroPowers.luau` lines A–B).
2. **Explicitly forbid** reading full giant files (`PowerFX.client.luau`, `AnimeScenes.luau`, unrelated hero files) or writing custom Python capture scripts.
3. **Scope tightly** to ONLY the specific skill(s) Boss asked to rework (e.g., Q+E only; leave R untouched; reuse existing rigs/helpers when possible).
4. **Single-pass verification:** Run `python tools\claude_runs\aw_sync_all.py --check` + **ONE** command:
   `python tools\claude_runs\capture_hero.py --hero <HeroId> --slots <Slots> --out tools\claude_runs\<out_dir>`
   (Skip A2/A4/A6/HauntedSwordsman-copy/team/fusion/practice-street unless those systems were actually edited.)
5. **Max 1 visual refinement pass** after inspecting the captured contact sheet(s), target **<= 40 turns**.
6. Keep `GameConfig.TEST_MODE = false`, `0` new `Enum.Material.Neon`, `0` script errors, `Studio == src` byte-for-byte, `save_place` (NEVER publish / commit / push), and append 1 line to `tools/claude_runs/progress.md`.

## Works on Any PC (Office & Home)
- `tools/claude_runs/launch.ps1` auto-locates repo root and newest `claude.exe` under `%LOCALAPPDATA%\Claude-Data`.
- `tools/claude_runs/capture_hero.py` uses relative repo root and `tools/studiomcp/mcp_helper.py` (auto-locates newest `StudioMCP.exe`).
- Note: Do NOT hardcode `C:\Users\PC\...` reference image paths if pushing to another PC — either copy reference images into `tools/claude_runs/refs/` or let Boss attach/paste them fresh on the home PC.
