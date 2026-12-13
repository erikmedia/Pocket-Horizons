extends RefCounted
## Unit tests for Phase 4 systems: Encounters, Ads, Collector IAP, Leaderboards, Save Integrity, Audio, and 4 Collector GLBs.

const GameStateScript := preload("res://scripts/core/game_state.gd")
const SaveManagerScript := preload("res://scripts/core/save_manager.gd")
const EncounterScript := preload("res://scripts/systems/encounter_system.gd")
const AdsScript := preload("res://scripts/services/ads_service.gd")
const IapScript := preload("res://scripts/services/iap_service.gd")
const LeaderboardScript := preload("res://scripts/services/leaderboard_service.gd")
const AudioScript := preload("res://scripts/services/audio_manager.gd")
const ShipActorScene := preload("res://scenes/ships/ship_actor.tscn")
const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. EncounterSystem: Peaceful disables roll, Auto-Resolve picks max prob
	if EncounterScript.roll_encounter(false, false):
		failures.append("Peaceful mode should never roll encounter")
	var state = GameStateScript.new()
	var enemy: Dictionary = EncounterScript.generate_enemy(state.fleet)
	var best_form: int = EncounterScript.pick_best_formation(state.fleet, enemy)
	var best_prob: float = EncounterScript.compute_win_probability(state.fleet, enemy, best_form)
	for f in [EncounterScript.Formation.BROADSIDE, EncounterScript.Formation.RAM, EncounterScript.Formation.EVADE]:
		if EncounterScript.compute_win_probability(state.fleet, enemy, f) > best_prob + EPS:
			failures.append("pick_best_formation did not pick highest probability")

	# 2. AdsService: 5/day cap, background pause freezes speed buff, no Cravings stacking
	var ads = AdsScript.new()
	if not ads.watch_speed_boost() or absf(ads.get_speed_multiplier() - 1.25) > EPS:
		failures.append("watch_speed_boost failed")
	ads.tick(10.0, true)  # paused -> should not decrement
	if absf(ads.speed_buff_remaining - AdsScript.SPEED_BUFF_SECONDS) > EPS:
		failures.append("paused ad buff should not decrement")
	ads.tick(10.0, false)
	if ads.speed_buff_remaining >= AdsScript.SPEED_BUFF_SECONDS:
		failures.append("unpaused ad buff should decrement")
	ads.watch_trade_boost("sell_25")
	if absf(ads.consume_trade_bonus(true, true)) > EPS:
		failures.append("ad trade bonus must NOT stack with Cravings")
	if absf(ads.consume_trade_bonus(true, false) - 0.25) > EPS:
		failures.append("ad trade bonus should apply when no Craving")

	# 3. IapService: Collector bundle unlocks all 4 Collector ships
	var iap = IapScript.new("user://test_entitlements.json")
	if not iap.purchase_sku("collector_bundle"):
		failures.append("collector_bundle purchase failed")
	for cid in [
		"ship_collector_pearl_dhow",
		"ship_collector_royal_caravela",
		"ship_collector_jade_junk",
		"ship_collector_golden_carrack",
	]:
		if not iap.is_owned(cid):
			failures.append("bundle should unlock %s" % cid)

	# 4. LeaderboardService & Save Integrity plausibility flag
	var lb = LeaderboardScript.new()
	var boards_all: Array[String] = LeaderboardScript.compute_eligible_boards(state, true)
	var boards_earned: Array[String] = LeaderboardScript.compute_eligible_boards(state, false)
	if boards_all.size() != 3 or boards_earned.size() != 6:
		failures.append("leaderboard split mismatch: all=%d earned=%d" % [boards_all.size(), boards_earned.size()])
	state.gold = 99999999  # implausible edited gold
	var sig_path := "user://test_phase4_sig.json"
	SaveManagerScript.save_game(state, sig_path)
	var loaded = GameStateScript.new()
	SaveManagerScript.load_game(loaded, sig_path)
	if not loaded.save_flagged_local_only:
		failures.append("implausible gold should flag save_flagged_local_only")
	if not LeaderboardScript.compute_eligible_boards(loaded, false).is_empty():
		failures.append("flagged save should be excluded from all leaderboards")
	var sub: Dictionary = lb.submit_scores(loaded, 50.0, false)
	if sub.is_empty() or bool(sub.get("submitted", true)):
		failures.append("flagged save submit_scores should return submitted=false")

	# 5. AudioManager safe cue calls & Collector GLB loading
	var audio = AudioScript.new()
	audio.set_music_muted(true)
	audio.play_ui_tap()
	audio.play_dock()
	audio.free()

	var actor = ShipActorScene.instantiate()
	for cid in [
		"ship_collector_pearl_dhow",
		"ship_collector_royal_caravela",
		"ship_collector_jade_junk",
		"ship_collector_golden_carrack",
	]:
		if not actor.load_ship(cid):
			failures.append("ShipActor failed to load collector '%s'" % cid)
	actor.free()

	var dir := DirAccess.open("user://")
	if dir != null:
		if dir.file_exists("test_entitlements.json"):
			dir.remove("test_entitlements.json")
		if dir.file_exists("test_phase4_sig.json"):
			dir.remove("test_phase4_sig.json")

	return failures
