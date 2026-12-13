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
const _ContractsSystem := preload("res://scripts/systems/contracts_system.gd")
const _ShipyardSystem := preload("res://scripts/systems/shipyard_system.gd")
const _HomePortSystem := preload("res://scripts/systems/home_port_system.gd")
const _AtlasSystem := preload("res://scripts/systems/atlas_system.gd")
const _FogOfWar := preload("res://scripts/systems/fog_of_war.gd")
const _FogOverlay := preload("res://scripts/systems/fog_overlay.gd")
const _ContentPackLoader := preload("res://scripts/systems/content_pack_loader.gd")
const _EncounterSystem := preload("res://scripts/systems/encounter_system.gd")
const _AudioManager := preload("res://scripts/services/audio_manager.gd")
const _AdsService := preload("res://scripts/services/ads_service.gd")
const _IapService := preload("res://scripts/services/iap_service.gd")
const _LeaderboardService := preload("res://scripts/services/leaderboard_service.gd")
const MARKET_PANEL_SCENE := preload("res://scenes/ui/market_panel.tscn")
const PORT_HUB_PANEL_SCENE := preload("res://scenes/ui/port_hub_panel.tscn")
const ENCOUNTER_PANEL_SCENE := preload("res://scenes/ui/encounter_panel.tscn")

const HARBOR_MODEL_TEMPLATE := "res://assets/models/world/%s.glb"
const HOME_PROP_TEMPLATE := "res://assets/models/props/prop_%s_lv%d.glb"
const CLOUD_WALL_PATH := "res://assets/models/world/cloud_wall_segment.glb"
const LISBON_SHIP_SPAWN := Vector3(-19.5, 0.0, -77.5)
const DOCKING_RADIUS := 3.5
const DISCOVERY_RADIUS := 4.5

const CLOUD_WALL_SPOTS := [
	{"pos": Vector3(-42.0, 0.0, -24.0), "rot_y": 0.0},
	{"pos": Vector3(-42.0, 0.0, 0.0), "rot_y": 0.15},
	{"pos": Vector3(-20.0, 0.0, 18.0), "rot_y": 1.57},
	{"pos": Vector3(-26.0, 0.0, 2.0), "rot_y": -0.35},
]

const DISCOVERY_SITES := [
	{"id": "red_sea_wonder", "pos": Vector3(74.0, 0.0, -44.0), "model": "res://assets/models/world/discovery_wonder.glb"},
	{"id": "red_sea_shipwreck", "pos": Vector3(80.0, 0.0, -34.0), "model": "res://assets/models/world/discovery_shipwreck.glb"},
	{"id": "red_sea_smuggler_cove", "pos": Vector3(84.0, 0.0, -28.0), "model": "res://assets/models/world/discovery_smuggler_cove.glb"},
]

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
var _port_hub: Control
var _encounter_panel: Control
var _audio: _AudioManager
var _ads: _AdsService
var _iap: _IapService
var _leaderboards: _LeaderboardService
var _state: _GameState
var _wind_index: int = 0
var _ports: Array[Dictionary] = []
var _goods: Array[Dictionary] = []
var _good_ids: Array[String] = []
var _taboos: Array[Dictionary] = []
var _contract_templates: Array[Dictionary] = []
var _harbor_cache: Dictionary = {}
var _clay_mat_cache: Dictionary = {}
var _home_props_root: Node3D
var _discovery_nodes: Array[Dictionary] = []
var _last_fog_chunk: String = ""
var _fog_overlay: _FogOverlay = null
var _tap_start_pos: Vector2 = Vector2.ZERO
var _prev_ship_pos: Vector3 = Vector3.ZERO
var _tutorial_banner: PanelContainer = null
var _tutorial_label: Label = null
var _tutorial_step: int = 1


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
	_update_ship_speed_multiplier()

	_audio = _AudioManager.new()
	_audio.name = "AudioManager"
	add_child(_audio)
	_ads = _AdsService.new()
	if _state != null:
		if _state.ads_last_day != _state.day:
			_state.ads_watched_today = 0
			_state.ads_last_day = _state.day
		_ads.ads_watched_today = _state.ads_watched_today
	_iap = _IapService.new()
	_leaderboards = _LeaderboardService.new()

	_hud = HUD_SCENE.instantiate()
	add_child(_hud)

	_market_panel = MARKET_PANEL_SCENE.instantiate()
	_hud.add_child(_market_panel)

	_port_hub = PORT_HUB_PANEL_SCENE.instantiate()
	_hud.add_child(_port_hub)

	_encounter_panel = ENCOUNTER_PANEL_SCENE.instantiate()
	_hud.add_child(_encounter_panel)

	_prev_ship_pos = _ship.position
	_fog_overlay = _FogOverlay.new()
	_fog_overlay.name = "FogOverlay"
	add_child(_fog_overlay)
	_spawn_wind_ribbons()
	_spawn_cloud_walls()
	_spawn_discoveries()
	_refresh_home_port_props()
	_reveal_fog_at_ship()
	_wire_signals()
	_sync_wind()
	_hud.set_day(_clock.day)
	_hud.set_speed_state(_clock.speed_multiplier, _clock.is_paused)
	_hud.set_active_ship(starter_ship_id.trim_prefix("ship_"))
	_refresh_hud_economy()
	if not _state.tutorial_completed:
		_init_tutorial_banner()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _clock != null and not _clock.is_paused:
			_clock.toggle_pause()
		_save_current_state()


