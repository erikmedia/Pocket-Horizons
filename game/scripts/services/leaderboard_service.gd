class_name LeaderboardService
extends RefCounted
## Local/remote leaderboard eligibility & score submission (GDD §12).

const BOARDS := ["atlas_pct", "contracts_completed", "distance_sailed"]

var last_submitted_scores: Dictionary = {}


static func compute_eligible_boards(state, using_collector: bool) -> Array[String]:
	var eligible: Array[String] = []
	if state == null or state.save_flagged_local_only:
		return eligible
	for board in BOARDS:
		eligible.append("%s_all_ships" % board)
		if not using_collector:
			eligible.append("%s_earned_ships_only" % board)
		if state.is_classic_mode:
			eligible.append("%s_classic_mode" % board)
	return eligible


func submit_scores(state, atlas_pct: float, using_collector: bool) -> Dictionary:
	var eligible := compute_eligible_boards(state, using_collector)
	if eligible.is_empty():
		return {
			"submitted": false,
			"eligible_boards": eligible,
			"scores": {},
		}
	var scores := {
		"atlas_pct": clampf(atlas_pct, 0.0, 100.0),
		"contracts_completed": clampi(int(state.contracts_completed), 0, 100000),
		"distance_sailed": clampf(float(state.distance_sailed), 0.0, 10000000.0),
	}
	for board_key in eligible:
		last_submitted_scores[board_key] = scores.duplicate()
	return {
		"submitted": true,
		"eligible_boards": eligible,
		"scores": scores,
	}
