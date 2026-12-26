extends SceneTree
## Ordinary Palm Cut from the dock. Uses real Game raw-key events only.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var states := {}
var fails := 0
var checks := 0

func _initialize() -> void: main.call_deferred()

func expect(ok: bool, note: String) -> void:
	checks+=1
	if not ok:
		fails+=1
		push_error(note)

func key(k: Key, held: bool) -> void:
	if states.get(k,false)==held: return
	states[k]=held
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=held
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(k: Key) -> void:
	key(k,true)
	key(k,false)

func arm(g: Node, label: String, at: float, settle: int) -> Dictionary:
	if not g.menu: tap(KEY_ESCAPE)
	tap(KEY_ENTER)
	expect(not g.menu and g.run.tick==0 and g.route==0 and g.boat==0 and g.run.crew.aboard()==2 and g.palm_bell_active(),label+" ordinary ranked dock departure")
	for i in settle: await physics_frame
	expect(g.run.tick==0 and g.palm_bell_hint().is_empty(),label+" start stasis does not activate cue")
	var fired := false
	var ignition := -1
	var launch_x := 0.0
	var launch_face := 0.0
	var launch_hint := ""
	var launch_supported := false
	var peak_clearance := 0.0
	var dry := false
	var recovered := false
	var recovered_tick := -1
	var cue_ticks := 0
	var landed_notice := false
	var appeared_unsafe := false
	for i in 1850:
		var b: RigidBody2D = g.run.hull
		var x := b.position.x
		var t: int=g.run.tick
		var hint: String=g.palm_bell_hint()
		if hint.begins_with("RISING"):
			cue_ticks += 1
			if absf(x-g.PALM_BELL_X)>25.0 or not b.get("stern_supported") or not g.run.braced:
				appeared_unsafe = true
		if fired:
			peak_clearance=maxf(peak_clearance,float(g.run.sea.height(x))-b.position.y)
			if float(b.get("air_time"))>=0.15: dry=true
			if dry and not recovered and bool(b.get("stern_supported")) and absf(b.rotation)<0.40:
				recovered=true
				recovered_tick=t
		var pulse: bool = at>0.0 and not fired and x>=at
		if pulse:
			fired=true
			ignition=t
			launch_x=x
			launch_hint=hint
			launch_supported=g._palm_face_ready()
			if label=="timed":
				g.pad_prompt=true
				expect(g.palm_bell_hint()=="RISING / TAP RB","Default controller cue matches right boost shoulder")
				g.pad_swap_shoulders=true
				expect(g.palm_bell_hint()=="RISING / TAP LB","Swapped controller cue matches left boost shoulder")
				g.pad_swap_shoulders=false
				g.pad_prompt=false
				g.frozen=true
				expect(g.palm_bell_hint().is_empty(),"In-course coaching hides under pause")
				g.frozen=false
			launch_face=float(g.run.sea.height(x+15.0))-float(g.run.sea.height(x-15.0))
		key(KEY_W,true)
		key(KEY_CTRL,label=="precision")
		key(KEY_SPACE,true)
		key(KEY_SHIFT,pulse)
		await physics_frame
		if pulse and label=="timed":
			expect(g.run.hull.stern_boost_count==1 and g.palm_bell_hint()=="SETTLE BOW / KEEP BRACE",
				"Actual ignition replaces cue with recovery coaching")
		landed_notice = landed_notice or g.run.toast.begins_with("BELL JUMP LANDED")
		if g.run.done!="": break
	for k: Key in [KEY_W,KEY_CTRL,KEY_SHIFT,KEY_SPACE]: key(k,false)
	var r: Node = g.run
	expect(r.done=="HOME" and not g.palm_bell_active(),label+" crossed full course and cue is cleared")
	expect(not appeared_unsafe,label+" optional prompt never advertised outside support and brace window")
	var row := {"arm":label,"boost":r.hull.stern_boost_count,"crew":r.crew.aboard(),"ticks":r.tick,
		"air":r.max_air,"peak_slam":r.worst,"cue_ticks":cue_ticks,"ignition_tick":ignition,"launch_x":launch_x,
		"launch_face":launch_face,"launch_hint":launch_hint,"launch_supported":launch_supported,"clearance":peak_clearance,"rewet_tick":recovered_tick,"loss":r.loss_cause,
		"first_loss_tick":r.first_loss_tick,"throws":g.salvage.throw_count,"eligible":g._eligible_for_best()}
	var earned: bool=g.palm_jump_cleared()
	row.bell_jump=earned
	row.landed_notice=landed_notice
	var intended := label in ["timed","timed_after_settle"]
	expect(earned==intended,label+" only the actual bell jump and two home earns the mark")
	expect(landed_notice==intended,label+" only the matched live landing gets coaching")
	expect(row.throws==0,label+" no attack used")
	if earned and not OS.get_environment("BREAKWATER_BELL_SHOT").is_empty():
		for i in 120:
			if g._finish_wait<=0.0: break
			await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		expect(root.get_texture().get_image().save_png(OS.get_environment("BREAKWATER_BELL_SHOT"))==OK,"Bell Jump result frame captured")
	print("PALM CUT RAW ",JSON.stringify(row))
	return row

func main() -> void:
	if "--isolated-palm-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Palm Cut test needs an explicit fresh profile")
		quit(2);return
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	expect(g.menu and not g.palm_bell_active(),"No sailing cue in dock")
	var precision: Dictionary=await arm(g,"precision",0.0,0)
	var safe: Dictionary=await arm(g,"braced",0.0,0)
	var jet: Dictionary=await arm(g,"timed",1038.0,0)
	var settled: Dictionary=await arm(g,"timed_after_settle",1048.0,60)
	var too_early: Dictionary=await arm(g,"early_jet",880.0,0)
	for row: Dictionary in [precision,safe]:
		expect(row.crew==2 and row.boost==0 and row.eligible,"No-boost route preserved both passengers and ranking")
	expect(safe.ticks < precision.ticks and safe.peak_slam > precision.peak_slam,"Precision approach trades travel time for gentler impacts")
	for row: Dictionary in [jet,settled]:
		expect(row.boost==1 and row.crew==2 and row.eligible,"One timed jet remained a legitimate two-rider finish")
		expect(row.cue_ticks>0 and row.launch_hint=="RISING / TAP SHIFT" and row.launch_supported and row.launch_face<=-6.0,
			"Native rising-face cue, actual support and the exact launch input agree")
		expect(row.clearance>40.0 and row.rewet_tick>row.ignition_tick+8,"Real airborne trajectory returned to supported upright water")
		expect(row.ticks+30<safe.ticks,"Jet route made a measurable time gain on matched power and brace")
	expect(too_early.boost==1 and too_early.air>1.1 and too_early.crew==2 and too_early.loss=="" and not too_early.launch_hint.begins_with("RISING"),
		"An early jet really goes airborne but time in the air alone cannot eject the braced crew")
	tap(KEY_ESCAPE)
	tap(KEY_B)
	expect(g.practice_run and not g.palm_bell_active(),"No Palm Cut bell in practice")
	tap(KEY_ESCAPE)
	tap(KEY_K)
	tap(KEY_ENTER)
	expect(g.sandbox_run and not g.palm_bell_active(),"No Palm Cut bell in Physics Lab")
	tap(KEY_ESCAPE)
	tap(KEY_6)
	tap(KEY_ENTER)
	expect(g.route==5 and not g.palm_bell_active(),"No Palm Cut bell on other stock routes")
	g.queue_free()
	await process_frame
	print("PALM CUT CHECKS ",checks-fails,"/",checks)
	quit(int(fails>0))
