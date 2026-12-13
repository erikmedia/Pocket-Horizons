extends Node
## Boot scene: transitions to the Phase 1 playable ocean world.

func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/world/ocean_world.tscn")
