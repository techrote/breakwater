extends SceneTree
## Actual stock Dock 51 Game input; the test's intercept calculation is not assistance in the shipped game.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var input := {}
var failures := 0
var checks := 0

func _initialize() -> void: main.call_deferred()

func expect(ok: bool, note: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(note)

func key(code: Key, on: bool) -> void:
	if input.get(code,false)==on: return
	input[code]=on
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func click_world(g: Node, point: Vector2) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=g.get_canvas_transform()*point
	e.global_position=e.position
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func lead(b: RigidBody2D, target: RigidBody2D) -> Vector2:
	var origin:=b.to_global(Vector2(12,-14))
	var offset:=target.global_position-origin
	var velocity:=target.linear_velocity-b.linear_velocity
	var acceleration:=Vector2(0,float(ProjectSettings.get_setting("physics/2d/default_gravity"))*0.65)
	var chosen := Vector2.ZERO
	var best := INF
	for f in range(3,78):
		var dt:=f/60.0
		var travel:=offset+velocity*dt-acceleration*dt*dt*0.5
		var score:=absf(travel.length()-420.0*dt-12.0)
		if score<best:
			best=score
			chosen=travel
	return origin+chosen.normalized()*120.0

func check_native(r: Node, status: Dictionary) -> bool:
	var active: Array[int] = []
	for id: int in r.hazards._bodies:
		if r.hazards._bodies[id].beam: active.append(id)
	if not active.is_empty():
		return status.get("state")=="LOCK" and bool(status.get("lock",false)) and active.has(int(status.get("id",-1)))
	if not status.is_empty() and (status.get("state")=="LOCK" or bool(status.get("lock",false))): return false
	if r.hazards.dock_lock_entered: return false
	return true

func run_arm(g: Node, mode: String, shot_x: float) -> Dictionary:
	if not g.menu: tap(KEY_ESCAPE)
	tap(KEY_5)
	if mode=="no_lock_pass":
		tap(KEY_TAB)
		tap(KEY_TAB)
	tap(KEY_ENTER)
	var r: Node=g.run
	expect(not g.menu and r.tick==0 and g.route==4 and g.boat==(2 if mode=="no_lock_pass" else 0) and g._ranked_origin(), mode+" ordinary campaign dock spawn")
	var seen := {}
	var target_rid := RID()
	var clicked := false
	var provenance := true
	var previous_captures := 0
	var lock_edges := 0
	var hit_tick := -1
	var fire_tick := -1
	var clicked_point := Vector2.ZERO
	var first_pass := -1
	var first_lock := -1
	var lock_ticks := 0
	var first_wreck := -1
	var original_release := -1
	var fired_with_lock := false
	var duty := 0.0
	for i in 3200:
		var h: Node=r.hazards
		var b: RigidBody2D=r.hull
		var status: Dictionary=h.dock_51_readback()
		provenance=provenance and check_native(r,status)
		var state: String=status.get("state","")
		if not state.is_empty():
			if not seen.has(state): seen[state]=r.tick
			if state=="LOCK":
				lock_ticks+=1
				if first_lock<0: first_lock=r.tick
			if state=="DISABLED" or state=="CUT":
				var receipt: Dictionary=h.last_dock_salvage
				provenance=provenance and not receipt.is_empty() and receipt.get("rid")==target_rid and int(receipt.get("id",-1))==0
				first_wreck = int(receipt.get("id",-1))
		# The latch edge is true exactly on a native capture increment.
		if h.dock_lock_entered: lock_edges+=1
		provenance=provenance and bool(h.dock_lock_entered)==(int(h.captures)>previous_captures)
		previous_captures=int(h.captures)
		if first_lock>=0 and original_release<0 and not (state=="LOCK" and int(status.get("id",-1))==0): original_release=r.tick
		var active_first: bool=state=="LOCK" and int(status.get("id",-1))==0
		if not clicked and ((mode=="salvage" and b.position.x>=shot_x) or ((mode.begins_with("wide_") or mode=="late_hit") and active_first)):
			for row: Dictionary in h.targets():
				if int(row.id)!=0: continue
				var target: RigidBody2D=row.body
				target_rid=target.get_rid()
				clicked_point=lead(b,target) if mode!="wide_miss" else b.to_global(Vector2(12,-14))+Vector2(0,120)
				fired_with_lock=active_first
				click_world(g,clicked_point)
				expect(g._throw_input==2 and g._throw_aim.distance_to(clicked_point)<0.1,"Viewport click reached unmodified Game's aim transform")
				clicked=true
				fire_tick=r.tick
				break
		if g.salvage.hit_count>0 and hit_tick<0: hit_tick=r.tick
		if first_pass<0 and b.position.x>=1030.0: first_pass=r.tick
		if mode.begins_with("wide_"):
			var power: float=h.care_throttle(b.position.x)
			var u: float=(-0.10-b.rotation)*3.0-b.angular_velocity*0.45
			key(KEY_A,u<-.09)
			key(KEY_D,u>.09)
			if power>=0.48:
				duty+=(power-.48)/.52
				var full:=duty>=.99999
				if full: duty-=1.0
				key(KEY_CTRL,not full)
				key(KEY_W,true)
			else:
				duty+=power/.48
				var powered:=duty>=.99999
				if powered: duty-=1.0
				key(KEY_CTRL,true)
				key(KEY_W,powered)
		else: key(KEY_W,true)
		key(KEY_SPACE,mode!="unbraced")
		await physics_frame
		if r.done!="": break
	for k: Key in [KEY_W,KEY_SPACE,KEY_A,KEY_D,KEY_CTRL]: key(k,false)
	var h: Node=r.hazards
	var out := {"mode":mode,"crew":r.crew.aboard(),"ticks":r.tick,"status":r.done,
		"capture":h.captures,"launcher_boosts":r.hull.stern_boost_count,"native_contacts":g.salvage.contact_count,
		"throws":g.salvage.throw_count,"hits":g.salvage.hit_count,"wrecks":h.wrecks.duplicate(),"first_wreck":first_wreck,
		"eligible":g._eligible_for_best(),"first_pass":first_pass,"first_lock":first_lock,
		"fire_tick":fire_tick,"hit_tick":hit_tick,"aim":str(clicked_point),"lock_ticks":lock_ticks,
		"original_release":original_release,"fired_with_lock":fired_with_lock,
		"loss":r.loss_cause,"states":seen}
	expect(provenance and lock_edges==int(h.captures), mode+" readback and audio lock edges match native forces")
	expect(r.hull.stern_boost_count==0 and h.fired.size()==3,mode+" all three carriers approached without boost")
	print("DOCK 51 RAW ",JSON.stringify(out))
	return out

func main() -> void:
	if "--isolated-dock-51-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Dock 51 test needs an explicit fresh profile")
		quit(2);return
	var g:=Game.instantiate()
	root.add_child(g)
	await physics_frame
	var nofire: Dictionary=await run_arm(g,"no_fire",0.0)
	var salvage: Dictionary=await run_arm(g,"salvage",620.0)
	var livecut: Dictionary=await run_arm(g,"wide_cut",0.0)
	var livemiss: Dictionary=await run_arm(g,"wide_miss",0.0)
	var late: Dictionary=await run_arm(g,"late_hit",0.0)
	var rampage: Dictionary=await run_arm(g,"unbraced",0.0)
	var escape: Dictionary=await run_arm(g,"no_lock_pass",0.0)
	expect(nofire.status=="HOME" and nofire.crew==2 and nofire.eligible and nofire.throws==0 and nofire.capture==3,
		"Genuine no-fire line carried two even though the tractor actually pulled")
	expect(nofire.states.has_all(["TRACK","WINDUP","SEARCH","LOCK","RELEASE"]) and not nofire.states.has("DISABLED"),"No-fire shows real tracking/searching/locking/recovery, never a fictitious disable")
	expect(salvage.status=="HOME" and salvage.crew==2 and salvage.eligible and salvage.throws==1 and salvage.hits==1,
		"One expected physical mouse throw, still full crew at the finish")
	expect(salvage.capture<nofire.capture and salvage.first_wreck==0 and salvage.hit_tick>salvage.fire_tick and salvage.hit_tick<nofire.first_lock,
		"The aimed first carrier is stopped early, changing its actual tractor outcome")
	expect(livecut.status=="HOME" and livecut.crew==2 and livecut.hits==1 and livecut.states.has("CUT") and livecut.fired_with_lock,
		"A real already-latched carrier is severed by a verified same-body native contact")
	expect(livemiss.status=="HOME" and livemiss.crew==2 and livemiss.hits==0 and not livemiss.states.has("CUT") and livemiss.fired_with_lock,
		"Matched poor aim does not sever an established native lock")
	expect(livecut.original_release+5<livemiss.original_release and livecut.hit_tick==livecut.original_release,
		"Real salvage shortens the natural first tether rather than scripting a release")
	expect(late.status=="HOME" and late.hits==1 and late.fired_with_lock and late.hit_tick>late.original_release and late.states.has("DISABLED") and not late.states.has("CUT"),
		"A throw submitted while locked but impacting after natural release cannot claim severance")
	expect(escape.status=="HOME" and escape.crew==2 and escape.capture==1 and escape.states.has("CLEAR"),
		"Unlatched carrier releases no tether; Rescue Runner actually passed two carriers while never locked")
	expect(rampage.crew<nofire.crew and rampage.throws==0 and not rampage.eligible,
		"Matched unbraced non-fire route fails the full-crew goal")
	tap(KEY_ESCAPE)
	tap(KEY_4)
	tap(KEY_ENTER)
	expect(g.route==3 and g.run.hazards.dock_51_readback().is_empty() and g.run.hazards.dock_51_indicator_text().is_empty(),"No Dock 51 telemetry leaks into Fowl Play")
	g.queue_free()
	await process_frame
	print("DOCK 51 CHECKS ",checks-failures,"/",checks)
	quit(int(failures>0))
