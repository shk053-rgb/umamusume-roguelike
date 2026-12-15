extends Control
## Entry scene. Goes to the title screen.


func _ready() -> void:
	GameState.go_to("title:")
