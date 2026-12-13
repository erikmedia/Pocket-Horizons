extends CanvasLayer

signal speed_selected(speed: float)
signal pause_toggled()
signal ship_selected(ship_id: String)
signal wind_cycled()

const WIND_ARROWS := {
	"N": "↑",
	"NE": "↗",
	"E": "→",
	"SE": "↘",
	"S": "↓",
	"SW": "↙",
	"W": "←",
	"NW": "↖",
}

const DEFAULT_MARGIN_LEFT := 20
const DEFAULT_MARGIN_TOP := 44
const DEFAULT_MARGIN_RIGHT := 20
const DEFAULT_MARGIN_BOTTOM := 28

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var day_label: Label = $SafeMargin/RootVBox/TopBar/ClockPanel/ClockHBox/DayLabel
@onready var pause_button: Button = $SafeMargin/RootVBox/TopBar/ClockPanel/ClockHBox/PauseButton
@onready var speed_1x_button: Button = $SafeMargin/RootVBox/TopBar/ClockPanel/ClockHBox/Speed1xButton
@onready var speed_2x_button: Button = $SafeMargin/RootVBox/TopBar/ClockPanel/ClockHBox/Speed2xButton
@onready var speed_4x_button: Button = $SafeMargin/RootVBox/TopBar/ClockPanel/ClockHBox/Speed4xButton

@onready var wind_arrow_label: Label = $SafeMargin/RootVBox/TopBar/WindPanel/WindHBox/WindArrowLabel
@onready var wind_dir_label: Label = $SafeMargin/RootVBox/TopBar/WindPanel/WindHBox/WindInfoVBox/WindDirLabel
@onready var wind_strength_label: Label = $SafeMargin/RootVBox/TopBar/WindPanel/WindHBox/WindInfoVBox/WindStrengthLabel
@onready var wind_cycle_button: Button = $SafeMargin/RootVBox/TopBar/WindPanel/WindHBox/WindCycleButton

@onready var hansa_cog_button: Button = $SafeMargin/RootVBox/BottomBar/ShipPanel/ShipHBox/HansaCogButton
@onready var light_galley_button: Button = $SafeMargin/RootVBox/BottomBar/ShipPanel/ShipHBox/LightGalleyButton
@onready var junk_button: Button = $SafeMargin/RootVBox/BottomBar/ShipPanel/ShipHBox/JunkButton


func _ready() -> void:
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	pause_button.pressed.connect(_on_pause_pressed)
	speed_1x_button.pressed.connect(_on_speed_pressed.bind(1.0))
	speed_2x_button.pressed.connect(_on_speed_pressed.bind(2.0))
	speed_4x_button.pressed.connect(_on_speed_pressed.bind(4.0))
	wind_cycle_button.pressed.connect(_on_wind_cycle_pressed)

	hansa_cog_button.pressed.connect(_on_ship_pressed.bind("hansa_cog"))
	light_galley_button.pressed.connect(_on_ship_pressed.bind("light_galley"))
	junk_button.pressed.connect(_on_ship_pressed.bind("junk"))


func set_day(new_day: int) -> void:
	day_label.text = "Day %d" % new_day


func set_speed_state(speed: float, paused: bool) -> void:
	pause_button.set_pressed_no_signal(paused)
	speed_1x_button.set_pressed_no_signal(not paused and is_equal_approx(speed, 1.0))
	speed_2x_button.set_pressed_no_signal(not paused and is_equal_approx(speed, 2.0))
	speed_4x_button.set_pressed_no_signal(not paused and is_equal_approx(speed, 4.0))


func set_wind(direction_label: String, strength_text: String) -> void:
	var key := direction_label.strip_edges().to_upper()
	wind_dir_label.text = key
	wind_strength_label.text = strength_text
	wind_arrow_label.text = WIND_ARROWS.get(key, "↗")


func set_active_ship(ship_id: String) -> void:
	hansa_cog_button.set_pressed_no_signal(ship_id == "hansa_cog")
	light_galley_button.set_pressed_no_signal(ship_id == "light_galley")
	junk_button.set_pressed_no_signal(ship_id == "junk")


func _on_pause_pressed() -> void:
	pause_toggled.emit()


func _on_speed_pressed(speed: float) -> void:
	set_speed_state(speed, false)
	speed_selected.emit(speed)


func _on_wind_cycle_pressed() -> void:
	wind_cycled.emit()


func _on_ship_pressed(ship_id: String) -> void:
	set_active_ship(ship_id)
	ship_selected.emit(ship_id)


func _apply_safe_area_margins() -> void:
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
