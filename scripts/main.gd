extends Control
## Entry scene. Starts a new run: the opening story scene, then the first race.


func _ready() -> void:
	GameState.start_run()
