# Phase 1 Two-Pass Code Review

**Date:** 2026-12-12  
**Engine:** Godot 4.8.stable (Mobile renderer)  
**Outcome:** **PASS** (all Critical & Important Pass 1 findings fixed and independently verified in Pass 2)

---

## Pass 1 — Code Scrutiny (`research` subagent, `inherit` / Gemini 4 Hydrogen)

### Findings Fixed Before Pass 2
1. **[Critical] Duplicate tap-to-sail & multi-touch interference (`game/scripts/world/ocean_world.gd`, `game/scripts/world/diorama_camera.gd`):**
   - Filtered `InputEvent.DEVICE_ID_EMULATION` on mouse events, gated `InputEventScreenTouch` to `index == 0`, added `get_viewport().set_input_as_handled()`, and tracked active touches in `_touches`.
2. **[Critical] Galley animation playing while stationary (`game/scripts/sailing/ship_actor.gd`):**
   - `ship_light_galley.glb` exports `"ShipLoop"`; `_update_animation()` now pauses `_anim_player` when `_propulsion == OAR and not _is_moving`.
3. **[Important] Android 2-finger pinch-to-zoom (`game/scripts/world/diorama_camera.gd`):**
   - Added `_touches` tracking and `_get_pinch_distance()` for 2-finger pinch zoom on Android, marking `_was_drag = true` so finger release does not trigger tap-to-sail.
4. **[Important] Sail billow ignoring pause state (`game/scripts/sailing/ship_actor.gd`):**
   - Gated `_update_sail_billow(scaled_delta)` behind `if scaled_delta > 0.0:`.
5. **[Important] Wind modifier discontinuity at `wind_strength = 0.1` (`game/scripts/sailing/sailing_math.gd`):**
   - Added `smoothstep(0.1, 0.35, strength)` blend from calm `0.30` to `directional_mod`.
6. **[Important] Missing `RoutePlanner` & scene smoke checks (`game/tests/test_route_planner.gd`, `game/tests/run_tests.gd`):**
   - Added `test_route_planner.gd` and 4-scene smoke instantiation checks to `run_tests.gd`.
7. **[Minor] Frame-rate-independent turn lerp & camera bounds (`ship_actor.gd`, `diorama_camera.gd`):**
   - Switched yaw lerp to `1.0 - exp(-turn_speed * scaled_delta)` and tightened camera bounds to `Vector2(-45.0, -45.0)` .. `Vector2(45.0, 45.0)`.

### Accepted Notes
- Ship forward `-Z` verified against all 3 GLBs (`ship_hansa_cog.glb`, `ship_light_galley.glb`, `ship_junk.glb`).
- Shaders (`clay_standard.gdshader`, `clay_ocean.gdshader`, `wind_ribbon.gdshader`) are Mobile-renderer compatible (fixed `MODELVIEW_MATRIX` -> `VIEW_MATRIX * MODEL_MATRIX` in `clay_standard.gdshader`).
- HUD buttons meet `>= 48 px` tap-target sizing with `DisplayServer.get_display_safe_area()` inset clamping.

---

## Pass 2 — Independent Verification (`research` subagent, `inherit` / Gemini 4 Hydrogen)

**Headless Test Run (`godot --headless --path game -s res://tests/run_tests.gd`):**
- `test_sailing_math: PASS`
- `test_game_clock: PASS`
- `test_route_planner: PASS`
- `scene_smoke_checks (4 scenes): PASS`
- Exit code `0` (`ALL PHASE 1 TESTS & SMOKE CHECKS PASSED`).

**Verification Result:**
- All 7 Pass 1 fixes verified in source with no regressions.
- Non-blocking observations for Phase 2: add unit test assertions for the `0.1..0.35` `smoothstep` wind transition, and track `smoke_failures` separately from `all_failures` in `run_tests.gd`.

---

## Delta Review — World Landmass & 29 Launch Ports Integration

**Date:** 2026-12-12  
**Outcome:** **PASS**

### Pass 1 (Delta Scrutiny, `research` subagent, `inherit` / Gemini 4 Hydrogen)
- Verified `world_projection.gd` (`godot_x = lon * 2.0`, `godot_z = -lat * 2.0`, `waterline_y = 0.0`) against `art_source/blender/world/landmass_projection.json`.
- Verified `port_catalog.gd` loads 25 trade ports + 4 waystations = 29 entries from `game/data/ports.csv`.
- **Fixes applied before Pass 2:**
  1. Increased `Label3D` `pixel_size = 0.025`, `font_size = 40`, `outline_size = 10` in `ocean_world.gd` for mobile/tablet legibility.
  2. Added `_clay_mat_cache` in `ocean_world.gd` keyed by `albedo.to_html()` and empty-string fallback for `harbor_style`.
  3. Updated `run_tests.gd` smoke checks to mount scenes into `root` (`add_child`/`remove_child`) so `_ready()` executes headlessly.
  4. Added `st_helena`, `nagasaki`, and `is_home_port` assertions to `test_world_projection.gd`.

### Pass 2 (Independent Verification, `research` subagent, `inherit` / Gemini 4 Hydrogen)
- Confirmed all 4 delta fixes in source with zero regressions.
- Ran `godot --headless --path game -s res://tests/run_tests.gd` (exit code `0`): `test_sailing_math`, `test_game_clock`, `test_route_planner`, `test_world_projection`, and `scene_smoke_checks (4 scenes)` all **PASS**.
