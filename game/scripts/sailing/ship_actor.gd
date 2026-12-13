class_name ShipActor
extends Node3D
## Player/AI ship actor: loads GLB by ID, applies clay shader, sails routes, and drives SailBillow + loop anims.

signal waypoint_reached(index: int)
signal route_completed()

const CLAY_SHADER_PATH := "res://assets/shaders/clay_standard.gdshader"
const MODEL_PATH_TEMPLATE := "res://assets/models/ships/base/%s.glb"
const COLLECTOR_MODEL_PATH_TEMPLATE := "res://assets/models/ships/collector/%s.glb"
const ARRIVAL_THRESHOLD := 0.15
const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")

const SHIP_SPECS := {
	"ship_hansa_cog": {
		"propulsion": SailingMath.PropulsionType.SAIL,
		"base_knots": 5.5,
	},
	"ship_light_galley": {
		"propulsion": SailingMath.PropulsionType.OAR,
		"base_knots": 6.0,
	},
	"ship_junk": {
		"propulsion": SailingMath.PropulsionType.SAIL,
		"base_knots": 7.0,
	},
}

@export var ship_id: String = "ship_hansa_cog"
@export var world_units_per_knot: float = 1.0
@export var turn_speed: float = 5.0

var _propulsion: SailingMath.PropulsionType = SailingMath.PropulsionType.SAIL
var _base_knots: float = 5.5
var _waypoints: PackedVector3Array = PackedVector3Array()
var _waypoint_index: int = 0
var _is_moving: bool = false
var _wind_dir: Vector2 = Vector2.RIGHT
var _wind_strength: float = 0.5
var _time_scale: float = 1.0
var _speed_multiplier: float = 1.0
var _current_billow: float = 0.0

var _model_root: Node3D = null
var _anim_player: AnimationPlayer = null
var _billow_targets: Array[Dictionary] = []

@onready var _model_pivot: Node3D = $ModelPivot


func _ready() -> void:
	if _model_root == null and not ship_id.is_empty():
		load_ship(ship_id)


func load_ship(id: String) -> bool:
	var spec: Dictionary = _ShipCatalog.get_ship(id)
	if spec.is_empty():
		if not SHIP_SPECS.has(id):
			push_warning("ShipActor: unknown ship_id '%s'" % id)
			return false
		spec = SHIP_SPECS[id]

	ship_id = id
	_propulsion = int(spec.get("propulsion", SailingMath.PropulsionType.SAIL)) as SailingMath.PropulsionType
	_base_knots = float(spec.get("base_knots", 5.5))

	if _model_root != null:
		_model_root.queue_free()
		_model_root = null
	_anim_player = null
	_billow_targets.clear()
	_current_billow = 0.0

	var model_path := MODEL_PATH_TEMPLATE % id
	if not ResourceLoader.exists(model_path):
		var collector_path := COLLECTOR_MODEL_PATH_TEMPLATE % id
		if ResourceLoader.exists(collector_path):
			model_path = collector_path
		else:
			push_warning("ShipActor: missing model '%s' or '%s'" % [model_path, collector_path])
			return false
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("ShipActor: failed to load model '%s'" % model_path)
		return false

	var instance := packed.instantiate() as Node3D
	if instance == null:
		push_warning("ShipActor: model '%s' root is not Node3D" % model_path)
		return false

	_model_root = instance
	var parent: Node3D = _model_pivot if _model_pivot != null else self
	parent.add_child(_model_root)

	_apply_clay_shader(_model_root)
	_cache_sail_billow_targets(_model_root)
	_find_animation_player(_model_root)
	_update_animation()
	return true


func set_route(waypoints: PackedVector3Array) -> void:
	_waypoints = waypoints
	_waypoint_index = 0
	_is_moving = not _waypoints.is_empty()
	_update_animation()


func set_wind(wind_dir: Vector2, wind_strength: float) -> void:
	if wind_dir.length_squared() > 0.00001:
		_wind_dir = wind_dir.normalized()
	_wind_strength = clampf(wind_strength, 0.0, 1.0)


func set_time_scale(scale: float) -> void:
	_time_scale = maxf(0.0, scale)
	if _anim_player != null:
		_anim_player.speed_scale = _time_scale


func set_speed_multiplier(mult: float) -> void:
	_speed_multiplier = maxf(0.0, mult)


