# Phase 1 Art Gate report

**PHASE 1 GATE: PASS** (A, B, C, D pass; user accepted the Pixel 9 Pro as the Check D device on 2026-12-12 instead of the ~2020 4 GB reference phone)

Blender 5.3.0 · source `art_source/blender/ships/phase1_gate.blend` · exports in `game/assets/models/ships/base/`

| Check | Result |
|---|---|
| A. 64 px silhouette readability | PASS |
| B. Seamless oar loop | PASS |
| C. Per-tier triangle ceiling | PASS |
| D. 60 FPS on target hardware | PASS on Pixel 9 Pro (accepted by user in place of the reference device) |

## Check A: silhouettes at 64×64 (50° pitch, 45° yaw, ortho, same scale for all ships)

![silhouettes](phase1_silhouettes_64px.png)

(6× enlargement: `phase1_silhouettes_64px_x6.png`)

Order left to right: Hansa Cog, Light Galley, Junk. IoU after cropping each silhouette to its bounding box and resampling to 64×64; limit < 0.7.

| Pair | IoU | Result |
|---|---|---|
| hansa_cog vs light_galley | 0.335 | PASS |
| hansa_cog vs junk | 0.671 | PASS |
| light_galley vs junk | 0.370 | PASS |

Visual read (reviewed by eye): cog = one wide sail over a short deep hull; galley = long thin hull ringed by oars; junk = flat long hull with two separate tall sails and a notch between them. Distinguishable at a glance; cog vs junk is the closest pair, so keep the junk's twin-sail gap when iterating.

| Ship | Filled px | BBox w×h px |
|---|---|---|
| ship_hansa_cog | 658 | 30×43 |
| ship_light_galley | 539 | 50×40 |
| ship_junk | 822 | 40×41 |

## Check B: RowLoop (frames 1 to 25)

![rowloop](phase1_rowloop_frames.png)

Frames 1, 7, 13, 19, 25 (left to right).

| Item | Value |
|---|---|
| Oars named Oar_Port_01..06 / Oar_Stbd_01..06, all on action `RowLoop` | True (12 oars) |
| Max |pose(1) − pose(25)| over all oar channels | 1.11e-16 (tol 0.0001) |
| F-curves / all have Cycles modifier / all end keys equal | 24 / True / True |
| Wrap value jump at frame 25→1 | 1.11e-16 |
| Wrap velocity jump (rad/frame) | 9.31e-08 (limit 0.01) |
| Stroke sweep (peak to peak) | 52.0° |

## Check C: triangle budgets (`verify_ship`)

| Ship | Tier | Tris | Budget | Result |
|---|---|---|---|---|
| ship_hansa_cog | 1 | 1626 | 2000 | PASS |
| ship_light_galley | 1 | 1362 | 2000 | PASS |
| ship_junk | 3 | 2016 | 4500 | PASS |

## Check D: device FPS

Pixel 9 Pro, debug APK, Godot 4.7.2 Mobile, 12 animated ships, shadows on, 60 s after a 2 s warm-up (`phase1_fps_pixel9pro.csv`).

| Run | Samples | Average | 1% low (fps counter) | 1% low (frame time) | Result |
|---|---|---|---|---|---|
| 1 (no warm-up) | 7142 | 117.6 | 1.0 | 67.2 | FAIL, measurement artifact: first 0.4 s read fps=1 (counter not yet populated) plus one 143 ms startup frame |
| 2 (2 s warm-up, final) | 7183 | 119.7 | 115.0 | 99.9 | PASS (needs avg ≥ 58, 1% low ≥ 50) |

Fix applied between runs: the sampler skips the first 2 s (`WARMUP` in `game/scripts/dev/phase1_perf_test.gd`). Caveat: the phone runs at 120 Hz and is far faster than the
reference device, so this shows the scene is not a problem on current hardware, not that a 2020 mid-range 4 GB phone holds 58/50. The user accepted
this device for the gate; a low-end re-test remains advisable before release.

## Supporting checks (blend + .glb)

- **ship_hansa_cog**: x = -6.0; pivot_z = 0.0; facing +Y (bow max Y) = True; AO 'Col' on every mesh = True; sails with 24-frame SailBillow = True; n sails = 1; glb COLOR_0 on all primitives = True; glb sail morph targets = True; glb animation = [('ShipLoop', 1)]
- **ship_light_galley**: x = 0.0; pivot_z = 0.0; facing +Y (bow max Y) = True; AO 'Col' on every mesh = True; sails with 24-frame SailBillow = True; n sails = 1; glb COLOR_0 on all primitives = True; glb sail morph targets = True; glb animation = [('ShipLoop', 13)]
- **ship_junk**: x = 6.0; pivot_z = 0.0; facing +Y (bow max Y) = True; AO 'Col' on every mesh = True; sails with 24-frame SailBillow = True; n sails = 2; glb COLOR_0 on all primitives = True; glb sail morph targets = True; glb animation = [('ShipLoop', 2)]
