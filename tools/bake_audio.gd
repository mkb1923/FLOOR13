extends SceneTree
## Synthesises base effects in res://assets/audio. These are procedural
## placeholders: replace any file with a recording of the same name.
## Run: godot --headless --path . -s tools/bake_audio.gd

const RATE := 44100

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 1313
	for i in 4:
		_save("step_tile_%d" % i, _step(1900.0 + i * 170.0, 0.016, 0.5, 78.0 + i * 4.0, []))
		_save("step_metal_%d" % i, _step(1300.0 + i * 120.0, 0.02, 0.4, 70.0, [296.0 + i * 9.0, 517.0, 861.0 - i * 14.0]))
		_save("step_soft_%d" % i, _step(420.0 + i * 40.0, 0.045, 0.35, 64.0, []))
	_save("knock", _knocks([0.0, 0.4, 0.82], 1.0))
	_save("knock_slow", _knocks([0.0, 1.05, 2.1], 0.82))
	_save("knock_single", _knocks([0.0], 0.9))
	_save("bang", _knocks([0.0], 0.45))
	_save("chime", _chime([[0.0, 784.0], [0.42, 622.0]]))
	_save("chime_wrong", _chime([[0.0, 739.0], [0.42, 523.0], [0.44, 553.0]]))
	_save("door_slide", _door_slide())
	_save("elevator_stop", _thump(1.1, 52.0, 0.16, 0.5, [143.0, 227.0, 401.0]))
	_save("button", _click(0.12, 2100.0))
	_save("refuse", _refuse())
	_save("creak", _creak())
	_save("slam", _thump(1.4, 58.0, 0.14, 1.0, [96.0, 171.0, 263.0]))
	_save("lamp_pop", _lamp_pop())
	_save("breaker", _breaker())
	_save("power_down", _power_down())
	_save("swell", _swell())
	_save("stinger", _stinger())
	_save("heartbeat", _heartbeat())
	_save("breath", _breath())
	_save("ui_move", _click(0.05, 900.0), 0.25)
	_save("ui_click", _click(0.14, 620.0), 0.5)
	_save("loop_buzz", _seamless(_buzz(4.5), 0.5), 0.5)
	_save("loop_elevator", _seamless(_elevator_hum(7.0), 1.0), 0.7)
	_save("loop_static", _seamless(_static(4.5), 0.5), 0.5)
	_save("loop_vent", _seamless(_vent(9.0), 1.0), 0.5)
	for i in 4:
		_save("step_bare_%d" % i, _bare_step(i))
	_save("phone_buzz", _phone_buzz())
	_save("phone_tick", _click(0.04, 3400.0), 0.3)
	_save("shutter", _shutter())
	_save("old_phone", _old_phone())
	_save("intercom_ring", _intercom_ring())
	_save("door_buzz", _door_buzz())
	_save("keypad", _beep([[0.0, 1180.0, 0.07]]), 0.5)
	_save("keypad_ok", _beep([[0.0, 880.0, 0.09], [0.12, 1320.0, 0.16]]), 0.5)
	_save("keypad_bad", _beep([[0.0, 240.0, 0.14], [0.2, 240.0, 0.22]]), 0.5)
	_save("switch", _click(0.16, 1250.0), 0.8)
	_save("switch_bad", _thump(0.5, 70.0, 0.05, 0.9, [190.0]))
	_save("handle", _handle())
	_save("scratch", _scratch())
	_save("radio_burst", _radio_burst(), 0.6)
	_save("thunder", _thunder(), 0.8)
	_save("cardboard", _cardboard(), 0.6)
	_save("whoosh", _whoosh(), 0.6)
	_save("loop_breath", _seamless(_panting(5.0), 0.4), 0.7)
	_save("loop_rain", _seamless(_rain(9.0, 0.55), 1.0), 0.6)
	_save("loop_rain_inside", _seamless(_rain(9.0, 0.05), 1.0), 0.5)
	_save("loop_city", _seamless(_city(16.0), 2.0), 0.5)
	_save("loop_tv", _seamless(_tv_tuning(11.0), 1.0), 0.5)
	_save("loop_household", _seamless(_household(14.0), 1.0), 0.5)
	_save("loop_clocks", _seamless(_clocks(6.0), 0.02), 0.5)
	_save("loop_radio", _seamless(_static(4.5), 0.5), 0.35)
	_save("loop_transformer", _seamless(_transformer(5.0), 0.5), 0.6)
	_save("loop_drone", _seamless(_drone(26.0, [41.2, 41.5, 61.9, 82.1, 123.9], 0.25), 2.0), 0.7)
	_save("loop_drone_dark", _seamless(_drone(26.0, [36.7, 38.9, 55.1, 58.4, 77.6, 116.9], 0.5), 2.0), 0.8)
	quit()


