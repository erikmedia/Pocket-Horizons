# Pocket Horizons — Production Plan

*Maintained per Standing Rule 5. Update when the plan changes, when a task starts or finishes, and at the end of each phase.*

## Phase 0 — Environment & Skeleton Setup

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Install dev tools (Godot 4, Blender, Git LFS) | Main Agent | Default | Done | Godot 4.8, Blender 4.0.2, Git LFS 3.4.1 |
| Scaffold repo folder structure, GDD, rules, `project.godot` | Main Agent | Default | Done | Per GDD v2.0 Section 11 |
| Verify tools and persist environment setup | Main Agent | Default | Done | Cloud `/home/antigravity/env-setup.sh` + synced to Google Drive |

## Phase 1 — Clay-Look Prototype, Ship Gate & Tap-to-Sail (~6 weeks)

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Phase 1 Art Gate (3 ships + 4 checks) | Prior Session (Blender MCP) | Default | Done | Synced from Drive (`docs/gate_reports/phase1_gate.md`, `PASS`) |
| Sync Drive assets (`models/`, `icons/goods/`, `data/`, `phase1_perf_test.tscn`) | Main Agent | `inherit` (Gemini 4 Hydrogen) | Done | Imported cleanly in Godot 4.8 Mobile |
| Clay, Ocean & Wind shaders (`clay_standard`, `clay_ocean`, `wind_ribbon`) | Shader Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Fixed `VIEW_MATRIX * MODEL_MATRIX` in fragment |
| 2.5D Diorama Camera Rig & `ocean_world.tscn` | Camera & World Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Pan/zoom bounds + portrait/landscape framing |
| Tap-to-Sail math, `RoutePlanner`, `ShipActor` (`SailBillow`, `RowLoop`/`ShipLoop`) | Sailing Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Sail vs. Oar wind modifiers per GDD §5 |
| In-Game Clock (`15s/day`, `1×/2×/4×`, pause-on-background) & Minimal HUD | Core & UI Subagent | `inherit` (Gemini 4 Hydrogen) | Done | UI UX Pro Max ≥48dp tap targets & safe areas |
| Headless unit tests (`game/tests/run_tests.gd`) & scene smoke checks | Main Agent | `inherit` (Gemini 4 Hydrogen) | Done | `test_sailing_math`, `test_game_clock`, `test_route_planner`, `test_world_projection` PASS |
| World landmass (`landmass_launch.glb`), `WorldProjection`, `PortCatalog` (29 launch ports) | Data + World Subagents | `inherit` (Gemini 4 Hydrogen) | Done | Synced from Drive; `520×320` ocean + `±` bounds + Lisbon spawn |
| Phase 1 two-pass code review (`docs/gate_reports/phase_1_review.md`) | Reviewer + Verifier Subagents | `inherit` (Gemini 4 Hydrogen) | Done | Initial + World Landmass delta Pass 1/Pass 2 verified PASS |

## Phase 2 — Economy Simulation & Core Trade Loop (~6 weeks)

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Data tables (`goods.csv` base prices, `taboos.csv`, `ships.csv`) & catalogs (`GoodCatalog`, `ShipCatalog`) | Data Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 50 launch goods, 8 taboos, 12 ships |
| Economy engine (`MarketPricing`, `MarketState`) | Economy Subagent | `inherit` (Gemini 4 Hydrogen) | Done | `0.97`/10-crate saturation, `40%` floor, `+2%` buy, `1%`/day recovery, Cravings |
| Fleet, Provisions & Save (`GameState`, `ProvisionsSystem`, `SaveManager`) | Core Systems Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Oar `+25%` rations, Happy buff, Cozy bailout, JSON autosave |
| Port Docking & Market UI (`market_panel.tscn/gd`, `hud_minimal.tscn/gd`, `ocean_world.gd`) | UI & World Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Tranche pricing, waystation resupply-only, `stretch/scale=1.8` |
| Headless unit tests (`test_economy`, `test_provisions_and_save`) & 5 scene smoke checks | Main Agent | `inherit` (Gemini 4 Hydrogen) | Done | All 6 suites + 5 scenes PASS |
| Phase 2 two-pass code review (`docs/gate_reports/phase_2_review.md`) | Reviewer + Verifier Subagents | `inherit` (Gemini 4 Hydrogen) | Done | Pass 1 fixed 9 items; Pass 2 verified PASS |

