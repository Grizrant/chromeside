extends Node
## All sound is synthesised at start-up: rain, traffic hum, interface blips, footsteps and music.

const RATE := 22050
## How loud footsteps are, for every surface, walking or running: 60% of the -17 dB they had up to build 34.
const STEP_DB := -21.44

var hum: AudioStreamWAV
var _rain: AudioStreamPlayer
var _pad: AudioStreamPlayer
var _beat: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _tones := {}
var _steps := {}
var _thunder: AudioStreamWAV
var _siren: AudioStreamWAV
var _reverb: AudioEffectReverb
var _muffle: AudioEffectLowPassFilter
var _siren_in := 40.0
var muted := false
## What a district sounds like: "waves", "wind", "works" or nothing.
var place := ""
var _air: AudioStreamPlayer
var _airs := {}

func build() -> void:
	if AudioServer.get_bus_index("World") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "World")
		var rv := AudioEffectReverb.new()
		rv.room_size = 0.6
		rv.wet = 0.18
		AudioServer.add_bus_effect(i, rv)
		# the club beat has its own bus, so walls can muffle it
		AudioServer.add_bus()
		AudioServer.set_bus_name(i + 1, "Club")
		AudioServer.set_bus_send(i + 1, "World")
		AudioServer.add_bus_effect(i + 1, AudioEffectLowPassFilter.new())
	_reverb = AudioServer.get_bus_effect(AudioServer.get_bus_index("World"), 0)
	_muffle = AudioServer.get_bus_effect(AudioServer.get_bus_index("Club"), 0)
	_muffle.cutoff_hz = 9000.0
	hum = _wav(_gen_hum(), true)
	_rain = _player(_wav(_gen_rain(), true), -60.0) # the title screen is dry; it fades in with the city
	_pad = _player(_wav(_gen_music(false), true), -13.0)
	_beat = _player(_wav(_gen_music(true), true), -40.0)
	_beat.bus = "Club"
	_airs = {"waves": _wav(_gen_air(0.05, 0.5, 0.0), true), "wind": _wav(_gen_air(0.09, 0.25, 0.0), true), "works": _wav(_gen_air(0.03, 0.75, 0.55), true)}
	_air = _player(null, -60.0)
	for p in [_rain, _pad, _beat]:
		p.play()
	for i in 8:
		_voices.append(_player(null, -10.0))
	_steps = {"stone": _wav(_gen_step(0.07, 70.0, 0.9), false), "road": _wav(_gen_step(0.09, 50.0, 0.3), false), "wet": _wav(_gen_splash(), false)}
	_thunder = _wav(_gen_thunder(), false)
	_siren = _wav(_gen_siren(), false)

var _shower: AudioStreamPlayer

## The hiss of a shower, made of the rain.
func shower(on: bool) -> void:
	if _shower == null:
		_shower = _player(_rain.stream, -24.0)
		_shower.pitch_scale = 1.5
	if on:
		_shower.play()
	else:
		_shower.stop()

func _player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.bus = "World"
	add_child(p)
	return p

func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w

func _gen_rain() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(RATE * 3)
	var low := 0.0
	for i in s.size():
		var n := randf_range(-1, 1)
		low = lerpf(low, n, 0.35)
		s[i] = low * 0.6 + (n * 0.5 if randf() < 0.002 else 0.0)
	return s

## Filtered noise that swells and fades, eight seconds so that it loops without a seam.
## soft: how dull the noise is, swell: swells a second, clank: loudness of a slow far-off hammer.
func _gen_air(soft: float, swell: float, clank: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(RATE * 8)
	var low := 0.0
	for i in s.size():
		var t := i / float(RATE)
		low = lerpf(low, randf_range(-1, 1), soft)
		var v := low * (1.6 + 1.2 * sin(TAU * t * swell))
		if clank > 0.0:
			var k := fmod(t, 2.0)
			v += (sin(TAU * 187.0 * k) + 0.6 * sin(TAU * 431.0 * k)) * exp(-k * 9.0) * clank * 0.35 + 0.12 * sin(TAU * 50.0 * t)
		s[i] = v * minf(1.0, minf(t, 8.0 - t) * 40.0)
	return s

func _gen_step(dur: float, decay: float, bright: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(RATE * dur))
	var low := 0.0
	for i in s.size():
		low = lerpf(low, randf_range(-1, 1), bright)
		s[i] = low * exp(-i / float(RATE) * decay) * (0.5 if bright > 0.5 else 0.9)
	return s

## A heel, then a wash of droplets.
func _gen_splash() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(RATE * 0.2))
	var low := 0.0
	for i in s.size():
		var t := i / float(RATE)
		var n := randf_range(-1, 1)
		low = lerpf(low, n, 0.3)
		s[i] = low * exp(-t * 60.0) * 0.7 + (n - low) * minf(t * 60.0, 1.0) * exp(-t * 24.0) * 0.3
	return s

