extends SceneTree
const Game := preload("res://scripts/inlet/game.gd")

func _initialize() -> void:
	_boot.call_deferred()

func _boot() -> void:
	var game := Game.new()
	root.add_child(game)
	current_scene = game
