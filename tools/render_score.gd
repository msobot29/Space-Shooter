extends SceneTree
## Offline Godot synth. Run --headless --script res://tools/render_score.gd.
## Encode the WAVs with ffmpeg -i NAME.wav -c:a libvorbis -q:a 3 NAME.ogg.
## All times in the arrangement are sixteenths. Tails wrap across bar one.
const RATE := 32000
const SONGS := {"menu":[96,16], "boss":[152,24], "leviathan":[112,32], "ending":[80,16]}
const CHORD := {
	"d":[38,53,57,64], "b":[34,53,57,62], "g":[31,50,58,65], "a":[33,52,58,61],
	"f":[41,53,60,64], "c":[36,52,55,62], "e":[40,55,58,62], "eb":[39,55,58,65],
	"D":[38,54,57,64], "G":[31,50,59,64], "A":[33,52,57,61], "bm":[35,50,57,62]
}
const PROGRESSIONS := {
	"menu":["d","b","g","a","d","f","c","g","b","c","d","f","g","e","a","a"],
	"boss":["d","d","eb","a","d","b","g","a","g","b","d","c","g","eb","a","a","d","f","eb","a","b","g","e","a"],
	"leviathan":["d","d","eb","d","b","g","eb","a","d","eb","d","a","g","g","b","a","eb","c","g","d","eb","b","a","a","d","d","eb","f","b","g","eb","a"],
	"ending":["d","b","f","c","g","d","b","A","D","bm","G","A","bm","G","A","D"]
}
var mix := PackedFloat32Array()
var rng := RandomNumberGenerator.new()
var step := 0.0
var cache := {}

func _initialize() -> void:
	for title in SONGS:
		rng.seed = 1401
		cache.clear()
		step = RATE * 15.0 / SONGS[title][0]
		mix.resize(roundi(step * 16 * SONGS[title][1]))
		mix.fill(0)
		for bar in range(SONGS[title][1]): arrange(title,bar)
		write_track(title)
	quit()

func hit(at: float, voice: String, midi: int, length: float, gain: float) -> void:
	var key := Vector3i(midi,roundi(length*100),voice.hash())
	if not cache.has(key):
		var data := PackedFloat32Array()
		data.resize(roundi(step*length))
		var hz := 440.0 * pow(2.0,(midi-69)/12.0)
		var prev := 0.0
		for i in range(data.size()):
			var t := float(i)/RATE
			var u := float(i)/data.size()
			var p := TAU*hz*t
			var y := 0.0
			match voice:
				"pad":
					y = (sin(p) + .56*sin(p*1.004) + .23*sin(2.001*p)) * smoothstep(0,.23,u) * smoothstep(0,.31,1-u)
				"bell":
					y = (sin(p + 1.8*exp(-13*t)*sin(2.013*p)) + .25*sin(p*1.001)) * exp(-3.7*u)
				"lead":
					var v := p + .052*sin(TAU*5.2*t)
					y = (sin(v) + .33*sin(3*v) + .16*sin(5*v) + .22*sin(1.007*v)) * exp(-1.6*u)
				"bass":
					y = tanh(1.55*sin(p) + .56*sin(p*2) + .27*sin(p*3)) * exp(-1.25*u)
				"brass":
					y = tanh(1.7*sin(p + .9*sin(p*1.003)) + .5*sin(2.006*p)) * smoothstep(0,.11,u) * pow(1-u,.7)
				"kick":
					y = sin(TAU*(49*t+3.6*(1-exp(-51*t)))) * exp(-13*t)
				"snare", "hat":
					var n := rng.randf_range(-1,1)
					prev += .31*(n-prev)
					y = (n-prev)*exp(-45*t) if voice=="hat" else (prev*1.6 + .45*sin(1142*t)*exp(-27*t))*exp(-19*t)
			data[i] = y * smoothstep(0,.002,t) * smoothstep(0,.055,1-u)
		cache[key] = data
	var sample: PackedFloat32Array = cache[key]
	var start := roundi(at*step)
	for i in range(sample.size()): mix[(start+i)%mix.size()] += gain*sample[i]

