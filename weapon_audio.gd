extends RefCounted
## Short one-shots rendered once at setup. No imported samples or gameplay RNG.
const LENGTHS := {
	"shoot": 0.084, "double_shoot": 0.107, "triple_shoot": 0.132,
	"arc_shoot": 0.138, "plasma_shoot": 0.252, "tesla_shoot": 0.206,
	"prism_shoot": 0.192, "brimstone_ignite": 0.46, "final_beam": 0.60
}
const PITCH := [1.0, 0.987, 1.009, 0.996]

static func render(kind: String, rate: int) -> AudioStreamWAV:
	var duration: float = LENGTHS[kind]
	var frames := roundi(rate * duration)
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7103
	var low := 0.0
	var mid := 0.0
	var phase := 0.0
	var barrels := 3 if kind == "triple_shoot" else (2 if kind == "double_shoot" else 1)
	for i in range(frames):
		var t := float(i) / rate
		var u := t / duration
		var noise := rng.randf_range(-1.0, 1.0)
		low += 0.058 * (noise - low)
		mid += 0.57 * (noise - mid)
		var grit := mid - low
		var wave := 0.0
		var tail := exp(-4.0 * u)
		match kind:
			"shoot", "double_shoot", "triple_shoot":
				# Stagger the barrels inside one buffer so a volley costs one voice.
				for barrel in range(barrels):
					var age := t - 0.015 * barrel
					if age < 0.0: continue
					var f := 1.0 - 0.13 * (barrels - 1) + 0.08 * barrel
					var p := TAU * f * (285.0 * age + 10.0 * (1.0 - exp(-73.0 * age)))
					var env := minf(1.0, age * 1300.0) * exp(-55.0 * age)
					wave += env * (0.78 * sin(p) + 0.22 * sin(2.03 * p) + 0.27 * grit)
				wave /= sqrt(float(barrels))
			"arc_shoot":
				var spikes := pow(maxf(0.0, cos(TAU * (49.0 * t - 95.0 * t * t))), 4.0)
				phase += TAU * (1360.0 - 1010.0 * u + 530.0 * grit) / rate
				wave = exp(-2.9 * u) * (0.29 + 0.71 * spikes) * (1.1 * grit + 0.51 * sin(phase))
			"plasma_shoot":
				phase += TAU * (81.0 + 365.0 * exp(-53.0 * t)) / rate
				wave = tail * (0.74 * sin(phase) + 0.32 * sin(2.02 * phase) + 0.52 * low)
				wave += 0.31 * grit * exp(-90.0 * t)
			"tesla_shoot":
				phase += TAU * (185.0 + 260.0 * u) / rate
				var gate := 0.67 + 0.33 * cos(TAU * 26.0 * t)
				wave = exp(-2.7 * u) * gate * (sin(phase + 1.7 * sin(phase * 2.0)) + 0.24 * grit)
			"prism_shoot":
				phase += TAU * (605.0 + 319.0 * exp(-31.0 * t)) / rate
				wave = tail * (0.53 * sin(phase) + 0.32 * sin(1.617 * phase) + 0.2 * sin(2.41 * phase))
				wave += 0.24 * sin(0.506 * phase) * exp(-2.6 * u)
			"brimstone_ignite":
				phase += TAU * (64.0 + 310.0 * exp(-46.0 * t) + 155.0 * u * u) / rate
				wave = tail * (0.85 * sin(phase) + 0.46 * sin(2.0 * phase))
				wave += (1.0 - u) * (1.3 * low + 0.26 * grit * (1.0 + cos(phase * 0.23)))
			"final_beam":
				phase += TAU * (113.0 + 470.0 * exp(-39.0 * t) + 24.0 * u) / rate
				var sustain := (0.53 + 0.47 * tail) * smoothstep(0.0, 0.19, 1.0 - u)
				wave = sustain * (0.68 * sin(phase) + 0.36 * sin(3.0 * phase + 1.5 * sin(phase * 0.3)) + 0.38 * grit)
		var fade := smoothstep(0.0, 0.001, t) * smoothstep(0.0, 0.009, float(frames - 1 - i) / rate)
		pcm.encode_s16(i * 2, roundi(32767.0 * 0.32 * fade * tanh(1.4 * wave)))
	var sample := AudioStreamWAV.new()
	sample.mix_rate = rate
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.data = pcm
	return sample
