extends RefCounted
## Developer-only UI and reversible in-memory campaign sandbox. No disk profile.
const REGIONS := ["CROATIA", "BOSNIA AND HERZEGOVINA", "MONTENEGRO", "NORTH MACEDONIA", "SERBIA"]
const DEVELOPMENT_KEYS := [KEY_F6,KEY_F7,KEY_F8]
const DEVELOPMENT_LABELS := ["BRIMSTONE +10%","BRIMSTONE 99%","BRIMSTONE 100%"]
var g
var panel: Control
var rows: VBoxContainer
var details: Label
var tabs: Array[Button] = []
var god: CheckButton
var upgrades: CheckButton
var brim: CheckButton
var brim_disabled: CheckButton
var region := 0
var snapshot: Dictionary = {}
var session := false
var route: Array[int] = []
var nm_route: Array[int] = []
var sr_route: Array[int] = []
var max_upgrades := false
var test_brimstone := false
var disable_brimstone := false
var baseline_loadout: Dictionary = {}
var pilot_text := ""

static func enabled() -> bool:
	# Export debug templates are NOT sufficient. Public/playtest exports stay locked.
	return OS.has_feature("editor") or OS.has_feature("trusted_debug") or ProjectSettings.get_setting("debug/trusted_level_select",false) == true

func _init(game) -> void:
	g = game

func complete_route(source: Array, candidates: Array, capital: int) -> Array[int]:
	var result: Array[int] = []
	for raw in source:
		if raw is int and raw in candidates and raw != capital and not result.has(raw): result.append(raw)
	for id in candidates:
		if id != capital and not result.has(id): result.append(id)
	result.append(capital)
	return result

func resolve_routes() -> void:
	# Stored flexible order always wins; only missing slots are simulated.
	var campaign_order: Array = Array(g.city_route)+Array(route)
	route = complete_route(campaign_order,[0,1,2,3],4)
	# Canonical sandbox order; returning restores the original campaign unchanged.
	route.append_array(complete_route(campaign_order,[5,6,8,9],7))
	var normalized := complete_route(g.nm_route,[0,1,2],3)
	var valid_prefix: bool = g.nm_route.size() <= 4 and Array(normalized.slice(0,g.nm_route.size())) == Array(g.nm_route)
	nm_route = complete_route(Array(g.nm_route)+Array(nm_route),[0,1,2],3) if valid_prefix else normalized
	sr_route = complete_route(Array(g.sr_route)+Array(sr_route),[0,1,2],3)

func entry(number: int) -> Dictionary:
	number = clampi(number,1,100)
	var r := 0 if number <= 25 else (1 if number <= 50 else (2 if number == 51 else (3 if number <= 71 else 4)))
	var city: String
	if r == 4: city = g.SERBIA.CITIES[sr_route[g.SERBIA.slot(number)]]
	elif r == 2: city = "PODGORICA"
	elif r == 3: city = g.MACEDONIA.CITIES[nm_route[int(float(number-52)/5.0)]]
	else: city = g.CITY_NAMES[route[int(float(number-1)/5.0)]]
	var kind := "MISSION"
	if number == 100: kind = "FINAL ENCOUNTER"
	elif number in [78,85,92]: kind = "MINIBOSS"
	elif number == 51: kind = "SURVIVAL"
	elif number in [25,50,71]: kind = "GUARDIAN"
	elif (number >= 52 and number <= 71 and (number-51)%5 == 0) or (number <= 50 and number%5 == 0): kind = "MINIBOSS"
	return {"level":number,"region":r,"city":city,"kind":kind}

func open() -> void:
	if not enabled() or story_locked(): return
	# Natural city selection may change the temporary route during a session.
	# Prefer its active prefix, retaining the planned order for missing slots.
	resolve_routes()
	g.debug_selected_level = clampi(g.level,1,100)
	region = entry(g.debug_selected_level).region
	g.debug_level_menu = true
	g.debug_weapon_menu = false
	g.ship_status_open = false
	if g.score_name_field != null: g.score_name_field.release_focus()
	if not is_instance_valid(panel): build()
	god.set_pressed_no_signal(g.god_mode)
	upgrades.set_pressed_no_signal(max_upgrades)
	brim.set_pressed_no_signal(test_brimstone)
	brim_disabled.set_pressed_no_signal(disable_brimstone)
	refresh()
	panel.show()
	g.update_retro_music()

