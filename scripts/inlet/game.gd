extends Node2D
const Course := preload("res://scripts/inlet/crossing.gd")
const Backdrop := preload("res://scripts/inlet/coast.gd")
const BoatArt := preload("res://scripts/inlet/launch_art.gd")
const Water := preload("res://scripts/inlet/surf.gd")
const HUD := preload("res://scripts/inlet/hud.gd")
const Sea := preload("res://scripts/inlet/swell.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
const Track := preload("res://scripts/inlet/helm.gd")
const SLOT := "user://inlet-times.cfg"
var sound := preload("res://scripts/inlet/sound.gd").new()
var hud: HUD
var coast: Backdrop
var back: Water
var spray: Water
var run: Course
var route := 0
var boat := 0
var mode := 3
var menu := true
var frozen := false
var assist := false
var muted := false
var pilot := ""
var zoomed := false
var timer := 0.0
var records := ConfigFile.new()
var _old_size := Vector2i.ZERO
var _old_mode: Window.ContentScaleMode
var _old_aspect: Window.ContentScaleAspect
var _clock := 0.0
var _x := 0.0
var _y := 0.0
var _zoom := 1.0
var _shake := 0.0
var _bg: CanvasLayer
var _last_theme := -1
var _record := false
var _quick := false
var _path := ""
var _file: FileAccess
var _last_write := 0
var _finish_wait := 0.0
var _camera_ready := false
var _started := 0
var _ticks := 0
var _micros := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sound)
	var win := get_window()
	_old_size = win.content_scale_size
	_old_mode = win.content_scale_mode
	_old_aspect = win.content_scale_aspect
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	win.content_scale_size = Vector2i(640,360)
	win.title = "PixelBoats  /  BREAKWATER"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg = CanvasLayer.new()
	_bg.layer = -8
	add_child(_bg)
	var top := CanvasLayer.new()
	top.layer = 12
	add_child(top)
	hud = HUD.new()
	hud.ui = self
	top.add_child(hud)
	if FileAccess.file_exists(SLOT): records.load(SLOT)
	for arg in OS.get_cmdline_user_args():
		var val := arg.get_slice("=",1)
		match arg.get_slice("=",0):
			"--course": route = clampi(val.to_int(),0,2)
			"--launch": boat = clampi(val.to_int(),0,2)
			"--helm": mode = clampi(val.to_int(),0,3)
			"--demo":
				if val in ["full","care"]: pilot = val
			"--capture": _record = true
			"--quick": _quick = true
			"--mute": muted = true
	sound.set_muted(muted)
	_build(pilot=="" and not _quick)

func _exit_tree() -> void:
	get_tree().paused = false
	get_viewport().canvas_transform = Transform2D.IDENTITY
	get_window().content_scale_size = _old_size
	get_window().content_scale_mode = _old_mode
	get_window().content_scale_aspect = _old_aspect
	get_window().title = str(ProjectSettings.get_setting("application/config/name"))
	_close()

func _close() -> void:
	if _file:
		_file.close()
		_file = null

func _build(dock: bool) -> void:
	_close()
	if is_instance_valid(run):
		remove_child(run)
		run.queue_free()
	assist = false
	menu = dock
	frozen = false
	get_tree().paused = false
	_finish_wait = 0
	_camera_ready = false
	_shake = 0
	_ticks = 0
	_micros = 0
	_last_write = -1
	if _last_theme != route:
		if coast: coast.queue_free()
		coast = Backdrop.new()
		_bg.add_child(coast)
		coast.setup(route)
		_last_theme = route
	run = Course.new()
	run.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(run)
	run.prepare(route,boat)
	run.hull.helm.mode = mode
	for near: bool in [false,true]:
		var art := BoatArt.new()
		art.boat = run.hull
		art.near = near
		art.z_index = 2 if near else -1
		run.hull.add_child(art)
	back = Water.new()
	back.z_index = -3
	run.add_child(back)
	back.setup(run,false)
	spray = Water.new()
	spray.z_index = 4
	run.add_child(spray)
	spray.setup(run,true)
	if _record and not menu:
		_file = FileAccess.open("user://drive.csv",FileAccess.WRITE)
		if _file: _file.store_line("tick,x,y,vx,vy,angle,omega,air,wet,impact,aboard,neutral,gain,step_us,elapsed_us,fps")
	print("INLET ",route," ",boat," ",mode," ",pilot," ",menu)
	_started = Time.get_ticks_usec()
	_camera(1.0)
	if not dock: sound.cue("start")

func best() -> float:
	return records.get_value("rides","%d_%d_%d"%[route,boat,mode],0.0)

func _end() -> void:
	var elapsed := (Time.get_ticks_usec() - _started)*0.000001
	print("FINISH ",JSON.stringify({"result":run.done,"aboard":run.crew.aboard(),"ticks":run.tick,
		"speed":run.fastest,"max_air":run.max_air,"slam":run.worst,"angle":run.peak,"stars":run.stars,
		"seconds":elapsed,"drive_us":_micros/maxi(_ticks,1)}))
	_close()
	if run.done=="HOME" and run.crew.aboard()==2 and pilot=="" and (best()==0.0 or best()>run.tick/60.0):
		records.set_value("rides","%d_%d_%d"%[route,boat,mode],run.tick/60.0)
		if records.save(SLOT)!=OK: push_warning("Best time could not be saved.")
	sound.cue("win" if run.done=="HOME" else "loss")
	_finish_wait = 1.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var choice: int = hud.click(event.position)
		if choice: _key(choice)
	if event is InputEventKey and event.pressed and not event.echo: _key(event.keycode)

func _pause(enable: bool) -> void:
	frozen = enable
	get_tree().paused = enable
	hud.queue_redraw()

