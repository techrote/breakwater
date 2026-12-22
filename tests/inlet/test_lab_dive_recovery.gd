extends SceneTree
const Run := preload("res://scripts/inlet/crossing.gd")
const Hull := preload("res://scripts/inlet/hull.gd")
var failures := 0
func _initialize() -> void:
	go.call_deferred()
func go() -> void:
	for row in [[45,true,true,24,8],[120,true,true,24,8],[45,false,false,24,8],[-1,true,true,24,8]]:
		var s := Run.new()
		root.add_child(s)
		s.prepare(5,2)
		await physics_frame
		var b := s.hull
		b.sandbox_dive = row[1]
		b.sandbox_duration = row[2]
		var run := 0
		var longest := 0
		var first := -1
		var recovered := -1
		var max_clear := -999.
		var max_depth := -999.
		var forward_streak := 0
		var forward_best := 0
		var forward_origin := 0.0
		var forward_distance := 0.0
		var last_pitch := 0.
		var max_pitch := 0.
		if row[0] < 0:
			b.position.y = s.sea.height(b.position.x) - 5.0
			b.rotation = deg_to_rad(55.0)
			b.linear_velocity = Vector2(90.0,0.0)
			b.angular_velocity = 0.0
		for j in maxi(0,int(row[0])):
			s.step(0.60,1.0,false,true,false,false)
			await physics_frame
		print("SEEDED ENTRY " if row[0]<0 else "ORDINARY ENTRY ",row[0]," pitch=",rad_to_deg(b.rotation)," velocity=",b.linear_velocity)
		for i in 360:
			s.step(0.0,clampf(-b.rotation*2-b.angular_velocity*.4,-1,1) if i>=row[4] else 0.0,true,true,i<row[3], row[1])
			await physics_frame
			var clear := 999.
			for v: Vector2 in Hull.KEEL:
				var p: Vector2 = b.position+(v*Vector2(b.beam,1.0)).rotated(b.rotation)
				clear=minf(clear,p.y-s.sea.height(p.x))
			max_clear=maxf(max_clear,clear)
			max_depth=maxf(max_depth,b.position.y-s.sea.height(b.position.x))
			max_pitch=maxf(max_pitch,absf(rad_to_deg(b.rotation)))
			if clear>1.0:
				if first<0: first=i
				run+=1
				longest=maxi(longest,run)
			else: run=0
			if first>=0 and clear<0.0 and absf(b.rotation)<deg_to_rad(15.) and b.wet>0.08 and b.stern_supported and recovered<0: recovered=i
			if recovered >= 0 and absf(b.rotation)<deg_to_rad(15.0) and b.stern_supported and b.linear_velocity.x>0.0:
				if forward_streak==0: forward_origin=b.position.x
				forward_streak+=1
				forward_best=maxi(forward_best,forward_streak)
				forward_distance=maxf(forward_distance,b.position.x-forward_origin)
			else: forward_streak=0
			last_pitch=rad_to_deg(b.rotation)
			if not s.done.is_empty(): break
		print("DIVE ",row," first=",first," streak=",longest," recover=",recovered," clearance=",max_clear," depth=",max_depth," boost=",b.stern_boost_count," pitch=",last_pitch," max_pitch=",max_pitch," crew=",s.crew.aboard()," result=",s.done)
		print("FORWARD after rewet ticks=",forward_best," distance=",forward_distance)
		if ((longest < (20 if row[0] < 0 else 6) or recovered < 0 or forward_best < 15 or forward_distance < 20.0) if row[1] else longest != 0) or b.stern_boost_count != 1 or s.crew.aboard() != 2:
			failures += 1
			push_error("expected a fully submerged interval, upright supported forward recovery, and two riders")
		s.queue_free()
		await process_frame
	quit(int(failures > 0))
