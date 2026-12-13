class_name AudioManager
extends Node

@export var music_muted: bool = false
@export var sfx_muted: bool = false
@export_range(0.0, 1.0, 0.01) var music_volume: float = 0.8
@export_range(0.0, 1.0, 0.01) var sfx_volume: float = 0.9

@export var stream_music: AudioStream
@export var stream_ui_tap: AudioStream
@export var stream_sail_set: AudioStream
@export var stream_dock: AudioStream
@export var stream_trade: AudioStream
@export var stream_encounter_horn: AudioStream

const DEFAULT_MUSIC_PATH := "res://assets/audio/music/sea_voyage.wav"
const DEFAULT_UI_TAP_PATH := "res://assets/audio/sfx/ui_tap.wav"
const DEFAULT_SAIL_SET_PATH := "res://assets/audio/sfx/sail_set.wav"
const DEFAULT_DOCK_PATH := "res://assets/audio/sfx/dock.wav"
const DEFAULT_TRADE_PATH := "res://assets/audio/sfx/trade.wav"
const DEFAULT_ENCOUNTER_HORN_PATH := "res://assets/audio/sfx/encounter_horn.wav"

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "SfxPlayer"
	add_child(_sfx_player)

	_load_default_streams()
	_apply_music_state()
	_apply_sfx_state()
	if not music_muted and stream_music != null:
		play_music()


func _load_default_streams() -> void:
	if stream_music == null and ResourceLoader.exists(DEFAULT_MUSIC_PATH):
		stream_music = load(DEFAULT_MUSIC_PATH) as AudioStream
	if stream_ui_tap == null and ResourceLoader.exists(DEFAULT_UI_TAP_PATH):
		stream_ui_tap = load(DEFAULT_UI_TAP_PATH) as AudioStream
	if stream_sail_set == null and ResourceLoader.exists(DEFAULT_SAIL_SET_PATH):
		stream_sail_set = load(DEFAULT_SAIL_SET_PATH) as AudioStream
	if stream_dock == null and ResourceLoader.exists(DEFAULT_DOCK_PATH):
		stream_dock = load(DEFAULT_DOCK_PATH) as AudioStream
	if stream_trade == null and ResourceLoader.exists(DEFAULT_TRADE_PATH):
		stream_trade = load(DEFAULT_TRADE_PATH) as AudioStream
	if stream_encounter_horn == null and ResourceLoader.exists(DEFAULT_ENCOUNTER_HORN_PATH):
		stream_encounter_horn = load(DEFAULT_ENCOUNTER_HORN_PATH) as AudioStream


func _on_music_finished() -> void:
	if not music_muted and _music_player != null and _music_player.stream != null:
		_music_player.play()


func set_music_muted(muted: bool) -> void:
	music_muted = muted
	_apply_music_state()


func set_sfx_muted(muted: bool) -> void:
	sfx_muted = muted
	_apply_sfx_state()


func set_music_volume(volume: float) -> void:
	music_volume = clampf(volume, 0.0, 1.0)
	_apply_music_state()


func set_sfx_volume(volume: float) -> void:
	sfx_volume = clampf(volume, 0.0, 1.0)
	_apply_sfx_state()


func play_music(stream: AudioStream = null) -> void:
	if stream != null:
		stream_music = stream
	if stream_music == null or _music_player == null or not _music_player.is_inside_tree():
		return
	if _music_player.stream != stream_music:
		_music_player.stream = stream_music
	_apply_music_state()
	if not music_muted and not _music_player.playing:
		_music_player.play()


func play_ui_tap() -> void:
	_play_sfx(stream_ui_tap)


func play_sail_set() -> void:
	_play_sfx(stream_sail_set)


func play_dock() -> void:
	_play_sfx(stream_dock)


func play_trade() -> void:
	_play_sfx(stream_trade)


func play_encounter_horn() -> void:
	_play_sfx(stream_encounter_horn)


func _play_sfx(stream: AudioStream) -> void:
	if sfx_muted or sfx_volume <= 0.0 or stream == null:
		return
	if _sfx_player == null or not _sfx_player.is_inside_tree():
		return
	_apply_sfx_state()
	_sfx_player.stream = stream
	_sfx_player.play()


func _apply_music_state() -> void:
	if _music_player == null:
		return
	_music_player.stream_paused = music_muted
	if music_muted or music_volume <= 0.0:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(music_volume)


func _apply_sfx_state() -> void:
	if _sfx_player == null:
		return
	if sfx_muted or sfx_volume <= 0.0:
		_sfx_player.volume_db = -80.0
	else:
		_sfx_player.volume_db = linear_to_db(sfx_volume)
