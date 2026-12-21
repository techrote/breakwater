extends SceneTree
## Raw keyboard on ordinary Black Cape launches; all arms use the real Game and Rapier.
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
const ROUTE := 14
const CAPE := 3540.0
var pressed := {}
var failures := 0
var checks := 0

func _initialize() -> void: main.call_deferred()

func key(code: Key, on: bool) -> void:
	if pressed.get(code,false)==on: return
	pressed[code]=on
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code,true)
	key(code,false)

func expect(ok: bool, why: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func arm(boat: int, label: String, coast_ticks: int, settle: int) -> Dictionary:
	var g:=Game.instantiate()
	root.add_child(g)
	g.sound.set_muted(true)
	await physics_frame
	tap(KEY_E)
	tap(KEY_E)
	tap(KEY_3)
	for i in boat: tap(KEY_TAB)
	tap(KEY_ENTER)
	var r: Node=g.run
	var b: Node=r.hull
	var origin: bool=not g.menu and g.route==ROUTE and g.boat==boat and g._ranked_origin() and r.tick==0 and r.crew.aboard()==2
	for i in settle: await physics_frame
	var prefix:=HashingContext.new()
	prefix.start(HashingContext.HASH_SHA256)
	var first_loss := -1
	var loss_x := -1.0
	var cape_tick := -1
	var cape_entry := []
	var cape_max_angle := 0.0
	var cape_max_slam := 0.0
	var cape_min_wet := 1.0
	var cape_air_samples := 0
	var ship := b.get_instance_id()
	var crew: int = r.crew.get_instance_id()
	var max_ticks := 3500
	var coast_used := 0
	var unbraced_samples := 0
	var pace_ticks := 0
	var route_markers_at_cape := -1
	var contacts_at_cape := -1
	var previous := 2
	var stable := true
	for i in max_ticks:
		if r.done!="": break
		stable=stable and r.hull.get_instance_id()==ship and r.crew.get_instance_id()==crew
		var after_cape: bool=b.position.x>=CAPE or cape_tick>=0
		if cape_tick<0:
			prefix.update(var_to_bytes([r.tick,b.position,b.linear_velocity,b.rotation,b.angular_velocity,b.wet,b.impact,r.crew.aboard(),r.hazards.fired,r.hazards.contacts]))
		var angle: float=absf(b.rotation)
		if after_cape:
			if cape_tick<0:
				cape_tick=r.tick
				cape_entry=[b.position.x,b.position.y,b.linear_velocity.x,b.linear_velocity.y,b.rotation,b.wet,r.crew.aboard()]
				route_markers_at_cape=r.hazards.fired.size()
				contacts_at_cape=r.hazards.contacts
			cape_max_angle=maxf(cape_max_angle,angle)
			cape_max_slam=maxf(cape_max_slam,b.impact)
			cape_min_wet=minf(cape_min_wet,b.wet)
			if b.wet<=0.03: cape_air_samples+=1
		var coast: bool=after_cape and coast_used<coast_ticks
		if coast: coast_used+=1
		key(KEY_CTRL,not label.begins_with("full"))
		key(KEY_W,not coast)
		var brace: bool=not (after_cape and label=="full-unbraced")
		if not brace: unbraced_samples+=1
		key(KEY_SPACE,brace)
		# Small ordinary trim only, same in both clearance arms. Full baseline
		# reproduces the deliberately naive straight W+Space approach.
		var u: float=(-0.10-b.rotation)*3.0-b.angular_velocity*0.45
		key(KEY_A,not label.begins_with("full") and u<-.09)
		key(KEY_D,not label.begins_with("full") and u>.09)
		await physics_frame
		if r.tick>0: pace_ticks+=1
		if previous>r.crew.aboard() and first_loss<0:
			first_loss=r.tick
			loss_x=b.position.x
		previous=r.crew.aboard()
	for k: Key in [KEY_W,KEY_SPACE,KEY_A,KEY_D,KEY_CTRL]: key(k,false)
	var row: Dictionary={"route":ROUTE,"boat":boat,"label":label,"settle":settle,"origin":origin,"identity_retained":stable,
		"done":r.done,"ticks":r.tick,"input_samples":pace_ticks,"x":b.position.x,"crew":r.crew.aboard(),
		"loss":r.loss_cause,"loss_tick":first_loss,"loss_x":loss_x,"cape_tick":cape_tick,"cape_entry":cape_entry,"prefix_sha":prefix.finish().hex_encode(),
		"cape_slam":cape_max_slam,"cape_pitch_deg":rad_to_deg(cape_max_angle),"cape_min_wet":cape_min_wet,
		"cape_air_samples":cape_air_samples,"markers_at_cape":route_markers_at_cape,"contacts_at_cape":contacts_at_cape,
		"markers":r.hazards.fired.size(),"contacts":r.hazards.contacts,"boosts":b.stern_boost_count,"throws":g.salvage.throw_count,
		"coast_used":coast_used,"unbraced_samples":unbraced_samples,"ranked_origin":g._ranked_origin(),"eligible":g._eligible_for_best()}
	print("BLACK CAPE RAW ",JSON.stringify(row))
	g.queue_free()
	await process_frame
	await physics_frame
	return row

func main() -> void:
	if "--isolated-black-cape-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Black Cape test requires a fresh isolated profile")
		quit(2);return
	var scout := "--scout" in OS.get_cmdline_user_args()
	var rows: Array[Dictionary]=[]
	var brace_trial := "--brace-trial" in OS.get_cmdline_user_args()
	for boat in [0,2]:
		if scout:
			for choice: Array in [["precision-hold",0],["precision-coast",20]]:
				rows.append(await arm(boat,choice[0],choice[1],0))
		elif brace_trial:
			for settle: int in [0,30]:
				rows.append(await arm(boat,"full-hold",0,settle))
				rows.append(await arm(boat,"full-unbraced",0,settle))
		else:
			for settle: int in [0,30]:
				rows.append(await arm(boat,"full-hold",0,settle))
				rows.append(await arm(boat,"full-coast",20,settle))
	if not scout:
		for value: Dictionary in rows:
			expect(value.origin and value.identity_retained and value.ranked_origin and value.boosts==0 and value.throws==0,
				"Official stock origin; no replacements, boost, or throws")
			expect(value.cape_tick>=0 and value.markers_at_cape==3 and value.contacts_at_cape==value.contacts,
				"No additional shark contact during the cape decision")
		for i in range(0,rows.size(),2):
			expect(rows[i].prefix_sha==rows[i+1].prefix_sha and rows[i].cape_entry==rows[i+1].cape_entry and rows[i].cape_tick==rows[i+1].cape_tick,
				"Observed native prefix is byte-identical through the decision")
			if brace_trial:
				expect(rows[i].unbraced_samples==0 and rows[i+1].unbraced_samples>0 and rows[i+1].coast_used==0,"Only Space brace is released at cape")
				var held: Dictionary=rows[i]
				var released: Dictionary=rows[i+1]
				expect(held.done=="HOME" and held.crew==2 and held.eligible,
					"Keeping Space held brings both riders home on the stock route")
				if int(released.boat)==0:
					expect(released.done=="HOME" and released.crew==1 and not released.eligible and released.loss=="HARD LANDING"
						and released.loss_tick>released.cape_tick,
						"Unbraced Inlet Runner physically loses a rider after the decision and gains no best")
				else:
					expect(released.done=="HOME" and released.crew==2 and released.eligible,
						"Unbraced Rescue Runner retained both in this same decision protocol")
			else:
				expect(rows[i].coast_used==0 and rows[i+1].coast_used==20,"Raw controls diverge only at the commanded coast")
	print("BLACK CAPE CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
