extends Node3D
## Phase 1 playable ocean world: wires diorama camera, clay ocean, landmass, 29 launch ports, wind ribbons, ship actor, clock, and HUD.

const SHIP_ACTOR_SCENE := preload("res://scenes/ships/ship_actor.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud_minimal.tscn")
const OCEAN_SHADER := preload("res://assets/shaders/clay_ocean.gdshader")
const CLAY_SHADER := preload("res://assets/shaders/clay_standard.gdshader")
const WIND_RIBBON_SHADER := preload("res://assets/shaders/wind_ribbon.gdshader")
const PORT_CATALOG_SCRIPT := preload("res://scripts/world/port_catalog.gd")

const HARBOR_MODEL_TEMPLATE := "res://assets/models/world/%s.glb"
const LISBON_SHIP_SPAWN := Vector3(-19.5, 0.0, -77.5)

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
var _wind_index: int = 0
var _ports: Array[Dictionary] = []
var _harbor_cache: Dictionary = {}
var _clay_mat_cache: Dictionary = {}
var _tap_start_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	_apply_ocean_shader()
	_apply_clay_shader(_landmass)
	_spawn_ports()

	_clock = GameClock.new()
	_clock.name = "GameClock"
	add_child(_clock)

	_ship = SHIP_ACTOR_SCENE.instantiate() as ShipActor
	_ship.name = "PlayerShip"
	_ship.position = LISBON_SHIP_SPAWN
	add_child(_ship)

	_hud = HUD_SCENE.instantiate()
	add_child(_hud)

	_spawn_wind_ribbons()
	_wire_signals()
	_sync_wind()
	_hud.set_day(_clock.day)
	_hud.set_speed_state(_clock.speed_multiplier, _clock.is_paused)
	_hud.set_active_ship("hansa_cog")


func _unhandled_input(event: InputEvent) -> void:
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
	_clock.day_changed.connect(func(d: int) -> void: _hud.set_day(d))
	_clock.speed_changed.connect(_on_clock_state_changed)
	_clock.paused_changed.connect(_on_clock_paused_changed)

	_hud.speed_selected.connect(func(s: float) -> void: _clock.set_speed(s))
	_hud.pause_toggled.connect(func() -> void: _clock.toggle_pause())
	_hud.ship_selected.connect(_on_ship_selected)
	_hud.wind_cycled.connect(_on_wind_cycled)


func _on_clock_state_changed(_s: float) -> void:
	var effective := 0.0 if _clock.is_paused else _clock.speed_multiplier
	_ship.set_time_scale(effective)
	_hud.set_speed_state(_clock.speed_multiplier, _clock.is_paused)


func _on_clock_paused_changed(_p: bool) -> void:
	_on_clock_state_changed(_clock.speed_multiplier)


func _on_ship_selected(short_id: String) -> void:
	var full_id := short_id if short_id.begins_with("ship_") else "ship_%s" % short_id
	_ship.load_ship(full_id)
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
