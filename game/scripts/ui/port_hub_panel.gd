extends Control

signal closed()
signal state_changed()

const _GameState := preload("res://scripts/core/game_state.gd")
const _ContractsSystem := preload("res://scripts/systems/contracts_system.gd")
const _ShipyardSystem := preload("res://scripts/systems/shipyard_system.gd")
const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")
const _HomePortSystem := preload("res://scripts/systems/home_port_system.gd")
const _AtlasSystem := preload("res://scripts/systems/atlas_system.gd")
const _IapService := preload("res://scripts/services/iap_service.gd")
const _LeaderboardService := preload("res://scripts/services/leaderboard_service.gd")

const DEFAULT_MARGIN_LEFT := 24
const DEFAULT_MARGIN_TOP := 48
const DEFAULT_MARGIN_RIGHT := 24
const DEFAULT_MARGIN_BOTTOM := 32

const INK_COLOR := Color(0.168627, 0.129412, 0.094118, 1.0)
const MUTED_INK_COLOR := Color(0.360784, 0.286275, 0.219608, 1.0)
const ACCENT_COLOR := Color(0.784314, 0.490196, 0.231373, 1.0)
const ROW_BG_COLOR := Color(0.92549, 0.87451, 0.776471, 0.95)
const ROW_BORDER_COLOR := Color(0.721569, 0.623529, 0.490196, 1.0)

enum Tab {
	CONTRACTS,
	SHIPYARD,
	HOME_PORT,
	ATLAS,
}

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var port_name_label: Label = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/TitleVBox/PortNameLabel
@onready var rank_fame_label: Label = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/TitleVBox/RankFameLabel
@onready var wallet_label: Label = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/TitleVBox/WalletLabel
@onready var done_button: Button = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/DoneButton

@onready var contracts_tab_btn: Button = $SafeMargin/MainPanel/ContentVBox/TabBar/ContractsTabButton
@onready var shipyard_tab_btn: Button = $SafeMargin/MainPanel/ContentVBox/TabBar/ShipyardTabButton
@onready var home_port_tab_btn: Button = $SafeMargin/MainPanel/ContentVBox/TabBar/HomePortTabButton
@onready var atlas_tab_btn: Button = $SafeMargin/MainPanel/ContentVBox/TabBar/AtlasTabButton

@onready var notice_panel: PanelContainer = $SafeMargin/MainPanel/ContentVBox/NoticePanel
@onready var notice_label: Label = $SafeMargin/MainPanel/ContentVBox/NoticePanel/NoticeLabel
@onready var body_list: VBoxContainer = $SafeMargin/MainPanel/ContentVBox/BodyScroll/BodyList

var _port: Dictionary = {}
var _state: _GameState = null
var _templates: Array[Dictionary] = []
var _total_stickers: int = 33
var _active_tab: int = Tab.CONTRACTS
var _board_cache_port_id: String = ""
var _board_cache: Array[Dictionary] = []
var _notice_text: String = ""
var _ads = null
var _iap = null

var _row_style: StyleBoxFlat
var _btn_normal_style: StyleBoxFlat
var _btn_hover_style: StyleBoxFlat
var _btn_pressed_style: StyleBoxFlat
var _btn_disabled_style: StyleBoxFlat


func _ready() -> void:
	visible = false
	_init_styles()
	_apply_safe_area_margins()
	get_viewport().size_changed.connect(_apply_safe_area_margins)

	done_button.pressed.connect(_on_done_pressed)
	contracts_tab_btn.pressed.connect(_select_tab.bind(Tab.CONTRACTS))
	shipyard_tab_btn.pressed.connect(_select_tab.bind(Tab.SHIPYARD))
	home_port_tab_btn.pressed.connect(_select_tab.bind(Tab.HOME_PORT))
	atlas_tab_btn.pressed.connect(_select_tab.bind(Tab.ATLAS))


