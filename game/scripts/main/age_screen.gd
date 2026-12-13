extends Control
## Neutral first-launch age screen (13+ / outside Apple Kids & Google Play Families).

const APP_PREFS_PATH := "user://app_prefs.json"
const MAIN_MENU_SCENE := "res://scenes/main/main_menu.tscn"

const DEFAULT_MARGIN_LEFT := 24
const DEFAULT_MARGIN_TOP := 48
const DEFAULT_MARGIN_RIGHT := 24
const DEFAULT_MARGIN_BOTTOM := 32

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var title_label: Label = $SafeMargin/CenterContainer/MainPanel/ContentVBox/TitleLabel
@onready var body_label: Label = $SafeMargin/CenterContainer/MainPanel/ContentVBox/BodyLabel
@onready var continue_button: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/ContinueButton


func _ready() -> void:
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)
	title_label.text = tr("AGE_SCREEN_TITLE")
	body_label.text = tr("AGE_SCREEN_BODY")
	continue_button.text = tr("AGE_SCREEN_CONTINUE")
	continue_button.pressed.connect(_on_continue_pressed)


func _on_continue_pressed() -> void:
	var prefs: Dictionary = {}
	if FileAccess.file_exists(APP_PREFS_PATH):
		var read_file := FileAccess.open(APP_PREFS_PATH, FileAccess.READ)
		if read_file != null:
			var parsed: Variant = JSON.parse_string(read_file.get_as_text())
			read_file.close()
			if parsed is Dictionary:
				prefs = parsed
	prefs["age_verified"] = true
	var write_file := FileAccess.open(APP_PREFS_PATH, FileAccess.WRITE)
	if write_file != null:
		write_file.store_string(JSON.stringify(prefs, "\t"))
		write_file.close()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _apply_safe_area_margins() -> void:
	if safe_margin == null:
		return
	var win_size := DisplayServer.window_get_size()
	var safe_area := DisplayServer.get_display_safe_area()
	var vp_size := get_viewport().get_visible_rect().size
	if win_size.x <= 0 or win_size.y <= 0 or safe_area.size == Vector2i.ZERO or vp_size.x <= 0.0:
		return

	var scale_x := vp_size.x / float(win_size.x)
	var scale_y := vp_size.y / float(win_size.y)

	var inset_left := int(ceil(float(safe_area.position.x) * scale_x))
	var inset_top := int(ceil(float(safe_area.position.y) * scale_y))
	var inset_right := int(ceil(float(win_size.x - safe_area.end.x) * scale_x))
	var inset_bottom := int(ceil(float(win_size.y - safe_area.end.y) * scale_y))

	safe_margin.add_theme_constant_override("margin_left", maxi(DEFAULT_MARGIN_LEFT, inset_left))
	safe_margin.add_theme_constant_override("margin_top", maxi(DEFAULT_MARGIN_TOP, inset_top))
	safe_margin.add_theme_constant_override("margin_right", maxi(DEFAULT_MARGIN_RIGHT, inset_right))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(DEFAULT_MARGIN_BOTTOM, inset_bottom))
