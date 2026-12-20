extends Node

# Inlet sound stage. Synthesize a small bank of original stereo samples once.
# Only the local players' pitch, gain and triggers change during a run.
const RATE := 22050
const VOICES := 4
const MESSAGES := ["start", "win", "loss"]
const TAPS := ["splash", "overboard", "gate", "switch", "air", "shark_alert", "gull_alert", "beam_alert", "pulse", "break", "field_live", "pulse_hot"]

static var _bank := {}
var _motor: AudioStreamPlayer
var _foam: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _taps: Array[AudioStreamPlayer] = []
var _next := 0
var _muted := false
var _rev := 0.0
var _wet := 1.0
var _speed := 0.0
var _duck := 0.0
var _active := false

func _ready() -> void:
	if _bank.is_empty():
		_bake()
	_motor = _voice()
	_motor.stream = _bank.engine
	_foam = _voice()
	_foam.stream = _bank.water
	_sting = _voice()
	for i in VOICES:
		_taps.append(_voice())

func _voice() -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player

func _stop_drive() -> void:
	if not _active:
		return
	_motor.stop()
	_foam.stop()
	_active = false
	_rev = 0.0
	_speed = 0.0
	_wet = 1.0
	_duck = 0.0

func set_muted(value: bool) -> void:
	_muted = value
	if value:
		_stop_drive()
		if _sting != null:
			_sting.stop()
		for player in _taps:
			player.stop()

func mix_drive(throttle: float, speed: float, grip: float, playing: bool) -> void:
	if _muted or not playing or _motor == null:
		_stop_drive()
		return
	# Smooth each channel independently. The prop spins up on exit and
	# loads sharply on touchdown. Coasting leaves audible bow wash.
	var dt := clampf(get_process_delta_time(), 0.001, 0.10)
	var gas := clampf(absf(throttle), 0.0, 1.0)
	_rev = lerpf(_rev, gas, 1.0 - exp(-dt * (11.0 if gas > _rev else 6.0)))
	_speed = lerpf(_speed, clampf(absf(speed) / 218.0, 0.0, 1.0), 1.0 - exp(-dt * 9.0))
	_wet = lerpf(_wet, clampf(grip, 0.0, 1.0), 1.0 - exp(-dt * 18.0))
	# Leave room for a bell, a passenger whistle or the slap on re-entry.
	_duck *= exp(-dt * 5.0)
	var gain := 1.0 - _duck
	_motor.pitch_scale = 0.65 + 0.71 * _rev + 0.30 * _speed + 0.54 * (1.0 - _wet) * _rev
	_motor.volume_db = linear_to_db(gain * (0.026 + _rev * (0.071 + 0.035 * _wet)))
	_foam.pitch_scale = 0.8 + _speed * 0.39
	_foam.volume_db = linear_to_db(gain * (0.018 + 0.11 * _speed * (0.36 + 0.64 * _wet)))
	if not _active:
		_motor.play()
		_foam.play()
		_active = true

func cue(id: String, volume: float = 1.0) -> void:
	if _muted or _sting == null or volume <= 0.0:
		return
	var player := _sting
	var level := 0.175
	if id in TAPS:
		player = _taps[_next]
		_next = (_next + 1) % VOICES
		level = 0.13
	elif id not in MESSAGES:
		return
	volume = minf(volume, 1.0)
	if _active and id in ["overboard", "splash", "gate"]:
		_duck = maxf(_duck, 0.51 * volume)
	player.stream = _bank[id]
	player.pitch_scale = 1.25 - 0.39 * volume if id == "splash" else 1.0
	player.volume_db = linear_to_db(level * volume)
	player.play()

