extends SceneTree
## Run with godot --headless --script res://tests/combat_audio_test.gd
## Append -- --preview to export the cues in gameplay gain proportions.
const Bank = preload("res://combat_audio.gd")
const RATE := 22050

func _initialize() -> void:
	var limiter := Bank.new()
	var seen := []
	var reel := PackedByteArray()
	var silence := PackedByteArray()
	silence.resize(roundi(RATE * 0.35) * 2)
	for kind in Bank.CUES:
		var spec: Array = Bank.CUES[kind]
		assert(limiter.admit(kind, 0))
		assert(not limiter.admit(kind, int(spec[2]) - 1))
		assert(limiter.admit(kind, int(spec[2])))
		var pcm := Bank.render(kind, RATE).data
		assert(pcm.size() == roundi(RATE * spec[0]) * 2)
		assert(pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0)
		assert(pcm not in seen and pcm == Bank.render(kind, RATE).data)
		seen.append(pcm)
		var gain := db_to_linear(float(spec[1]) + 15.0)
		var peak := 0
		var offset := reel.size()
		reel.resize(offset + pcm.size())
		for i in range(0, pcm.size(), 2):
			var value := pcm.decode_s16(i)
			peak = maxi(peak, absi(value))
			assert(absf(value * gain) < 32767)
			reel.encode_s16(offset + i, roundi(value * gain))
		assert(peak > 3000 and peak <= 11500)
		print(kind, " peak=", peak)
		reel.append_array(silence)
	assert(seen.size() == 14)
	assert(limiter.admit("shoot", 0) and limiter.admit("shoot", 0))
	if "--preview" in OS.get_cmdline_user_args():
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = reel
		var path := ProjectSettings.globalize_path("user://Adriatic-Combat-SFX.wav")
		var result := wav.save_to_wav(path)
		assert(result == OK)
		print(path)
	quit()
