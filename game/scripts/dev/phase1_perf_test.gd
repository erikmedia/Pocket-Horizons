extends Node3D
## Phase 1 Art Gate, Check D: plays every ship's "ShipLoop" animation, samples
## Engine.get_frames_per_second() once per frame for 60 s, writes user://phase1_fps.csv.

const DURATION := 60.0
const WARMUP := 2.0  # Engine FPS counter reads 1 and shaders/imports hitch at startup: not sampled
const CSV_PATH := "user://phase1_fps.csv"

var _rows: PackedStringArray = ["t,fps,frame_ms"]
var _t := 0.0
var _done := false
@onready var _label: Label = $HUD/Label


func _ready() -> void:
	var playing := 0
	for ap: AnimationPlayer in find_children("*", "AnimationPlayer", true, false):
		if ap.has_animation("ShipLoop"):
			ap.get_animation("ShipLoop").loop_mode = Animation.LOOP_LINEAR
			ap.play("ShipLoop")
			playing += 1
	print("phase1_perf_test: %d ship animations playing" % playing)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var fps := Engine.get_frames_per_second()
	if _t < WARMUP:
		_label.text = "warming up..."
		return
	_rows.append("%.3f,%d,%.3f" % [_t - WARMUP, fps, delta * 1000.0])
	_label.text = "FPS %d   %.0f / %.0f s" % [fps, _t - WARMUP, DURATION]
	if _t >= DURATION + WARMUP:
		_done = true
		var f := FileAccess.open(CSV_PATH, FileAccess.WRITE)
		if f == null:
			_label.text = "CSV WRITE FAILED: %s" % error_string(FileAccess.get_open_error())
			return
		f.store_string("\n".join(_rows) + "\n")
		f.close()
		_label.text = "DONE. Saved %s\n%s" % [CSV_PATH, ProjectSettings.globalize_path(CSV_PATH)]
		print("phase1_perf_test: wrote ", ProjectSettings.globalize_path(CSV_PATH))
