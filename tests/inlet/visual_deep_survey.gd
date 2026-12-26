extends "res://tests/inlet/test_deep_survey_raw.gd"
## Optional rendered witness. The inherited run uses raw keys and native hull
## contacts; these observations do not inject position, progress or outcomes.
var observed: Node
var case_name := ""
var saved := {}
var capture_dir := ""

func go() -> void:
	capture_dir = OS.get_environment("BREAKWATER_SURVEY_FRAMES")
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(capture_dir):
		push_error("Set BREAKWATER_SURVEY_FRAMES to an existing isolated output directory")
		quit(2)
		return
	root.size = Vector2i(360,260) if "--tiny" in OS.get_cmdline_user_args() else Vector2i(480,270)
	RenderingServer.frame_post_draw.connect(observe_frame)
	await super.go()

func trial(game: Node, deep: bool, ignition: float) -> Dictionary:
	observed = game
	case_name = "line" if deep and ignition < 360 else ("late" if deep else "underkeel")
	var row := await super.trial(game,deep,ignition)
	for frame in 120:
		if game._finish_wait <= 0.0: break
		await process_frame
	await RenderingServer.frame_post_draw
	capture(case_name+"-result")
	if case_name == "line":
		expect(saved.has("line-approach") and saved.has("line-first-marks") and saved.has("line-second-diamond") and saved.has("line-second-marks"),
			"Capture the approach, second diamond and actual submerged mark crossings")
	expect(saved.has(case_name+"-result"),"Capture terminal HUD for "+case_name)
	return row

func observe_frame() -> void:
	if not is_instance_valid(observed) or case_name != "line" or not observed.dive_survey_run:
		return
	var run: Node = observed.run
	var leg: int = observed.dive_survey_leg
	var marks: int = observed.dive_survey.mark_count
	if run.done != "":
		return
	if leg == 0 and run.tick >= 30 and run.hull.stern_boost_count == 0:
		capture("line-approach")
	elif leg == 0 and marks == 2:
		capture("line-first-marks")
	elif leg == 1 and run.hull.stern_boost_count == 1:
		capture("line-second-diamond")
	elif leg == 1 and marks == 2:
		capture("line-second-marks")

func capture(label: String) -> void:
	if saved.has(label): return
	var img := root.get_texture().get_image()
	expect(not img.is_empty() and img.save_png(capture_dir.path_join(label+".png")) == OK,"Framebuffer for "+label)
	if img.is_empty() or not FileAccess.file_exists(capture_dir.path_join(label+".png")): return
	saved[label] = true
	var advice: String = observed.hud.survey_control_text()
	if label.ends_with("-marks"):
		expect(advice == "STAY BRACED / SURFACE UPRIGHT","Both marks replace the ignition cue with recovery")
	if label == "line-second-diamond":
		expect(advice == "STAY BRACED / WAIT FOR JET","The diamond cannot ask for a burn while recharging")
	print("SURVEY FRAME ",JSON.stringify({"label":label,"size":[img.get_width(),img.get_height()],
		"window":[DisplayServer.window_get_size().x,DisplayServer.window_get_size().y],"advice":advice,
		"tick":observed.run.tick,"leg":observed.dive_survey_leg,"marks":observed.dive_survey.mark_count,
		"x":observed.run.hull.position.x,"done":observed.run.done,
		"hint":observed.dive_survey_status_text(),"reason":observed.dive_survey_miss_hint()}))