func _process(delta: float) -> void:
	if _ads != null and _clock != null:
		var was_buffed: bool = _ads.speed_buff_remaining > 0.0
		_ads.tick(delta, _clock.is_paused)
		if was_buffed and _ads.speed_buff_remaining <= 0.0:
			_update_ship_speed_multiplier()
	if _ship != null and _state != null:
		if _ship.is_moving():
			var moved := Vector2(_ship.position.x - _prev_ship_pos.x, _ship.position.z - _prev_ship_pos.z).length()
			if moved > 0.0:
				_state.distance_sailed += moved
			_reveal_fog_at_ship()
			_check_nearby_discoveries()
		_prev_ship_pos = _ship.position


func _unhandled_input(event: InputEvent) -> void:
	if (_market_panel != null and _market_panel.visible) or (_port_hub != null and _port_hub.visible) or (_encounter_panel != null and _encounter_panel.visible):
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
	if _ship.is_moving():
		if _audio != null:
			_audio.play_sail_set()
		if not _state.current_port_id.is_empty():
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
	_ports = _ContentPackLoader.load_all_ports()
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
	_hud.hub_requested.connect(_on_hub_requested)

	_ship.route_completed.connect(_on_ship_route_completed)
	_market_panel.trade_executed.connect(_on_trade_executed)
	_port_hub.state_changed.connect(_on_port_hub_state_changed)
	if _encounter_panel != null:
		_encounter_panel.resolved.connect(_on_encounter_resolved)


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
	if _state.ads_last_day != new_day:
		_state.ads_last_day = new_day
		_state.ads_watched_today = 0
		if _ads != null:
			_ads.ads_watched_today = 0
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
		elif _encounter_panel != null and not _encounter_panel.visible:
			var home_port := _find_port_by_id(_state.home_port_id)
			var near_home := false
			if not home_port.is_empty():
				var hp: Vector3 = home_port["position"]
				near_home = Vector2(_ship.global_position.x - hp.x, _ship.global_position.z - hp.z).length() <= 18.0
			if _EncounterSystem.roll_encounter(_state.encounters_enabled, near_home):
				if not _clock.is_paused:
					_clock.toggle_pause()
				if _audio != null:
					_audio.play_encounter_horn()
				var enemy := _EncounterSystem.generate_enemy(_state.fleet)
				_encounter_panel.open_encounter(_state, enemy)
	_update_ship_speed_multiplier()
	_refresh_hud_economy()


func _on_encounter_resolved(result: Dictionary) -> void:
	if _clock != null and _clock.is_paused:
		_clock.toggle_pause()
	if _state != null:
		if not bool(result.get("won", false)):
			var fallback_id := _find_nearest_discovered_port_id()
			var fallback_port := _find_port_by_id(fallback_id)
			_ship.set_route(PackedVector3Array())
			if not fallback_port.is_empty():
				_ship.position = fallback_port["position"]
				_state.current_port_id = fallback_id
		if _state.check_cozy_bailout():
			_ship.load_ship("ship_balsa")
			_hud.set_active_ship("balsa")
	_update_ship_speed_multiplier()
	_refresh_hud_economy()
	_save_current_state()


