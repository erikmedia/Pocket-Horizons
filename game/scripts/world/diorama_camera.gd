class_name DioramaCamera
extends Node3D
## 2.5D tilted diorama camera rig for Pocket Horizons: Sail & Trade.
## Handles touch/mouse drag panning (with 8px tap deadzone), pinch/wheel zoom,
## world XZ bounds clamping, exponential damping, and portrait/landscape framing.

@export_group("Camera Framing")
@export var pitch_degrees: float = -50.0
@export var yaw_degrees: float = 45.0
@export var base_fov: float = 48.0
@export var portrait_zoom_scale: float = 1.18

@export_group("Zoom")
@export var default_zoom: float = 28.0
@export var min_zoom: float = 14.0
@export var max_zoom: float = 55.0
@export var wheel_zoom_step: float = 2.5

@export_group("Panning & Bounds")
@export var drag_deadzone_px: float = 8.0
@export var damping_speed: float = 10.0
@export var bounds_min: Vector2 = Vector2(-45.0, -135.0)
@export var bounds_max: Vector2 = Vector2(295.0, 40.0)

@onready var _camera: Camera3D = $Camera3D

var _target_position: Vector3 = Vector3.ZERO
var _target_zoom: float = 28.0
var _current_zoom: float = 28.0
var _portrait_zoom_multiplier: float = 1.0

var _pointer_down: bool = false
var _is_dragging: bool = false
var _was_drag: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _last_pointer_pos: Vector2 = Vector2.ZERO
var _touches: Dictionary = {}
var _prev_pinch_dist: float = 0.0


func _ready() -> void:
	rotation_degrees = Vector3(pitch_degrees, yaw_degrees, 0.0)
	_target_position = _clamp_to_bounds(global_position)
	global_position = _target_position

	_target_zoom = clampf(default_zoom, min_zoom, max_zoom)
	_current_zoom = _target_zoom

	var vp := get_viewport()
	if vp != null:
		vp.size_changed.connect(_on_viewport_size_changed)
		_update_responsive_framing(vp.get_visible_rect().size)

	_apply_camera_transform()


func _process(delta: float) -> void:
	var t: float = 1.0 - exp(-damping_speed * delta)
	global_position = global_position.lerp(_target_position, t)
	_current_zoom = lerpf(_current_zoom, _target_zoom, t)
	_apply_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_touches[touch.index] = touch.position
			if _touches.size() == 1 and touch.index == 0:
				_begin_pointer(touch.position)
			elif _touches.size() == 2:
				_is_dragging = false
				_was_drag = true
				_prev_pinch_dist = _get_pinch_distance()
		else:
			_touches.erase(touch.index)
			if touch.index == 0 or _touches.is_empty():
				_end_pointer()
			if _touches.size() < 2:
				_prev_pinch_dist = 0.0

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_touches[drag.index] = drag.position
		if _touches.size() == 2:
			var dist := _get_pinch_distance()
			if _prev_pinch_dist > 1.0 and dist > 1.0:
				_target_zoom = clampf(_target_zoom * (_prev_pinch_dist / dist), min_zoom, max_zoom)
			_prev_pinch_dist = dist
			_was_drag = true
		elif _touches.size() == 1 and drag.index == 0 and _pointer_down:
			_handle_pointer_move(drag.position)

	elif event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_begin_pointer(mb.position)
			else:
				_end_pointer()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_adjust_zoom(-wheel_zoom_step)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_adjust_zoom(wheel_zoom_step)

	elif event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var motion := event as InputEventMouseMotion
		if _pointer_down and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_handle_pointer_move(motion.position)

	elif event is InputEventMagnifyGesture:
		var pinch := event as InputEventMagnifyGesture
		if pinch.factor > 0.0:
			_target_zoom = clampf(_target_zoom / pinch.factor, min_zoom, max_zoom)


## Returns true if the most recent pointer press/release exceeded the drag deadzone.
func was_drag_gesture() -> bool:
	return _was_drag


## Raycasts from screen_pos through Camera3D onto the y = 0 ocean plane.
## Returns Vector3 intersection, or null if parallel or behind the camera.
func screen_to_ocean_plane(screen_pos: Vector2) -> Variant:
	if _camera == null:
		return null
	var ray_origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(screen_pos)
	var ocean_plane := Plane(Vector3.UP, 0.0)
	return ocean_plane.intersects_ray(ray_origin, ray_dir)


func _begin_pointer(pos: Vector2) -> void:
	_pointer_down = true
	_is_dragging = false
	_was_drag = false
	_drag_start_pos = pos
	_last_pointer_pos = pos


func _end_pointer() -> void:
	_pointer_down = false
	_is_dragging = false


func _handle_pointer_move(pos: Vector2) -> void:
	if not _is_dragging:
		if pos.distance_to(_drag_start_pos) <= drag_deadzone_px:
			return
		_is_dragging = true
		_was_drag = true
		_last_pointer_pos = pos
		return

	var prev_hit: Variant = screen_to_ocean_plane(_last_pointer_pos)
	var curr_hit: Variant = screen_to_ocean_plane(pos)
	if prev_hit is Vector3 and curr_hit is Vector3:
		var delta_xz: Vector3 = (prev_hit as Vector3) - (curr_hit as Vector3)
		delta_xz.y = 0.0
		_target_position = _clamp_to_bounds(_target_position + delta_xz)

	_last_pointer_pos = pos


func _adjust_zoom(delta_zoom: float) -> void:
	_target_zoom = clampf(_target_zoom + delta_zoom, min_zoom, max_zoom)


func _clamp_to_bounds(pos: Vector3) -> Vector3:
	return Vector3(
		clampf(pos.x, bounds_min.x, bounds_max.x),
		0.0,
		clampf(pos.z, bounds_min.y, bounds_max.y)
	)


func _on_viewport_size_changed() -> void:
	var vp := get_viewport()
	if vp != null:
		_update_responsive_framing(vp.get_visible_rect().size)


func _update_responsive_framing(vp_size: Vector2) -> void:
	var aspect: float = vp_size.x / maxf(vp_size.y, 1.0)
	_portrait_zoom_multiplier = portrait_zoom_scale if aspect < 1.0 else 1.0
	if _camera != null:
		_camera.fov = base_fov


func _apply_camera_transform() -> void:
	if _camera != null:
		_camera.position = Vector3(0.0, 0.0, _current_zoom * _portrait_zoom_multiplier)


func _get_pinch_distance() -> float:
	if _touches.size() < 2:
		return 0.0
	var keys := _touches.keys()
	var p0: Vector2 = _touches[keys[0]]
	var p1: Vector2 = _touches[keys[1]]
	return p0.distance_to(p1)