func open_for_port(
	port: Dictionary,
	state: _GameState,
	templates: Array[Dictionary],
	total_stickers: int,
	ads_service = null,
	iap_service = null
) -> void:
	_port = port
	_state = state
	_templates = templates
	_total_stickers = maxi(1, total_stickers)
	_ads = ads_service
	_iap = iap_service
	_notice_text = ""

	var port_id := String(_port.get("id", ""))
	var is_waystation := String(_port.get("port_type", "trade")) == "waystation"
	var day_bucket: int = (_state.day - 1) / 3 if _state != null else 0
	var cache_key := "%s_%d" % [port_id, day_bucket]
	if port_id.is_empty() or is_waystation:
		_board_cache_port_id = ""
		_board_cache.clear()
	elif cache_key != _board_cache_port_id:
		_board_cache_port_id = cache_key
		var rank_info := _ContractsSystem.get_rank_for_rep(_state.guild_rep if _state != null else 0)
		var board_rng := RandomNumberGenerator.new()
		board_rng.seed = hash(cache_key)
		_board_cache = _ContractsSystem.generate_port_board(port_id, int(rank_info["rank"]), _templates, board_rng)

	_sync_tab_buttons()
	_refresh_all()
	visible = true


func _select_tab(tab: int) -> void:
	_active_tab = tab
	_notice_text = ""
	_sync_tab_buttons()
	_refresh_all()


func _sync_tab_buttons() -> void:
	contracts_tab_btn.set_pressed_no_signal(_active_tab == Tab.CONTRACTS)
	shipyard_tab_btn.set_pressed_no_signal(_active_tab == Tab.SHIPYARD)
	home_port_tab_btn.set_pressed_no_signal(_active_tab == Tab.HOME_PORT)
	atlas_tab_btn.set_pressed_no_signal(_active_tab == Tab.ATLAS)


func _refresh_all() -> void:
	if _state == null:
		return

	var port_id := String(_port.get("id", ""))
	var port_name := String(_port.get("name", "At Sea"))
	port_name_label.text = "%s — Port Hub" % port_name if not port_id.is_empty() else "Captain's Log — At Sea"

	var rank_info := _ContractsSystem.get_rank_for_rep(_state.guild_rep)
	rank_fame_label.text = "Rank %d: %s  •  Rep: %d  •  Fame: %d" % [
		int(rank_info["rank"]),
		String(rank_info["title"]),
		_state.guild_rep,
		_state.fame,
	]
	wallet_label.text = "Gold: %dg  •  Cargo: %d / %d" % [
		_state.gold,
		_state.get_used_cargo(),
		_state.get_total_cargo_capacity(),
	]

	if _notice_text.is_empty():
		notice_panel.visible = false
	else:
		notice_label.text = _notice_text
		notice_panel.visible = true

	for child in body_list.get_children():
		body_list.remove_child(child)
		child.queue_free()

	match _active_tab:
		Tab.CONTRACTS:
			_build_contracts_tab(port_id)
		Tab.SHIPYARD:
			_build_shipyard_tab(port_id, int(rank_info["rank"]))
		Tab.HOME_PORT:
			_build_home_port_tab(port_id)
		Tab.ATLAS:
			_build_atlas_tab(port_id, rank_info)


