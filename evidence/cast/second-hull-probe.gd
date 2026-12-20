extends SceneTree

const Crew = preload("res://scripts/inlet/crew.gd")
const Sea = preload("res://scripts/inlet/swell.gd")
const Hull = preload("res://scripts/inlet/hull.gd")

func _initialize() -> void: _start.call_deferred()

func _start() -> void:
	for i in range(3):
		for j in range(3):
			await _run(i,j)
	quit()

func _run(course:int,model:int) -> void:
	var h := Hull.new()
	h.position = Vector2(70,232)
	h.setup(model)
	root.add_child(h)
	var sea := Sea.new(course)
	sea.update(0.0,h.position.x)
	var crew := Crew.new()
	root.add_child(crew)
	crew.setup(h,h.seats,sea.height)
	var peak_w := 0.0
	var peak_vel := 0.0
	var idle_w := 0.0
	var idle_err := 0.0
	var t := 0
	var aboard := 2
	var n := 0
	var shocks := 0
	var max_hit := 0.0
	var first_loss := -1
	var peak_stretch := 0.0
	var peak_run := 0.0
	while t<900 and h.position.x < sea.finish:
		var dt := 1.0/60
		sea.update(t*dt,h.position.x)
		h.sail(sea,dt,1.0 if t>180 else 0.0,0.0,false)
		crew.tick(dt,false)
		crew.float_time(h.air_time)
		if h.impact > 0.0:
			max_hit=maxf(max_hit,h.impact)
			shocks+=1
			crew.impact(h.impact)
		await physics_frame
		if crew.aboard() < aboard:
			aboard = crew.aboard()
			if first_loss<0:first_loss=t
		n+=crew.splash_positions().size()
		for r in crew._riders:
			for p in r.parts:
				peak_w=maxf(peak_w,absf(p.angular_velocity))
				peak_vel=maxf(peak_vel,p.linear_velocity.length())
				if t > 120 and t < 180:
					idle_w=maxf(idle_w,absf(p.angular_velocity))
			if r.seat:
				if t>120 and t<180:idle_err=maxf(idle_err,absf(angle_difference(h.rotation,r.vest.rotation)))
				peak_run=maxf(peak_run,absf(angle_difference(h.rotation,r.vest.rotation)))
				peak_stretch=maxf(peak_stretch,h.to_global(h.seats[r.vest.costume]).distance_to(r.vest.to_global(Vector2(0,5.5))))
		t+=1
	print("%d %d ticks %d x %.1f v %.2f omega %.2f idle_w %.2f idle_err %.2f peak_run %.2f stretch %.2f shocks %d top %.2f aboard %d splash %d first_loss %d" % [course,model,t,h.position.x,peak_vel,peak_w,idle_w,idle_err,peak_run,peak_stretch,shocks,max_hit,aboard,n,first_loss])
	crew.dispose()
	crew.queue_free()
	h.queue_free()
	await physics_frame
