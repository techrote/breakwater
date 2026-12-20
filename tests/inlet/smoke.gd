extends SceneTree

const Coast = preload("res://scripts/inlet/coast.gd")
var c := Coast.new()
var count := 0
var draws := 0

func _initialize() -> void:
	root.add_child(c)
	c.draw.connect(_observe)
func _observe() -> void:
	draws += 1
func _process(_delta: float) -> bool:
	if count % 50 == 0:
		c.setup((count / 50) % 3)
	var t := float(count%50) / 50.0
	c.advance(-20 + t * 4120, 165 + t * 83, t * 24.0)
	count += 1
	RenderingServer.force_draw(false)
	if count == 150:
		print("150 updates, ", draws, " draws")
		quit()
	return false