func _build_contracts_tab(port_id: String) -> void:
	_add_section_header("Active Contracts (%d / %d)" % [_state.active_contracts.size(), _ContractsSystem.MAX_ACTIVE_CONTRACTS])
	if _state.active_contracts.is_empty():
		_add_info_row("No active contracts. Accept one from a Port Board.")
	else:
		for c in _state.active_contracts:
			var good_id := String(c.get("good_id", "")).replace("_", " ").capitalize()
			var dest_id := String(c.get("dest_port_id", "")).capitalize()
			var title := String(c.get("title", "Delivery"))
			var reward := int(c.get("reward_gold", 0))
			var rep := int(c.get("reward_rep", 0))
			var express_days := int(c.get("express_days", 0))
			var accepted_day := int(c.get("accepted_day", _state.day))
			var days_left := express_days - (_state.day - accepted_day)
			var express_str := ""
			if express_days > 0:
				express_str = ("  |  Express: %dd left (+%dg)" % [days_left, int(c.get("express_bonus_gold", 0))]) if days_left > 0 else "  |  Express expired"
			_add_info_row(
				"%s\nDeliver %d× %s -> %s\nReward: %dg + %d Rep%s" % [
					title, int(c.get("qty", 1)), good_id, dest_id, reward, rep, express_str
				]
			)

	_add_section_header("Port Contract Board")
	if port_id.is_empty() or String(_port.get("port_type", "trade")) == "waystation":
		_add_info_row("Dock at a trade port to browse new contracts.")
		return
	if _ads != null:
		_add_action_row(
			"Need fresh contracts? (%d / %d ads today)" % [_ads.ads_watched_today, _ads.MAX_DAILY_ADS],
			"Ad: Reroll Board",
			152,
			not _ads.can_watch_ad(),
			_on_reroll_board_pressed.bind(port_id)
		)
	if _board_cache.is_empty():
		_add_info_row("No contracts available at this port.")
		return

	var at_limit := _state.active_contracts.size() >= _ContractsSystem.MAX_ACTIVE_CONTRACTS
	for c in _board_cache:
		var cid := String(c.get("id", ""))
		var already_active := _has_active_contract(cid)
		var good_id := String(c.get("good_id", "")).replace("_", " ").capitalize()
		var dest_id := String(c.get("dest_port_id", "")).capitalize()
		var title := String(c.get("title", "Contract"))
		var text := "%s\n%d× %s -> %s  •  %dg + %d Rep" % [
			title, int(c.get("qty", 1)), good_id, dest_id, int(c.get("reward_gold", 0)), int(c.get("reward_rep", 0))
		]
		var btn_text := "Accepted" if already_active else "Accept"
		var disabled := at_limit or already_active
		_add_action_row(text, btn_text, 112, disabled, _on_accept_contract.bind(c))


