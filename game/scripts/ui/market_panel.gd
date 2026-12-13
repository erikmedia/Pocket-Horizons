extends Control

signal closed()
signal trade_executed()

const _GoodCatalog := preload("res://scripts/economy/good_catalog.gd")
const _MarketPricing := preload("res://scripts/economy/market_pricing.gd")
const _GameState := preload("res://scripts/core/game_state.gd")

const DEFAULT_MARGIN_LEFT := 24
const DEFAULT_MARGIN_TOP := 48
const DEFAULT_MARGIN_RIGHT := 24
const DEFAULT_MARGIN_BOTTOM := 32
const PROVISIONS_COST_PER_UNIT := 2

const INK_COLOR := Color(0.168627, 0.129412, 0.094118, 1.0)
const MUTED_INK_COLOR := Color(0.360784, 0.286275, 0.219608, 1.0)
const ACCENT_COLOR := Color(0.784314, 0.490196, 0.231373, 1.0)
const FORBIDDEN_COLOR := Color(0.658824, 0.196078, 0.14902, 1.0)
const ROW_BG_COLOR := Color(0.92549, 0.87451, 0.776471, 0.95)
const ROW_BORDER_COLOR := Color(0.721569, 0.623529, 0.490196, 1.0)

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var port_name_label: Label = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/TitleVBox/PortNameLabel
@onready var wallet_label: Label = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/TitleVBox/WalletLabel
@onready var done_button: Button = $SafeMargin/MainPanel/ContentVBox/HeaderHBox/DoneButton
@onready var cravings_label: Label = $SafeMargin/MainPanel/ContentVBox/CravingsPanel/CravingsLabel
@onready var provisions_label: Label = $SafeMargin/MainPanel/ContentVBox/ProvisionsRow/ProvisionsLabel
@onready var top_up_button: Button = $SafeMargin/MainPanel/ContentVBox/ProvisionsRow/TopUpButton
@onready var goods_scroll: ScrollContainer = $SafeMargin/MainPanel/ContentVBox/GoodsScroll
@onready var goods_list: VBoxContainer = $SafeMargin/MainPanel/ContentVBox/GoodsScroll/GoodsList

var _port: Dictionary = {}
var _state: _GameState = null
var _goods: Array[Dictionary] = []
var _taboos: Array[Dictionary] = []
var _ads = null
var _ad_boost_button: Button = null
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
	top_up_button.pressed.connect(_on_top_up_pressed)
	cravings_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var content_vbox := $SafeMargin/MainPanel/ContentVBox
	var ad_row := HBoxContainer.new()
	ad_row.name = "AdBoostRow"
	ad_row.add_theme_constant_override("separation", 8)
	_ad_boost_button = _make_trade_button("Ad: Sell +25%", 132, false, _on_ad_boost_pressed)
	_ad_boost_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ad_boost_button.visible = false
	ad_row.add_child(_ad_boost_button)
	var ad_buy_btn := _make_trade_button("Ad: Buy -25%", 126, false, _on_ad_buy_pressed)
	ad_buy_btn.name = "AdBuyButton"
	ad_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad_buy_btn.visible = false
	ad_row.add_child(ad_buy_btn)
	var ad_spd_btn := _make_trade_button("Ad: +25% Spd", 128, false, _on_ad_speed_pressed)
	ad_spd_btn.name = "AdSpeedButton"
	ad_spd_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ad_spd_btn.visible = false
	ad_row.add_child(ad_spd_btn)
	content_vbox.add_child(ad_row)
	content_vbox.move_child(ad_row, 3)


func open_for_port(
	port: Dictionary,
	state: _GameState,
	goods: Array[Dictionary],
	taboos: Array[Dictionary],
	ads_service = null
) -> void:
	_port = port
	_state = state
	_goods = goods
	_taboos = taboos
	_ads = ads_service
	_refresh_all()
	visible = true


