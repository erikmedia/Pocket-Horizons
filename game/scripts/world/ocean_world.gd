extends Node3D
## Phase 1 playable ocean world: wires diorama camera, clay ocean, landmass, 29 launch ports, wind ribbons, ship actor, clock, and HUD.

const SHIP_ACTOR_SCENE := preload("res://scenes/ships/ship_actor.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud_minimal.tscn")
const OCEAN_SHADER := preload("res://assets/shaders/clay_ocean.gdshader")
const CLAY_SHADER := preload("res://assets/shaders/clay_standard.gdshader")
const WIND_RIBBON_SHADER := preload("res://assets/shaders/wind_ribbon.gdshader")
const PORT_CATALOG_SCRIPT := preload("res://scripts/world/port_catalog.gd")
const _GameState := preload("res://scripts/core/game_state.gd")
const _GoodCatalog := preload("res://scripts/economy/good_catalog.gd")
const _ProvisionsSystem := preload("res://scripts/sailing/provisions_system.gd")
const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")
const _SaveManager := preload("res://scripts/core/save_manager.gd")
const MARKET_PANEL_SCENE := preload("res://scenes/ui/market_panel.tscn")

const HARBOR_MODEL_TEMPLATE := "res://assets/models/world/%s.glb"
const LISBON_SHIP_SPAWN := Vector3(-19.5, 0.0, -77.5)
const DOCKING_RADIUS := 3.5

const WIND_PRESETS := [
	{"label": "NE", "dir": Vector2(0.707, -0.707), "strength": 0.85, "strength_text": "Fresh"},
	{"label": "E", "dir": Vector2(1.0, 0.0), "strength": 0.90, "strength_text": "Strong"},
	{"label": "SE", "dir": Vector2(0.707, 0.707), "strength": 0.65, "strength_text": "Moderate"},
	{"label": "SW", "dir": Vector2(-0.707, 0.707), "strength": 0.75, "strength_text": "Fresh"},
	{"label": "W", "dir": Vector2(-1.0, 0.0), "strength": 0.05, "strength_text": "Calm"},
]

@onready var _ocean: MeshInstance3D = $Ocean
@onready var _landmass: Node3D = $LandmassLaunch
@onready var _camera_rig: DioramaCamera = $DioramaRig
@onready var _port_markers: Node3D = $PortMarkers
@onready var _wind_ribbons: Node3D = $WindRibbons

var _clock: GameClock
var _ship: ShipActor
var _hud: CanvasLayer
var _market_panel: Control
var _state: _GameState
var _wind_index: int = 0
var _ports: Array[Dictionary] = []
var _goods: Array[Dictionary] = []
var _good_ids: Array[String] = []
var _taboos: Array[Dictionary] = []
var _harbor_cache: Dictionary = {}
var _clay_mat_cache: Dictionary = {}
var _tap_start_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_apply_ocean_shader()
	_apply_clay_shader(_landmass)
	_spawn_ports()

	_load_economy_data()

	_clock = GameClock.new()
	_clock.name = "GameClock"
	_clock.day = _state.day
	_clock.day_progress = _state.day_progress
	add_child(_clock)

	var starter_ship_id := "ship_hansa_cog"
	if not _state.fleet.is_empty():
		starter_ship_id = String(_state.fleet[0].get("ship_id", "ship_hansa_cog"))

	_ship = SHIP_ACTOR_SCENE.instantiate() as ShipActor
	_ship.name = "PlayerShip"
	_ship.ship_id = starter_ship_id
	_ship.position = LISBON_SHIP_SPAWN
	if _state.has_saved_ship_pos:
		_ship.position = Vector3(_state.ship_pos_x, 0.0, _state.ship_pos_z)
	elif not _state.current_port_id.is_empty():
		var start_port := _find_port_by_id(_state.current_port_id)
		if not start_port.is_empty() and _state.current_port_id != "lisbon":
			_ship.position = start_port["position"]
	add_child(_ship)
	_ship.set_speed_multiplier(_ProvisionsSystem.get_speed_multiplier(_state.provisions, _state.max_provisions))

	_hud = HUD_SCENE.instantiate()
	add_child(_hud)

	_market_panel = MARKET_PANEL_SCENE.instantiate()
	_hud.add_child(_market_panel)

	_spawn_wind_ribbons()
	_wire_signals()
	_sync_wind()
	_hud.set_day(_clock.day)
	_hud.set_speed_state(_clock.speed_multiplier, _clock.is_paused)
	_hud.set_active_ship(starter_ship_id.trim_prefix("ship_"))
	_refresh_hud_economy()