func get_propulsion() -> SailingMath.PropulsionType:
	return _propulsion


func get_base_knots() -> float:
	return _base_knots


func is_moving() -> bool:
	return _is_moving


func _process(delta: float) -> void:
	var scaled_delta := delta * _time_scale
	if _is_moving and scaled_delta > 0.0:
		_step_movement(scaled_delta)
	if scaled_delta > 0.0:
		_update_sail_billow(scaled_delta)


func _step_movement(scaled_delta: float) -> void:
	while _is_moving and _waypoint_index < _waypoints.size():
		var wp := _waypoints[_waypoint_index]
		var target := Vector3(wp.x, 0.0, wp.z)
		var current := Vector3(global_position.x, 0.0, global_position.z)
		var offset := target - current
		var dist := offset.length()

		if dist <= ARRIVAL_THRESHOLD:
			global_position.x = target.x
			global_position.z = target.z
			waypoint_reached.emit(_waypoint_index)
			_waypoint_index += 1
			if _waypoint_index >= _waypoints.size():
				_is_moving = false
				_update_animation()
				route_completed.emit()
				return
			continue

		var dir_3d := offset / dist
		var heading := Vector2(dir_3d.x, dir_3d.z)
		var speed := SailingMath.compute_effective_speed(
			_base_knots, _propulsion, heading, _wind_dir, _wind_strength
		) * world_units_per_knot * _speed_multiplier
		var step := minf(speed * scaled_delta, dist)
		global_position += dir_3d * step

		var target_yaw := atan2(-dir_3d.x, -dir_3d.z)
		var turn_t := 1.0 - exp(-turn_speed * scaled_delta)
		rotation.y = lerp_angle(rotation.y, target_yaw, turn_t)
		return


func _update_sail_billow(delta: float) -> void:
	if _billow_targets.is_empty():
		return
	var heading := Vector2(-sin(rotation.y), -cos(rotation.y))
	var target_billow := SailingMath.compute_sail_billow(
		_propulsion, heading, _wind_dir, _wind_strength, _is_moving
	)
	_current_billow = lerpf(_current_billow, target_billow, clampf(4.0 * delta, 0.0, 1.0))
	for entry: Dictionary in _billow_targets:
		var mesh_inst: MeshInstance3D = entry["mesh"]
		var idx: int = entry["index"]
		mesh_inst.set_blend_shape_value(idx, _current_billow)


func _apply_clay_shader(root: Node) -> void:
	if not ResourceLoader.exists(CLAY_SHADER_PATH):
		return
	var clay_shader := load(CLAY_SHADER_PATH) as Shader
	if clay_shader == null:
		return

	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		var surface_count := mesh_inst.mesh.get_surface_count()
		for i in range(surface_count):
			var orig_mat: Material = mesh_inst.get_surface_override_material(i)
			if orig_mat == null:
				orig_mat = mesh_inst.mesh.surface_get_material(i)
			var albedo := Color.WHITE
			if orig_mat is StandardMaterial3D:
				albedo = (orig_mat as StandardMaterial3D).albedo_color
			var shader_mat := ShaderMaterial.new()
			shader_mat.shader = clay_shader
			shader_mat.set_shader_parameter("albedo_color", albedo)
			mesh_inst.set_surface_override_material(i, shader_mat)


func _cache_sail_billow_targets(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		var idx := mesh_inst.find_blend_shape_by_name("SailBillow")
		if idx != -1:
			_billow_targets.append({"mesh": mesh_inst, "index": idx})


func _find_animation_player(root: Node) -> void:
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_anim_player = players[0] as AnimationPlayer
		if _anim_player != null:
			_anim_player.speed_scale = _time_scale


func _update_animation() -> void:
	if _anim_player == null:
		return
	if _propulsion == SailingMath.PropulsionType.OAR and not _is_moving:
		_anim_player.pause()
		return
	var anim_name := ""
	if _is_moving and _anim_player.has_animation("RowLoop"):
		anim_name = "RowLoop"
	elif _anim_player.has_animation("ShipLoop"):
		anim_name = "ShipLoop"
	if anim_name.is_empty():
		return
	var anim := _anim_player.get_animation(anim_name)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR
	if _anim_player.current_animation != anim_name or not _anim_player.is_playing():
		_anim_player.play(anim_name)