func close() -> void:
	g.debug_level_menu = false
	if is_instance_valid(panel): panel.hide()
	g.update_retro_music()
	g.queue_redraw()

func capture() -> void:
	if session: return
	if g.score_name_field != null: pilot_text = g.score_name_field.text
	for prop in g.get_script().get_script_property_list():
		if not (int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) or prop.type == TYPE_OBJECT: continue
		var value: Variant = g.get(prop.name)
		snapshot[prop.name] = value.duplicate(true) if value is Array or value is Dictionary else value
	# Opening is reversible: restore with the selector closed.
	snapshot["debug_level_menu"] = false
	snapshot["debug_weapon_menu"] = false
	session = true
	for key in ["damage_level","rate_level","speed_level","extra_bullet_level","ability_level","brimstone_unlocked","brimstone_level","arc_lightning_owned","plasma_cannon_active","nm_weapon"]:
		baseline_loadout[key] = g.get(key)

func remember_primary() -> void:
	if not session: return
	# F4 is an explicit testing loadout choice. Retain it across compatible
	# starts, while region prerequisites still gate the equipped weapon.
	for key in ["damage_level","arc_lightning_owned","plasma_cannon_active","nm_weapon"]:
		baseline_loadout[key] = g.get(key)

func restore() -> void:
	close()
	if not session: return
	if is_instance_valid(g.debug_wipe): g.debug_wipe.cancel()
	for key in snapshot: g.set(key,snapshot[key])
	session = false
	snapshot.clear()
	baseline_loadout.clear()
	max_upgrades = false
	test_brimstone = false
	disable_brimstone = false
	if g.score_name_field != null:
		g.score_name_field.text = pilot_text
		g.score_name_field.visible = g.awaiting_score_name
		if g.awaiting_score_name: g.score_name_field.grab_focus()
	g.update_sound_volumes()
	g.update_retro_music()
	g.queue_redraw()

func launch() -> void:
	if not enabled() or story_locked(): return
	if route.is_empty(): resolve_routes()
	capture()
	g.debug_run = true
	if is_instance_valid(g.debug_wipe): g.debug_wipe.cancel()
	close()
	g.debug_weapon_menu = false
	g.ability_time = 0.0
	g.ability_cooldown = 0.0
	g.level = clampi(g.debug_selected_level,1,100)
	g.nm_shop_mode = ""
	g.nm_shop_prepared_level = 0
	# Reconstruct only campaign prerequisites. The authoritative start_level()
	# below owns all combat clocks, waves, shops and subsequent transitions.
	g.MAC_FLOW.reset(g)
	g.SR_FLOW.reset(g)
	g.finale.clear()
	g.final_campaign_completed = false
	g.final_high_score_submitted = false
	g.macedonia_white_orb_secured = g.level >= 72
	g.macedonia_white_orb_delivered = g.level >= 72
	# Include the active city, not just liberated cities, for city_name() and bosses.
	g.city_route.assign(route.slice(0,mini(10,int((g.level-1)/5)+1)))
	if g.level >= 51: g.city_route.assign(route)
	g.city_blocks_completed = mini(10,int((g.level-1)/5.0))
	g.city_boss_defeated_level = 0
	g.white_orb_collected = g.level >= 26
	g.bosnia_white_orb_secured = g.level >= 51
	if g.level >= 52:
		g.nm_story_done = true
		g.nm_weapons_unlocked = true
		g.nm_completed = mini(4,int((g.level-52)/5))
		g.nm_route.assign(nm_route.slice(0,g.nm_completed+1))
	if g.level >= 72:
		g.sr_completed = 4 if g.level == 100 else g.SERBIA.slot(g.level)
		g.sr_route.assign(sr_route.slice(0,mini(4,g.sr_completed+1)))
	for key in baseline_loadout: g.set(key,baseline_loadout[key])
	if g.level < 52: g.nm_weapon = 0
	if max_upgrades:
		g.damage_level = 6
		g.rate_level = 4
		g.speed_level = 4
		g.extra_bullet_level = g.EXTRA_BULLET_MAX_LEVEL
		g.ability_level = 3
	if disable_brimstone:
		g.brimstone_unlocked = false
		g.brimstone_level = 0
		g.brimstone_charge = 0
	elif test_brimstone:
		g.brimstone_unlocked = true
		g.brimstone_level = maxi(1,g.brimstone_level)
		g.brimstone_charge = 50
	elif g.level >= 52 or bool(baseline_loadout.get("brimstone_unlocked",false)):
		# NM requires the completed Level 51 trial. Simulate ownership only in
		# the existing in-memory sandbox; charge still comes from real kills.
		g.brimstone_unlocked = true
		g.brimstone_level = maxi(1,g.brimstone_level)
		g.brimstone_charge = 0
	else:
		g.brimstone_unlocked = false
		g.brimstone_level = 0
		g.brimstone_charge = 0
	g.god_mode = god.button_pressed if is_instance_valid(god) else g.god_mode
	if g.god_mode: g.get_debug_wipe().queue_redraw()
	g.lives = maxi(3,g.lives)
	g.score = 0
	g.total_kills = 0
	g.drops.clear()
	g.active_multipliers.clear()
	g.enter_level()
	# Suppress only an input still held to submit the selector, not a future
	# fresh click/press. Arc keeps its normal automatic input semantics.
	g.fire_held = g.key_down(2) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)