# --- Helpers ----------------------------------------------------------------

func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


func _n() -> float:
	return _rng.randf_range(-1.0, 1.0)


func _save(name: String, data: PackedFloat32Array, peak := 0.85) -> void:
	var top := 0.0001
	for v in data:
		top = maxf(top, absf(v))
	var loop := name.begins_with("loop_")
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		var v := data[i] / top * peak
		if not loop:
			v *= clampf(float(data.size() - i) / 400.0, 0.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	var err := wav.save_to_wav("res://assets/audio/%s.wav" % name)
	if err != OK:
		printerr(name, " ", error_string(err))


## Equal-power crossfade of the tail into the head so the loop has no seam.
func _seamless(data: PackedFloat32Array, fade: float) -> PackedFloat32Array:
	var f := int(fade * RATE)
	var size := data.size() - f
	var out := data.slice(0, size)
	for i in f:
		var t := float(i) / f
		out[i] = data[i] * sqrt(t) + data[size + i] * sqrt(1.0 - t)
	return out


## Adds white noise through a resonant band-pass with an exponential decay.
func _add_noise(b: PackedFloat32Array, at: float, freq: float, q: float, decay: float, gain: float, attack := 0.0005) -> void:
	var low := 0.0
	var band := 0.0
	var f := 2.0 * sin(PI * minf(freq, 7000.0) / RATE)
	var start := int(at * RATE)
	for i in range(start, mini(b.size(), start + int(decay * 8.0 * RATE))):
		var t := float(i - start) / RATE
		low += f * band
		band += f * (_n() - low - q * band)
		b[i] += band * gain * minf(t / attack, 1.0) * exp(-t / decay)


func _add_tone(b: PackedFloat32Array, at: float, freq: float, decay: float, gain: float, drop := 0.0) -> void:
	var start := int(at * RATE)
	var phase := 0.0
	for i in range(start, mini(b.size(), start + int(decay * 8.0 * RATE))):
		var t := float(i - start) / RATE
		phase += TAU * freq * (1.0 + drop * exp(-t * 40.0)) / RATE
		b[i] += sin(phase) * gain * minf(t * 1500.0, 1.0) * exp(-t / decay)


# --- One-shots --------------------------------------------------------------

func _step(tap: float, tap_decay: float, tap_gain: float, thump: float, modes: Array) -> PackedFloat32Array:
	var b := _buf(0.55)
	_add_tone(b, 0.0, thump, 0.035, 0.8, 0.8)
	_add_noise(b, 0.0, tap, 0.7, tap_decay, tap_gain)
	_add_noise(b, 0.055 + _rng.randf() * 0.02, tap * 0.8, 0.9, tap_decay * 1.4, tap_gain * 0.45, 0.004)
	_add_noise(b, 0.0, 260.0, 1.0, 0.05, 0.3)
	for m: float in modes:
		_add_tone(b, 0.0, m, 0.09, 0.16)
	return b


func _knocks(times: Array, pitch: float) -> PackedFloat32Array:
	var b := _buf(float(times.back()) + 0.9)
	for t: float in times:
		var g := _rng.randf_range(0.85, 1.0)
		for m: Array in [[118.0, 0.07, 0.9], [203.0, 0.05, 0.6], [347.0, 0.035, 0.4], [588.0, 0.02, 0.25]]:
			_add_tone(b, t, m[0] * pitch, m[1] / pitch, m[2] * g, 0.15)
		_add_noise(b, t, 1500.0 * pitch, 0.9, 0.008, 0.5 * g)
		_add_noise(b, t, 180.0, 0.8, 0.12, 0.25 * g)
	return b


func _chime(notes: Array) -> PackedFloat32Array:
	var b := _buf(2.4)
	for note: Array in notes:
		for h: Array in [[1.0, 0.55, 0.6], [2.0, 0.3, 0.2], [3.01, 0.16, 0.1], [5.4, 0.06, 0.06]]:
			_add_tone(b, note[0], note[1] * h[0], h[1], h[2])
	return b


func _door_slide() -> PackedFloat32Array:
	var b := _buf(2.1)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var env := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.45, 1.75, t))
		lp += 0.09 * (_n() - lp)
		b[i] = env * (lp * 1.1 + 0.16 * sin(TAU * 47.0 * t) + 0.07 * sin(TAU * 141.0 * t + 2.0 * sin(TAU * 3.0 * t)))
	for k in 9:
		_add_noise(b, 0.2 + k * 0.15 + _rng.randf() * 0.04, 1100.0, 0.6, 0.012, 0.16)
	_add_tone(b, 0.02, 92.0, 0.05, 0.35, 0.5)
	_add_tone(b, 1.7, 66.0, 0.08, 0.7, 0.6)
	_add_noise(b, 1.7, 700.0, 0.7, 0.04, 0.4)
	return b