func _refresh_all() -> void:
	if _state == null or _port.is_empty():
		return

	var port_name := String(_port.get("name", "Port"))
	var port_region := String(_port.get("region", ""))
	port_name_label.text = "%s — %s" % [port_name, _format_region_name(port_region)]
	wallet_label.text = "Gold: %dg  •  Cargo: %d / %d" % [
		_state.gold,
		_state.get_used_cargo(),
		_state.get_total_cargo_capacity(),
	]

	_refresh_cravings_banner()
	_refresh_provisions_row()
	_rebuild_goods_list()


func _refresh_cravings_banner() -> void:
	var ptype := String(_port.get("port_type", "trade"))
	if ptype == "waystation":
		cravings_label.text = "Provision Waystation — Food & Water Resupply Only"
		return
	if ptype == "black_market":
		cravings_label.text = "Smuggler Cove — Black Market (1.6× on Prohibited Goods)"
		return
	var port_id := String(_port.get("id", ""))
	var cravings := _state.market_state.get_cravings(port_id) if _state.market_state != null else []
	if cravings.is_empty():
		cravings_label.text = "Port Cravings: None"
		return

	var name_by_id: Dictionary = {}
	for g in _goods:
		name_by_id[String(g.get("id", ""))] = String(g.get("name", ""))

	var parts: PackedStringArray = []
	for c in cravings:
		var gid := String(c.get("good_id", ""))
		var bonus_pct := int(round(float(c.get("bonus", 0.0)) * 100.0))
		var gname := String(name_by_id.get(gid, gid))
		parts.append("%s (+%d%%)" % [gname, bonus_pct])

	cravings_label.text = "Port Cravings: " + ", ".join(parts)


func _refresh_provisions_row() -> void:
	var cur := int(floor(_state.provisions))
	var max_p := int(ceil(_state.max_provisions))
	provisions_label.text = "Provisions: %d / %d" % [cur, max_p]

	var needed := int(ceil(maxf(0.0, _state.max_provisions - _state.provisions)))
	var max_affordable := _state.gold / PROVISIONS_COST_PER_UNIT
	var units := mini(needed, max_affordable)
	if needed <= 0:
		top_up_button.text = "Full"
		top_up_button.disabled = true
	elif units <= 0:
		top_up_button.text = "Top Up (%dg)" % (needed * PROVISIONS_COST_PER_UNIT)
		top_up_button.disabled = true
	else:
		top_up_button.text = "Top Up (%dg)" % (units * PROVISIONS_COST_PER_UNIT)
		top_up_button.disabled = false

	var ad_row := $SafeMargin/MainPanel/ContentVBox.get_node_or_null("AdBoostRow")
	var ad_buy_btn := ad_row.get_node_or_null("AdBuyButton") as Button if ad_row != null else null
	var ad_spd_btn := ad_row.get_node_or_null("AdSpeedButton") as Button if ad_row != null else null
	if ad_row != null:
		ad_row.visible = (_ads != null)
	if _ad_boost_button != null:
		if _ads == null:
			_ad_boost_button.visible = false
			if ad_buy_btn != null:
				ad_buy_btn.visible = false
			if ad_spd_btn != null:
				ad_spd_btn.visible = false
		else:
			_ad_boost_button.visible = true
			if _ads.next_trade_buff == "sell_25":
				_ad_boost_button.text = "Sell +25% Ready"
				_ad_boost_button.disabled = true
			elif not _ads.can_watch_ad():
				_ad_boost_button.text = "Ad Limit"
				_ad_boost_button.disabled = true
			else:
				_ad_boost_button.text = "Ad: Sell +25%"
				_ad_boost_button.disabled = false
			if ad_buy_btn != null:
				ad_buy_btn.visible = true
				ad_buy_btn.text = "Buy -25% Ready" if _ads.next_trade_buff == "buy_25" else "Ad: Buy -25%"
				ad_buy_btn.disabled = (_ads.next_trade_buff == "buy_25") or (not _ads.can_watch_ad())
			if ad_spd_btn != null:
				ad_spd_btn.visible = true
				var spd_active: bool = _ads.speed_buff_remaining > 0.0
				ad_spd_btn.text = "Spd +25% Active" if spd_active else "Ad: +25% Spd"
				ad_spd_btn.disabled = spd_active or (not _ads.can_watch_ad())


