extends Node2D
const Race := preload("res://scripts/inlet/crossing.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const SPRAY_LIMIT := 390
const WATER_SHADER := preload("res://scripts/inlet/water_light.gdshader")
const SURFACE_SAMPLES := 220
const SURFACE_BOTTOM := 550.0
var run: Race
var left := 0.0
var horizon := 190.0
var clock := 0.0
var foreground := false
var rng := RandomNumberGenerator.new()
var foam: Color
var crest: Color
var surf: Color
var blue: Color
var deep: Color
var shine: Color
var drops := PackedVector4Array()
var spans := PackedVector2Array()
var cursor := 0
var _effects_enabled := true
var _light_mesh: MeshInstance2D
var _light_material: ShaderMaterial
var _wave_image: Image
var _wave_texture: ImageTexture
var _sampled_outline := PackedVector2Array()
var _wind := 0.5

func setup(r: Race, front: bool) -> void:
	run = r
	foreground = front
	var id: int = Sea.THEMES[run.sea.route]
	foam = [Color("d2e3df"),Color("e4d9c4"),Color("d4e1e6"),Color("d1e0bf"),Color("c8dce2")][id]
	crest = [Color("92b3b4"),Color("a8a193"),Color("88a9b8"),Color("9eb28c"),Color("7dabb4")][id]
	surf = [Color("477a7e"),Color("5f676d"),Color("3d6079"),Color("55746a"),Color("464769")][id]
	blue = [Color("345d63"),Color("484957"),Color("293f59"),Color("374e4c"),Color("33354d")][id]
	deep = [Color("1d3a44"),Color("2d3040"),Color("182842"),Color("213639"),Color("202337")][id]
	shine = [Color("d7e5ce"),Color("e8c295"),Color("cdd9dc"),Color("e3dab1"),Color("a2d9ce")][id]
	rng.seed = 8279
	if front:
		drops.resize(SPRAY_LIMIT)
		spans.resize(SPRAY_LIMIT)
		_setup_lighting()

func _setup_lighting() -> void:
	_light_mesh = MeshInstance2D.new()
	# Behind the hull, under the original foreground foam and spray.
	# Same effective z as the earlier distant-water node, but later in tree order.
	_light_mesh.z_index = -7
	add_child(_light_mesh)
	_light_material = ShaderMaterial.new()
	_light_material.shader = WATER_SHADER
	_light_material.set_shader_parameter("shoal", surf)
	_light_material.set_shader_parameter("abyss", deep)
	_light_material.set_shader_parameter("wave_light", crest)
	_light_material.set_shader_parameter("sky_light", shine)
	var theme: int = Sea.THEMES[run.sea.route]
	_wind = [0.44, 0.61, 1.0, 0.58, 0.68][theme]
	_light_material.set_shader_parameter("wind", _wind)
	_light_material.set_shader_parameter("reflection_strength", [0.90, 1.14, 0.38, 0.72, 0.45][theme])
	_wave_image = Image.create(SURFACE_SAMPLES, 1, false, Image.FORMAT_RGBAF)
	_wave_texture = ImageTexture.create_from_image(_wave_image)
	_light_material.set_shader_parameter("wave_profile", _wave_texture)
	_light_mesh.material = _light_material
	_light_mesh.visible = _effects_enabled
	var points := PackedVector2Array()
	var optical := PackedVector2Array()
	var indices := PackedInt32Array()
	points.resize(SURFACE_SAMPLES * 2)
	optical.resize(points.size())
	indices.resize((SURFACE_SAMPLES - 1) * 6)
	for i in SURFACE_SAMPLES:
		var x := float(i * 3)
		var v := i * 2
		points[v] = Vector2(x, 0.0)
		points[v + 1] = Vector2(x, SURFACE_BOTTOM)
		optical[v] = Vector2(i, 0.0)
		optical[v + 1] = Vector2(i, 1.0)
		if i == SURFACE_SAMPLES - 1: break
		var k := i * 6
		indices[k] = v
		indices[k + 1] = v + 2
		indices[k + 2] = v + 1
		indices[k + 3] = v + 1
		indices[k + 4] = v + 2
		indices[k + 5] = v + 3
	var attrs := []
	attrs.resize(Mesh.ARRAY_MAX)
	attrs[Mesh.ARRAY_VERTEX] = points
	attrs[Mesh.ARRAY_TEX_UV] = optical
	attrs[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, attrs, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	_light_mesh.mesh = mesh

func set_water_effects(enabled: bool) -> void:
	_effects_enabled = enabled
	if is_instance_valid(_light_mesh):
		_light_mesh.visible = enabled
	queue_redraw()

func _light_water(outline: PackedVector2Array) -> void:
	if outline != _sampled_outline:
		for i in SURFACE_SAMPLES:
			var height := outline[i].y
			var before := outline[maxi(i - 2, 0)].y
			var after := outline[mini(i + 2, SURFACE_SAMPLES - 1)].y
			# Rounded crest + one pixel overlap puts the crisp foam above the mesh.
			var slope := (before - after) / 12.0
			var curl := clampf((before + after - 2.0 * height) * 0.25, -1.0, 1.0)
			_wave_image.set_pixel(i, 0, Color(height + 1.0, slope, curl, 1.0))
		_wave_texture.update(_wave_image)
		_sampled_outline = outline
		_light_mesh.position.x = outline[0].x
		_light_material.set_shader_parameter("wave_origin", outline[0].x)
	_light_material.set_shader_parameter("water_clock", clock)
	_light_material.set_shader_parameter("reflection_x", left + 483.0)

func burst(p: Vector2,n: int,drift: float,speed: float,scale_factor := 1.0) -> void:
	for k in mini(n,80):
		var v := Vector2(drift+rng.randf_range(-speed,speed)*0.63,-speed*rng.randf_range(0.22,1.20))
		drops[cursor] = Vector4(p.x+rng.randf_range(-6,6),p.y+rng.randf_range(-4,2),v.x,v.y)
		spans[cursor] = Vector2(rng.randf_range(0.32,0.91),scale_factor*rng.randf_range(0.6,2.7))
		cursor = (cursor+1)%SPRAY_LIMIT

func tick(dt: float) -> void:
	var b := run.hull
	var f := b.linear_velocity.x
	var power := absf(f)
	var sea := run.sea
	for i in spans.size():
		if spans[i].x <= 0.0: continue
		var p := drops[i]
		spans[i].x -= dt
		p.w += 345*dt
		p.z *= 0.978
		p.x += p.z*dt
		p.y += p.w*dt
		if p.w>0.0 and p.y > sea.height(p.x)+6: spans[i].x=0
		drops[i] = p
	if power>8.0 and b.grip>0.01:
		var p := b.position + Vector2(-55*b.beam,7).rotated(b.rotation)
		burst(Vector2(p.x,sea.height(p.x)),mini(8,1+int(power/30)),-f*0.24,21+power*0.29)
	if b.nose_splash>4.0 and power>20:
		var p := b.position + Vector2(34*b.beam,5).rotated(b.rotation)
		var y := sea.height(p.x)
		if p.y>y-3:
			burst(Vector2(p.x,y),mini(18,1+int(b.nose_splash*0.35)),0.25*f,minf(196,24 + b.nose_splash*3.6))
	if b.impact>0.35:
		burst(b.impact_point,roundi(58*b.impact),f*0.18,110.0+85.0*b.impact,1.7)
	for p: Vector2 in run.splash: burst(p,46,12,103,1.5)

func _rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func _distant() -> void:
	var sky := blue.lerp(crest,0.24)
	_rect(left-2,horizon,648,350,sky)
	for layer in 3:
		var pos := horizon+4 + layer*8.0
		for i in range(-8,650,5):
			var phase := (i+left*(0.14+0.11*layer))*0.064
			var y := pos + (sin(phase+clock*2.0)+cos(phase*0.63+clock*2.6))*(1.2+layer*1.2)
			_rect(left+i,y,6,22,blue.lerp(surf,0.14+layer*0.18))
			if cos(phase+clock*1.8)<-0.45: _rect(left+i,y,6,1,crest.lerp(sky,0.55))
	# Sun path broken into narrow specular bands.
	for k in 54:
		var x := left + 483 + (12+1.13*k)*sin(4.17*k+clock*0.56)
		_rect(x,horizon+fmod(k*7.2+clock*3,46.0),4+int(14*absf(cos(k*0.65+clock))),1,Color(shine,0.54))
	# Sheltered jetty and angular armour stone beyond the sailing lane.
	for zone in [0.0,run.sea.finish+7]:
		var origin: float = zone-375 if zone == 0.0 else zone
		if origin + 465 < left or origin > left+670: continue
		for j in 35:
			var x: float = origin+j*13
			var h := (18 + 6*sin(j*2.9) + 3*cos(j*7.6))*clampf((34.0-j if zone==0.0 else j)/6.0,0.12,1)
			var y := horizon+38-h
			_rect(x,y,14,h+14,deep)
			_rect(x+2,y-3,10,9,blue.darkened(0.34))
			_rect(x+3,y-3,8,2,crest)
			_rect(x,y+7,5,5,blue)
	for n in range(5):
		var x := Race.START + (run.sea.finish-Race.START)*n/4.0
		if x<left-36 or x>left+656:continue
		var y := run.sea.height(x)
		draw_set_transform(Vector2(x,y),sin(x+clock*3)*0.12)
		var c := Color("fe5b30") if n<4 else Color("ffcc39")
		_rect(-7,-8,14,11,deep)
		_rect(-5,-11,10,11,c)
		_rect(-5,-7,10,3,foam)
		_rect(-2,-30,3,20,deep)
		_rect(-2,-32,3,3,shine)
		if n==4 or n==0:
			_rect(-2,-75,3,57,deep)
			for i in 6:
				for j in 3: _rect(-2-i*4,-75+j*4+sin(i+clock*3)*1.4,4,4,foam if (i+j)%2 else deep)

func _water() -> void:
	var sea := run.sea
	var outline := PackedVector2Array()
	var base := (floori(left/3)-2)*3
	for i in SURFACE_SAMPLES:
		var x := float(base+i*3)
		outline.append(Vector2(x,roundf(sea.height(x))))
	var body := outline.duplicate()
	body.append(Vector2(base+660,550))
	body.append(Vector2(base-1,550))
	if _effects_enabled:
		_light_water(outline)
		# A thin translucent tint remains in front of partly submerged riders.
		draw_colored_polygon(body, Color(surf, 0.16))
	else:
		draw_colored_polygon(body,Color(surf,0.58))
		for l in 4:
			var offset := [5,14,32,69][l] as int
			var shade := surf.lerp(deep,[0.17,0.43,0.68,0.91][l])
			for i in range(110):
				var v := outline[i*2]
				var y := v.y + offset + 3.0*sin(v.x*0.084+clock*2.4+l*2.3) + 4*l*sin(v.x*0.032-clock+2.0*l)
				_rect(v.x,y,6,180,Color(shade,0.60 if l==0 else 0.88))
				if sin(v.x*0.083+clock*1.2+l*2) > 0.49:
					_rect(v.x,y,6,1,Color(crest,0.37-l*0.055))
	for i in range(1,219):
		var v := outline[i]
		var steep := v.y-outline[i-1].y
		var ripple := sin(v.x*0.197+clock*3) + 0.6*cos(v.x*0.38-clock)
		var froth := clampf((Sea.LEVEL-v.y-3.0)*0.12+ripple*0.76,0.0,2.7)
		if _effects_enabled:
			var curl := clampf((outline[maxi(i - 3, 0)].y + outline[mini(i + 3, 219)].y - 2.0 * v.y) * 0.16, 0.0, 1.0)
			var facing := 1.0 - smoothstep(-3.0, 1.0, steep)
			var trim := 0.36 + 0.34 * facing + 0.28 * curl
			_rect(v.x, v.y-1, 3, 2+roundf(absf(steep)), crest.lerp(foam, trim * 0.35))
			if froth + curl * 0.78 > 0.53:
				var cap := roundf(froth * 0.72 + curl)
				_rect(v.x, v.y-cap-1, 3, 2+cap, Color(foam, 0.76 + 0.22 * curl))
				_rect(v.x+4, v.y+4+roundf(ripple*2), 3, 1, Color(foam, 0.31 + 0.38 * facing))
			if curl > 0.40 and (i + int(clock * 9.0)) % 4 == 0:
				# Wind blows tiny specks away from a breaking crest. Recompute
				# from world location and clock rather than creating particles.
				var flight := fposmod(clock * (2.1 + _wind) + v.x * 0.127, 1.0)
				_rect(v.x - 4.0 - (8.0 + 12.0 * _wind) * flight, v.y - 2.0 - 8.0 * flight,
					2, 1, Color(foam, (1.0 - flight) * (0.34 + 0.48 * _wind)))
			if ripple < -0.45 and facing > 0.42:
				_rect(v.x-2, v.y+8+roundf(steep)*2, 5, 1, Color(shine, 0.22 * facing))
		else:
			_rect(v.x,v.y-1,3,2+roundf(absf(steep)),crest)
			if froth>0.14:
				_rect(v.x,v.y-1-roundf(froth),3,2+roundf(froth),foam)
				_rect(v.x+4,v.y+4+roundf(ripple*2),3,1,Color(foam,0.62))
			if ripple< -0.45: _rect(v.x-2,v.y+9+roundf(steep)*3,6,1,Color(shine,0.34))
	for j in 183:
		var x := left + fposmod(j*123.6-left*(0.93+j%3*0.06)+clock*(6+j%7),680)-24
		var y := sea.height(x)+15+fposmod(j*22.67 + 2.0*sin(j+clock),132)
		var sheen := clampf(1.0-absf(x-left-492.0)/70,0,1)
		_rect(x,y,1+j%12,1,Color(crest.lerp(shine,sheen),(0.16+sheen*0.48) * (0.37 if _effects_enabled else 1.0)))
	# Persistent bubbly prop wash is purely visual.
	var b := run.hull
	var speed := b.linear_velocity.x
	var prop := b.position+Vector2(-54.0*b.beam,6.0).rotated(b.rotation)
	if speed>6 and b.grip>0.0:
		for j in 65:
			var u := fposmod(clock*1.18+j*0.279,1.0)
			var x := prop.x-speed*u*0.82
			var y := sea.height(x)+sin(j*1.3)*u*17.0 + 2
			_rect(x,y,4+int(17.0*(1-u)),1+j%4,Color(foam,0.82*(1.0-u)))
	for i in spans.size():
		var a := spans[i]
		if a.x <= 0.0: continue
		var p := drops[i]
		var r := ceilf(a.y*minf(1,a.x*3.1))
		_rect(p.x,p.y,r,r+int(absf(p.w)*0.009),Color(foam if i%4 else crest,minf(0.97,a.x*3.1)))

func _draw() -> void:
	if not is_instance_valid(run): return
	if foreground: _water()
	else: _distant()