func _unhandled_input(event: InputEvent) -> void:
	if _market_panel != null and _market_panel.visible:
		return
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_tap_start_pos = event.position
			elif not _camera_rig.was_drag_gesture() and event.position.distance_to(_tap_start_pos) < 12.0:
				_command_sail_to_screen(event.position)
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == 0:
		if event.pressed:
			_tap_start_pos = event.position
		elif not _camera_rig.was_drag_gesture() and event.position.distance_to(_tap_start_pos) < 12.0:
			_command_sail_to_screen(event.position)
			get_viewport().set_input_as_handled()


func _command_sail_to_screen(screen_pos: Vector2) -> void:
	var hit: Variant = _camera_rig.screen_to_ocean_plane(screen_pos)
	if hit == null:
		return
	var route := RoutePlanner.plan_route(_ship.global_position, hit as Vector3, _ports)
	_ship.set_route(route)
	if _ship.is_moving() and not _state.current_port_id.is_empty():
		_state.current_port_id = ""
		_refresh_hud_economy()


func _apply_ocean_shader() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = OCEAN_SHADER
	_ocean.set_surface_override_material(0, mat)


func _apply_clay_shader(root: Node) -> void:
	if root == null or CLAY_SHADER == null:
		return
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst := node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		for i in range(mesh_inst.mesh.get_surface_count()):
			var orig_mat: Material = mesh_inst.get_surface_override_material(i)
			if orig_mat == null:
				orig_mat = mesh_inst.mesh.surface_get_material(i)
			var albedo := Color.WHITE
			if orig_mat is StandardMaterial3D:
				albedo = (orig_mat as StandardMaterial3D).albedo_color
			var key := albedo.to_html()
			var shader_mat: ShaderMaterial = _clay_mat_cache.get(key)
			if shader_mat == null:
				shader_mat = ShaderMaterial.new()
				shader_mat.shader = CLAY_SHADER
				shader_mat.set_shader_parameter("albedo_color", albedo)
				_clay_mat_cache[key] = shader_mat
			mesh_inst.set_surface_override_material(i, shader_mat)