func _build_shipyard_tab(port_id: String, captain_rank: int) -> void:
	var is_docked := not port_id.is_empty() and String(_port.get("port_type", "trade")) != "waystation"
	_add_section_header("Your Fleet (%d / %d)" % [_state.fleet.size(), _GameState.MAX_FLEET_SIZE])

	for i in _state.fleet.size():
		var entry: Dictionary = _state.fleet[i]
		var ship_id := String(entry.get("ship_id", ""))
		var spec := _ShipCatalog.get_ship(ship_id)
		var ship_name := String(spec.get("name", ship_id))
		var tier := int(spec.get("tier", 1))
		var upgrades: Variant = entry.get("upgrades", {})
		var up_dict: Dictionary = upgrades if upgrades is Dictionary else {}

		var card := _make_row_panel()
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 8)
		card.add_child(vbox)

		var top_hbox := HBoxContainer.new()
		top_hbox.add_theme_constant_override("separation", 8)
		vbox.add_child(top_hbox)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.text = "%s (Tier %d  •  Crew: %d)" % [ship_name, tier, int(entry.get("crew", 0))]
		title_lbl.add_theme_color_override("font_color", INK_COLOR)
		title_lbl.add_theme_font_size_override("font_size", 18)
		top_hbox.add_child(title_lbl)

		if i > 0:
			top_hbox.add_child(_make_button("Flagship", 104, false, _on_set_flagship.bind(i)))

		if _state.fleet.size() > 1:
			@warning_ignore("integer_division")
			var refund := int(spec.get("cost", 0)) / 2
			top_hbox.add_child(_make_button("Sell (+%dg)" % refund, 120, not is_docked, _on_sell_ship.bind(i)))

		var slots_hbox := HBoxContainer.new()
		slots_hbox.add_theme_constant_override("separation", 6)
		vbox.add_child(slots_hbox)

		for slot in _ShipyardSystem.UPGRADE_SLOTS:
			var lv := clampi(int(up_dict.get(slot, 1)), 1, _ShipyardSystem.MAX_UPGRADE_LEVEL)
			var cost := _ShipyardSystem.get_upgrade_cost(slot, lv, tier)
			var is_max := lv >= _ShipyardSystem.MAX_UPGRADE_LEVEL
			var label_str := "%s Lv%d\n%s" % [
				slot.capitalize(),
				lv,
				"Max" if is_max else "%dg" % cost,
			]
			var disabled := (not is_docked) or is_max or (_state.gold < cost)
			var btn := _make_button(label_str, 0, disabled, _on_upgrade_slot.bind(i, slot))
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slots_hbox.add_child(btn)

		body_list.add_child(card)

	_add_section_header("Shipyard Catalog")
	if not is_docked or String(_port.get("port_type", "trade")) == "waystation":
		_add_info_row("Dock at a trade port to buy ships or install upgrades.")
		return

	@warning_ignore("integer_division")
	var max_tier := 1 + (maxi(1, captain_rank) - 1) / 2
	var ships_dict := _ShipCatalog.load_ships()
	var ship_list: Array[Dictionary] = []
	for sid in ships_dict.keys():
		ship_list.append(ships_dict[sid])
	ship_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("tier", 1)) != int(b.get("tier", 1)):
			return int(a.get("tier", 1)) < int(b.get("tier", 1))
		return int(a.get("cost", 0)) < int(b.get("cost", 0))
	)

	var fleet_full := _state.fleet.size() >= _GameState.MAX_FLEET_SIZE
	for s in ship_list:
		var sid := String(s.get("id", ""))
		if sid.begins_with("ship_collector_"):
			continue
		var tier := int(s.get("tier", 1))
		var cost := int(s.get("cost", 0))
		var cap := int(s.get("cargo_capacity", 0))
		var knots := float(s.get("base_knots", 5.0))
		var unlocked := tier <= max_tier
		var text := "%s (T%d)  •  %.1f kt  •  Cargo %d\nCost: %dg%s" % [
			String(s.get("name", sid)),
			tier,
			knots,
			cap,
			cost,
			"" if unlocked else "  [Requires Rank %d]" % (1 + (tier - 1) * 2),
		]
		var disabled := (not is_docked) or fleet_full or (not unlocked) or (_state.gold < cost)
		var btn_label := "Full" if fleet_full else ("Locked" if not unlocked else "Buy")
		_add_action_row(text, btn_label, 108, disabled, _on_buy_ship.bind(sid, captain_rank))

	if _iap != null:
		_add_section_header("Collector Ships (IAP)")
		var all_owned := true
		for c_sid in _IapService.COLLECTOR_SHIP_SKUS.keys():
			if not _iap.is_owned(String(c_sid)):
				all_owned = false
				break
		if not all_owned:
			_add_action_row(
				"Collector Bundle (All 4 Ships)\n+15% Cargo, +10% Speed, +20% Fog Reveal",
				"$%.2f" % _IapService.BUNDLE_PRICE,
				120,
				false,
				_on_buy_collector_sku.bind(_IapService.BUNDLE_SKU)
			)
		for c_sid_key in _IapService.COLLECTOR_SHIP_SKUS.keys():
			var c_sid := String(c_sid_key)
			var spec := _ShipCatalog.get_ship(c_sid)
			var cname := String(spec.get("name", c_sid))
			var c_knots := float(spec.get("base_knots", 6.5))
			var c_cap := int(spec.get("cargo_capacity", 50))
			var price := float(_IapService.COLLECTOR_SHIP_SKUS[c_sid])
			var c_text := "%s  •  %.1f kt  •  Cargo %d\nCollector Edition (+10%% Speed)" % [cname, c_knots, c_cap]
			if _iap.is_owned(c_sid):
				var in_fleet := _has_ship_in_fleet(c_sid)
				var btn_lbl := "In Fleet" if in_fleet else ("Fleet Full" if fleet_full else "Claim")
				_add_action_row(c_text, btn_lbl, 120, in_fleet or fleet_full, _on_claim_collector_ship.bind(c_sid))
			else:
				_add_action_row(c_text, "$%.2f" % price, 120, false, _on_buy_collector_sku.bind(c_sid))


