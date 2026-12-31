class_name Synth
extends RefCounted
## Makes every sound in code, so the game needs no audio files or licences.
## The same name always gives the same sound.

const RATE := 22050
const LOOPS := ["wind_soft", "wind_open", "wind_high", "water", "engine", "glide",
		"music_day", "music_night"]
const ONE_SHOTS := ["step", "jump", "land", "splash", "grip", "pickup", "craft", "build",
		"repair", "drink", "eat", "hurt", "bird", "chime", "cricket", "frog", "drip", "cry",
		"thud", "call", "warn", "bellow", "chitter"]


## Every sound by name. It takes a while, so call it from a worker thread.
static func make_all() -> Dictionary:
	var out := {}
	for name: String in LOOPS + ONE_SHOTS:
		out[name] = make(name)
	return out


static func make(name: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	var s: PackedFloat32Array
	match name:
		"wind_soft": s = _noise(rng, 6.0, 500.0, 0.35, 0.17)
		"wind_open": s = _noise(rng, 6.0, 1100.0, 0.5, 0.34)
		"wind_high": s = _noise(rng, 7.0, 750.0, 0.75, 0.29)
		"water": s = _noise(rng, 5.0, 1800.0, 0.6, 1.7)
		"glide": s = _noise(rng, 3.0, 1600.0, 0.3, 0.67)
		"engine": s = _engine(rng)
		"music_day": s = _music(rng, [0, 4, 7, 9, 12, 16], 196.0)
		"music_night": s = _music(rng, [0, 3, 7, 10, 12, 15], 146.8)
		"step": s = _burst(rng, 0.09, 900.0, 0.5)
		"jump": s = _tone(rng, 220.0, 380.0, 0.14, 0.25, 0.15)
		"land": s = _burst(rng, 0.18, 400.0, 0.9)
		"splash": s = _burst(rng, 0.45, 2500.0, 0.6)
		"grip": s = _burst(rng, 0.07, 1500.0, 0.4)
		"pickup": s = _notes([660.0, 880.0], 0.08)
		"craft": s = _notes([440.0, 554.4, 659.3], 0.11)
		"build": s = _join([_burst(rng, 0.12, 600.0, 0.8), _burst(rng, 0.16, 450.0, 0.8)])
		"repair": s = _notes([392.0, 523.3, 784.0], 0.16)
		"drink": s = _join([_tone(rng, 300.0, 520.0, 0.1, 0.0, 0.4), _tone(rng, 260.0, 480.0, 0.12, 0.0, 0.4)])
		"eat": s = _join([_burst(rng, 0.08, 1800.0, 0.6), _burst(rng, 0.1, 1400.0, 0.5)])
		"hurt": s = _tone(rng, 240.0, 90.0, 0.25, 0.3, 0.5)
		"bird": s = _join([_tone(rng, 1800.0, 2600.0, 0.09, 0.0, 0.3), _tone(rng, 2400.0, 1900.0, 0.12, 0.0, 0.3)])
		"chime": s = _tone(rng, 1318.5, 1318.5, 1.1, 0.0, 0.2)
		"cricket": s = _join([_tone(rng, 4200.0, 4200.0, 0.04, 0.0, 0.2), _silence(0.03),
				_tone(rng, 4200.0, 4200.0, 0.04, 0.0, 0.2), _silence(0.03), _tone(rng, 4200.0, 4200.0, 0.04, 0.0, 0.2)])
		"frog": s = _join([_tone(rng, 180.0, 150.0, 0.14, 0.15, 0.45), _silence(0.08), _tone(rng, 170.0, 140.0, 0.18, 0.15, 0.45)])
		"drip": s = _tone(rng, 900.0, 1700.0, 0.09, 0.0, 0.35)
		"cry": s = _tone(rng, 1500.0, 700.0, 0.9, 0.05, 0.25)
		"thud": s = _mix(_tone(rng, 75.0, 32.0, 0.6, 0.1, 0.9), _burst(rng, 0.35, 180.0, 0.6))
		"call": s = _join([_tone(rng, 90.0, 135.0, 1.3, 0.08, 0.7), _tone(rng, 135.0, 70.0, 1.8, 0.08, 0.7)])
		"warn": s = _tone(rng, 55.0, 85.0, 1.6, 0.35, 0.8)
		"bellow": s = _mix(_tone(rng, 160.0, 60.0, 2.2, 0.3, 0.7), _tone(rng, 243.0, 92.0, 2.2, 0.0, 0.3))
		"chitter": s = _join([_burst(rng, 0.03, 5000.0, 0.5), _silence(0.02), _burst(rng, 0.03, 5000.0, 0.5),
				_silence(0.02), _burst(rng, 0.03, 4000.0, 0.5)])
		_:
			push_error("Unknown sound: %s" % name)
			s = _silence(0.1)
	return _stream(s, name in LOOPS)


static func _stream(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	# Loud mixes are scaled down, so that no sound clips.
	var peak := 0.0
	for v in samples:
		peak = maxf(peak, absf(v))
	var scale := 0.9 / peak if peak > 0.9 else 1.0
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(samples[i] * scale * 32767.0))
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = RATE
	out.data = bytes
	if loop:
		out.loop_mode = AudioStreamWAV.LOOP_FORWARD
		out.loop_end = samples.size()
	return out


static func _silence(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## A pitched sound that slides from one frequency to another and fades out.
static func _tone(rng: RandomNumberGenerator, from: float, to: float, seconds: float,
		noise: float, gain: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	var phase := 0.0
	var n := out.size()
	for i in n:
		var t := float(i) / n
		phase += TAU * lerpf(from, to, t) / RATE
		var envelope := minf(1.0, i / (RATE * 0.01)) * (1.0 - t) * (1.0 - t)
		out[i] = (sin(phase) + sin(phase * 2.0) * 0.3 + rng.randf_range(-1.0, 1.0) * noise) \
				* envelope * gain
	return out


## A short filtered noise hit.
static func _burst(rng: RandomNumberGenerator, seconds: float, cutoff: float,
		gain: float) -> PackedFloat32Array:
	var out := _silence(seconds)
	var k := 1.0 - exp(-TAU * cutoff / RATE)
	var low := 0.0
	var n := out.size()
	for i in n:
		low += (rng.randf_range(-1.0, 1.0) - low) * k
		var t := float(i) / n
		out[i] = low * (1.0 - t) * (1.0 - t) * gain * 2.0
	return out


## A seamless loop of filtered noise that swells and fades.
static func _noise(rng: RandomNumberGenerator, seconds: float, cutoff: float, swell: float,
		rate_hz: float) -> PackedFloat32Array:
	var fade := int(RATE * 0.5)
	var n := int(seconds * RATE)
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var k := 1.0 - exp(-TAU * cutoff / RATE)
	var low := 0.0
	var deep := 0.0
	# Whole cycles per loop, so the swell has no jump at the seam.
	var cycles := maxf(1.0, roundf(rate_hz * seconds))
	for i in n + fade:
		low += (rng.randf_range(-1.0, 1.0) - low) * k
		deep += (low - deep) * 0.02
		var wave := 1.0 - swell * (0.5 + 0.5 * sin(TAU * cycles * i / n))
		raw[i] = (low - deep) * wave * 1.4
	return _seamless(raw, n)


## Blend the extra tail into the head.
static func _seamless(raw: PackedFloat32Array, length: int) -> PackedFloat32Array:
	var fade := raw.size() - length
	var out := raw.slice(0, length)
	for i in fade:
		var t := float(i) / fade
		out[i] = raw[i] * t + raw[length + i] * (1.0 - t)
	return out


static func _engine(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var out := _silence(2.0)
	var low := 0.0
	for i in out.size():
		var t := float(i) / RATE
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.08
		# Whole cycles in 2 s, so the loop is seamless.
		out[i] = sin(TAU * 55.0 * t) * 0.35 + sin(TAU * 82.5 * t) * 0.2 \
				+ sin(TAU * 110.5 * t) * 0.1 + low * 0.5
	return out


## A slow, quiet line of soft notes over a drone. 24 s, then it repeats.
static func _music(rng: RandomNumberGenerator, scale: Array, root: float) -> PackedFloat32Array:
	const LENGTH := 24.0
	var out := _silence(LENGTH)
	var n := out.size()
	var drone := roundf(root * 0.5 * LENGTH) / LENGTH
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * drone * t) * 0.10 * (0.7 + 0.3 * sin(TAU * t / 12.0))
	for beat in 12:
		var semitone: int = scale[rng.randi_range(0, scale.size() - 1)]
		var freq := root * pow(2.0, semitone / 12.0)
		var start := int(beat * 2.0 * RATE)
		var count := int(3.5 * RATE)
		for i in count:
			var t := float(i) / RATE
			var envelope := minf(1.0, t / 0.6) * pow(1.0 - float(i) / count, 2.0)
			# A note near the end wraps to the start.
			out[(start + i) % n] += (sin(TAU * freq * t) + sin(TAU * freq * 2.0 * t) * 0.15) * envelope * 0.16
	return out


static func _notes(freqs: Array, each: float) -> PackedFloat32Array:
	var parts: Array = []
	var rng := RandomNumberGenerator.new()
	for f: float in freqs:
		parts.append(_tone(rng, f, f, each * 1.6, 0.0, 0.4))
	return _join(parts)


static func _join(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for part: PackedFloat32Array in parts:
		out.append_array(part)
	return out


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var other := b if a.size() >= b.size() else a
	for i in other.size():
		out[i] += other[i]
	return out
