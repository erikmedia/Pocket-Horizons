class_name SailingMath
extends RefCounted
## Pure static sailing math helpers (100% headless unit-testable).

enum PropulsionType { SAIL, OAR }


static func compute_wind_modifier(
	propulsion: PropulsionType,
	ship_heading: Vector2,
	wind_dir: Vector2,
	wind_strength: float
) -> float:
	var strength := clampf(wind_strength, 0.0, 1.0)
	var align := 0.0
	if ship_heading.length_squared() > 0.00001 and wind_dir.length_squared() > 0.00001:
		align = clampf(ship_heading.normalized().dot(wind_dir.normalized()), -1.0, 1.0)

	match propulsion:
		PropulsionType.SAIL:
			if strength <= 0.1:
				return 0.30
			var directional_mod := 1.0 + 0.35 * align * strength if align >= 0.0 else lerpf(1.0, 0.25, -align)
			var blend := smoothstep(0.1, 0.35, strength)
			return lerpf(0.30, directional_mod, blend)
		PropulsionType.OAR:
			var mod := 0.80
			if align > 0.0 and strength > 0.1:
				mod += 0.10 * align * strength
			return mod
	return 1.0


static func compute_effective_speed(
	base_knots: float,
	propulsion: PropulsionType,
	ship_heading: Vector2,
	wind_dir: Vector2,
	wind_strength: float
) -> float:
	return maxf(0.0, base_knots) * compute_wind_modifier(
		propulsion, ship_heading, wind_dir, wind_strength
	)


static func compute_sail_billow(
	propulsion: PropulsionType,
	ship_heading: Vector2,
	wind_dir: Vector2,
	wind_strength: float,
	is_moving: bool
) -> float:
	if not is_moving:
		return 0.0
	var strength := clampf(wind_strength, 0.0, 1.0)
	if propulsion == PropulsionType.OAR:
		return clampf(0.25 * strength, 0.0, 1.0)
	var align := 0.0
	if ship_heading.length_squared() > 0.00001 and wind_dir.length_squared() > 0.00001:
		align = clampf(ship_heading.normalized().dot(wind_dir.normalized()), -1.0, 1.0)
	var alignment_factor := 0.4 + 0.6 * ((align + 1.0) * 0.5)
	return clampf(strength * alignment_factor, 0.0, 1.0)
