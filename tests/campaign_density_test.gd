extends SceneTree

const MAIN := preload("res://main.tscn")
const DENSITY := preload("res://campaign_density.gd")
const BRIMSTONE := preload("res://brimstone.gd")
const MACEDONIA := preload("res://macedonia_combat.gd")
const PROGRESSION := preload("res://combat_progression.gd")
var checks := 0
var failures := 0

func expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("CAMPAIGN DENSITY QA: "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game = MAIN.instantiate()
	for stage in range(1,6):
		var base: int = [20,20,30,30,40][stage-1]
		var before := base
		var after := DENSITY.legacy_region_total(stage,DENSITY.CROATIA_MULTIPLIER)
		expect(after >= before*1.10 and after <= before*1.20,"Croatia stage %d total %d -> %d" % [stage,before,after])
		var bosnia_after := DENSITY.legacy_region_total(stage,DENSITY.BOSNIA_MULTIPLIER)
		expect(bosnia_after >= before*1.19 and bosnia_after <= before*1.20,"Bosnia stage %d total %d -> %d" % [stage,before,bosnia_after])
	for mission in range(1,5):
		var before := (10+mission*2)*2
		var after := DENSITY.macedonia_level_total(mission)
		expect(after >= before*1.20 and after <= before*1.25,"Macedonia mission %d total %d -> %d" % [mission,before,after])
	game.level = 1
	game.waves_spawned = 0
	expect(game.waves_for_level() == 2 and game.enemies_per_wave()*2 == DENSITY.legacy_region_total(1,DENSITY.CROATIA_MULTIPLIER),"Croatia keeps exactly two balanced waves")
	game.level = 26
	game.waves_spawned = 0
	expect(game.waves_for_level() == 2 and game.enemies_per_wave()*2 == DENSITY.legacy_region_total(1,DENSITY.BOSNIA_MULTIPLIER),"Bosnia keeps exactly two balanced waves")
	game.level = 52
	game.waves_spawned = 0
	expect(game.waves_for_level() == 2 and game.enemies_per_wave()*2 == DENSITY.macedonia_level_total(1),"North Macedonia keeps exactly two balanced waves")
	game.level = 71
	expect(game.waves_for_level() == 0 and game.enemies_per_wave() == 0,"Skopje Guardian remains boss-only")
	var normal_wave: int = BRIMSTONE.wave_spec(5,0,530.0,1)["kinds"].size()
	var late_wave: int = BRIMSTONE.wave_spec(5,0,550.0,1)["kinds"].size()
	expect(normal_wave == DENSITY.survival_group_size(40),"Montenegro phase 5 group target is +15%%")
	expect(late_wave == DENSITY.survival_group_size(60) and late_wave <= BRIMSTONE.FORMATION_SLOTS,"Late survival group fits the formation")
	expect(BRIMSTONE.MAX_ENEMIES == 65 and BRIMSTONE.MAX_PROJECTILES == 24,"Survival active enemy/projectile safeguards remain unchanged")
	expect(PROGRESSION.TRIAL_ENEMIES == 20,"BRIMSTONE final trial remains exactly 20")
	expect(MACEDONIA.HOMING_CAP == 4,"Density changes do not scale Serpent homing saturation")
	expect(DENSITY.scrap_pickup_chance(DENSITY.MACEDONIA_MULTIPLIER) < .85,"Bonus Scrap pickup chance offsets extra kills")
	game.free()
	print("CAMPAIGN DENSITY QA: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
