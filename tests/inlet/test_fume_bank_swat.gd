extends SceneTree
const Game := preload("res://breakwater.tscn")
const SLOT := "user://inlet-times.cfg"
var button_state := {}
var failures := 0
var checks := 0

func _initialize() -> void: run_all.call_deferred()

func press(code: JoyButton, active: bool) -> void:
	if button_state.get(code,false)==active: return
	button_state[code]=active
	var e:=InputEventJoypadButton.new()
	e.device=7
	e.button_index=code
	e.pressed=active
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code: JoyButton) -> void:
	press(code,true)
	press(code,false)

func axis(value: float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.device=7
	e.axis=JOY_AXIS_TRIGGER_RIGHT
	e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)

func run_arm(boat: int, brace: bool) -> Dictionary:
	var game:=Game.instantiate()
	root.add_child(game)
	game.sound.set_muted(true)
	await physics_frame
	tap(JOY_BUTTON_DPAD_LEFT)
	tap(JOY_BUTTON_DPAD_LEFT)
	tap(JOY_BUTTON_DPAD_LEFT)
	for i in boat: tap(JOY_BUTTON_X)
	tap(JOY_BUTTON_A)
	var r:Node=game.run
	var b:Node=r.hull
	var h:Node=r.hazards
	check(game._ranked_origin() and not game.menu and game.boat==boat and game.route==15 and r.tick==0 and r.crew.aboard()==2,"Stock dock start")
	var contact_splits:=[]
	var observed_contacts:=0
	var peak_air:=0.0
	var live_drops:={}
	var drop_contact:=[]
	var swats:={}
	var last_acid_tick:=-1
	var drops_while_braced:=0
	var seen_hud:={}
	var first_landing:=[]
	var loss_caption: String = ""
	var captured_expiry := false
	var never_false := true
	var actual_brace:=0
	var last_x:=0.0
	var premature_clear:=false
	var air_samples := 0
	var desc_samples := 0
	var clear_samples := 0
	var captions_matched := true
	var returned_to_water := false
	var path := OS.get_environment("BREAKWATER_LANDING_SHOTS")
	var witnessed := false
	press(JOY_BUTTON_LEFT_SHOULDER,brace)
	axis(1.0)
	for i in 6000:
		if r.done!="": break
		await physics_frame
		for drop: Node in h._drops:
			var id:=drop.get_instance_id()
			if not live_drops.has(id):
				live_drops[id]=[r.tick,int(drop.get("source")),b.position.x]
				drops_while_braced+=int(r.braced)
		if not h.last_acid_contact.is_empty():
			var contact_tick:=int(h.last_acid_contact.get("tick",-1))
			if contact_tick!=last_acid_tick:
				last_acid_tick=contact_tick
				drop_contact.append([contact_tick,h.last_acid_contact.get("source",-1),r.crew.aboard()])
		if r.first_loss_tick<0:
			never_false = never_false and game.hud.live_first_loss_notice().is_empty()
		elif first_landing.is_empty():
			first_landing=[r.tick,b.position.x,r.loss_cause]
			loss_caption = game.hud.live_first_loss_notice()
		elif r.tick==r.first_loss_tick+108:
			captured_expiry = game.hud.live_first_loss_notice().is_empty()
		if not h.last_bow_swat.is_empty():
			var id:=int(h.last_bow_swat.id)
			if not swats.has(id): swats[id]=[int(h.last_bow_swat.tick),b.position.x]
		if h.contacts!=observed_contacts:
			observed_contacts=h.contacts
			contact_splits.append([r.tick,b.position.x,observed_contacts,r.crew.aboard()])
		premature_clear = premature_clear or (r.done.is_empty() and game.fume_bow_clear())
		peak_air=maxf(peak_air,b.get("air_time"))
		var advice: String = game.hud.airborne_helm_line()
		if r.launched and r.done.is_empty() and r.crew.aboard()>0 and b.air_time>=0.10:
			air_samples+=1
			var phase: String = "DESCENDING" if b.linear_velocity.y>14.0 else "AIRBORNE"
			captions_matched = captions_matched and advice == phase+(" / STAY BRACED" if r.braced else " / HOLD LB TO BRACE")
			if phase=="DESCENDING":
				desc_samples+=1
				if not witnessed and not path.is_empty() and boat==2 and r.crew.aboard()==2:
					await process_frame
					await RenderingServer.frame_post_draw
					if game.hud.airborne_helm_line()==advice:
						var file := path.path_join("descent-braced.png" if brace else "descent-loose.png")
						check(root.get_texture().get_image().save_png(file)==OK,"Actual descent HUD capture")
						witnessed=true
		elif b.air_time==0.0:
			clear_samples+=1
			captions_matched = captions_matched and advice.is_empty()
			returned_to_water = returned_to_water or desc_samples>0
		if r.braced: actual_brace+=1
		last_x=b.position.x
	axis(0.0)
	press(JOY_BUTTON_LEFT_SHOULDER,false)
	var row: Dictionary={"boat":boat,"brace":brace,"braced_ticks":actual_brace,"result":r.done,
		"crew":r.crew.aboard(),"eligible":game._eligible_for_best(),"first_loss":r.first_loss_tick,
		"loss":r.loss_cause,"slam":r.worst,"peak_air":peak_air,"contacts":h.contacts,"fired":h.fired.size(),
		"captures":h.captures,"contact_splits":contact_splits,"split_ticks":r.split_ticks,"tick":r.tick,
		"x":last_x,"throws":game.salvage.throw_count,"boosts":b.stern_boost_count,"swats":swats,"drops":live_drops.values(),"drops_while_braced":drops_while_braced,"acid_contacts":drop_contact,"first_loss_event":first_landing}
	check(row.result!="" and row.tick>0 and row.fired==4,"Terminal via ordinary driving")
	check(row.throws==0 and row.boosts==0 and (actual_brace>0)==brace,"Only the declared controls")
	check(row.eligible==(row.result=="HOME" and row.crew==2),"Correct record filter")
	var drop_sources: Array=live_drops.values().map(func(d: Array) -> int: return int(d[1]))
	check(drop_sources.size()==4 if brace else (drop_sources.size()==3 and swats.size()==1 and not drop_sources.has(swats.keys()[0])), "Four launched gulls: one native pre-release bow swat only on unbraced line")
	check(never_false,"No live first-loss caption before crew is actually dropped")
	check(air_samples>0 and desc_samples>0 and clear_samples>0 and returned_to_water,
		"Real launch, descent and water re-entry all occurred")
	check(captions_matched and game.hud.airborne_helm_line().is_empty(),
		"Actual phase advice agrees with applied brace; never sticks on water or results")
	row.air_advice={"active":air_samples,"descending":desc_samples,"on_water":clear_samples}
	if not path.is_empty() and boat==2: check(witnessed,"Captured the matching airborne footer")
	if boat==2 and not brace:
		check(row.loss=="HARD LANDING" and loss_caption=="CREW LOST / HARD LANDING" and captured_expiry,
			"Show true first-loss cause immediately and clear after 108 simulation ticks")
	else:
		check(loss_caption.is_empty() and row.first_loss<0,"No false first-loss banner on clean control lines")
	var clear_expected := boat==0 and not brace
	check(not premature_clear and game.fume_bow_clear()==clear_expected,"Optional mark requires native bow contact and a complete rescue")
	check(game.hud._stunt_debrief()==("BOW SWAT CLEARED / BOTH HOME" if clear_expected else ""),"Results only show the actual cleared stunt")
	row.stunt_clear=game.fume_bow_clear()
	var shot:=OS.get_environment("BREAKWATER_FUME_SHOT")
	if clear_expected and not shot.is_empty():
		while game._finish_wait>0.0: await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(shot)==OK,"Fume Bank result frame captured")
	row.first_loss_caption=loss_caption
	print("FUME BANK RAW ",JSON.stringify(row))
	game.queue_free()
	await process_frame
	await physics_frame
	return row

func run_all() -> void:
	if "--isolated-fume-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		quit(2)
		return
	for boat: int in [0,2]:
		for brace: bool in [true,false]:
			await run_arm(boat,brace)
	print("FUME BANK CHECKS ",checks," failures ",failures)
	quit(int(failures>0))