func _rebuild_goods_list() -> void:
	for child in goods_list.get_children():
		goods_list.remove_child(child)
		child.queue_free()

	var ptype := String(_port.get("port_type", "trade"))
	if ptype == "waystation":
		goods_scroll.visible = false
		return
	goods_scroll.visible = true
	var is_black_market := (ptype == "black_market")

	var port_id := String(_port.get("id", ""))
	var port_region := String(_port.get("region", ""))
	var port_sub_region := String(_port.get("sub_region", ""))

	var sorted_goods := _goods.duplicate()
	sorted_goods.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_id := String(a.get("id", ""))
		var b_id := String(b.get("id", ""))
		var a_owned := 1 if int(_state.cargo.get(a_id, 0)) > 0 else 0
		var b_owned := 1 if int(_state.cargo.get(b_id, 0)) > 0 else 0
		if a_owned != b_owned:
			return a_owned > b_owned
		var a_crave := 1 if (_state.market_state != null and _state.market_state.get_craving_bonus(port_id, a_id) > 0.0) else 0
		var b_crave := 1 if (_state.market_state != null and _state.market_state.get_craving_bonus(port_id, b_id) > 0.0) else 0
		if a_crave != b_crave:
			return a_crave > b_crave
		return String(a.get("name", "")) < String(b.get("name", ""))
	)

	for good in sorted_goods:
		var good_id := String(good.get("id", ""))
		if good_id.is_empty():
			continue

		var owned := int(_state.cargo.get(good_id, 0))
		var raw_forbidden := _GoodCatalog.is_forbidden(port_region, port_sub_region, good_id, _taboos)
		if is_black_market and not raw_forbidden and owned <= 0:
			continue
		var is_forbidden := false if is_black_market else raw_forbidden
		var origin_norm := _normalize_origin_region(String(good.get("origin_region", "")))
		var regional_mult := _MarketPricing.get_regional_multiplier(origin_norm, port_region)
		var market_index := _state.market_state.get_index(port_id, good_id) if _state.market_state != null else 1.0
		var craving_bonus := 0.60 if (is_black_market and raw_forbidden) else (_state.market_state.get_craving_bonus(port_id, good_id) if _state.market_state != null else 0.0)
		var base_price := float(good.get("base_price", 10))

		var buy_price := _MarketPricing.compute_price(base_price, regional_mult, market_index, is_forbidden, 0.0)
		var sell_price := _MarketPricing.compute_price(base_price, regional_mult, market_index, is_forbidden, craving_bonus)

		var row_panel := PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", _row_style)

		var row_vbox := VBoxContainer.new()
		row_vbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(row_vbox)

		var top_hbox := HBoxContainer.new()
		top_hbox.add_theme_constant_override("separation", 10)
		row_vbox.add_child(top_hbox)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(36, 36)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_path := "res://assets/icons/goods/goods_%s.png" % good_id
		if ResourceLoader.exists(icon_path):
			icon_rect.texture = load(icon_path) as Texture2D
		top_hbox.add_child(icon_rect)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_theme_constant_override("separation", 2)
		top_hbox.add_child(info_vbox)

		var name_label := Label.new()
		var display_name := String(good.get("name", good_id))
		if craving_bonus > 0.0 and not is_forbidden:
			display_name += "  ★ +%d%%" % int(round(craving_bonus * 100.0))
		name_label.text = display_name
		name_label.add_theme_color_override("font_color", ACCENT_COLOR if (craving_bonus > 0.0 and not is_forbidden) else INK_COLOR)
		name_label.add_theme_font_size_override("font_size", 19)
		info_vbox.add_child(name_label)

		var meta_label := Label.new()
		if is_forbidden:
			meta_label.text = "Own: %d  •  $0 FORBIDDEN" % owned
			meta_label.add_theme_color_override("font_color", FORBIDDEN_COLOR)
		else:
			meta_label.text = "Own: %d  •  Buy: %dg  |  Sell: %dg" % [owned, buy_price, sell_price]
			meta_label.add_theme_color_override("font_color", MUTED_INK_COLOR)
		meta_label.add_theme_font_size_override("font_size", 16)
		info_vbox.add_child(meta_label)

		var btn_hbox := HBoxContainer.new()
		btn_hbox.add_theme_constant_override("separation", 6)
		row_vbox.add_child(btn_hbox)

		var free_cargo := _state.get_free_cargo()
		var can_buy_1 := (not is_forbidden) and buy_price > 0 and free_cargo >= 1 and _state.gold >= buy_price
		var can_buy_10 := (not is_forbidden) and buy_price > 0 and free_cargo >= 1 and _state.gold >= buy_price
		var can_sell := (not is_forbidden) and owned > 0 and sell_price > 0

		for spec in [
			["Buy 1", 72, not can_buy_1, _on_buy_pressed.bind(good_id, 1, buy_price)],
			["Buy 10", 78, not can_buy_10, _on_buy_pressed.bind(good_id, 10, buy_price)],
			["Sell 1", 72, not can_sell, _on_sell_pressed.bind(good_id, 1, sell_price)],
			["Sell 10", 78, not can_sell, _on_sell_pressed.bind(good_id, 10, sell_price)],
			["Sell All", 82, not can_sell, _on_sell_pressed.bind(good_id, owned, sell_price)],
		]:
			var b := _make_trade_button(spec[0], spec[1], spec[2], spec[3])
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_hbox.add_child(b)

		goods_list.add_child(row_panel)