func _build_home_port_tab(port_id: String) -> void:
	var home_name := _state.home_port_id.capitalize()
	_add_section_header("Home Port: %s" % home_name)

	if port_id != _state.home_port_id:
		_add_info_row("Home Port Only — Sail to %s to upgrade buildings or manage your Warehouse." % home_name)
		return

	# Warehouse
	var wh_lv := clampi(int(_state.home_buildings.get("warehouse", 0)), 0, _HomePortSystem.MAX_BUILDING_LEVEL)
	var wh_cap := _HomePortSystem.get_warehouse_capacity(wh_lv)
	var wh_used := _HomePortSystem.get_warehouse_used(_state)
	var wh_cost := _HomePortSystem.get_upgrade_cost("warehouse", wh_lv)
	var wh_text := "Warehouse (Lv. %d / %d)\nStored: %d / %d units" % [wh_lv, _HomePortSystem.MAX_BUILDING_LEVEL, wh_used, wh_cap]
	_add_action_row(
		wh_text,
		"Max" if wh_lv >= _HomePortSystem.MAX_BUILDING_LEVEL else "Upgrade (%dg)" % wh_cost,
		152,
		wh_lv >= _HomePortSystem.MAX_BUILDING_LEVEL or _state.gold < wh_cost,
		_on_upgrade_building.bind("warehouse")
	)

	# Drydock
	var dd_lv := clampi(int(_state.home_buildings.get("drydock", 0)), 0, _HomePortSystem.MAX_BUILDING_LEVEL)
	var dd_cost := _HomePortSystem.get_upgrade_cost("drydock", dd_lv)
	var tow_pct := int(round(_HomePortSystem.get_tow_discount(dd_lv) * 100.0))
	var repair_note := "Free home repairs active" if _HomePortSystem.has_free_home_repairs(dd_lv) else "Upgrade to Lv.1 for free home repairs"
	var dd_text := "Drydock (Lv. %d / %d)\n%s  •  Tow Discount: %d%%" % [dd_lv, _HomePortSystem.MAX_BUILDING_LEVEL, repair_note, tow_pct]
	_add_action_row(
		dd_text,
		"Max" if dd_lv >= _HomePortSystem.MAX_BUILDING_LEVEL else "Upgrade (%dg)" % dd_cost,
		152,
		dd_lv >= _HomePortSystem.MAX_BUILDING_LEVEL or _state.gold < dd_cost,
		_on_upgrade_building.bind("drydock")
	)

	# Monuments
	var mon_lv := clampi(int(_state.home_buildings.get("monuments", 0)), 0, _HomePortSystem.MAX_BUILDING_LEVEL)
	var mon_cost := _HomePortSystem.get_upgrade_cost("monuments", mon_lv)
	var next_fame := 25 * (mon_lv + 1)
	var mon_text := "Monuments (Lv. %d / %d)\nGrants Fame on upgrade (+%d Fame next)" % [
		mon_lv,
		_HomePortSystem.MAX_BUILDING_LEVEL,
		next_fame if mon_lv < _HomePortSystem.MAX_BUILDING_LEVEL else 0,
	]
	_add_action_row(
		mon_text,
		"Max" if mon_lv >= _HomePortSystem.MAX_BUILDING_LEVEL else "Upgrade (%dg)" % mon_cost,
		152,
		mon_lv >= _HomePortSystem.MAX_BUILDING_LEVEL or _state.gold < mon_cost,
		_on_upgrade_building.bind("monuments")
	)

	# Warehouse Staging (Contract Goods + Cargo / Stored Goods)
	_add_section_header("Warehouse Staging (%d / %d)" % [wh_used, wh_cap])
	var staged_ids: Array[String] = []
	for c in _state.active_contracts:
		var gid := String(c.get("good_id", ""))
		if not gid.is_empty() and not staged_ids.has(gid):
			staged_ids.append(gid)
	for gid in _state.cargo.keys():
		var s := String(gid)
		if not staged_ids.has(s):
			staged_ids.append(s)
	for gid in _state.warehouse_cargo.keys():
		var s := String(gid)
		if not staged_ids.has(s):
			staged_ids.append(s)

	if staged_ids.is_empty():
		_add_info_row("No cargo or contract goods to stage.")
	else:
		var free_wh := maxi(0, wh_cap - wh_used)
		var free_ship := _state.get_free_cargo()
		for gid in staged_ids:
			var ship_qty := int(_state.cargo.get(gid, 0))
			var wh_qty := int(_state.warehouse_cargo.get(gid, 0))
			var card := _make_row_panel()
			var hbox := HBoxContainer.new()
			hbox.add_theme_constant_override("separation", 8)
			card.add_child(hbox)

			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "%s\nShip: %d  •  Warehouse: %d" % [gid.replace("_", " ").capitalize(), ship_qty, wh_qty]
			lbl.add_theme_color_override("font_color", INK_COLOR)
			lbl.add_theme_font_size_override("font_size", 16)
			hbox.add_child(lbl)

			hbox.add_child(_make_button("Deposit 5", 104, ship_qty <= 0 or free_wh <= 0, _on_deposit_wh.bind(gid, 5)))
			hbox.add_child(_make_button("Withdraw 5", 112, wh_qty <= 0 or free_ship <= 0, _on_withdraw_wh.bind(gid, 5)))
			body_list.add_child(card)