func _spawn_ports() -> void:
	_ports = PORT_CATALOG_SCRIPT.load_ports()
	for port: Dictionary in _ports:
		var marker := Node3D.new()
		marker.name = str(port["id"])
		marker.position = port["position"]
		_port_markers.add_child(marker)

		var style: String = str(port.get("harbor_style", ""))
		if style.is_empty():
			style = "port_style_europe"
		var packed := _get_harbor_scene(style)
		if packed != null:
			var harbor := packed.instantiate() as Node3D
			if harbor != null:
				_apply_clay_shader(harbor)
				marker.add_child(harbor)

		var label := Label3D.new()
		label.text = str(port["name"])
		label.position = Vector3(0.0, 2.4, 0.0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.pixel_size = 0.025
		label.font_size = 40
		label.outline_size = 10
		label.modulate = Color(0.98, 0.94, 0.85) if port.get("port_type", "trade") == "trade" else Color(0.75, 0.92, 0.98)
		marker.add_child(label)


func _get_harbor_scene(style: String) -> PackedScene:
	if _harbor_cache.has(style):
		return _harbor_cache[style] as PackedScene
	var path := HARBOR_MODEL_TEMPLATE % style
	var packed := load(path) as PackedScene if ResourceLoader.exists(path) else null
	_harbor_cache[style] = packed
	return packed


func _spawn_wind_ribbons() -> void:
	var ribbon_mat := ShaderMaterial.new()
	ribbon_mat.shader = WIND_RIBBON_SHADER
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(6.0, 0.7)

	var offsets := [
		Vector3(-24.0, 0.35, -72.0),
		Vector3(-10.0, 0.35, -76.0),
		Vector3(12.0, 0.35, -74.0),
		Vector3(36.0, 0.35, -72.0),
	]
	for i in offsets.size():
		var mi := MeshInstance3D.new()
		mi.name = "WindRibbon_%d" % i
		mi.mesh = mesh
		mi.material_override = ribbon_mat
		mi.position = offsets[i]
		_wind_ribbons.add_child(mi)


func _wire_signals() -> void:
	_clock.day_changed.connect(_on_day_changed)
	_clock.speed_changed.connect(_on_clock_state_changed)
	_clock.paused_changed.connect(_on_clock_paused_changed)

	_hud.speed_selected.connect(func(s: float) -> void: _clock.set_speed(s))
	_hud.pause_toggled.connect(func() -> void: _clock.toggle_pause())
	_hud.ship_selected.connect(_on_ship_selected)
	_hud.wind_cycled.connect(_on_wind_cycled)
	_hud.market_requested.connect(_on_market_requested)

	_ship.route_completed.connect(_on_ship_route_completed)
	_market_panel.trade_executed.connect(_on_trade_executed)


func _on_clock_state_changed(_s: float) -> void:
	var effective := 0.0 if _clock.is_paused else _clock.speed_multiplier
	_ship.set_time_scale(effective)
	_hud.set_speed_state(_clock.speed_multiplier, _clock.is_paused)


func _on_clock_paused_changed(paused: bool) -> void:
	_on_clock_state_changed(_clock.speed_multiplier)
	if paused:
		_save_current_state()


func _on_day_changed(new_day: int) -> void:
	_hud.set_day(new_day)
	if _state == null:
		return
	if _state.market_state != null:
		_state.market_state.advance_days(1, _good_ids)
	if _ship.is_moving():
		_state.provisions = _ProvisionsSystem.consume_for_days(
			_state.provisions,
			_state.get_total_crew(),
			_state.has_oar_ship(),
			1.0
		)
		if _state.provisions <= 0.0:
			var fallback_id := _find_nearest_discovered_port_id()
			_ProvisionsSystem.apply_out_of_supplies_setback(_state, fallback_id)
			_ship.set_route(PackedVector3Array())
			var fallback_port := _find_port_by_id(fallback_id)
			if not fallback_port.is_empty():
				_ship.position = fallback_port["position"]
				_state.current_port_id = fallback_id
			if _state.check_cozy_bailout():
				_ship.load_ship("ship_balsa")
				_hud.set_active_ship("balsa")
	_ship.set_speed_multiplier(_ProvisionsSystem.get_speed_multiplier(_state.provisions, _state.max_provisions))
	_refresh_hud_economy()


func _on_ship_route_completed() -> void:
	var docked_port := _find_port_near_position(_ship.global_position, DOCKING_RADIUS)
	if not docked_port.is_empty():
		var port_id := String(docked_port["id"])
		_state.current_port_id = port_id
		_state.discover_port(port_id)
		_ensure_port_cravings(port_id)
		_refresh_hud_economy()
		_open_market_for_port(docked_port)
		_save_current_state()
	else:
		_state.current_port_id = ""
		_refresh_hud_economy()


func _on_market_requested() -> void:
	if _state.current_port_id.is_empty():
		return
	var port := _find_port_by_id(_state.current_port_id)
	if not port.is_empty():
		_open_market_for_port(port)


func _on_trade_executed() -> void:
	_ship.set_speed_multiplier(_ProvisionsSystem.get_speed_multiplier(_state.provisions, _state.max_provisions))
	if _state.check_cozy_bailout():
		_ship.load_ship("ship_balsa")
		_hud.set_active_ship("balsa")
	_refresh_hud_economy()
	_save_current_state()


func _save_current_state() -> void:
	if _state == null:
		return
	if _clock != null:
		_state.day = _clock.day
		_state.day_progress = _clock.day_progress
	if _ship != null:
		_state.ship_pos_x = _ship.position.x
		_state.ship_pos_z = _ship.position.z
		_state.has_saved_ship_pos = true
	_SaveManager.save_game(_state)


func _load_economy_data() -> void:
	var goods_dict := _GoodCatalog.load_goods()
	_goods.clear()
	_good_ids.clear()
	for gid in goods_dict.keys():
		var entry: Dictionary = goods_dict[gid]
		_goods.append(entry)
		_good_ids.append(String(gid))
	_taboos = _GoodCatalog.load_taboos()

	_state = _GameState.new()
	if not _SaveManager.load_game(_state):
		_state.current_port_id = "lisbon"
		_state.discover_port("lisbon")

	if not _state.current_port_id.is_empty():
		_ensure_port_cravings(_state.current_port_id)


func _ensure_port_cravings(port_id: String) -> void:
	if _state != null and _state.market_state != null and not port_id.is_empty():
		if _state.market_state.get_cravings(port_id).is_empty():
			var port := _find_port_by_id(port_id)
			var port_region := String(port.get("region", ""))
			var port_sub := String(port.get("sub_region", ""))
			var allowed_ids: Array[String] = []
			for gid in _good_ids:
				if not _GoodCatalog.is_forbidden(port_region, port_sub, gid, _taboos):
					allowed_ids.append(gid)
			_state.market_state.roll_cravings_for_port(port_id, allowed_ids)


func _open_market_for_port(port: Dictionary) -> void:
	if _market_panel == null or port.is_empty():
		return
	var port_id := String(port.get("id", ""))
	_ensure_port_cravings(port_id)
	_market_panel.open_for_port(port, _state, _goods, _taboos)


func _refresh_hud_economy() -> void:
	if _hud == null or _state == null:
		return
	var docked_name := ""
	if not _state.current_port_id.is_empty():
		var port := _find_port_by_id(_state.current_port_id)
		docked_name = String(port.get("name", ""))
	var ratio := _ProvisionsSystem.get_supply_ratio(_state.provisions, _state.max_provisions)
	_hud.set_economy_status(
		_state.gold,
		_state.get_used_cargo(),
		_state.get_total_cargo_capacity(),
		ratio,
		docked_name
	)


func _find_port_by_id(port_id: String) -> Dictionary:
	for port in _ports:
		if String(port.get("id", "")) == port_id:
			return port
	return {}


func _find_port_near_position(pos: Vector3, radius: float) -> Dictionary:
	var best_port: Dictionary = {}
	var best_dist := radius
	for port in _ports:
		var p: Vector3 = port["position"]
		var d := Vector2(pos.x - p.x, pos.z - p.z).length()
		if d <= best_dist:
			best_dist = d
			best_port = port
	return best_port


func _find_nearest_discovered_port_id() -> String:
	var ship_pos := _ship.global_position
	var best_id := "lisbon"
	var best_dist := INF
	for port_id in _state.discovered_ports:
		var port := _find_port_by_id(port_id)
		if port.is_empty():
			continue
		var p: Vector3 = port["position"]
		var d := Vector2(ship_pos.x - p.x, ship_pos.z - p.z).length()
		if d < best_dist:
			best_dist = d
			best_id = port_id
	return best_id


func _on_ship_selected(short_id: String) -> void:
	var full_id := short_id if short_id.begins_with("ship_") else "ship_%s" % short_id
	_ship.load_ship(full_id)
	if _state != null:
		var spec := _ShipCatalog.get_ship(full_id)
		var crew := int(spec.get("max_crew", 8)) if not spec.is_empty() else 8
		if _state.fleet.is_empty():
			_state.fleet.append({"ship_id": full_id, "crew": crew})
		else:
			_state.fleet[0] = {"ship_id": full_id, "crew": crew}
		_refresh_hud_economy()
	_sync_wind()


func _on_wind_cycled() -> void:
	_wind_index = (_wind_index + 1) % WIND_PRESETS.size()
	_sync_wind()


func _sync_wind() -> void:
	var preset: Dictionary = WIND_PRESETS[_wind_index]
	var dir: Vector2 = preset["dir"]
	var strength: float = preset["strength"]
	_ship.set_wind(dir, strength)
	_hud.set_wind(preset["label"], preset["strength_text"])

	var angle := atan2(-dir.y, dir.x)
	for ribbon in _wind_ribbons.get_children():
		if ribbon is Node3D:
			ribbon.rotation.y = angle
