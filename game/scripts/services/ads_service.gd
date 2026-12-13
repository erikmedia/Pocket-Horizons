class_name AdsService
extends RefCounted
## Rewarded-ad buff & daily-cap service (GDD §8: max 5/day, no stacking with Cravings).

const MAX_DAILY_ADS := 5
const SPEED_BUFF_SECONDS := 300.0
const SPEED_BUFF_MULT := 1.25

var ads_watched_today: int = 0
var speed_buff_remaining: float = 0.0
var next_trade_buff: String = ""
var is_paused: bool = false


func can_watch_ad() -> bool:
	return ads_watched_today < MAX_DAILY_ADS


func watch_speed_boost() -> bool:
	if not can_watch_ad() or speed_buff_remaining > 0.0:
		return false
	ads_watched_today += 1
	speed_buff_remaining = SPEED_BUFF_SECONDS
	return true


func watch_trade_boost(kind: String) -> bool:
	if kind != "sell_25" and kind != "buy_25":
		return false
	if not can_watch_ad():
		return false
	ads_watched_today += 1
	next_trade_buff = kind
	return true


func watch_contract_reroll() -> bool:
	if not can_watch_ad():
		return false
	ads_watched_today += 1
	return true


func watch_instant_repair() -> bool:
	if not can_watch_ad():
		return false
	ads_watched_today += 1
	return true


func tick(real_delta: float, paused: bool) -> void:
	is_paused = paused
	if not paused and real_delta > 0.0 and speed_buff_remaining > 0.0:
		speed_buff_remaining = maxf(0.0, speed_buff_remaining - real_delta)


func get_speed_multiplier() -> float:
	return SPEED_BUFF_MULT if speed_buff_remaining > 0.0 else 1.0


func consume_trade_bonus(is_sell: bool, has_craving: bool) -> float:
	var expected := "sell_25" if is_sell else "buy_25"
	if next_trade_buff != expected:
		return 0.0
	if has_craving:
		return 0.0
	next_trade_buff = ""
	return 0.25
