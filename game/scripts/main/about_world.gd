extends Control
## Displays the "About This World" note and returns to the main menu.

const MAIN_MENU_SCENE := "res://scenes/main/main_menu.tscn"

const DEFAULT_MARGIN_LEFT := 24
const DEFAULT_MARGIN_TOP := 48
const DEFAULT_MARGIN_RIGHT := 24
const DEFAULT_MARGIN_BOTTOM := 32

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var back_button: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/BackButton


func _ready() -> void:
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)
	back_button.pressed.connect(_on_back_pressed)


func _on_back_pressed() -> void:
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
