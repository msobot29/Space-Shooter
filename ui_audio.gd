extends RefCounted
## Duration in seconds, gain in dB, voice count. Synthesized once on startup.
const CUES := {
	"menu_move": [0.058, -17.0, 2],
	"menu_accept": [0.142, -14.0, 2],
	"menu_back": [0.135, -15.0, 2],
	"denied": [0.175, -14.0, 1],
	"purchase": [0.275, -12.0, 2],
	"upgrade": [0.345, -12.0, 2],
	"scrap": [0.116, -15.0, 3],
	"shield_on": [0.395, -12.0, 1],
	"level_clear": [0.715, -12.0, 1],
	"game_over": [1.16, -10.0, 1],
	"victory": [1.25, -11.0, 1],
}

static func render(kind: String, rate: int) -> AudioStreamWAV:
	var frames := roundi(float(CUES[kind][0]) * rate)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2861
	var air := 0.0
	for i in range(frames):
		var u := float(i) / frames
		var t := float(i) / rate
		var tail := exp(-4.6 * u)
		var wave := 0.0
		air += 0.35 * (rng.randf_range(-1.0, 1.0) - air)
		match kind:
			"menu_move":
				wave = tail * (sin(TAU * t * (845.0 - 260.0 * u)) + 0.32 * air)
			"menu_accept", "menu_back":
				var hz := 486.0 + 548.0 * u if kind == "menu_accept" else 630.0 - 390.0 * u
				phase += TAU * hz / rate
				wave = exp(-3.4 * u) * (0.76 * sin(phase) + 0.19 * sin(phase * 2.0))
			"denied":
				phase += TAU * (154.0 - 38.0 * u) / rate
				wave = (1.0 - u) * (0.6 * sin(phase) + 0.24 * sin(phase * 3.0)) * (0.64 + 0.36 * cos(TAU * 11.5 * t))
			"purchase":
				# Socket latch, then a short metallic lock.
				wave = tail * (0.83 * sin(TAU * 183.0 * t) + air)
				var age := maxf(0.0, t - 0.067)
				wave += smoothstep(0.0, 0.002, age) * exp(-22.0 * age) * (0.65 * sin(TAU * 811.0 * age) + 0.42 * air)
			"upgrade":
				phase += TAU * (266.0 + 782.0 * smoothstep(0.0, 0.66, u)) / rate
				wave = exp(-2.75 * u) * (0.78 * sin(phase + 0.34 * sin(phase * 2.0)) + 0.22 * air)
			"scrap":
				wave = tail * (0.52 * sin(TAU * 1225.0 * t) + 0.32 * sin(TAU * 1913.0 * t) + 0.6 * air)
			"shield_on":
				phase += TAU * (114.0 + 490.0 * (1.0 - exp(-8.5 * t))) / rate
				wave = (1.0 - u) * (0.48 * sin(phase) + 0.34 * sin(phase * 1.012) + 0.22 * air)
			"level_clear", "victory":
				var final := kind == "victory"
				phase += TAU * (255.0 + (620.0 if final else 380.0) * smoothstep(0.0, 0.37, u)) / rate
				var sweep := exp(-3.2 * u) * (0.55 * sin(phase) + 0.3 * sin(phase * 1.502))
				var glint := smoothstep(0.2, 0.3, u) * (1.0 - u) * sin(phase * 2.008)
				wave = sweep + 0.37 * glint + air * tail
				if final: wave += 0.35 * (1.0 - u) * sin(phase * 0.5)
			"game_over":
				phase += TAU * (56.0 + 272.0 * exp(-4.8 * t)) / rate
				wave = exp(-2.2 * u) * (0.68 * sin(phase) + 0.3 * sin(phase * 2.04) + 0.62 * air * tail)
		var edge := smoothstep(0.0, 0.0018, t) * smoothstep(0.0, 0.013, float(frames - 1 - i) / rate)
		pcm.encode_s16(i * 2, roundi(10600.0 * edge * tanh(1.25 * wave)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = pcm
	return stream