# At the configured player gains, the sum of all possible simultaneous
# peaks is below unity even before the channel decorrelation of the wash.
static func _encode(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.stereo = true
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(2 * i, roundi(clampf(samples[i], -0.99, 0.99) * 32767.0))
	wave.data = data
	if loop:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = samples.size() >> 1
	return wave

static func _engine() -> AudioStreamWAV:
	# An integer number of firing cycles, including the idle wobble.
	var samples := PackedFloat32Array()
	samples.resize(RATE * 2)
	for i in RATE:
		var angle := i * (TAU / RATE)
		var phi := angle * 84.0 + 0.39 * sin(angle * 3.0) + 0.21 * sin(angle * 7.0)
		var pulse := 0.84 + 0.08 * sin(angle * 5.0) + 0.08 * sin(angle * 13.0)
		var bass := 0.42 * sin(phi) + 0.26 * sin(2.0 * phi + 0.72) + 0.17 * sin(3.0 * phi + 0.2)
		var buzz := 0.13 * sin(4.0 * phi + sin(angle * 9.0)) + 0.07 * sin(7.0 * phi - angle)
		var rasp := 0.06 * sin(11.0 * phi + 1.1 * sin(angle * 17.0))
		samples[i * 2] = pulse * (bass + buzz + rasp)
		samples[i * 2 + 1] = pulse * (bass + buzz - 0.5 * rasp)
	return _encode(samples, true)

static func _wash(samples: PackedFloat32Array, impact: bool) -> void:
	# Independent band-limited noise for each side. A short overlap at the
	# wrap point makes the continuous wash loop free of a periodic click.
	var rng := RandomNumberGenerator.new()
	rng.seed = 6072026 if impact else 122017
	var length := samples.size() >> 1
	var overlap := 0 if impact else 2048
	for side in 2:
		var high := 0.0
		var low := 0.0
		var slow := 0.0
		for i in length + overlap:
			var white := rng.randf_range(-1.0, 1.0)
			high = lerpf(high, white, 0.38)
			low = lerpf(low, high, 0.088)
			slow = lerpf(slow, low, 0.022)
			var u := float(i) / length
			var envelope := 0.67 + 0.15 * sin(u * 3.0 * TAU + side) + 0.08 * sin(u * 11.0 * TAU)
			if impact:
				envelope = 0.82 * minf(1.0, u * 52.0) * (1.0 - u) * exp(-2.8 * u)
			var wash := (0.51 * high + 1.70 * low - 2.21 * slow) * envelope
			if i < length:
				samples[i * 2 + side] = wash
			else:
				var ix := (i - length) * 2 + side
				samples[ix] = lerpf(wash, samples[ix], float(i - length) / overlap)

static func _note(samples: PackedFloat32Array, at: float, duration: float,
		hz: float, end_hz: float, amplitude: float, grit: float = 0.0,
		pan: float = 0.0, glide: bool = false) -> void:
	var start := roundi(at * RATE)
	var span := roundi(duration * RATE)
	var angle := 0.0
	for i in mini(span, (samples.size() >> 1) - start):
		var t := float(i) / span
		angle += (TAU / RATE) * lerpf(hz, end_hz, t)
		var body := sin(angle)
		if grit > 0:
			body += grit * (sin(angle * 2.0) * 0.63 + sin(angle * 3.0) * 0.37)
		var env := minf(1.0, float(i) / 120.0) * (1.0 - t)
		# Slow release keeps the entire arc of the whistle audible.
		if not glide:
			env *= 1.0 - t
		var index := (i + start) * 2
		samples[index] += body * amplitude * env * (1.0 - pan)
		samples[index + 1] += body * amplitude * env * (1.0 + pan)

static func _bake() -> void:
	_bank.engine = _engine()
	var samples := PackedFloat32Array()
	samples.resize(RATE * 4)
	_wash(samples, false)
	_bank.water = _encode(samples, true)
	var lengths := {"start":0.72, "win":1.36, "loss":1.22, "gate":0.48,
		"overboard":0.86, "splash":0.76, "switch":0.09, "air":0.52, "shark_alert":0.50, "gull_alert":0.55,
		"beam_alert":0.81, "pulse":0.19, "break":0.35, "field_live":0.24, "pulse_hot":0.31}
	for id: String in lengths:
		samples.resize(2 * roundi(RATE * float(lengths[id])))
		samples.fill(0.0)
		match id:
			"start":
				_note(samples, 0.0, 0.22, 293, 294, 0.47, 0.33)
				_note(samples, 0.14, 0.58, 438, 441, 0.51, 0.45)
				_note(samples, 0.15, 0.53, 220, 220, 0.26)
			"gate":
				_note(samples, 0.0, 0.25, 880, 880, 0.45, 0.13, -0.23)
				_note(samples, 0.08, 0.39, 1319, 1319, 0.38, 0.1, 0.23)
			"switch":
				_note(samples, 0.0, 0.085, 632, 288, 0.34, 0.5)
			"win":
				var chord := [294.0, 370.0, 440.0, 587.0, 880.0]
				for i in chord.size():
					var hz := float(chord[i])
					_note(samples, i * 0.112, 0.39, hz, hz, 0.42, 0.17, -0.21 + i * 0.1)
				_note(samples, 0.49, 0.86, 587, 587, 0.28)
				_note(samples, 0.49, 0.82, 293, 294, 0.35, 0.36)
			"loss":
				_note(samples, 0.0, 0.28, 294, 255, 0.59, 0.56)
				_note(samples, 0.21, 0.31, 247, 222, 0.61, 0.56)
				_note(samples, 0.45, 0.76, 220, 79, 0.64, 0.67)
			"overboard":
				_note(samples, 0.0, 0.17, 642, 1350, 0.47, 0.0, 0.0, true)
				_note(samples, 0.11, 0.73, 1400, 283, 0.5, 0.05, -0.1, true)
				_note(samples, 0.20, 0.66, 1400, 286, 0.17, 0.0, 0.36, true)
			"splash":
				_wash(samples, true)
				_note(samples, 0.0, 0.22, 127, 30, 0.48, 0.4)
				_note(samples, 0.028, 0.11, 225, 45, 0.25, 0.4)
				_note(samples, 0.16, 0.11, 390, 589, 0.12, 0.0, -0.38)
				_note(samples, 0.30, 0.08, 476, 780, 0.09, 0.0, 0.35)
			"shark_alert":
				_note(samples,0.0,0.23,494,660,0.36,0.34)
				_note(samples,0.21,0.28,780,730,0.38,0.22)
			"gull_alert":
				for i in 3:
					_note(samples,float(i)*0.14,0.19,620+180*i,820+160*i,0.31,0.30,0.0,true)
			"beam_alert":
				_note(samples,0.0,0.80,144,328,0.37,0.40,0.0,true)
				_note(samples,0.26,0.55,319,469,0.21,0.29,0.0,true)
			"pulse":
				_note(samples,0.0,0.18,524,166,0.34,0.42)
			"field_live":
				_note(samples,0.0,0.19,224,121,0.34,0.55)
				_note(samples,0.06,0.16,642,502,0.20,0.32)
			"pulse_hot":
				_note(samples,0.0,0.28,360,143,0.32,0.43,0.0,true)
				_note(samples,0.18,0.12,202,167,0.22,0.50)
			"break":
				_note(samples,0.0,0.23,263,62,0.44,0.65)
				_note(samples,0.095,0.23,547,132,0.23,0.38)
			"air":
				_note(samples, 0.0, 0.42, 318, 902, 0.19, 0.2, 0.0, true)
				_note(samples, 0.085, 0.42, 634, 1372, 0.15, 0.15, 0.32, true)
		_bank[id] = _encode(samples)