func _thump(length: float, freq: float, decay: float, noise: float, modes: Array) -> PackedFloat32Array:
	var b := _buf(length)
	_add_tone(b, 0.0, freq, decay, 1.0, 0.9)
	_add_noise(b, 0.0, 520.0, 0.8, 0.07, noise)
	_add_noise(b, 0.07, 1400.0, 0.8, 0.05, noise * 0.3)
	for m: float in modes:
		_add_tone(b, 0.0, m, 0.13, 0.22)
	return b


func _click(length: float, freq: float) -> PackedFloat32Array:
	var b := _buf(length)
	_add_noise(b, 0.0, freq, 0.5, 0.006, 1.0)
	_add_tone(b, 0.0, freq * 0.25, 0.012, 0.4)
	return b


func _refuse() -> PackedFloat32Array:
	var b := _buf(0.6)
	for i in b.size():
		var t := float(i) / RATE
		var on := 1.0 if (t < 0.17 or (t > 0.25 and t < 0.48)) else 0.0
		b[i] = on * (tanh(3.0 * sin(TAU * 138.0 * t)) * 0.5 + 0.2 * sin(TAU * 415.0 * t))
	return b


func _creak() -> PackedFloat32Array:
	var b := _buf(2.6)
	var t := 0.1
	while t < 2.2:
		var x := t / 2.2
		var g := sin(PI * x) * _rng.randf_range(0.5, 1.0)
		for m: Array in [[390.0, 0.011, 0.5], [870.0, 0.007, 0.4], [1630.0, 0.004, 0.22]]:
			_add_tone(b, t, m[0] * (0.85 + 0.35 * x), m[1], m[2] * g)
		t += 1.0 / (24.0 + 46.0 * absf(sin(x * 5.0)) + _rng.randf() * 8.0)
	return b


func _lamp_pop() -> PackedFloat32Array:
	var b := _buf(0.7)
	_add_noise(b, 0.0, 3200.0, 0.4, 0.01, 1.0)
	_add_noise(b, 0.03, 5200.0, 0.3, 0.06, 0.3)
	for i in int(0.25 * RATE):
		var t := float(i) / RATE
		b[i] += 0.25 * tanh(4.0 * sin(TAU * 100.0 * t)) * (1.0 - t / 0.25)
	return b


func _breaker() -> PackedFloat32Array:
	var b := _buf(0.9)
	_add_noise(b, 0.0, 1500.0, 0.5, 0.01, 0.6)
	_add_noise(b, 0.11, 900.0, 0.5, 0.025, 1.0)
	_add_tone(b, 0.11, 74.0, 0.09, 1.0, 0.7)
	_add_tone(b, 0.11, 311.0, 0.05, 0.3)
	return b


func _power_down() -> PackedFloat32Array:
	var b := _buf(2.2)
	var phase := 0.0
	for i in b.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(124.0, 21.0, pow(minf(t / 1.9, 1.0), 0.6)) / RATE
		b[i] = (sin(phase) + 0.4 * sin(phase * 2.0) + 0.25 * sin(phase * 3.0)) * exp(-t * 1.5)
	_add_noise(b, 0.0, 600.0, 0.6, 0.04, 0.9)
	return b