func _make_trade_button(label_text: String, min_w: int, is_disabled: bool, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, 48)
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


func _on_buy_pressed(good_id: String, qty: int, unit_price: int) -> void:
	if _state == null or _port.is_empty() or unit_price <= 0:
		return
	var free_cargo := _state.get_free_cargo()
	var target_qty := mini(qty, free_cargo)
	if target_qty <= 0:
		return

	var port_id := String(_port.get("id", ""))
	var port_region := String(_port.get("region", ""))
	var good_entry := _find_good_entry(good_id)
	var base_price := float(good_entry.get("base_price", 20))
	var reg_mult := _MarketPricing.get_regional_multiplier(
		_normalize_origin_region(String(good_entry.get("origin_region", ""))),
		port_region
	)
	var craving_bonus := _state.market_state.get_craving_bonus(port_id, good_id) if _state.market_state != null else 0.0

	var buy_bonus := 0.25 if (_ads != null and _ads.next_trade_buff == "buy_25" and craving_bonus <= 0.0) else 0.0
	var remaining := target_qty
	var total_bought := 0
	var total_cost := 0
	while remaining > 0:
		var chunk := mini(10, remaining)
		var idx := _state.market_state.get_index(port_id, good_id) if _state.market_state != null else 1.0
		var chunk_unit_price := _MarketPricing.compute_price(base_price, reg_mult, idx, false, 0.0)
		if buy_bonus > 0.0:
			chunk_unit_price = maxi(1, roundi(float(chunk_unit_price) * (1.0 - buy_bonus)))
		var max_afford := _state.gold / maxi(1, chunk_unit_price)
		chunk = mini(chunk, max_afford)
		if chunk <= 0:
			break
		var added := _state.add_cargo(good_id, chunk)
		if added <= 0:
			break
		_state.gold -= added * chunk_unit_price
		total_cost += added * chunk_unit_price
		total_bought += added
		remaining -= added
		if _state.market_state != null:
			_state.market_state.record_purchase(port_id, good_id, added)

	if total_bought <= 0:
		return
	if buy_bonus > 0.0 and _ads != null:
		_ads.consume_trade_bonus(false, craving_bonus > 0.0)
	_refresh_all()
	trade_executed.emit()


