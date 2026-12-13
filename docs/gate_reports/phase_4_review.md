# Phase 4 Two-Pass Code Review

**Date:** 2026-12-13  
**Engine:** Godot 4.8.stable (Mobile renderer)  
**Outcome:** **PASS** (all Pass 1 Critical/Important findings fixed and independently verified in Pass 2)

---

## Pass 1 — Code Scrutiny (`research` subagent, `inherit` / Gemini 4 Hydrogen)

### Findings Fixed Before Pass 2
1. **[Critical] Rewarded Ad UI wiring (`market_panel.gd`, `ads_service.gd`):** Added `Ad: Buy -25%` and `Ad: +25% Spd` buttons in `market_panel.gd`; enforced one speed buff at a time in `AdsService.watch_speed_boost()`.
2. **[Critical] Collector speed bonus double-counting (`ocean_world.gd`):** Removed duplicate `COLLECTOR_SPEED_BONUS` in `_update_ship_speed_multiplier()` since `ships.csv` already bakes in +10% `base_knots`.
3. **[Critical] Price-buffed trades in `best_single_profit` (`market_panel.gd`):** Excluded `sell_bonus > 0.0` trades from `_state.best_single_profit` per GDD §8.
4. **[Important] Age Screen localization (`game/localization/en.csv`):** Updated `AGE_SCREEN_BODY` to state `Ages 13+` and opt-in rewarded ads / optional Collector ships.
5. **[Important] Daily ad cap persistence (`game_state.gd`, `ocean_world.gd`):** Persisted `ads_watched_today` and `ads_last_day`, resetting on day change.
6. **[Important] Speed buff expiry & background pause (`ocean_world.gd`):** Refreshed `_update_ship_speed_multiplier()` when `speed_buff_remaining` expires in `_process()`; added `_notification()` pause + autosave on `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT`.
7. **[Important] Buy -25% ad consumption (`market_panel.gd`):** Passed `craving_bonus > 0.0` and deferred `consume_trade_bonus` until `total_bought > 0`.
8. **[Important] Encounter loss tow (`ocean_world.gd`):** Towed ship to nearest discovered port on encounter loss.
9. **[Important] Tutorial localization (`ocean_world.gd`, `en.csv`):** Wired `tr("TUTORIAL_STEP_1..3")` and `tr("TUTORIAL_SKIP")`.
10. **[Important/Minor] Leaderboard caps (`leaderboard_service.gd`), fleet plausibility check (`save_manager.gd`), and `test_phase4_systems.gd` flagged-save assertion.**

---

## Pass 2 — Independent Verification (`research` subagent, `inherit` / Gemini 4 Hydrogen)

**Headless Test Run (`godot --headless --path game -s res://tests/run_tests.gd`):**
- `test_sailing_math: PASS`
- `test_game_clock: PASS`
- `test_route_planner: PASS`
- `test_world_projection: PASS`
- `test_economy: PASS`
- `test_provisions_and_save: PASS`
- `test_phase3_systems: PASS`
- `test_phase4_systems: PASS`
- `scene_smoke_checks (10 scenes): PASS`
- Exit code `0` (`ALL PHASE 1–4 TESTS & SMOKE CHECKS PASSED`).

**Verification Result:** All fixes verified in source with zero regressions.
