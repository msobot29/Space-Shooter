extends SceneTree
## godot --headless --script res://tests/weapon_audio_test.gd
## Optional: append -- --preview to write a listening reel to user://.
const Bank = preload("res://weapon_audio.gd")
const RATE := 22050

func _initialize() -> void:
	var reel := PackedByteArray()
	var seen := []
	var silence := PackedByteArray()
	silence.resize(2 * roundi(0.38 * RATE))
	for kind in Bank.LENGTHS:
		var pcm := Bank.render(kind, RATE).data
		assert(pcm.size() == 2 * roundi(RATE * Bank.LENGTHS[kind]))
		assert(pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0)
		assert(pcm not in seen and pcm == Bank.render(kind, RATE).data)
		seen.append(pcm)
		var peak := 0
		var energy := 0.0
		for j in range(0, pcm.size(), 2):
			var amplitude := absi(pcm.decode_s16(j))
			peak = maxi(peak, amplitude)
			energy += amplitude * amplitude
		assert(peak > 3000 and peak < 11000)
		print(kind, " peak=", peak, " RMS=", roundi(sqrt(energy / (pcm.size() / 2.0))))
		for shot in range(3 if kind.ends_with("shoot") else 1):
			reel.append_array(pcm)
			reel.append_array(silence.slice(0, 2 * roundi(RATE * 0.075)))
		reel.append_array(silence)
	assert(seen.size() == 9)
	if "--preview" in OS.get_cmdline_user_args():
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = reel
		var path := ProjectSettings.globalize_path("user://Adriatic-Weapon-SFX.wav")
		var result := wav.save_to_wav(path)
		assert(result == OK)
		print(path)
	quit()