func arrange(song: String, bar: int) -> void:
	var b := bar*16
	var c: Array = CHORD[PROGRESSIONS[song][bar]]
	var root_note: int = c[0]
	var part := bar/4
	var quiet := song in ["menu","ending"]
	var deep := song=="leviathan"
	var cut := bar%8==7
	for n in range(1,4): hit(b,"pad",c[n],19,.103 if quiet else .065)
	if quiet:
		hit(b,"bass",root_note,15,.18)
		var motif := [69,76,74,65,72,69,67,64,65,67,69,72,70,67,64,61]
		if song=="ending": motif = [69,76,74,67,65,64,62,61,69,76,78,73,74,71,73,74]
		hit(b+1,"bell",motif[bar],11,.24)
		hit(b+4,"bell",motif[bar],11,.063)
		if bar%2==0 or part==2:
			hit(b+9,"bell",c[2]+12,6,.14)
			hit(b+12,"bell",c[3]+12,7,.105)
		if song=="ending":
			if part>=2: hit(b,"pad",root_note+12,18,.15)
			for k in range(4): hit(b+k*4,"bell",c[[1,2,3,2][k]],8,.081)
			return
		for k in range(8):
			hit(b+k*2,"bell",c[[1,2,3,2,1,3,2,3][k]],3,.075 if k%2==0 else .042)
		if part==0: return
		if part==3 and cut: return
		for k in [0,7,10]: hit(b+k,"kick",0,3,.265)
		hit(b+8,"snare",0,2,.16)
		for k in [2,6,10,14]: hit(b+k,"hat",0,1,.088)
		return
	var break_bar := (deep and part==4) or (not deep and part==3)
	var kicks := [0,6,11] if deep else [0,3,8,10,14]
	if break_bar: kicks = [0]
	for k in kicks: hit(b+k,"kick",0,3,.41)
	for k in ([8] if deep else [4,12]): hit(b+k,"snare",0,2.5,.31)
	if cut:
		for k in [13,14,15]: hit(b+k,"snare",0,1,.12+.04*(k-13))
	if not break_bar:
		for k in range(0,16,2): hit(b+k,"hat",0,1,.074 if k%4==0 else .135)
		if part%2==1:
			for k in [5,7,13,15]: hit(b+k,"hat",0,1,.066)
	if deep:
		for k in [0,6,11]:
			hit(b+k,"bass",root_note if k!=6 else root_note+12,4.8,.31)
		hit(b,"brass",root_note+12,10,.21)
		if part in [1,3,5,6,7]:
			for k in [3,7,10,14]:
				hit(b+k,"bell",c[1+(k+bar)%3]+12,5,.144)
		if part>=2 and bar%2==0:
			hit(b+6,"brass",c[3],16,.17)
			hit(b+22,"brass",c[1]+12,9,.148)
	else:
		for k in [0,2,3,6,8,10,11,14]:
			hit(b+k,"bass",root_note+(12 if k in [3,11] else 0),1.65,.26)
		for k in ([0,3,7,10,14] if part%2==0 else [1,4,6,11,13]):
			var note: int = c[1+(k+bar)%3]+(12 if part!=3 else 0)
			hit(b+k,"lead",note,2.48,.159)
			hit(b+k+3,"lead",note,2.48,.041)
		if part>=4: hit(b,"brass",c[1],7,.115)

func write_track(song: String) -> void:
	var power := 0.0
	for v in mix: power += v*v
	var normal := .159 / sqrt(power/mix.size())
	var pcm := PackedByteArray()
	pcm.resize(mix.size()*2)
	for i in range(mix.size()):
		pcm.encode_s16(2*i,roundi(26500*tanh(normal*mix[i])))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = pcm
	var result := wav.save_to_wav("user://"+song+".wav")
	print(song, " ", result, " ", mix.size())
