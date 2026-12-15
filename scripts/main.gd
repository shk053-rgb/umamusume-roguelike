extends Control
## Entry scene. For now it jumps straight into the first race prototype.


func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/race/race.tscn")
