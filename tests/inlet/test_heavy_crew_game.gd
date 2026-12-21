extends SceneTree

const Game := preload("res://breakwater.tscn")
const Crossing := preload("res://scripts/inlet/crossing.gd")
const SLOT := "user://inlet-times.cfg"
const LAYERS := [4,8,128,256]
const MASKS := [395,391,271,143]
const POS := [-54.0,-21.0,12.0,45.0]
var n := 0
var failed := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, reason: String) -> void:
	n+=1
	if not ok:
		failed+=1
		push_error(reason)

func press(game: Node,key: int) -> void:
	var ev:=InputEventKey.new()
	ev.keycode=key
	ev.physical_keycode=key
	ev.pressed=true
	game._unhandled_input(ev)

func check_native_layout(game: Node) -> void:
	var c: Crossing=game.run
	check(c.crew.total()==4 and c.crew.aboard()==4 and c._was_aboard==4,"Four separate occupied hip restraints")
	check(c.hull.collision_mask==446 and c.hull.collision_layer==1,"Explicit hull/rider collisions")
	var rids: Dictionary={}
	for i in range(c.crew.total()):
		var r=c.crew._riders[i]
		check(r.seat!=null and r.parts.size()==10 and r.pins.size()==10,"Ten bodies/pins per live rider")
		check(r.seat.get_node_or_null(r.seat.node_a)==c.hull and r.seat.get_node_or_null(r.seat.node_b)==r.vest,"Hip ties this rider to the actual hull")
		check(c.hull.seats[i].is_equal_approx(Vector2(POS[i],-13)),"Distinct ordered seat anchors")
		check(r.is_bow==(i>=2),"Bow dynamics are seat-based")
		for p: RigidBody2D in r.parts:
			rids[p.get_rid()]=true
			check(p.collision_layer==LAYERS[i] and p.collision_mask==MASKS[i] and (p.collision_mask & 112)==0,"Exact disjoint layer and mask")
	check(rids.size()==40,"Forty distinct Rapier body identities")

func run() -> void:
	if "--isolated-heavy-crew-profile" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):
		push_error("Heavy Crew test needs explicit isolated fresh profile")
		quit(2);return
	var cfg:=ConfigFile.new()
	cfg.set_value("solo_rides_v1","2_3_0",99.5)
	cfg.set_value("solo_splits_v1","2_3_0",[500,1000,1500])
	cfg.set_value("course_clearances_v1","2",1)
	if cfg.save(SLOT)!=OK: quit(2);return
	var seed:=FileAccess.get_file_as_bytes(SLOT)
	var game:=Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.sound.set_muted(true)
	game.route=9;game.boat=1
	for key in [KEY_K,KEY_J,KEY_L,KEY_U]: press(game,key)
	press(game,KEY_T)
	check(not game.menu and game.outer_bar_run and game.heavy_crew_run and game.route==2 and game.boat==3,"Raw T enters isolated Heavy Crew")
	check(not game._ranked_origin() and game._reference_splits.is_empty() and not game.sandbox_run,"No competitive records or Lab origin")
	check(not game.run.hull.sandbox_dive and not game.run.hull.sandbox_recharge and not game.run.hull.sandbox_duration and not game.run.hull.helm.sandbox_torque,"Dock Lab toggles cannot leak into the arm")
	check_native_layout(game)

	# Injected finish only isolates the two result cardinalities and save guard.
	game.run.tick=102
	game.run._finish("HOME")
	check(game.run.stars>=2 and not game._eligible_for_best(),"Full four counts only for this unranked outcome")
	game._end()
	game._finish_wait=0.0
	game.hud.queue_redraw()
	await process_frame
	await process_frame
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"A fully held unranked result cannot modify record bytes")
	press(game,KEY_N)
	check(game.heavy_crew_run and not game.menu,"Unranked result cannot select a campaign course")
	press(game,KEY_ENTER)
	check(game.heavy_crew_run and game.run.crew.aboard()==4 and game.run.tick==0,"Enter retries with four fresh restraints")
	game.run.crew._release(game.run.crew._riders[2])
	game.run.step(0,0,false,true)
	check(game.run.crew.aboard()==3 and game.run.toast=="CREW OVERBOARD","4→3 displays a real loss, not no crew")
	game.run._finish("HOME")
	game._end()
	game._finish_wait=0.0
	game.hud.queue_redraw()
	await process_frame
	await process_frame
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Partial four-rider result cannot modify record bytes")
	press(game,KEY_R)
	check(game.heavy_crew_run and game.run.crew.aboard()==4 and game.run.tick==0,"R restores real crew")
	press(game,KEY_ESCAPE)
	check(game.menu and not game.outer_bar_run and not game.heavy_crew_run and game.route==9 and game.boat==1,"Dock restores previous boat and route")
	check(game.sandbox_torque and game.sandbox_recharge and game.sandbox_duration and game.sandbox_dive,"Dock Lab choices preserved")
	press(game,KEY_Y)
	check(game.outer_bar_run and not game.heavy_crew_run and game.run.crew.aboard()==2 and game.run.hull.collision_mask==62,"Y remains exact two-rider Outer Bar")
	press(game,KEY_ESCAPE)
	press(game,KEY_O)
	check(game.dive_survey_run and not game.heavy_crew_run and game.run.crew.aboard()==2,"Underkeel remains two riders")
	press(game,KEY_ESCAPE)
	for key in [KEY_K,KEY_J,KEY_L,KEY_U]: press(game,key)
	press(game,KEY_ENTER)
	check(not game.outer_bar_run and not game.heavy_crew_run and game._ranked_origin() and game.run.crew.aboard()==2,"Campaign remains exact two-rider ranked origin")
	check(FileAccess.get_file_as_bytes(SLOT)==seed,"Records remained unchanged across all origins")
	print("HEAVY CREW LIFECYCLE ",n-failed,"/",n)
	quit(int(failed>0))
