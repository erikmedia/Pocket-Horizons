class_name GameClock
extends Node

signal day_changed(new_day: int)
signal speed_changed(new_speed: float)
signal paused_changed(paused: bool)

const SECONDS_PER_DAY := 15.0
const VALID_SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]

var day: int = 1
var day_progress: float = 0.0
var speed_multiplier: float = 1.0
var is_paused: bool = false


func _process(delta: float) -> void:
	advance(delta)


func advance(real_delta: float) -> void:
	if is_paused or speed_multiplier <= 0.0 or real_delta <= 0.0:
		return

	day_progress += (real_delta * speed_multiplier) / SECONDS_PER_DAY
	while day_progress >= 1.0:
		day_progress -= 1.0
		day += 1
		day_changed.emit(day)


func set_speed(mult: float) -> void:
	var matched := false
	for valid in VALID_SPEEDS:
		if is_equal_approx(mult, valid):
			mult = valid
			matched = true
			break
	if not matched:
		push_warning("GameClock: unsupported speed multiplier %.2f" % mult)
		return

	speed_multiplier = mult
	speed_changed.emit(speed_multiplier)

	var should_pause := is_equal_approx(speed_multiplier, 0.0)
	if is_paused != should_pause:
		is_paused = should_pause
		paused_changed.emit(is_paused)


func toggle_pause() -> void:
	is_paused = not is_paused
	if not is_paused and speed_multiplier <= 0.0:
		speed_multiplier = 1.0
		speed_changed.emit(speed_multiplier)
	paused_changed.emit(is_paused)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not is_paused:
			is_paused = true
			paused_changed.emit(true)