func story_locked() -> bool:
	return g.level == 51 and (g.state in ["brimstone_complete","nm_return","nm_hq"] or (g.state == "playing" and g.brimstone_trial_stage > 0))

func development_keys() -> Array[int]:
	# Preserve existing custom bindings, including keys saved before this feature.
	var result: Array[int] = []
	for preferred in DEVELOPMENT_KEYS:
		var chosen: int = preferred
		if g.bindings.has(chosen):
			for fallback in [KEY_F9,KEY_F10,KEY_F11,KEY_F12,KEY_F5,KEY_F13,KEY_F14,KEY_F15,KEY_F16]:
				if not g.bindings.has(fallback) and not result.has(fallback):
					chosen = fallback
					break
		result.append(chosen)
	return result

func development_allowed(from_menu: bool = false) -> bool:
	return enabled() and session and g.level == 51 and g.state == "playing" and g.lives > 0 \
		and not g.game_paused and not g.debug_weapon_menu and (from_menu or not g.debug_level_menu) \
		and not g.survival_complete and g.brimstone_trial_stage == 0

func set_development(action: int, from_menu: bool = false) -> bool:
	if action < 0 or action > 2 or not development_allowed(from_menu): return false
	if from_menu:
		if not g.debug_level_menu or g.debug_selected_level != 51: return false
		close()
	# This is the normal authoritative survival clock, never a second progress bar.
	g.level_time = minf(g.BRIMSTONE.DURATION,g.level_time+60.0) if action == 0 else (594.0 if action == 1 else g.BRIMSTONE.DURATION)
	# Discard only pending spawn tickets; keep the live formation for the crescent.
	# Schedule forward from the new phase, without replaying missed waves.
	g.survival_spawn_queue.clear()
	g.survival_pending_wave.clear()
	g.survival_pending_spec.clear()
	g.survival_warning = false
	g.survival_burst_clock = 0.0
	g.survival_pressure_clock = 0.35
	g.survival_wave_clock = g.BRIMSTONE.wave_spec(g.survival_phase(),g.waves_spawned,g.level_time,g.survival_next_tank)["interval"]
	if g.level_time >= g.BRIMSTONE.DURATION: g.complete_survival()
	g.queue_redraw()
	return true

