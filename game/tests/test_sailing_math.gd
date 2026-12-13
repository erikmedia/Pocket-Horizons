extends RefCounted
## Unit tests for SailingMath wind and oar speed modifiers (GDD v2.0 Section 5).

const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. Sail in full tailwind (+35%)
	var sail_tail := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.SAIL, Vector2.RIGHT, Vector2.RIGHT, 1.0
	)
	if absf(sail_tail - 1.35) > EPS:
		failures.append("sail_tail expected 1.35, got %.4f" % sail_tail)

	# 2. Sail in pure crosswind (100%)
	var sail_cross := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.SAIL, Vector2.UP, Vector2.RIGHT, 1.0
	)
	if absf(sail_cross - 1.00) > EPS:
		failures.append("sail_cross expected 1.00, got %.4f" % sail_cross)

	# 3. Sail in pure headwind (20-40%, spec 0.25)
	var sail_head := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.SAIL, Vector2.LEFT, Vector2.RIGHT, 1.0
	)
	if sail_head < 0.20 - EPS or sail_head > 0.40 + EPS:
		failures.append("sail_head expected in [0.20, 0.40], got %.4f" % sail_head)

	# 4. Sail in calm (20-40%, spec 0.30)
	var sail_calm := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.SAIL, Vector2.RIGHT, Vector2.RIGHT, 0.05
	)
	if sail_calm < 0.20 - EPS or sail_calm > 0.40 + EPS:
		failures.append("sail_calm expected in [0.20, 0.40], got %.4f" % sail_calm)

	# 5. Oar in headwind / calm (steady 80% base)
	var oar_head := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.OAR, Vector2.LEFT, Vector2.RIGHT, 1.0
	)
	if absf(oar_head - 0.80) > EPS:
		failures.append("oar_head expected 0.80, got %.4f" % oar_head)

	var oar_calm := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.OAR, Vector2.RIGHT, Vector2.RIGHT, 0.0
	)
	if absf(oar_calm - 0.80) > EPS:
		failures.append("oar_calm expected 0.80, got %.4f" % oar_calm)

	# 6. Oar in full tailwind (80% base + 10% tailwind = 0.90)
	var oar_tail := SailingMath.compute_wind_modifier(
		SailingMath.PropulsionType.OAR, Vector2.RIGHT, Vector2.RIGHT, 1.0
	)
	if absf(oar_tail - 0.90) > EPS:
		failures.append("oar_tail expected 0.90, got %.4f" % oar_tail)

	# 7. Effective speed scales base_knots
	var eff := SailingMath.compute_effective_speed(
		6.0, SailingMath.PropulsionType.SAIL, Vector2.RIGHT, Vector2.RIGHT, 1.0
	)
	if absf(eff - 8.1) > EPS:
		failures.append("effective_speed expected 8.1, got %.4f" % eff)

	# 8. SailBillow is 0 when stopped, > 0 when moving in wind
	var billow_idle := SailingMath.compute_sail_billow(
		SailingMath.PropulsionType.SAIL, Vector2.RIGHT, Vector2.RIGHT, 1.0, false
	)
	var billow_move := SailingMath.compute_sail_billow(
		SailingMath.PropulsionType.SAIL, Vector2.RIGHT, Vector2.RIGHT, 1.0, true
	)
	if billow_idle > EPS or billow_move <= 0.5:
		failures.append("sail_billow expected 0 idle and >0.5 moving, got %.3f / %.3f" % [billow_idle, billow_move])

	return failures
