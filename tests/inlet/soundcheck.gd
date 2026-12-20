extends SceneTree
const Sound = preload("res://scripts/inlet/sound.gd")
var stage: Sound
var err := 0
var frames := 0

func _initialize() -> void:
	print("driver ", AudioServer.get_driver_name())
	stage = Sound.new()
	stage.set_muted(true)
	stage.cue("gate")
	var start = Time.get_ticks_usec()
	root.add_child(stage)
	call_deferred("_check", start)

func expect(v: bool, msg: String) -> void:
	if not v:
		err += 1
		push_error(msg)
func _check(start: int) -> void:
	print("ready time us ", Time.get_ticks_usec()-start)
	expect(stage._bank.size()==10,"bank")
	expect(stage.get_child_count()==7,"voice pool")
	for id in stage._bank:
		var track: AudioStreamWAV=stage._bank[id]
		var data = track.data
		var samples = data.size() >> 1
		var peak := 0.0
		var rms := 0.0
		var mean := 0.0
		var clipped := 0
		for i in samples:
			var val:float=data.decode_s16(i*2)/32767.0
			peak=maxf(peak,absf(val))
			if absf(val)>0.9899: clipped+=1
			mean+=val
			rms+=val*val
		rms=sqrt(rms/samples)
		mean /=samples
		print(id,": peak %.4f rms %.4f mean %.4f clipped %d"%[peak,rms,mean,clipped]," loop ",track.loop_end)
		expect(peak>0.1 and peak<1.0 and rms>0.01 and absf(mean)<0.01,"coverage")
		expect(track.stereo and track.mix_rate==22050,"format")
		if id in ["engine","water"]:
			expect(track.loop_mode==AudioStreamWAV.LOOP_FORWARD and track.loop_end==samples/2,"loop")
		else:
			expect(track.loop_mode==AudioStreamWAV.LOOP_DISABLED,"one-shot")
	stage.mix_drive(1,130,1,true)
	stage.cue("start")
	expect(not stage._active and not stage._sting.playing,"pre-muted")
	stage.set_muted(false)
	for i in 90: stage.mix_drive(1,250,1,true)
	var wet=stage._motor.pitch_scale
	expect(stage._active and stage._motor.playing and stage._foam.playing,"start")
	for i in 90: stage.mix_drive(1,250,0,true)
	expect(stage._motor.pitch_scale>wet,"air")
	stage.mix_drive(1,130,1,false)
	expect(not stage._motor.playing and not stage._foam.playing,"paused")
	stage.mix_drive(-.6,90,1,true)
	for fx in stage.MESSAGES+stage.TAPS:
		stage.cue(fx,1.25)
	stage.cue("unrecognised")
	stage.cue("switch",0.0)
	expect(stage._sting.playing and stage._taps[0].playing,"cues playing")
	stage.set_muted(true)
	for player in stage.get_children():expect(not player.playing,"all stopped")
	stage.set_muted(false)
	stage.mix_drive(0.85,70,0.2,true)
	stage.cue("win")
	expect(stage._motor.playing and stage._foam.playing and stage._sting.playing,"restart")
	var t1=Time.get_ticks_usec()
	for i in 10000: stage.mix_drive(0.85,70,0.2,true)
	print("per-frame mixer us ", (Time.get_ticks_usec()-t1)/10000.0)
	t1=Time.get_ticks_usec()
	var twin=Sound.new()
	root.add_child(twin)
	print("cached setup us ", Time.get_ticks_usec()-t1)
	expect(twin._motor.stream==stage._motor.stream,"shared audio bank")
	twin.free()
	stage.free()
	print("ERRORS ",err)
	quit(err)