func _swell() -> PackedFloat32Array:
	var b := _buf(3.6)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var env := pow(t / 3.5, 3.0) * (1.0 - smoothstep(3.45, 3.58, t))
		lp += (0.02 + 0.2 * env) * (_n() - lp)
		var s := 0.0
		for f: float in [55.0, 58.2, 110.7, 164.0, 233.6]:
			s += sin(TAU * f * t + 1.5 * sin(TAU * 0.7 * t + f))
		b[i] = env * (s * 0.18 + lp * 0.9)
	return b


func _stinger() -> PackedFloat32Array:
	var b := _buf(3.2)
	var phases := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var freqs := [233.0, 247.6, 466.0, 498.0, 738.0, 1121.0]
	var wobble := 0.0
	for i in b.size():
		var t := float(i) / RATE
		wobble += 0.004 * (_n() - wobble)
		var s := 0.0
		for k in freqs.size():
			phases[k] = fmod(phases[k] + freqs[k] * (1.0 + wobble * 0.9) / RATE, 1.0)
			s += (phases[k] * 2.0 - 1.0) / (1.0 + k * 0.35)
		b[i] = tanh(s * 0.7) * 0.6 * minf(t * 300.0, 1.0) * exp(-t * 1.5)
	_add_tone(b, 0.0, 38.0, 0.55, 1.1, 1.2)
	_add_noise(b, 0.0, 2400.0, 0.7, 0.09, 0.7)
	return b


func _heartbeat() -> PackedFloat32Array:
	var b := _buf(0.95)
	_add_tone(b, 0.02, 46.0, 0.07, 1.0, 0.5)
	_add_tone(b, 0.27, 41.0, 0.08, 0.7, 0.5)
	return b


func _breath() -> PackedFloat32Array:
	var b := _buf(3.0)
	var low := 0.0
	var band := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var env := pow(maxf(sin(PI * t / 1.2), 0.0), 2.0) * 0.6 if t < 1.2 else pow(maxf(sin(PI * (t - 1.35) / 1.6), 0.0), 1.5)
		var f := 2.0 * sin(PI * (1250.0 if t < 1.2 else 780.0) / RATE)
		low += f * band
		band += f * (_n() - low - 0.55 * band)
		b[i] = band * env if t < 2.95 else 0.0
	return b


# --- Loops ------------------------------------------------------------------

