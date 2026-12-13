extends Node
## Boot scene: routes to main_menu if age_verified is true in user://app_prefs.json, else age_screen.

const APP_PREFS_PATH := "user://app_prefs.json"
const MAIN_MENU_SCENE := "res://scenes/main/main_menu.tscn"
const AGE_SCREEN_SCENE := "res://scenes/main/age_screen.tscn"


func _ready() -> void:
	var next_scene := AGE_SCREEN_SCENE
	if FileAccess.file_exists(APP_PREFS_PATH):
		var file := FileAccess.open(APP_PREFS_PATH, FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			file.close()
			if parsed is Dictionary and bool(parsed.get("age_verified", false)):
				next_scene = MAIN_MENU_SCENE
	get_tree().change_scene_to_file.call_deferred(next_scene)