## Phase 3 — Content: Ports, Goods, Ships, Contracts, Home Port (~6 weeks)

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Guild Contracts (`contracts.csv`, `ContractsSystem`) & `ContentPackLoader` | Systems Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 16 templates, max 3 active, 8 Captain Ranks, additive packs |
| `ShipyardSystem`, `HomePortSystem`, & `GameState` v2 migration | Core & Fleet Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 4-ship convoy, Lv.1–5 upgrades, Warehouse/Drydock/Monuments |
| `FogOfWar`, `AtlasSystem`, & 12-ship `ShipActor` support | World & Exploration Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Sparse chunks, Port Stars 1–5★, all 12 base GLBs |
| `PortHubPanel` UI, Cloud Walls, Home Port props & Discoveries | UI & World Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Smuggler Cove black market, Flagship switcher, `prop_*.glb` |
| Headless unit tests (`test_phase3_systems`) & 6 scene smoke checks | Main Agent | `inherit` (Gemini 4 Hydrogen) | Done | All 7 suites + 6 scenes PASS |
| Phase 3 two-pass code review (`docs/gate_reports/phase_3_review.md`) | Reviewer + Verifier Subagents | `inherit` (Gemini 4 Hydrogen) | Done | Pass 1 & Pass 2 findings fixed and verified PASS |

## Phase 4 — Systems & Polish: Encounters, Ads, IAP, Leaderboards, Audio, UI (~6 weeks)

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Naval Encounters (`EncounterSystem`, `encounter_panel.tscn/gd`) | Encounters Subagent | `inherit` (Gemini 4 Hydrogen) | Done | On/Peaceful, Broadside/Ram/Evade + Auto-Resolve, tow on loss |
| `AdsService`, `IapService` (4 Collector ships), `LeaderboardService`, `SaveManager` v3 signing | Monetization & Services Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 16 ships in `ships.csv`, SHA-256 + plausibility checks |
| `AudioManager` & English Localization (`en.csv` + `project.godot`) | Audio & L10n Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Music/SFX bus controls + `en.en.translation` |
| `age_screen`, `main_menu`, `about_world`, skippable tutorial & world integration | UI & World Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Cozy/Classic + Encounters toggle, Lisbon→Seville tutorial |
| Headless unit tests (`test_phase4_systems`) & 10 scene smoke checks | Main Agent | `inherit` (Gemini 4 Hydrogen) | Done | All 8 suites + 10 scenes PASS |
| Phase 4 two-pass code review (`docs/gate_reports/phase_4_review.md`) | Reviewer + Verifier Subagents | `inherit` (Gemini 4 Hydrogen) | Done | Pass 1 fixed 10 items; Pass 2 verified PASS |

## Phase 5 — Testing, Soft Launch & Global Release (~6 weeks)

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Data & Economy Validator (`tools/validate_game_data.py`) | Tools Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 50 goods, 29 ports, 16 ships, 7 packs, Tier 1–4 ratios `5.87x–7.18x` |
| Android export preset (`export_presets.cfg`) & release/soft-launch checklists | Release Ops Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Sensor orientation `6`, AAB format, no secrets committed |
| Store listing, "About This World" & AI-art declaration (`store_listing.md`) | Copy & Compliance Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 13+ / outside Families + Google Flow declaration |
| E2E integration test (`test_phase5_e2e`) & `SaveManager._canonical_json` fix | Main Agent | `inherit` (Gemini 4 Hydrogen) | Done | All 9 test suites + 10 scenes PASS |
| Phase 5 two-pass code review (`docs/gate_reports/phase_5_review.md`) | Reviewer + Verifier Subagents | `inherit` (Gemini 4 Hydrogen) | Done | Pass 1 fixed orientation/label; Pass 2 verified PASS |

## Pre-Closed-Testing Polish

| Task | Agent | Model | Status | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Open-water A\* pathfinding (`bake_nav_grid.gd`, `ocean_nav_grid.json`, `RoutePlanner`) | Navigation Subagent | `inherit` (Gemini 4 Hydrogen) | Done | `228×118` grid from `landmass_launch.glb`, all 29 ports + Smuggler Cove reachable |
| Visual Fog-of-War overlay (`fog_mask.gdshader`, `FogOverlay`, `ocean_world.gd`) | Fog & Shader Subagent | `inherit` (Gemini 4 Hydrogen) | Done | Single-draw-call `48×28` mask synced to `fog_chunks` |
| Procedural `.wav` audio (`AudioManager`) & adaptive app icons (`game/assets/icons/app/`) | Audio & Icon Subagent | `inherit` (Gemini 4 Hydrogen) | Done | 5 SFX + 1 sea loop + `app_icon`/`ic_launcher_*` wired |
| Visual `llvmpipe` check (`PortHubPanel`, `EncounterPanel`, `FogOverlay`) & two-pass review | Main + Reviewer/Verifier | `inherit` (Gemini 4 Hydrogen) | Done | `docs/gate_reports/pre_closed_testing_review.md` PASS |
