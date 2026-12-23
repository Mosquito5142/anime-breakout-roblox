---
name: stud-model-craft
description: >-
  Craft polished Classic Stud / Retro Blocky 3D models directly inside Roblox Studio via MCP (similar to Stud Model Craft / 2M+ CCU viral Roblox maps).
  Use when the user asks to create, build, or sculpt a Roblox model, prop, pet, tree, house, shop, vehicle, weapon, or map asset in stud style, or says "stud-model-craft", "สร้างโมเดล", "ปั้นโมเดล", "โมเดลสไตล์ stud", or "สร้างโมเดล roblox".
---

# Stud Model Craft (Roblox Studio MCP)

Build game-ready, stylized **Classic Stud / Retro Blocky** 3D models directly inside the connected Roblox Studio instance using Luau (`execute_luau`) and visual verification (`screen_capture`).

## Workflow

### Step 1: Connect & Confirm Target Studio
1. Call `list_roblox_studios` to get the active `studio_id` and confirm Studio is in `Edit` mode.
2. Check if the user specified a spawn position, size/scale, or color theme. If not, spawn near `(0, 0, 0)` (or slightly offset from existing Workspace objects so nothing overlaps) at standard Roblox player scale (character height = `5 studs`).

### Step 2: Plan the Model Blueprint (Before Writing Code)
Before generating any parts, briefly plan:
- **Category & Scale**: Prop (`2–6 studs`), Pet/Character (`2–5 studs`), Tree/Nature (`8–20 studs`), Vehicle (`10–18 studs`), Building/Shop (`16–40 studs`).
- **3-Layer Detail Breakdown**:
  1. **Macro Silhouette**: Overall shape, proportions, roof overhang, limbs, stepped base.
  2. **Meso Structure**: Corner pillars, recessed windows with frames/sills, doorframes, trims, stairs, wedges.
  3. **Micro Stud Accents**: 0.25–0.5 stud details, buttons, eyes with white specular dot, layered foliage clusters, signs, lanterns (`Neon` + subtle `PointLight`).
- **Color Palette (60-30-10 Rule)**:
  - 60% Primary base (with 2–3 subtle shade variations)
  - 30% Secondary structure/trim
  - 10% High-contrast accent (`Neon`, gold, bright roof, or glowing core)
  - Never use pure `#000000` or `#FFFFFF`; use deep charcoal (`30, 32, 38`) and warm off-white (`245, 242, 235`).
- Check [style_presets.md](./references/style_presets.md) for curated palettes and proportions by asset type.

### Step 3: Build the Model in Roblox Studio (`execute_luau`)
Use the modular builder pattern in [stud_builder_template.luau](./scripts/stud_builder_template.luau) and follow these **non-negotiable Stud Craft rules**:

1. **Classic Stud Surface Rendering**:
   - Set `part.Material = Enum.Material.Plastic` (REQUIRED — `SmoothPlastic` hides studs!).
   - Set `part.TopSurface = Enum.SurfaceType.Studs` and `part.BottomSurface = Enum.SurfaceType.Inlet`.
   - For full-stud retro look, optionally set all faces to `Enum.SurfaceType.Studs`; for clean modern-stud look (like *Grow a Garden* / *Steal a Brainrot*), keep `TopSurface = Studs`, `BottomSurface = Inlet`, and sides `Smooth`.
   - Reserve `SmoothPlastic` for eyes/accents, `Neon` for glowing parts, and `Glass` (`Transparency = 0.45`) for windows.
2. **Grid Alignment & Zero Z-Fighting**:
   - Snap major dimensions and coordinates to `0.5` or `1.0` stud increments (`0.25` for micro details).
   - Offset trims, moldings, and recessed panels by `0.05–0.2` studs so coplanar faces never Z-fight.
3. **Clean Hierarchy & Grounded Pivot**:
   - Parent everything into a single named `Model` in `workspace` (e.g., `workspace.StudHouse`), organized into sub-models/folders (`Base`, `Structure`, `Roof`, `Details`, `Lighting`).
   - Create an invisible `Root` part (`Transparency = 1`, `CanCollide = false`, `Anchored = true`, `Size = Vector3.new(1, 0.2, 1)`) at the bottom-center of the model and set `model.PrimaryPart = root` so `model:PivotTo()` snaps cleanly onto any floor.
   - Anchor all parts (`Anchored = true`) by default. If the user wants a movable/unanchored prop or pet, weld all parts to `Root` with `WeldConstraint` and unanchor non-root parts.
4. **Performance & Safety**:
   - Wrap creation in `ChangeHistoryService:TryBeginRecording("Create Stud Model")` / `FinishRecording` so the user can press `Ctrl+Z` to undo cleanly.
   - If creating more than 400 parts, yield with `task.wait()` every ~300 parts so Studio never freezes.
   - If a model with the same name already exists in `workspace`, either replace it (when iterating on the same model) or suffix it cleanly.

### Step 4: Visual Verification & Polish (`screen_capture`)
**Always visually verify the finished model** before reporting back:
1. Compute the model's `GetBoundingBox()` center and size in Luau (or return it from Step 3).
2. Call `screen_capture` (`datamodel_type = "Edit"`) from **2 angles**:
   - **Front-Right 3/4 Hero View**: `camera_position = center + Vector3.new(dist * 0.85, dist * 0.55, dist * 0.85)`, `look_at_position = center`
   - **Back-Left 3/4 View** (or Close-up): `camera_position = center + Vector3.new(-dist * 0.85, dist * 0.5, -dist * 0.85)`, `look_at_position = center`
   - Where `dist = math.max(size.X, size.Y, size.Z) * 1.45`.
3. Inspect the captured images for:
   - Floating or disconnected parts
   - Z-fighting / flickering overlapping faces
   - Flat/boring areas lacking meso or micro detail
   - Proportion issues or awkward colors
4. If anything looks off, fix it via `execute_luau` and re-capture to confirm the fix.

### Step 5: Report & Offer Quick Variations
Present the finished model with:
- Model name, total part count, bounding box dimensions (in studs), and location in `workspace`.
- Offer 2–3 quick follow-up tweaks (e.g., color theme swap, add night lighting/particles, make a variant set of 3 sizes, or convert to a reusable `ProceduralModel`).
