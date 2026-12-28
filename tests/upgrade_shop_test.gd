extends SceneTree
## Run from the complete project: godot --headless --script res://tests/upgrade_shop_test.gd
const Game = preload("res://main.gd")
var checks := 0
var failures := 0

func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func pickup(g, kind: String) -> void:
	g.drops.append({"kind":kind, "pos":Vector2(g.player_x,g.PLAYER_Y)})
	g.update_pickups(0.0)
	expect(g.drops.is_empty(),"Collected drop disappears")

func key(g, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	g.handle_game_key(event)

func _initialize() -> void:
	var g = Game.new()
	g.debug_run = true # No test writes to the player's real campaign.
	g.level = 1
	g.state = "shop"
	g.scrap = 10000
	expect(g.upgrade_cost(1) == 100 and g.upgrade_cost(2) == 125 and g.upgrade_cost(3) == 540, "Existing prices preserved")
	expect(g.upgrade_status(6) == "UNAVAILABLE" and g.upgrade_status(7) == "UNAVAILABLE", "Advanced primaries stay gated")
	g.buy_upgrade(6)
	g.buy_upgrade(7)
	g.buy_upgrade(99)
	expect(g.scrap == 10000 and not g.arc_lightning_owned and not g.plasma_cannon_active, "Locked/invalid purchases do not charge")
	for price in g.CAPACITY_UPGRADE_COSTS:
		var balance: int = g.scrap
		var previous: int = g.extra_bullet_level
		expect(g.upgrade_cost(8) == price, "Capacity uses visible tier cost")
		g.buy_upgrade(8)
		expect(g.extra_bullet_level == previous+1 and g.scrap == balance-price, "Capacity charges exactly once per level")
	expect(g.extra_bullet_level == 8 and g.upgrade_status(8) == "MAX", "Capacity caps at 13 concurrent projectiles")
	var balance: int = g.scrap
	g.buy_upgrade(8)
	expect(g.scrap == balance and g.extra_bullet_level == 8 and not g.shop_notice_success, "Max purchase rejected")
	g.extra_bullet_level = 0
	g.scrap = 99
	g.buy_upgrade(8)
	expect(g.scrap == 99 and g.extra_bullet_level == 0 and g.shop_notice.contains("1 more Scrap"), "Insufficient funds explained without charging")
	# Capacity must have an actual effect on a whole volley, not just the display.
	g.state = "playing"
	g.damage_level = 6
	for i in range(3): g.player_bullets.append({})
	expect(not g.fire_weapon_pattern() and g.player_bullets.size() == 3, "Base capacity cannot fit a whole Triple volley")
	g.state = "shop"
	g.scrap = 10000
	g.buy_upgrade(8)
	g.state = "playing"
	expect(g.fire_weapon_pattern() and g.player_bullets.size() == 6, "Purchased capacity admits the formerly blocked volley")
	g.player_bullets.clear()
	g.state = "shop"
	g.damage_level = 0
	g.scrap = 10000
	g.buy_upgrade(3)
	expect(g.damage_level == 3 and g.scrap == 9460, "Double costs normal price")
	pickup(g,"double_shot")
	expect(g.rate_level == 1 and g.damage_level == 3, "Matching Double adds fire rate")
	expect(g.upgrade_cost(4) == 1040, "Triple credits Double upgrade")
	g.buy_upgrade(4)
	expect(g.damage_level == 6 and g.scrap == 8420, "Triple costs incremental price")
	pickup(g,"single_shot")
	pickup(g,"double_shot")
	expect(g.damage_level == 6 and g.scrap == 8470, "Weaker drops preserve Triple and become Scrap")
	g.rate_level = 4
	pickup(g,"triple_shot")
	expect(g.score == g.MAX_UPGRADE_SCORE_BONUS, "Capped identical pickup earns original score bonus")
	g.level = 26
	g.buy_upgrade(6)
	expect(g.arc_lightning_owned and not g.plasma_cannon_active, "Arc available in Bosnia")
	expect(is_equal_approx(g.shots_per_second(0),1.0/0.55), "Arc preview uses its own cooldown")
	expect(g.upgrade_status(3) == "STRONGER EQUIPPED" and g.upgrade_status(4) == "STRONGER EQUIPPED", "Don't charge for a weaker basic primary")
	balance = g.scrap
	g.buy_upgrade(3)
	g.buy_upgrade(4)
	pickup(g,"triple_shot")
	expect(g.arc_lightning_owned and g.scrap == balance+25, "Arc investment protected")
	g.buy_upgrade(7)
	expect(g.plasma_cannon_active and not g.arc_lightning_owned, "Deliberate advanced purchase still changes primary")
	expect(is_equal_approx(g.shots_per_second(0),0.8/0.34), "Plasma preview uses its actual firing interval")
	pickup(g,"single_shot")
	expect(g.plasma_cannon_active, "Regular pickup never replaces Plasma")
	g.nm_weapon = 1
	pickup(g,"triple_shot")
	expect(g.nm_weapon == 1 and g.plasma_cannon_active, "Regional primary and backup preserved")
	# Actual pickups retain their original discovery and dialogue paths.
	g.state = "boss_rewards"
	g.level = 25
	pickup(g,"white_orb")
	expect(g.white_orb_collected and g.final_dialogue_stage == 1, "First discovery still starts story dialogue")
	# All guide and shop labels fit the authored 720px-wide layout at fallback font size.
	var ui_font := ThemeDB.fallback_font
	for kind in range(1,9):
		expect(ui_font.get_string_size(g.shop_offer_detail(kind),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x < 570,"Shop preview fits row")
	# No general guide entry or explanation for secret story objects.
	for row in g.ITEM_GUIDE_ROWS:
		var description := ("%s %s" % [row[0],row[1]]).to_lower()
		expect(not description.contains("white orb"),"Public guide contains no secret item")
		expect(ui_font.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x < 529,"Guide description fits row")
	g.reset_bindings()
	g.state = "menu_options"
	g.options_menu_selection = 9
	key(g,KEY_ENTER)
	expect(g.state == "menu_item_guide","Options opens item guide")
	key(g,KEY_ESCAPE)
	expect(g.state == "menu_options","Guide returns to options")
	g.state = "playing"
	g.game_paused = true
	g.pause_screen = "options"
	key(g,KEY_ENTER)
	expect(g.game_paused and g.pause_screen == "item_guide","Paused options opens the guide without resuming")
	key(g,KEY_ESCAPE)
	expect(g.game_paused and g.pause_screen == "options","Guide returns to paused options")
	# Verify old life-loss risk remains; use a non-special mission.
	g.game_paused = false
	g.level = 26
	g.nm_weapon = 0
	g.plasma_cannon_active = false
	g.arc_lightning_owned = false
	g.damage_level = 6
	g.speed_level = 2
	g.rate_level = 2
	g.extra_bullet_level = 2
	g.lives = 3
	g.take_damage()
	expect(g.lives == 2 and g.speed_level == 1 and g.rate_level == 1 and g.extra_bullet_level == 1 and g.damage_level == 3, "Life loss retains existing stat and weapon downgrade")
	g.free()
	print("UPGRADE SHOP: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