func _on_sell_pressed(good_id: String, qty: int, unit_price: int) -> void:
	if _state == null or _port.is_empty() or unit_price <= 0:
		return
	var owned := int(_state.cargo.get(good_id, 0))
	var remaining := mini(qty, owned)
	if remaining <= 0:
		return

	var port_id := String(_port.get("id", ""))
	var port_region := String(_port.get("region", ""))
	var good_entry := _find_good_entry(good_id)
	var base_price := float(good_entry.get("base_price", 20))
	var reg_mult := _MarketPricing.get_regional_multiplier(
		_normalize_origin_region(String(good_entry.get("origin_region", ""))),
		port_region
	)
	var craving_bonus := _state.market_state.get_craving_bonus(port_id, good_id) if _state.market_state != null else 0.0
	var sell_bonus := 0.25 if (_ads != null and _ads.next_trade_buff == "sell_25" and craving_bonus <= 0.0) else 0.0

	var total_sold := 0
	var total_earned := 0
	while remaining > 0:
		var chunk := mini(10, remaining)
		var idx := _state.market_state.get_index(port_id, good_id) if _state.market_state != null else 1.0
		var chunk_unit_price := _MarketPricing.compute_price(base_price, reg_mult, idx, false, craving_bonus)
		if sell_bonus > 0.0:
			chunk_unit_price = roundi(float(chunk_unit_price) * (1.0 + sell_bonus))
		var removed := _state.remove_cargo(good_id, chunk)
		if removed <= 0:
			break
		_state.gold += removed * chunk_unit_price
		total_earned += removed * chunk_unit_price
		total_sold += removed
		remaining -= removed
		if _state.market_state != null:
			_state.market_state.record_sale(port_id, good_id, removed)

	if total_sold <= 0:
		return
	if sell_bonus > 0.0 and _ads != null:
		_ads.consume_trade_bonus(true, craving_bonus > 0.0)
	if sell_bonus <= 0.0:
		_state.best_single_profit = maxi(_state.best_single_profit, total_earned)
	_refresh_all()
	trade_executed.emit()


func _on_ad_boost_pressed() -> void:
	if _ads == null:
		return
	if _ads.watch_trade_boost("sell_25"):
		_refresh_all()


func _on_ad_buy_pressed() -> void:
	if _ads == null:
		return
	if _ads.watch_trade_boost("buy_25"):
		_refresh_all()


func _on_ad_speed_pressed() -> void:
	if _ads == null:
		return
	if _ads.watch_speed_boost():
		_refresh_all()
		trade_executed.emit()


func _find_good_entry(good_id: String) -> Dictionary:
	for g in _goods:
		if String(g.get("id", "")) == good_id:
			return g
	return {}


func _on_top_up_pressed() -> void:
	if _state == null:
		return
	var needed := int(ceil(maxf(0.0, _state.max_provisions - _state.provisions)))
	var max_affordable := _state.gold / PROVISIONS_COST_PER_UNIT
	var units := mini(needed, max_affordable)
	if units <= 0:
		return
	_state.gold -= units * PROVISIONS_COST_PER_UNIT
	_state.provisions = minf(_state.max_provisions, _state.provisions + float(units))
	_refresh_all()
	trade_executed.emit()


func _on_done_pressed() -> void:
	visible = false
	closed.emit()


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


static func _normalize_origin_region(origin: String) -> String:
	var low := origin.strip_edges().to_lower()
	if low.contains("ottoman"):
		return "ottoman_arabia_persia"
	if low.contains("india"):
		return "india_sea"
	if low.contains("east asia") or low.contains("east_asia"):
		return "east_asia"
	if low.contains("africa"):
		return "africa"
	return "europe"


static func _format_region_name(region_id: String) -> String:
	match region_id:
		"europe":
			return "Europe"
		"ottoman_arabia_persia":
			return "Ottoman, Arabia & Persia"
		"india_sea":
			return "India & SEA"
		"east_asia":
			return "East Asia"
		"africa":
			return "Africa"
		_:
			return region_id.capitalize()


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
