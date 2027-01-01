extends SceneTree
const Game:=preload("res://breakwater.tscn")
const SLOT:="user://inlet-times.cfg"
var g:Node
var held:Dictionary={}
var checks:=0
var failures:=0
func _initialize()->void:go.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1;failures+=int(not ok);print("DISPATCH_COMPARE ","PASS " if ok else "FAIL ",label)
func key(k:Key,down:bool)->void:
 if held.get(k,false)==down:return
 held[k]=down
 var ev:=InputEventKey.new()
 ev.keycode=k;ev.physical_keycode=k;ev.pressed=down
 Input.parse_input_event(ev);Input.flush_buffered_events()
func tap(k:Key)->void:
 key(k,true);key(k,false)
func wait(n:int)->void:
 for i in n:await physics_frame
func attempt(timed:bool)->Dictionary:
 var fired:=false;var launch_tick:=-1;var initial_id:RID=g.run.hull.get_rid()
 for i in 2000:
  var cue:String=g.palm_bell_hint()
  var pulse:=timed and not fired and cue.begins_with("RISING")
  if pulse:fired=true;launch_tick=g.run.tick
  key(KEY_W,true);key(KEY_SPACE,true);key(KEY_SHIFT,pulse)
  await physics_frame
  if not g.run.done.is_empty():break
 for k:Key in [KEY_W,KEY_SPACE,KEY_SHIFT]:key(k,false)
 await wait(80)
 var row:Dictionary={"terminal":g.run.done,"reason":g.palm_trial_result(),"ticks":g.run.tick,"held":g.run.crew.aboard(),"jet":g.run.hull.stern_boost_count,"launch_tick":launch_tick,"same_hull":g.run.hull.get_rid()==initial_id,"ranked":g._ranked_origin(),"stars":g.run.stars}
 print("DISPATCH_COMPARE_ATTEMPT ",JSON.stringify(row))
 return row
func go()->void:
 if "--isolated-dispatch-compare" not in OS.get_cmdline_user_args() or FileAccess.file_exists(SLOT):quit(2);return
 check("Rapier" in PhysicsServer2D.get_class(),"actual pinned native Rapier")
 var cfg:=ConfigFile.new();cfg.set_value("solo_rides_v1","3_2_3",112.0)
 check(cfg.save(SLOT)==OK,"isolated rank seed")
 var seed:=FileAccess.get_file_as_bytes(SLOT)
 g=Game.instantiate();root.add_child(g);g.sound.set_muted(true)
 await wait(2)
 var origin:=Vector2i(g.route,g.boat)
 tap(KEY_F7);tap(KEY_F8);tap(KEY_PAGEDOWN);tap(KEY_PAGEDOWN);await wait(2)
 check(g.menu and g.show_stunt_board and g.show_stunt_log and g.stunt_cursor==16 and g.hud.stunt_previous_line(16).is_empty(),"untested Bell trial displays no previous attempt")
 tap(KEY_ENTER);await wait(2)
 check(g.active_dispatch_job()==16 and g.stunt_debrief(16).is_empty() and g.stunt_previous_debrief(16).is_empty(),"normal launch does not invent receipt")
 var success:=await attempt(true)
 var first:Dictionary=g.stunt_debrief(16)
 check(success.terminal=="HOME" and success.reason=="BELL TRIAL CLEARED" and success.jet==1 and success.same_hull and success.held==2 and not success.ranked and success.stars==0,"actual timed Bell trial clears, original hull and crew")
 check(first.label==success.reason and first.ticks==success.ticks and g.stunt_previous_debrief(16).is_empty(),"first real terminal has latest only")
 tap(KEY_R);await wait(2)
 check(g.run.done.is_empty() and g.run.crew.aboard()==2 and g.stunt_debrief(16)==first and g.stunt_previous_debrief(16).is_empty(),"ordinary retry keeps previous completed state until finish")
 var miss:=await attempt(false)
 var latest:Dictionary=g.stunt_debrief(16)
 check(miss.terminal=="HOME" and miss.reason=="JET NOT USED" and miss.jet==0 and miss.same_hull and miss.held==2 and not miss.ranked and miss.stars==0,"actual no-jet home is not a successful stunt")
 check(latest.label==miss.reason and latest.ticks==miss.ticks and latest!=first and g.stunt_previous_debrief(16)==first and g.stunt_debrief_count()==1,"actual last and immediately prior attempts explicitly separate")
 var copy:Dictionary=g.stunt_previous_debrief(16);copy.ticks=1;copy.label="FAKE"
 check(g.stunt_previous_debrief(16)==first,"prior readback copy isolated")
 tap(KEY_TAB);await wait(3)
 var lines:Array=g.hud.stunt_log_lines(16)
 var previous:String=g.hud.stunt_previous_line(16)
 print("DISPATCH_COMPARE_LINES ",JSON.stringify({"latest":lines,"previous":previous}))
 check(g.menu and g.show_stunt_board and g.show_stunt_log and g.stunt_cursor==16 and Vector2i(g.route,g.boat)==origin,"actual result Back returns selected board/log and dock")
 check(lines[0]=="LAST: JET NOT USED" and previous=="PREV: BELL TRIAL CLEARED 2/2 / "+g.hud._time(first.ticks)+"S" and previous.length()<=42,"visible comparison text retains actual previous success without mislabeling latest")
 check(g.hud.stunt_previous_line(17).is_empty() and g.stunt_debrief(17).is_empty() and g.hud.click(Vector2(45,109))==KEY_1,"adjacent unrelated card remains empty and full card target remains launch")
 # A third attempt is deliberately abandoned while in progress. It must not
 # displace either real completed receipt.
 tap(KEY_ENTER);key(KEY_W,true);key(KEY_SPACE,true);await wait(40)
 check(g.run.launched and g.run.done.is_empty(),"third actual attempt in progress")
 key(KEY_W,false);key(KEY_SPACE,false);tap(KEY_ESCAPE);await wait(3)
 check(g.menu and g.stunt_debrief(16)==latest and g.stunt_previous_debrief(16)==first,"aborted actual attempt never displaces either terminal receipt")
 check(FileAccess.get_file_as_bytes(SLOT)==seed,"exact ranked save unchanged")
 g.queue_free();await process_frame;await physics_frame
 g=Game.instantiate();root.add_child(g);g.sound.set_muted(true);await wait(2)
 tap(KEY_F7);check(g.stunt_debrief_count()==0 and g.stunt_previous_debrief(16).is_empty() and FileAccess.get_file_as_bytes(SLOT)==seed,"fresh session empty, ranked file exact")
 g.queue_free();await process_frame;print("DISPATCH_COMPARE_RESULT ",checks-failures,"/",checks)
 quit(int(failures>0))

