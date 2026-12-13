extends Node
## Procedurally generated sound effects (no audio files needed).

const RATE := 22050
var sounds := {}
var pool: Array[AudioStreamPlayer] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 12345
	sounds["pistol"] = _shot(0.22, 22.0, 0.35, 160.0, 0.35, 0.8)
	sounds["smg"] = _shot(0.12, 35.0, 0.45, 220.0, 0.25, 0.6)
	sounds["rifle"] = _shot(0.28, 16.0, 0.3, 120.0, 0.4, 0.85)
	sounds["shotgun"] = _shot(0.45, 9.0, 0.2, 80.0, 0.45, 1.0)
	sounds["sniper"] = _shot(0.7, 6.0, 0.25, 70.0, 0.5, 1.0)
	sounds["rocket"] = _shot(0.5, 5.0, 0.08, 90.0, 0.3, 0.8)
	sounds["explosion"] = _shot(1.2, 3.2, 0.06, 45.0, 0.55, 1.0)
	sounds["hit"] = _tone(0.06, 900.0, 40.0, 0.4)
	sounds["pickup"] = _sweep(0.18, 500.0, 1200.0, 0.45)
	sounds["reload"] = _click2()
	sounds["empty"] = _tone(0.05, 300.0, 60.0, 0.3)
	sounds["death"] = _sweep(0.45, 400.0, 80.0, 0.5)
	sounds["throw"] = _shot(0.15, 25.0, 0.6, 0.0, 0.0, 0.35)
	sounds["bounce"] = _tone(0.05, 250.0, 70.0, 0.25)
	sounds["swish"] = _shot(0.2, 14.0, 0.85, 0.0, 0.0, 0.4)
	sounds["stab"] = _shot(0.12, 30.0, 0.25, 140.0, 0.5, 0.6)
	sounds["flag_take"] = _arp([523.0, 659.0, 784.0], 0.09, 0.35)
	sounds["flag_return"] = _arp([784.0, 659.0, 523.0], 0.09, 0.3)
	sounds["capture"] = _arp([523.0, 659.0, 784.0, 1047.0], 0.12, 0.4)
	sounds["bullpup"] = _shot(0.2, 22.0, 0.35, 140.0, 0.35, 0.75)
	sounds["burst"] = _shot(0.22, 18.0, 0.32, 130.0, 0.38, 0.8)
	sounds["heavy"] = _shot(0.9, 4.5, 0.22, 60.0, 0.55, 1.0)
	sounds["minigun"] = _shot(0.08, 45.0, 0.5, 260.0, 0.2, 0.5)
	sounds["flame"] = _shot(0.18, 12.0, 0.12, 0.0, 0.0, 0.35)
	sounds["gl"] = _shot(0.3, 10.0, 0.15, 110.0, 0.6, 0.7)
	sounds["rail"] = _sweep(0.35, 1800.0, 300.0, 0.35)
	sounds["heal"] = _arp([660.0, 880.0], 0.08, 0.3)
	sounds["armor"] = _arp([440.0, 660.0], 0.08, 0.3)
	sounds["boost"] = _sweep(0.3, 300.0, 1400.0, 0.35)
	sounds["gas"] = _shot(0.8, 3.0, 0.05, 0.0, 0.0, 0.4)
	sounds["stick"] = _tone(0.05, 180.0, 60.0, 0.3)
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)

func play(sname: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not Settings.sound_on or not sounds.has(sname):
		return
	if volume_db < -38.0:
		return
	for p in pool:
		if not p.playing:
			p.stream = sounds[sname]
			p.volume_db = volume_db
			p.pitch_scale = pitch * rng.randf_range(0.94, 1.06)
			p.play()
			return

## Plays a sound at a world position, volume based on distance to the listener.
func play_at(sname: String, pos: Vector2, listener: Vector2) -> void:
	var d := pos.distance_to(listener)
	var vol := -d / 90.0
	play(sname, vol)

func _make(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s

func _shot(dur: float, decay: float, lp: float, tone_f: float, tone_amt: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var y := 0.0
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * decay)
		y += lp * (rng.randf_range(-1.0, 1.0) - y)
		ph += TAU * tone_f * maxf(0.2, 1.0 - t * 1.5) / RATE
		var v := (y * 2.2 * (1.0 - tone_amt) + sin(ph) * tone_amt) * env * vol
		if t < 0.004:
			v *= t / 0.004
		out[i] = v
	return _make(out)

func _tone(dur: float, f: float, decay: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * f * t) * exp(-t * decay) * vol
	return _make(out)

func _sweep(dur: float, f0: float, f1: float, vol: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f0, f1, t / dur)
		ph += TAU * f / RATE
		out[i] = (1.0 if sin(ph) > 0.0 else -1.0) * 0.5 * vol * (1.0 - t / dur)
	return _make(out)

## A short rising/falling melody (flag events).
func _arp(notes: Array, note_len: float, vol: float) -> AudioStreamWAV:
	var n := int(note_len * notes.size() * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := mini(int(t / note_len), notes.size() - 1)
		var lt := t - k * note_len
		ph += TAU * float(notes[k]) / RATE
		var tri := 2.0 * absf(2.0 * (ph / TAU - floorf(ph / TAU + 0.5))) - 1.0
		out[i] = tri * vol * exp(-lt * 9.0) * minf(1.0, lt / 0.005)
	return _make(out)

func _click2() -> AudioStreamWAV:
	var n := int(0.35 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		if t < 0.03:
			v = rng.randf_range(-1, 1) * exp(-t * 120.0) * 0.6
		elif t > 0.25 and t < 0.29:
			v = rng.randf_range(-1, 1) * exp(-(t - 0.25) * 120.0) * 0.7
		out[i] = v
	return _make(out)