func handle_development_key(event: InputEventKey) -> bool:
	if not development_allowed() or not event.pressed or event.echo: return false
	var keys := development_keys()
	var action := keys.find(event.keycode if event.keycode != 0 else event.physical_keycode)
	return set_development(action) if action >= 0 else false

func handle_key(event: InputEventKey) -> bool:
	if g.debug_level_menu:
		match event.keycode:
			KEY_ESCAPE,KEY_F2: close()
			KEY_LEFT: select(maxi(1,g.debug_selected_level-1))
			KEY_RIGHT: select(mini(100,g.debug_selected_level+1))
			KEY_UP: select(maxi(1,g.debug_selected_level-5))
			KEY_DOWN: select(mini(100,g.debug_selected_level+5))
			KEY_ENTER,KEY_KP_ENTER: launch()
		return true
	return false

func select(number: int) -> void:
	g.debug_selected_level = number
	region = entry(number).region
	refresh()

func region_select(index: int) -> void:
	region = index
	g.debug_selected_level = [1,26,51,52,72][index]
	refresh()

func style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = Color(.24,.58,.72)
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = 8
	box.content_margin_right = 8
	return box

func button(title: String, size: Vector2, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = size
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_stylebox_override("normal",style(Color(.06,.13,.22)))
	b.add_theme_stylebox_override("hover",style(Color(.12,.29,.39)))
	b.add_theme_stylebox_override("focus",style(Color(.14,.34,.44)))
	b.pressed.connect(callback)
	return b

func label(title: String, font_size: int = 18) -> Label:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",Color(.72,.9,1))
	return l

func build() -> void:
	panel = Control.new()
	panel.name = "DebugLevelSelect"
	panel.size = Vector2(720,960)
	panel.position = Vector2(maxf(0.0,(g.W-720.0)*0.5),0.0)
	panel.z_index = 100
	g.add_child(panel)
	var shade := ColorRect.new()
	shade.color = Color(.01,.025,.06,.98)
	shade.size = panel.size
	panel.add_child(shade)
	var box := VBoxContainer.new()
	box.position = Vector2(28,42)
	box.size = Vector2(664,880)
	box.add_theme_constant_override("separation",8)
	panel.add_child(box)
	box.add_child(label("DEBUG LEVEL SELECT 2.0",30))
	box.add_child(label("DEVELOPER SANDBOX — CAMPAIGN SAVING DISABLED",16))
	var tab_grid := GridContainer.new()
	tab_grid.columns = 2
	box.add_child(tab_grid)
	for i in range(REGIONS.size()):
		var b := button(REGIONS[i]+"  "+["1-25","26-50","51","52-71","72-100"][i],Vector2(328,46),region_select.bind(i))
		b.add_theme_font_size_override("font_size",15)
		tabs.append(b)
		tab_grid.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(664,330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",12)
	scroll.add_child(rows)
	details = label("",18)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size.y = 54
	box.add_child(details)
	for i in range(4):
		var check := CheckButton.new()
		check.text = ["GOD MODE","MAX WEAPON UPGRADES","BRIMSTONE READY (TEST)","DISABLE BRIMSTONE (TEST)"][i]
		check.add_theme_font_size_override("font_size",18)
		check.custom_minimum_size.y = 34
		box.add_child(check)
		match i:
			0: god = check
			1:
				upgrades = check
				check.toggled.connect(func(on): max_upgrades = on)
			2:
				brim = check
				check.tooltip_text = "Levels 52-100 own BRIMSTONE at 0% charge by default. This option starts it ready at 100%."
				check.toggled.connect(func(on):
					test_brimstone = on
					if on:
						disable_brimstone = false
						brim_disabled.set_pressed_no_signal(false))
			3:
				brim_disabled = check
				check.tooltip_text = "Explicitly disable temporary BRIMSTONE ownership for this debug test. Campaign saves remain untouched."
				check.toggled.connect(func(on):
					disable_brimstone = on
					if on:
						test_brimstone = false
						brim.set_pressed_no_signal(false))
	var actions := HBoxContainer.new()
	box.add_child(actions)
	actions.add_child(button("START LEVEL",Vector2(220,50),launch))
	actions.add_child(button("RETURN TO CAMPAIGN",Vector2(260,50),restore))
	actions.add_child(button("CLOSE",Vector2(160,50),close))
	box.add_child(label("F2 / ESC CLOSE   •   ARROWS SELECT   •   ENTER START",15))

func refresh() -> void:
	if not is_instance_valid(rows): return
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	for i in range(tabs.size()): tabs[i].modulate = Color(1,.85,.4) if i == region else Color.WHITE
	var first: int = [1,26,51,52,72][region]
	var last: int = [25,50,51,71,100][region]
	for start in range(first,94 if region == 4 else last+1,7 if region == 4 else 5):
		rows.add_child(label(entry(start).city,20))
		var line := GridContainer.new()
		line.columns = 4 if region == 4 else 5
		line.add_theme_constant_override("separation",8)
		rows.add_child(line)
		for n in range(start,mini(start+(8 if region == 4 and start == 93 else (7 if region == 4 else 5)),last+1)):
			var info := entry(n)
			var b := button("%02d\n%s" % [n,"" if info.kind == "MISSION" else info.kind],Vector2(155 if region == 4 else 124,50),select.bind(n))
			b.add_theme_font_size_override("font_size",15)
			b.name = "Level%02d" % n
			b.tooltip_text = "%s — %s — LEVEL %d — %s" % [REGIONS[region],info.city,n,info.kind]
			if n == g.debug_selected_level: b.add_theme_stylebox_override("normal",style(Color(.12,.42,.49)))
			line.add_child(b)
		if start == 51:
			var development := VBoxContainer.new()
			rows.add_child(development)
			development.add_child(label("LEVEL 51 DEVELOPMENT DEBUG",18))
			var actions := HBoxContainer.new()
			development.add_child(actions)
			var keys := development_keys()
			for i in range(3):
				var b := button(DEVELOPMENT_LABELS[i],Vector2(210,48),set_development.bind(i,true))
				b.name = "BrimstoneDevelopment%d" % i
				b.add_theme_font_size_override("font_size",16)
				b.disabled = not development_allowed(true) or g.debug_selected_level != 51
				b.tooltip_text = OS.get_keycode_string(keys[i])+" — "+DEVELOPMENT_LABELS[i]
				actions.add_child(b)
			development.add_child(label("%s +60s   |   %s 594s   |   %s COMPLETE" % [OS.get_keycode_string(keys[0]),OS.get_keycode_string(keys[1]),OS.get_keycode_string(keys[2])],16))
			development.add_child(label("Start Level 51 sandbox; close F2 for shortcuts. Pause blocks skips.",15))
	if g.debug_selected_level == 100:
		rows.add_child(label("LEVEL 100 - ISOLATED PHASE ENTRY",18))
		var phases := GridContainer.new()
		phases.columns = 3
		rows.add_child(phases)
		for phase in range(g.FINALE.DEBUG_LABELS.size()):
			var b := button(g.FINALE.DEBUG_LABELS[phase],Vector2(210,50),launch_final_phase.bind(phase))
			b.add_theme_font_size_override("font_size",12)
			b.name = "FinalPhase%d" % phase
			phases.add_child(b)
	var selected := entry(g.debug_selected_level)
	details.text = "%s • %s\nLEVEL %02d — %s | Stored route + simulated unchosen cities" % [REGIONS[region],selected.city,g.debug_selected_level,selected.kind]
	scroll_selection.call_deferred()

func scroll_selection() -> void:
	# Rapid keyboard selection may replace rows before a deferred layout completes.
	if not is_instance_valid(rows) or not panel.visible: return
	var selected := rows.find_child("Level%02d" % g.debug_selected_level,true,false)
	if selected != null: rows.get_parent().ensure_control_visible(selected)

func launch_final_phase(phase: int) -> void:
	if not enabled() or story_locked(): return
	g.debug_selected_level = 100
	launch()
	g.FINALE.debug_enter(g,phase)