func _gen_thunder() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(RATE * 5)
	var a := 0.0
	var b := 0.0
	for i in s.size():
		var t := i / float(RATE)
		a = lerpf(a, randf_range(-1, 1), 0.035)
		b = lerpf(b, a, 0.05)
		var roll := 0.55 + 0.45 * sin(t * 5.3 + sin(t * 2.1) * 2.0)
		s[i] = (b * 9.0 + a * 1.6 * exp(-t * 2.5)) * minf(t * 9.0, 1.0) * exp(-t * 0.8) * roll
	return s

## A siren several districts away.
func _gen_siren() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(RATE * 6)
	var phase := 0.0
	for i in s.size():
		var t := i / float(RATE)
		phase += (560.0 + 170.0 * sin(TAU * t * 0.34)) / RATE
		s[i] = (sin(TAU * phase) + 0.25 * sin(TAU * phase * 2.0)) * 0.4 * sin(PI * t / 6.0)
	return s

func _gen_hum() -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(RATE)
	for i in s.size():
		var t := i / float(RATE)
		s[i] = (sin(TAU * 70 * t) + 0.5 * sin(TAU * 141 * t) + 0.25 * sin(TAU * 350 * t)) * 0.35
	return s

## Eight seconds, four chords. The beat layer shares the tempo so the two stay in step.
func _gen_music(beat: bool) -> PackedFloat32Array:
	var chords := [[45, 52, 60, 64], [41, 48, 57, 64], [48, 55, 60, 67], [43, 50, 59, 62]]
	var s := PackedFloat32Array()
	s.resize(RATE * 8)
	for i in s.size():
		var t := i / float(RATE)
		var bar := int(t / 2.0) % 4
		var v := 0.0
		if beat:
			var k := fmod(t, 0.5)
			v += sin(TAU * (45.0 * k + 30.0 * (1.0 - exp(-k * 30.0)) / 10.0)) * exp(-k * 14.0) * 0.8
			var h := fmod(t + 0.25, 0.5)
			v += randf_range(-1, 1) * exp(-h * 60.0) * 0.18
			var a := fmod(t, 0.25)
			var f := 440.0 * pow(2.0, (chords[bar][int(t / 0.25) % 4] + 12 - 69) / 12.0)
			v += (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * exp(-a * 16.0) * 0.12
		else:
			var env := minf(fmod(t, 2.0) * 3.0, 1.0) * minf((2.0 - fmod(t, 2.0)) * 3.0, 1.0)
			for note in chords[bar]:
				var f := 440.0 * pow(2.0, (note - 69) / 12.0)
				v += (sin(TAU * f * t) + 0.4 * sin(TAU * f * 1.004 * t * 2.0)) * 0.11 * env
		s[i] = v * 0.8
	return s

func beep(freq: float, dur := 0.12, buzz := false) -> void:
	var key := "%d|%.2f|%s" % [int(freq), dur, buzz]
	if not _tones.has(key):
		var s := PackedFloat32Array()
		s.resize(int(RATE * dur))
		for i in s.size():
			var t := i / float(RATE)
			var w := fmod(t * freq, 1.0) * 2.0 - 1.0 if buzz else sin(TAU * freq * t)
			s[i] = w * exp(-t / dur * 4.0) * 0.6
		_tones[key] = _wav(s, false)
	_play(_tones[key], -10.0, 1.0)

var _taps := {}

## Small things on a table: card, chips, tap, rattle, slam, coin, lever, tick, stop and win.
func tap(what: String) -> void:
	if not _taps.has(what):
		_taps[what] = _wav(_gen_tap(what), false)
	_play(_taps[what], {"tick": -24.0, "card": -15.0, "slam": -9.0}.get(what, -13.0), randf_range(0.93, 1.07))

func _gen_tap(what: String) -> PackedFloat32Array:
	match what:
		"card":
			return _gen_step(0.09, 34.0, 0.55)
		"tap":
			return _gen_step(0.07, 60.0, 0.22)
		"slam":
			return _gen_step(0.2, 26.0, 0.12)
		"tick":
			return _gen_step(0.02, 200.0, 0.8)
	# the rest rings: pitches, how fast they fade, how often it is struck and how much noise is in it
	var how: Array = {"chips": [[2900.0, 4300.0], 60.0, 3, 0.25], "rattle": [[1500.0, 2300.0], 90.0, 5, 0.6], "coin": [[3100.0, 5200.0], 14.0, 1, 0.05],
		"lever": [[210.0, 530.0], 22.0, 2, 0.5], "stop": [[320.0, 760.0], 40.0, 1, 0.5], "win": [[880.0, 1320.0, 1760.0], 5.0, 4, 0.0]}[what]
	var gap: float = {"win": 0.13, "lever": 0.11}.get(what, 0.035)
	var s := PackedFloat32Array()
	s.resize(int(RATE * (gap * how[2] + 3.5 / how[1])))
	for k in how[2]:
		for i in range(int(gap * k * RATE), s.size()):
			var t: float = i / float(RATE) - gap * k
			var v: float = randf_range(-1, 1) * how[3] * exp(-t * how[1] * 2.0)
			for f in how[0]:
				v += sin(TAU * f * (1.0 + 0.05 * k) * t) / how[0].size()
			s[i] += v * exp(-t * how[1]) * 0.45
	return s

## surface is "stone", "road" or "wet".
func step(surface := "stone") -> void:
	_play(_steps[surface], STEP_DB, randf_range(0.85, 1.15))

func thunder(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	_play(_thunder, -4.0 - delay * 3.0, randf_range(0.75, 1.05))

func _play(stream: AudioStream, db: float, pitch: float) -> void:
	var p := _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

## Where the beat layer is in its loop, in beats of half a second.
func beats() -> float:
	return _beat.get_playback_position() * 2.0 if _beat.playing else -1.0

## Adaptive mix: the beat layer comes in at night and swells near the club.
func update(dt: float, raining: bool, hour: float, club_dist: float, enclosed := 0.0, muffled := false, indoors := false) -> void:
	var night := 1.0 if hour >= 19.0 or hour < 5.0 else 0.0
	var want := -40.0 + night * 18.0 + clampf(1.0 - club_dist / 30.0, 0, 1) * 16.0
	# echo grows between close walls, and walls take the top off the club's beat
	_reverb.wet = move_toward(_reverb.wet, 0.14 + 0.3 * enclosed, dt * 0.4)
	_reverb.room_size = move_toward(_reverb.room_size, 0.6 + 0.25 * enclosed, dt * 0.4)
	_muffle.cutoff_hz = lerpf(_muffle.cutoff_hz, 550.0 if muffled else 9000.0, 1.0 - exp(-dt * 3.0))
	var air: AudioStream = _airs.get(place)
	if air != _air.stream and _air.volume_db <= -45.0:
		_air.stream = air
		if air:
			_air.play()
	_air.volume_db = move_toward(_air.volume_db, -21.0 if air and air == _air.stream and not indoors else -50.0, dt * 14.0)
	_siren_in -= dt
	if _siren_in < 0.0:
		_siren_in = randf_range(50, 130)
		_play(_siren, -33.0, randf_range(0.85, 1.05))
	_beat.volume_db = move_toward(_beat.volume_db, want, dt * 8.0)
	_rain.volume_db = move_toward(_rain.volume_db, (-31.0 if indoors else -20.0) if raining else -60.0, dt * 40.0)
	_rain.stream_paused = _rain.volume_db <= -59.0
	_rain.pitch_scale = 0.6 if indoors else 1.0 # through a roof only the low end is left

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