func _on_ship_route_completed() -> void:
	_reveal_fog_at_ship()
	_check_nearby_discoveries()
	var docked_port := _find_port_near_position(_ship.global_position, DOCKING_RADIUS)
	if not docked_port.is_empty():
		var port_id := String(docked_port["id"])
		_state.current_port_id = port_id
		_state.discover_port(port_id)
		_ensure_port_cravings(port_id)
		var completed := _ContractsSystem.try_complete_contracts(_state, port_id, _clock.day)
		if not completed.is_empty():
			_state.contracts_completed += completed.size()
			_submit_leaderboard_scores()
		_AtlasSystem.award_port_sticker(_state, port_id)
		if port_id == "seville" and not _state.tutorial_completed and _tutorial_step <= 2:
			_tutorial_step = 3
			_update_tutorial_banner()
		if _audio != null:
			_audio.play_dock()
		_refresh_hud_economy()
		_open_market_for_port(docked_port)
		_save_current_state()
	elif Vector2(_ship.global_position.x - 84.0, _ship.global_position.z + 28.0).length() <= DOCKING_RADIUS:
		_state.current_port_id = ""
		if _audio != null:
			_audio.play_dock()
		_refresh_hud_economy()
		_market_panel.open_for_port({
			"id": "smuggler_cove",
			"name": "Smuggler Cove",
			"region": "ottoman_arabia_persia",
			"sub_region": "red_sea",
			"port_type": "black_market",
		}, _state, _goods, _taboos, _ads)
		_save_current_state()
	else:
		_state.current_port_id = ""
		_refresh_hud_economy()


func _on_market_requested() -> void:
	if _state.current_port_id.is_empty():
		return
	if _audio != null:
		_audio.play_ui_tap()
	var port := _find_port_by_id(_state.current_port_id)
	if not port.is_empty():
		_open_market_for_port(port)


func _on_hub_requested() -> void:
	if _port_hub == null or _state == null:
		return
	if _audio != null:
		_audio.play_ui_tap()
	var port := _find_port_by_id(_state.current_port_id) if not _state.current_port_id.is_empty() else {}
	var total_stickers := _ports.size() + DISCOVERY_SITES.size()
	_port_hub.open_for_port(port, _state, _contract_templates, total_stickers, _ads, _iap)


func _on_port_hub_state_changed() -> void:
	if _state != null and not _state.fleet.is_empty():
		var lead_id := String(_state.fleet[0].get("ship_id", "ship_hansa_cog"))
		if _ship != null and _ship.ship_id != lead_id:
			_ship.load_ship(lead_id)
			_hud.set_active_ship(lead_id.trim_prefix("ship_"))
	_refresh_home_port_props()
	_update_ship_speed_multiplier()
	_refresh_hud_economy()
	_save_current_state()


func _on_trade_executed() -> void:
	if _audio != null:
		_audio.play_trade()
	_update_ship_speed_multiplier()
	if _state.check_cozy_bailout():
		_ship.load_ship("ship_balsa")
		_hud.set_active_ship("balsa")
	if not _state.tutorial_completed:
		if _state.current_port_id == "lisbon" and _state.get_used_cargo() > 0 and _tutorial_step == 1:
			_tutorial_step = 2
			_update_tutorial_banner()
		elif _state.current_port_id == "seville" and _tutorial_step >= 2:
			_complete_tutorial()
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
	if _ads != null:
		_state.ads_watched_today = _ads.ads_watched_today
		_state.ads_last_day = _state.day
	_SaveManager.save_game(_state)