func _build_atlas_tab(port_id: String, rank_info: Dictionary) -> void:
	var pct := _AtlasSystem.get_completion_percent(_state, _total_stickers)
	_add_section_header("Grand Atlas")
	_add_info_row(
		"Completion: %.1f%% (%d / %d stickers)\nFame: %d  •  Captain Rank %d (%s)" % [
			pct,
			_state.atlas_stickers.size(),
			_total_stickers,
			_state.fame,
			int(rank_info["rank"]),
			String(rank_info["title"]),
		]
	)

	_add_section_header("Port Star Rating")
	if port_id.is_empty() or String(_port.get("port_type", "trade")) == "waystation":
		_add_info_row("Dock at a trade port to invest in its Star Rating.")
		return

	var stars := clampi(int(_state.port_stars.get(port_id, 0)), 0, _AtlasSystem.MAX_PORT_STARS)
	var cost := _AtlasSystem.get_port_star_cost(stars)
	var star_icons := "★".repeat(stars) + "☆".repeat(_AtlasSystem.MAX_PORT_STARS - stars)
	var port_name := String(_port.get("name", port_id.capitalize()))
	var text := "%s: %s (%d / %d)\nGrants +%d Fame per star" % [
		port_name, star_icons, stars, _AtlasSystem.MAX_PORT_STARS, _AtlasSystem.PORT_STAR_FAME
	]
	var is_max := stars >= _AtlasSystem.MAX_PORT_STARS
	_add_action_row(
		text,
		"Max" if is_max else "Upgrade (%dg)" % cost,
		152,
		is_max or _state.gold < cost,
		_on_upgrade_port_star.bind(port_id)
	)

	_add_section_header("Leaderboards")
	var using_collector := bool(_iap.has_any_collector_ship(_state.fleet)) if _iap != null else false
	var eligible := _LeaderboardService.compute_eligible_boards(_state, using_collector)
	if eligible.is_empty():
		_add_info_row("Local-only save — not eligible for online leaderboards.")
	else:
		_add_info_row(
			"Eligible Boards (%d): %s\nDistance Sailed: %.0f nm  •  Contracts: %d" % [
				eligible.size(),
				", ".join(eligible),
				_state.distance_sailed,
				_state.contracts_completed,
			]
		)


func _has_active_contract(contract_id: String) -> bool:
	for c in _state.active_contracts:
		if String(c.get("id", "")) == contract_id:
			return true
	return false


func _on_accept_contract(contract: Dictionary) -> void:
	if _state == null:
		return
	if _ContractsSystem.accept_contract(_state.active_contracts, contract, _state.day):
		_notice_text = "Accepted contract: %s" % String(contract.get("title", ""))
		state_changed.emit()
	else:
		_notice_text = "Cannot accept contract (max 3 active or duplicate)."
	_refresh_all()


