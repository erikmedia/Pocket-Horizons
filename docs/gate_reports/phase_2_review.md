# Phase 2 Two-Pass Code Review

**Date:** 2026-12-12  
**Engine:** Godot 4.8.stable (Mobile renderer)  
**Outcome:** **PASS** (all Critical & Important Pass 1 findings fixed and independently verified in Pass 2)

---

## Pass 1 — Code Scrutiny (`research` subagent, `inherit` / Gemini 4 Hydrogen)

### Findings Fixed Before Pass 2
1. **[Critical] Mobile UI scale (`game/project.godot`):** Added `window/stretch/scale=1.8` so 48–54 px buttons render at ≥48 dp on `1080×1920` phones while keeping 3D clay models at native resolution.
2. **[Critical] Happy buff (`game/scripts/sailing/ship_actor.gd`, `ocean_world.gd`):** Added `set_speed_multiplier()` on `ShipActor` and wired `ProvisionsSystem.get_speed_multiplier()` (`+5%` speed when supply `> 20%`).
3. **[Critical] Ship switcher syncing `GameState.fleet` (`game/scripts/world/ocean_world.gd`):** `_ready()` restores `fleet[0]` and `_on_ship_selected()` updates `fleet[0]` (`ship_id`, `crew` from `ShipCatalog`) and refreshes HUD capacity/crew.
4. **[Critical] Cozy Mode bailout (`game/scripts/world/ocean_world.gd`):** Wired `check_cozy_bailout()` after `apply_out_of_supplies_setback()` and trade execution, reloading `ship_balsa`.
5. **[Important] Port Cravings filtering `$0` forbidden goods (`game/scripts/world/ocean_world.gd`):** `_ensure_port_cravings()` filters out forbidden goods via `GoodCatalog.is_forbidden()` before rolling Cravings.
6. **[Important] Bulk trade saturation/scarcity (`game/scripts/ui/market_panel.gd`):** `_on_buy_pressed()` and `_on_sell_pressed()` price in `<= 10`-crate tranches via `MarketPricing` and `MarketState`.
7. **[Important] Provision Waystations (`game/scripts/ui/market_panel.gd`):** Waystations (`port_type == "waystation"`) hide `goods_scroll` and show resupply-only banner.
8. **[Important] Mid-voyage autosave & save-safety (`game/scripts/core/game_state.gd`, `ocean_world.gd`):** Persisted `day`, `day_progress`, `ship_pos_x`, `ship_pos_z`, `has_saved_ship_pos`; skipped unknown `ship_id`s in `deserialize()`.
9. **[Important/Minor] Landscape `MarketPanel` width & cleanup (`market_panel.tscn`, `market_panel.gd`):** Centered `MainPanel` (`custom_minimum_size = Vector2(540, 0)`, `size_flags_horizontal = 4`) and called `remove_child()` before `queue_free()`.

---

## Pass 2 — Independent Verification (`research` subagent, `inherit` / Gemini 4 Hydrogen)

**Headless Test Run (`godot --headless --path game -s res://tests/run_tests.gd`):**
- `test_sailing_math: PASS`
- `test_game_clock: PASS`
- `test_route_planner: PASS`
- `test_world_projection: PASS`
- `test_economy: PASS`
- `test_provisions_and_save: PASS`
- `scene_smoke_checks (5 scenes): PASS`
- Exit code `0` (`ALL PHASE 1 & PHASE 2 TESTS & SMOKE CHECKS PASSED`).

**Verification Result:**
- All 9 Pass 1 fixes verified in source with zero regressions.
- Two minor Pass 2 notes (`_hud.set_active_ship("balsa")` on bailout in `_on_trade_executed()`, and `0.0` craving bonus on buy tranche pricing) also applied.