func _load_economy_data() -> void:
	var goods_dict := _ContentPackLoader.load_all_goods()
	_goods.clear()
	_good_ids.clear()
	for gid in goods_dict.keys():
		var entry: Dictionary = goods_dict[gid]
		_goods.append(entry)
		_good_ids.append(String(gid))
	_taboos = _GoodCatalog.load_taboos()
	_contract_templates = _ContractsSystem.load_contract_templates()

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
	_market_panel.open_for_port(port, _state, _goods, _taboos, _ads)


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
	if _state == null:
		return
	var full_id := short_id if short_id.begins_with("ship_") else "ship_%s" % short_id
	var owned_idx := -1
	for i in range(_state.fleet.size()):
		if String(_state.fleet[i].get("ship_id", "")) == full_id:
			owned_idx = i
			break
	if owned_idx == -1:
		# Do not allow free switching to unowned ships; sync HUD back to current flagship.
		if not _state.fleet.is_empty():
			_hud.set_active_ship(String(_state.fleet[0].get("ship_id", "ship_hansa_cog")).trim_prefix("ship_"))
		return
	if owned_idx > 0:
		var chosen: Dictionary = _state.fleet[owned_idx]
		_state.fleet.remove_at(owned_idx)
		_state.fleet.push_front(chosen)
	_ship.load_ship(full_id)
	_update_ship_speed_multiplier()
	_refresh_hud_economy()
	_save_current_state()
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


func _update_ship_speed_multiplier() -> void:
	if _ship == null or _state == null:
		return
	var supply_mult := _ProvisionsSystem.get_speed_multiplier(_state.provisions, _state.max_provisions)
	var rig_mult := 1.0
	if not _state.fleet.is_empty():
		rig_mult = _ShipyardSystem.get_rig_speed_multiplier(_state.fleet[0])
	var ad_mult := float(_ads.get_speed_multiplier()) if _ads != null else 1.0
	_ship.set_speed_multiplier(supply_mult * rig_mult * ad_mult)


func _reveal_fog_at_ship() -> void:
	if _ship == null or _state == null:
		return
	var chunk_key := _FogOfWar.pos_to_chunk_key(_ship.global_position)
	if chunk_key == _last_fog_chunk:
		return
	_last_fog_chunk = chunk_key
	var fog_mult := _iap.get_fog_reveal_multiplier(_state.fleet) if _iap != null else 1.0
	var radius := 2 if fog_mult > 1.0 else 1
	_FogOfWar.reveal_around(_state.fog_chunks, _ship.global_position, radius)
	if _fog_overlay != null:
		_fog_overlay.sync_from_chunks(_state.fog_chunks)


func _submit_leaderboard_scores() -> void:
	if _leaderboards == null or _state == null:
		return
	var total_stickers := _ports.size() + DISCOVERY_SITES.size()
	var atlas_pct := _AtlasSystem.get_completion_percent(_state, total_stickers)
	var using_collector := _iap != null and _iap.has_any_collector_ship(_state.fleet)
	_leaderboards.submit_scores(_state, atlas_pct, using_collector)


