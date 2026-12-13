class_name WorldProjection
extends RefCounted

const UNITS_PER_DEGREE := 2.0
const LON0 := 0.0
const LAT0 := 0.0
const WATERLINE_Y := 0.0


static func lon_lat_to_godot(lon: float, lat: float, y: float = WATERLINE_Y) -> Vector3:
	return Vector3((lon - LON0) * UNITS_PER_DEGREE, y, -(lat - LAT0) * UNITS_PER_DEGREE)


static func godot_to_lon_lat(pos: Vector3) -> Vector2:
	return Vector2(pos.x / UNITS_PER_DEGREE + LON0, -pos.z / UNITS_PER_DEGREE + LAT0)
