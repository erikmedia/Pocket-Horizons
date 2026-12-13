extends Control
## Main menu: Continue, Mode/Encounter toggles, New Game, and About This World.

const _GameState := preload("res://scripts/core/game_state.gd")
const _SaveManager := preload("res://scripts/core/save_manager.gd")

const OCEAN_WORLD_SCENE := "res://scenes/world/ocean_world.tscn"
const ABOUT_WORLD_SCENE := "res://scenes/main/about_world.tscn"

const DEFAULT_MARGIN_LEFT := 24
const DEFAULT_MARGIN_TOP := 48
const DEFAULT_MARGIN_RIGHT := 24
const DEFAULT_MARGIN_BOTTOM := 32

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var title_label: Label = $SafeMargin/CenterContainer/MainPanel/ContentVBox/TitleLabel
@onready var continue_button: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/ContinueButton
@onready var mode_toggle: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/ModeToggle
@onready var encounters_toggle: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/EncountersToggle
@onready var new_game_button: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/NewGameButton
@onready var about_world_button: Button = $SafeMargin/CenterContainer/MainPanel/ContentVBox/AboutWorldButton

var _is_classic_mode: bool = false
var _encounters_enabled: bool = true


func _ready() -> void:
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	title_label.text = tr("APP_TITLE")
	continue_button.text = tr("BTN_CONTINUE")
	new_game_button.text = tr("BTN_NEW_GAME")
	about_world_button.text = tr("BTN_ABOUT_WORLD")

	continue_button.disabled = not FileAccess.file_exists(_SaveManager.DEFAULT_SAVE_PATH)
	_sync_toggle_labels()

	continue_button.pressed.connect(_on_continue_pressed)
	mode_toggle.pressed.connect(_on_mode_toggled)
	encounters_toggle.pressed.connect(_on_encounters_toggled)
	new_game_button.pressed.connect(_on_new_game_pressed)
	about_world_button.pressed.connect(_on_about_world_pressed)


func _sync_toggle_labels() -> void:
	mode_toggle.text = tr("MODE_CLASSIC") if _is_classic_mode else tr("MODE_COZY")
	encounters_toggle.text = tr("ENCOUNTERS_ON") if _encounters_enabled else tr("ENCOUNTERS_PEACEFUL")


func _on_mode_toggled() -> void:
	_is_classic_mode = not _is_classic_mode
	_sync_toggle_labels()


func _on_encounters_toggled() -> void:
	_encounters_enabled = not _encounters_enabled
	_sync_toggle_labels()


func _on_continue_pressed() -> void:
	if not FileAccess.file_exists(_SaveManager.DEFAULT_SAVE_PATH):
		return
	get_tree().change_scene_to_file(OCEAN_WORLD_SCENE)


func _on_new_game_pressed() -> void:
	var state := _GameState.new()
	state.is_classic_mode = _is_classic_mode
	state.encounters_enabled = _encounters_enabled
	state.current_port_id = "lisbon"
	state.discover_port("lisbon")
	_SaveManager.save_game(state, _SaveManager.DEFAULT_SAVE_PATH)
	get_tree().change_scene_to_file(OCEAN_WORLD_SCENE)


func _on_about_world_pressed() -> void:
	get_tree().change_scene_to_file(ABOUT_WORLD_SCENE)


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