func _on_upgrade_slot(fleet_index: int, slot: String) -> void:
	if _state == null:
		return
	var res := _ShipyardSystem.upgrade_ship_slot(_state, fleet_index, slot)
	if bool(res.get("ok", false)):
		_notice_text = "Upgraded %s to Lv.%d!" % [slot.capitalize(), int(res.get("new_level", 1))]
		state_changed.emit()
	else:
		_notice_text = "Upgrade failed: %s" % String(res.get("reason", ""))
	_refresh_all()


func _on_buy_ship(ship_id: String, captain_rank: int) -> void:
	if _state == null:
		return
	var res := _ShipyardSystem.buy_ship(_state, ship_id, captain_rank)
	if bool(res.get("ok", false)):
		_notice_text = "Purchased %s!" % ship_id.trim_prefix("ship_").replace("_", " ").capitalize()
		state_changed.emit()
	else:
		_notice_text = "Purchase failed: %s" % String(res.get("reason", ""))
	_refresh_all()


func _on_set_flagship(fleet_index: int) -> void:
	if _state == null or fleet_index <= 0 or fleet_index >= _state.fleet.size():
		return
	var chosen: Dictionary = _state.fleet[fleet_index]
	_state.fleet.remove_at(fleet_index)
	_state.fleet.push_front(chosen)
	_notice_text = "Flagship set to %s!" % String(chosen.get("ship_id", "")).trim_prefix("ship_").replace("_", " ").capitalize()
	state_changed.emit()
	_refresh_all()


func _on_sell_ship(fleet_index: int) -> void:
	if _state == null:
		return
	var res := _ShipyardSystem.sell_ship(_state, fleet_index)
	if bool(res.get("ok", false)):
		var trimmed := int(res.get("trimmed_cargo", 0))
		_notice_text = "Sold ship for %dg%s." % [int(res.get("refund", 0)), " (trimmed %d cargo)" % trimmed if trimmed > 0 else ""]
		state_changed.emit()
	else:
		_notice_text = "Sell failed: %s" % String(res.get("reason", ""))
	_refresh_all()


func _on_upgrade_building(building: String) -> void:
	if _state == null:
		return
	var res := _HomePortSystem.upgrade_building(_state, building)
	if bool(res.get("ok", false)):
		_notice_text = "Upgraded %s to Lv.%d!" % [building.capitalize(), int(res.get("new_level", 1))]
		state_changed.emit()
	else:
		_notice_text = "Upgrade failed: %s" % String(res.get("reason", ""))
	_refresh_all()


func _on_deposit_wh(good_id: String, qty: int) -> void:
	if _state == null:
		return
	var moved := _HomePortSystem.deposit_to_warehouse(_state, good_id, qty)
	if moved > 0:
		_notice_text = "Deposited %d× %s." % [moved, good_id.replace("_", " ")]
		state_changed.emit()
	_refresh_all()


func _on_withdraw_wh(good_id: String, qty: int) -> void:
	if _state == null:
		return
	var moved := _HomePortSystem.withdraw_from_warehouse(_state, good_id, qty)
	if moved > 0:
		_notice_text = "Withdrew %d× %s." % [moved, good_id.replace("_", " ")]
		state_changed.emit()
	_refresh_all()


func _on_upgrade_port_star(port_id: String) -> void:
	if _state == null:
		return
	if _AtlasSystem.upgrade_port_star(_state, port_id):
		_notice_text = "Port upgraded! +%d Fame" % _AtlasSystem.PORT_STAR_FAME
		state_changed.emit()
	_refresh_all()


func _on_reroll_board_pressed(port_id: String) -> void:
	if _ads == null or _state == null:
		return
	if not _ads.watch_contract_reroll():
		_notice_text = "Daily ad limit reached."
		_refresh_all()
		return
	var rank_info := _ContractsSystem.get_rank_for_rep(_state.guild_rep)
	var board_rng := RandomNumberGenerator.new()
	board_rng.seed = hash("%s_%d_%d" % [port_id, _state.day, _ads.ads_watched_today])
	_board_cache = _ContractsSystem.generate_port_board(port_id, int(rank_info["rank"]), _templates, board_rng)
	_notice_text = "Contract board rerolled!"
	_refresh_all()


