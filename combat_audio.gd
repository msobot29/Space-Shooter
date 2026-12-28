extends RefCounted
## One-shot combat cues. Each row holds duration (s), gain (dB), minimum gap (ms).
## Cooldowns affect playback only, never simulation or projectile admission.
const CUES := {
	"hit": [0.067, -17.0, 35],
	"destroy": [0.225, -12.0, 52],
	"armor_destroy": [0.385, -11.0, 85],
	"blast": [0.29, -15.0, 85],
	"hurt": [0.42, -9.0, 120],
	"player_block": [0.18, -11.0, 85],
	"shield_hit": [0.143, -13.0, 50],
	"shield_break": [0.47, -10.0, 110],
	"boss_warning": [0.39, -12.0, 180],
	"boss_salvo": [0.245, -12.0, 65],
	"boss_barrage": [0.36, -12.0, 65],
	"boss_wave": [0.48, -12.0, 65],
	"leviathan_salvo": [0.51, -11.0, 100],
	"boss": [1.16, -9.0, 350],
}

var last_played := {}

func admit(kind: String, now_ms: int) -> bool:
	if not CUES.has(kind): return true
	if last_played.has(kind) and now_ms - int(last_played[kind]) < int(CUES[kind][2]):
		return false
	last_played[kind] = now_ms
	return true

static func render(kind: String, rate: int) -> AudioStreamWAV:
	var frames := roundi(float(CUES[kind][0]) * rate)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 479 + CUES.keys().find(kind)
	var bass := 0.0
	var body := 0.0
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / rate
		var u := float(i) / frames
		var noise := rng.randf_range(-1.0, 1.0)
		body += 0.43 * (noise - body)
		bass += 0.049 * (body - bass)
		var grit := body - bass
		var tail := exp(-4.2 * u)
		var wave := 0.0
		match kind:
			"hit":
				wave = tail * (0.92 * grit + 0.42 * sin(TAU * t * (670.0 - 300.0 * u)))
			"destroy", "armor_destroy", "blast", "hurt", "boss":
				var weight := 1.0 if kind == "destroy" else (0.49 if kind == "boss" else 0.71)
				phase += TAU * weight * (94.0 + 238.0 * exp(-52.0 * t)) / rate
				wave = tail * (0.63 * sin(phase) + 2.4 * bass + grit * (1.4 - u))
				if kind == "armor_destroy":
					wave += 0.4 * sin(phase * 5.4) * tail + 0.8 * grit * burst(t, 0.085)
				elif kind == "blast":
					wave += 1.35 * bass * (1.0 - u) + 0.31 * sin(phase * 2.4) * tail
				elif kind == "hurt":
					wave += 0.38 * sin(TAU * t * (525.0 - 220.0 * u)) * (1.0 - u)
				elif kind == "boss":
					var secondary := burst(t, 0.146) + 0.88 * burst(t, 0.358)
					wave += secondary * (0.5 * sin(phase * 1.52) + 1.9 * bass + grit)
					wave += 1.4 * bass * (1.0 - u)
			"player_block", "shield_hit", "shield_break":
				var friendly := kind == "player_block"
				var hz := 385.0 + 620.0 * u if friendly else 1030.0 - 570.0 * u
				phase += TAU * hz / rate
				wave = tail * (0.64 * sin(phase + 0.54 * sin(phase * 2.6)) + 0.45 * grit)
				if kind == "shield_break":
					wave += (1.0 - u) * (0.44 * sin(phase * 0.32) + grit * (0.7 + 0.48 * cos(phase * 0.04)))
			"boss_warning":
				# Two rising pulses, well before the actual launch.
				var age := t if t < 0.18 else t - 0.18
				wave = 0.62 * sin(TAU * age * (355.0 + 610.0 * age)) * exp(-16.0 * age) * smoothstep(0.0, 0.004, age)
			"boss_salvo", "boss_barrage", "boss_wave", "leviathan_salvo":
				var hz := 180.0 + 400.0 * exp(-32.0 * t)
				if kind == "boss_barrage": hz = 135.0 + 340.0 * exp(-22.0 * t)
				if kind == "boss_wave": hz = 81.0 + 245.0 * u
				if kind == "leviathan_salvo": hz = 66.0 + 122.0 * exp(-13.0 * t)
				phase += TAU * hz / rate
				var gate := 1.0
				if kind == "boss_barrage": gate = 0.64 + 0.36 * cos(TAU * t * 22.0)
				if kind == "boss_wave": gate = 0.5 + 4.0 * u
				var fm := 2.7 if kind == "leviathan_salvo" else 0.9
				wave = tail * gate * (0.61 * sin(phase + fm * sin(phase * 1.5)) + 0.68 * grit + bass)
		var edge := smoothstep(0.0, 0.0015, t) * smoothstep(0.0, 0.012, float(frames - 1 - i) / rate)
		pcm.encode_s16(i * 2, roundi(11500.0 * edge * tanh(1.25 * wave)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = pcm
	return stream

static func burst(t: float, start: float) -> float:
	if t <= start: return 0.0
	return smoothstep(0.0, 0.004, t - start) * exp(-11.0 * (t - start))
