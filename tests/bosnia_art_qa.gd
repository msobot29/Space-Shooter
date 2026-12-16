extends SceneTree
const SUITE = preload("res://tests/gameplay_polish_suite.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var suite := SUITE.new()
	# Keep suite outside tree so its broad _ready/run is never invoked.
	var g = SUITE.Fixture.new()
	g.font = ThemeDB.fallback_font
	g.level = 26
	g.state = "playing"
	g.reset_bindings()
	g.city_route.assign([0,1,2,3,4,5])
	g.profile = ProjectSettings.globalize_path("res://build/bosnia-final-qa/isolated-profile")
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.enemies.assign([suite.target(4,24,Vector2(360,450))])
	for remaining in [2,1]:
		g.apply_enemy_weapon_damage(0,1,1)
		assert(g.enemies[0].armor_left == remaining)
		assert(g.enemies[0].hp == 24)
		assert(g.armor_fragments.size() == 3-remaining)
		assert(g.enemies[0].armor_shock > 0)
	g.apply_enemy_weapon_damage(0,1,1)
	assert(g.enemies.is_empty() and g.kills == 1 and g.armor_fragments.size() >= 3)
	g.update_effects(3)
	assert(g.armor_fragments.is_empty() and g.coral_armor_sparks.is_empty())
	g.level = 50
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.launch_boss()
	g.state = "playing"
	g.drowned_wave_warning = 1.5
	g.drowned_waves_remaining = 3
	g.drowned_wave_clock = 0
	g.update_boss(1.0)
	assert(g.radial_bullets.is_empty() and g.drowned_waves_remaining == 3)
	g.update_boss(.51)
	assert(g.drowned_waves_remaining == 2 and not g.radial_bullets.is_empty())
	var count: int = g.radial_bullets.size()
	g.update_boss(3.01)
	assert(g.drowned_waves_remaining == 1 and g.radial_bullets.size() > count)
	g.update_boss(3.01)
	assert(g.drowned_waves_remaining == 0)
	for name in g.BOSNIA_ART.CITIES:
		var img: Image = g.BOSNIA_ART.CITIES[name].get_image()
		assert(img.get_width()==768 and img.get_height()==1024)
		for x in range(img.get_width()): assert(img.get_pixel(x,0).is_equal_approx(img.get_pixel(x,1023)))
	assert(g.ENEMY_VISUALS.scale_for(3)==1.05 and g.ENEMY_VISUALS.scale_for(4)==.82 and g.ENEMY_VISUALS.scale_for(5)==.80)
	g.free()
	suite.free()
	print("BOSNIA ART FOCUSED QA PASS: armor breakup/stagger/death cleanup, three warned Drowned King waves, five periodic textures, approved enemy scales")
	quit()
