# Soft Launch Gates & Scope Cut Ladder — Pocket Horizons: Sail & Trade

Per `docs/GDD_v2.md` §10, release progresses through four stages with explicit go/no-go metrics.

## 1. Rollout Roadmap
1. **Android Closed Testing:** Internal & small tester cohort; verify crash-free sessions, save/load stability, age screen, and opt-in rewarded ad / IAP flows.
2. **Soft Launch (Canada or Philippines):** Measure real-player retention and rewarded-ad engagement before global spend.
3. **Global Android:** Roll out worldwide once Soft Launch gates pass.
4. **iOS:** Port and submit after Global Android (requires a Mac, iOS test device, and Apple Developer account).

## 2. Soft-Launch Go / No-Go Gates
Continue from Soft Launch to Global Android only when all three bars are met:
- **D1 Retention:** **>= 35%**
- **D7 Retention:** **>= 10%**
- **Rewarded Ad Engagement:** **~20%** of daily active users watching a rewarded ad (opt-in only; no forced ads)

## 3. Tuning & Rework Rule
- **After 2 tuning passes:** If **both retention bars (D1 >= 35% and D7 >= 10%)** are missed, **stop adding content** and rework the core loop.
- **After a 3rd pass:** If retention bars still miss, **shelve the project**.

## 4. Scope Cut Ladder (If Schedule Slips)
The **core always stays**: trade loop, Market Index economy, wind/oar sailing, clay look, and local autosave.

If schedule pressure requires cuts, remove features in this exact order:
1. Leaderboards and cloud saves
2. Naval encounters
3. Collector IAP ships
4. Smuggler Cove
5. Home Port Monuments
6. Drydock and Warehouse
7. Trim 12 launch ships to 8 (keep **Light Galley** and **Venetian Galeass** to preserve the oar-vs-sail identity)
