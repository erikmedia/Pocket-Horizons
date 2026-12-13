extends Control

signal resolved(result: Dictionary)

const _GameState := preload("res://scripts/core/game_state.gd")
const _EncounterSystem := preload("res://scripts/systems/encounter_system.gd")

const DEFAULT_MARGIN_LEFT := 24
const DEFAULT_MARGIN_TOP := 48
const DEFAULT_MARGIN_RIGHT := 24
const DEFAULT_MARGIN_BOTTOM := 32

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var enemy_name_label: Label = $SafeMargin/MainPanel/ContentVBox/EnemyCard/EnemyVBox/EnemyNameLabel
@onready var enemy_stats_label: Label = $SafeMargin/MainPanel/ContentVBox/EnemyCard/EnemyVBox/EnemyStatsLabel
@onready var broadside_btn: Button = $SafeMargin/MainPanel/ContentVBox/FormationsVBox/BroadsideButton
@onready var ram_btn: Button = $SafeMargin/MainPanel/ContentVBox/FormationsVBox/RamButton
@onready var evade_btn: Button = $SafeMargin/MainPanel/ContentVBox/FormationsVBox/EvadeButton
@onready var auto_resolve_btn: Button = $SafeMargin/MainPanel/ContentVBox/AutoResolveButton

var _state: _GameState = null
var _enemy: Dictionary = {}


func _ready() -> void:
	visible = false
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	broadside_btn.pressed.connect(_on_formation_pressed.bind(_EncounterSystem.Formation.BROADSIDE))
	ram_btn.pressed.connect(_on_formation_pressed.bind(_EncounterSystem.Formation.RAM))
	evade_btn.pressed.connect(_on_formation_pressed.bind(_EncounterSystem.Formation.EVADE))
	auto_resolve_btn.pressed.connect(_on_auto_resolve_pressed)


func open_encounter(state: _GameState, enemy: Dictionary) -> void:
	_state = state
	_enemy = enemy.duplicate(true)

	var enemy_name := String(_enemy.get("name", "Pirate Sloop"))
	var hull_hp := int(_enemy.get("hull_hp", 65))
	var cannons := int(_enemy.get("cannons", 7))
	var reward_gold := int(_enemy.get("reward_gold", 90))
	var reward_fame := int(_enemy.get("reward_fame", 25))

	enemy_name_label.text = enemy_name
	enemy_stats_label.text = "Hull: %d HP  •  Cannons: %d  •  Bounty: %dg + %d Fame" % [
		hull_hp,
		cannons,
		reward_gold,
		reward_fame,
	]

	var fleet: Array[Dictionary] = _state.fleet if _state != null else []
	var p_broadside := roundi(_EncounterSystem.compute_win_probability(fleet, _enemy, _EncounterSystem.Formation.BROADSIDE) * 100.0)
	var p_ram := roundi(_EncounterSystem.compute_win_probability(fleet, _enemy, _EncounterSystem.Formation.RAM) * 100.0)
	var p_evade := roundi(_EncounterSystem.compute_win_probability(fleet, _enemy, _EncounterSystem.Formation.EVADE) * 100.0)

	broadside_btn.text = "Broadside (Favors Cannons) — %d%% Win" % p_broadside
	ram_btn.text = "Ram (Favors Hull) — %d%% Win" % p_ram
	evade_btn.text = "Evade (Favors Rig) — %d%% Win" % p_evade

	var best := _EncounterSystem.pick_best_formation(fleet, _enemy)
	var best_label := "Broadside"
	if best == _EncounterSystem.Formation.RAM:
		best_label = "Ram"
	elif best == _EncounterSystem.Formation.EVADE:
		best_label = "Evade"
	auto_resolve_btn.text = "Auto-Resolve (%s)" % best_label

	visible = true


func _on_formation_pressed(formation: int) -> void:
	var result := _EncounterSystem.resolve_encounter(_state, _enemy, formation)
	visible = false
	resolved.emit(result)


func _on_auto_resolve_pressed() -> void:
	var fleet: Array[Dictionary] = _state.fleet if _state != null else []
	var best := _EncounterSystem.pick_best_formation(fleet, _enemy)
	_on_formation_pressed(best)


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
