class_name AudioGen
extends RefCounted
## Procedural sounds so the project needs no audio files.

static func _wav(s: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var b := PackedByteArray()
	b.resize(s.size() * 2)
	for i in s.size():
		b.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = b
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = s.size()
	return w

static func wind() -> AudioStreamWAV:
	var rate := 22050
	var n := rate * 2
	var x := 2000
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var raw := PackedFloat32Array()
	raw.resize(n + x)
	var lp := 0.0
	for i in n + x:
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.06
		raw[i] = lp * 2.2
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = raw[i] if i >= x else lerpf(raw[n + i], raw[i], float(i) / x)
	return _wav(out, rate, true)

static func thwip() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.3)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in n:
		var t := float(i) / n
		ph += TAU * lerpf(500.0, 2400.0, t * t) / rate
		var env := sin(PI * t) * (1.0 - t)
		s[i] = (sin(ph) * 0.35 + rng.randf_range(-1.0, 1.0) * 0.25) * env
	return _wav(s, rate, false)

static func beep() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.25)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / rate
		s[i] = (sin(TAU * 880.0 * t) + sin(TAU * 1320.0 * t) * 0.5) * 0.25 * exp(-t * 12.0)
	return _wav(s, rate, false)

static func pad() -> AudioStreamWAV:
	var rate := 11025
	var secs := 8
	var n := rate * secs
	var notes: Array[float] = [110.0, 164.875, 220.0, 261.625, 329.625]
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for k in notes.size():
			var lfo := 0.65 + 0.35 * sin(TAU * t * (k + 1) / secs)
			v += sin(TAU * notes[k] * t) * lfo * 0.09
		s[i] = v
	return _wav(s, rate, true)