func _key(key: int) -> void:
	if key==KEY_M:
		muted = not muted
		sound.set_muted(muted)
		hud.queue_redraw()
		return
	if key==KEY_ESCAPE:
		if menu: get_tree().quit()
		else:
			pilot = ""
			_build(true)
		return
	if key==KEY_R:
		_build(false)
		return
	if key==KEY_C: zoomed = not zoomed
	if key==KEY_P and not menu and run.done=="":
		_pause(not frozen)
		return
	if menu:
		sound.cue("switch")
		match key:
			KEY_1, KEY_2, KEY_3: route = key-KEY_1
			KEY_LEFT: route = (route+2)%3
			KEY_RIGHT: route = (route+1)%3
			KEY_TAB: boat = (boat+1)%3
			KEY_H: mode = (mode+1)%4
			KEY_ENTER, KEY_SPACE, KEY_W, KEY_UP, KEY_F, KEY_G:
				pilot = "full" if key==KEY_F else ("care" if key==KEY_G else "")
				_build(false)
				return
			_: return
		_build(true)
	elif run.done!="":
		if key == KEY_ENTER:
			pilot = ""
			_build(false)
		elif key == KEY_TAB:
			pilot = ""
			_build(true)
	elif key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_SHIFT,KEY_SPACE]:
		pilot = ""
		if key==KEY_SPACE: assist = not assist
		elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]: assist = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(run) and not menu and run.done=="" and pilot=="": _pause(true)

func _physics_process(delta: float) -> void:
	if frozen or not run: return
	if run.done!="":
		if _finish_wait>0.0:
			_finish_wait -= delta
			# Keep the hull and any ejected riders moving through the splash.
			run.hull.sail(run.sea,delta,0,0,false)
			run.crew.tick(delta,false)
			run.splash = run.crew.splash_positions()
			spray.tick(delta)
			if _finish_wait<=0.0:
				_finish_wait = 0.0
				get_tree().paused = true
				hud.queue_redraw()
		return
	var gas := 0.0
	var steer := 0.0
	var brace := false
	if not menu:
		brace = Input.is_key_pressed(KEY_SHIFT)
		gas = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		steer = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		if assist: gas = 0.72
		if pilot == "full": gas = 1.0
		elif pilot == "care":
			gas = 0.70
			steer = clampf((-0.1-run.hull.rotation)*2.0-run.hull.angular_velocity*0.4,-1.0,1.0)
			brace = true
	var t := Time.get_ticks_usec()
	var n := run.crew.aboard()
	var old_gate := run.split
	var rising := run.hull.air_time
	run.step(gas,steer,brace)
	if not menu:
		if n>run.crew.aboard(): sound.cue("overboard")
		if old_gate!=run.split: sound.cue("gate")
		if run.hull.impact>0.32: sound.cue("splash",minf(run.hull.impact*0.8,1))
		if rising<0.25 and run.hull.air_time>=0.25: sound.cue("air")
		if not run.splash.is_empty(): sound.cue("splash",0.65)
	spray.tick(delta)
	var step := Time.get_ticks_usec()-t
	if menu or not run.launched: return
	_ticks+=1
	_micros+=step
	var b := run.hull
	if b.impact>0.64: _shake = minf(4.8,3.0*b.impact)
	if _file:
		_file.store_line("%d,%.4f,%.4f,%.3f,%.3f,%.4f,%.3f,%.3f,%.3f,%.3f,%d,%.3f,%.3f,%d,%d,%.0f"%[
			run.tick,b.position.x,b.position.y,b.linear_velocity.x,b.linear_velocity.y,b.rotation,b.angular_velocity,
			b.air_time,b.wet,b.impact,run.crew.aboard(),b.helm.datum,b.helm.authority,step,t-_started,Engine.get_frames_per_second()])
	if run.done!="": _end()

func _camera(dt: float) -> void:
	var b := run.hull
	var z := (1.75 if menu else (1.65 if zoomed else 1.28))
	var follow := 0.40 if menu else 0.36
	var alpha := 1.0 if not _camera_ready else 1.0-exp(-dt*6.0)
	_zoom = lerpf(_zoom,z,alpha)
	_x = lerpf(_x,b.position.x-(260 if menu else 234)/_zoom,alpha)
	_y = lerpf(_y,Sea.LEVEL+(b.position.y-Sea.LEVEL)*follow-(215 if menu else 224)/_zoom,alpha)
	_camera_ready = true
	_shake = maxf(0.0,_shake-dt*17.0)
	var shift := Vector2(-_x,-_y)*_zoom+Vector2(sin(timer*113),cos(timer*74))*_shake
	get_viewport().canvas_transform = Transform2D(0.0,Vector2.ONE*_zoom,0.0,shift.round())
	var skyline := 167.0 if menu else 171.0+(Sea.LEVEL-_y-224.0/_zoom)*_zoom*0.23
	coast.advance(_x+320.0/_zoom,skyline,timer)
	for w in [back,spray]:
		w.left = floorf(_x)-1
		w.horizon = (skyline+1.0-shift.y)/_zoom
		w.clock = timer
		w.queue_redraw()
	hud.queue_redraw()

func _process(dt: float) -> void:
	sound.mix_drive(run.hull.pilot.throttle,absf(run.hull.linear_velocity.x),run.hull.grip,not frozen and not menu and run.done=="")
	if frozen: return
	timer+=dt
	_camera(dt)
	if _record and not menu and run.tick!=_last_write and ((run.tick%60==0 and run.done=="") or (run.done!="" and _finish_wait==0.0)):
		_last_write = run.tick
		var t := run.tick
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://inlet_%05d.png"%t)