func _on_buy_collector_sku(sku: String) -> void:
	if _iap == null:
		return
	if _iap.purchase_sku(sku):
		_notice_text = "Unlocked %s!" % sku.trim_prefix("ship_collector_").replace("_", " ").capitalize()
		state_changed.emit()
	_refresh_all()


func _on_claim_collector_ship(ship_id: String) -> void:
	if _state == null or _iap == null or not _iap.is_owned(ship_id):
		return
	if _has_ship_in_fleet(ship_id):
		return
	var res := _ShipyardSystem.buy_ship(_state, ship_id, 99)
	if bool(res.get("ok", false)):
		_notice_text = "Added %s to fleet!" % ship_id.trim_prefix("ship_collector_").replace("_", " ").capitalize()
		state_changed.emit()
	else:
		_notice_text = "Claim failed: %s" % String(res.get("reason", ""))
	_refresh_all()


func _has_ship_in_fleet(ship_id: String) -> bool:
	if _state == null:
		return false
	for entry in _state.fleet:
		if String(entry.get("ship_id", "")) == ship_id:
			return true
	return false


func _on_done_pressed() -> void:
	visible = false
	closed.emit()


func _add_section_header(title: String) -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_color_override("font_color", ACCENT_COLOR)
	lbl.add_theme_font_size_override("font_size", 18)
	body_list.add_child(lbl)


func _add_info_row(text: String) -> void:
	var panel := _make_row_panel()
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", INK_COLOR)
	lbl.add_theme_font_size_override("font_size", 16)
	panel.add_child(lbl)
	body_list.add_child(panel)


func _add_action_row(text: String, btn_text: String, min_w: int, is_disabled: bool, cb: Callable) -> void:
	var panel := _make_row_panel()
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_color_override("font_color", INK_COLOR)
	lbl.add_theme_font_size_override("font_size", 16)
	hbox.add_child(lbl)

	hbox.add_child(_make_button(btn_text, min_w, is_disabled, cb))
	body_list.add_child(panel)


func _make_row_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _row_style)
	return panel


func _make_button(label_text: String, min_w: int, is_disabled: bool, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(maxi(48, min_w), 48)
	btn.disabled = is_disabled
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", INK_COLOR)
	btn.add_theme_color_override("font_hover_color", INK_COLOR)
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.992, 0.969, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.48, 0.40, 0.65))
	btn.add_theme_stylebox_override("normal", _btn_normal_style)
	btn.add_theme_stylebox_override("hover", _btn_hover_style)
	btn.add_theme_stylebox_override("pressed", _btn_pressed_style)
	btn.add_theme_stylebox_override("disabled", _btn_disabled_style)
	btn.pressed.connect(cb)
	return btn


func _init_styles() -> void:
	_row_style = StyleBoxFlat.new()
	_row_style.bg_color = ROW_BG_COLOR
	_row_style.border_color = ROW_BORDER_COLOR
	_row_style.set_border_width_all(1)
	_row_style.set_corner_radius_all(12)
	_row_style.content_margin_left = 12.0
	_row_style.content_margin_right = 12.0
	_row_style.content_margin_top = 10.0
	_row_style.content_margin_bottom = 10.0

	_btn_normal_style = _make_btn_style(Color(0.917647, 0.858824, 0.752941, 1.0), ROW_BORDER_COLOR)
	_btn_hover_style = _make_btn_style(Color(0.882353, 0.8, 0.658824, 1.0), Color(0.619608, 0.505882, 0.368627, 1.0))
	_btn_pressed_style = _make_btn_style(ACCENT_COLOR, Color(0.54902, 0.32549, 0.133333, 1.0))
	_btn_disabled_style = _make_btn_style(Color(0.87, 0.82, 0.73, 0.55), Color(0.75, 0.68, 0.58, 0.55))


static func _make_btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.border_width_bottom = 2
	s.set_corner_radius_all(8)
	s.content_margin_left = 8.0
	s.content_margin_right = 8.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	return s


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