func _init_tutorial_banner() -> void:
	if _hud == null or _state == null or _state.tutorial_completed:
		return
	var root_vbox := _hud.get_node_or_null("SafeMargin/RootVBox") as VBoxContainer
	if root_vbox == null:
		return

	_tutorial_banner = PanelContainer.new()
	_tutorial_banner.name = "TutorialBanner"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.960784, 0.921569, 0.839216, 0.96)
	style.border_color = Color(0.784314, 0.490196, 0.231373, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	_tutorial_banner.add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	_tutorial_banner.add_child(hbox)

	_tutorial_label = Label.new()
	_tutorial_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_label.add_theme_color_override("font_color", Color(0.168627, 0.129412, 0.094118, 1.0))
	_tutorial_label.add_theme_font_size_override("font_size", 15)
	hbox.add_child(_tutorial_label)

	var skip_btn := Button.new()
	skip_btn.name = "SkipButton"
	skip_btn.text = tr("TUTORIAL_SKIP")
	skip_btn.custom_minimum_size = Vector2(88, 48)
	skip_btn.pressed.connect(_complete_tutorial)
	hbox.add_child(skip_btn)

	root_vbox.add_child(_tutorial_banner)
	root_vbox.move_child(_tutorial_banner, 1)
	_tutorial_step = 1
	_update_tutorial_banner()


func _update_tutorial_banner() -> void:
	if _tutorial_label == null:
		return
	match _tutorial_step:
		1:
			_tutorial_label.text = tr("TUTORIAL_STEP_1")
		2:
			_tutorial_label.text = tr("TUTORIAL_STEP_2")
		_:
			_tutorial_label.text = tr("TUTORIAL_STEP_3")


func _complete_tutorial() -> void:
	if _state == null:
		return
	_state.tutorial_completed = true
	if not _state.atlas_stickers.has("tutorial_first_voyage"):
		_state.atlas_stickers.append("tutorial_first_voyage")
	if _tutorial_banner != null:
		_tutorial_banner.visible = false
	_save_current_state()


func _spawn_cloud_walls() -> void:
	if not ResourceLoader.exists(CLOUD_WALL_PATH):
		return
	var packed := load(CLOUD_WALL_PATH) as PackedScene
	if packed == null:
		return
	var root := Node3D.new()
	root.name = "CloudWalls"
	add_child(root)
	for i in CLOUD_WALL_SPOTS.size():
		var spot: Dictionary = CLOUD_WALL_SPOTS[i]
		var seg := packed.instantiate() as Node3D
		if seg == null:
			continue
		seg.name = "CloudWall_%d" % i
		seg.position = spot["pos"]
		seg.rotation.y = float(spot["rot_y"])
		_apply_clay_shader(seg)
		root.add_child(seg)


func _spawn_discoveries() -> void:
	var root := Node3D.new()
	root.name = "HiddenDiscoveries"
	add_child(root)
	_discovery_nodes.clear()
	for site in DISCOVERY_SITES:
		var site_id := String(site["id"])
		var model_path := String(site["model"])
		var node: Node3D = null
		if ResourceLoader.exists(model_path):
			var packed := load(model_path) as PackedScene
			if packed != null:
				node = packed.instantiate() as Node3D
		if node == null:
			node = Node3D.new()
		node.name = site_id
		node.position = site["pos"]
		_apply_clay_shader(node)
		root.add_child(node)
		_discovery_nodes.append({"id": site_id, "pos": site["pos"], "node": node})


func _check_nearby_discoveries() -> void:
	if _ship == null or _state == null:
		return
	var ship_pos := _ship.global_position
	var changed := false
	for site in _discovery_nodes:
		var site_id := String(site["id"])
		if _state.discovered_secrets.has(site_id):
			continue
		var site_pos: Vector3 = site["pos"]
		if Vector2(ship_pos.x - site_pos.x, ship_pos.z - site_pos.z).length() <= DISCOVERY_RADIUS:
			_state.discovered_secrets.append(site_id)
			_AtlasSystem.award_discovery_sticker(_state, site_id)
			changed = true
	if changed:
		_save_current_state()


func _refresh_home_port_props() -> void:
	if _state == null:
		return
	if _home_props_root == null:
		_home_props_root = Node3D.new()
		_home_props_root.name = "HomePortProps"
		add_child(_home_props_root)
	for child in _home_props_root.get_children():
		_home_props_root.remove_child(child)
		child.queue_free()

	var home_port := _find_port_by_id(_state.home_port_id)
	if home_port.is_empty():
		return
	var base_pos: Vector3 = home_port["position"]
	var offsets := {
		"warehouse": Vector3(-1.4, 0.0, 0.8),
		"drydock": Vector3(1.4, 0.0, 0.8),
		"monuments": Vector3(0.0, 0.0, -1.4),
	}
	var model_keys := {
		"warehouse": "warehouse",
		"drydock": "drydock",
		"monuments": "monument",
	}
	for building in _HomePortSystem.BUILDINGS:
		var lv := clampi(int(_state.home_buildings.get(building, 0)), 0, _HomePortSystem.MAX_BUILDING_LEVEL)
		if lv <= 0:
			continue
		var path := HOME_PROP_TEMPLATE % [String(model_keys[building]), lv]
		if not ResourceLoader.exists(path):
			continue
		var packed := load(path) as PackedScene
		if packed == null:
			continue
		var prop := packed.instantiate() as Node3D
		if prop == null:
			continue
		prop.name = "Home_%s_Lv%d" % [building.capitalize(), lv]
		prop.position = base_pos + offsets[building]
		_apply_clay_shader(prop)
		_home_props_root.add_child(prop)
