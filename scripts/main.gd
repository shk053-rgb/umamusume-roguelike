extends Control
## Entry scene. Goes to the title screen (or, with --perf-race, runs the frame-rate probe).


func _ready() -> void:
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if args.has("--perf-race"):
		var bot: Node = load("res://scripts/debug/perf_bot.gd").new()
		get_tree().root.add_child.call_deferred(bot)
		return
	GameState.go_to("title:")
