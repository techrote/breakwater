extends SceneTree

const Sea := preload("res://scripts/inlet/swell.gd")
const Coast = preload("res://scripts/inlet/coast.gd")
func _initialize() -> void:
	for theme in Sea.NAMES.size():
		var c = Coast.new()
		var start = Time.get_ticks_usec()
		c.setup(theme)
		print("THEME ", theme, " setup us ", Time.get_ticks_usec()-start)
		var layers = []
		for i in 4:
			layers.append(c._raster(i))
		for x in [170,2200]:
			c.advance(x,190,0.0)
			var screen := Image.create(640,235,false,Image.FORMAT_RGBA8)
			for i in 4:
				screen.blend_rect(layers[i],Rect2i(c._offset(i),0,640,layers[i].get_height()),Vector2i(0,208-layers[i].get_height()))
			screen.fill_rect(Rect2i(0,191,640,44),Color(["268dab","c56b73","3d6a82","456358","473e72"][Sea.THEMES[theme]]))
			screen.resize(1280,470,Image.INTERPOLATE_NEAREST)
			screen.save_png("user://%d-%d.png"%[theme,x])
		c.free()
	quit()