func _buzz(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var hp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var s := 0.0
		for h in range(1, 9):
			s += sin(TAU * 100.0 * h * t + h * h) / h * (1.4 if h % 2 == 0 else 0.7)
		var n := _n()
		hp += 0.4 * (n - hp)
		b[i] = s * 0.2 + (n - hp) * 0.05 * (0.6 + 0.4 * sin(TAU * 100.0 * t))
	return b


func _elevator_hum(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += 0.03 * (_n() - lp)
		var wow := 1.0 + 0.18 * sin(TAU * 1.5 * t) + 0.08 * sin(TAU * 4.0 * t)
		b[i] = wow * (0.5 * sin(TAU * 48.0 * t) + 0.3 * sin(TAU * 96.0 * t + 1.0) + 0.14 * sin(TAU * 145.0 * t) + 0.06 * sin(TAU * 386.0 * t)) + lp * 1.1
	return b


func _static(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var lp := 0.0
	for i in b.size():
		var n := _n()
		lp += 0.35 * (n - lp)
		b[i] = lp + 0.08 * sin(TAU * 50.0 * i / RATE)
	return b


func _vent(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var a := 0.0
	var c := 0.0
	for i in b.size():
		var t := float(i) / RATE
		a += 0.035 * (_n() - a)
		c += 0.05 * (a - c)
		b[i] = c * (1.0 + 0.25 * sin(TAU * 0.25 * t))
	return b


func _drone(length: float, freqs: Array, air: float) -> PackedFloat32Array:
	var b := _buf(length)
	var a := 0.0
	var c := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var s := 0.0
		for k in freqs.size():
			s += sin(TAU * freqs[k] * t + k) * (0.6 + 0.4 * sin(TAU * t * (0.04 + 0.023 * k) + k * 1.7)) / (1.0 + k * 0.5)
		a += 0.012 * (_n() - a)
		c += 0.03 * (a - c)
		b[i] = s * 0.3 + c * air * 9.0 * (0.6 + 0.4 * sin(TAU * t * 0.077))
	return b


# --- Phase 2 ----------------------------------------------------------------

func _bare_step(i: int) -> PackedFloat32Array:
	var b := _buf(0.35)
	_add_tone(b, 0.0, 84.0 - i * 5.0, 0.045, 1.0, 1.4)
	_add_noise(b, 0.0, 900.0 + i * 130.0, 0.8, 0.022, 0.9)
	_add_noise(b, 0.03, 2600.0, 0.6, 0.012, 0.22)
	return b


func _phone_buzz() -> PackedFloat32Array:
	var b := _buf(0.95)
	for i in b.size():
		var t := float(i) / RATE
		var on := 1.0 if fmod(t, 0.48) < 0.3 else 0.0
		b[i] = on * tanh(2.5 * sin(TAU * 158.0 * t)) * (0.6 + 0.3 * sin(TAU * 31.0 * t)) + on * 0.1 * _n()
	return b


func _shutter() -> PackedFloat32Array:
	var b := _buf(0.3)
	_add_noise(b, 0.0, 2800.0, 0.5, 0.008, 1.0)
	_add_noise(b, 0.075, 1900.0, 0.5, 0.014, 0.8)
	return b


func _old_phone() -> PackedFloat32Array:
	var b := _buf(3.2)
	for k in 34:
		var t := 0.02 + k * 0.047
		if k > 16:
			t += 0.28
		for m: Array in [[1010.0, 0.3], [1290.0, 0.26], [2540.0, 0.1], [3890.0, 0.05]]:
			_add_tone(b, t, m[0] + (14.0 if k % 2 else 0.0), 0.07, m[1])
	return b


func _intercom_ring() -> PackedFloat32Array:
	var b := _buf(1.9)
	for i in b.size():
		var t := float(i) / RATE
		if fmod(t, 0.95) < 0.6:
			b[i] = 0.5 * sin(TAU * 425.0 * t) * (0.7 + 0.3 * sin(TAU * 24.0 * t)) + 0.04 * _n()
	return b


func _door_buzz() -> PackedFloat32Array:
	var b := _buf(1.3)
	for i in int(1.0 * RATE):
		var t := float(i) / RATE
		b[i] = tanh(5.0 * sin(TAU * 50.0 * t) + 2.0 * sin(TAU * 150.0 * t)) * 0.5 + 0.08 * _n()
	_add_tone(b, 1.0, 130.0, 0.05, 0.9, 0.6)
	_add_noise(b, 1.0, 1800.0, 0.5, 0.02, 0.8)
	return b


func _beep(tones: Array) -> PackedFloat32Array:
	var b := _buf(0.6)
	for tone: Array in tones:
		for i in int(tone[2] * RATE):
			var t := float(i) / RATE
			b[int(tone[0] * RATE) + i] += tanh(1.8 * sin(TAU * tone[1] * t)) * minf(minf(t, tone[2] - t) * 400.0, 1.0)
	return b


func _handle() -> PackedFloat32Array:
	var b := _buf(1.5)
	for t: float in [0.0, 0.16, 0.5, 0.62, 0.74, 1.05]:
		_add_noise(b, t, 1700.0 + _rng.randf() * 900.0, 0.35, 0.018, 0.8)
		_add_tone(b, t, 640.0, 0.02, 0.25)
	return b


func _scratch() -> PackedFloat32Array:
	var b := _buf(2.2)
	for s: float in [0.05, 0.6, 0.95, 1.5]:
		var t := s
		while t < s + 0.42:
			_add_noise(b, t, 2300.0 + _rng.randf() * 1400.0, 0.5, 0.006, _rng.randf_range(0.2, 0.7))
			t += 0.008
	return b


func _radio_burst() -> PackedFloat32Array:
	var b := _buf(0.7)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += 0.4 * (_n() - lp)
		b[i] = (lp + 0.25 * sin(TAU * (900.0 + 1500.0 * t) * t)) * minf(t * 90.0, 1.0) * (1.0 - smoothstep(0.45, 0.7, t))
	return b


func _thunder() -> PackedFloat32Array:
	var b := _buf(6.0)
	var a := 0.0
	var c := 0.0
	var gust := 0.0
	for i in b.size():
		var t := float(i) / RATE
		if i % 2200 == 0:
			gust = _rng.randf_range(0.3, 1.0)
		a += 0.02 * (_n() * gust - a)
		c += 0.02 * (a - c)
		b[i] = c * minf(t * 2.5, 1.0) * exp(-t * 0.55)
	return b


func _cardboard() -> PackedFloat32Array:
	var b := _buf(1.0)
	var t := 0.0
	while t < 0.75:
		_add_noise(b, t, 1500.0 + _rng.randf() * 1500.0, 0.8, 0.012, _rng.randf_range(0.1, 0.8))
		t += _rng.randf_range(0.01, 0.06)
	_add_tone(b, 0.02, 120.0, 0.05, 0.5, 0.4)
	return b


func _whoosh() -> PackedFloat32Array:
	var b := _buf(0.6)
	var low := 0.0
	var band := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := 2.0 * sin(PI * (300.0 + 900.0 * sin(PI * t / 0.6)) / RATE)
		low += f * band
		band += f * (_n() - low - 0.6 * band)
		b[i] = band * pow(sin(PI * t / 0.6), 2.0)
	return b


func _panting(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var low := 0.0
	var band := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var c := fmod(t, 0.92) / 0.92
		var env := pow(sin(PI * minf(c / 0.42, 1.0)), 2.0) * 0.6 if c < 0.42 else pow(sin(PI * (c - 0.42) / 0.58), 1.5)
		var f := 2.0 * sin(PI * (1500.0 if c < 0.42 else 820.0) / RATE)
		low += f * band
		band += f * (_n() - low - 0.4 * band)
		b[i] = band * env * (1.0 + 0.5 * sin(TAU * 38.0 * t))
	return b


func _rain(length: float, bright: float) -> PackedFloat32Array:
	var b := _buf(length)
	var a := 0.0
	var c := 0.0
	for i in b.size():
		var n := _n()
		a += (0.06 + bright * 0.5) * (n - a)
		c += 0.02 * (a - c)
		b[i] = a * 0.35 + c * 1.3
	for k in int(length * 90.0 * bright):
		_add_noise(b, _rng.randf() * (length - 0.1), _rng.randf_range(1500.0, 5000.0), 0.4, 0.004, _rng.randf_range(0.1, 0.5))
	return b


func _city(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var a := 0.0
	var c := 0.0
	for i in b.size():
		var t := float(i) / RATE
		a += 0.03 * (_n() - a)
		c += 0.03 * (a - c)
		b[i] = c * (1.3 + 0.9 * sin(TAU * t / length * 2.0) + 0.4 * sin(TAU * t / length * 5.0)) + 0.012 * sin(TAU * 62.0 * t)
	return b


func _tv_tuning(length: float) -> PackedFloat32Array:
	var b := _static(length)
	for i in b.size():
		var t := float(i) / RATE
		var chord := sin(TAU * 220.0 * t) + sin(TAU * 277.2 * t) + sin(TAU * 329.6 * t)
		b[i] = b[i]*0.055 + chord * 0.018 * (0.5 + 0.5 * sin(TAU * t / length))
	return b


func _household(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	var lp := 0.0
	for i in b.size():
		lp += 0.02 * (_n() - lp)
		b[i] = lp * 0.18
	for t: float in [0.8, 1.1, 3.4, 5.9, 6.05, 6.5, 9.2, 11.7, 11.95]:
		for m: float in [1230.0, 2110.0, 3350.0]:
			_add_tone(b, t, m * _rng.randf_range(0.9, 1.1), 0.05, 0.12)
	for t: float in [2.2, 4.6, 8.1, 8.7, 12.4]:
		_add_tone(b, t, 92.0, 0.06, 0.5, 0.5)
	return b


func _clocks(length: float) -> PackedFloat32Array:
	var b := _buf(length + 0.02)
	for c in 7:
		var off := _rng.randf() * 0.9
		var f := _rng.randf_range(1700.0, 3900.0)
		for s in int(length):
			_add_noise(b, s + off, f * (1.0 if s % 2 else 0.86), 0.25, 0.006, _rng.randf_range(0.4, 0.6))
	return b


func _transformer(length: float) -> PackedFloat32Array:
	var b := _buf(length)
	for i in b.size():
		var t := float(i) / RATE
		b[i] = 0.5 * sin(TAU * 50.0 * t) + 0.4 * sin(TAU * 100.0 * t + 0.4) + 0.2 * tanh(3.0 * sin(TAU * 200.0 * t)) * (0.7 + 0.3 * sin(TAU * 2.0 * t)) + 0.02 * _n()
	return b
