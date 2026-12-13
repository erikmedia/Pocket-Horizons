# Pre-Release Checklist — Pocket Horizons: Sail & Trade

Run through every item below before cutting a Closed Testing, Soft Launch, or Production Android AAB.

## 1. Keystore & Signing (No Secrets in Repo)
- [ ] Confirm `game/export_presets.cfg` has empty `keystore/release`, `keystore/release_user`, and `keystore/release_password` in git.
- [ ] Supply release `.jks` path, alias, and password locally or via CI secrets at build time only. **Never commit `.jks` files, passwords, or keystores to the repository.**
- [ ] Verify `package/unique_name="com.erikmedia.pockethorizons"`, `gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` (AAB), and `architectures/armeabi-v7a=true` + `architectures/arm64-v8a=true`.

## 2. Standing Rule 4 — Release Action Gates
Ask for a **separate explicit `yes`** for each step below, one at a time (never together or silently):
- [ ] **(a) Version bump:** Increment `version/code` and `version/name` in `game/export_presets.cfg` and `config/version` in `game/project.godot`, and save a `<= 500`-character release note to `release/notes/<version>.md`.
- [ ] **(b) Git push:** Push approved changes to GitHub.
- [ ] **(c) AAB build:** Export the signed Android App Bundle (`.aab`) using the release keystore.

## 3. Automated Tests & Data Validation
- [ ] Run Godot headless test suite and confirm 0 failures:
  ```bash
  godot --headless --path game --script tests/run_tests.gd
  ```
- [ ] Run game data validator (if present in `tools/validate_game_data.py`):
  ```bash
  python3 tools/validate_game_data.py
  ```
- [ ] Confirm `scenes/dev/*`, `scripts/dev/*`, and `tests/*` are excluded by `exclude_filter` in `game/export_presets.cfg`.

## 4. Device Performance Re-Test
- [ ] **Low-end ~2020 4 GB Android FPS re-test:** Per `docs/gate_reports/phase1_gate.md`, Phase 1 Check D passed on a Pixel 9 Pro (120 Hz). Re-test the release build on a ~2020 mid/low-range 4 GB Android device and verify stable performance (target: avg >= 58 FPS, 1% low >= 50 FPS) with shadows and full ocean diorama active.

## 5. Google Play Compliance, Data Safety & Age Screen
- [ ] **Audience & Age Screen:** App targets ages **13+** (9+/12+ content rating), **outside Google Play Families**. Verify the neutral age screen (`res://scenes/main/age_screen.tscn`) runs on first launch.
- [ ] **Google Play Data Safety:** Declare ad/analytics SDKs accurately, confirm no child-directed targeting, and verify opt-in rewarded ads + ship-only IAP (no forced ads, energy timers, or currency packs).
- [ ] **World Framing:** Confirm the "About This World" note (`res://scenes/main/about_world.tscn`) is accessible from the main menu and included in the store listing.
