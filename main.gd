extends Node2D
## Adriatic Uprising - playable campaign through 99; creator-reserved mission 100.
## All sprites are procedural. Godot 4.x / GDScript 2.0.

const BASE_W := 720.0
const BASE_H := 960.0
const DESIGN_TO_GAME_SCALE := 16.0/15.0
const PLAYER_START_HEIGHT_RATIO := 0.80
const PLAYER_HALF_HEIGHT_FOR_CLEARANCE := 30.0
const PLAYER_SAFE_ENEMY_VERTICAL_GAP := 72.0
const PLAYER_SAFE_ZONE_HALF_WIDTH := 150.0
var W := BASE_W # Responsive gameplay bounds in the original authored units.
var H := BASE_H
var PLAYER_Y := BASE_H*PLAYER_START_HEIGHT_RATIO
const BASE_SPEED := 295.0
const SPEED_STEP := 48.0
const SPIN_WARNING := 1.5
const DROWNED_WAVE_WARNING := 1.5
const DROWNED_WAVE_INTERVAL := 3.0
const DROWNED_WAVE_COUNT := 3
const DROWNED_WAVE_SPACING := 18.0
const DROWNED_WAVE_GAP_HALF_WIDTH := 55.0
const SPIN_PROJECTILES := 48
const SPIN_GAP_PRIMARY := 0.125 # Slightly narrower than the previous 0.145
const SPIN_GAP_SECONDARY := 0.105 # Slightly narrower than the previous 0.12
const BULLET_SPEED := 820.0
const BRIMSTONE = preload("res://brimstone.gd")
const PODGORICA_ART = preload("res://podgorica_art.gd")
const MACEDONIA = preload("res://macedonia.gd")
const ENEMY_VISUALS = preload("res://enemy_visual_config.gd")
const BOSS_VISUALS = preload("res://boss_visual_config.gd")
const PLAYER_SHIP = preload("res://player_ship_art.gd")
const MINIBOSS_ATTACKS = preload("res://miniboss_attacks.gd")
const MINIBOSS_ART = preload("res://miniboss_art.gd")
const BOSS_PROJECTILE_VISUALS = preload("res://boss_projectile_visuals.gd")
const MAC_FLOW = preload("res://macedonia_flow.gd")
const MAC_COMBAT = preload("res://macedonia_combat.gd")
const GEOGRAPHY = preload("res://campaign_geography.gd")
const HORDE_ATLAS = preload("res://horde_enemy_atlas.res")
const CACHED_COMBAT_ART = preload("res://cached_combat_art.gd")
const LEVEL_INTRO = preload("res://level_intro.gd")
var level_intro_view: Control
var level_intro_requested := false
const COMBAT_PROGRESS = preload("res://combat_progression.gd")
const DEBUG_SELECT = preload("res://debug_level_select.gd")
const CAMPAIGN_DENSITY = preload("res://campaign_density.gd")
const ORB_PROGRESS = preload("res://white_orb_progress.gd")
const FINALE = preload("res://final_encounter.gd")
const FINAL_ART = preload("res://final_encounter_art.gd")
const SERBIA = preload("res://serbia.gd")
const SR_FLOW = preload("res://serbia_flow.gd")
const SR_COMBAT = preload("res://serbia_combat.gd")
const SR_ART = preload("res://serbia_art.gd")
const SR_SCENERY = preload("res://serbia_scenery.gd")
const CITY_DAMAGE = preload("res://destroyed_city.gd")
const FINAL_LOOK = preload("res://final_visuals.gd")
const MARINE_ART = preload("res://croatia_marine_art.gd")
const BOSNIA_ART = preload("res://bosnia_art.gd")
const CROATIA_ENVIRONMENT = preload("res://croatia_environment.gd")
const MAX_LEVEL := 100
const CROATIA_FINAL_LEVEL := 25
const BOSNIA_START_LEVEL := 26
const BOSNIA_FINAL_LEVEL := 50
# First five IDs remain identical for backwards-compatible Croatia saves.
const CITY_NAMES := ["ZADAR", "RIJEKA", "SPLIT", "OSIJEK", "ZAGREB", "MOSTAR", "NEUM", "SARAJEVO", "BANJA LUKA", "TUZLA"]
const CITY_PROGRESS = preload("res://city_campaign_progress.gd")
var city_blocks_completed := 0
var city_boss_defeated_level := 0
var campaign_progress_notice := ""
const CITY_POINTS = GEOGRAPHY.CITY_POINTS
# Only for the explicitly schematic HQ flights while its real position is unknown.
const LEGACY_CITY_POINTS := [Vector2(260, 455), Vector2(238, 357), Vector2(298, 573), Vector2(514, 352), Vector2(376, 309),
	Vector2(406, 631), Vector2(281, 697), Vector2(438, 432), Vector2(318, 326), Vector2(529, 351)]
const BOSNIA_ENEMY_STATS := {
	3: {"hp": 8, "score": 180, "scrap": 12, "speed": 230.0},
	4: {"hp": 24, "score": 350, "scrap": 25, "speed": 95.0},
	5: {"hp": 12, "score": 260, "scrap": 18, "speed": 145.0}
}
const CITY_FLIGHT_SECONDS := 6.0
const HIGH_SCORE_FILE := "user://highscores.cfg"
const HIGH_SCORE_LIMIT := 10
const ABILITY_COOLDOWN := 10.0 # Starts after the shield expires
# Lower regular-enemy aggression; preserve existing boss attack choreography.
const REGULAR_ENEMY_FIRE_MIN := 0.90
const REGULAR_ENEMY_PROJECTILE_SPEED_FACTOR := 0.80
const BOSS_RED_PROJECTILE_SPEED_FACTOR := 0.88
const BOSNIA_BOSS_RED_SPEED_FACTOR := 0.62 # Lower only Bosnia guardian red projectile speed
const WAVE_DELAY := 5.0
const LEVEL_TRANSITION_SECONDS := 5.0 # Silent pause before showing the title
const LEVEL_TITLE_SECONDS := 3.5 # Enemies begin after the title is shown
const BOSS_INTRO_SECONDS := 3.8
const STORM_WARNING_SECONDS := 1.3
const STORM_PULSE_INTERVAL := 0.62
const STORM_BULLET_SPACING := 16.0 # Dense wall: no accidental dodge gaps between bullets
const STORM_SAFE_HALF_WIDTH := 39.0 # One deliberate corridor, about 78px wide
const ORB_COLORS := [Color(1.0, 0.28, 0.3), Color(0.3, 0.68, 1.0), Color(0.38, 1.0, 0.52), Color(1.0, 0.78, 0.22)]
const ENEMIES_PER_WAVE := 10
# Warblade-inspired pacing, not verified exact Warblade Classic stage counts.
# Two waves per normal level. Each wave contains 10, 15 or 20 enemies,
# preserving the original 20/20/30/30/40 total for missions 1..5.
const ENEMY_TOTAL_BY_CITY_STAGE := [20, 20, 30, 30, 40]
const BOSS_REWARD_SECONDS := 8.0
const SHOP_ARRIVAL_SECONDS := 6.0
const HQ_FLIGHT_SECONDS := 5.0
const HQ_READING_WPM := 165.0
const HQ_SENTENCE_PAUSE := 0.5
const PLASMA_CANNON_PRICE := 2500
const PRE_BOSS_SHOP_DELAY_SECONDS := 4.0
# Legacy artwork marker, NOT a projected geographic location.
const CAMPAIGN_BASE := Vector2(492.0, 616.0)
const DOUBLE_DROP_CHANCE := 0.12
const DOUBLE_DROP_PITY_KILLS := 18
const EXTRA_DOUBLE_DROP_CHANCE := 0.055
const TRIPLE_DROP_CHANCE := 0.022
const MAX_WEAPON_PICKUPS_ON_SCREEN := 3
const BINDINGS_FILE := "user://controls.cfg" # Legacy save path, supported for migration
const CONTROL_SAVE_FOLDER := "AdriaticUprising"
const BIND_ACTIONS := ["MOVE LEFT", "MOVE RIGHT", "FIRE", "SHIELD", "PAUSE", "SHIP STATUS"]
const BIND_DEFAULT := [KEY_A, KEY_D, KEY_SPACE, KEY_R, KEY_P, KEY_TAB]
const BIND_RESTRICTED := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F2, KEY_F3, KEY_F4, KEY_O, KEY_M, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_COMMA, KEY_PERIOD]
const MENU_ITEMS := ["CONTINUE", "NEW GAME", "HIGH SCORES", "OPTIONS", "EXIT", "REPLAY INTRO"]
const STORY_INTRO = preload("res://cinematic_intro.tscn")
var story_intro_view: Control
var story_intro_layer: CanvasLayer
var story_intro_replay := false
var story_intro_f_guard := false
var story_intro_f_down := false
const CAMPAIGN_SAVE_FILE := "user://campaign_save.cfg"
const CAMPAIGN_SAVE_VERSION := 1
const VIDEO_SETTINGS_FILE := "user://video_settings.cfg"
const VIDEO_WINDOW_PRESETS: Array[Vector2i] = [Vector2i(540,720),Vector2i(600,800),Vector2i(720,960),Vector2i(810,1080),Vector2i(900,1200)]
const VIDEO_MODE_WINDOWED := 0
const VIDEO_MODE_BORDERLESS := 1
const VIDEO_MODE_EXCLUSIVE := 2
const DEFAULT_WINDOW_HEIGHT_RATIO := 0.88

var font: Font

# Short synthesized arcade samples. Generated once on startup, never in _draw().
# Each sound has a small voice pool so fast shooting does not interrupt itself.
const WEAPON_AUDIO = preload("res://weapon_audio.gd")
const UI_AUDIO = preload("res://ui_audio.gd")
const COMBAT_AUDIO = preload("res://combat_audio.gd")
var combat_audio := COMBAT_AUDIO.new()
const SFX_SAMPLE_RATE := 22050
const SFX_VOICE_POOL := 4
var sfx_streams: Dictionary = {}
var sfx_voices: Dictionary = {}
var sfx_next_voice: Dictionary = {}

# Level music remains procedural until the regional tracks arrive.
# No internet downloads or copyrighted music samples are needed.
const MUSIC_SAMPLE_RATE := 11025
const MUSIC_STEP_SECONDS := 0.25
const MUSIC_STEPS := 32 # 8-second seamless loop, 120 BPM / 16th-note grid
var music_streams: Dictionary = {}
var music_player: AudioStreamPlayer
var current_music := ""
var music_enabled := true
var music_volume := 0.35 # Linear 0..1
var sfx_volume := 0.75
var sfx_base_db: Dictionary = {}
var stars: Array[Vector2] = []

# ZADAR / RIJEKA - ANIMATED BACKGROUNDS
var bg_scroll_far := 0.0
var scenery_time := 0.0 # Visual time is independent of mission time and title waits.
var scenery_profile := Vector2i(-1,0)
var scenery_previous := Vector2i(-1,0)
var scenery_blend := 1.0
var nm_shop_mode := ""
var nm_shop_prepared_level := 0
var bg_scroll_mid := 0.0
var bg_scroll_near := 0.0

const BG_SPEED_FAR := 22.0
const BG_SPEED_MID := 48.0
const BG_SPEED_NEAR := 90.0

# Neum layers have independent phases and use the same periods when updating/drawing.
var neum_water_scroll := 0.0
var neum_coast_scroll := 0.0
var neum_boat_scroll := 0.0
const NEUM_WATER_SPACING := 100.0
const NEUM_WATER_COUNT := 12
const NEUM_WATER_PERIOD := NEUM_WATER_SPACING * NEUM_WATER_COUNT
const NEUM_COAST_SPACING := 260.0
const NEUM_COAST_COUNT := 6 # Even: left/right shores repeat across the wrap.
const NEUM_COAST_PERIOD := NEUM_COAST_SPACING * NEUM_COAST_COUNT
const NEUM_BOAT_SPACING := 260.0
const NEUM_BOAT_COUNT := 6 # Even: boat lanes repeat across the wrap.
const NEUM_BOAT_PERIOD := NEUM_BOAT_SPACING * NEUM_BOAT_COUNT
var neum_boat_polygon := PackedVector2Array([
	Vector2(0.0, -18.0), Vector2(-9.0, 6.0), Vector2(0.0, 22.0), Vector2(9.0, 6.0)
])

# Rijeka has its own seamless scrolling periods (multiples of object spacing).
var rijeka_water_scroll := 0.0
var rijeka_dock_scroll := 0.0
var rijeka_detail_scroll := 0.0
const RIJEKA_DOCK_SPACING := 270.0
const RIJEKA_DOCK_COUNT := 6
const RIJEKA_DOCK_PERIOD := RIJEKA_DOCK_SPACING * RIJEKA_DOCK_COUNT

# Split waterfront: independent looping layers with tile-aligned wrapping.
var split_water_scroll := 0.0
var split_coast_scroll := 0.0
var split_foam_scroll := 0.0
const SPLIT_COAST_SPACING := 290.0
const SPLIT_COAST_TILES := 6
const SPLIT_COAST_PERIOD := SPLIT_COAST_SPACING * SPLIT_COAST_TILES

# Osijek: drifting Drava water, lush riverbanks and bridges, all on seamless loops.
var osijek_water_scroll := 0.0
var osijek_bank_scroll := 0.0
var osijek_ripple_scroll := 0.0
const OSIJEK_BANK_SPACING := 320.0
const OSIJEK_BANK_TILES := 6
const OSIJEK_BANK_PERIOD := OSIJEK_BANK_SPACING * OSIJEK_BANK_TILES

# Zagreb final zone: ruined urban blocks, tram rails and smouldering rooftops.
# A single 6-tile loop avoids the abrupt background jumps fixed in Zadar.
var zagreb_city_scroll := 0.0
var zagreb_detail_scroll := 0.0
const ZAGREB_BLOCK_SPACING := 300.0
const ZAGREB_BLOCK_COUNT := 6
const ZAGREB_BLOCK_PERIOD := ZAGREB_BLOCK_SPACING * ZAGREB_BLOCK_COUNT

var player_x := 360.0
var lives := 3
var score := 0
var scrap := 0
var level := 1
var damage_level := 0 # 0 = single, 3 = double, 6 = triple; purchased instantly
var arc_lightning_owned := false
var plasma_cannon_active := false
var brimstone_unlocked := false
var brimstone_active := false # Active skill only; never an equipped weapon.
var brimstone_level := 0
var finale: Dictionary = {}
var final_campaign_completed := false
var final_high_score_submitted := false
var macedonia_white_orb_secured := false
var macedonia_white_orb_delivered := false
var orb_delivery_elapsed := 0.0
var sr_route: Array[int] = []
var sr_completed := 0
var sr_selected := 0
var sr_elapsed := 0.0
var sr_city_shop := false
var sr_notice := ""
var sr_scenery_profile := Vector2i(-1,0)
var sr_scenery_previous := Vector2i(-1,0)
var sr_scenery_blend := 1.0
var nm_route: Array[int] = []
var nm_completed := 0
var nm_story_done := false
var nm_weapons_unlocked := false
var nm_weapon := 0
var nm_elapsed := 0.0
var nm_selected := 0
var nm_notice := ""
var survival_retry_grant_used := false
var brimstone_time := 0.0
var brimstone_charge := 0
var brimstone_trial_stage := 0 # 0 survival, 1 waiting for T, 2 trial, 3 fire wave, 4..6 bubbles.
var brimstone_sequence_time := 0.0
var brimstone_completion_time := 0.0
var brimstone_wave_origin := Vector2.ZERO
var brimstone_trial_remaining := 0
var brimstone_trial_pending := false
var brimstone_blast_queue: Array[Dictionary] = []
const BRIMSTONE_MULTIPLIER := 1.75
const BRIMSTONE_RADIUS := 75.0
const BRIMSTONE_BLASTS_PER_FRAME := 8
var brimstone_impacts: Array[Dictionary] = []
var survival_wave_clock := 0.0
var survival_pending_wave: Array[Dictionary] = []
var survival_pending_spec: Dictionary = {}
var survival_warning := false
var survival_next_tank := 1
var survival_last_wave: Dictionary = {}
var survival_postponements := 0
var survival_spawn_queue: Array[Dictionary] = []
var survival_burst_clock := 0.0
var survival_pressure_clock := 0.0
var survival_spawn_serial := 0
var survival_spawn_totals := [0,0,0,0,0,0]
var survival_complete := false
var montenegro_travel_elapsed := 0.0
var montenegro_just_arrived := false
var podgorica_intro_stage := -1 # -1 title, 0..4 chat bubbles, 5 objective.
var podgorica_intro_time := 0.0
var plasma_shot_sequence := 0
var arc_lightning_cooldown := 0.0
var arc_pulse_serial := 0
const ARC_PULSE_SECONDS := 0.14
const ARC_FORWARD_RANGE := 640.0
var arc_lightning_effects: Array[Dictionary] = []
var rate_level := 0
var speed_level := 0
var extra_bullet_level := 0 # Warblade-style maximum bullets on screen
const EXTRA_BULLET_MAX_LEVEL := 8
const MAX_UPGRADE_SCORE_BONUS := 10000
const SHIP_STATUS_HUD_RECT := Rect2(14, 148, 344, 138)
var ability_level := 1 # 1/2/3 = 2/4/6 seconds
var ability_time := 0.0
var ability_cooldown := 0.0
var state := "main_menu" # main_menu, menu_confirm_new, menu_options, menu_highscores, city_select, city_flight, playing, intermission, boss_intro, shop, gameover, victory
var main_menu_selection := 0
var pending_campaign_save: Dictionary = {}
var save_available := false
var campaign_loading := false
var options_menu_selection := 0
var shop_notice := ""
var shop_notice_success := false
var video_size_index := 0
var video_mode_selection := VIDEO_MODE_WINDOWED
var video_pending_mode := VIDEO_MODE_WINDOWED
var video_pending_size := Vector2i(720,960)
var video_pending_position := Vector2i.ZERO
var video_preferred_fullscreen := VIDEO_MODE_EXCLUSIVE
var video_geometry_dirty := 0.0
var video_last_observed_size := Vector2i.ZERO
var video_last_observed_position := Vector2i.ZERO
var video_last_observed_screen := -1
var video_last_observed_mode := -1
var binding_selection := 0
var binding_capture := false
var binding_notice := ""
var bindings: Array[int] = []
var menu_anim_time := 0.0
var city_route: Array[int] = []
var selected_city := 0
var city_flight_time := 0.0
var briefing_city_index := 0
var drowned_wave_warning := 0.0
var drowned_waves_remaining := 0
var drowned_wave_clock := 0.0
var boss_reward_time := 0.0
var boss_intro_time := 0.0
var level_transition_time := 0.0
var ship_status_open := false
var shop_arrival_elapsed := 0.0
var hq_elapsed := 0.0
var hq_dialogue_index := 0
var departure_destination := "shop" # shop after final boss; map after miniboss
var game_paused := false
var pause_screen := "menu" # menu, options, bindings, item_guide, confirm
var pause_menu_selection := 0
var pause_confirm_yes := false
var god_mode := false # Local QA toggle (O key), blocks actual life and weapon loss
const DEBUG_WIPE = preload("res://debug_screen_wipe.gd")
var debug_wipe: Node2D
var debug_level_menu := false
var debug_weapon_menu := false
var debug_weapon_selection := 0
var show_performance_stats := false # F3 toggles an FPS/process-time diagnostic overlay
var debug_selected_level := 1
var debug_selector: RefCounted
var debug_run := false # Debug skips never qualify for persistent High Scores.
var high_scores: Array[Dictionary] = []
var score_name_field: LineEdit
var awaiting_score_name := false
var new_personal_record := false
var enemies: Array[Dictionary] = []
var player_bullets: Array[Dictionary] = [] # Each shot stores pos and velocity
var enemy_bullets: Array[Vector2] = []
var radial_bullets: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var explosions: Array[Dictionary] = []
var destruction_effects: Array[Dictionary] = []
const MAX_DESTRUCTION_EFFECTS := 24
var armor_fragments: Array[Dictionary] = []
var coral_armor_sparks: Array[Dictionary] = []
var coral_energy_flashes: Array[Dictionary] = []
const CORAL_ARMOR_SHOCK_SECONDS := 0.15
var bonus_popups: Array[Dictionary] = []
var fire_clock := 0.0
var fire_held := false
var enemy_fire_clock := 1.0
var spawn_clock := 0.0
var invulnerable := 0.0
var drift := 1.0
var boss: Dictionary = {}
var boss_active := false
var boss_fire_clock := 0.0
var boss_phase := 1
var boss_shields := 2 # Two visual rings partition the existing shield HP pool.
var boss_shield_hp := 0.0
var boss_shield_max_hp := 0.0
const BOSS_SHIELD_HP_RATIO := 0.70
var boss_shield_round := 1
var storm_warning_time := 0.0
var storm_pulses_remaining := 0
var storm_pulse_time := 0.0
var storm_safe_lane := 4
var storm_pending := false # Wait for existing red bullets to finish before starting Storm
var collected_orb_mask := 0
var campaign_orbs_found_mask := 0 # Historical orb pickups for the ending; not consumed for extra lives
var victory_show_scores := false
var white_orb_collected := false # Final Zagreb guardian trophy, independent of four life-orb colors
var bosnia_white_orb_secured := false # Level 50 white orb, including missed pickups
# Final boss dialogue is triggered only when the player physically collects the white orb.
# Stage 1: crew report. Stage 2: captain's reply.
var final_dialogue_stage := 0
var final_dialogue_time := 0.0
const FINAL_DIALOGUE_LINE_SECONDS := 4.5
var boss_attack_index := 0
var boss_warning_time := 0.0
var boss_warning_x := 360.0
var spin_countdown := 0.0
var spin_rotation := 0.0
var level_time := 0.0
var kills := 0
var total_kills := 0 # Campaign-wide, does not reset between missions
var single_shot_kills_since_drop := 0
var active_multipliers: Array[Dictionary] = [] # Each pickup has its own expiry
var target_kills := 0
var waves_spawned := 0
var wave_path_ids: Array[int] = []
var boss_pending := false
var pre_boss_shop := false
var pre_boss_shop_wait_time := 0.0


# Sarajevo repeating parallax layers (procedural, visual-only).
const SARAJEVO_TILE_SPACING := 280.0
const SARAJEVO_TILE_COUNT := 6
const SARAJEVO_TILE_PERIOD := SARAJEVO_TILE_SPACING * SARAJEVO_TILE_COUNT
var sarajevo_roof_scroll := 0.0
var sarajevo_river_scroll := 0.0
var sarajevo_tram_scroll := 0.0

func update_background(delta: float) -> void:
	bg_scroll_far = fposmod(bg_scroll_far + BG_SPEED_FAR * delta, 10.0 * 120.0)
	bg_scroll_mid = fposmod(bg_scroll_mid + BG_SPEED_MID * delta, 6.0 * 245.0)
	bg_scroll_near = fposmod(bg_scroll_near + BG_SPEED_NEAR * delta, 16.0 * 85.0)


func update_bosnia_background(delta: float) -> void:
	# Keep each scroll period identical to its visual tile repetition.
	# Mismatched wrap distances caused sudden background jumps in Bosnia.
	bg_scroll_far = fposmod(bg_scroll_far + BG_SPEED_FAR * delta, 12.0 * 105.0)
	bg_scroll_mid = fposmod(bg_scroll_mid + BG_SPEED_MID * delta, 7.0 * 175.0)


func draw_zadar_background() -> void:
	CROATIA_ENVIRONMENT.background(self,"ZADAR")


func update_rijeka_background(delta: float) -> void:
	# Three independent seamless layers; never reset while a tile is on-screen.
	rijeka_water_scroll = fposmod(rijeka_water_scroll + 24.0 * delta, 12.0 * 100.0)
	rijeka_dock_scroll = fposmod(rijeka_dock_scroll + 46.0 * delta, RIJEKA_DOCK_PERIOD)
	rijeka_detail_scroll = fposmod(rijeka_detail_scroll + 83.0 * delta, 20.0 * 70.0)


func draw_rijeka_background() -> void:
	CROATIA_ENVIRONMENT.background(self,"RIJEKA")


func update_split_background(delta: float) -> void:
	# Periods are exact multiples of spacing, preventing visible seams.
	split_water_scroll = fposmod(split_water_scroll + 21.0 * delta, 1200.0)
	split_coast_scroll = fposmod(split_coast_scroll + 44.0 * delta, SPLIT_COAST_PERIOD)
	split_foam_scroll = fposmod(split_foam_scroll + 76.0 * delta, 1400.0)


func draw_split_background() -> void:
	CROATIA_ENVIRONMENT.background(self,"SPLIT")


func update_osijek_background(delta: float) -> void:
	# Always wrap at an exact multiple of the element spacing: no visible snaps.
	osijek_water_scroll = fposmod(osijek_water_scroll + 19.0 * delta, 1200.0)
	osijek_bank_scroll = fposmod(osijek_bank_scroll + 43.0 * delta, OSIJEK_BANK_PERIOD)
	osijek_ripple_scroll = fposmod(osijek_ripple_scroll + 72.0 * delta, 1400.0)


func draw_osijek_background() -> void:
	CROATIA_ENVIRONMENT.background(self,"OSIJEK")


func update_zagreb_background(delta: float) -> void:
	# Both periodic layers wrap only after their full tile sets, never mid-scene.
	zagreb_city_scroll = fposmod(zagreb_city_scroll + 43.0 * delta, ZAGREB_BLOCK_PERIOD)
	zagreb_detail_scroll = fposmod(zagreb_detail_scroll + 24.0 * delta, 1440.0)


func draw_zagreb_background() -> void:
	CROATIA_ENVIRONMENT.background(self,"ZAGREB")


func draw_player_ship_25d(pos: Vector2, engine_power: float = 1.0) -> void:
	PLAYER_SHIP.draw(self,pos,engine_power)

# ENEMY 2.5D VISUALS - presentation only; no gameplay or hitbox changes.
# The colors, highlights and cast shadows simulate depth in our Node2D game.
func draw_jellyfish_25d(pos: Vector2, cached_sway: float = NAN, cached_pulse: float = NAN, size_scale: float = 1.0) -> void:
	var sway := sin(level_time*3.5+pos.x*.012) if is_nan(cached_sway) else cached_sway
	var pulse := sin(level_time*4+pos.x*.008) if is_nan(cached_pulse) else cached_pulse
	MARINE_ART.draw_jelly(self,pos,sway,pulse,size_scale)



func draw_crab_25d(pos: Vector2, shell_remaining: int = -1, shell_max: int = 0, size_scale: float = 1.0, cached_claw: float = NAN, hide_core: bool = false) -> void:
	var claw := sin(level_time*4.8+pos.x*.015)*3 if is_nan(cached_claw) else cached_claw
	MARINE_ART.draw_crab(self,pos,claw,shell_remaining,shell_max,size_scale)
	if shell_max > 0 and not hide_core and shell_remaining <= maxi(1,int(float(shell_max)/3)):
		draw_reactive_armor_core(pos,Vector2(-5,6),size_scale)



func draw_atlantean_lancer(pos: Vector2, size_scale: float = 1.0) -> void:
	if level >= 26 and level <= 50:
		BOSNIA_ART.enemy(self,pos,3,level_time,size_scale)
		return
	# Turquoise-and-gold trident soldier; original geometric artwork.
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0,-30)*size_scale, pos + Vector2(-20,0)*size_scale, pos + Vector2(-12,24)*size_scale, pos + Vector2(12,24)*size_scale, pos + Vector2(20,0)*size_scale]), Color(0.08,0.63,0.64))
	draw_circle(pos + Vector2(0,-12)*size_scale, 9*size_scale, Color(0.92,0.71,0.32))
	draw_line(pos + Vector2(13,-29)*size_scale, pos + Vector2(13,28)*size_scale, Color(1.0,0.83,0.44), 4*size_scale)
	for dx in [-8.0, 0.0, 8.0]:
		draw_line(pos + Vector2(13,-24)*size_scale, pos + Vector2(13+dx,-39)*size_scale, Color(1.0,0.87,0.52), 3*size_scale)
	draw_line(pos+Vector2(-15,-2)*size_scale,pos+Vector2(-10,17)*size_scale,Color(.025,.24,.33),4*size_scale,true)
	draw_line(pos+Vector2(-12,-4)*size_scale,pos+Vector2(-7,12)*size_scale,Color(.42,.89,.88),2*size_scale,true)
	draw_line(pos+Vector2(-5,1)*size_scale,pos+Vector2(5,1)*size_scale,Color(.88,.71,.37),2*size_scale,true)
	draw_line(pos+Vector2(-4,-13)*size_scale,pos+Vector2(4,-13)*size_scale,Color(.04,.14,.24),2.5*size_scale,true)



func draw_coral_colossus(pos: Vector2, armor_left: int = 3, enhanced_armor: bool = false, size_scale: float = 1.0) -> void:
	if level >= 26 and level <= 50:
		BOSNIA_ART.enemy(self,pos,4,level_time,size_scale,armor_left)
		return
	# Armored coral colossus with branching red-orange horns.
	draw_rect(Rect2(pos+Vector2(-33,-26)*size_scale,Vector2(66,58)*size_scale), Color(0.55,0.18,0.15))
	draw_rect(Rect2(pos+Vector2(-24,-19)*size_scale,Vector2(48,42)*size_scale), Color(0.24,0.21,0.22))
	if enhanced_armor and armor_left <= 1:
		# The right-hand plates have gone: illuminate the exposed recess only.
		draw_reactive_armor_core(pos,Vector2(9.0,8.0),size_scale)
	# Three detachable armor plates. Missing pieces reveal the dark core.
	for plate in range(clampi(armor_left, 0, 3)):
		var armor_x: float = pos.x + (-22.0 + float(plate) * 15.0)*size_scale
		draw_rect(Rect2(armor_x, pos.y - 18.0*size_scale, 14.0*size_scale, 39.0*size_scale), Color(0.94, 0.43, 0.23))
		draw_rect(Rect2(armor_x, pos.y - 18.0*size_scale, 14.0*size_scale, 4.0*size_scale), Color(1.0, 0.75, 0.45))
	for dx in [-24.0,24.0]:
		draw_line(pos + Vector2(dx,-17)*size_scale, pos + Vector2(dx*1.4,-39)*size_scale, Color(1.0,0.61,0.34), 7*size_scale)
	draw_circle(pos + Vector2(-10,-7)*size_scale, 5*size_scale, Color(0.08,0.23,0.31))
	draw_circle(pos + Vector2(10,-7)*size_scale, 5*size_scale, Color(0.08,0.23,0.31))
	draw_arc(pos, 33*size_scale, 0, TAU, 32, Color(1.0,0.75,0.44,0.67), 3*size_scale)
	for side in [-1,1]:
		draw_line(pos+Vector2(side*28,-12)*size_scale,pos+Vector2(side*28,21)*size_scale,Color(.28,.10,.14),3*size_scale,true)
		draw_circle(pos+Vector2(side*10,-7)*size_scale,2.2*size_scale,Color(.50,.93,1))
	for plate in range(clampi(armor_left,0,3)):
		var q := pos+Vector2(-16+plate*15,13)*size_scale
		draw_line(q,q+Vector2(4,-5)*size_scale,Color(.46,.19,.15),2*size_scale,true)



func draw_reactive_armor_core(pos: Vector2, offset: Vector2 = Vector2(9.0, 8.0), size_scale: float = 1.0) -> void:
	var core_pos := pos + offset*size_scale
	var pulse := 0.88 + 0.12 * sin(level_time * 4.0 + pos.y * 0.015)
	draw_circle(core_pos, 16.0*size_scale, Color(0.08, 0.58, 1.0, 0.16 * pulse))
	draw_circle(core_pos, 12.0*size_scale, Color(0.05, 0.75, 1.0, 0.28 * pulse))
	draw_circle(core_pos, 7.5*size_scale * pulse, Color(0.18, 0.88, 1.0, 0.95))
	draw_circle(core_pos, 3.5*size_scale, Color(0.81, 1.0, 1.0))
	draw_arc(core_pos, 10.0*size_scale, 0.0, TAU, 24, Color(0.25, 0.9, 1.0, 0.8 * pulse), 1.5*size_scale, true)


func draw_abyssal_siren(pos: Vector2, cached_sway: float = NAN, size_scale: float = 1.0) -> void:
	if level >= 26 and level <= 50:
		BOSNIA_ART.enemy(self,pos,5,level_time,size_scale,3,cached_sway/7 if not is_nan(cached_sway) else NAN)
		return
	# Violet oracle with floating tail and energy halo.
	var sway: float = sin(level_time*3.5 + pos.x*0.01)*7.0 if is_nan(cached_sway) else cached_sway
	draw_arc(pos+Vector2(0,-13)*size_scale, 29*size_scale, 0, TAU, 32, Color(0.70,0.43,1.0,0.8), 3*size_scale)
	draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-31)*size_scale, pos+Vector2(-18,-5)*size_scale, pos+Vector2(-12,17)*size_scale, pos+Vector2(sway,35)*size_scale, pos+Vector2(15,11)*size_scale, pos+Vector2(18,-5)*size_scale]),Color(0.34,0.16,0.60))
	draw_circle(pos + Vector2(0,-15)*size_scale, 12*size_scale, Color(0.70,0.49,0.95))
	for eye_x in [-5.0,5.0]:
		draw_circle(pos + Vector2(eye_x,-16)*size_scale, 2.4*size_scale, Color(0.71,0.96,1.0))
	draw_line(pos+Vector2(-11,-2)*size_scale,pos+Vector2(-6,12)*size_scale,Color(.53,.39,.78),2*size_scale,true)
	draw_line(pos+Vector2(-5,0)*size_scale,pos+Vector2(5,0)*size_scale,Color(.93,.72,.42),2*size_scale,true)



func draw_eel_25d(pos: Vector2, cached_wiggle: float = NAN, cached_spark: float = NAN, size_scale: float = 1.0) -> void:
	var wiggle := sin(level_time*7.5+pos.x*.015)*6 if is_nan(cached_wiggle) else cached_wiggle
	var spark := sin(level_time*11+pos.x*.04) if is_nan(cached_spark) else cached_spark
	MARINE_ART.draw_eel(self,pos,wiggle,spark,size_scale)



func draw_horde_light_enemy(pos: Vector2, kind: int, size_scale: float = 1.0) -> void:
	if level >= 26 and level <= 50 and kind in [3,5]:
		BOSNIA_ART.enemy(self,pos,kind,level_time,size_scale)
		return
	# Same procedural art, baked at subpixel amplitude steps. World motion and
	# animation frequencies still run every frame; tanks retain live armor art.
	var tile := 0
	if kind == 0:
		var sway := clampi(roundi((sin(level_time*3.5+pos.x*0.012)+1.0)*8.0),0,16)
		var pulse := clampi(roundi((sin(level_time*4.0+pos.x*0.008)+1.0)*4.0),0,8)
		tile = 100+pulse*17+sway
	elif kind == 2:
		tile = 34+clampi(roundi((sin(level_time*7.5+pos.x*0.015)+1.0)*16.0),0,32)
		if sin(level_time*11.0+pos.x*0.04) > 0.55: tile += 33
	elif kind == 5:
		tile = 1+clampi(roundi((sin(level_time*3.5+pos.x*0.01)+1.0)*16.0),0,32)
	draw_texture_rect_region(HORDE_ATLAS,Rect2(pos-Vector2(64,64)*size_scale,Vector2(128,128)*size_scale),
		Rect2(float(tile%16)*128,floorf(float(tile)/16)*128,128,128))

func boss_visual_scale() -> float:
	return BOSS_VISUALS.scale_for(self)

func boss_attack_origin(offset: Vector2) -> Vector2:
	return BOSS_VISUALS.origin(self,offset)

func boss_shield_radius() -> float:
	return BOSS_VISUALS.shield_radius(self)

func boss_shield_axes() -> Vector2:
	return BOSS_VISUALS.shield_axes(self)

func boss_hit_fraction(from_pos: Vector2, to_pos: Vector2, projectile_radius: float = 0.0) -> float:
	# Swept ellipses follow the hull and side armor. The energy shield uses
	# its visible outer boundary. No scene-node or projectile scaling is involved.
	var shapes: Array[Vector3] = [] # center x, radius x, radius y
	var local_y: Array[float] = []
	if boss_shield_hp > 0:
		var axes := boss_shield_axes()/boss_visual_scale()
		shapes.assign([Vector3(0,axes.x,axes.y)])
		local_y.assign([0.0])
	elif in_serbia():
		var id := SERBIA.city(level,sr_route)
		if id == 1:
			shapes.assign([Vector3(0,65,65),Vector3(-85,32,26),Vector3(85,32,26)])
			local_y.assign([0.0,29.0,29.0])
		else:
			shapes.assign([Vector3(0,65,80),Vector3(-82,18,54),Vector3(82,18,54)])
			local_y.assign([8.0,8.0,8.0])
	elif in_macedonia():
		match MACEDONIA.city(level,nm_route):
			0:
				shapes.assign([Vector3(0,64,70),Vector3(-70,21,38),Vector3(70,21,38)])
				local_y.assign([5.0,8.0,8.0])
			1:
				shapes.assign([Vector3(0,77,77)])
				local_y.assign([0.0])
			2:
				shapes.assign([Vector3(0,49,55),Vector3(29,46,35),Vector3(-20,48,38)])
				local_y.assign([35.0,-50.0,-12.0])
			3:
				var side_x := 104.0 if boss_phase == 1 else 112.0
				var side_radius := 35.0 if boss_phase == 1 else 39.0
				shapes.assign([Vector3(0,79,100),Vector3(-side_x,side_radius,48),Vector3(side_x,side_radius,48)])
				local_y.assign([4.0,0.0,0.0])
	else:
		var radius := 108.0 if level == CROATIA_FINAL_LEVEL else (60.0 if in_bosnia() else 65.0)
		shapes.assign([Vector3(0,radius,radius)])
		local_y.assign([10.0 if in_bosnia() else 0.0])
		if not in_bosnia() and level != CROATIA_FINAL_LEVEL:
			shapes.append(Vector3(-65,18,27))
			shapes.append(Vector3(65,18,27))
			local_y.append(-5.0)
			local_y.append(-5.0)
	var earliest := -1.0
	var visual_scale := boss_visual_scale()
	var rotation := 0.0 if boss_shield_hp > 0 else BOSS_VISUALS.art_rotation(self)
	for i in range(shapes.size()):
		var shape := shapes[i]
		var center := Vector2(shape.x,local_y[i])*visual_scale
		var axes := Vector2(shape.y,shape.z)*visual_scale+Vector2.ONE*projectile_radius
		var local_from := (from_pos-Vector2(boss.get("prev_pos",boss.pos))).rotated(-rotation)-center
		var local_to := (to_pos-Vector2(boss.pos)).rotated(-rotation)-center
		var hit := swept_hit_fraction(local_from/axes,local_to/axes,Vector2.ZERO,Vector2.ZERO,1.0)
		if hit >= 0 and (earliest < 0 or hit < earliest): earliest = hit
	return earliest

func draw_boss_25d(pos: Vector2) -> void:
	draw_set_transform(pos,0,Vector2.ONE*boss_visual_scale())
	if MINIBOSS_ART.applies(self):
		MINIBOSS_ART.draw(self)
	elif in_serbia():
		SR_ART.draw_boss(self)
	elif in_macedonia():
		MACEDONIA.draw_boss(self,Vector2.ZERO,MACEDONIA.city(level,nm_route),level_time,boss_phase)
	elif level == CROATIA_FINAL_LEVEL:
		draw_zone_guardian_25d(Vector2.ZERO)
	elif in_bosnia():
		draw_atlantean_guardian(Vector2.ZERO)
	else:
		draw_city_lieutenant_25d(Vector2.ZERO,city_name())
	if not MINIBOSS_ART.applies(self) and not in_macedonia(): FINAL_LOOK.boss_inlay(self,level_time)
	draw_set_transform(Vector2.ZERO)
	for layer in range(boss_shields):
		var axes := boss_shield_axes()-Vector2.ONE*float(boss_shields-1-layer)*7.0*boss_visual_scale()
		var ring := PackedVector2Array()
		for point in range(65): ring.append(pos+Vector2.from_angle(TAU*point/64.0)*axes)
		draw_polyline(ring,Color(.36,.88,1,.90-float(layer)*.13),3.5,true)


func draw_atlantean_guardian(_pos: Vector2) -> void:
	var final_boss: bool = level == BOSNIA_FINAL_LEVEL
	BOSNIA_ART.guardian(self,final_boss,city_name(),level_time)
	for eye_x in [-6.0, 6.0]:
		var charging: bool = final_boss and (drowned_wave_warning > 0.0 or drowned_waves_remaining > 0)
		if charging:
			var glow: float = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.018))
			draw_circle(Vector2(eye_x,-46), 7.0, Color(0.20, 0.85, 1.0, glow * 0.18))
			draw_circle(Vector2(eye_x,-46), 2.8, Color(0.65, 1.0, 1.0, glow))
		else:
			draw_circle(Vector2(eye_x,-38 if not final_boss else -46), 2.3, Color(0.51,1.0,0.90))
func rotate_polygon_points(points: Array[Vector2], center: Vector2, angle: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(center + (point - center).rotated(angle))
	return result


func draw_city_lieutenant_25d(pos: Vector2, city: String) -> void:
	# Four distinct silhouettes and color palettes without any gameplay changes.
	var shell := Color(0.12, 0.48, 0.51)
	var rim := Color(0.37, 0.92, 0.85)
	var armor := Color(0.17, 0.31, 0.39)
	match city:
		"ZADAR":
			shell = Color(0.14, 0.58, 0.61)
			rim = Color(0.53, 0.96, 0.93)
			armor = Color(0.10, 0.30, 0.42)
		"RIJEKA":
			shell = Color(0.37, 0.48, 0.68)
			rim = Color(0.69, 0.84, 1.0)
			armor = Color(0.17, 0.24, 0.40)
		"SPLIT":
			shell = Color(0.70, 0.38, 0.22)
			rim = Color(1.0, 0.76, 0.40)
			armor = Color(0.36, 0.19, 0.17)
		"OSIJEK":
			shell = Color(0.32, 0.59, 0.23)
			rim = Color(0.71, 0.96, 0.43)
			armor = Color(0.19, 0.32, 0.22)
	# Diffuse ground shadow and thick faceted armored shell.
	draw_circle(pos + Vector2(7.0, 13.0), 67.0, Color(0.0, 0.02, 0.06, 0.34))
	draw_circle(pos + Vector2(0.0, 6.0), 65.0, armor.darkened(0.30))
	draw_circle(pos, 60.0, shell)
	draw_arc(pos, 61.0, PI * 1.1, TAU * 0.95, 28, rim, 5.0)
	# Four outer armored flippers (different shape per lieutenant).
	for side in [-1.0, 1.0]:
		var blade := PackedVector2Array([
			pos + Vector2(side * 42.0, -14.0),
			pos + Vector2(side * 83.0, -40.0),
			pos + Vector2(side * 74.0, 15.0),
			pos + Vector2(side * 44.0, 34.0)
		])
		draw_colored_polygon(blade, armor)
		draw_line(pos + Vector2(side * 47.0, -10.0), pos + Vector2(side * 76.0, -30.0), rim, 3.0, true)
	# Visible pseudo-3D plates around the core.
	for plate in range(6):
		var angle := float(plate) * TAU / 6.0 + spin_rotation * 0.16
		var offset := Vector2(cos(angle), sin(angle)) * 43.0
		draw_circle(pos + offset + Vector2(2, 5), 14.0, armor.darkened(0.37))
		draw_circle(pos + offset, 12.0, armor)
		draw_circle(pos + offset + Vector2(-3, -4), 5.0, rim.darkened(0.12))
	# Each city has a small unmistakable accent.
	match city:
		"ZADAR":
			for spike in [-1.0, 1.0]:
				draw_line(pos + Vector2(spike * 16.0, -31.0), pos + Vector2(spike * 25.0, -79.0), rim, 8.0, true)
		"RIJEKA":
			for fin in [-1.0, 1.0]:
				draw_line(pos + Vector2(fin * 24.0, 19.0), pos + Vector2(fin * 43.0, 70.0), rim, 8.0, true)
		"SPLIT":
			draw_arc(pos, 74.0, 0.2, PI - 0.2, 22, rim, 5.0)
		"OSIJEK":
			for horn in [-1.0, 1.0]:
				draw_line(pos + Vector2(horn * 26.0, -29.0), pos + Vector2(horn * 44.0, -66.0), rim, 8.0, true)
	# Existing shield state drives only the light color, not collision logic.
	var core_light := Color(0.26, 0.83, 1.0) if boss_shields > 0 else Color(1.0, 0.29, 0.30)
	draw_circle(pos + Vector2(3, 5), 26.0, armor.darkened(0.5))
	draw_circle(pos, 23.0, core_light)
	draw_circle(pos + Vector2(-7, -8), 8.0, Color(1.0, 1.0, 1.0, 0.72))


func draw_zone_guardian_25d(pos: Vector2) -> void:
	# Large final boss, visually distinct from the four city lieutenants.
	# Authored geometry; the shared boss transform and swept hulls handle sizing.
	var dark := Color(0.07, 0.13, 0.23)
	var steel := Color(0.17, 0.38, 0.51)
	var glow := Color(0.38, 0.91, 1.0)
	# Before Adriatic Storm the Guardian now performs a full in-place spin while
	# the red warning orb flashes exactly three times.
	var pre_attack_spin := level == CROATIA_FINAL_LEVEL and storm_warning_time > 0.0 and storm_pulses_remaining > 0
	var body_rotation := 0.0
	var flash_on := false
	if pre_attack_spin:
		var storm_progress := clampf(1.0 - storm_warning_time / STORM_WARNING_SECONDS, 0.0, 1.0)
		body_rotation = TAU * storm_progress
		flash_on = int(floor(storm_progress * 6.0)) % 2 == 0
	draw_circle(pos + Vector2(9, 15), 111.0, Color(0.0, 0.02, 0.08, 0.37))
	draw_circle(pos, 108.0, dark)
	draw_arc(pos, 107.0, 0.0, TAU, 48, glow.darkened(0.25), 8.0)
	for segment in range(8):
		var angle := float(segment) * TAU / 8.0 + spin_rotation * 0.19 + body_rotation
		var direction := Vector2(cos(angle), sin(angle))
		var anchor := pos + direction * 79.0
		draw_line(pos + direction * 47.0, anchor, steel, 17.0, true)
		draw_circle(anchor + Vector2(3.0, 5.0), 18.0, dark)
		draw_circle(anchor, 15.0, steel)
		draw_circle(anchor + Vector2(-4.0, -5.0), 6.0, glow)
	# Angular inner hull, layered to suggest height and machinery.
	var hull_outer: Array[Vector2] = [
		pos + Vector2(0, -69), pos + Vector2(-65, -10),
		pos + Vector2(-48, 47), pos + Vector2(0, 70),
		pos + Vector2(48, 47), pos + Vector2(65, -10)
	]
	draw_colored_polygon(rotate_polygon_points(hull_outer, pos, body_rotation), steel)
	var hull_inner: Array[Vector2] = [
		pos + Vector2(0, -57), pos + Vector2(-40, -8),
		pos + Vector2(-30, 34), pos + Vector2(0, 49),
		pos + Vector2(30, 34), pos + Vector2(40, -8)
	]
	draw_colored_polygon(rotate_polygon_points(hull_inner, pos, body_rotation), Color(0.11, 0.25, 0.39))
	draw_line(pos + Vector2(-33, -12).rotated(body_rotation), pos + Vector2(0, -48).rotated(body_rotation), glow, 4.0, true)
	draw_line(pos + Vector2(33, -12).rotated(body_rotation), pos + Vector2(0, -48).rotated(body_rotation), glow, 4.0, true)
	var core_glow := glow if boss_shields > 0 else Color(1.0, 0.35, 0.40)
	draw_circle(pos + Vector2(4, 7).rotated(body_rotation), 32.0, dark)
	draw_circle(pos, 29.0, core_glow)
	draw_circle(pos + Vector2(-9, -10).rotated(body_rotation), 11.0, Color(0.92, 0.99, 1.0))
	# Red warning orb used to telegraph Adriatic Storm.
	var orb_pos := pos + Vector2(0.0, -82.0).rotated(body_rotation)
	var orb_shadow := pos + Vector2(3.0, -77.0).rotated(body_rotation)
	var orb_color := Color(0.62, 0.12, 0.18)
	var orb_halo := Color(0.95, 0.12, 0.18, 0.16)
	if pre_attack_spin:
		orb_color = Color(1.0, 0.15, 0.18) if flash_on else Color(0.68, 0.12, 0.18)
		orb_halo = Color(1.0, 0.2, 0.24, 0.42 if flash_on else 0.18)
	draw_circle(orb_shadow, 13.0, dark)
	if pre_attack_spin:
		draw_circle(orb_pos, 24.0, orb_halo)
	draw_circle(orb_pos, 10.0, orb_color)
	draw_circle(orb_pos + Vector2(-3.0, -4.0).rotated(body_rotation), 3.5, Color(1.0, 0.82, 0.82, 0.85))

func city_name() -> String:
	if in_serbia(): return SERBIA.CITIES[SERBIA.city(level,sr_route)]
	if in_macedonia():
		var id := MACEDONIA.city(level,nm_route)
		return MACEDONIA.CITIES[maxi(0,id)]
	if level == BRIMSTONE.LEVEL:
		return "PODGORICA"
	var slot := clampi(int(float(level - 1) / 5.0), 0, CITY_NAMES.size() - 1)
	return CITY_NAMES[city_route[slot]] if slot < city_route.size() else CITY_NAMES[slot]


func in_serbia() -> bool:
	return level >= SERBIA.FIRST and level <= SERBIA.RESERVED

func in_macedonia() -> bool:
	return level >= MACEDONIA.FIRST and level <= MACEDONIA.LAST

func campaign_hq_position() -> Vector2:
	return GEOGRAPHY.hq_position()

func in_bosnia() -> bool:
	return level >= BOSNIA_START_LEVEL and level <= BRIMSTONE.LEVEL


func is_region_boss() -> bool:
	return level == CROATIA_FINAL_LEVEL or level == BOSNIA_FINAL_LEVEL or level == MACEDONIA.LAST

func city_mission() -> int:
	if in_serbia(): return SERBIA.mission(level)
	if in_macedonia(): return MACEDONIA.mission(level)
	return ((level - 1) % 5) + 1

func waves_for_level() -> int:
	if level == SERBIA.RESERVED: return 0
	if is_region_boss():
		return 0 # Regional guardians are standalone boss fights.
	return 2

func enemies_per_wave() -> int:
	if in_serbia(): return CAMPAIGN_DENSITY.per_wave((14+city_mission()*2)*2,CAMPAIGN_DENSITY.SERBIA_MULTIPLIER) if level < 100 else 0
	if in_macedonia(): return 0 if level == MACEDONIA.LAST else CAMPAIGN_DENSITY.per_wave((10+city_mission()*2)*2,CAMPAIGN_DENSITY.MACEDONIA_MULTIPLIER,clampi(waves_spawned,1,2))
	if level == BRIMSTONE.LEVEL:
		return BRIMSTONE.wave_spec(survival_phase(),waves_spawned,level_time,survival_next_tank)["kinds"].size()
	if is_region_boss():
		return 0
	var density_multiplier := CAMPAIGN_DENSITY.BOSNIA_MULTIPLIER if in_bosnia() else CAMPAIGN_DENSITY.CROATIA_MULTIPLIER
	return CAMPAIGN_DENSITY.per_wave(ENEMY_TOTAL_BY_CITY_STAGE[city_mission()-1],density_multiplier,clampi(waves_spawned,1,2))

func make_arcade_sound(kind: String) -> AudioStreamWAV:
	# PCM16 mono, entirely offline generated. No external sound files required.
	var duration := 0.095
	var start_hz := 680.0
	var end_hz := 250.0
	var amp := 0.29
	match kind:
		"storm_charge":
			duration = 1.28
			start_hz = 95.0
			end_hz = 320.0
			amp = 0.30
		"pickup":
			duration = 0.16
			start_hz = 550.0
			end_hz = 1100.0
			amp = 0.20
	var frames := int(duration * float(SFX_SAMPLE_RATE))
	var pcm := PackedByteArray()
	pcm.resize(frames * 2)
	var phase := 0.0
	for i in range(frames):
		var t := float(i) / float(frames)
		var hz := lerpf(start_hz, end_hz, t)
		phase += TAU * hz / float(SFX_SAMPLE_RATE)
		var envelope := pow(1.0 - t, 1.8) * minf(1.0, t * 45.0)
		var wave := sin(phase)
		if kind == "storm_charge":
			# Three bright pulses over a rising low-frequency charging hum.
			wave = 0.72 * sin(phase) + 0.28 * sin(phase * 3.0)
			envelope = (0.22 + 0.78 * t) * (0.40 + 0.60 * pow(absf(sin(t * TAU * 3.0)), 8.0))
		var sample := clampi(int(wave * envelope * amp * 32767.0), -32767, 32767)
		pcm.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SFX_SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	return stream


func music_note_hz(note: int) -> float:
	return 440.0 * pow(2.0, (float(note) - 69.0) / 12.0)


func generate_stage_music() -> AudioStreamWAV:
	# Existing level loop, independent of the four non-stage cues.
	var tempo_amp := 0.24
	var lead: Array[int] = [76, -1, 79, 83, 81, -1, 79, 76, 74, -1, 76, 79, 76, -1, 72, 74,
		76, -1, 79, 83, 86, -1, 83, 79, 81, -1, 79, 76, 74, 76, 72, -1]
	var bass: Array[int] = [40, 40, 43, 40, 45, 45, 43, 40]
	var total_frames := int(float(MUSIC_STEPS) * MUSIC_STEP_SECONDS * float(MUSIC_SAMPLE_RATE))
	var pcm := PackedByteArray()
	pcm.resize(total_frames * 2)
	var lead_phase := 0.0
	var bass_phase := 0.0
	for i in range(total_frames):
		var sec := float(i) / float(MUSIC_SAMPLE_RATE)
		var step_f := sec / MUSIC_STEP_SECONDS
		var step_index := mini(MUSIC_STEPS - 1, int(step_f))
		var step_pos := step_f - float(step_index)
		var note := lead[step_index]
		var lead_signal := 0.0
		if note >= 0:
			lead_phase += TAU * music_note_hz(note) / float(MUSIC_SAMPLE_RATE)
			var note_envelope := minf(1.0, step_pos * 23.0) * pow(1.0 - step_pos, 0.55)
			lead_signal = (1.0 if sin(lead_phase) >= 0.0 else -1.0) * 0.17 * note_envelope
		var bass_note := bass[int(float(step_index) / 4.0) % bass.size()]
		bass_phase += TAU * music_note_hz(bass_note) / float(MUSIC_SAMPLE_RATE)
		var beat_pos := fposmod(step_f, 4.0) / 4.0
		var bass_envelope := pow(1.0 - beat_pos, 1.2)
		var bass_signal := sin(bass_phase) * 0.22 * bass_envelope
		# Soft, unpitched synthetic hi-hat from two clashing partials.
		var hat_pos := fposmod(step_f, 2.0) / 2.0
		var hat_envelope := pow(1.0 - hat_pos, 13.0)
		var hat_signal := sin(sec * TAU * 1900.0) * sin(sec * TAU * 2710.0) * 0.05 * hat_envelope
		var sample := clampi(int((lead_signal + bass_signal + hat_signal) * tempo_amp * 32767.0), -32767, 32767)
		pcm.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MUSIC_SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = total_frames
	return stream


func setup_retro_music() -> void:
	music_streams["stage"] = generate_stage_music()
	music_streams["menu"] = preload("res://music/menu.ogg")
	music_streams["boss"] = preload("res://music/boss.ogg")
	music_streams["leviathan"] = preload("res://music/leviathan.ogg")
	music_streams["ending"] = preload("res://music/ending.ogg")
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = linear_to_db(music_volume)
	add_child(music_player)


func update_retro_music() -> void:
	if music_player == null:
		return
	var needed := ""
	if FINALE.active(self) and (state == "playing" or state.begins_with("final_")):
		needed = "ending" if finale.phase in ["fade","ending"] else "leviathan"
	elif state in ["main_menu", "menu_confirm_new", "menu_options", "menu_highscores", "menu_bindings", "menu_item_guide"]:
		needed = "menu"
	elif state in ["playing", "intermission", "boss_intro", "boss_rewards", "shop_arrival", "pre_boss_shop_wait", "montenegro_travel", "podgorica_intro"]:
		needed = "boss" if boss_active or state in ["boss_intro", "boss_rewards"] else "stage"
	elif state == "victory":
		needed = "ending"
	if not music_enabled or needed.is_empty():
		music_player.stop()
		current_music = ""
		return
	if current_music != needed:
		current_music = needed
		music_player.stream = music_streams[needed]
		music_player.play()
	music_player.stream_paused = game_paused or debug_level_menu or debug_weapon_menu
	music_player.volume_db = music_gain_db()
	if FINALE.active(self) and state.begins_with("final_"):
		if finale.phase == "ending": music_player.volume_db -= 9.0
		elif finale.phase == "fade": music_player.volume_db -= 9.0*clampf(float(finale.elapsed)/2.5,0,1)


func music_gain_db() -> float:
	if music_volume <= 0.0: return -80.0
	# Match the quieter existing stage loop and leave room for combat warnings.
	var trim := 0.0 if current_music == "stage" else -9.0
	if current_music == "leviathan" and finale.get("phase","") in ["hq","delivery","charge"]:
		trim -= 5.0
	return linear_to_db(music_volume) + trim


func update_sound_volumes() -> void:
	for kind in sfx_voices:
		var players: Array[AudioStreamPlayer] = sfx_voices[kind]
		for player in players:
			player.volume_db = -80.0 if sfx_volume <= 0.0 else float(sfx_base_db[kind]) + linear_to_db(sfx_volume)
	if music_player != null:
		music_player.volume_db = music_gain_db()


func setup_arcade_audio() -> void:
	for kind in WEAPON_AUDIO.LENGTHS.keys() + COMBAT_AUDIO.CUES.keys() + UI_AUDIO.CUES.keys() + ["storm_charge", "pickup"]:
		var sample: AudioStreamWAV
		var gain := -9.0
		if WEAPON_AUDIO.LENGTHS.has(kind):
			sample = WEAPON_AUDIO.render(kind, SFX_SAMPLE_RATE)
			gain = -14.0
		elif UI_AUDIO.CUES.has(kind):
			sample = UI_AUDIO.render(kind, SFX_SAMPLE_RATE)
			gain = float(UI_AUDIO.CUES[kind][1])
		elif COMBAT_AUDIO.CUES.has(kind):
			sample = COMBAT_AUDIO.render(kind, SFX_SAMPLE_RATE)
			gain = float(COMBAT_AUDIO.CUES[kind][1])
		else:
			sample = make_arcade_sound(kind)
		sfx_streams[kind] = sample
		var players: Array[AudioStreamPlayer] = []
		var voice_count := 1 if kind in ["storm_charge", "brimstone_ignite", "final_beam"] else SFX_VOICE_POOL
		if UI_AUDIO.CUES.has(kind): voice_count = int(UI_AUDIO.CUES[kind][2])
		for voice in range(voice_count):
			var player := AudioStreamPlayer.new()
			player.stream = sample
			if WEAPON_AUDIO.LENGTHS.has(kind):
				player.pitch_scale = WEAPON_AUDIO.PITCH[voice % WEAPON_AUDIO.PITCH.size()]
			elif kind == "scrap":
				player.pitch_scale = [1.0, 1.045, 0.976][voice]
			player.volume_db = gain
			sfx_base_db[kind] = player.volume_db
			add_child(player)
			players.append(player)
		sfx_voices[kind] = players
		sfx_next_voice[kind] = 0


func play_arcade_sfx(kind: String) -> void:
	if not sfx_voices.has(kind) or not combat_audio.admit(kind, Time.get_ticks_msec()):
		return
	var players: Array[AudioStreamPlayer] = sfx_voices[kind]
	var voice_index: int = sfx_next_voice[kind]
	players[voice_index].play()
	sfx_next_voice[kind] = (voice_index + 1) % players.size()


func binding_name(key: int) -> String:
	return OS.get_keycode_string(key)


func reset_bindings() -> void:
	bindings.clear()
	for key in BIND_DEFAULT:
		bindings.append(int(key))


func controls_save_path() -> String:
	# Stable across Godot project-name changes and Windows exported builds.
	return OS.get_data_dir().path_join(CONTROL_SAVE_FOLDER).path_join("controls.cfg")


func load_bindings_from_path(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	var loaded: Array[int] = []
	if cfg.has_section_key("keyboard", "key_0"):
		for i in range(BIND_ACTIONS.size()):
			loaded.append(int(cfg.get_value("keyboard", "key_%d" % i, 0)))
	else:
		# Compatible with the older typed-Array save.
		var previous: Variant = cfg.get_value("keyboard", "bindings", [])
		if not previous is Array or previous.size() != BIND_ACTIONS.size():
			return false
		for item in previous:
			loaded.append(int(item))
	for key in loaded:
		if key <= 0 or BIND_RESTRICTED.has(key):
			return false
	for i in range(loaded.size()):
		if loaded.count(loaded[i]) > 1:
			return false
	bindings = loaded
	return true


func save_bindings() -> bool:
	if debug_session_active(): return false
	var path := controls_save_path()
	var directory := path.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_warning("Cannot create keyboard settings folder: %s" % directory)
		return false
	var cfg := ConfigFile.new()
	for i in range(bindings.size()):
		cfg.set_value("keyboard", "key_%d" % i, bindings[i])
	var result := cfg.save(path)
	if result != OK:
		push_warning("Could not save keyboard settings to %s (error %d)" % [path, result])
		return false
	return true


func load_bindings() -> void:
	reset_bindings()
	if load_bindings_from_path(controls_save_path()):
		return
	# Migrate settings from user:// when the project's display name changed.
	var legacy: Array[String] = [
		BINDINGS_FILE,
		OS.get_data_dir().path_join("Godot").path_join("app_userdata").path_join("Space Shooter").path_join("controls.cfg"),
		OS.get_data_dir().path_join("Godot").path_join("app_userdata").path_join("Adriatic Uprising").path_join("controls.cfg")
	]
	for old_path in legacy:
		if load_bindings_from_path(old_path):
			save_bindings()
			return


func key_down(action: int) -> bool:
	if DEBUG_SELECT.enabled() and god_mode and bindings[action] == KEY_G: return false
	# TAB is reserved for the status display, including legacy custom bindings.
	if (action < 5 and bindings[action] == KEY_TAB) or bindings[action] == KEY_T:
		return false
	return Input.is_physical_key_pressed(bindings[action])


func draw_bindings_menu() -> void:
	draw_menu_background()
	draw_set_transform(Vector2((W-BASE_W)*0.5,0))
	draw_rect(Rect2(64, 96, 592, 780), Color(0.04, 0.09, 0.18, 0.98))
	text_at("KEYBOARD CONTROLS", 165, 158, 34, Color(0.64, 0.94, 1.0))
	text_at("T - BRIMSTONE ACTIVE SKILL (FIXED)", 115, 850, 16, Color(1.0, 0.65, 0.27))
	text_at("ENTER TO CHANGE THE SELECTED KEY", 150, 199, 18)
	for i in range(BIND_ACTIONS.size() + 2):
		var y := 229.0 + float(i) * 65.0
		draw_rect(Rect2(100, y, 520, 52), Color(0.13, 0.44, 0.69) if i == binding_selection else Color(0.07, 0.14, 0.24))
		var caption: String = ""
		if i < BIND_ACTIONS.size():
			caption = "%s: %s" % [BIND_ACTIONS[i], binding_name(bindings[i])]
		elif i == BIND_ACTIONS.size():
			caption = "RESET TO DEFAULTS"
		else:
			caption = "BACK"
		text_at(caption, 126, y + 34, 22)
	if binding_capture:
		draw_rect(Rect2(92, 759, 537, 96), Color(0.12, 0.26, 0.40))
		text_at("PRESS NEW KEY FOR %s" % BIND_ACTIONS[binding_selection], 115, 799, 18)
		text_at("ESC TO CANCEL", 268, 833, 18)
	else:
		text_at(binding_notice if not binding_notice.is_empty() else "UP/DOWN SELECT  ENTER CHANGE  ESC BACK", 114, 803, 17, Color(0.71, 0.96, 0.79))
		text_at("ESC, ENTER AND GLOBAL HOTKEYS ARE RESERVED", 123, 832, 16)
	draw_set_transform(Vector2.ZERO)


func _ready() -> void:
	MARINE_ART.prepare()
	FINAL_LOOK.prepare()
	CACHED_COMBAT_ART.prepare()
	# Scale the original 720x960 artwork uniformly into the 960x1280 design
	# viewport. The responsive bounds below expose a wider world area.
	scale = Vector2.ONE*DESIGN_TO_GAME_SCALE
	configure_initial_window()
	get_viewport().size_changed.connect(sync_playfield_width)
	sync_playfield_width()
	load_video_settings()
	setup_arcade_audio()
	setup_retro_music()
	update_sound_volumes()
	randomize()
	font = ThemeDB.fallback_font
	load_high_scores()
	load_bindings()
	read_campaign_save()
	load_brimstone_unlock()
	main_menu_selection = 0 if save_available else 1
	score_name_field = LineEdit.new()
	score_name_field.position = Vector2(226, 724)
	score_name_field.size = Vector2(268, 43)
	score_name_field.placeholder_text = "Your pilot name"
	score_name_field.max_length = 12
	score_name_field.text_submitted.connect(_on_score_name_submitted)
	add_child(score_name_field)
	score_name_field.hide()
	for i in range(110):
		stars.append(Vector2(randf_range(0.0, W), randf_range(0.0, H)))
	state = "main_menu"
	queue_redraw()


func sync_playfield_width() -> void:
	if not is_inside_tree(): return # Detached fixtures have no active viewport.
	# The 960x1280 design viewport maps to 900x1200 gameplay units. Keeping its
	# portrait aspect avoids unlimited width growth on 16:9 desktop displays.
	var visible_width := get_viewport_rect().size.x / DESIGN_TO_GAME_SCALE
	var next_width := maxf(BASE_W, visible_width)
	var next_height := maxf(BASE_H,get_viewport_rect().size.y/DESIGN_TO_GAME_SCALE)
	var changed := not is_equal_approx(W,next_width) or not is_equal_approx(H,next_height)
	W = next_width
	H = next_height
	# Keep the ship in the lower fifth of the active world at every viewport size.
	PLAYER_Y = clampf(H*PLAYER_START_HEIGHT_RATIO,PLAYER_HALF_HEIGHT_FOR_CLEARANCE,H-40.0)
	if changed and is_inside_tree(): queue_redraw()


func configure_initial_window() -> void:
	# Start at 88% of the monitor's usable height while retaining the portrait
	# game aspect. Work-area bounds keep the title bar clear of the taskbar.
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	window.mode = Window.MODE_WINDOWED
	var screen := DisplayServer.window_get_current_screen(window.get_window_id())
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var desired_height := maxi(480,roundi(float(usable.size.y)*DEFAULT_WINDOW_HEIGHT_RATIO))
	var desired_width := roundi(float(desired_height)*float(BASE_W)/float(BASE_H))
	var fit := minf(1.0,minf(float(maxi(320,usable.size.x-24))/float(desired_width),float(maxi(480,usable.size.y-48))/float(desired_height)))
	var desired := Vector2i(maxi(320,roundi(float(desired_width)*fit)),maxi(480,roundi(float(desired_height)*fit)))
	window.size = desired
	window.position = centered_window_position(desired,screen)
	video_pending_size = desired
	video_pending_position = window.position
	video_last_observed_size = desired
	video_last_observed_position = window.position
	video_last_observed_screen = screen
	video_last_observed_mode = window.mode
	video_size_index = preset_index_for_size(desired)
	video_pending_mode = VIDEO_MODE_WINDOWED
	video_mode_selection = VIDEO_MODE_WINDOWED


func load_video_settings() -> void:
	var config := ConfigFile.new()
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	if config.load(VIDEO_SETTINGS_FILE) != OK:
		video_pending_size = window.size
		video_pending_position = window.position
		video_size_index = preset_index_for_size(window.size)
		video_pending_mode = VIDEO_MODE_WINDOWED
		video_mode_selection = VIDEO_MODE_WINDOWED
		return
	var saved_mode := int(config.get_value("video","display_mode",VIDEO_MODE_WINDOWED))
	# Read the previous two-field format written by early builds.
	if not config.has_section_key("video","display_mode") and bool(config.get_value("video","fullscreen",false)):
		saved_mode = VIDEO_MODE_BORDERLESS
	video_preferred_fullscreen = int(config.get_value("video","preferred_fullscreen",VIDEO_MODE_EXCLUSIVE))
	if video_preferred_fullscreen not in [VIDEO_MODE_BORDERLESS,VIDEO_MODE_EXCLUSIVE]: video_preferred_fullscreen = VIDEO_MODE_EXCLUSIVE
	var screen_count := maxi(1,DisplayServer.get_screen_count())
	var screen := clampi(int(config.get_value("video","screen",DisplayServer.window_get_current_screen(window.get_window_id()))),0,screen_count-1)
	window.current_screen = screen
	var saved_size := Vector2i(int(config.get_value("video","window_width",window.size.x)),int(config.get_value("video","window_height",window.size.y)))
	if saved_size.x < 320 or saved_size.y < 480:
		saved_size = default_window_size(screen)
	video_pending_size = clamp_window_size(saved_size,screen)
	video_size_index = preset_index_for_size(video_pending_size)
	var saved_position := Vector2i(int(config.get_value("video","window_x",-2147483647)),int(config.get_value("video","window_y",-2147483647)))
	if video_pending_size != saved_size or saved_position.x == -2147483647 or saved_position.y == -2147483647:
		saved_position = centered_window_position(video_pending_size,screen)
	else:
		var clamped_position := clamp_window_position(saved_position,video_pending_size,screen)
		saved_position = centered_window_position(video_pending_size,screen) if clamped_position != saved_position else clamped_position
	window.mode = Window.MODE_WINDOWED
	window.size = video_pending_size
	window.position = saved_position
	video_pending_position = saved_position
	video_pending_mode = clampi(saved_mode,VIDEO_MODE_WINDOWED,VIDEO_MODE_EXCLUSIVE)
	video_mode_selection = video_pending_mode
	if video_pending_mode != VIDEO_MODE_WINDOWED:
		apply_display_mode(video_pending_mode)
	video_last_observed_size = window.size
	video_last_observed_position = window.position
	video_last_observed_screen = window.current_screen
	video_last_observed_mode = window.mode


func save_video_settings() -> void:
	if DisplayServer.get_name() == "headless": return
	var config := ConfigFile.new()
	config.load(VIDEO_SETTINGS_FILE) # Preserve any future/non-video settings in this file.
	var window := get_window()
	config.set_value("video","display_mode",video_pending_mode)
	config.set_value("video","preferred_fullscreen",video_preferred_fullscreen)
	if window.mode == Window.MODE_WINDOWED:
		video_pending_size = window.size
		video_pending_position = window.position
		video_size_index = preset_index_for_size(window.size)
		config.set_value("video","window_x",window.position.x)
		config.set_value("video","window_y",window.position.y)
		config.set_value("video","screen",window.current_screen)
	config.set_value("video","window_preset",video_size_index)
	config.set_value("video","window_width",video_pending_size.x)
	config.set_value("video","window_height",video_pending_size.y)
	var err := config.save(VIDEO_SETTINGS_FILE)
	if err != OK: push_warning("Could not save video settings: %s" % error_string(err))


func apply_window_preset(index: int) -> void:
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	var screen := window.current_screen
	var preset: Vector2i = VIDEO_WINDOW_PRESETS[clampi(index,0,VIDEO_WINDOW_PRESETS.size()-1)]
	var size := clamp_window_size(preset,screen)
	window.mode = Window.MODE_WINDOWED
	video_pending_mode = VIDEO_MODE_WINDOWED
	video_mode_selection = VIDEO_MODE_WINDOWED
	video_pending_size = size
	window.size = size
	window.position = centered_window_position(size,screen)
	video_pending_position = window.position
	video_size_index = preset_index_for_size(size)
	call_deferred("sync_playfield_width")
	save_video_settings()


func reset_video_defaults() -> void:
	if DisplayServer.get_name() == "headless": return
	video_preferred_fullscreen = VIDEO_MODE_EXCLUSIVE
	video_pending_mode = VIDEO_MODE_WINDOWED
	video_mode_selection = VIDEO_MODE_WINDOWED
	video_pending_size = default_window_size(get_window().current_screen)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = video_pending_size
	get_window().position = centered_window_position(video_pending_size,get_window().current_screen)
	video_pending_position = get_window().position
	video_size_index = preset_index_for_size(video_pending_size)
	save_video_settings()


func update_video_option(direction: int) -> void:
	match options_menu_selection:
		5:
			video_pending_mode = posmod(video_pending_mode+direction,3)
			video_mode_selection = video_pending_mode
		6:
			if video_size_index < 0: video_size_index = nearest_preset_index(video_pending_size)
			video_size_index = posmod(video_size_index+direction,VIDEO_WINDOW_PRESETS.size())
			video_pending_size = VIDEO_WINDOW_PRESETS[video_size_index]
		7:
			apply_pending_video_settings()
		8:
			reset_video_defaults()
		9:
			if game_paused: pause_screen = "menu"
			else: state = "main_menu"


func default_window_size(screen: int) -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var height := maxi(480,roundi(float(usable.size.y)*DEFAULT_WINDOW_HEIGHT_RATIO))
	var width := roundi(float(height)*float(BASE_W)/float(BASE_H))
	return clamp_window_size(Vector2i(width,height),screen)


func clamp_window_size(size: Vector2i, screen: int) -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var available := Vector2i(maxi(320,usable.size.x-24),maxi(480,usable.size.y-48))
	var safe := Vector2i(maxi(320,size.x),maxi(480,size.y))
	var factor := minf(1.0,minf(float(available.x)/float(safe.x),float(available.y)/float(safe.y)))
	return Vector2i(maxi(320,roundi(float(safe.x)*factor)),maxi(480,roundi(float(safe.y)*factor)))


func centered_window_position(size: Vector2i, screen: int) -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(screen)
	return usable.position + Vector2i(roundi(float(usable.size.x-size.x)*0.5),roundi(float(usable.size.y-size.y)*0.5))


func clamp_window_position(window_position: Vector2i, size: Vector2i, screen: int) -> Vector2i:
	var usable := DisplayServer.screen_get_usable_rect(screen)
	var max_x := usable.position.x + maxi(0,usable.size.x-size.x)
	var max_y := usable.position.y + maxi(0,usable.size.y-size.y)
	return Vector2i(clampi(window_position.x,usable.position.x,max_x),clampi(window_position.y,usable.position.y,max_y))


func preset_index_for_size(size: Vector2i) -> int:
	for index in range(VIDEO_WINDOW_PRESETS.size()):
		if VIDEO_WINDOW_PRESETS[index] == size: return index
	return -1


func nearest_preset_index(size: Vector2i) -> int:
	var best := 0
	var best_distance := INF
	for index in range(VIDEO_WINDOW_PRESETS.size()):
		var preset: Vector2i = VIDEO_WINDOW_PRESETS[index]
		var distance := absf(float(size.x-preset.x))+absf(float(size.y-preset.y))
		if distance < best_distance:
			best = index
			best_distance = distance
	return best


func apply_display_mode(mode: int) -> void:
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	video_pending_mode = clampi(mode,VIDEO_MODE_WINDOWED,VIDEO_MODE_EXCLUSIVE)
	video_mode_selection = video_pending_mode
	if video_pending_mode == VIDEO_MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
		window.size = clamp_window_size(video_pending_size,window.current_screen)
		window.position = clamp_window_position(video_pending_position,window.size,window.current_screen)
	elif video_pending_mode == VIDEO_MODE_BORDERLESS:
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		# Drivers/platforms that cannot honor exclusive mode can still provide
		# a correct fullscreen desktop presentation through Godot's fullscreen mode.
		if window.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
			window.mode = Window.MODE_FULLSCREEN
	call_deferred("sync_playfield_width")
	save_video_settings()


func apply_pending_video_settings() -> void:
	if DisplayServer.get_name() == "headless": return
	var mode := video_pending_mode
	if mode == VIDEO_MODE_WINDOWED:
		var window := get_window()
		window.mode = Window.MODE_WINDOWED
		video_pending_size = clamp_window_size(video_pending_size,window.current_screen)
		window.size = video_pending_size
		window.position = clamp_window_position(video_pending_position,window.size,window.current_screen)
		video_pending_position = window.position
		video_size_index = preset_index_for_size(window.size)
		call_deferred("sync_playfield_width")
	else:
		video_preferred_fullscreen = mode
		apply_display_mode(mode)
	save_video_settings()


func toggle_preferred_fullscreen() -> void:
	var window := get_window()
	if window.mode in [Window.MODE_WINDOWED,Window.MODE_MAXIMIZED]:
		apply_display_mode(video_preferred_fullscreen)
	else:
		apply_display_mode(VIDEO_MODE_WINDOWED)


func update_window_tracking(delta: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var window := get_window()
	if window.mode in [Window.MODE_WINDOWED,Window.MODE_MAXIMIZED]:
		var now_size := window.size
		var now_position := window.position
		if window.mode == Window.MODE_WINDOWED and (now_size != video_last_observed_size or now_position != video_last_observed_position or window.current_screen != video_last_observed_screen or video_last_observed_mode != window.mode):
			video_pending_size = clamp_window_size(now_size,window.current_screen)
			video_pending_position = now_position
			video_size_index = preset_index_for_size(video_pending_size)
			video_pending_mode = VIDEO_MODE_WINDOWED
			video_mode_selection = VIDEO_MODE_WINDOWED
			video_geometry_dirty = 0.6
			video_last_observed_size = now_size
			video_last_observed_position = now_position
			video_last_observed_screen = window.current_screen
			video_last_observed_mode = window.mode
	elif video_last_observed_mode != window.mode:
		video_last_observed_mode = window.mode
		video_geometry_dirty = 0.6
	if video_geometry_dirty > 0.0:
		video_geometry_dirty = maxf(0.0,video_geometry_dirty-delta)
		if video_geometry_dirty == 0.0: save_video_settings()


func reconcile_campaign_progress(saved_level: int, checkpoint: String, route_value: Variant) -> Dictionary:
	if checkpoint.begins_with("sr_"):
		var legacy := reconcile_campaign_progress(51,"playing",route_value)
		if legacy.is_empty() or saved_level < 72 or saved_level > 100: return {}
		return {"checkpoint":checkpoint,"level":saved_level,"city_route":legacy["city_route"]}
	if checkpoint.begins_with("nm_"):
		var legacy := reconcile_campaign_progress(51,"playing",route_value)
		if legacy.is_empty() or saved_level < 51 or saved_level > MACEDONIA.LAST: return {}
		return {"checkpoint":checkpoint,"level":saved_level,"city_route":legacy["city_route"]}
	if saved_level > BRIMSTONE.LEVEL: return {}
	if saved_level < 1 or saved_level > MAX_LEVEL:
		return {}
	if not checkpoint in ["city_select", "playing", "shop", "pre_boss_shop", "pre_boss", "hq_flight", "hq_dialogue", "brimstone_briefing", "brimstone_complete", "brimstone_trial", "montenegro_travel", "podgorica_intro", "survival_retry_shop"]:
		return {}
	if checkpoint in ["podgorica_intro", "survival_retry_shop"] and saved_level != BRIMSTONE.LEVEL:
		return {}
	if not typeof(route_value) in [TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY]:
		return {}
	var route: Array[int] = []
	for raw_city in route_value:
		# Never coerce strings/floats into a different city or count duplicates as progress.
		if typeof(raw_city) != TYPE_INT or raw_city < 0 or raw_city >= CITY_NAMES.size():
			return {}
		if not route.has(raw_city):
			route.append(raw_city)
	# A region's four ordinary cities may be played in any order; its capital is last.
	for slot in range(route.size()):
		if slot < 4 and route[slot] >= 4:
			return {}
		if slot == 4 and route[slot] != 4:
			return {}
		if slot > 4 and slot < 9 and (route[slot] < 5 or route[slot] >= 10):
			return {}
	# Accept previously saved campaigns with Tuzla at slot 9.
	var legacy_route: bool = (route.size() == 10 and route[9] == 9) or (route.size() > 5 and route.size() < 10 and route.has(7))
	for slot in range(5, route.size()):
		if legacy_route:
			if slot < 9 and route[slot] == 9:
				return {}
		else:
			if slot < 9 and route[slot] == 7:
				return {}
			if slot == 9 and route[slot] != 7:
				return {}
	# Expansion checkpoints keep all ten existing city IDs and their original order.
	if saved_level == BRIMSTONE.LEVEL or checkpoint in ["brimstone_briefing", "brimstone_complete", "brimstone_trial", "montenegro_travel"] or (saved_level == BOSNIA_FINAL_LEVEL and checkpoint in ["shop", "hq_flight", "hq_dialogue"]):
		if route.size() == 9 and saved_level == BOSNIA_FINAL_LEVEL:
			route.append(9 if legacy_route else 7)
		if route.size() != 10:
			return {}
		if saved_level == BRIMSTONE.LEVEL and checkpoint in ["playing", "brimstone_complete", "brimstone_trial", "podgorica_intro", "survival_retry_shop"]:
			return {"checkpoint": checkpoint, "level": saved_level, "city_route": route}
		if saved_level == BOSNIA_FINAL_LEVEL and checkpoint in ["shop", "hq_flight", "hq_dialogue", "brimstone_briefing", "montenegro_travel"]:
			return {"checkpoint": "hq_flight" if checkpoint == "shop" else checkpoint, "level": saved_level, "city_route": route}
		return {}
	# Old HQ saves sometimes omit Zagreb. The checkpoint proves Croatia was completed.
	if checkpoint in ["hq_flight", "hq_dialogue"] or (checkpoint == "shop" and saved_level == CROATIA_FINAL_LEVEL):
		if saved_level != CROATIA_FINAL_LEVEL or not route.size() in [4, 5]:
			return {}
		if route.size() == 4:
			route.append(4)
		if checkpoint == "shop":
			checkpoint = "hq_flight"
	# Level 26 proves the HQ handoff happened, but does not identify a Bosnia city.
	elif saved_level == BOSNIA_START_LEVEL and route.size() == 4:
		route.append(4)
	# At a capital there is only one possible missing active city; never guess others.
	elif checkpoint in ["playing", "pre_boss", "pre_boss_shop"]:
		if route.size() == 4 and saved_level >= 21 and saved_level <= CROATIA_FINAL_LEVEL:
			route.append(4)
		elif route.size() == 9 and saved_level >= 46:
			route.append(9 if legacy_route else 7)
	var city_count := route.size()
	if checkpoint in ["hq_flight", "hq_dialogue"]:
		pass # Already checked above; keep level 25 until debriefing finishes.
	elif checkpoint == "city_select":
		if city_count >= CITY_NAMES.size():
			return {} # No unplayed city; do not invent a victory checkpoint.
		if city_count == 0:
			if saved_level != 1:
				return {}
		elif saved_level != city_count * 5 and saved_level != city_count * 5 + 1:
			return {}
		if city_count == 5 and saved_level == CROATIA_FINAL_LEVEL:
			checkpoint = "hq_flight" # An old Croatia map must not bypass HQ either.
	elif checkpoint == "shop":
		if saved_level == city_count*5+1 and city_count < 10:
			checkpoint = "city_select" # Known HQ/next-block Shop bug; no active city.
		elif saved_level%5 != 0 and city_count == int((saved_level-1)/5.0)+1:
			checkpoint = "playing" # A selected but unfinished city must be replayed.
		elif city_count == 0 or saved_level != city_count*5:
			return {}
	elif checkpoint in ["pre_boss", "pre_boss_shop"]:
		if city_count == 0 or saved_level != city_count * 5:
			return {}
	elif checkpoint == "playing":
		if city_count < CITY_NAMES.size() and saved_level == city_count * 5 + 1:
			# Next mission recorded without a selected city: ask the player, never auto-start.
			checkpoint = "city_select"
		elif city_count == 0 or saved_level <= (city_count - 1) * 5 or saved_level > city_count * 5:
			return {}
	return {"checkpoint": checkpoint, "level": saved_level, "city_route": route}


func decode_campaign_save(config: ConfigFile) -> Dictionary:
	# Parse into temporary data. A rejected or migrated save is never rewritten on load.
	var defaults := {
		"version": -1, "checkpoint": "", "level": 0, "lives": 0,
		"score": 0, "scrap": 0, "damage_level": 0, "rate_level": 0,
		"speed_level": 0, "extra_bullet_level": 0, "ability_level": 1,
		"arc_lightning_owned": false, "plasma_cannon_active": false,
		"collected_orb_mask": 0, "campaign_orbs_found_mask": 0,
		"white_orb_collected": false, "total_kills": 0,
		"bosnia_white_orb_secured": false, "brimstone_unlocked": false, "brimstone_active": false, "brimstone_level": 0,
		"survival_retry_grant_used": false, "brimstone_charge": 0, "brimstone_trial_shop": false
	}
	var data: Dictionary = {}
	for key in defaults:
		var value: Variant = config.get_value("campaign", key, defaults[key])
		if typeof(value) != typeof(defaults[key]):
			return {}
		data[key] = value
	if data["version"] != CAMPAIGN_SAVE_VERSION or data["lives"] <= 0:
		return {}
	var limits := {"damage_level": 6, "rate_level": 4, "speed_level": 4, "extra_bullet_level": EXTRA_BULLET_MAX_LEVEL, "ability_level": 3, "brimstone_charge": 50}
	for key in limits:
		if data[key] < (1 if key == "ability_level" else 0) or data[key] > limits[key]:
			return {}
	for key in ["score", "scrap", "total_kills", "collected_orb_mask", "campaign_orbs_found_mask"]:
		if data[key] < 0:
			return {}
	if data["arc_lightning_owned"] and data["plasma_cannon_active"]:
		return {} # Mutually exclusive weapons: do not guess which one was equipped.
	if data["level"] <= CROATIA_FINAL_LEVEL and (data["arc_lightning_owned"] or data["plasma_cannon_active"]):
		return {} # Starting a Croatia level would silently discard these weapons.
	var progress := reconcile_campaign_progress(data["level"], data["checkpoint"], config.get_value("campaign", "city_route", []))
	if progress.is_empty():
		return {}
	data.merge(progress, true)
	if not CITY_PROGRESS.decode(self,config,data): return {}
	if data["checkpoint"] == "survival_retry_shop" and not data["survival_retry_grant_used"]:
		return {} # Every retry shop checkpoint already contains its one-time grant.
	if data["brimstone_trial_shop"] and (data["checkpoint"] != "brimstone_trial" or not data["survival_retry_grant_used"]): return {}
	if data["brimstone_level"] < 0 or data["brimstone_level"] > 3:
		return {}
	# Old completed checkpoints and old weapon unlocks become skill level 1.
	data["brimstone_unlocked"] = data["brimstone_unlocked"] or data["checkpoint"] == "brimstone_complete"
	data["brimstone_level"] = maxi(1, data["brimstone_level"]) if data["brimstone_unlocked"] else 0
	data["brimstone_active"] = false
	if data["level"] == BRIMSTONE.LEVEL or (data["level"] == BOSNIA_FINAL_LEVEL and data["checkpoint"] in ["hq_flight", "hq_dialogue", "brimstone_briefing", "montenegro_travel"]):
		data["bosnia_white_orb_secured"] = true
	if not MAC_FLOW.decode(config,data) or not SR_FLOW.decode(config,data) or not ORB_PROGRESS.decode(config,data): return {}
	var completed: Variant = config.get_value("campaign","final_campaign_completed",false)
	if not completed is bool: return {}
	data["final_campaign_completed"] = completed
	var submitted: Variant = config.get_value("campaign","final_high_score_submitted",false)
	if not submitted is bool: return {}
	data["final_high_score_submitted"] = submitted
	if (data.checkpoint == "sr_ending") != completed: return {}
	return data


func brimstone_unlock_path() -> String:
	# Follow isolated campaign profiles used by QA/playtest builds as well.
	return campaign_save_path().get_base_dir().path_join("brimstone_unlock.cfg")

func load_brimstone_unlock() -> void:
	var config := ConfigFile.new()
	if config.load(brimstone_unlock_path()) == OK and config.get_value("unlock", "brimstone", false) == true:
		brimstone_unlocked = true
		var saved_level: Variant = config.get_value("unlock", "level", 1)
		brimstone_level = maxi(brimstone_level, clampi(saved_level, 1, 3) if saved_level is int else 1)

func persist_brimstone_unlock() -> void:
	if debug_run or debug_session_active() or campaign_loading or not brimstone_unlocked:
		return
	var config := ConfigFile.new()
	if config.load(brimstone_unlock_path()) == OK:
		var previous_level: Variant = config.get_value("unlock", "level", 1)
		if config.get_value("unlock", "brimstone", false) == true and previous_level is int:
			brimstone_level = maxi(brimstone_level, clampi(previous_level, 1, 3))
	brimstone_level = clampi(brimstone_level, 1, 3)
	config.set_value("unlock", "level", brimstone_level)
	config.set_value("unlock", "brimstone", true)
	if config.save(brimstone_unlock_path()) != OK:
		push_warning("Could not persist BRIMSTONE unlock")

func campaign_save_path() -> String:
	return CAMPAIGN_SAVE_FILE


func read_campaign_save() -> void:
	campaign_progress_notice = ""
	pending_campaign_save.clear()
	save_available = false
	var config := ConfigFile.new()
	if config.load(campaign_save_path()) != OK:
		return
	pending_campaign_save = decode_campaign_save(config)
	save_available = not pending_campaign_save.is_empty()


func save_campaign_checkpoint(checkpoint_state: String) -> void:
	if in_serbia():
		checkpoint_state = {"playing":"sr_playing","pre_boss_shop":"sr_shop","pre_boss":"sr_boss"}.get(checkpoint_state,checkpoint_state)
		if state == "shop" and sr_city_shop: checkpoint_state = "sr_city_shop"
		if level == SERBIA.RESERVED: checkpoint_state = "sr_ending" if final_campaign_completed else "sr_final"
	if state == "shop" and in_macedonia() and nm_shop_mode != "": checkpoint_state = "nm_level_shop" if nm_shop_mode == "level" else "nm_city_shop"
	if in_macedonia():
		checkpoint_state = {"playing":"nm_playing","pre_boss_shop":"nm_shop","pre_boss":"nm_boss"}.get(checkpoint_state,checkpoint_state)
	# Checkpoints are written at mission starts, city selection and shops.
	# DEBUG sessions are never saved or submitted to High Scores.
	if campaign_loading or debug_run or debug_session_active() or (not checkpoint_state in ["sr_final","sr_ending","sr_map","sr_travel","sr_playing","sr_shop","sr_boss","sr_city_shop","sr_reserved"] and not checkpoint_state in ["nm_orb_return","nm_return","nm_hq","nm_map","nm_travel","nm_playing","nm_shop","nm_boss","nm_complete","nm_level_shop","nm_city_shop"] and not checkpoint_state in ["city_select", "playing", "shop", "pre_boss_shop", "pre_boss", "hq_flight", "hq_dialogue", "brimstone_briefing", "brimstone_complete", "brimstone_trial", "montenegro_travel", "podgorica_intro", "survival_retry_shop"]):
		return
	var config := ConfigFile.new()
	config.set_value("campaign", "version", CAMPAIGN_SAVE_VERSION)
	config.set_value("campaign", "checkpoint", checkpoint_state)
	config.set_value("campaign", "level", level)
	# Keep zero lives on the Game Over screen; its resumable preparation starts
	# with the same minimum three lives as the established Podgorica retry.
	config.set_value("campaign", "lives", maxi(lives, 3) if checkpoint_state in ["survival_retry_shop","brimstone_trial"] or (checkpoint_state in ["nm_playing","sr_playing","sr_final"] and lives <= 0) else lives)
	config.set_value("campaign", "score", score)
	config.set_value("campaign", "scrap", scrap)
	config.set_value("campaign", "damage_level", damage_level)
	config.set_value("campaign", "rate_level", rate_level)
	config.set_value("campaign", "speed_level", speed_level)
	config.set_value("campaign", "extra_bullet_level", extra_bullet_level)
	config.set_value("campaign", "ability_level", ability_level)
	config.set_value("campaign", "arc_lightning_owned", arc_lightning_owned)
	config.set_value("campaign", "plasma_cannon_active", plasma_cannon_active)
	config.set_value("campaign", "collected_orb_mask", collected_orb_mask)
	config.set_value("campaign", "campaign_orbs_found_mask", campaign_orbs_found_mask)
	config.set_value("campaign", "white_orb_collected", white_orb_collected)
	config.set_value("campaign", "total_kills", total_kills)
	config.set_value("campaign", "city_route", city_route)
	config.set_value("campaign","city_blocks_completed",city_blocks_completed)
	config.set_value("campaign", "bosnia_white_orb_secured", bosnia_white_orb_secured)
	config.set_value("campaign", "brimstone_unlocked", brimstone_unlocked)
	config.set_value("campaign", "brimstone_active", false) # Legacy weapon is retired.
	config.set_value("campaign", "brimstone_level", brimstone_level)
	config.set_value("campaign", "brimstone_charge", brimstone_charge)
	config.set_value("campaign", "brimstone_trial_shop", checkpoint_state == "brimstone_trial" and (state == "shop" or lives <= 0))
	config.set_value("campaign", "survival_retry_grant_used", survival_retry_grant_used)
	config.set_value("campaign","macedonia_white_orb_secured",macedonia_white_orb_secured)
	config.set_value("campaign","macedonia_white_orb_delivered",macedonia_white_orb_delivered)
	config.set_value("campaign","final_campaign_completed",final_campaign_completed)
	config.set_value("campaign","final_high_score_submitted",final_high_score_submitted)
	MAC_FLOW.save_fields(self,config)
	SR_FLOW.save_fields(self,config)
	if decode_campaign_save(config).is_empty():
		push_warning("Refused inconsistent campaign checkpoint; existing save preserved: "+checkpoint_state)
		return
	var save_result := config.save(campaign_save_path())
	if save_result != OK:
		push_warning("Could not save campaign checkpoint: %d" % save_result)
	else:
		read_campaign_save()


func erase_campaign_save() -> void:
	if debug_run or debug_session_active(): return
	if FileAccess.file_exists(campaign_save_path()):
		var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign_save_path()))
		if error != OK:
			push_warning("Could not remove old campaign save: %d" % error)
	read_campaign_save()


func continue_campaign() -> void:
	read_campaign_save()
	if not save_available:
		return
	campaign_loading = true
	var data: Dictionary = pending_campaign_save
	level = clampi(int(data["level"]), 1, MAX_LEVEL)
	lives = maxi(1, int(data["lives"]))
	score = maxi(0, int(data["score"]))
	scrap = maxi(0, int(data["scrap"]))
	damage_level = clampi(int(data["damage_level"]), 0, 6)
	rate_level = clampi(int(data["rate_level"]), 0, 4)
	speed_level = clampi(int(data["speed_level"]), 0, 4)
	extra_bullet_level = clampi(int(data.get("extra_bullet_level", 0)), 0, EXTRA_BULLET_MAX_LEVEL)
	ability_level = clampi(int(data["ability_level"]), 1, 3)
	ability_time = 0.0
	ability_cooldown = 0.0
	arc_lightning_owned = bool(data.get("arc_lightning_owned", false))
	plasma_cannon_active = bool(data.get("plasma_cannon_active", false))
	brimstone_unlocked = bool(data.get("brimstone_unlocked", false))
	brimstone_level = int(data.get("brimstone_level", 0))
	brimstone_charge = int(data.get("brimstone_charge",0))
	macedonia_white_orb_secured = bool(data.get("macedonia_white_orb_secured",false))
	macedonia_white_orb_delivered = bool(data.get("macedonia_white_orb_delivered",false))
	final_campaign_completed = bool(data.get("final_campaign_completed",false))
	final_high_score_submitted = bool(data.get("final_high_score_submitted",false))
	finale.clear()
	MAC_FLOW.load_fields(self,data)
	SR_FLOW.load_fields(self,data)
	survival_retry_grant_used = bool(data.get("survival_retry_grant_used", false))
	load_brimstone_unlock()
	reset_brimstone_skill()
	bosnia_white_orb_secured = bool(data.get("bosnia_white_orb_secured", false))
	arc_lightning_cooldown = 0.0
	arc_lightning_effects.clear()
	collected_orb_mask = int(data["collected_orb_mask"])
	campaign_orbs_found_mask = int(data.get("campaign_orbs_found_mask", 0))
	white_orb_collected = bool(data["white_orb_collected"])
	total_kills = maxi(0, int(data["total_kills"]))
	city_route.clear()
	for city_index in data["city_route"]:
		city_route.append(int(city_index))
	city_blocks_completed = int(data.city_blocks_completed)
	city_boss_defeated_level = 0
	debug_run = false
	game_paused = false
	ship_status_open = false
	debug_level_menu = false
	debug_weapon_menu = false
	god_mode = false
	awaiting_score_name = false
	drops.clear()
	active_multipliers.clear()
	destruction_effects.clear()
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	boss.clear()
	boss_active = false
	reset_player_spawn_position()
	var checkpoint := String(data["checkpoint"])
	if checkpoint.begins_with("sr_"):
		SR_FLOW.restore(self,checkpoint)
	elif checkpoint.begins_with("nm_"):
		MAC_FLOW.restore(self,checkpoint,data)
	elif checkpoint == "survival_retry_shop":
		open_survival_retry_shop()
	elif checkpoint == "pre_boss_shop":
		open_pre_boss_shop()
	elif checkpoint == "pre_boss":
		start_level(true)
	elif checkpoint == "hq_flight":
		begin_hq_sequence()
	elif checkpoint == "hq_dialogue":
		state = "hq_dialogue"
		hq_dialogue_index = 0
		hq_elapsed = 0.0
	elif checkpoint in ["brimstone_briefing", "montenegro_travel"]:
		begin_montenegro_travel(true)
	elif checkpoint == "podgorica_intro":
		begin_podgorica_intro(true)
	elif checkpoint == "brimstone_trial":
		if data["brimstone_trial_shop"]: brimstone_charge = 0
		start_level(false,false,true)
		# Legacy failed-trial saves now rejoin the normal zero-progress retry Shop.
		if not data["brimstone_trial_shop"]: COMBAT_PROGRESS.begin_trial(self)
	elif checkpoint == "brimstone_complete":
		state = "brimstone_complete"
		brimstone_completion_time = 0.0
		level_time = BRIMSTONE.DURATION
		survival_complete = true
		reset_brimstone_skill()
	elif checkpoint == "shop":
		# Legacy save from releases where the shop was AFTER the guardian.
		state = "shop"
		pre_boss_shop = false
	elif checkpoint == "city_select":
		show_city_map()
	else:
		# A saved in-progress level restarts at its beginning, never mid-wave.
		enter_level()
	campaign_loading = false
	queue_redraw()


func city_selectable(city_index: int) -> bool:
	return CITY_PROGRESS.selectable(self,city_index)


func show_mission_briefing(city_index: int) -> void:
	if not city_selectable(city_index):
		return
	selected_city = city_index
	briefing_city_index = city_index
	state = "mission_briefing"
	queue_redraw()


func start_city_flight(city_index: int) -> void:
	if not city_selectable(city_index):
		return
	selected_city = city_index
	city_route.append(city_index)
	city_flight_time = 0.0
	state = "city_flight"
	game_paused = false
	ship_status_open = false
	queue_redraw()


func show_city_map() -> void:
	if not CITY_PROGRESS.map_ready(self):
		campaign_progress_notice = "City selection requires the active city's miniboss victory."
		return
	level = city_blocks_completed*5+1
	waves_spawned = 0
	level_time = 0
	pre_boss_shop = false
	state = "city_select"
	for city_index in range(CITY_NAMES.size()):
		if city_selectable(city_index):
			selected_city = city_index
			break
	save_campaign_checkpoint("city_select")
	queue_redraw()


func begin_story_intro(replay: bool = false) -> void:
	if is_instance_valid(story_intro_view): return
	story_intro_replay = replay
	state = "cinematic_intro"
	story_intro_layer = CanvasLayer.new()
	story_intro_layer.layer = 90
	add_child(story_intro_layer)
	story_intro_view = STORY_INTRO.instantiate()
	story_intro_view.music_enabled = music_enabled
	story_intro_view.music_volume = music_volume
	story_intro_view.sfx_volume = sfx_volume
	story_intro_view.finished.connect(_on_story_intro_finished)
	story_intro_layer.add_child(story_intro_view)
	# Track F even on the menu: synthetic/early OS input may precede Input polling.
	story_intro_view.skip_armed = not story_intro_f_down and not Input.is_physical_key_pressed(KEY_F) and not Input.is_key_pressed(KEY_F)
	update_retro_music()
	queue_redraw()

func _on_story_intro_finished(_skipped: bool) -> void:
	if state != "cinematic_intro" or not is_instance_valid(story_intro_view): return
	story_intro_f_guard = story_intro_f_down or Input.is_physical_key_pressed(KEY_F) or Input.is_key_pressed(KEY_F)
	story_intro_view.stop_audio()
	story_intro_layer.queue_free()
	story_intro_view = null
	story_intro_layer = null
	if story_intro_replay:
		# No campaign reset, persistence, or Continue decoding on replay.
		state = "main_menu"
	else:
		start_new_campaign()
	update_retro_music()
	queue_redraw()

func request_new_campaign() -> void:
	# Recheck the file at activation time, including invalid/unreadable saves.
	# Cancel only changes the menu state; it never writes or deletes progress.
	read_campaign_save()
	if FileAccess.file_exists(campaign_save_path()):
		state = "menu_confirm_new"
	else:
		begin_story_intro()


func start_new_campaign() -> void:
	city_blocks_completed = 0
	city_boss_defeated_level = 0
	campaign_progress_notice = ""
	brimstone_charge = 0
	brimstone_trial_pending = false
	brimstone_trial_stage = 0
	MAC_FLOW.reset(self)
	SR_FLOW.reset(self)
	scenery_time = 0.0
	scenery_profile = Vector2i(-1,0)
	scenery_previous = Vector2i(-1,0)
	scenery_blend = 1.0
	survival_retry_grant_used = false
	persist_brimstone_unlock()
	brimstone_unlocked = false
	brimstone_level = 0
	reset_brimstone_skill()
	survival_complete = false
	brimstone_impacts.clear()
	load_brimstone_unlock()
	# The fresh city-map checkpoint replaces the old campaign only after confirmation.
	# Do not delete the previous file before attempting to write its replacement.
	campaign_loading = false
	god_mode = false
	lives = 3
	score = 0
	scrap = 0
	total_kills = 0
	single_shot_kills_since_drop = 0
	active_multipliers.clear()
	debug_run = false
	city_route.clear()
	selected_city = 0
	briefing_city_index = 0
	city_flight_time = 0.0
	collected_orb_mask = 0
	campaign_orbs_found_mask = 0
	victory_show_scores = false
	white_orb_collected = false
	bosnia_white_orb_secured = false
	macedonia_white_orb_secured = false
	macedonia_white_orb_delivered = false
	final_campaign_completed = false
	final_high_score_submitted = false
	finale.clear()
	final_dialogue_stage = 0
	final_dialogue_time = 0.0
	drops.clear()
	bonus_popups.clear()
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	explosions.clear()
	destruction_effects.clear()
	armor_fragments.clear()
	coral_armor_sparks.clear()
	coral_energy_flashes.clear()
	boss.clear()
	boss_active = false
	level = 1
	reset_player_spawn_position()
	damage_level = 0
	rate_level = 0
	speed_level = 0
	extra_bullet_level = 0
	ability_level = 1
	arc_lightning_owned = false
	plasma_cannon_active = false
	arc_lightning_cooldown = 0.0
	arc_lightning_effects.clear()
	plasma_shot_sequence = 0
	ability_time = 0.0
	ability_cooldown = 0.0
	game_paused = false
	ship_status_open = false
	debug_level_menu = false
	debug_weapon_menu = false
	debug_selected_level = 1
	debug_weapon_selection = 0
	pause_screen = "menu"
	pause_menu_selection = 0
	pause_confirm_yes = false
	pre_boss_shop = false
	pre_boss_shop_wait_time = 0.0
	shop_arrival_elapsed = 0.0
	departure_destination = "shop"
	hq_elapsed = 0.0
	hq_dialogue_index = 0
	level_transition_time = 0.0
	level_time = 0.0
	kills = 0
	target_kills = 0
	waves_spawned = 0
	wave_path_ids.clear()
	boss_pending = false
	boss_reward_time = 0.0
	boss_intro_time = 0.0
	boss_fire_clock = 0.0
	boss_phase = 1
	boss_shields = 2
	boss_shield_hp = 0.0
	boss_shield_max_hp = 0.0
	boss_shield_round = 1
	boss_attack_index = 0
	boss_warning_time = 0.0
	boss_warning_x = W * 0.5
	spin_countdown = 0.0
	spin_rotation = 0.0
	storm_warning_time = 0.0
	storm_pulses_remaining = 0
	storm_pulse_time = 0.0
	storm_safe_lane = 4
	storm_pending = false
	drowned_wave_warning = 0.0
	drowned_waves_remaining = 0
	drowned_wave_clock = 0.0
	invulnerable = 0.0
	fire_clock = 0.0
	fire_held = false
	enemy_fire_clock = 1.0
	spawn_clock = 0.0
	drift = 1.0
	awaiting_score_name = false
	new_personal_record = false
	player_x = W * 0.5
	if score_name_field != null:
		score_name_field.hide()
		score_name_field.release_focus()
	show_city_map()


func cycle_city(direction: int) -> void:
	for offset in range(1, CITY_NAMES.size() + 1):
		var next_city := posmod(selected_city + direction * offset, CITY_NAMES.size())
		if city_selectable(next_city):
			selected_city = next_city
			break


func _unhandled_input(event: InputEvent) -> void:
	var old_state := state
	if SR_FLOW.mouse_input(self,event) or MAC_FLOW.mouse_input(self,event):
		play_arcade_sfx("menu_accept" if state != old_state else "denied")
		if is_inside_tree(): get_viewport().set_input_as_handled()
		return
	if state != "city_select" or debug_level_menu or debug_weapon_menu:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for city_index in range(CITY_POINTS.size()):
			if city_selectable(city_index) and event.position.distance_to(CITY_POINTS[city_index]) <= 34.0:
				show_mission_briefing(city_index)
				play_arcade_sfx("menu_accept")
				get_viewport().set_input_as_handled()
				break


func draw_balkan_relief(show_labels: bool = true, hq_labels: bool = true, marker_zoom: float = 1.0) -> void:
	GEOGRAPHY.draw_map(self,show_labels)
	if GEOGRAPHY.has_hq_position():
		GEOGRAPHY.draw_hq_marker(self,marker_zoom,show_labels and hq_labels)


func draw_legacy_hq_relief(show_labels: bool = true) -> void:
	# Original illustrative relief, not precision elevation or administrative GIS.
	draw_rect(Rect2(0, 0, W, H), Color(0.026, 0.09, 0.17))
	for wave in range(17):
		var water_line := PackedVector2Array()
		for step in range(13):
			water_line.append(Vector2(17.0 + float(step) * 24.0, 210.0 + float(wave) * 37.0 + sin(float(step) * 0.7 + float(wave)) * 5.0))
		draw_polyline(water_line, Color(0.16, 0.35, 0.49, 0.34), 1.1, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(255, 179), Vector2(398, 180), Vector2(537, 219),
		Vector2(662, 280), Vector2(682, 417), Vector2(639, 548),
		Vector2(585, 671), Vector2(545, 804), Vector2(495, 785),
		Vector2(458, 698), Vector2(387, 621), Vector2(328, 585),
		Vector2(288, 518), Vector2(265, 451), Vector2(229, 371),
		Vector2(254, 316), Vector2(246, 240)]), Color(0.29, 0.42, 0.29))
	draw_colored_polygon(PackedVector2Array([
		Vector2(269, 236), Vector2(459, 216), Vector2(594, 296),
		Vector2(531, 371), Vector2(356, 347)]), Color(0.44, 0.54, 0.34))
	draw_colored_polygon(PackedVector2Array([
		Vector2(287, 401), Vector2(360, 376), Vector2(441, 444),
		Vector2(540, 600), Vector2(531, 719), Vector2(474, 675),
		Vector2(398, 570), Vector2(311, 519)]), Color(0.54, 0.48, 0.32))
	for ridge in range(7):
		var shift := float(ridge) * 13.0
		draw_polyline(PackedVector2Array([
			Vector2(294.0 + shift, 393.0 + shift),
			Vector2(345.0 + shift, 439.0 + shift),
			Vector2(399.0 + shift, 497.0 + shift),
			Vector2(460.0 + shift, 574.0 + shift)]), Color(0.85, 0.78, 0.55, 0.42), 1.6, true)
	for island in [Vector2(210, 404), Vector2(222, 474), Vector2(246, 533), Vector2(259, 578)]:
		draw_circle(island, 7.0, Color(0.60, 0.61, 0.42))
	draw_polyline(PackedVector2Array([Vector2(316, 314), Vector2(398, 335), Vector2(493, 371), Vector2(574, 386)]), Color(0.31, 0.68, 0.84), 2.5, true)
	if show_labels:
		text_at("ADRIATIC SEA", 42, 628, 18, Color(0.52, 0.76, 0.9))
		text_at("DINARIC ALPS", 400, 540, 17, Color(0.95, 0.87, 0.67))
		text_at("BALKAN PENINSULA", 422, 754, 17, Color(0.9, 0.94, 0.83))
	if city_route.is_empty():
		draw_circle(CAMPAIGN_BASE, 9.0, Color(0.43, 1.0, 0.68))
		text_at("INLAND AIRBASE", 505, 635, 14, Color(0.63, 1.0, 0.78))


func draw_city_map() -> void:
	if city_route.size() >= 5:
		draw_bosnia_relief()
	else:
		draw_balkan_relief()
	draw_rect(Rect2(18, 27, 684, 145), Color(0.025, 0.065, 0.14, 0.94))
	text_at("ADRIATIC UPRISING", 127, 77, 35, Color(0.95, 0.97, 1.0))
	text_at("BOSNIA & HERZEGOVINA - LIBERATION" if city_route.size() >= 5 else "SELECT THE NEXT CITY TO LIBERATE", 92, 118, 22, Color(0.65, 0.95, 1.0))
	text_at("LIBERATED: %d/5" % (city_blocks_completed-5 if city_blocks_completed >= 5 else city_blocks_completed), 277, 153, 17, Color(0.9, 0.82, 0.56))
	# Both regions now share one projection; cross-border routes stay aligned.
	if not city_route.is_empty():
		var origin_city: Vector2 = CITY_POINTS[city_route[city_route.size() - 1]]
		draw_arc(origin_city, 19.0, 0.0, TAU, 28, Color(0.41, 0.94, 1.0), 2.0)
		text_at("LAST POSITION", origin_city.x + 22.0, origin_city.y + 29.0, 13, Color(0.60, 0.93, 1.0))
	for city_index in range(CITY_NAMES.size()):
		# Show ONLY the currently selectable region's cities.
		if city_route.size() < 5 and city_index >= 5:
			continue
		if city_route.size() >= 5 and city_index < 5:
			continue
		# Both regional capitals are locked until four local cities are free.
		var point: Vector2 = CITY_POINTS[city_index]
		var finished := city_route.slice(0,city_blocks_completed).has(city_index)
		var locked := (city_index == 4 and city_blocks_completed < 4) or (city_index == 7 and city_blocks_completed >= 5 and city_blocks_completed < 9)
		var chosen := city_selectable(city_index) and selected_city == city_index
		var tint := Color(.38,.46,.56) if locked else (Color(0.38, 1.0, 0.61) if finished else Color(1.0, 0.83, 0.32))
		draw_circle(point, 11.0, tint)
		draw_arc(point, 21.0 if chosen else 15.0, 0.0, TAU, 28, Color(0.44, 0.91, 1.0) if chosen else tint, 3.0)
		var label_offset: Vector2 = [Vector2(-92,-15),Vector2(-100,-15),Vector2(-80,25),Vector2(18,-13),Vector2(-30,-24),Vector2(-93,0),Vector2(-80,22),Vector2(18,18),Vector2(-125,-16),Vector2(18,-13)][city_index]
		var label := String(CITY_NAMES[city_index]) + (" [LOCKED]" if locked else (" [FREE]" if finished else ""))
		if label_offset.x <= -60:
			label_offset.x = maxf(20.0-point.x,-18.0-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)
		text_at(label,point.x+label_offset.x,point.y+label_offset.y,17,tint)
	if city_route.size() == 4 or city_route.size() == 9:
		draw_rect(Rect2(64, 777, 592, 66), Color(0.20, 0.08, 0.20, 0.94))
		text_at("TIME TO FREE THE ZONE", 134, 819, 31, Color(1.0, 0.80, 0.41))
	else:
		text_at("CLICK CITY / LEFT-RIGHT TO CHOOSE / ENTER TO FLY", 42, 828, 19, Color(0.94, 0.96, 1.0))
	text_at("6-SECOND FLIGHT TO SELECTED CITY", 160, 873, 18, Color(0.7, 0.88, 1.0))


func draw_mostar_background() -> void:
	BOSNIA_ART.background(self,"MOSTAR")


func update_neum_background(delta: float) -> void:
	neum_water_scroll = fposmod(neum_water_scroll + BG_SPEED_FAR * delta, NEUM_WATER_PERIOD)
	neum_coast_scroll = fposmod(neum_coast_scroll + BG_SPEED_MID * delta, NEUM_COAST_PERIOD)
	neum_boat_scroll = fposmod(neum_boat_scroll + BG_SPEED_NEAR * delta, NEUM_BOAT_PERIOD)


func draw_neum_background() -> void:
	BOSNIA_ART.background(self,"NEUM")


# Banja Luka independent repeating visual layers.
const BANJA_TILE_SPACING := 320.0
const BANJA_TILE_COUNT := 6
const BANJA_TILE_PERIOD := BANJA_TILE_SPACING * BANJA_TILE_COUNT
var banja_river_scroll := 0.0
var banja_fort_scroll := 0.0
var banja_trees_scroll := 0.0

# Tuzla independent parallax loops: salt lakes, old town and industrial skyline.
const TUZLA_TILE_SPACING := 300.0
const TUZLA_TILE_COUNT := 6
const TUZLA_TILE_PERIOD := TUZLA_TILE_SPACING * TUZLA_TILE_COUNT
var tuzla_lake_scroll := 0.0
var tuzla_town_scroll := 0.0
var tuzla_industry_scroll := 0.0


func update_tuzla_background(delta: float) -> void:
	tuzla_lake_scroll = fposmod(tuzla_lake_scroll + BG_SPEED_MID * delta, TUZLA_TILE_PERIOD)
	tuzla_town_scroll = fposmod(tuzla_town_scroll + BG_SPEED_NEAR * delta, TUZLA_TILE_PERIOD)
	tuzla_industry_scroll = fposmod(tuzla_industry_scroll + BG_SPEED_FAR * delta, TUZLA_TILE_PERIOD)


func draw_tuzla_background() -> void:
	BOSNIA_ART.background(self,"TUZLA")


func update_banja_luka_background(delta: float) -> void:
	banja_river_scroll = fposmod(banja_river_scroll + BG_SPEED_MID * delta, BANJA_TILE_PERIOD)
	banja_fort_scroll = fposmod(banja_fort_scroll + BG_SPEED_FAR * delta, BANJA_TILE_PERIOD)
	banja_trees_scroll = fposmod(banja_trees_scroll + BG_SPEED_NEAR * delta, BANJA_TILE_PERIOD)


func draw_banja_luka_background() -> void:
	BOSNIA_ART.background(self,"BANJA LUKA")


func update_sarajevo_background(delta: float) -> void:
	sarajevo_roof_scroll = fposmod(sarajevo_roof_scroll + BG_SPEED_FAR * delta, SARAJEVO_TILE_PERIOD)
	sarajevo_river_scroll = fposmod(sarajevo_river_scroll + BG_SPEED_MID * delta, SARAJEVO_TILE_PERIOD)
	sarajevo_tram_scroll = fposmod(sarajevo_tram_scroll + BG_SPEED_NEAR * delta, SARAJEVO_TILE_PERIOD)


func draw_sarajevo_background() -> void:
	BOSNIA_ART.background(self,"SARAJEVO")


func draw_bosnia_stage_background() -> void:
	# New forest/river environment for the Bosnia region, independent of Croatia.
	draw_rect(Rect2(0, 0, W, H), Color(0.025, 0.10, 0.15))
	for i in range(12):
		var y: float = fposmod(float(i)*105.0 + bg_scroll_far, 1260.0) - 150.0
		draw_rect(Rect2(0, y, W, 17), Color(0.11,0.31,0.35,0.28))
	for i in range(7):
		var y: float = fposmod(float(i)*175.0 + bg_scroll_mid, 1225.0) - 185.0
		var points := PackedVector2Array([Vector2(0,y+60),Vector2(160,y-8),Vector2(330,y+40),Vector2(510,y-15),Vector2(720,y+65)])
		draw_polyline(points, Color(0.19,0.38,0.31,0.51), 18, true)
	var river_x: float = 355.0 + sin(scenery_time*0.23)*48.0
	draw_line(Vector2(river_x,0), Vector2(river_x+65,H),Color(0.18,0.53,0.63,0.23),85,true)


func draw_bosnia_relief() -> void:
	draw_balkan_relief()


func draw_mission_briefing() -> void:
	# A short story briefing before the existing 6-second flight.
	# Nothing is committed to the campaign route until the player confirms deployment.
	if briefing_city_index >= 5:
		draw_bosnia_relief()
	else:
		draw_balkan_relief()
	draw_rect(Rect2(33.0, 55.0, 654.0, 838.0), Color(0.025, 0.07, 0.14, 0.96))
	draw_rect(Rect2(33.0, 55.0, 654.0, 6.0), Color(0.33, 0.84, 1.0))
	text_at("MISSION BRIEFING", 171, 117, 36, Color(0.57, 0.94, 1.0))
	var city := String(CITY_NAMES[briefing_city_index])
	var city_title_width := font.get_string_size(city, HORIZONTAL_ALIGNMENT_LEFT, -1, 49).x
	text_at(city, (W - city_title_width) * 0.5, 191, 49, Color(1.0, 0.92, 0.66))
	var descriptions := [
		["ADRIATIC APPROACH", "Hostile sea creatures control the Zadar coast.", "Clear the airspace and protect the evacuation route.", "Destroy the lieutenant guarding the final sector."],
		["HARBOR BLOCKADE", "Invaders have occupied Rijeka's industrial port.", "Break their formations above the docks.", "Eliminate the guardian to restore port access."],
		["COASTAL RESISTANCE", "Split's waterfront is under enemy occupation.", "Push through the attacking formations.", "Defeat the guardian and secure the coastline."],
		["DRAVA DEFENSE", "Enemy forces are approaching Osijek along the Drava.", "Keep the bridges and river corridor clear.", "Defeat the guardian and free the city."],
		["FINAL OPERATION", "The Zone Guardian awaits above Zagreb.", "Its shields are reinforced and the Adriatic Storm", "can only be survived by finding a gap or using R shield."]
	]
	if briefing_city_index >= 5:
		descriptions.append_array([
			["SUN BRIDGE", "Atlantean Lancers have crossed the river.", "Intercept the first assault over Mostar.", "Defeat the guardian to liberate the city."],
			["COASTAL GATE", "Coral Colossi block the southern route.", "Break through the armored formations.", "Secure the Neum harbor."],
			["DROWNED KING", "The final regional guardian awaits in Sarajevo.", "His army holds the last stronghold.", "Defeat the King and free Bosnia."],
			["RIVER GUARD", "Enemy formations surround Banja Luka.", "Protect the evacuation corridor.", "Break the guardian's shield."],
			["LOST ORACLE", "The Siren cult gathers above Tuzla.", "Avoid their energy volleys.", "Disrupt the Atlantean command."]
		])
	var mission: Array = descriptions[briefing_city_index]
	text_at(String(mission[0]), 100, 271, 26, Color(0.62, 0.94, 1.0))
	draw_line(Vector2(100.0, 286.0), Vector2(620.0, 286.0), Color(0.28, 0.70, 0.88, 0.6), 2.0)
	for line_index in range(3):
		text_at(String(mission[line_index + 1]), 77, 352 + line_index * 48, 18, Color(0.91, 0.96, 1.0))
	draw_rect(Rect2(79, 527, 562, 170), Color(0.06, 0.14, 0.25, 0.97))
	text_at("MISSION OBJECTIVES", 215, 569, 25, Color(1.0, 0.86, 0.49))
	if briefing_city_index == 4 or briefing_city_index == 7:
		text_at("- Defeat the final Zone Guardian", 109, 615, 21)
		text_at("- Secure the area after the battle", 109, 654, 21)
	else:
		text_at("- Survive 5 levels in this city", 109, 615, 21)
		text_at("- Defeat the lieutenant and collect its orb", 109, 654, 20)
	draw_rect(Rect2(109, 751, 502, 65), Color(0.15, 0.46, 0.73, 0.95))
	text_at("ENTER - DEPLOY", 259, 795, 26, Color.WHITE)
	text_at("ESC - RETURN TO MAP", 226, 854, 19, Color(0.65, 0.87, 1.0))


func campaign_city_departure() -> Vector2:
	# Both regional first deployments leave the HQ visited by the story.
	if city_route.size() >= 2 and city_route.size() != 6:
		return CITY_POINTS[city_route[city_route.size()-2]]
	return GEOGRAPHY.hq_position()

func draw_city_flight() -> void:
	if selected_city >= 5:
		draw_bosnia_relief()
	else:
		draw_balkan_relief()
	var destination: Vector2 = CITY_POINTS[selected_city]
	var fraction := clampf(city_flight_time / CITY_FLIGHT_SECONDS, 0.0, 1.0)
	var eased := fraction * fraction * (3.0 - 2.0 * fraction)
	var departure := campaign_city_departure()
	if not departure.is_finite():
		# Preserve the existing departure rather than invent a geographic base.
		draw_legacy_hq_relief()
		departure = CAMPAIGN_BASE
		destination = LEGACY_CITY_POINTS[selected_city]
		text_at("SCHEMATIC FLIGHT - HQ COORDINATES UNDEFINED",65,900,17,Color(1.0,0.78,0.48))
	var ship_pos := departure.lerp(destination, eased)
	draw_line(departure, destination, Color(0.60, 0.90, 1.0, 0.6), 3.0, true)
	draw_circle(departure, 9.0, Color(0.43, 1.0, 0.68))
	draw_circle(destination, 15.0, Color(1.0, 0.78, 0.3))
	draw_set_transform(ship_pos,(destination-departure).angle()+PI/2.0)
	draw_player_ship_25d(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(38, 35, 644, 93), Color(0.02, 0.07, 0.15, 0.95))
	text_at("FLYING TO " + String(CITY_NAMES[selected_city]), 119, 96, 35, Color(0.90, 0.96, 1.0))


func draw_menu_background() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.015, 0.05, 0.11))
	for star in stars:
		var offset := fposmod(star.y + menu_anim_time * 10.0 + star.x * 0.02, H)
		draw_circle(Vector2(star.x, offset), 1.5, Color(0.48, 0.72, 1.0, 0.58))
	for stripe in range(7):
		var y := 126.0 + float(stripe) * 118.0 + sin(menu_anim_time * 0.7 + float(stripe)) * 10.0
		draw_rect(Rect2(0.0, y, W, 38.0), Color(0.08, 0.18, 0.30, 0.17))


func draw_main_menu() -> void:
	draw_menu_background()
	draw_set_transform(Vector2((W-BASE_W)*0.5,0))
	var title_glow := 0.76 + 0.24 * sin(menu_anim_time * 2.1)
	draw_rect(Rect2(70, 86, 580, 210), Color(0.03, 0.08, 0.17, 0.92))
	draw_rect(Rect2(70, 86, 580, 6), Color(0.23, 0.84, 1.0))
	text_at("ADRIATIC", 168, 164, 48, Color(0.55, 0.93, 1.0, title_glow))
	text_at("UPRISING", 170, 221, 50, Color(0.95, 0.98, 1.0))
	text_at("RETRO BALKAN ARCADE CAMPAIGN", 166, 264, 20, Color(0.72, 0.9, 1.0))
	var demo_ship := Vector2(565.0 + sin(menu_anim_time * 0.7) * 14.0, 165.0 + cos(menu_anim_time * 1.3) * 8.0)
	draw_player_ship_25d(demo_ship)
	for item_index in range(MENU_ITEMS.size()):
		var top := 348.0 + float(item_index) * 70.0
		var active := item_index == main_menu_selection
		var disabled := item_index == 0 and not save_available
		draw_rect(Rect2(182.0, top, 356.0, 58.0), Color(0.16, 0.44, 0.71, 0.95) if active and not disabled else Color(0.07, 0.13, 0.24, 0.94))
		if active:
			draw_rect(Rect2(176.0, top - 5.0, 368.0, 68.0), Color(0.27, 0.86, 1.0, 0.18))
		var label: String = "CONTINUE (NO SAVE)" if disabled else String(MENU_ITEMS[item_index])
		text_at(label, 215.0, top + 37.0, 26, Color(0.45, 0.52, 0.62) if disabled else (Color.WHITE if active else Color(0.75, 0.88, 1.0)))
	var progress_text: String = "SAVED: LEVEL %d   |   %d CITIES REACHED" % [int(pending_campaign_save["level"]), pending_campaign_save["city_route"].size()] if save_available else "NEW GAME: START FROM THE BALKAN WAR MAP"
	text_at(progress_text, 110, 828, 18, Color(0.72, 0.92, 0.78))
	if not campaign_progress_notice.is_empty(): text_at(campaign_progress_notice,35,934,13,Color(1,.76,.40))
	text_at("UP/DOWN - CHOOSE    ENTER - CONFIRM", 153, 865, 20, Color(0.90, 0.96, 1.0))
	text_at("M / [ ] / , .  AUDIO CONTROLS", 208, 903, 16, Color(0.70, 0.85, 0.98))
	draw_set_transform(Vector2.ZERO)


func draw_new_game_confirmation() -> void:
	draw_main_menu()
	draw_set_transform(Vector2((W-BASE_W)*0.5,0))
	draw_rect(Rect2(80.0, 300.0, 560.0, 280.0), Color(0.035, 0.085, 0.16, 0.98))
	draw_rect(Rect2(80.0, 300.0, 560.0, 6.0), Color(1.0, 0.68, 0.28))
	text_at("START A NEW CAMPAIGN?", 132, 365, 28, Color(1.0, 0.88, 0.62))
	text_at("Your existing campaign save will be replaced.", 103, 411, 18, Color(0.88, 0.94, 1.0))
	text_at("ENTER - CONFIRM", 206, 477, 24, Color(0.55, 1.0, 0.7))
	text_at("ESC - CANCEL", 235, 525, 22, Color(0.65, 0.86, 1.0))
	draw_set_transform(Vector2.ZERO)


func draw_options_menu(in_game: bool = false) -> void:
	draw_menu_background()
	var left := (W-592.0)*0.5
	draw_rect(Rect2(left, 32, 592, 900), Color(0.04, 0.09, 0.18, 0.96))
	draw_rect(Rect2(left, 42, 592, 6), Color(0.29, 0.86, 1.0))
	text_at("OPTIONS", left+204, 98, 38, Color(0.93, 0.98, 1.0))
	var current_size := video_pending_size
	var mode_labels := ["WINDOWED", "BORDERLESS FULLSCREEN", "FULLSCREEN"]
	var resolution_label := "%d x %d" % [current_size.x,current_size.y]
	if preset_index_for_size(current_size) < 0: resolution_label = "CUSTOM - " + resolution_label
	var entries := [
		"MUSIC: %s" % ("ON" if music_enabled else "OFF"),
		"MUSIC VOLUME: %d%%" % int(music_volume * 100.0),
		"SFX VOLUME: %d%%" % int(sfx_volume * 100.0),
		"PERFORMANCE HUD: %s" % ("ON" if show_performance_stats else "OFF"),
		"KEYBOARD CONTROLS",
		"DISPLAY MODE: %s" % mode_labels[video_pending_mode],
		"WINDOW RESOLUTION: %s" % resolution_label,
		"APPLY VIDEO SETTINGS",
		"RESTORE VIDEO DEFAULTS",
		"ITEM GUIDE",
		"BACK"
	]
	for item_index in range(entries.size()):
		var y := 132.0 + float(item_index) * 46.0
		var active := item_index == options_menu_selection
		draw_rect(Rect2(left+42, y, 508, 42), Color(0.15, 0.42, 0.69, 0.95) if active else Color(0.07, 0.13, 0.23, 0.95))
		text_at(entries[item_index], left+58, y + 27.0, 17, Color.WHITE if active else Color(0.78, 0.9, 1.0))
	text_at("LEFT/RIGHT CHANGES  |  ENTER APPLIES / SELECTS", left+54, 670, 15, Color(0.80, 0.93, 1.0))
	text_at("ALT+ENTER FULLSCREEN  |  ESC - %s" % ("PAUSE MENU" if in_game else "MAIN MENU"), left+99, 695, 14, Color(0.62, 0.90, 1.0))
	draw_rect(Rect2(left+40, 715, 514, 126), Color(0.05, 0.11, 0.21, 0.95))
	text_at("CONTROLS", left+220, 750, 24, Color(1.0, 0.86, 0.47))
	text_at("CUSTOMIZE YOUR KEYBOARD IN KEYBOARD CONTROLS", left+44, 784, 16, Color(0.88, 0.95, 1.0))
	text_at("RESIZE THE WINDOW WITH ITS EDGES OR CORNERS", left+73, 813, 15, Color(0.76, 0.89, 1.0))
	if DEBUG_SELECT.enabled(): text_at("F2 DEBUG  F3 FPS  O GOD MODE", left+157, 836, 15, Color(0.76, 0.88, 1.0))


# Public guide: only routine gameplay items. Story discoveries are never listed.
const ITEM_GUIDE_ROWS := [
	["SCRAP", "Collect and spend at shops before or after battles."],
	["EXTRA SPEED", "Adds one speed level, up to level 4."],
	["EXTRA BULLET", "Adds one simultaneous projectile slot, up to level 8."],
	["SINGLE / DOUBLE / TRIPLE SHOT", "Stronger pickups equip; matching Double/Triple boost fire rate."],
	["REDUNDANT WEAPON PICKUPS", "Weaker pickups or a duplicate Single convert to +25 Scrap."],
	["SCORE MULTIPLIER", "x2, x4 or x6 for 10-15s; active bonuses add together."],
	["COLORED LIFE ORBS", "Collect all four different colors to earn an extra life."],
	["MAXED UPGRADES", "A capped speed, capacity or fire-rate pickup awards 10,000 score."]
]

func draw_item_guide() -> void:
	draw_menu_background()
	var left := (W-592.0)*0.5
	draw_rect(Rect2(left, 54, 592, 852), Color(0.04, 0.09, 0.18, 0.98))
	draw_rect(Rect2(left, 54, 592, 5), Color(0.29, 0.86, 1.0))
	text_at("ITEM GUIDE", left+180, 107, 34, Color(0.91, 0.97, 1.0))
	for i in range(ITEM_GUIDE_ROWS.size()):
		var item: Array = ITEM_GUIDE_ROWS[i]
		var y := 137.0 + float(i)*85.0
		draw_rect(Rect2(left+24, y, 544, 77), Color(0.075, 0.16, 0.27))
		text_at(item[0], left+39, y+25, 19, Color(0.60, 0.91, 1.0))
		text_at(item[1], left+39, y+52, 16, Color(0.90, 0.95, 1.0))
	text_at("ESC / ENTER - BACK TO OPTIONS", left+145, 861, 17, Color(0.74, 0.91, 1.0))


func draw_high_scores_screen() -> void:
	draw_menu_background()
	draw_set_transform(Vector2((W-BASE_W)*0.5,0))
	draw_leaderboard()
	text_at("ESC / ENTER - BACK TO MAIN MENU", 180, 855, 18, Color(0.70, 0.92, 1.0))
	draw_set_transform(Vector2.ZERO)


func get_debug_selector():
	if debug_selector == null: debug_selector = DEBUG_SELECT.new(self)
	return debug_selector

func get_debug_wipe() -> Node2D:
	if not is_instance_valid(debug_wipe):
		debug_wipe = DEBUG_WIPE.new(self)
		add_child(debug_wipe)
	return debug_wipe

func debug_session_active() -> bool:
	return debug_selector != null and debug_selector.session

func jump_to_debug_level() -> void:
	get_debug_selector().launch()

func draw_debug_level_menu() -> void:
	pass # Native Control overlay owns drawing, focus and pointer navigation.


func apply_debug_weapon(choice: int) -> void:
	if choice in [5,6]:
		if nm_weapons_unlocked:
			nm_weapon = choice-4
			debug_run = true
			debug_weapon_menu = false
			if debug_session_active(): debug_selector.remember_primary()
		return
	if choice < 0 or choice > 4:
		return
	if level <= CROATIA_FINAL_LEVEL and choice >= 3:
		return # Advanced weapons unlock in Bosnia (level 26).
	# Test-only loadout; never auto-save or charge Scrap.
	# Arc Lightning is a standalone primary weapon, not an add-on.
	debug_run = true
	nm_weapon = 0
	damage_level = 0 if choice == 0 or choice >= 3 else (3 if choice == 1 else 6)
	arc_lightning_owned = choice == 3
	plasma_cannon_active = choice == 4
	if debug_session_active(): debug_selector.remember_primary()
	arc_lightning_cooldown = 0.0
	arc_lightning_effects.clear()
	player_bullets.clear()
	fire_clock = 0.0
	debug_weapon_menu = false
	queue_redraw()


func draw_debug_weapon_menu() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.0, 0.02, 0.07, 0.86))
	draw_rect(Rect2(95, 210, 530, 545), Color(0.06, 0.12, 0.24, 0.98))
	text_at("DEBUG WEAPON SELECT [F4]", 138, 273, 27, Color(0.45, 0.95, 1.0))
	var names = COMBAT_PROGRESS.PRIMARY_GRADES
	for i in range(names.size()):
		var y := 300.0 + float(i) * 50.0
		draw_rect(Rect2(130, y, 460, 46), Color(0.15, 0.44, 0.68) if i == debug_weapon_selection else Color(0.1, 0.2, 0.34))
		var locked: bool = (level <= CROATIA_FINAL_LEVEL and i in [3,4]) or (i >= 5 and not nm_weapons_unlocked)
		text_at("%d - %s%s" % [i + 1, names[i], " [LOCKED]" if locked else ""], 148, y + 30, 21, Color(0.48, 0.55, 0.62) if locked else Color.WHITE)
	text_at("UP / DOWN + ENTER  OR  KEYS 1-7", 151, 695, 18, Color(0.77, 0.92, 1.0))
	text_at("ESC / F4 CLOSE  |  FREE QA LOADOUT", 151, 729, 17, Color(0.62, 0.96, 0.77))


func enter_level() -> void:
	# User-facing entry, shared by travel, Continue, shops and F2. The low-level
	# start_level also remains the one post-intro combat initialization path.
	level_intro_requested = true
	start_level()

func start_level(resume_boss: bool = false, opening_intro: bool = false, preparing_survival_retry: bool = false) -> void:
	# Retain the shield clock on normal level changes; only a fresh retry resets it.
	if state == "gameover" or preparing_survival_retry:
		ability_time = 0.0
		ability_cooldown = 0.0
	if is_instance_valid(debug_wipe): debug_wipe.cancel()
	city_boss_defeated_level = 0
	CACHED_COMBAT_ART.prepare() # Atlases are preloaded; activation creates no resources.
	if not is_instance_valid(level_intro_view):
		level_intro_view = LEVEL_INTRO.new()
		add_child(level_intro_view)
	var wants_intro := level_intro_requested
	level_intro_requested = false
	if level == SERBIA.RESERVED:
		if final_campaign_completed: FINALE.restore_ending(self)
		else: FINALE.start(self)
		return
	if in_serbia(): sr_city_shop = false
	if in_serbia(): SR_SCENERY.prepare(SERBIA.city(level,sr_route),city_mission())
	reset_player_spawn_position()
	if in_macedonia():
		MACEDONIA.SCENERY.prepare(MACEDONIA.city(level,nm_route),city_mission())
		MACEDONIA.warm_art()
	brimstone_trial_pending = false
	brimstone_trial_stage = 0
	brimstone_trial_remaining = 0
	brimstone_completion_time = 0.0
	montenegro_travel_elapsed = 0.0
	montenegro_just_arrived = false
	podgorica_intro_stage = -1
	podgorica_intro_time = 0.0
	survival_complete = false
	survival_wave_clock = 0.0
	survival_pending_wave.clear()
	survival_pending_spec.clear()
	survival_warning = false
	survival_next_tank = 1
	survival_last_wave.clear()
	survival_postponements = 0
	survival_spawn_queue.clear()
	survival_burst_clock = 0.0
	survival_pressure_clock = 0.0
	survival_spawn_serial = 0
	survival_spawn_totals = [0,0,0,0,0,0]
	brimstone_impacts.clear()
	reset_brimstone_skill()
	if level <= CROATIA_FINAL_LEVEL:
		arc_lightning_owned = false
		plasma_cannon_active = false
	state = "playing"
	ship_status_open = false
	game_paused = false
	awaiting_score_name = false
	new_personal_record = false
	if score_name_field != null:
		score_name_field.hide()
	score_name_field.release_focus()
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	# Keep falling rewards across stages; they continue falling in the new mission.
	explosions.clear()
	destruction_effects.clear()
	coral_armor_sparks.clear()
	coral_energy_flashes.clear()
	armor_fragments.clear()
	bonus_popups.clear()
	arc_lightning_effects.clear()
	arc_lightning_cooldown = 0.0
	boss.clear()
	boss_active = false
	boss_pending = SERBIA.miniboss(level) if in_serbia() else (city_mission() == 5 if in_macedonia() else level % 5 == 0) # Guardians at 5/10/15/20/25; final shop follows the boss
	pre_boss_shop = false
	boss_intro_time = 0.0
	boss_reward_time = 0.0
	drowned_wave_warning = 0.0
	drowned_waves_remaining = 0
	drowned_wave_clock = 0.0
	final_dialogue_stage = 0
	final_dialogue_time = 0.0
	waves_spawned = 0
	wave_path_ids.clear()
	boss_phase = 1
	boss_shields = 2
	boss_shield_hp = 0.0
	boss_shield_max_hp = 0.0
	boss_shield_round = 1
	storm_warning_time = 0.0
	storm_pulses_remaining = 0
	storm_pulse_time = 0.0
	storm_pending = false
	boss_attack_index = 0
	boss_warning_time = 0.0
	boss_warning_x = W / 2.0
	spin_countdown = 0.0
	spin_rotation = 0.0
	drift = 1.0
	fire_clock = 0.0
	fire_held = false
	enemy_fire_clock = 1.1
	boss_fire_clock = 1.0
	spawn_clock = 0.0
	invulnerable = 1.0
	level_time = 0.0
	kills = 0
	if in_serbia():
		target_kills = enemies_per_wave()*2
	elif in_macedonia():
		target_kills = CAMPAIGN_DENSITY.macedonia_level_total(city_mission()) if level != MACEDONIA.LAST else 0
	elif level != BRIMSTONE.LEVEL and not is_region_boss():
		var target_multiplier := CAMPAIGN_DENSITY.BOSNIA_MULTIPLIER if in_bosnia() else CAMPAIGN_DENSITY.CROATIA_MULTIPLIER
		target_kills = CAMPAIGN_DENSITY.legacy_region_total(city_mission(),target_multiplier)
	else: target_kills = 0
	# Every entry point resets the same mission state before deciding whether
	# combat is gated by a pre-level shop. No previous mission/UI state leaks
	# into a Skopje shop (including a selector opened from Game Over).
	if in_macedonia() and MACEDONIA.city(level,nm_route) == 3 and not resume_boss and nm_shop_prepared_level != level:
		if not drops.is_empty():
			nm_shop_mode = "level"
			begin_pre_boss_shop_wait()
			save_campaign_checkpoint("nm_level_shop")
		else: MAC_FLOW.open_level_shop(self)
		return
	if level == BRIMSTONE.LEVEL:
		if preparing_survival_retry:
			state = "shop"
			save_campaign_checkpoint("brimstone_trial" if brimstone_trial_pending else "survival_retry_shop")
		elif opening_intro:
			state = "podgorica_intro"
			podgorica_intro_time = LEVEL_TITLE_SECONDS
			save_campaign_checkpoint("podgorica_intro")
		else:
			spawn_survival_wave()
			save_campaign_checkpoint("playing")
	elif resume_boss:
		# Resuming after the shop must NOT show a second shop.
		begin_boss_intro()
		save_campaign_checkpoint("pre_boss")
	elif is_region_boss():
		if level == MACEDONIA.LAST and nm_shop_prepared_level == level:
			begin_boss_intro()
			save_campaign_checkpoint("pre_boss")
			queue_redraw()
			return # The Skopje pre-level shop also satisfies the Guardian shop rule.
		# Regional guardians also have shops BEFORE combat. Give any
		# remaining rewards time to fall, then wait four clear seconds.
		begin_pre_boss_shop_wait()
		save_campaign_checkpoint("playing")
	else:
		if wants_intro: begin_level_transition(true)
		else:
			spawn_wave()
			save_campaign_checkpoint("playing")
	queue_redraw()

func begin_level_transition(entry: bool = false) -> void:
	ship_status_open = false
	# Preserve falling rewards during the silent break and level-title intro.
	state = "intermission"
	level_transition_time = LEVEL_INTRO.DURATION if entry else LEVEL_TRANSITION_SECONDS + LEVEL_TITLE_SECONDS
	waves_spawned = 0
	level_time = 0
	if not is_instance_valid(level_intro_view):
		level_intro_view = LEVEL_INTRO.new()
		add_child(level_intro_view)
	# Checkpoint the next mission before the between-level countdown.
	save_campaign_checkpoint("playing")
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	explosions.clear()
	# Let the last enemy's purely visual destruction finish during intermission.
	queue_redraw()

func spawn_wave() -> void:
	if in_serbia():
		if level < 100 and state == "playing": SR_COMBAT.spawn(self)
		return
	if state.begins_with("nm_"): return
	if in_macedonia():
		MAC_COMBAT.spawn_wave(self)
		return
	if state in ["montenegro_travel", "podgorica_intro"]:
		return
	if level == BRIMSTONE.LEVEL:
		spawn_survival_wave()
		return
	# Exactly two waves for every regular mission, preserving the stage total.
	# Each wave contains mirrored groups plus additional balanced pairs.
	waves_spawned += 1
	var path_id := randi_range(0, 3)
	# Later missions rotate entry patterns, but keep the same smooth motion.
	wave_path_ids.append(path_id)
	var wave_enemy_count := enemies_per_wave()
	var formation_size := ceili(float(wave_enemy_count) / 2.0)
	for side in range(2):
		for unit_index in range(formation_size):
			if unit_index*2+int(side) >= wave_enemy_count: continue
			var index := unit_index % 5
			var group_index := int(float(unit_index) / 5.0)
			var left := side == 0
			var is_guard := index < 2
			var kind := 1 if is_guard else (0 if index == 2 or index == 4 else 2)
			if in_bosnia():
				kind = 4 if is_guard else (3 if city_mission() <= 2 or index == 2 else 5)
			var lane := index if is_guard else (index - 2) % 2
			var formation_x := (155.0 + float(lane) * 120.0) if left else (565.0 - float(lane) * 120.0)
			var row_y := (505.0 + float(index) * 45.0) if is_guard else (250.0 + float(index - 2) * 67.0)
			# Five distinct formations for missions 6-10, with armored crabs always
			# in the lower/front rows to protect the lighter enemies.
			if level >= 6:
				match city_mission():
					1: # V wedge: mirrored guards at the tip, back-line on wings.
						formation_x = (160.0 + float(lane) * 115.0) if left else (560.0 - float(lane) * 115.0)
						row_y = (505.0 + float(lane) * 46.0) if is_guard else (280.0 + float(index - 2) * 45.0)
					2: # Tight double columns: layered defenders and rear units.
						formation_x = (205.0 + float(lane) * 58.0) if left else (515.0 - float(lane) * 58.0)
						row_y = (485.0 + float(lane) * 55.0) if is_guard else (265.0 + float(index - 2) * 65.0)
					3: # Crescent: wider rear wings and a compact red shield.
						formation_x = (170.0 + float(lane) * 130.0) if left else (550.0 - float(lane) * 130.0)
						row_y = (515.0 + float(lane) * 35.0) if is_guard else (265.0 + absf(float(index - 3)) * 65.0)
					4: # Pincer: each side approaches around the screen edges.
						formation_x = (120.0 + float(lane) * 100.0) if left else (600.0 - float(lane) * 100.0)
						row_y = (505.0 + float(lane) * 40.0) if is_guard else (240.0 + float(index - 2) * 58.0)
					5: # Crown: shield in the middle, rear units spanning the field.
						formation_x = (210.0 + float(lane) * 65.0) if left else (510.0 - float(lane) * 65.0)
						row_y = (520.0 + float(lane) * 40.0) if is_guard else (275.0 + float(index - 2) * 48.0)
			# Slightly offset additional groups so that 15/20-unit formations
			# do not completely overlap the first ten units.
			var group_shift := float(group_index) * (27.0 if left else -27.0)
			var expanded_formation_x := formation_x/BASE_W*W
			var target_pos := Vector2(clampf(expanded_formation_x + group_shift*W/BASE_W, 72.0, W - 72.0), row_y - float(group_index) * 34.0 + float(waves_spawned - 1) * 20.0)
			var start_pos := Vector2(-85.0 - float(index) * 35.0 if left else W + 85.0 + float(index) * 35.0, 110.0 + float(index) * 38.0)
			enemies.append({
				"pos": start_pos,
				"prev_pos": start_pos,
				"start": start_pos,
				"target": target_pos,
				"age": 0.0,
				"delay": float(index) * 0.19 + float(side) * 0.07 + float(group_index) * 0.85,
				"path": path_id,
				"side": -1.0 if left else 1.0,
				"offset": float(index) * 0.26,
				"hp": regular_enemy_hp(kind,level),
				"kind": kind,
				"armor_left": 3 if kind == 4 else 0
			})
			if kind == 1:
				enemies.back()["visual_armor_max_hp"] = float(enemies.back()["hp"])

func move_enemy(enemy: Dictionary, delta: float) -> void:
	if int(enemy["kind"]) >= 10:
		SR_COMBAT.move(self,enemy,delta)
		return
	if int(enemy["kind"]) >= 6:
		MACEDONIA.move_enemy(enemy,delta)
		enforce_player_spawn_clearance(enemy)
		return
	var slow := float(enemy.get("tesla_slow",0.0))
	if slow > 0:
		enemy["tesla_slow"] = maxf(0,slow-delta)
		delta *= 0.75
	enemy["prev_pos"] = enemy["pos"]
	# Continuous path: no offset jumps when an enemy finishes entering.
	var age: float = float(enemy["age"]) + delta
	enemy["age"] = age
	var flight_time := age - float(enemy["delay"])
	if flight_time <= 0.0:
		return
	var entrance_time: float = COMBAT_PROGRESS.TRIAL_ENTRANCE_SECONDS if enemy.get("brimstone_trial",false) else 2.8
	if not enemy.get("brimstone_trial",false) and in_bosnia() and int(enemy["kind"]) >= 3:
		entrance_time = maxf(1.9, Vector2(enemy["start"]).distance_to(Vector2(enemy["target"])) / float(BOSNIA_ENEMY_STATS[int(enemy["kind"])]["speed"]))
	var fraction := clampf(flight_time / entrance_time, 0.0, 1.0)
	var eased := fraction * fraction * (3.0 - 2.0 * fraction)
	var source: Vector2 = enemy["start"]
	var target: Vector2 = enemy["target"]
	var side: float = enemy["side"]
	var route: int = enemy["path"]
	var enemy_position := source.lerp(target, eased)
	if fraction < 1.0:
		# Each entrance arc starts and finishes at zero displacement.
		var arc := sin(PI * fraction)
		match route:
			0:
				enemy_position.y -= arc * 65.0
			1:
				enemy_position.y += arc * 70.0
			2:
				enemy_position.x += side * sin(TAU * fraction) * 65.0
			3:
				enemy_position.x -= side * arc * 70.0
	else:
		# Sway starts at zero, so there's no visible teleport when formations settle.
		var t := flight_time - entrance_time
		var sway := sin(t * (1.05 if int(enemy["kind"]) == 1 else 1.55))
		var vertical := sin(t * 1.25)
		match route:
			0:
				enemy_position.x += sway * 32.0
				enemy_position.y += vertical * 14.0
			1:
				enemy_position.x += sway * 42.0
				enemy_position.y += vertical * 18.0
			2:
				enemy_position.x += sway * 48.0
				enemy_position.y += vertical * 16.0
			3:
				enemy_position.x += side * sway * 38.0
				enemy_position.y += vertical * 13.0
		if int(enemy["kind"]) == 3:
			enemy_position.x += sin(t * 2.9) * 34.0
		elif int(enemy["kind"]) == 5:
			enemy_position.y += sin(t * 2.2) * 22.0
		elif int(enemy["kind"]) == 2:
			enemy_position.x += sin(t * 3.5) * 13.0
		elif int(enemy["kind"]) == 1:
			enemy_position.y += sin(t * 0.9) * 7.0
	enemy_position.x = clampf(enemy_position.x, -360.0, W + 360.0)
	# Trial ships enter from above together; do not snap them to the top clamp.
	if not enemy.get("brimstone_trial",false) or fraction >= 1.0:
		enemy_position.y = clampf(enemy_position.y, 55.0, 650.0)
	enemy["pos"] = enemy_position
	var retreat: float = float(enemy.get("horde_retreat",BRIMSTONE.RETREAT_SECONDS))
	if level == BRIMSTONE.LEVEL and brimstone_trial_stage == 0 and age > retreat:
		enemy["pos"] += Vector2(side * (age - retreat) * 180.0, -(age - retreat) * 35.0)
	enforce_player_spawn_clearance(enemy)


func reset_player_spawn_position() -> void:
	PLAYER_Y = clampf(H*PLAYER_START_HEIGHT_RATIO,PLAYER_HALF_HEIGHT_FOR_CLEARANCE,H-40.0)
	player_x = W*0.5


func enemy_clearance_half_height(kind: int) -> float:
	if kind in [1,4,7]: return 60.0 # Keep armor plates and tank silhouettes clear.
	if kind >= 6: return 52.0
	return 38.0


func enforce_player_spawn_clearance(enemy: Dictionary) -> void:
	# Treat the player's start lane as a protected rectangle: ordinary and large
	# enemy silhouettes stay above its vertical clearance boundary. Their X
	# movement and formation lanes remain unchanged, so this only affects a path
	# if it would enter the ship's safe zone.
	var kind := int(enemy.get("kind",0))
	var horizontal_buffer := PLAYER_SAFE_ZONE_HALF_WIDTH + 36.0
	var enemy_pos: Vector2 = enemy["pos"]
	if absf(enemy_pos.x-player_x) <= horizontal_buffer:
		var minimum_gap := PLAYER_HALF_HEIGHT_FOR_CLEARANCE + enemy_clearance_half_height(kind) + PLAYER_SAFE_ENEMY_VERTICAL_GAP
		enemy_pos.y = minf(enemy_pos.y,PLAYER_Y-minimum_gap)
		enemy["pos"] = enemy_pos

func survival_phase() -> int:
	return clampi(int(level_time / BRIMSTONE.PHASE_SECONDS) + 1, 1, 5)

func survival_fire_interval() -> float:
	var base := lerpf(1.15,0.90,clampf(level_time/BRIMSTONE.DURATION,0,1))
	return lerpf(base,0.75,smoothstep(540.0,600.0,level_time))

func regular_enemy_hp(kind: int, source_level: int) -> int:
	if kind >= 10: return SERBIA.STATS[kind].hp
	if kind >= 6: return MACEDONIA.ENEMY_STATS[kind]["hp"]
	if kind >= 3:
		return int(BOSNIA_ENEMY_STATS[kind]["hp"])
	return (3 if source_level <= 5 else 5+mini(int(float(source_level-1)/5.0),4)) if kind == 1 else 2+mini(int(float(source_level-1)/5.0),4)

func brimstone_development_progress() -> float:
	return clampf(level_time / BRIMSTONE.DURATION, 0.0, 1.0)

func draw_brimstone_mission_hud() -> void:
	if level != BRIMSTONE.LEVEL or state not in ["playing", "brimstone_complete", "brimstone_trial", "podgorica_intro"]:
		return
	var progress := brimstone_development_progress()
	text_at("PROJECT BRIMSTONE  %d%%" % int(progress * 100.0),365,126,16,Color(1.0,0.83,0.37))
	draw_rect(Rect2(365,145,335,8),Color(0.13,0.17,0.23))
	draw_rect(Rect2(365,145,335*progress,8),Color(1.0,0.40,0.08))


func draw_survival_wave_warning() -> void:
	if level != BRIMSTONE.LEVEL or state != "playing" or not survival_warning: return
	var armored := false
	var columns: Array[float] = []
	for enemy in survival_pending_wave:
		if int(enemy["kind"]) in BRIMSTONE.TANK_KINDS: armored = true
	columns.assign([58.0,209.0,511.0,662.0])
	draw_rect(Rect2(48,184,624,48),Color(0.16,0.08,0.035,0.94))
	var label := "ARMORED WAVE INBOUND" if armored else "HEAVY ASSAULT INBOUND"
	var width := font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
	text_at(label,(W-width)/2.0,215,21,Color(1.0,0.72,0.29))
	for column in columns:
		draw_polyline(PackedVector2Array([Vector2(column-7,242),Vector2(column,249),Vector2(column+7,242)]),Color(1.0,0.72,0.29),2,true)

func spawn_survival_wave() -> void:
	if level != BRIMSTONE.LEVEL or state != "playing" or game_paused or survival_complete:
		return
	# Explicit entry point respects the same director, including tank warnings.
	if not survival_spawn_queue.is_empty() or (waves_spawned > 0 and survival_wave_clock > BRIMSTONE.WARNING_SECONDS): return
	if survival_pending_wave.is_empty():
		prepare_survival_wave()
		if survival_warning or survival_pending_wave.is_empty():
			return
	if survival_warning and survival_wave_clock > 0.0: return
	launch_survival_wave()

func prepare_survival_wave() -> void:
	if level != BRIMSTONE.LEVEL or state != "playing" or game_paused or survival_complete: return
	if not survival_spawn_queue.is_empty() or not survival_pending_wave.is_empty(): return
	var spec := BRIMSTONE.wave_spec(survival_phase(),waves_spawned,level_time,survival_next_tank)
	for slot in range(spec["kinds"].size()):
		survival_pending_wave.append({"kind":int(spec["kinds"][slot]),"left":slot%2 == 0,"path":int(spec["path"]),"ordinal":slot})
	survival_pending_spec = spec
	survival_warning = false
	for enemy in survival_pending_wave:
		if int(enemy["kind"]) in BRIMSTONE.TANK_KINDS: survival_warning = true
	if survival_warning: survival_wave_clock = maxf(survival_wave_clock,BRIMSTONE.WARNING_SECONDS)

func launch_survival_wave() -> void:
	if level != BRIMSTONE.LEVEL or state != "playing" or game_paused or survival_complete or (survival_warning and survival_wave_clock > 0.0): return
	if survival_pending_wave.is_empty() or not survival_spawn_queue.is_empty(): return
	var kinds: Array[int] = []
	for enemy in survival_pending_wave:
		kinds.append(int(enemy["kind"]))
		enemy["warned"] = survival_warning
		survival_spawn_queue.append(enemy)
	var phase := survival_phase()
	var next_interval: float = BRIMSTONE.wave_spec(phase,waves_spawned,level_time,survival_next_tank)["interval"]
	waves_spawned += 1
	survival_wave_clock = next_interval
	survival_last_wave = {"time":level_time,"phase":phase,"kinds":kinds,"interval":survival_wave_clock,"warned":survival_warning,"postponements":survival_postponements}
	survival_pending_wave.clear()
	survival_pending_spec.clear()
	survival_warning = false
	survival_burst_clock = 0.0
	emit_survival_burst()

func survival_visible_count() -> int:
	var count := 0
	for enemy in enemies:
		var pos: Vector2 = enemy["pos"]
		if pos.x >= 24 and pos.x <= W-24 and pos.y >= 55 and pos.y <= 700: count += 1
	return count

func emit_survival_burst() -> void:
	if brimstone_trial_stage > 0: return
	if level != BRIMSTONE.LEVEL or state != "playing" or game_paused or survival_complete: return
	var room: int = int(BRIMSTONE.ENEMY_CAPS[survival_phase()-1])-enemies.size()
	if room <= 0:
		survival_postponements += 1
		survival_burst_clock = 0.16
		return
	var occupied := {}
	var tanks := 0
	for enemy in enemies:
		if enemy.has("horde_slot"): occupied[int(enemy["horde_slot"])] = true
		if int(enemy["kind"]) in BRIMSTONE.TANK_KINDS: tanks += 1
	var amount: int = mini(BRIMSTONE.BURST_SIZE,mini(room,survival_spawn_queue.size()))
	for index in range(amount):
		var ticket: Dictionary = survival_spawn_queue[0]
		var kind: int = ticket["kind"]
		if kind in BRIMSTONE.TANK_KINDS:
			kind = survival_next_tank if tanks < int(BRIMSTONE.TANK_CAPS[survival_phase()-1]) else [0,3,2][survival_spawn_serial%3]
		var chosen := -1
		for pass_index in range(2):
			for offset in range(BRIMSTONE.FORMATION_SLOTS):
				var slot: int = (offset*5+survival_spawn_serial*7)%BRIMSTONE.FORMATION_SLOTS
				if occupied.has(slot): continue
				var point: Vector2 = BRIMSTONE.formation_point(slot)
				if pass_index == 0 and ((point.x < W/2.0) != bool(ticket["left"]) or (kind in BRIMSTONE.TANK_KINDS and point.y < 480)): continue
				chosen = slot
				break
			if chosen >= 0: break
		if chosen < 0:
			survival_postponements += 1
			break
		var target: Vector2 = BRIMSTONE.formation_point(chosen)
		var left := target.x < W/2.0
		var start := Vector2(-64.0 if left else W+64.0,clampf(target.y-35.0,160,590))
		var path: int = int(ticket["path"])
		if path == 0 and target.y < 250: path = 1 # Keep the top-row entrance below the HUD.
		var hp := regular_enemy_hp(kind,CROATIA_FINAL_LEVEL)
		var enemy := {"pos":start,"prev_pos":start,"start":start,"target":target,
			"age":0.0,"delay":0.0,"path":path,"side":-1.0 if left else 1.0,
			"offset":float(survival_spawn_serial%8)*0.26,"hp":hp,"kind":kind,"armor_left":3 if kind == 4 else 0,
			"horde_slot":chosen,"horde_serial":survival_spawn_serial,"horde_warned":bool(ticket["warned"]),
			"horde_retreat":BRIMSTONE.RETREAT_SECONDS+float(survival_spawn_serial%7)*0.7}
		if kind == 1: enemy["visual_armor_max_hp"] = float(hp)
		if ticket.get("trial",false): enemy["brimstone_trial"] = true
		enemies.append(enemy)
		occupied[chosen] = true
		survival_spawn_serial += 1
		survival_spawn_totals[kind] += 1
		survival_spawn_queue.pop_front()
		if kind in BRIMSTONE.TANK_KINDS:
			tanks += 1
			survival_next_tank = 4 if kind == 1 else 1
	survival_burst_clock = 0.12 if level_time >= 540 else BRIMSTONE.BURST_SECONDS

func update_survival_director(delta: float) -> void:
	if brimstone_trial_stage > 0:
		return
	if level != BRIMSTONE.LEVEL or state != "playing" or game_paused or survival_complete: return
	survival_wave_clock -= delta
	survival_burst_clock -= delta
	if not survival_spawn_queue.is_empty() and survival_burst_clock <= 0:
		emit_survival_burst()
		if survival_spawn_queue.is_empty(): return # Never emit two bursts in one frame.
	survival_pressure_clock -= delta
	if survival_pressure_clock <= 0:
		survival_pressure_clock = 0.35
		var base_desired: int = 60 if level_time >= 540 else int(BRIMSTONE.MIN_VISIBLE[survival_phase()-1])
		var desired: int = CAMPAIGN_DENSITY.survival_visible_target(base_desired)
		if survival_spawn_queue.is_empty() and survival_pending_wave.is_empty() and enemies.size() < int(BRIMSTONE.ENEMY_CAPS[survival_phase()-1]) and survival_visible_count() < desired:
			survival_wave_clock = minf(survival_wave_clock,0.35)
	if not survival_pending_spec.is_empty() and int(survival_pending_spec["phase"]) != survival_phase():
		survival_pending_wave.clear()
		survival_pending_spec.clear()
		survival_warning = false
	if survival_spawn_queue.is_empty() and survival_pending_wave.is_empty() and survival_wave_clock <= BRIMSTONE.WARNING_SECONDS:
		prepare_survival_wave()
	if not survival_pending_wave.is_empty() and survival_wave_clock <= 0.0:
		launch_survival_wave()

func complete_survival() -> void:
	if level != BRIMSTONE.LEVEL or state != "playing" or survival_complete or lives <= 0 or level_time < BRIMSTONE.DURATION:
		return
	if brimstone_trial_stage == 0:
		COMBAT_PROGRESS.begin_completion(self)
		return
	if brimstone_trial_stage != 2 or brimstone_trial_remaining > 0: return
	if brimstone_trial_stage > 0: brimstone_charge = 0
	brimstone_trial_stage = 0
	brimstone_trial_pending = false
	survival_complete = true
	play_arcade_sfx("level_clear")
	survival_spawn_queue.clear()
	survival_pending_wave.clear()
	survival_pending_spec.clear()
	survival_warning = false
	var newly_unlocked := not brimstone_unlocked
	brimstone_unlocked = true
	brimstone_level = maxi(1, brimstone_level)
	reset_brimstone_skill()
	ship_status_open = false
	state = "brimstone_complete"
	brimstone_completion_time = 0.0
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	drops.clear()
	if newly_unlocked: persist_brimstone_unlock()
	save_campaign_checkpoint("brimstone_complete")
	queue_redraw()

func begin_montenegro_travel(resuming: bool = false) -> void:
	if state == "montenegro_travel" or level != BOSNIA_FINAL_LEVEL:
		return
	if not resuming and state not in ["hq_dialogue", "brimstone_briefing"]:
		return
	state = "montenegro_travel"
	montenegro_travel_elapsed = 0.0
	montenegro_just_arrived = false
	hq_dialogue_index = BRIMSTONE.LINES.size()-1
	game_paused = false
	ship_status_open = false
	debug_level_menu = false
	debug_weapon_menu = false
	boss_active = false
	boss_pending = false
	boss.clear()
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	drops.clear()
	level_time = 0.0
	waves_spawned = 0
	fire_held = true
	save_campaign_checkpoint("montenegro_travel")
	queue_redraw()

func finish_montenegro_travel() -> void:
	if state != "montenegro_travel" or montenegro_travel_elapsed < BRIMSTONE.TRAVEL_SECONDS:
		return
	begin_podgorica_intro()

func begin_podgorica_intro(resuming: bool = false) -> void:
	if state == "podgorica_intro":
		return
	if resuming:
		if level != BRIMSTONE.LEVEL:
			return
	elif state != "montenegro_travel" or montenegro_travel_elapsed < BRIMSTONE.TRAVEL_SECONDS:
		return
	level = BRIMSTONE.LEVEL
	start_level(false,true)
	montenegro_just_arrived = true

func update_podgorica_intro(delta: float) -> void:
	if state != "podgorica_intro" or game_paused:
		return
	podgorica_intro_time = maxf(0.0,podgorica_intro_time-maxf(0.0,delta))
	if podgorica_intro_time > 0.0:
		return
	if podgorica_intro_stage < BRIMSTONE.OPENING_LINES.size():
		podgorica_intro_stage += 1
		podgorica_intro_time = FINAL_DIALOGUE_LINE_SECONDS if podgorica_intro_stage < BRIMSTONE.OPENING_LINES.size() else LEVEL_TITLE_SECONDS
	else:
		start_podgorica()
		montenegro_just_arrived = true
	# As in the orb dialogue, each line gets its full display time; never
	# forward a late frame's excess time into another line or active gameplay.

func start_podgorica() -> void:
	level = BRIMSTONE.LEVEL
	start_level()

func retry_podgorica() -> void:
	if in_serbia() and state == "gameover":
		lives = maxi(lives,3)
		start_level()
		return
	if in_macedonia() and state == "gameover":
		lives = maxi(lives,3)
		nm_shop_prepared_level = 0
		start_level()
		return
	if survival_complete or state in ["brimstone_complete","nm_return","nm_hq","nm_map","nm_travel","nm_complete"]: return
	if state == "playing" and brimstone_trial_stage > 0 and lives > 0: return
	if is_survival_retry_shop(): return
	if level == BRIMSTONE.LEVEL and lives <= 0 and state != "gameover":
		finish_run(false) # A pending last-life loss must not bypass preparation.
	if state == "gameover" and level == BRIMSTONE.LEVEL:
		if not awaiting_score_name:
			open_survival_retry_shop()
		return
	lives = maxi(lives, 3)
	start_podgorica()

func is_survival_retry_shop() -> bool:
	return state == "shop" and level == BRIMSTONE.LEVEL and not pre_boss_shop

func checkpoint_survival_failure() -> void:
	if level != BRIMSTONE.LEVEL or lives > 0:
		return
	if brimstone_trial_stage > 0: brimstone_charge = 0
	brimstone_trial_pending = false
	if not survival_retry_grant_used:
		# Preserve earned Scrap. Only top up the normal 500 grant when the
		# existing Double Shot price would otherwise remain unaffordable.
		var grant := 500
		if damage_level < 3 and not arc_lightning_owned and not plasma_cannon_active and nm_weapon == 0:
			grant = maxi(grant, upgrade_cost(3) - scrap)
		scrap += grant
		survival_retry_grant_used = true
	save_campaign_checkpoint("survival_retry_shop")

func open_survival_retry_shop() -> void:
	if is_survival_retry_shop(): return
	if level != BRIMSTONE.LEVEL or awaiting_score_name or not survival_retry_grant_used:
		return
	lives = maxi(lives, 3)
	game_paused = false
	debug_level_menu = false
	debug_weapon_menu = false
	drops.clear()
	active_multipliers.clear()
	# Reuse mission cleanup without spawning a wave or writing an intermediate
	# gameplay/intro checkpoint. The existing Shop draws and handles purchases.
	start_level(false, false, true)


func begin_boss_reward_time() -> void:
	# Guardian victory is independent of waves/enemies. This transition runs
	# exactly once and does not depend on whether a previous wave was cleared.
	if state == "boss_rewards":
		return
	boss_active = false
	boss_pending = false
	enemies.clear()
	state = "boss_rewards"
	boss_reward_time = BOSS_REWARD_SECONDS
	enemy_bullets.clear()
	radial_bullets.clear()
	player_bullets.clear()
	fire_held = true
	queue_redraw()


const HQ_SPEAKERS := ["CAPTAIN", "HQ OFFICER", "CAPTAIN", "HQ OFFICER", "CAPTAIN", "ONE WEEK LATER", "REPAIR CREW"]
const HQ_LINES := [
	"Gentlemen, we have liberated Croatia. After we defeated the Zone Guardian, every enemy we spotted on land retreated into the sea. We also recovered a strange white orb that seems to emit some kind of energy.",
	"While you were fighting in Croatia, we detected new types of enemies appearing across Bosnia and Herzegovina.",
	"We'll deal with them too. But our ship was damaged during the battle with the Zone Guardian, and we'll need some time to make the necessary repairs.",
	"As far as we know, they haven't discovered our location. We should be safe.",
	"Excellent.",
	"ONE WEEK LATER",
	"Captain, the ship has been fully repaired and is in excellent condition. I also hear that our scientists have made progress with the orb you recovered and installed several new upgrades."
]


func current_hq_speakers() -> Array:
	if state == "nm_hq": return MACEDONIA.SPEAKERS
	return BRIMSTONE.SPEAKERS if level == BOSNIA_FINAL_LEVEL else HQ_SPEAKERS

func current_hq_lines() -> Array:
	if state == "nm_hq": return MACEDONIA.LINES
	return BRIMSTONE.LINES if level == BOSNIA_FINAL_LEVEL else HQ_LINES

func hq_flight_seconds() -> float:
	return SHOP_ARRIVAL_SECONDS if level == BOSNIA_FINAL_LEVEL else HQ_FLIGHT_SECONDS

func hq_line_duration() -> float:
	if current_hq_speakers()[hq_dialogue_index] == "ONE WEEK LATER":
		return 3.2
	var line: String = String(current_hq_lines()[hq_dialogue_index])
	var word_count: int = line.split(" ", false).size()
	var sentence_count: int = line.count(".") + line.count("!") + line.count("?")
	return clampf(float(word_count) * 60.0 / HQ_READING_WPM + float(sentence_count) * HQ_SENTENCE_PAUSE + 1.2, 3.0, 20.0)


func advance_hq_dialogue() -> void:
	if state != "hq_dialogue":
		return
	hq_elapsed = 0.0
	hq_dialogue_index += 1
	if hq_dialogue_index >= current_hq_lines().size() and level == BOSNIA_FINAL_LEVEL:
		begin_montenegro_travel()
	elif hq_dialogue_index >= current_hq_lines().size():
		# Unlock Bosnia only AFTER the HQ debriefing, never during the flight.
		if city_blocks_completed != 5 or city_route.size() != 5:
			hq_dialogue_index = current_hq_lines().size()-1
			campaign_progress_notice = "HQ handoff requires the completed Croatian Guardian."
			return
		show_city_map()
	queue_redraw()


func begin_hq_sequence() -> void:
	ship_status_open = false
	departure_destination = "hq"
	shop_arrival_elapsed = 0.0
	state = "shop_arrival"
	game_paused = false
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	fire_held = true
	# Keep the completed region's level and backdrop throughout the HQ flight.
	# Continue resumes the flight instead of jumping straight into level 26.
	save_campaign_checkpoint("hq_flight")
	queue_redraw()


func begin_departure(destination: String) -> void:
	if destination == "shop" and level <= 50 and not CITY_PROGRESS.completion_shop(self): return
	# The transition starts only when all rewards have been collected or
	# fallen offscreen. Save the destination BEFORE the ship flies away.
	departure_destination = destination
	shop_arrival_elapsed = 0.0
	state = "shop_arrival" # Reuse the existing six-second flight state.
	game_paused = false
	ship_status_open = false
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	fire_held = true
	if destination == "map":
		save_campaign_checkpoint("city_select")
	else:
		save_campaign_checkpoint("shop")
	queue_redraw()


func finish_shop_arrival() -> void:
	if departure_destination == "hq":
		state = "hq_dialogue"
		hq_dialogue_index = 0
		hq_elapsed = 0.0
		save_campaign_checkpoint("hq_dialogue")
		queue_redraw()
	elif departure_destination == "map":
		show_city_map()
	else:
		if level <= 50 and not CITY_PROGRESS.completion_shop(self):
			campaign_progress_notice = "Invalid completion Shop was blocked."
			return
		pre_boss_shop = false
		state = "shop"
		queue_redraw()


func begin_pre_boss_shop_wait() -> void:
	# Stop combat, but leave the ship controllable so rewards can be caught.
	# No shop opens until all drops disappear AND four clear seconds pass.
	if state == "pre_boss_shop_wait":
		return
	state = "pre_boss_shop_wait"
	pre_boss_shop_wait_time = PRE_BOSS_SHOP_DELAY_SECONDS
	boss_pending = false
	boss_active = false
	enemies.clear()
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	fire_held = false
	queue_redraw()


func open_pre_boss_shop() -> void:
	if in_macedonia() and nm_shop_mode == "level" and nm_shop_prepared_level != level:
		MAC_FLOW.open_level_shop(self)
		return
	# Shop after the last regular enemy and before the city guardian.
	state = "shop"
	pre_boss_shop = true
	game_paused = false
	ship_status_open = false
	enemy_bullets.clear()
	radial_bullets.clear()
	player_bullets.clear()
	fire_held = true
	save_campaign_checkpoint("pre_boss_shop")
	queue_redraw()


func leave_pre_boss_shop() -> void:
	pre_boss_shop = false
	begin_boss_intro()
	save_campaign_checkpoint("pre_boss")
	queue_redraw()


func begin_boss_intro() -> void:
	# Give the player a readable story warning before the lieutenant arrives.
	boss_pending = false
	state = "boss_intro"
	boss_intro_time = BOSS_INTRO_SECONDS
	player_bullets.clear()
	enemy_bullets.clear()
	radial_bullets.clear()
	fire_held = false
	queue_redraw()

func launch_boss() -> void:
	if level == 100: return # The final encounter owns its phased reveal.
	if in_serbia() and not SERBIA.miniboss(level): return
	boss_pending = false
	boss_active = true
	enemy_bullets.clear()
	# Each liberated city has a stronger guardian; Zagreb is the final fight.
	var boss_hp := 1000.0 if level == CROATIA_FINAL_LEVEL else (1500.0 if level == BOSNIA_FINAL_LEVEL else 200.0 + float(int(float(level - 1) / 5.0)) * 70.0)
	if in_serbia(): boss_hp = SERBIA.BOSS_HP[SERBIA.city(level,sr_route)]
	elif in_macedonia(): boss_hp = [1100.0,1200.0,1250.0,2300.0][MACEDONIA.city(level,nm_route)]
	boss = {"pos": Vector2(W / 2.0, maxf(155.0,175.0+boss_shield_axes().y)), "prev_pos": Vector2(W / 2.0, maxf(155.0,175.0+boss_shield_axes().y)), "hp": boss_hp, "max_hp": boss_hp, "direction": 1.0}
	if in_serbia():
		boss["name"] = SERBIA.BOSSES[SERBIA.city(level,sr_route)]
		boss["city"] = SERBIA.city(level,sr_route)
		boss["pos"].y = maxf(310,180+boss_shield_axes().y)
		boss["prev_pos"] = boss["pos"]
	elif in_macedonia():
		boss["name"] = MACEDONIA.BOSSES[MACEDONIA.city(level,nm_route)]
		boss["city"] = MACEDONIA.city(level,nm_route)
		boss["pos"].y = maxf(330.0 if boss["city"] == 3 else 250.0,180.0+boss_shield_axes().y)
		boss["prev_pos"] = boss["pos"]
	boss_shield_max_hp = float(boss_hp) * BOSS_SHIELD_HP_RATIO
	if level <= 50:
		var route_slot := int((level-1)/5.0)
		boss["city"] = city_route[route_slot] if route_slot < city_route.size() else -1
		boss["city_name"] = city_name()
		boss["name"] = "DROWNED KING" if level == 50 else city_name()
	boss_shield_hp = boss_shield_max_hp
	boss_shields = 2
	boss_fire_clock = 1.4
	spin_countdown = 0.0
	spin_rotation = 0.0


func update_scenery(delta: float) -> void:
	if game_paused or debug_level_menu or debug_weapon_menu: return
	if state not in ["playing","intermission","boss_intro","boss_rewards","shop_arrival","pre_boss_shop_wait","shop","podgorica_intro","brimstone_complete"]: return
	scenery_time += maxf(0,delta)
	if in_serbia(): SR_SCENERY.update(self,delta)
	if in_macedonia():
		var profile := Vector2i(MACEDONIA.city(level,nm_route),city_mission())
		if profile != scenery_profile:
			scenery_previous = scenery_profile
			scenery_blend = 0.0 if scenery_profile.x == profile.x and profile.x >= 0 else 1.0
			scenery_profile = profile
		scenery_blend = minf(1,scenery_blend+maxf(0,delta))
	if in_bosnia():
		update_bosnia_background(delta)
		if city_name() == "MOSTAR" or city_name() == "NEUM":
			bg_scroll_near = fposmod(bg_scroll_near + BG_SPEED_NEAR * delta, 1560.0)
		if city_name() == "NEUM":
			update_neum_background(delta)
		elif city_name() == "SARAJEVO":
			update_sarajevo_background(delta)
		elif city_name() == "BANJA LUKA":
			update_banja_luka_background(delta)
		elif city_name() == "TUZLA":
			update_tuzla_background(delta)
	elif city_name() == "ZADAR":
		update_background(delta)
	elif city_name() == "RIJEKA":
		update_rijeka_background(delta)
	elif city_name() == "SPLIT":
		update_split_background(delta)
	elif city_name() == "OSIJEK":
		update_osijek_background(delta)
	elif city_name() == "ZAGREB":
		update_zagreb_background(delta)


func draw_macedonia_scenery() -> void:
	var profile := Vector2i(MACEDONIA.city(level,nm_route),city_mission())
	if scenery_profile.x == profile.x and scenery_profile != profile:
		MACEDONIA.draw_background(self,scenery_time,scenery_profile.x,1.0,scenery_profile.y)
		return # The next update starts the crossfade at the same scroll phase.
	if scenery_blend < 1 and scenery_previous.x == profile.x:
		MACEDONIA.draw_background(self,scenery_time,profile.x,1.0,scenery_previous.y)
		MACEDONIA.draw_background(self,scenery_time,profile.x,scenery_blend,profile.y)
	else: MACEDONIA.draw_background(self,scenery_time,profile.x,1.0,profile.y)


func draw_croatian_atmosphere() -> void:
	# Slate atmospheric veil above scenery, below actors/HUD; no postprocess.
	draw_rect(Rect2(0,0,W,H),Color(.055,.070,.095,.22))

func draw_campaign_background() -> void:
	if level == BRIMSTONE.LEVEL:
		PODGORICA_ART.background(self,scenery_time)
		return
	if level >= 1 and level <= 25:
		CROATIA_ENVIRONMENT.background(self,city_name())
		CITY_DAMAGE.draw(self,city_name(),scenery_time)
		return
	if in_bosnia() and level != BRIMSTONE.LEVEL:
		# Shipping raster terrain fills the responsive arena. Legacy gutter
		# streaks were independent of water and appeared as floating dashes.
		BOSNIA_ART.background(self,city_name())
		CITY_DAMAGE.draw(self,city_name(),scenery_time)
		return
	if in_serbia():
		SR_SCENERY.draw(self)
		CITY_DAMAGE.draw(self,city_name(),scenery_time)
		return
	# City scenery was authored on a 720-wide canvas. Preserve every landmark's
	# proportions, center that tile, then extend scrolling detail into side gutters.
	if in_macedonia():
		# Macedonian layers are seamless procedural meshes and tile natively in X.
		# They can cover the full expanded view without distorting their landmarks.
		draw_macedonia_scenery()
		CITY_DAMAGE.draw(self,city_name(),scenery_time)
		return
	var expanded_width := W
	var offset_x := (expanded_width-BASE_W)*0.5
	var base := Color(.015,.045,.085)
	if in_bosnia(): base = Color(.025,.10,.15)
	elif level == BRIMSTONE.LEVEL: base = Color(.018,.045,.12)
	else: base = Color(.025,.12,.19)
	draw_rect(Rect2(0,0,expanded_width,H),base)
	W = BASE_W
	draw_set_transform(Vector2(offset_x,0))
	if level == BRIMSTONE.LEVEL:
		BRIMSTONE.draw_background(self,scenery_time)
	elif in_bosnia():
		match city_name():
			"MOSTAR": draw_mostar_background()
			"NEUM": draw_neum_background()
			"SARAJEVO": draw_sarajevo_background()
			"BANJA LUKA": draw_banja_luka_background()
			"TUZLA": draw_tuzla_background()
			_: draw_bosnia_stage_background()
	else:
		match city_name():
			"ZADAR": draw_zadar_background()
			"RIJEKA": draw_rijeka_background()
			"SPLIT": draw_split_background()
			"OSIJEK": draw_osijek_background()
			_: draw_zagreb_background()
	draw_set_transform(Vector2.ZERO)
	W = expanded_width
	if expanded_width > BASE_W:
		var colors := [Color(.12,.46,.56,.18),Color(.22,.38,.56,.13),Color(.56,.38,.18,.12)]
		var side_width := offset_x
		for side in [Rect2(0,0,side_width,H),Rect2(offset_x+BASE_W,0,side_width,H)]:
			for lane in range(7):
				var y := fposmod(float(lane)*173.0+scenery_time*(19.0+float(lane%3)*8.0),H+100.0)-50.0
				var x: float = side.position.x+18.0+float(lane%4)*maxf(24.0,(side_width-36.0)*0.25)
				draw_line(Vector2(x,y),Vector2(x+side_width*.32,y-24.0),colors[lane%colors.size()],2.0,true)
				draw_circle(Vector2(x+side_width*.32,y-24.0),2.0,colors[lane%colors.size()])

	if level != BRIMSTONE.LEVEL: CITY_DAMAGE.draw(self,city_name(),scenery_time)
	if not in_bosnia() and level != BRIMSTONE.LEVEL:
		draw_croatian_atmosphere()

func update_shield_timers(delta: float) -> void:
	# Level transitions, reward screens, shops and travel are still live campaign time.
	# A deliberate pause or debug menu must freeze the clock, just like combat.
	if game_paused or debug_level_menu or debug_weapon_menu or lives <= 0:
		return
	if state in ["main_menu", "cinematic_intro", "gameover", "victory", "final_ending"] or state.begins_with("menu_"):
		return
	var remaining := maxf(0.0, delta)
	if ability_time > 0.0:
		var active_step := minf(ability_time, remaining)
		ability_time = maxf(0.0, ability_time - active_step)
		remaining -= active_step
		if ability_time <= 0.0:
			ability_cooldown = ABILITY_COOLDOWN
	if ability_cooldown > 0.0 and ability_time <= 0.0:
		ability_cooldown = maxf(0.0, ability_cooldown - remaining)


func _process(delta: float) -> void:
	if state != "shop": shop_notice = ""
	update_window_tracking(delta)
	sync_playfield_width()
	if state == "cinematic_intro":
		update_retro_music()
		return
	if is_instance_valid(debug_wipe):
		debug_wipe.advance(delta)
		debug_wipe.queue_redraw()
	if debug_level_menu:
		update_retro_music()
		queue_redraw()
		return
	update_shield_timers(delta)
	if FINALE.process(self,delta) or ORB_PROGRESS.process(self,delta) or SR_FLOW.process(self,delta) or MAC_FLOW.process(self,delta): return
	if not ship_status_gameplay_active() or game_paused or debug_level_menu or debug_weapon_menu:
		ship_status_open = false
	update_retro_music()
	if state in ["main_menu", "menu_confirm_new", "menu_options", "menu_highscores", "menu_bindings", "menu_item_guide"]:
		menu_anim_time += delta
		queue_redraw()
		return
	if state == "montenegro_travel":
		if not game_paused:
			montenegro_travel_elapsed = minf(BRIMSTONE.TRAVEL_SECONDS,montenegro_travel_elapsed+maxf(0.0,delta))
			finish_montenegro_travel()
		queue_redraw()
		return # Do not forward excess frame time into the survival mission.
	if debug_level_menu or debug_weapon_menu or game_paused:
		queue_redraw()
		return
	update_scenery(delta)
	if state == "brimstone_complete":
		brimstone_completion_time += maxf(0.0,delta)
		update_effects(delta)
		if brimstone_completion_time >= COMBAT_PROGRESS.COMPLETION_SCREEN_SECONDS:
			MAC_FLOW.begin_return(self)
		queue_redraw()
		return
	if COMBAT_PROGRESS.process_completion(self,delta): return
	if state == "playing" and brimstone_trial_stage == 1:
		queue_redraw()
		return
	if state == "podgorica_intro":
		update_podgorica_intro(delta)
		queue_redraw()
		return
	


	if state == "mission_briefing":
		queue_redraw()
		return
	if state == "city_flight":
		city_flight_time += delta
		if city_flight_time >= CITY_FLIGHT_SECONDS:
			level = (city_route.size() - 1) * 5 + 1
			enter_level()
		queue_redraw()
		return
	if state == "city_select":
		queue_redraw()
		return
	if state == "pre_boss_shop_wait":
		update_player(delta)
		update_pickups(delta)
		update_multiplier_timers(delta)
		update_effects(delta)
		if drops.is_empty():
			pre_boss_shop_wait_time = maxf(0.0, pre_boss_shop_wait_time - delta)
			if pre_boss_shop_wait_time <= 0.0:
				open_pre_boss_shop()
		else:
			# Four-second countdown starts fresh after the last pickup leaves.
			pre_boss_shop_wait_time = PRE_BOSS_SHOP_DELAY_SECONDS
		queue_redraw()
		return
	if state == "hq_dialogue":
		hq_elapsed += delta
		if hq_elapsed >= hq_line_duration():
			advance_hq_dialogue()
		queue_redraw()
		return
	if state == "shop_arrival":
		var flight_duration: float = hq_flight_seconds() if departure_destination == "hq" else SHOP_ARRIVAL_SECONDS
		shop_arrival_elapsed = minf(flight_duration, shop_arrival_elapsed + delta)
		update_effects(delta)
		if shop_arrival_elapsed >= flight_duration:
			finish_shop_arrival()
		queue_redraw()
		return
	if state == "boss_rewards":
		update_player(delta)
		update_bullets(delta)
		update_pickups(delta)
		update_multiplier_timers(delta)
		update_effects(delta)
		boss_reward_time = maxf(0.0, boss_reward_time - delta)
		if final_dialogue_stage > 0:
			final_dialogue_time = maxf(0.0, final_dialogue_time - delta)
			if final_dialogue_time <= 0.0:
				if final_dialogue_stage == 1:
					final_dialogue_stage = 2
					final_dialogue_time = FINAL_DIALOGUE_LINE_SECONDS
				else:
					final_dialogue_stage = 0
		# Wait for EVERY dropped reward to be collected or leave the bottom
		# edge. A completed timer alone must not cut off the pickup window.
		if drops.is_empty() and final_dialogue_stage == 0 and boss_reward_time <= 0.0:
			complete_level()
		queue_redraw()
		return
	if state == "intermission" or state == "boss_intro":
		# Let old rewards fall and remain collectible during both types of intro.
		update_player(delta)
		if state == "intermission":
			# Keep player shots flying normally during the level wait.
			# No enemies exist here; update_bullets removes shots offscreen.
			update_bullets(delta)
		update_pickups(delta)
		update_multiplier_timers(delta)
		update_effects(delta)
		if state == "intermission":
			level_transition_time = maxf(0.0, level_transition_time - delta)
			if level_transition_time <= 0.0:
				start_level()
		else:
			boss_intro_time = maxf(0.0, boss_intro_time - delta)
			if boss_intro_time <= 0.0:
				state = "playing"
				launch_boss()
		queue_redraw()
		return
	if state != "playing":
		if state in ["gameover", "victory", "brimstone_complete"]:
			update_effects(delta)
		queue_redraw()
		return
	level_time += delta
	if level == BRIMSTONE.LEVEL:
		level_time = minf(level_time, BRIMSTONE.DURATION)
		if lives <= 0:
			finish_run(false)
			return
		if level_time >= BRIMSTONE.DURATION and brimstone_trial_stage == 0:
			complete_survival()
			return
	update_brimstone_skill(delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	if level == BRIMSTONE.LEVEL:
		update_survival_director(delta)
	elif waves_spawned < waves_for_level() and level_time >= float(waves_spawned) * WAVE_DELAY:
		spawn_wave()
	update_player(delta)
	update_enemies(delta)
	if level == BRIMSTONE.LEVEL and brimstone_trial_stage == 0:
		for i in range(enemies.size() - 1, -1, -1):
			if float(enemies[i]["age"]) > float(enemies[i].get("horde_retreat",BRIMSTONE.RETREAT_SECONDS))+6.0:
				enemies.remove_at(i)
	update_boss(delta)
	update_bullets(delta)
	update_pickups(delta)
	update_multiplier_timers(delta)
	update_effects(delta)
	if lives <= 0:
		finish_run(false)
	elif level == BRIMSTONE.LEVEL:
		if brimstone_trial_stage == 2 and brimstone_trial_remaining == 0: complete_survival()
	elif boss_active and boss.is_empty():
		# Boss victory takes precedence. Never wait for a stale wave or enemy
		# counter after the guardian has been defeated.
		begin_boss_reward_time()
	elif not boss_active and waves_spawned == waves_for_level() and enemies.is_empty():
		# Pickups do not block level progression.
		if boss_pending:
			begin_pre_boss_shop_wait()
		elif level == CROATIA_FINAL_LEVEL:
			# Final boss has zero regular waves; it must not complete itself.
			pass
		else:
			complete_level()
	queue_redraw()

func update_player(delta: float) -> void:
	var move := 0.0
	if key_down(0):
		move -= 1.0
	if key_down(1):
		move += 1.0
	player_x = clampf(player_x + clampf(move, -1.0, 1.0) * (BASE_SPEED + speed_level * SPEED_STEP) * delta, 28.0, W - 28.0)
	var pressed := key_down(2) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var automatic_plasma := (plasma_cannon_active and nm_weapon == 0) or FINALE.installed(self)
	var continuing_plasma := automatic_plasma and pressed and fire_held and fire_clock > 0
	fire_clock -= delta
	if not continuing_plasma: fire_clock = maxf(0,fire_clock)
	arc_lightning_cooldown = maxf(0.0, arc_lightning_cooldown - delta)
	# Shooting remains available between levels; bullets are updated even
	# while the next wave has not started. Boss announcements stay non-combat.
	# Plasma and Arc repeat; other primaries retain their established trigger.
	var automatic_arc := arc_lightning_owned and not plasma_cannon_active and nm_weapon == 0
	if state in ["playing","intermission","boss_rewards"] and lives > 0 and not game_paused and not debug_level_menu and not debug_weapon_menu and pressed and (not fire_held or automatic_arc or automatic_plasma) and fire_clock <= (0.000001 if automatic_plasma else 0.0):
		if fire_weapon():
			var interval := maxf(0.12, 0.34 - rate_level * 0.05) / (0.8 if automatic_plasma else 1.0)
			# Carry only normal sub-frame overshoot during a held Plasma stream.
			# Long frames/idle/capacity stalls never schedule a catch-up volley.
			fire_clock = interval+(minf(0,fire_clock) if continuing_plasma and delta < interval else 0.0)
	fire_held = pressed

func weapon_projectile_color() -> Color:
	if damage_level >= 6:
		return Color(0.78, 0.55, 1.0) # Lilac: Triple Shot
	if damage_level >= 3:
		return Color(0.25, 0.66, 1.0) # Blue: Double Shot
	return Color(1.0, 0.92, 0.25) # Yellow: Single Shot

func add_player_bullet(offset_x: float, angle_degrees: float) -> void:
	# Negative angle goes left; positive angle goes right, with up as the forward axis.
	var radians := deg_to_rad(angle_degrees)
	var velocity := Vector2(sin(radians), -cos(radians)) * BULLET_SPEED
	# A flying shot keeps the power it had at launch, even after a pickup or life loss.
	player_bullets.append({"pos": Vector2(player_x + offset_x, PLAYER_Y - 34.0), "velocity": velocity, "color": weapon_projectile_color(),
		"damage": float(1 + damage_level), "boss_damage": 2.0 + damage_level,
		"armor_damage": 3 if damage_level >= 6 else (2 if damage_level >= 3 else 1)})

func add_arc_flash(at: Vector2) -> void:
	# Cosmetic-only hit pulse; physics and damage are unchanged.
	arc_lightning_effects.append({"from": at + Vector2(0.0, 17.0), "to": at, "time": ARC_PULSE_SECONDS, "duration":ARC_PULSE_SECONDS, "impact": true})


func draw_arc_burst(at: Vector2, opacity: float) -> void:
	draw_circle(at, 13.0, Color(0.12, 0.49, 1.0, opacity * 0.18))
	draw_circle(at, 5.0, Color(0.50, 0.88, 1.0, opacity * 0.45))
	draw_circle(at, 2.5, Color(1.0, 1.0, 1.0, opacity))
	for ray in range(6):
		var angle: float = float(ray) * TAU / 6.0 + level_time * 5.0
		var ray_dir := Vector2(cos(angle), sin(angle))
		draw_line(at + ray_dir * 10.0, at + ray_dir * (20.0 + 4.0 * sin(level_time * 25.0 + float(ray))), Color(0.60, 0.90, 1.0, opacity * 0.8), 2.0, true)


func draw_arc_zap(start: Vector2, finish: Vector2, opacity: float, zap_seed: float, fire_coating: bool = false) -> void:
	var delta_zap := finish - start
	if delta_zap.length_squared() < 1.0:
		draw_arc_burst(finish, opacity)
		return
	var lateral := Vector2(-delta_zap.y, delta_zap.x).normalized()
	var points := PackedVector2Array()
	var flicker: float = floor(level_time * 32.0)
	var segments := clampi(int(delta_zap.length()/24),8,28)
	for step in range(segments+1):
		var t: float = float(step) / segments
		var wander: float = sin(float(step) * 8.73 + zap_seed * 0.17 + flicker * 2.17) * 11.0
		if step == 0 or step == segments:
			wander = 0.0
		points.append(start.lerp(finish, t) + lateral * wander)
	draw_polyline(points, Color(.43,.14,1.0,opacity*.10), 10.0, true)
	draw_polyline(points, Color(.12,.42,1.0,opacity*.30), 6.0, true)
	draw_polyline(points, Color(.4,.9,1,opacity), 2.8, true)
	draw_polyline(points, Color(1.0, 1.0, 1.0, opacity), 1.3, true)
	if fire_coating:
		for index in range(2,points.size()-1,4):
			var ember: Vector2 = points[index]
			draw_line(ember,ember+Vector2(sin(zap_seed+index)*5,8),Color(1,.38,.08,opacity*.8),2,true)
			draw_circle(ember,1.8,Color(1,.8,.24,opacity))
	# Two flickering secondary branches create an electric silhouette, not a laser.
	for branch in range(2):
		var progress: float = 0.33 + float(branch) * 0.34
		var pivot: Vector2 = start.lerp(finish, progress)
		var sign_dir: float = -1.0 if branch == 0 else 1.0
		var tip: Vector2 = pivot + lateral * sign_dir * (23.0 + 7.0 * sin(flicker + float(branch))) + delta_zap.normalized() * 10.0
		var fork := PackedVector2Array([pivot,pivot.lerp(tip,.45)+lateral*3,tip,tip+delta_zap.normalized()*8-lateral*sign_dir*4])
		draw_polyline(fork,Color(.28,.72,1,opacity*.22),3.5,true)
		draw_polyline(fork,Color(.72,.96,1,opacity*.85),1.15,true)


func fire_weapon() -> bool:
	if FINALE.installed(self): return FINALE.fire(self)
	if FINALE.protected(self): return false
	var before := player_bullets.size()
	var fired := fire_weapon_pattern()
	if fired and brimstone_active and brimstone_time > 0.0:
		for i in range(before, player_bullets.size()):
			player_bullets[i]["brimstone"] = true # Immutable per-shot enhancement snapshot.
	if fired:
		for i in range(before,player_bullets.size()):
			if player_bullets[i].get("arc_pulse",false): resolve_arc_pulse(player_bullets[i])
	return fired

func fire_weapon_pattern() -> bool:
	if state.begins_with("nm_"): return false
	if state in ["montenegro_travel", "podgorica_intro"]:
		return false
	# Every projectile uses one slot, regardless of the equipped weapon.
	# Reserve room for the whole volley before creating shots or consuming cooldowns.
	var volley_size: int = 1 if nm_weapon > 0 or plasma_cannon_active or arc_lightning_owned else (3 if damage_level >= 6 else (2 if damage_level >= 3 else 1))
	if player_bullets.size() + volley_size > 5 + extra_bullet_level:
		return false
	if nm_weapon > 0: return MAC_COMBAT.fire_weapon(self)
	if plasma_cannon_active:
		plasma_shot_sequence += 1
		player_bullets.append({"pos": Vector2(player_x, PLAYER_Y - 34.0), "velocity": Vector2(0.0, -BULLET_SPEED * 4.95), "plasma": true, "plasma_id": plasma_shot_sequence, "pierces": 0,
			"damage": 21.6, "boss_damage": 21.6, "armor_damage": 3})
		play_arcade_sfx("plasma_shoot")
		return true
	# Arc Lightning replaces Single/Double/Triple while equipped.
	if arc_lightning_owned:
		if arc_lightning_cooldown <= 0.0:
			arc_pulse_serial += 1
			player_bullets.append({"pos": Vector2(player_x, PLAYER_Y - 34.0), "velocity": Vector2.ZERO, "arc": true,"arc_pulse":true,"age":0.0,"seed":float(arc_pulse_serial)*137.73,
				"damage": 8.0, "boss_damage": 8.0, "armor_damage": 2})
			arc_lightning_cooldown = ARC_LIGHTNING_COOLDOWN * maxf(0.12,0.34-rate_level*0.05)/0.34
			play_arcade_sfx("arc_shoot")
			return true
		return false
	if damage_level >= 6:
		play_arcade_sfx("triple_shoot")
	elif damage_level >= 3:
		play_arcade_sfx("double_shoot")
	else:
		play_arcade_sfx("shoot")
	if damage_level >= 6:
		add_player_bullet(-17.0, -22.0)
		add_player_bullet(0.0, 0.0)
		add_player_bullet(17.0, 22.0)
	elif damage_level >= 3:
		add_player_bullet(-17.0, 0.0)
		add_player_bullet(17.0, 0.0)
	else:
		add_player_bullet(0.0, 0.0)
	return true

func weapon_label() -> String:
	if nm_weapon > 0: return "TESLA RESONATOR" if nm_weapon == 1 else "ABYSSAL PRISM"
	if plasma_cannon_active:
		return "PLASMA CANNON"
	if arc_lightning_owned:
		return "ARC LIGHTNING"
	if damage_level >= 6:
		return "TRIPLE SHOT MAX"
	if damage_level >= 3:
		return "DOUBLE SHOT %d/3" % [damage_level - 3]
	return "SINGLE SHOT %d/3" % damage_level

func next_weapon_label() -> String:
	if damage_level >= 6:
		return "MAX"
	if damage_level >= 3:
		return "Triple at %d/3" % [damage_level - 3]
	return "Double at %d/3" % damage_level

func update_enemies(delta: float) -> void:
	if in_serbia():
		if not boss_active: SR_COMBAT.update_enemies(self,delta)
		return
	if boss_active:
		return
	if in_macedonia(): MAC_COMBAT.admit_formation(self)
	for i in range(enemies.size()):
		if enemies[i].get("nm_waiting",false): continue
		move_enemy(enemies[i], delta)
		if in_macedonia(): MAC_COMBAT.update_telegraph(self,enemies[i],delta)
	enemy_fire_clock -= delta
	if enemy_fire_clock <= 0.0 and not enemies.is_empty():
		# Attack only after a unit is clearly on screen: no invisible off-screen fire.
		var candidates: Array[Dictionary] = []
		for enemy in enemies:
			var enemy_position: Vector2 = enemy["pos"]
			if enemy_position.x > 40.0 and enemy_position.x < W - 40.0 and enemy_position.y > 110.0 and not (in_macedonia() and int(enemy["kind"]) == 9):
				candidates.append(enemy)
		if not candidates.is_empty():
			var attacker: Dictionary = candidates.pick_random()
			var kind: int = int(attacker["kind"])
			var source: Vector2 = attacker["pos"] + Vector2(0,25) * ENEMY_VISUALS.scale_for(kind,is_croatian_tank(attacker))
			if level == BRIMSTONE.LEVEL and not survival_pattern_allowed(source,kind):
				enemy_fire_clock = 0.25
				return # Defer the whole normal pattern; never delete visible shots.
			if in_macedonia():
				if not attacker.get("nm_fire_pending",false):
					attacker["nm_fire_warning"] = .32
					attacker["nm_fire_pending"] = true
			elif in_bosnia() and (level != BRIMSTONE.LEVEL or kind >= 3):
				fire_bosnia_enemy_pattern(source, kind)
			elif level <= 5:
				enemy_bullets.append(source)
				if kind == 0:
					enemy_bullets.append(source + Vector2(22, 0))
			else:
				fire_advanced_enemy_pattern(source, kind)
		enemy_fire_clock = (maxf(.65,1.3-city_mission()*.08-int(float(level-52)/5)*.08) if in_macedonia() else survival_fire_interval()) if level >= BRIMSTONE.LEVEL else maxf(REGULAR_ENEMY_FIRE_MIN, 1.85 - float(level) * 0.055)

func survival_pattern_allowed(origin: Vector2, kind: int) -> bool:
	if level != BRIMSTONE.LEVEL: return true
	var offsets: Array = [-17.0,17.0] if kind == 4 else ([-24.0,0.0,24.0] if kind == 5 else [0.0])
	if radial_bullets.size()+enemy_bullets.size()+offsets.size() > BRIMSTONE.MAX_PROJECTILES: return false
	var xs: Array = []
	for shot in radial_bullets:
		if Vector2(shot["pos"]).y <= PLAYER_Y+28: xs.append(Vector2(shot["pos"]).x)
	for shot in enemy_bullets:
		if shot.y <= PLAYER_Y+28: xs.append(shot.x)
	for offset in offsets: xs.append(origin.x+float(offset))
	var gap := BRIMSTONE.dodge_gap(xs)
	return gap.y-gap.x >= BRIMSTONE.MIN_DODGE_GAP

func launch_enemy_shot(origin: Vector2, velocity: Vector2, tint: Color) -> void:
	radial_bullets.append({"pos": origin, "velocity": velocity * REGULAR_ENEMY_PROJECTILE_SPEED_FACTOR, "color": tint})

func fire_bosnia_enemy_pattern(origin: Vector2, kind: int) -> void:
	if not survival_pattern_allowed(origin,kind): return
	# All regular enemy shots travel straight down; never track the player.
	match kind:
		3: # Lancer: one quick turquoise shot.
			launch_enemy_shot(origin, Vector2(0.0, 295.0), Color(0.30, 0.98, 0.89))
		4: # Colossus: two slow parallel coral shots.
			for offset_x in [-17.0, 17.0]:
				launch_enemy_shot(origin + Vector2(offset_x, 0.0) * ENEMY_VISUALS.scale_for(kind,true), Vector2(0.0, 200.0), Color(1.0, 0.55, 0.32))
		5: # Siren: three parallel violet shots.
			for offset_x in [-24.0, 0.0, 24.0]:
				launch_enemy_shot(origin + Vector2(offset_x, 0.0) * ENEMY_VISUALS.scale_for(kind), Vector2(0.0, 255.0), Color(0.80, 0.45, 1.0))


func fire_advanced_enemy_pattern(origin: Vector2, kind: int) -> void:
	if not survival_pattern_allowed(origin,kind): return
	# Croatia's ordinary enemies also shoot vertically, not toward the ship.
	var speed: float = minf(360.0, 270.0 + float(level - 6) * 5.0)
	var color: Color = Color(0.65, 0.85, 1.0)
	match kind:
		0:
			color = Color(0.38, 0.84, 1.0)
		1:
			color = Color(1.0, 0.64, 0.3)
		2:
			color = Color(0.65, 1.0, 0.48)
	launch_enemy_shot(origin, Vector2(0.0, speed), color)


func update_boss(delta: float) -> void:
	if not boss_active: return
	# Count actual launches across all regional controllers. A postponed pattern
	# at the projectile cap must not sound like a volley or another warning.
	var before := radial_bullets.size() + enemy_bullets.size()
	var warning := maxf(boss_warning_time, maxf(spin_countdown, drowned_wave_warning))
	advance_boss(delta)
	if warning <= 0.0 and maxf(boss_warning_time, maxf(spin_countdown, drowned_wave_warning)) > 0.0:
		play_arcade_sfx("boss_warning")
	var count := radial_bullets.size() + enemy_bullets.size() - before
	if count > 0:
		if level in [CROATIA_FINAL_LEVEL, BOSNIA_FINAL_LEVEL] and count > 5:
			play_arcade_sfx("boss_wave")
		else:
			play_arcade_sfx("boss_barrage" if count >= 5 else "boss_salvo")

func advance_boss(delta: float) -> void:
	if in_serbia():
		if boss_active: SR_COMBAT.update_boss(self,delta)
		return
	if in_macedonia() and boss_active:
		MAC_COMBAT.update_boss(self,delta)
		return
	if not boss_active or boss.is_empty():
		return
	var pos: Vector2 = boss["pos"]
	boss["prev_pos"] = pos
	var direction: float = boss["direction"]
	pos.x += direction * ((135.0 if boss_phase == 1 else 195.0) if level == CROATIA_FINAL_LEVEL else (100.0 if boss_phase == 1 else 165.0)) * delta
	var margin := BOSS_VISUALS.movement_margin(self)
	if pos.x >= W - margin or pos.x <= margin:
		direction *= -1.0
	pos.x = clampf(pos.x, margin, W - margin)
	# Boss dives toward the player during the existing barrage preparation.
	pos.y = move_toward(pos.y, maxf(395.0,175.0+boss_shield_axes().y) if spin_countdown > 0.0 else maxf(155.0,175.0+boss_shield_axes().y), 230.0 * delta)
	boss["pos"] = pos
	boss["direction"] = direction
	# Let every previously fired red projectile reach the player or leave the
	# screen naturally. Do not spawn more reds while waiting for Storm.
	if level == CROATIA_FINAL_LEVEL and storm_pending:
		if enemy_bullets.is_empty():
			storm_pending = false
			begin_adriatic_storm()
		return
	# Zagreb's regular red attacks must not advance during Adriatic Storm.
	if level != CROATIA_FINAL_LEVEL or (storm_warning_time <= 0.0 and storm_pulses_remaining <= 0):
		boss_fire_clock -= delta
	# Zagreb final boss: storm warning is visible before three successive volleys.
	if level == CROATIA_FINAL_LEVEL and (storm_warning_time > 0.0 or storm_pulses_remaining > 0):
		if storm_warning_time > 0.0:
			storm_warning_time = maxf(0.0, storm_warning_time - delta)
		else:
			storm_pulse_time -= delta
			if storm_pulse_time <= 0.0:
				fire_adriatic_storm_pulse()
				storm_pulses_remaining -= 1
				storm_pulse_time = STORM_PULSE_INTERVAL
				if storm_pulses_remaining == 0:
					# Brief recovery before the Guardian resumes ordinary red shots.
					boss_fire_clock = maxf(boss_fire_clock, 1.4)
		return
	# Drowned King alone uses three horizontal waves instead of a radial spin.
	if level == BOSNIA_FINAL_LEVEL and (drowned_wave_warning > 0.0 or drowned_waves_remaining > 0):
		if drowned_wave_warning > 0.0:
			drowned_wave_warning = maxf(0.0, drowned_wave_warning - delta)
			if drowned_wave_warning <= 0.0:
				fire_drowned_horizontal_wave()
				drowned_waves_remaining -= 1
				drowned_wave_clock = DROWNED_WAVE_INTERVAL
		else:
			drowned_wave_clock -= delta
			if drowned_wave_clock <= 0.0:
				fire_drowned_horizontal_wave()
				drowned_waves_remaining -= 1
				drowned_wave_clock = DROWNED_WAVE_INTERVAL
		if drowned_waves_remaining <= 0:
			boss_fire_clock = maxf(boss_fire_clock, 1.6)
		return
	# Keep the preparation animation/timer; lieutenants now release a downward fan.
	if spin_countdown > 0.0:
		spin_rotation += TAU * delta / SPIN_WARNING
		spin_countdown = maxf(0.0, spin_countdown - delta)
		if spin_countdown == 0.0:
			fire_radial_barrage(pos)
		return
	# Existing spread / prepared barrage / aimed-shot cadence is unchanged.
	var previous_warning := boss_warning_time
	boss_warning_time = maxf(0.0, boss_warning_time - delta)
	if previous_warning > 0.0 and boss_warning_time <= 0.0:
		# Final Guardian: a single telegraphed red projectile; lieutenants retain three.
		var aimed_lanes := [0] if level == CROATIA_FINAL_LEVEL else ([-1, 1] if in_bosnia() else [-1, 0, 1])
		for lane in aimed_lanes:
			enemy_bullets.append(Vector2(boss_warning_x + lane * MINIBOSS_ATTACKS.spacing(self,22.0), boss_attack_origin(Vector2(0,38)).y))
	if boss_fire_clock <= 0.0:
		if level == CROATIA_FINAL_LEVEL and boss_attack_index % 4 == 3:
			# Never erase a red shot in mid-flight just because Storm is next.
			# All red shots finish before the special attack starts.
			if enemy_bullets.is_empty():
				begin_adriatic_storm()
			else:
				storm_pending = true
		elif boss_attack_index % 3 == 0:
			# Final Guardian fires three red shots, instead of five.
			var spread_lanes := [-1, 0, 1] if level == CROATIA_FINAL_LEVEL else ([-1, 0, 1] if in_bosnia() else [-2, -1, 0, 1, 2])
			for lane in spread_lanes:
				enemy_bullets.append(boss_attack_origin(Vector2(lane * MINIBOSS_ATTACKS.spacing(self,42.0), 38.0)))
		elif boss_attack_index % 3 == 2:
			boss_warning_x = player_x
			boss_warning_time = 0.7
		else:
			if level == CROATIA_FINAL_LEVEL:
				# Final Guardian does NOT use 360-degree barrages.
				# Replace the old spin turn with a telegraphed aimed shot.
				boss_warning_x = player_x
				boss_warning_time = 0.7
			else:
				if level == BOSNIA_FINAL_LEVEL:
					drowned_wave_warning = DROWNED_WAVE_WARNING
					drowned_waves_remaining = DROWNED_WAVE_COUNT
					drowned_wave_clock = 0.0
					boss_warning_time = 0.0
				else:
					spin_countdown = SPIN_WARNING
					spin_rotation = 0.0
					# The lieutenant's directional volley begins after the warning.
		boss_attack_index += 1
		boss_fire_clock = (1.20 if boss_phase == 1 else 0.98) if level == CROATIA_FINAL_LEVEL else ((2.15 if boss_phase == 1 else 1.75) if in_bosnia() else (1.5 if boss_phase == 1 else 1.2))
	if boss_phase == 1 and float(boss["hp"]) <= float(boss["max_hp"]) * 0.475:
		boss_phase = 2

func begin_adriatic_storm() -> void:
	# The safe lane is two columns away from the player: reachable after warning.
	var lanes := maxi(1,int(ceil(W/80.0)))
	var lane_width := W/float(lanes)
	var player_lane := clampi(int(player_x/lane_width),0,lanes-1)
	storm_safe_lane = clampi(player_lane+(2 if player_lane < lanes/2 else -2),0,lanes-1)
	# Any earlier red shots have already finished before reaching this method.
	# Clearing here made red bullets suddenly vanish halfway down the screen.
	# No leftover aimed-warning volley during the Adriatic Storm telegraph.
	boss_warning_time = 0.0
	spin_countdown = 0.0
	# Pause ordinary red-shot cooldown while the Storm is active.
	boss_fire_clock = maxf(boss_fire_clock, 1.4)
	storm_warning_time = STORM_WARNING_SECONDS
	play_arcade_sfx("storm_charge")
	storm_pulses_remaining = 3
	storm_pulse_time = 0.0


func fire_adriatic_storm_pulse() -> void:
	# Solid curtain of close-spaced bullets, with ONE intentionally open corridor.
	# The 16px horizontal spacing is smaller than the player's 52px collision diameter.
	# This prevents the player from squeezing through any other part of the wall.
	var lanes := maxi(1,int(ceil(W/80.0)))
	var safe_x := (float(storm_safe_lane)+.5)*W/float(lanes)
	var columns := int(ceil(W/STORM_BULLET_SPACING))
	for column in range(columns+1):
		var bullet_x := W*float(column)/float(columns)
		if absf(bullet_x - safe_x) < STORM_SAFE_HALF_WIDTH:
			continue
		radial_bullets.append({
			"pos": Vector2(bullet_x, boss_attack_origin(Vector2(0,38)).y),
			"velocity": Vector2(0.0, 420.0),
			"color": Color(0.42, 0.85, 1.0)
		})


func fire_drowned_horizontal_wave() -> void:
	# A horizontal row with one safe opening, descending toward the player.
	var safe_center: float = clampf(player_x + randf_range(-85.0, 85.0), 100.0, W - 100.0)
	var columns := int(ceil(W/DROWNED_WAVE_SPACING))
	for column in range(columns+1):
		var bullet_x := W*float(column)/float(columns)
		if absf(bullet_x - safe_center) <= DROWNED_WAVE_GAP_HALF_WIDTH:
			continue
		radial_bullets.append({
			"pos": Vector2(bullet_x, boss_attack_origin(Vector2(0,55)).y),
			"velocity": Vector2(0.0, 335.0 if boss_phase == 1 else 385.0),
			"color": Color(0.13, 0.75, 1.0)
		})


func fire_radial_barrage(origin: Vector2) -> void:
	if MINIBOSS_ATTACKS.applies(self):
		MINIBOSS_ATTACKS.fire(self,origin)
		return
	# 360-degree ring with two deliberate, wider dodge corridors.
	# Aim one corridor near the player and offset another to provide a choice.
	var aimed_angle := (Vector2(player_x, PLAYER_Y) - origin).angle()
	var second_gap := aimed_angle + 0.62
	for i in range(SPIN_PROJECTILES):
		var angle := TAU * float(i) / float(SPIN_PROJECTILES)
		var near_player_gap := absf(wrapf(angle - aimed_angle, -PI, PI)) < SPIN_GAP_PRIMARY
		var secondary_gap := absf(wrapf(angle - second_gap, -PI, PI)) < SPIN_GAP_SECONDARY
		if near_player_gap or secondary_gap:
			continue
		var speed := (390.0 if boss_phase == 1 else 450.0) if level == CROATIA_FINAL_LEVEL else (350.0 if boss_phase == 1 else 410.0)
		var velocity := Vector2(cos(angle), sin(angle)) * speed
		radial_bullets.append({"pos": origin, "velocity": velocity})

func swept_hit_fraction(from_pos: Vector2, to_pos: Vector2, target_before: Vector2, target_after: Vector2, radius: float) -> float:
	# Continuous collision detection: check bullet travel RELATIVE to enemy motion.
	# Returns the earliest entry fraction [0..1], or -1 if it misses.
	var start: Vector2 = from_pos - target_before
	var movement: Vector2 = (to_pos - from_pos) - (target_after - target_before)
	var a: float = movement.length_squared()
	var c: float = start.length_squared() - radius * radius
	if c <= 0.0:
		return 0.0
	if a <= 0.00001:
		return -1.0
	var b: float = 2.0 * start.dot(movement)
	var discriminant: float = b * b - 4.0 * a * c
	if discriminant < 0.0:
		return -1.0
	var t: float = (-b - sqrt(discriminant)) / (2.0 * a)
	return t if t >= 0.0 and t <= 1.0 else -1.0

func award_enemy_kill(index: int) -> void:
	if index < 0 or index >= enemies.size():
		return
	COMBAT_PROGRESS.credit(self,enemies[index])
	var enemy_pos: Vector2 = enemies[index]["pos"]
	var defeated_kind: int = int(enemies[index]["kind"])
	spawn_enemy_destruction(enemies[index])
	enemies.remove_at(index)
	kills += 1
	total_kills += 1
	try_drop_double_shot(enemy_pos)
	score += (int(SERBIA.STATS[defeated_kind]["score"]) if defeated_kind >= 10 else (int(MACEDONIA.ENEMY_STATS[defeated_kind]["score"]) if defeated_kind >= 6 else (int(BOSNIA_ENEMY_STATS[defeated_kind]["score"]) if defeated_kind >= 3 else 100))) * score_multiplier()
	if total_kills % 30 == 0:
		drop_score_multiplier(enemy_pos)
	scrap += int(SERBIA.STATS[defeated_kind]["scrap"]) if defeated_kind >= 10 else int(MACEDONIA.ENEMY_STATS[defeated_kind]["scrap"]) if defeated_kind >= 6 else (int(BOSNIA_ENEMY_STATS[defeated_kind]["scrap"]) if defeated_kind >= 3 else 12)
	var region_density := CAMPAIGN_DENSITY.CROATIA_MULTIPLIER
	if level == BRIMSTONE.LEVEL: region_density = CAMPAIGN_DENSITY.MONTENEGRO_MULTIPLIER
	elif in_bosnia(): region_density = CAMPAIGN_DENSITY.BOSNIA_MULTIPLIER
	elif in_serbia(): region_density = CAMPAIGN_DENSITY.SERBIA_MULTIPLIER
	elif in_macedonia(): region_density = CAMPAIGN_DENSITY.MACEDONIA_MULTIPLIER
	if randf() < CAMPAIGN_DENSITY.scrap_pickup_chance(region_density):
		drop_scrap(enemy_pos, 1)


func spawn_enemy_destruction(enemy: Dictionary, boss_enemy: bool = false) -> void:
	CACHED_COMBAT_ART.prepare()
	# One entry point for deaths; no gameplay RNG and no live enemy retained.
	var pos: Vector2 = enemy["pos"]
	var kind := int(enemy.get("kind", 0))
	if not boss_enemy:
		play_arcade_sfx("armor_destroy" if has_reactive_armor(enemy) or kind == 14 else "destroy")
	if not boss_enemy and has_reactive_armor(enemy):
		# Armor damage already detached the lost plates and spawned impact sparks.
		# Reuse its final burst/shards instead of adding a second explosion.
		spawn_reactive_armor_destruction(pos, is_croatian_tank(enemy),int(enemy["kind"]) in [7,11], ENEMY_VISUALS.scale_for(kind,is_croatian_tank(enemy)))
		if not int(enemy["kind"]) in [7,11]: return
	var colors := [Color(0.2, 0.7, 0.95), Color(1.0, 0.32, 0.2), Color(0.48, 0.91, 0.18),
		Color(0.12, 0.8, 0.78), Color(1.0, 0.5, 0.25), Color(0.85, 0.4, 1.0)]
	var tint: Color = colors[clampi(kind, 0, colors.size() - 1)]
	var effect_scale := 1.0 if boss_enemy else ENEMY_VISUALS.scale_for(kind,is_croatian_tank(enemy))
	if boss_enemy:
		effect_scale = 3.0 if level in [CROATIA_FINAL_LEVEL, BOSNIA_FINAL_LEVEL] else 2.0
		if in_bosnia():
			tint = Color(0.14, 0.48, 0.57)
		elif level == CROATIA_FINAL_LEVEL:
			tint = Color(0.17, 0.38, 0.51)
		else:
			tint = {"ZADAR": Color(0.14, 0.58, 0.61), "RIJEKA": Color(0.37, 0.48, 0.68),
				"SPLIT": Color(0.70, 0.38, 0.22), "OSIJEK": Color(0.32, 0.59, 0.23)}.get(city_name(), Color(0.12, 0.48, 0.51))
		if in_macedonia():
			var id := MACEDONIA.city(level,nm_route)
			effect_scale = 3.7 if id == 3 else 2.3
			tint = [Color(.76,.48,.22),Color(.52,.30,.73),Color(.60,.27,.48),Color(.95,.63,.23)][id]
	elif kind >= 6 and kind <= 9: tint = [Color(.18,.65,.68),Color(.75,.48,.22),Color(.63,.37,.76),Color(.62,.30,.70)][kind-6]
	elif kind >= 10: tint = [Color(.2,.7,.73),Color(.76,.61,.3),Color(.8,.42,.32),Color(.6,.45,.84)][clampi(kind-10,0,3)]
	if boss_enemy and in_serbia(): tint = [Color(.72,.60,.34),Color(.2,.68,.88),Color(.94,.43,.22)][SERBIA.city(level,sr_route)]
	if boss_enemy:
		# Final shockwave diameter follows the hull width, capped independently
		# of sprite scale so tall bosses cannot obscure the entire arena.
		effect_scale = minf(3.0,W*float(BOSS_VISUALS.profile(self).fraction)/140.0)
	var debris := 4 if level >= BRIMSTONE.LEVEL and enemies.size()+destruction_effects.size() > 32 else 8
	var lifetime := 1.45 if boss_enemy and level == MACEDONIA.LAST else (1.1 if boss_enemy else .65)
	destruction_effects.append({"pos": pos, "time": lifetime,
		"duration": lifetime, "scale": effect_scale,
		"color": tint, "pieces": (18 if level == MACEDONIA.LAST else 12) if boss_enemy else debris, "seed": pos.x * 0.013 + pos.y * 0.017 + float(kind)})
	if boss_enemy: MINIBOSS_ART.tag_death(self,destruction_effects.back())
	if not boss_enemy:
		var effect: Dictionary = destruction_effects.back()
		effect["directions"] = PackedVector2Array()
		for piece in range(int(effect.pieces)): effect.directions.append(Vector2.from_angle(piece*TAU/int(effect.pieces)+float(effect.seed)))
	if not boss_enemy and kind in [10,12,13]: destruction_effects.back()["sr_kind"] = kind
	while destruction_effects.size() > (72 if level == BRIMSTONE.LEVEL else MAX_DESTRUCTION_EFFECTS):
		destruction_effects.pop_front()


func update_destruction_effects(delta: float) -> void:
	for i in range(destruction_effects.size() - 1, -1, -1):
		destruction_effects[i]["time"] = float(destruction_effects[i]["time"]) - delta
		if float(destruction_effects[i]["time"]) <= 0.0:
			destruction_effects.remove_at(i)


func draw_destruction_burst(pos: Vector2, fade: float, effect_scale: float, glow: Color, rim: Color) -> void:
	if not boss_active and not FINALE.active(self):
		CACHED_COMBAT_ART.burst(self,pos,fade,effect_scale,glow,rim)
		return
	var radius := (18.0 + (1.0 - fade) * 52.0) * effect_scale
	draw_circle(pos, radius * 0.7, Color(glow.r, glow.g, glow.b, fade * fade * 0.35))
	draw_arc(pos, radius, 0.0, TAU, 40, Color(rim.r, rim.g, rim.b, fade), (4.0 * fade + 1.0) * effect_scale, true)
	draw_circle(pos, 24.0 * fade * effect_scale, Color(0.75, 0.97, 1.0, fade * fade * 0.8))


func draw_enemy_destructions() -> void:
	for effect in destruction_effects:
		if effect.has("miniboss_art"): MINIBOSS_ART.destruction(self,effect)
		if effect.has("sr_kind"):
			SR_ART.ROSTER.destruction(self,effect)
			continue
		if effect.has("directions"):
			CACHED_COMBAT_ART.death(self,effect)
			continue
		var pos: Vector2 = effect["pos"]
		var duration: float = effect["duration"]
		var age := duration - float(effect["time"])
		var fade := clampf(float(effect["time"]) / duration, 0.0, 1.0)
		var effect_scale: float = effect["scale"]
		var tint: Color = effect["color"]
		draw_destruction_burst(pos, fade, effect_scale, tint, tint.lightened(0.35))
		if effect.has("miniboss_art"): continue
		var pieces: int = effect["pieces"]
		for piece in range(pieces):
			var angle := float(piece) * TAU / float(pieces) + float(effect["seed"])
			var direction := Vector2(cos(angle), sin(angle))
			var velocity := direction * (75.0 + float(piece % 3) * 28.0) * effect_scale
			var shard_pos := pos + direction * 12.0 * effect_scale + velocity * age + Vector2(0, 130.0 * age * age)
			var spin := angle + age * (-7.0 if piece % 2 == 0 else 7.0)
			var axis_x := Vector2(cos(spin), sin(spin)) * 4.0 * effect_scale
			var axis_y := Vector2(-sin(spin), cos(spin)) * 7.0 * effect_scale
			var shard := PackedVector2Array([shard_pos - axis_x - axis_y, shard_pos + axis_x - axis_y * 0.6,
				shard_pos + axis_x * 0.5 + axis_y, shard_pos - axis_x + axis_y * 0.4])
			draw_colored_polygon(shard, Color(tint.r, tint.g, tint.b, minf(1.0, fade * 2.0)))
			draw_line(shard[0], shard[1], Color(1.0, 0.9, 0.68, fade), 1.5, true)
			var spark_pos := pos + velocity * age * 1.6
			draw_line(spark_pos, spark_pos - direction * 9.0 * effect_scale, Color(1.0, 0.86, 0.5, fade * fade), 2.0, true)


func armor_fragment_offset(plate: int, shell_segments: int = 3, croatian_shell: bool = false) -> Vector2:
	if croatian_shell:
		var angle := -PI / 2.0 + (float(plate) + 0.5) * TAU / float(maxi(1, shell_segments))
		return Vector2(cos(angle), sin(angle)) * 14.0
	return Vector2(-15.0 + float(plate) * 15.0, -6.0)


func spawn_armor_fragments(tank_pos: Vector2, old_armor: int, new_armor: int, weapon_fx: String, enhanced_armor: bool = false, croatian_shell: bool = false, shell_segments: int = 3, sentinel_shell: bool = false, size_scale: float = 1.0) -> void:
	# Detach exactly the plates that were removed; visual only, no collisions.
	for plate in range(new_armor, old_armor):
		var offset := armor_fragment_offset(plate, shell_segments, croatian_shell)
		if sentinel_shell: offset = Vector2.from_angle(-PI/2+(float([2,5,0,3,1,4][plate])+.5)*TAU/6)*26
		offset *= size_scale
		# Croatia had no fragment RNG before: keep drop/path/attack RNG untouched.
		var velocity: Vector2
		var fragment_rotation: float
		var spin: float
		if croatian_shell:
			velocity = Vector2(offset.x * 8.0, -150.0 + offset.y * 3.0)
			fragment_rotation = float(plate) * 0.37
			spin = -7.0 if plate % 2 == 0 else 7.0
		else:
			velocity = Vector2(randf_range(-130.0, 130.0), randf_range(-220.0, -95.0))
			fragment_rotation = randf_range(-0.2, 0.2)
			spin = randf_range(-9.0, 9.0)
		if enhanced_armor:
			velocity.x = (-1.0 if offset.x < 0.0 else 1.0) * maxf(absf(velocity.x), 65.0)
		armor_fragments.append({
			"pos": tank_pos + offset,
			"velocity": velocity,
			"rotation": fragment_rotation,
			"spin": spin,
			"time": 0.55,
			"fx": weapon_fx,
			"enhanced": enhanced_armor,
			"size_scale": size_scale
		})
		if croatian_shell:
			armor_fragments.back()["croatian_shell"] = true
		if sentinel_shell:
			armor_fragments.back()["sentinel_shell"] = true
			armor_fragments.back()["rotation"] = offset.angle()
	# Keep draw/update overhead predictable during large waves.
	while armor_fragments.size() > 72:
		armor_fragments.pop_front()


func is_croatian_tank(enemy: Dictionary) -> bool:
	return (not in_bosnia() or level == BRIMSTONE.LEVEL) and int(enemy["kind"]) == 1


func has_reactive_armor(enemy: Dictionary) -> bool:
	return is_croatian_tank(enemy) or int(enemy["kind"]) in [7,11] or (in_bosnia() and int(enemy["kind"]) == 4)


func coral_colossus_draw_position(enemy: Dictionary) -> Vector2:
	var pos: Vector2 = enemy["pos"]
	if not has_reactive_armor(enemy):
		return pos
	var shock := float(enemy.get("armor_shock", 0.0))
	if shock > 0.0:
		var elapsed := CORAL_ARMOR_SHOCK_SECONDS - shock
		var strength := shock / CORAL_ARMOR_SHOCK_SECONDS
		var size_scale := ENEMY_VISUALS.scale_for(int(enemy["kind"]),is_croatian_tank(enemy))
		return pos + Vector2(cos(elapsed * 160.0) * 3.5, sin(elapsed * 125.0) * 2.0) * strength * size_scale
	return pos


func spawn_coral_armor_feedback(enemy: Dictionary, old_armor: int, remaining: int, croatian_shell: bool = false, shell_segments: int = 3, sentinel_shell: bool = false) -> void:
	# No gameplay RNG: changing these visuals must not change drops or pathing.
	enemy["armor_shock"] = CORAL_ARMOR_SHOCK_SECONDS
	var pos: Vector2 = enemy["pos"]
	var visual_scale := ENEMY_VISUALS.scale_for(int(enemy["kind"]),is_croatian_tank(enemy))
	for plate in range(remaining, old_armor):
		var plate_pos := pos + armor_fragment_offset(plate, shell_segments, croatian_shell)*visual_scale
		if sentinel_shell: plate_pos = pos+Vector2.from_angle(-PI/2+(float([2,5,0,3,1,4][plate])+.5)*TAU/6)*26*visual_scale
		for spark in range(6):
			var angle := float(spark) * TAU / 6.0 + float(plate) * 0.7
			coral_armor_sparks.append({"pos": plate_pos, "velocity": Vector2(cos(angle), sin(angle)) * (70.0 + float(spark % 3) * 35.0)*visual_scale, "time": 0.22,"size_scale":visual_scale})
			if croatian_shell:
				coral_armor_sparks.back()["croatian_shell"] = true
			if sentinel_shell: coral_armor_sparks.back()["sentinel_shell"] = true
	while armor_fragments.size() > 72:
		armor_fragments.pop_front()
	while coral_armor_sparks.size() > 144:
		coral_armor_sparks.pop_front()
	while coral_energy_flashes.size() > 16:
		coral_energy_flashes.pop_front()


func spawn_reactive_armor_destruction(pos: Vector2, croatian_shell: bool, sentinel_shell: bool = false, size_scale: float = 1.0) -> void:
	coral_energy_flashes.append({"pos": pos, "time": 0.36,"size_scale":size_scale})
	if sentinel_shell:
		coral_energy_flashes.back()["sentinel_shell"] = true
		while coral_energy_flashes.size() > 16: coral_energy_flashes.pop_front()
		return # Six plates already detach at their thresholds; do not detach them again.
	if croatian_shell:
		coral_energy_flashes.back()["croatian_shell"] = true
	for shard in range(6):
		var angle := float(shard) * TAU / 6.0
		armor_fragments.append({"pos": pos + Vector2(cos(angle), sin(angle)) * 20.0 * size_scale,
			"velocity": Vector2(cos(angle) * 175.0, -170.0 + sin(angle) * 95.0) * size_scale,
			"rotation": angle, "spin": -7.0 if shard % 2 == 0 else 7.0,
			"time": 0.7, "fx": "arc", "enhanced": true, "size_scale": size_scale})
		if croatian_shell:
			armor_fragments.back()["croatian_shell"] = true
	while armor_fragments.size() > 72:
		armor_fragments.pop_front()
	while coral_energy_flashes.size() > 16:
		coral_energy_flashes.pop_front()


func update_coral_armor_feedback(delta: float) -> void:
	for enemy in enemies:
		if has_reactive_armor(enemy) and enemy.has("armor_shock"):
			enemy["armor_shock"] = maxf(0.0, float(enemy["armor_shock"]) - delta)
	for i in range(coral_armor_sparks.size() - 1, -1, -1):
		var spark: Dictionary = coral_armor_sparks[i]
		spark["time"] = float(spark["time"]) - delta
		if float(spark["time"]) <= 0.0:
			coral_armor_sparks.remove_at(i)
			continue
		spark["pos"] = Vector2(spark["pos"]) + Vector2(spark["velocity"]) * delta
		spark["velocity"] = Vector2(spark["velocity"]) + Vector2(0.0, 160.0) * delta
	for i in range(coral_energy_flashes.size() - 1, -1, -1):
		coral_energy_flashes[i]["time"] = float(coral_energy_flashes[i]["time"]) - delta
		if float(coral_energy_flashes[i]["time"]) <= 0.0:
			coral_energy_flashes.remove_at(i)


func draw_coral_armor_feedback() -> void:
	for spark in coral_armor_sparks:
		var pos: Vector2 = spark["pos"]
		var fade := clampf(float(spark["time"]) / 0.22, 0.0, 1.0)
		var size_scale := float(spark.get("size_scale",1.0))
		var spark_color := Color(1.0, 0.58, 0.30, fade) if bool(spark.get("croatian_shell", false)) else Color(0.7, 0.96, 1.0, fade)
		if spark.get("sentinel_shell",false): spark_color = Color(1,.76,.28,fade)
		if not boss_active and not FINALE.active(self): CACHED_COMBAT_ART.line(self,pos,pos-Vector2(spark.velocity).normalized()*7*size_scale,2*size_scale,spark_color)
		else: draw_line(pos, pos - Vector2(spark["velocity"]).normalized() * 7.0*size_scale, spark_color, 2.0*size_scale, true)
		CACHED_COMBAT_ART.circle(self,pos, 2.0*size_scale, Color(1.0, 0.82, 0.4, fade))
	for flash in coral_energy_flashes:
		var pos: Vector2 = flash["pos"]
		var fade := clampf(float(flash["time"]) / 0.36, 0.0, 1.0)
		var croatian_shell := bool(flash.get("croatian_shell", false))
		CACHED_COMBAT_ART.burst(self,pos, fade, float(flash.get("size_scale",1.0)), Color(1,.68,.2) if flash.get("sentinel_shell",false) else (Color(1.0, 0.24, 0.12) if croatian_shell else Color(0.12, 0.7, 1.0)),
			Color(1.0, 0.65, 0.32) if croatian_shell else Color(0.3, 0.92, 1.0))


func update_armor_fragments(delta: float) -> void:
	for i in range(armor_fragments.size() - 1, -1, -1):
		var fragment: Dictionary = armor_fragments[i]
		var remaining: float = float(fragment["time"]) - delta
		if remaining <= 0.0:
			armor_fragments.remove_at(i)
			continue
		fragment["time"] = remaining
		fragment["pos"] = Vector2(fragment["pos"]) + Vector2(fragment["velocity"]) * delta
		fragment["velocity"] = Vector2(fragment["velocity"]) + Vector2(0.0, 390.0) * delta
		fragment["rotation"] = float(fragment["rotation"]) + float(fragment["spin"]) * delta
		armor_fragments[i] = fragment


func draw_armor_fragments() -> void:
	for fragment in armor_fragments:
		if not boss_active and not FINALE.active(self) and float(fragment.get("size_scale",1.0)) in CACHED_COMBAT_ART.PLATE_SCALES:
			CACHED_COMBAT_ART.armor(self,fragment)
			continue
		var pos: Vector2 = fragment["pos"]
		var fade: float = clampf(float(fragment["time"]) / 0.20, 0.0, 1.0)
		var angle: float = float(fragment["rotation"])
		var axis_x: Vector2 = Vector2(cos(angle), sin(angle))
		var axis_y: Vector2 = Vector2(-sin(angle), cos(angle))
		var croatian_shell := bool(fragment.get("croatian_shell", false))
		var size_scale := float(fragment.get("size_scale",1.0))
		if croatian_shell:
			axis_x *= 0.72 * size_scale
			axis_y *= 0.60 * size_scale
		else:
			axis_x *= size_scale
			axis_y *= size_scale
		var corners := PackedVector2Array([
			pos - axis_x * 7.0 - axis_y * 12.0,
			pos + axis_x * 7.0 - axis_y * 12.0,
			pos + axis_x * 7.0 + axis_y * 12.0,
			pos - axis_x * 7.0 + axis_y * 12.0
		])
		if bool(fragment.get("enhanced", false)):
			# Jagged fracture edge and a bright exposed inner seam.
			corners = PackedVector2Array([pos - axis_x * 7.0 - axis_y * 12.0,
				pos + axis_x * 7.0 - axis_y * 9.0, pos + axis_x * 3.0,
				pos + axis_x * 7.0 + axis_y * 6.0, pos - axis_x * 7.0 + axis_y * 12.0])
		draw_colored_polygon(corners, Color(.68,.43,.19,fade) if fragment.get("sentinel_shell",false) else (Color(0.81, 0.20, 0.16, fade) if croatian_shell else Color(0.92, 0.40, 0.23, fade)))
		if bool(fragment.get("enhanced", false)):
			draw_polyline(corners, Color(.95,.76,.38,fade) if fragment.get("sentinel_shell",false) else (Color(1.0, 0.57, 0.36, fade) if croatian_shell else Color(1.0, 0.76, 0.48, fade)), 1.5, true)
		var fx: String = String(fragment["fx"])
		var spark_color: Color = Color(0.42, 0.86, 1.0, fade) if fx == "arc" else (Color(0.39, 1.0, 0.55, fade) if fx == "plasma" else Color(1.0, 0.74, 0.40, fade))
		draw_line(pos, pos - Vector2(fragment["velocity"]).normalized() * 10.0 * size_scale, spark_color, 2.5 * size_scale, true)


func reset_brimstone_skill() -> void:
	brimstone_active = false
	brimstone_time = 0.0
	brimstone_blast_queue.clear()

func persist_brimstone_charge() -> void:
	# Update only the resource field in the existing checkpoint. Never change its
	# boss/mission/route semantics, and never write per kill during dense hordes.
	if debug_run or debug_session_active() or campaign_loading or brimstone_trial_stage > 0: return
	if state == "main_menu" or state.begins_with("menu_"): return # No campaign has been loaded here.
	var config := ConfigFile.new()
	if config.load(campaign_save_path()) != OK or decode_campaign_save(config).is_empty(): return
	if config.get_value("campaign","brimstone_charge",0) == brimstone_charge: return
	config.set_value("campaign","brimstone_charge",brimstone_charge)
	if config.save(campaign_save_path()) != OK: push_warning("Could not save BRIMSTONE charge")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		persist_brimstone_charge()
		save_video_settings()

func activate_brimstone() -> bool:
	if not COMBAT_PROGRESS.activate(self): return false
	play_arcade_sfx("brimstone_ignite")
	return true

func update_brimstone_skill(delta: float) -> void:
	COMBAT_PROGRESS.update(self,delta)

func apply_direct_weapon_damage(index: int, base_damage: float, armor_damage: int, fx: String, enhanced: bool) -> void:
	apply_enemy_weapon_damage(index, base_damage * (BRIMSTONE_MULTIPLIER if enhanced else 1.0), armor_damage, fx, base_damage if enhanced else 0.0)

func queue_brimstone_blast(pos: Vector2, base_damage: float) -> void:
	if base_damage <= 0.0:
		return
	brimstone_blast_queue.append({"pos": pos, "damage": base_damage * 0.30})

func process_brimstone_blasts() -> void:
	# FIFO, eight small area queries per frame. No damage is dropped; excess work
	# waits until the next frame. Splash never carries direct-hit provenance.
	for event in range(mini(BRIMSTONE_BLASTS_PER_FRAME, brimstone_blast_queue.size())):
		var blast: Dictionary = brimstone_blast_queue.pop_front()
		var pos: Vector2 = blast["pos"]
		play_arcade_sfx("blast")
		brimstone_impacts.append({"pos": pos, "time": 0.30})
		while brimstone_impacts.size() > 16:
			brimstone_impacts.pop_front()
		for index in range(enemies.size() - 1, -1, -1):
			if pos.distance_squared_to(Vector2(enemies[index]["pos"])) <= BRIMSTONE_RADIUS * BRIMSTONE_RADIUS:
				apply_enemy_weapon_damage(index, float(blast["damage"]), 0, "brimstone")

func draw_brimstone_skill_hud() -> void:
	COMBAT_PROGRESS.hud(self)

func apply_enemy_weapon_damage(target_index: int, damage: float, armor_damage: int, weapon_fx: String = "normal", brimstone_base: float = 0.0) -> void:
	if target_index < 0 or target_index >= enemies.size():
		return
	if int(enemies[target_index]["kind"]) == 4:
		var old_armor: int = int(enemies[target_index].get("armor_left", 3))
		var remaining: int = 0 if god_mode else maxi(0, old_armor - armor_damage)
		if remaining < old_armor:
			spawn_armor_fragments(Vector2(enemies[target_index]["pos"]), old_armor, remaining, weapon_fx, in_bosnia(), false, 3, false, ENEMY_VISUALS.scale_for(4,true))
			if in_bosnia():
				spawn_coral_armor_feedback(enemies[target_index], old_armor, remaining)
		enemies[target_index]["armor_left"] = remaining
		if remaining > 0:
			explosions.append({"pos": Vector2(enemies[target_index]["pos"]), "time": 0.18})
		elif remaining == 0:
			enemies[target_index]["hp"] = 0.0
			queue_brimstone_blast(Vector2(enemies[target_index]["pos"]), brimstone_base)
			award_enemy_kill(target_index)
		return
	var old_hp := float(enemies[target_index]["hp"])
	enemies[target_index]["hp"] = 0.0 if god_mode else float(enemies[target_index]["hp"]) - damage
	if FINALE.active(self) and int(enemies[target_index]["kind"]) == 14: FINALE.tentacle_feedback(self,enemies[target_index],old_hp)
	if (is_croatian_tank(enemies[target_index]) or int(enemies[target_index]["kind"]) in [7,11]) and float(enemies[target_index]["hp"]) < old_hp:
		var sentinel := int(enemies[target_index]["kind"]) in [7,11]
		if sentinel: enemies[target_index]["armor_shock"] = CORAL_ARMOR_SHOCK_SECONDS
		var physical_max := maxf(1,float(enemies[target_index].get("visual_armor_max_hp", old_hp)))
		var shell_max := 6 if sentinel else maxi(1,ceili(physical_max))
		var old_shell := SR_ART.plates(old_hp,physical_max) if int(enemies[target_index]["kind"]) == 11 else (MACEDONIA.sentinel_plates(old_hp,physical_max) if sentinel else clampi(ceili(old_hp),0,shell_max))
		var remaining_shell := SR_ART.plates(float(enemies[target_index]["hp"]),physical_max) if int(enemies[target_index]["kind"]) == 11 else (MACEDONIA.sentinel_plates(float(enemies[target_index]["hp"]),physical_max) if sentinel else clampi(ceili(float(enemies[target_index]["hp"])),0,shell_max))
		if remaining_shell < old_shell:
			spawn_armor_fragments(Vector2(enemies[target_index]["pos"]), old_shell, remaining_shell, weapon_fx, true, true, shell_max,sentinel,ENEMY_VISUALS.scale_for(int(enemies[target_index]["kind"]) if sentinel else 1,sentinel))
			spawn_coral_armor_feedback(enemies[target_index], old_shell, remaining_shell, true, shell_max,sentinel)
	if float(enemies[target_index]["hp"]) <= 0.0:
		queue_brimstone_blast(Vector2(enemies[target_index]["pos"]), brimstone_base)
		award_enemy_kill(target_index)


func apply_boss_weapon_damage(bullet: Dictionary) -> void:
	if boss.is_empty(): return
	MINIBOSS_ART.impact(self)
	var previous_hp: float = boss.hp
	if god_mode:
		# QA one-shot: bypass the remaining shield and defeat any boss instantly.
		boss_shields = 0
		boss_shield_hp = 0.0
		boss_shield_round = 2
		boss["hp"] = 0.0
	elif boss_shield_hp > 0.0:
		# Shield HP is 70% of the boss's max HP. Each hit removes
		# weapon damage from the shield, not an entire ring.
		boss_shield_hp = maxf(0.0, boss_shield_hp - (float(bullet["boss_damage"]) * (BRIMSTONE_MULTIPLIER if bullet.get("brimstone", false) else 1.0)))
		play_arcade_sfx("shield_hit" if boss_shield_hp > 0.0 else "shield_break")
		var total_layers := 2
		boss_shields = ceili(float(total_layers) * boss_shield_hp / boss_shield_max_hp) if boss_shield_hp > 0.0 else 0
	else:
		play_arcade_sfx("hit")
		boss["hp"] = maxf(0.0, float(boss["hp"]) - (float(bullet["boss_damage"]) * (BRIMSTONE_MULTIPLIER if bullet.get("brimstone", false) else 1.0)))
	if in_serbia(): SR_COMBAT.boss_armor_damage(self,previous_hp)
	if boss_shields == 0 and float(boss["hp"]) <= 0.0:
		if level <= 50: city_boss_defeated_level = level
		COMBAT_PROGRESS.credit(self,boss,true)
		play_arcade_sfx("boss")
		score += 2500 * score_multiplier()
		if level == BOSNIA_FINAL_LEVEL:
			# Six collectible scrap tokens replace the immediate 300 Scrap grant.
			for token in range(6):
				drops.append({"pos": Vector2(clampf(float(boss["pos"].x) + (float(token) - 2.5) * 34.0, 35.0, W - 35.0), 320.0 - float(token % 2) * 22.0), "kind": "scrap", "value": 50, "fall_speed": 95.0 + float(token % 3) * 14.0})
			drop_white_orb(Vector2(boss["pos"]))
		else:
			scrap += 300
		if level == MACEDONIA.LAST:
			ORB_PROGRESS.drop(self,Vector2(boss["pos"]))
		elif level == CROATIA_FINAL_LEVEL:
			drop_white_orb(Vector2(boss["pos"]))
		elif level != BOSNIA_FINAL_LEVEL and not in_macedonia() and not in_serbia():
			drop_life_orb(Vector2(boss["pos"]))
		queue_brimstone_blast(Vector2(boss["pos"]), float(bullet["boss_damage"]) if bullet.get("brimstone", false) else 0.0)
		spawn_enemy_destruction(boss, true)
		boss.clear()

func resolve_arc_pulse(bullet: Dictionary) -> void:
	if bullet.get("resolved",false): return
	bullet["resolved"] = true
	var muzzle: Vector2 = bullet["pos"]
	var enhanced: bool = bullet.get("brimstone",false)
	var pulse_seed: float = bullet["seed"]
	var first := -1
	var best := INF
	if boss_active and not boss.is_empty():
		var pos: Vector2 = boss["pos"]
		var boundary_hit := boss_hit_fraction(muzzle,pos)
		var impact := muzzle.lerp(pos,boundary_hit) if boundary_hit >= 0 else pos
		var forward := muzzle.y-impact.y
		if forward > 0 and forward <= ARC_FORWARD_RANGE and absf(pos.x-muzzle.x) <= maxf(36,forward*.18)+boss_shield_radius():
			arc_lightning_effects.append({"from":muzzle,"to":impact,"time":ARC_PULSE_SECONDS,"duration":ARC_PULSE_SECONDS,"seed":pulse_seed,"brimstone":enhanced})
			add_arc_flash(impact)
			apply_boss_weapon_damage(bullet)
			return
	elif not boss_active:
		for i in range(enemies.size()):
			var pos: Vector2 = enemies[i]["pos"]
			var forward := muzzle.y-pos.y
			if float(enemies[i]["hp"]) <= 0 or pos.x < 20 or pos.x > W-20 or pos.y < 120 or forward <= 0 or forward > ARC_FORWARD_RANGE: continue
			if absf(pos.x-muzzle.x) > maxf(36,forward*.18): continue
			var distance := muzzle.distance_squared_to(pos)
			if distance < best:
				best = distance
				first = i
	if first >= 0: arc_chain_impact(first,enhanced,muzzle,pulse_seed)
	else:
		arc_lightning_effects.append({"from":muzzle,"to":muzzle-Vector2(0,ARC_FORWARD_RANGE),"time":ARC_PULSE_SECONDS,"duration":ARC_PULSE_SECONDS,"seed":pulse_seed,"brimstone":enhanced,"empty":true})
	if first >= 0: play_arcade_sfx("hit")

func arc_chain_impact(first_index: int, enhanced: bool = false, muzzle: Vector2 = Vector2.INF, pulse_seed: float = 0.0) -> void:
	# Instant first hit (8), up to two jumps (6, 4.5); each link <=130px.
	var origin: Vector2 = Vector2.ZERO
	var already_hit: Array[Dictionary] = []
	for link in range(3):
		var target_index: int = first_index if link == 0 else -1
		if link > 0:
			var closest: float = ARC_CHAIN_RANGE
			for j in range(enemies.size()):
				var candidate: Vector2 = enemies[j]["pos"]
				if already_hit.any(func(e): return is_same(e,enemies[j])) or float(enemies[j]["hp"]) <= 0: continue
				if candidate.x < 20 or candidate.x > W-20 or candidate.y < 120 or candidate.y >= PLAYER_Y: continue
				var distance: float = origin.distance_to(candidate)
				if distance <= closest:
					closest = distance
					target_index = j
		if target_index < 0 or target_index >= enemies.size():
			break
		var target_pos: Vector2 = enemies[target_index]["pos"]
		if link > 0 or muzzle.is_finite():
			arc_lightning_effects.append({"from":muzzle if link == 0 else origin,"to":target_pos,"time":ARC_PULSE_SECONDS,"duration":ARC_PULSE_SECONDS,"seed":pulse_seed+link*47.31,"brimstone":enhanced})
			add_arc_flash(target_pos)
		already_hit.append(enemies[target_index])
		origin = target_pos
		var damage: float = 8.0 * pow(0.75, link)
		apply_direct_weapon_damage(target_index, damage, 2 if link == 0 else 1, "arc", enhanced)


func update_bullets(delta: float) -> void:
	for i in range(player_bullets.size() - 1, -1, -1):
		var bullet: Dictionary = player_bullets[i]
		if bullet.get("arc_pulse",false):
			bullet["age"] = float(bullet["age"])+maxf(0,delta)
			if bullet["age"] >= ARC_PULSE_SECONDS: player_bullets.remove_at(i)
			continue # One capacity token per pulse; damage already resolved once.
		var previous: Vector2 = bullet["pos"]
		var shot: Vector2 = previous + Vector2(bullet["velocity"]) * delta
		bullet["pos"] = shot
		if bullet.get("tesla",false):
			bullet["age"] = float(bullet.get("age",0))+delta
			if not boss_active:
				MAC_COMBAT.update_tesla(self,bullet,previous,shot)
				if bullet["age"] >= 1.6 or shot.y < -100: player_bullets.remove_at(i)
				continue
		var target_index := -1
		var first_hit := 2.0
		var boss_hit := false
		if boss_active and not boss.is_empty() and not (bullet.get("prism",false) and bullet["volley"]["boss"]):
			var projectile_radius := minf(90,14+float(bullet.get("age",0))*110) if bullet.get("tesla",false) else 0.0
			var hit_t := boss_hit_fraction(previous,shot,projectile_radius)
			if hit_t >= 0.0:
				boss_hit = true
				first_hit = hit_t
		elif not boss_active:
			# Use earliest collision along the path, not array order. Red front guards
			# intercept shots aimed at enemies behind them.
			for j in range(enemies.size()):
				var enemy: Dictionary = enemies[j]
				if enemy.get("nm_waiting",false): continue
				if bullet.get("prism",false) and MAC_COMBAT.seen(bullet,enemy): continue
				if bool(bullet.get("plasma", false)) and int(enemy.get("last_plasma_hit", -1)) == int(bullet.get("plasma_id", -2)):
					continue
				var target_previous: Vector2 = enemy.get("prev_pos", enemy["pos"])
				var target_current: Vector2 = enemy["pos"]
				var enemy_kind := int(enemy["kind"])
				var visual_hit_scale := ENEMY_VISUALS.scale_for(enemy_kind,is_croatian_tank(enemy))
				var hit_radius: float = (float(SERBIA.HIT_RADII[enemy_kind]) if enemy_kind >= 10 else (float(MACEDONIA.HIT_RADII.get(enemy_kind,29.0)) if enemy_kind >= 6 else (39.0 if enemy_kind == 4 else (33.0 if enemy_kind == 1 else 29.0)))) * visual_hit_scale
				var hit_t := swept_hit_fraction(previous, shot, target_previous, target_current, hit_radius)
				if hit_t >= 0.0 and hit_t < first_hit:
					first_hit = hit_t
					target_index = j
		var hit := boss_hit or target_index >= 0
		if hit:
			# Boss feedback also covers instantaneous Arc hits in apply_boss_weapon_damage.
			if not boss_hit: play_arcade_sfx("hit")
			var impact := previous.lerp(shot, first_hit)
			explosions.append({"pos": impact, "time": 0.16})
			if bullet.get("plasma",false):
				explosions.back()["plasma"] = true
				explosions.back()["time"] = .24
			if bullet.get("prism",false):
				if boss_hit: bullet["volley"]["boss"] = true
				else: bullet["volley"]["targets"].append(enemies[target_index])
			if boss_hit:
				if bool(bullet.get("arc", false)):
					arc_lightning_effects.append({"from": previous, "to": impact, "time": 0.23})
					add_arc_flash(impact)
				apply_boss_weapon_damage(bullet)
			else:
				if bool(bullet.get("arc", false)):
					arc_lightning_effects.append({"from": previous, "to": impact, "time": 0.23})
					add_arc_flash(impact)
					arc_chain_impact(target_index, bool(bullet.get("brimstone", false)))
				elif bool(bullet.get("plasma", false)):
					enemies[target_index]["last_plasma_hit"] = int(bullet["plasma_id"])
					apply_direct_weapon_damage(target_index, float(bullet["damage"]), int(bullet["armor_damage"]), "plasma", bool(bullet.get("brimstone", false)))
					pass # Plasma stops on first impact
				else:
					apply_direct_weapon_damage(target_index, float(bullet["damage"]), int(bullet["armor_damage"]), "normal", bool(bullet.get("brimstone", false)))
			MAC_COMBAT.split_prism(self,bullet,impact)
		if hit or shot.y < -20.0 or shot.x < -25.0 or shot.x > W + 25.0:
			player_bullets.remove_at(i)
	process_brimstone_blasts() # After direct hits: array removals cannot disturb Arc links.
	if level == BRIMSTONE.LEVEL and brimstone_trial_stage == 2 and brimstone_trial_remaining == 0:
		enemy_bullets.clear()
		radial_bullets.clear()
		return # The final kill wins before hostile shots in this same frame.
	for i in range(radial_bullets.size() - 1, -1, -1):
		var bullet: Dictionary = radial_bullets[i]
		if bullet.get("homing",false): MAC_COMBAT.steer_homing(self,bullet,delta)
		if (in_macedonia() or in_serbia()) and bullet.has("nm_curve"): bullet["velocity"] = Vector2(bullet["velocity"]).rotated(float(bullet["nm_curve"])*delta)
		var pos: Vector2 = bullet["pos"] + Vector2(bullet["velocity"]) * delta
		bullet["pos"] = pos
		if pos.x < -25.0 or pos.x > W + 25.0 or pos.y < -25.0 or pos.y > H + 25.0:
			radial_bullets.remove_at(i)
		elif pos.distance_to(Vector2(player_x, PLAYER_Y)) < 26.0:
			radial_bullets.remove_at(i)
			take_damage()
	for i in range(enemy_bullets.size() - 1, -1, -1):
		enemy_bullets[i].y += (240.0 + level * 18.0) * (BOSNIA_BOSS_RED_SPEED_FACTOR if boss_active and in_bosnia() else (BOSS_RED_PROJECTILE_SPEED_FACTOR if boss_active else REGULAR_ENEMY_PROJECTILE_SPEED_FACTOR)) * delta
		if enemy_bullets[i].y > H + 20.0:
			enemy_bullets.remove_at(i)
		elif enemy_bullets[i].distance_to(Vector2(player_x, PLAYER_Y)) < 24.0:
			enemy_bullets.remove_at(i)
			take_damage()

func take_damage() -> void:
	if FINALE.protected(self): return
	if debug_level_menu: return
	if state.begins_with("nm_"): return
	if state in ["montenegro_travel", "podgorica_intro"]:
		return
	if level == BRIMSTONE.LEVEL and (survival_complete or brimstone_trial_stage == 1 or brimstone_trial_stage >= 3 or (brimstone_trial_stage == 2 and brimstone_trial_remaining == 0)):
		return
	if lives <= 0: return
	if ability_time > 0.0:
		play_arcade_sfx("player_block")
		return
	if god_mode or invulnerable > 0.0:
		return
	lives -= 1
	# Each actual life loss removes one level from all three ship upgrades.
	speed_level = maxi(0, speed_level - 1)
	rate_level = maxi(0, rate_level - 1)
	extra_bullet_level = maxi(0, extra_bullet_level - 1)
	play_arcade_sfx("hurt")
	COMBAT_PROGRESS.downgrade(self)
	invulnerable = 1.7
	explosions.append({"pos": Vector2(player_x, PLAYER_Y), "time": 0.45})

func drop_scrap(pos: Vector2, amount: int) -> void:
	for i in range(amount):
		drops.append({"pos": pos + Vector2(randf_range(-25.0, 25.0), randf_range(-20.0, 20.0)), "value": 5 if amount == 1 else 10})

func drop_life_orb(pos: Vector2) -> void:
	# Four guardian lieutenants grant four uniquely colored parts of one life.
	var orb_index := (int(float(level) / 5.0) - 1) % 5
	if orb_index < 0 or orb_index >= 4:
		return
	drops.append({
		"pos": Vector2(clampf(pos.x, 65.0, W - 65.0), 350.0),
		"kind": "life_orb",
		"orb_index": orb_index,
		"fall_speed": 120.0
	})


func drop_white_orb(pos: Vector2) -> void:
	# The final Zone Guardian leaves a unique white trophy orb.
	drops.append({
		"pos": Vector2(clampf(pos.x, 65.0, W - 65.0), 350.0),
		"kind": "white_orb",
		"fall_speed": 100.0
	})


func secure_bosnia_white_orb() -> void:
	# The level 50 trophy is guaranteed even if its pickup falls off-screen.
	if bosnia_white_orb_secured:
		return
	bosnia_white_orb_secured = true
	if state == "boss_rewards" and level == BOSNIA_FINAL_LEVEL:
		final_dialogue_stage = 1
		final_dialogue_time = FINAL_DIALOGUE_LINE_SECONDS
		boss_reward_time = maxf(boss_reward_time, FINAL_DIALOGUE_LINE_SECONDS * 2.0)


func collect_life_orb(orb_index: int) -> void:
	var bit := 1 << orb_index
	if (collected_orb_mask & bit) != 0:
		return
	collected_orb_mask |= bit
	campaign_orbs_found_mask |= bit
	if collected_orb_mask == 15:
		lives += 1
		collected_orb_mask = 0 # Start a new four-color collection.
		explosions.append({"pos": Vector2(player_x, PLAYER_Y), "time": 0.5})


func pending_weapon_pickups() -> int:
	var count := 0
	for pickup in drops:
		if pickup.get("kind", "scrap") in ["single_shot", "double_shot", "triple_shot"]:
			count += 1
	return count


func try_drop_double_shot(pos: Vector2) -> void:
	# Weapon drops continue even when Double and Triple are already unlocked.
	if pending_weapon_pickups() >= MAX_WEAPON_PICKUPS_ON_SCREEN:
		return
	# Independent bonuses: small rare falling S/B cubes.
	var bonus_roll := randf()
	if bonus_roll < 0.015:
		drops.append({"pos": pos, "kind": "extra_speed", "fall_speed": 115.0})
	elif bonus_roll < 0.035:
		drops.append({"pos": pos, "kind": "extra_bullet", "fall_speed": 115.0})
	var kind := ""
	var weapon_roll := randf()
	if weapon_roll < 0.045:
		kind = "single_shot"
	elif damage_level < 3:
		single_shot_kills_since_drop += 1
		if kind == "" and (randf() < DOUBLE_DROP_CHANCE or single_shot_kills_since_drop >= DOUBLE_DROP_PITY_KILLS):
			kind = "double_shot"
	else:
		var chance := randf()
		if kind == "" and chance < TRIPLE_DROP_CHANCE:
			kind = "triple_shot"
		elif kind == "" and chance < TRIPLE_DROP_CHANCE + EXTRA_DOUBLE_DROP_CHANCE:
			kind = "double_shot"
	if kind.is_empty():
		return
	single_shot_kills_since_drop = 0
	drops.append({"kind": kind, "pos": pos, "fall_speed": 205.0})


func score_multiplier() -> int:
	# Stack additively: x2 plus x6 results in x8, never x12.
	var total := 0
	for bonus in active_multipliers:
		total += int(bonus["factor"])
	return maxi(1, total)

func multiplier_time_left() -> float:
	var remaining := 0.0
	for bonus in active_multipliers:
		remaining = maxf(remaining, float(bonus["time"]))
	return remaining

func drop_score_multiplier(pos: Vector2) -> void:
	var factor: int = [2, 4, 6].pick_random()
	drops.append({
		"pos": pos,
		"kind": "multiplier",
		"factor": factor,
		"fall_speed": 135.0
	})

func update_multiplier_timers(delta: float) -> void:
	for i in range(active_multipliers.size() - 1, -1, -1):
		active_multipliers[i]["time"] = float(active_multipliers[i]["time"]) - delta
		if float(active_multipliers[i]["time"]) <= 0.0:
			active_multipliers.remove_at(i)

func draw_weapon_pickup_ship(pos: Vector2, barrel_count: int, cube_color: Color) -> void:
	draw_rect(Rect2(pos.x - 16.0, pos.y - 16.0, 32.0, 32.0), cube_color.darkened(0.62))
	draw_rect(Rect2(pos.x - 13.0, pos.y - 13.0, 26.0, 26.0), cube_color)
	draw_rect(Rect2(pos.x - 13.0, pos.y - 13.0, 26.0, 3.0), cube_color.lightened(0.52))
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(0.0, -10.0), pos + Vector2(-6.0, 2.0),
		pos + Vector2(-10.0, 8.0), pos + Vector2(-3.0, 5.0),
		pos + Vector2(0.0, 9.0), pos + Vector2(3.0, 5.0),
		pos + Vector2(10.0, 8.0), pos + Vector2(6.0, 2.0)
	]), Color(0.76, 0.94, 1.0))
	draw_circle(pos + Vector2(0.0, 1.0), 2.5, Color(0.10, 0.27, 0.47))
	for barrel in range(barrel_count):
		var x: float = pos.x + (float(barrel) - float(barrel_count - 1) * 0.5) * 7.0
		draw_line(Vector2(x, pos.y - 12.0), Vector2(x, pos.y - 7.0), Color.WHITE, 2.0, true)


func show_weapon_pickup_name(weapon_name: String, pickup_color: Color) -> void:
	bonus_popups.append({"pos": Vector2(player_x, PLAYER_Y - 70.0), "time": 1.45, "label": weapon_name, "color": pickup_color})
	if bonus_popups.size() > 8:
		bonus_popups.pop_front()


func collect_standard_weapon_pickup(grade: int) -> void:
	if grade < 0 or grade > 2: return
	var current := COMBAT_PROGRESS.equipped_grade(self)
	if grade < current or (grade == 0 and current == 0):
		# Reward useful collection without destroying an investment or blocking a stronger build.
		scrap += REDUNDANT_WEAPON_SCRAP
		show_weapon_pickup_name("+%d SCRAP" % REDUNDANT_WEAPON_SCRAP, Color(1.0,0.85,0.35))
		return
	if grade == current:
		if rate_level >= 4:
			award_max_upgrade_score_bonus()
		else:
			rate_level += 1
			show_weapon_pickup_name("FIRE RATE LV.%d" % rate_level, Color(1.0,0.68,0.32))
		return
	damage_level = grade*3
	nm_weapon = 0
	arc_lightning_owned = false
	plasma_cannon_active = false
	arc_lightning_cooldown = 0.0
	arc_lightning_effects.clear()
	single_shot_kills_since_drop = 0
	show_weapon_pickup_name("DOUBLE SHOT" if grade == 1 else "TRIPLE SHOT", Color(0.45,0.83,1.0) if grade == 1 else Color(0.85,0.62,1.0))
	explosions.append({"pos": Vector2(player_x, PLAYER_Y), "time": 0.32})


func update_pickups(delta: float) -> void:
	var collected_scrap := false
	for i in range(drops.size() - 1, -1, -1):
		var pos: Vector2 = drops[i]["pos"]
		pos.y += float(drops[i].get("fall_speed", 115.0)) * delta
		drops[i]["pos"] = pos
		if pos.distance_to(Vector2(player_x, PLAYER_Y)) < 34.0:
			if drops[i].get("kind", "scrap") == "scrap":
				if not collected_scrap: play_arcade_sfx("scrap")
				collected_scrap = true
			else:
				play_arcade_sfx("pickup")
			if drops[i].get("kind", "scrap") == "extra_speed":
				if speed_level >= SPEED_UPGRADE_COSTS.size():
					award_max_upgrade_score_bonus()
				else:
					speed_level = mini(4, speed_level + 1)
			elif drops[i].get("kind", "scrap") == "extra_bullet":
				var previous_bullet_level: int = extra_bullet_level
				extra_bullet_level = mini(EXTRA_BULLET_MAX_LEVEL, extra_bullet_level + 1)
				if extra_bullet_level > previous_bullet_level:
					show_weapon_pickup_name("EXTRA BULLET LV.%d" % extra_bullet_level, Color(1.0, 0.72, 0.32))
				else:
					award_max_upgrade_score_bonus()
			elif drops[i].get("kind", "scrap") in ["single_shot","double_shot","triple_shot"]:
				collect_standard_weapon_pickup(["single_shot","double_shot","triple_shot"].find(drops[i]["kind"]))
			elif drops[i].get("kind", "scrap") == "life_orb":
				collect_life_orb(int(drops[i]["orb_index"]))
			elif drops[i].get("kind", "scrap") == "white_orb":
				if drops[i].get("orb_id",0) == 3:
					ORB_PROGRESS.secure(self)
				elif level == BOSNIA_FINAL_LEVEL:
					secure_bosnia_white_orb()
				else:
					white_orb_collected = true
				if level == CROATIA_FINAL_LEVEL and state == "boss_rewards":
					final_dialogue_stage = 1
					final_dialogue_time = FINAL_DIALOGUE_LINE_SECONDS
					# Allow both lines to be read even if orb is collected very late.
					boss_reward_time = maxf(boss_reward_time, FINAL_DIALOGUE_LINE_SECONDS * 2.0)
				explosions.append({"pos": Vector2(player_x, PLAYER_Y), "time": 0.5})
			elif drops[i].get("kind", "scrap") == "multiplier":
				active_multipliers.append({
					"factor": int(drops[i]["factor"]),
					"time": randf_range(10.0, 15.0)
				})
			else:
				scrap += int(drops[i]["value"])
			drops.remove_at(i)
		elif pos.y > H:
			if drops[i].get("orb_id",0) == 3: ORB_PROGRESS.secure(self)
			if drops[i].get("kind", "") == "white_orb" and level == BOSNIA_FINAL_LEVEL:
				secure_bosnia_white_orb()
			drops.remove_at(i)

func award_max_upgrade_score_bonus() -> void:
	score += MAX_UPGRADE_SCORE_BONUS
	show_weapon_score_bonus()


func show_weapon_score_bonus() -> void:
	bonus_popups.append({"pos": Vector2(player_x, PLAYER_Y - 54.0), "time": 1.45})
	if bonus_popups.size() > 8:
		bonus_popups.pop_front()


func update_effects(delta: float) -> void:
	for i in range(brimstone_impacts.size()-1,-1,-1):
		brimstone_impacts[i]["time"] = float(brimstone_impacts[i]["time"]) - delta
		if float(brimstone_impacts[i]["time"]) <= 0.0:
			brimstone_impacts.remove_at(i)
	update_destruction_effects(delta)
	for i in range(arc_lightning_effects.size() - 1, -1, -1):
		arc_lightning_effects[i]["time"] = float(arc_lightning_effects[i]["time"]) - delta
		if float(arc_lightning_effects[i]["time"]) <= 0.0:
			arc_lightning_effects.remove_at(i)
	for i in range(bonus_popups.size() - 1, -1, -1):
		bonus_popups[i]["time"] = float(bonus_popups[i]["time"]) - delta
		bonus_popups[i]["pos"] = Vector2(bonus_popups[i]["pos"]) + Vector2(0.0, -42.0 * delta)
		if float(bonus_popups[i]["time"]) <= 0.0:
			bonus_popups.remove_at(i)
	update_armor_fragments(delta)
	update_coral_armor_feedback(delta)
	for i in range(explosions.size() - 1, -1, -1):
		explosions[i]["time"] = float(explosions[i]["time"]) - delta
		if float(explosions[i]["time"]) <= 0.0:
			explosions.remove_at(i)

func complete_level() -> void:
	if in_serbia():
		SR_FLOW.complete(self)
		return
	if state in ["shop","shop_arrival","intermission","nm_map","nm_complete"]: return
	if in_macedonia():
		MAC_FLOW.city_complete(self)
		return
	if level == BRIMSTONE.LEVEL:
		complete_survival()
		return # There is deliberately no Level 52 transition.
	if level <= 50 and level%5 == 0 and not CITY_PROGRESS.complete_city(self): return
	play_arcade_sfx("level_clear")
	# After each guardian, visibly fly away before showing the next screen.
	# Ordinary mission timing is unchanged.
	if level == CROATIA_FINAL_LEVEL or level == BOSNIA_FINAL_LEVEL:
		begin_hq_sequence()
	elif is_region_boss():
		begin_departure("shop")
	elif level % 5 == 0:
		# Debug selection includes the actual active route city, just like normal play.
		begin_departure("shop")
	else:
		# Advance automatically with the established silent pause and title.
		# Checkpoint the next level so Continue still restores progress.
		level += 1
		begin_level_transition()


func compare_high_scores(a: Dictionary, b: Dictionary) -> bool:
	return int(a["score"]) > int(b["score"])

func load_high_scores() -> void:
	high_scores.clear()
	var config := ConfigFile.new()
	if config.load(HIGH_SCORE_FILE) != OK:
		return
	var stored: Variant = config.get_value("leaderboard", "entries", [])
	if not stored is Array:
		return
	for item in stored:
		if not item is Dictionary:
			continue
		if not item.has("name") or not item.has("score"):
			continue
		var points := maxi(0, int(item["score"]))
		var pilot := String(item["name"]).strip_edges().substr(0, 12)
		if points > 0 and not pilot.is_empty():
			high_scores.append({"name": pilot, "score": points})
	high_scores.sort_custom(compare_high_scores)
	if high_scores.size() > HIGH_SCORE_LIMIT:
		high_scores.resize(HIGH_SCORE_LIMIT)

func save_high_scores() -> void:
	if debug_run or debug_session_active(): return
	var config := ConfigFile.new()
	config.set_value("leaderboard", "entries", high_scores)
	var error := config.save(HIGH_SCORE_FILE)
	if error != OK:
		push_warning("Could not save local high scores: %d" % error)

func qualifies_for_high_scores(points: int) -> bool:
	return points > 0 and (high_scores.size() < HIGH_SCORE_LIMIT or points > int(high_scores[HIGH_SCORE_LIMIT - 1]["score"]))

func finish_run(won: bool) -> void:
	if won and level == 100:
		FINALE.complete(self)
		return # Genuine cinematic destruction is the only completion authority.
	ship_status_open = false
	if not won and level == BRIMSTONE.LEVEL and lives <= 0:
		checkpoint_survival_failure()
	if not won and (in_macedonia() or in_serbia()) and lives <= 0: save_campaign_checkpoint("playing")
	if not debug_run and level < BRIMSTONE.LEVEL:
		erase_campaign_save()
	play_arcade_sfx("victory" if won else "game_over")
	state = "victory" if won else "gameover"
	victory_show_scores = false
	new_personal_record = score > 0 and (high_scores.is_empty() or score > int(high_scores[0]["score"]))
	awaiting_score_name = not debug_run and qualifies_for_high_scores(score)
	if awaiting_score_name:
		score_name_field.text = ""
		score_name_field.show()
		score_name_field.grab_focus()

func _on_score_name_submitted(player_name: String) -> void:
	if not awaiting_score_name:
		return
	var clean_name := player_name.strip_edges().substr(0, 12)
	if clean_name.is_empty():
		clean_name = "PILOT"
	high_scores.append({"name": clean_name, "score": score})
	high_scores.sort_custom(compare_high_scores)
	if high_scores.size() > HIGH_SCORE_LIMIT:
		high_scores.resize(HIGH_SCORE_LIMIT)
	save_high_scores()
	if FINALE.active(self) and final_campaign_completed and not debug_run:
		final_high_score_submitted = true
		save_campaign_checkpoint("sr_ending")
	awaiting_score_name = false
	score_name_field.hide()
	score_name_field.release_focus()
	if state == "gameover" and level < BRIMSTONE.LEVEL:
		# Defer transition to avoid ENTER activating a Main Menu item.
		call_deferred("return_to_main_menu")
	elif state == "gameover" and is_inside_tree():
		# Keep Level 51's retry choices visible; the submitted ENTER belongs to
		# the score field, not to the subsequent retry selection.
		get_viewport().set_input_as_handled()
	queue_redraw()

func return_to_main_menu() -> void:
	if debug_session_active():
		get_debug_selector().restore()
		return
	persist_brimstone_charge()
	awaiting_score_name = false
	if score_name_field != null:
		score_name_field.hide()
		score_name_field.release_focus()
	game_paused = false
	pause_screen = "menu"
	ship_status_open = false
	debug_level_menu = false
	victory_show_scores = false
	read_campaign_save()
	main_menu_selection = 0 if save_available else 1
	state = "main_menu"
	queue_redraw()

func draw_campaign_finale() -> void:
	# Dedicated Croatia ending. Underlying leaderboard is available with H.
	draw_menu_background()
	draw_rect(Rect2(54.0, 47.0, 612.0, 849.0), Color(0.035, 0.075, 0.15, 0.96))
	draw_rect(Rect2(54.0, 47.0, 612.0, 6.0), Color(0.40, 0.96, 0.73))
	text_at("BOSNIA LIBERATED!" if in_bosnia() else "CROATIA LIBERATED!", 118.0, 119.0, 37, Color(0.53, 1.0, 0.72))
	text_at("CAMPAIGN COMPLETE  -  50/50" if in_bosnia() else "CAMPAIGN COMPLETE  -  25/25", 160.0, 158.0, 21, Color(0.78, 0.91, 1.0))
	# Five liberated sectors are shown in canonical campaign order.
	for city_index in range(5):
		var top := 185.0 + float(city_index) * 57.0
		draw_rect(Rect2(92.0, top, 536.0, 47.0), Color(0.07, 0.18, 0.23, 0.97))
		draw_circle(Vector2(116.0, top + 23.0), 8.0, Color(0.44, 1.0, 0.66))
		text_at(String(CITY_NAMES[city_index + 5] if in_bosnia() else CITY_NAMES[city_index]), 143.0, top + 32.0, 23, Color(0.92, 0.97, 1.0))
		text_at("LIBERATED", 458.0, top + 31.0, 18, Color(0.57, 1.0, 0.77))
	text_at("RECOVERED GUARDIAN ORBS", 151.0, 524.0, 22, Color(0.96, 0.88, 0.64))
	for orb_index in range(4):
		var orb_position := Vector2(218.0 + float(orb_index) * 95.0, 568.0)
		var found := (campaign_orbs_found_mask & (1 << orb_index)) != 0
		draw_circle(orb_position, 24.0, ORB_COLORS[orb_index].darkened(0.15) if found else Color(0.16, 0.24, 0.31))
		draw_circle(orb_position + Vector2(-6.0, -7.0), 7.0, Color(1.0, 1.0, 1.0, 0.73) if found else Color(0.35, 0.43, 0.49))
	# Separate white trophy orb from the Zone Guardian.
	var trophy_position := Vector2(360.0, 638.0)
	draw_circle(trophy_position, 26.0, Color(0.90, 0.98, 1.0) if white_orb_collected else Color(0.16, 0.24, 0.31))
	draw_circle(trophy_position + Vector2(-7.0, -8.0), 8.0, Color(1.0, 1.0, 1.0, 0.94) if white_orb_collected else Color(0.35, 0.43, 0.49))
	text_at("WHITE ORB SECURED" if white_orb_collected else "WHITE ORB NOT RECOVERED", 207.0, 684.0, 19, Color(0.81, 0.94, 1.0))
	text_at("FINAL SCORE: %d" % score, 201.0, 737.0, 29, Color(1.0, 0.87, 0.47))
	text_at("ENEMIES DEFEATED: %d" % total_kills, 212.0, 770.0, 19, Color(0.82, 0.92, 1.0))
	draw_rect(Rect2(91.0, 788.0, 538.0, 62.0), Color(0.09, 0.18, 0.29, 0.93))
	text_at("HQ: The coast is free. The orb remains a mystery.", 110.0, 817.0, 17, Color(0.78, 0.97, 0.88))
	text_at("Both regions are free. Return to base." if in_bosnia() else "Our mission is complete. Return to base.", 153.0, 839.0, 17, Color(0.78, 0.97, 0.88))
	text_at("H - HIGH SCORES     ENTER - MAIN MENU", 153.0, 882.0, 18, Color(0.64, 0.91, 1.0))


func draw_leaderboard() -> void:
	draw_rect(Rect2(75, 208, 570, 605), Color(0.04, 0.09, 0.20, 0.97))
	text_at("TOP 10 HIGH SCORES", 175, 258, 30, Color(1.0, 0.85, 0.42))
	text_at("RANK      PILOT               SCORE", 118, 306, 18, Color(0.60, 0.80, 1.0))
	for index in range(HIGH_SCORE_LIMIT):
		var y := 343 + index * 32
		if index < high_scores.size():
			var item: Dictionary = high_scores[index]
			text_at("%02d" % (index + 1), 122, y, 18, Color(0.78, 0.86, 1.0))
			text_at(String(item["name"]), 223, y, 18, Color(0.88, 1.0, 0.85))
			text_at("%d" % int(item["score"]), 486, y, 18, Color(1.0, 0.91, 0.55))
		else:
			text_at("%02d        ---" % (index + 1), 122, y, 18, Color(0.38, 0.48, 0.62))
	if awaiting_score_name:
		text_at("NEW HIGH SCORE!" if new_personal_record else "TOP 10 QUALIFIED!", 235, 698, 23, Color(0.50, 1.0, 0.72))
		text_at("Enter name and press ENTER", 213, 792, 19, Color(0.75, 0.91, 1.0))
	elif state == "menu_highscores":
		text_at("LOCAL HALL OF FAME", 238, 738, 22, Color(1.0, 0.87, 0.60))
		text_at("ENTER / ESC - Back", 248, 781, 21, Color(0.55, 0.89, 1.0))
	elif state == "gameover" and level >= BRIMSTONE.LEVEL:
		text_at("Your score: %d" % score, 254, 698, 22, Color(1.0, 0.87, 0.60))
		text_at("R / ENTER - RETRY LEVEL %d" % level, 176, 738, 21, Color(1.0, 0.72, 0.3))
		text_at("M / ESC - MAIN MENU", 218, 781, 21, Color(0.55, 0.89, 1.0))
	else:
		text_at("Your score: %d" % score, 254, 738, 22, Color(1.0, 0.87, 0.60))
		text_at("ENTER - Main Menu", 245, 781, 21, Color(0.55, 0.89, 1.0))

const ARC_LIGHTNING_PRICE := 3200
const ARC_LIGHTNING_COOLDOWN := 0.55 # Standalone primary weapon, no normal shots between electric bolts
const ARC_CHAIN_RANGE := 130.0
const DOUBLE_SHOT_PRICE := 540
const TRIPLE_SHOT_PRICE := 1580

# Progressive Scrap costs balance upgrades without mission-based restrictions.
# Total for MAX speed: 1730; total for MAX fire rate: 2150.
const SPEED_UPGRADE_COSTS := [100, 260, 520, 850]
const FIRE_UPGRADE_COSTS := [125, 325, 650, 1050]
const CAPACITY_UPGRADE_COSTS := [100, 180, 260, 380, 520, 700, 900, 1150]
const REDUNDANT_WEAPON_SCRAP := 25

func upgrade_cost(kind: int) -> int:
	match kind:
		1: return SPEED_UPGRADE_COSTS[mini(speed_level, 3)]
		2: return FIRE_UPGRADE_COSTS[mini(rate_level, 3)]
		3: return DOUBLE_SHOT_PRICE
		4: return TRIPLE_SHOT_PRICE - (DOUBLE_SHOT_PRICE if damage_level >= 3 else 0)
		5: return 900 if ability_level == 1 else 1800
		6: return ARC_LIGHTNING_PRICE
		7: return PLASMA_CANNON_PRICE
		8: return CAPACITY_UPGRADE_COSTS[mini(extra_bullet_level, CAPACITY_UPGRADE_COSTS.size()-1)]
	return 99999


func shop_item_name(kind: int) -> String:
	return ["", "Extra Speed", "Rate of Fire", "Double Shot", "Triple Shot", "Shield", "Arc Lightning", "Plasma Cannon", "Extra Bullet"][kind] if kind >= 1 and kind <= 8 else "Unknown item"


func upgrade_status(kind: int) -> String:
	# Single source of truth for shop display and charging.
	if kind < 1 or kind > 8: return "UNAVAILABLE"
	if kind in [6,7] and level < BOSNIA_START_LEVEL: return "UNAVAILABLE"
	var grade := COMBAT_PROGRESS.equipped_grade(self)
	if (kind == 1 and speed_level >= 4) or (kind == 2 and rate_level >= 4) or (kind == 5 and ability_level >= 3) or (kind == 8 and extra_bullet_level >= EXTRA_BULLET_MAX_LEVEL):
		return "MAX"
	if kind in [3,4]:
		var target_grade := kind-2
		if grade == target_grade: return "EQUIPPED"
		if grade > target_grade: return "STRONGER EQUIPPED"
	if (kind == 6 and grade == 3) or (kind == 7 and grade == 4):
		return "EQUIPPED"
	# Regional story primaries can still be selected normally via 8/9/0 in flight.
	# Never charge Scrap to replace their hidden, already-equipped fallback.
	if grade >= 5 and (kind == 6 and arc_lightning_owned or kind == 7 and plasma_cannon_active):
		return "ALREADY BACKUP"
	return "NEED SCRAP" if scrap < upgrade_cost(kind) else "READY"


func buy_upgrade(kind: int) -> void:
	var status := upgrade_status(kind)
	shop_notice_success = false
	if status != "READY":
		shop_notice = "%s: need %d more Scrap" % [shop_item_name(kind), upgrade_cost(kind)-scrap] if status == "NEED SCRAP" else "%s: %s" % [shop_item_name(kind), status]
		play_arcade_sfx("denied")
		return
	var cost := upgrade_cost(kind)
	scrap -= cost
	play_arcade_sfx("purchase" if kind in [3,4,6,7] else "upgrade")
	if kind in [3,4,6,7]:
		nm_weapon = 0
		arc_lightning_cooldown = 0.0
		arc_lightning_effects.clear()
	match kind:
		1: speed_level += 1
		2: rate_level += 1
		3:
			damage_level = 3
			arc_lightning_owned = false
			plasma_cannon_active = false
		4:
			damage_level = 6
			arc_lightning_owned = false
			plasma_cannon_active = false
		5: ability_level += 1
		6:
			arc_lightning_owned = true
			plasma_cannon_active = false
		7:
			plasma_cannon_active = true
			arc_lightning_owned = false
		8: extra_bullet_level += 1
	shop_notice = "%s %s (-%d Scrap)" % [shop_item_name(kind), "equipped" if kind in [3,4,6,7] else "upgraded", cost]
	shop_notice_success = true
	if state == "shop":
		save_campaign_checkpoint("survival_retry_shop" if is_survival_retry_shop() else ("pre_boss_shop" if pre_boss_shop else "shop"))


func shop_offer_detail(kind: int) -> String:
	match kind:
		1:
			var now := int(BASE_SPEED+speed_level*SPEED_STEP)
			var next := int(BASE_SPEED+mini(speed_level+1,4)*SPEED_STEP)
			return "Lv.%d/4  |  %d -> %d px/s" % [speed_level,now,next]
		2:
			return "Lv.%d/4  |  %.2f -> %.2f volleys/s max" % [rate_level,shots_per_second(),shots_per_second(mini(rate_level+1,4))]
		3: return "Two forward shots | 4 damage each"
		4: return "Three spread shots | 7 damage each"
		5:
			return "Lv.%d/3  |  %ds -> %ds active; %ds recharge" % [ability_level,ability_level*2,mini(ability_level+1,3)*2,int(ABILITY_COOLDOWN)]
		6: return "Chains across up to 3 targets | replaces primary"
		7: return "Fast piercing bolt, 21.6 base damage | replaces primary"
		8:
			return "Lv.%d/%d  |  %d -> %d active projectiles" % [extra_bullet_level,EXTRA_BULLET_MAX_LEVEL,5+extra_bullet_level,5+mini(extra_bullet_level+1,EXTRA_BULLET_MAX_LEVEL)]
	return ""


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo and (event.keycode == KEY_F or event.physical_keycode == KEY_F):
		story_intro_f_down = event.pressed
	if state == "cinematic_intro" and is_instance_valid(story_intro_view):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.alt_pressed:
			toggle_preferred_fullscreen()
		else: story_intro_view.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if story_intro_f_guard and event is InputEventKey and (event.keycode == KEY_F or event.physical_keycode == KEY_F):
		if not event.pressed: story_intro_f_guard = false
		get_viewport().set_input_as_handled()
		return
	# Handle selector shortcuts before focused native buttons consume arrows/Enter.
	if debug_level_menu and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F2,KEY_ESCAPE,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_KP_ENTER]:
		get_debug_selector().handle_key(event)
		get_viewport().set_input_as_handled()

func menu_sound_state() -> Array:
	# Only snapshot the active menu. Movement and firing do not allocate snapshots.
	if game_paused:
		match pause_screen:
			"menu": return [pause_menu_selection]
			"confirm": return [pause_confirm_yes]
	if state == "menu_options" or (game_paused and pause_screen == "options"):
		return [options_menu_selection, music_enabled, music_volume, sfx_volume, show_performance_stats, video_pending_mode, video_pending_size]
	if state == "menu_bindings" or (game_paused and pause_screen == "bindings"):
		return [binding_selection, binding_capture, binding_notice]
	match state:
		"main_menu": return [main_menu_selection]
		"city_select": return [selected_city]
		"nm_map": return [nm_selected]
		"sr_map": return [sr_selected]
	return []

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	var previous := state
	var paused := game_paused
	var screen := pause_screen
	var track := paused or state.begins_with("menu_") or state in ["main_menu","city_select","nm_map","sr_map","shop","mission_briefing"]
	var before: Array
	if track: before = menu_sound_state()
	handle_game_key(event)
	if debug_level_menu or debug_weapon_menu or event.alt_pressed: return
	if paused != game_paused:
		play_arcade_sfx("menu_accept" if game_paused else "menu_back")
	elif track and state not in ["victory", "gameover"]:
		if previous != state or (paused and screen != pause_screen):
			var back: bool = event.keycode in [KEY_ESCAPE, KEY_M] or state == "main_menu" or previous == "menu_item_guide" or (paused and screen == "item_guide") or (paused and pause_screen == "menu")
			play_arcade_sfx("menu_back" if back else "menu_accept")
		elif before != menu_sound_state():
			if event.keycode == KEY_ESCAPE: play_arcade_sfx("menu_back")
			elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]: play_arcade_sfx("menu_accept")
			else: play_arcade_sfx("menu_move")

func handle_game_key(event: InputEventKey) -> void:
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and event.alt_pressed and not event.ctrl_pressed and not event.meta_pressed:
		toggle_preferred_fullscreen()
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if get_debug_selector().handle_development_key(event): return
	if get_debug_selector().handle_key(event): return
	if not DEBUG_SELECT.enabled() and event.keycode in [KEY_F2,KEY_F4,KEY_O]: return
	if event.keycode == KEY_O:
		if not god_mode:
			get_debug_selector().capture()
			debug_run = true
		god_mode = not god_mode
		get_debug_wipe().cancel()
		queue_redraw()
		return
	if event.keycode == KEY_G and DEBUG_SELECT.enabled() and god_mode:
		get_debug_wipe().trigger()
		return
	if event.keycode == KEY_F2 and not state in ["montenegro_travel","podgorica_intro","nm_travel","city_flight","menu_bindings"]:
		if state.begins_with("nm_") and game_paused: return
		get_debug_selector().open()
		return
	if state == "menu_item_guide" or (game_paused and pause_screen == "item_guide"):
		if event.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
			if game_paused:
				pause_screen = "options"
			else:
				state = "menu_options"
		queue_redraw()
		return
	if FINALE.input(self,event) or ORB_PROGRESS.input(self,event) or SR_FLOW.input(self,event) or MAC_FLOW.input(self,event): return
	if state == "montenegro_travel":
		if event.keycode in [KEY_ESCAPE,KEY_P] or event.keycode == bindings[4] or event.physical_keycode == bindings[4]:
			game_paused = not game_paused
		elif game_paused and event.keycode == KEY_M:
			return_to_main_menu()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if state == "menu_bindings" or (game_paused and pause_screen == "bindings"):
		if binding_capture:
			if event.keycode == KEY_ESCAPE:
				binding_capture = false
				binding_notice = "CANCELLED"
			else:
				var key: int = int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
				if key <= 0 or BIND_RESTRICTED.has(key) or key == KEY_T or (key == KEY_TAB and binding_selection != 5):
					binding_notice = "KEY RESERVED"
				elif bindings.has(key) and bindings[binding_selection] != key:
					binding_notice = "KEY ALREADY USED"
				else:
					bindings[binding_selection] = key
					var saved := save_bindings()
					binding_capture = false
					binding_notice = ("SAVED: %s" % binding_name(key)) if saved else "SAVE FAILED - CHECK USER FOLDER"
		else:
			match event.keycode:
				KEY_UP:
					binding_selection = posmod(binding_selection - 1, BIND_ACTIONS.size() + 2)
				KEY_DOWN:
					binding_selection = posmod(binding_selection + 1, BIND_ACTIONS.size() + 2)
				KEY_ESCAPE:
					if game_paused:
						pause_screen = "options"
					else:
						state = "menu_options"
				KEY_ENTER, KEY_KP_ENTER:
					if binding_selection < BIND_ACTIONS.size():
						binding_capture = true
						binding_notice = ""
					elif binding_selection == BIND_ACTIONS.size():
						reset_bindings()
						binding_notice = "DEFAULTS RESTORED" if save_bindings() else "SAVE FAILED"
					else:
						if game_paused:
							pause_screen = "options"
						else:
							state = "menu_options"
		queue_redraw()
		return
	var status_key: bool = event.keycode == KEY_TAB or event.physical_keycode == KEY_TAB or event.keycode == bindings[5] or event.physical_keycode == bindings[5]
	if status_key and ship_status_gameplay_active():
		if event.alt_pressed or event.ctrl_pressed or event.meta_pressed or event.shift_pressed:
			return
		var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
		if focus is LineEdit or focus is TextEdit:
			return # Text entry and GUI focus navigation retain their normal key handling.
		if not game_paused and not debug_level_menu and not debug_weapon_menu:
			ship_status_open = not ship_status_open
			queue_redraw()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	# ESC opens a proper pause menu instead of leaving or unpausing directly.
	if (state in ["playing", "intermission", "boss_intro", "boss_rewards", "pre_boss_shop_wait", "podgorica_intro"] or state.begins_with("final_")) and event.keycode == KEY_ESCAPE:
		if not game_paused:
			game_paused = true
			ship_status_open = false
			pause_screen = "menu"
			pause_menu_selection = 0
		elif pause_screen == "menu":
			game_paused = false
		elif pause_screen == "confirm":
			pause_screen = "menu"
		else:
			pause_screen = "menu"
		queue_redraw()
		return
	if game_paused and pause_screen == "confirm":
		if event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			pause_confirm_yes = not pause_confirm_yes
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			if pause_confirm_yes:
				# Do NOT write a checkpoint: resume from the last autosave only.
				return_to_main_menu()
			else:
				pause_screen = "menu"
		queue_redraw()
		return
	if game_paused and pause_screen == "menu":
		match event.keycode:
			KEY_UP, KEY_LEFT:
				pause_menu_selection = posmod(pause_menu_selection - 1, 3)
			KEY_DOWN, KEY_RIGHT:
				pause_menu_selection = posmod(pause_menu_selection + 1, 3)
			KEY_ENTER, KEY_KP_ENTER:
				match pause_menu_selection:
					0:
						game_paused = false
					1:
						pause_screen = "options"
						options_menu_selection = 0
					2:
						pause_screen = "confirm"
						pause_confirm_yes = false # NO is always the safe default.
		queue_redraw()
		return
	if game_paused and pause_screen == "options" and event.keycode == KEY_M:
		return # Keep the menu focused; music can be toggled from Options.
	if state == "podgorica_intro" and event.keycode != bindings[4] and event.physical_keycode != bindings[4]:
		# Only the established pause UI can interrupt the timed conversation.
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	# M is the safe exit at checkpoint screens; it must precede Music M.
	if event.keycode == KEY_M and (state in ["city_select", "shop"] or (state == "gameover" and level >= BRIMSTONE.LEVEL and not awaiting_score_name)):
		return_to_main_menu()
		return
	# Sound controls work from gameplay, shop and map (even while paused).
	if event.keycode == KEY_M:
		music_enabled = not music_enabled
		update_retro_music()
		queue_redraw()
		return
	if event.keycode == KEY_BRACKETLEFT:
		music_volume = maxf(0.0, music_volume - 0.1)
		update_sound_volumes()
		queue_redraw()
		return
	if event.keycode == KEY_BRACKETRIGHT:
		music_volume = minf(1.0, music_volume + 0.1)
		update_sound_volumes()
		queue_redraw()
		return
	if event.keycode == KEY_COMMA:
		sfx_volume = maxf(0.0, sfx_volume - 0.1)
		update_sound_volumes()
		queue_redraw()
		return
	if event.keycode == KEY_PERIOD:
		sfx_volume = minf(1.0, sfx_volume + 0.1)
		update_sound_volumes()
		queue_redraw()
		return
	# F4 weapon selection is independent of F2 level select.
	if event.keycode == KEY_F4 and not state in ["main_menu", "menu_confirm_new", "menu_options", "menu_highscores", "menu_bindings", "menu_item_guide"]:
		debug_weapon_menu = not debug_weapon_menu
		if debug_weapon_menu:
			ship_status_open = false
			debug_level_menu = false
			debug_weapon_selection = nm_weapon+4 if nm_weapon > 0 else (4 if plasma_cannon_active else (3 if arc_lightning_owned else (2 if damage_level >= 6 else (1 if damage_level >= 3 else 0))))
		queue_redraw()
		return
	if debug_weapon_menu:
		match event.keycode:
			KEY_ESCAPE:
				debug_weapon_menu = false
			KEY_UP:
				debug_weapon_selection = posmod(debug_weapon_selection - 1, 7)
			KEY_DOWN:
				debug_weapon_selection = posmod(debug_weapon_selection + 1, 7)
			KEY_ENTER, KEY_KP_ENTER:
				apply_debug_weapon(debug_weapon_selection)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
				apply_debug_weapon(event.keycode - KEY_1)
		queue_redraw()
		return
	# F3: display actual frame rate and frame duration for diagnosing hitches.
	if event.keycode == KEY_F3:
		show_performance_stats = not show_performance_stats
		queue_redraw()
		return
	if state == "menu_confirm_new":
		if event.keycode == KEY_ESCAPE:
			state = "main_menu"
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			begin_story_intro()
		queue_redraw()
		return
	if state == "main_menu":
		match event.keycode:
			KEY_UP, KEY_LEFT:
				main_menu_selection = posmod(main_menu_selection - 1, MENU_ITEMS.size())
			KEY_DOWN, KEY_RIGHT:
				main_menu_selection = posmod(main_menu_selection + 1, MENU_ITEMS.size())
			KEY_ENTER, KEY_KP_ENTER:
				match main_menu_selection:
					0:
						continue_campaign()
					1:
						request_new_campaign()
					2:
						state = "menu_highscores"
					3:
						state = "menu_options"
						options_menu_selection = 0
					4:
						get_tree().quit()
					5:
						begin_story_intro(true)
		queue_redraw()
		return
	if state == "menu_highscores":
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			state = "main_menu"
		queue_redraw()
		return
	if state == "menu_options" or (game_paused and pause_screen == "options"):
		match event.keycode:
			KEY_ESCAPE:
				if game_paused:
					pause_screen = "menu"
				else:
					state = "main_menu"
			KEY_UP:
				options_menu_selection = posmod(options_menu_selection - 1, 11)
			KEY_DOWN:
				options_menu_selection = posmod(options_menu_selection + 1, 11)
			KEY_LEFT:
				if options_menu_selection in [5,6]:
					update_video_option(-1)
				else: match options_menu_selection:
					0:
						music_enabled = not music_enabled
					1:
						music_volume = maxf(0.0, music_volume - 0.1)
						update_sound_volumes()
					2:
						sfx_volume = maxf(0.0, sfx_volume - 0.1)
						update_sound_volumes()
					3:
						show_performance_stats = not show_performance_stats
			KEY_RIGHT:
				if options_menu_selection in [5,6]:
					update_video_option(1)
				else: match options_menu_selection:
					0:
						music_enabled = not music_enabled
					1:
						music_volume = minf(1.0, music_volume + 0.1)
						update_sound_volumes()
					2:
						sfx_volume = minf(1.0, sfx_volume + 0.1)
						update_sound_volumes()
					3:
						show_performance_stats = not show_performance_stats
			KEY_ENTER, KEY_KP_ENTER:
				match options_menu_selection:
					0:
						music_enabled = not music_enabled
					3:
						show_performance_stats = not show_performance_stats
					5:
						update_video_option(1)
					6:
						update_video_option(1)
					7:
						apply_pending_video_settings()
					8:
						reset_video_defaults()
					4:
						if game_paused:
							pause_screen = "bindings"
						else:
							state = "menu_bindings"
						binding_selection = 0
						binding_notice = ""
					9:
						if game_paused:
							pause_screen = "item_guide"
						else:
							state = "menu_item_guide"
					10:
						if game_paused:
							pause_screen = "menu"
						else:
							state = "main_menu"
		queue_redraw()
		return
	if state == "brimstone_briefing":
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			begin_montenegro_travel()
		return
	if state == "brimstone_complete":
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			MAC_FLOW.begin_return(self)
		elif event.keycode in [KEY_M, KEY_ESCAPE]:
			return_to_main_menu()
		return
	if state == "gameover" and level >= BRIMSTONE.LEVEL and not awaiting_score_name:
		if event.keycode in [KEY_R, KEY_ENTER, KEY_KP_ENTER]:
			retry_podgorica()
		elif event.keycode in [KEY_M, KEY_ESCAPE]:
			return_to_main_menu()
		return
	if state == "playing" and (event.keycode == KEY_T or event.physical_keycode == KEY_T):
		activate_brimstone()
		if is_inside_tree(): get_viewport().set_input_as_handled()
		return
	if state == "hq_dialogue":
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			advance_hq_dialogue()
		queue_redraw()
		return
	if state == "city_select":
		if event.keycode == KEY_M or event.keycode == KEY_ESCAPE:
			return_to_main_menu()
			return
		match event.keycode:
			KEY_LEFT, KEY_UP:
				cycle_city(-1)
			KEY_RIGHT, KEY_DOWN:
				cycle_city(1)
			KEY_ENTER, KEY_KP_ENTER:
				show_mission_briefing(selected_city)
		queue_redraw()
		return
	if state == "mission_briefing":
		match event.keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				start_city_flight(briefing_city_index)
			KEY_ESCAPE:
				show_city_map()
		queue_redraw()
		return
	if state == "shop":
		if event.keycode == KEY_M or event.keycode == KEY_ESCAPE:
			return_to_main_menu()
			return
		if level <= 50 and not pre_boss_shop and not CITY_PROGRESS.completion_shop(self):
			campaign_progress_notice = "Invalid completion Shop blocked; Continue requires a valid campaign checkpoint."
			return
		match event.keycode:
			KEY_1: buy_upgrade(1)
			KEY_2: buy_upgrade(2)
			KEY_3: buy_upgrade(3)
			KEY_4: buy_upgrade(4)
			KEY_5: buy_upgrade(5)
			KEY_6: buy_upgrade(6)
			KEY_7: buy_upgrade(7)
			KEY_8: buy_upgrade(8)

			KEY_ENTER, KEY_KP_ENTER:
				if in_macedonia() and nm_shop_mode != "":
					MAC_FLOW.leave_campaign_shop(self)
				elif is_survival_retry_shop():
					start_podgorica()
				elif pre_boss_shop:
					leave_pre_boss_shop()
				elif level >= MAX_LEVEL:
					finish_run(true)
				elif level == CROATIA_FINAL_LEVEL:
					# Croatia is liberated, but the full campaign continues in Bosnia.
					level = BOSNIA_START_LEVEL
					show_city_map()
				else:
					show_city_map()
	elif state == "playing" or state == "intermission" or state == "boss_intro" or state == "boss_rewards" or state == "pre_boss_shop_wait" or state == "podgorica_intro":
		if event.physical_keycode == bindings[4] or event.keycode == bindings[4]:
			pause_screen = "menu"
			pause_menu_selection = 0
			game_paused = not game_paused
			if game_paused:
				ship_status_open = false
		elif game_paused:
			return
		elif (event.physical_keycode == bindings[3] or event.keycode == bindings[3]) and ability_time <= 0.0 and ability_cooldown <= 0.0:
			ability_time = float(ability_level * 2)
			if ability_time > 0.0: play_arcade_sfx("shield_on")
			ability_cooldown = 0.0
	elif state == "gameover" or state == "victory":
		if awaiting_score_name:
			return
		if state == "victory":
			if event.keycode == KEY_H:
				victory_show_scores = not victory_show_scores
			elif event.keycode == KEY_ESCAPE and victory_show_scores:
				victory_show_scores = false
			elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				if victory_show_scores:
					victory_show_scores = false
				else:
					return_to_main_menu()
		else:
			if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_ESCAPE:
				return_to_main_menu()
	queue_redraw()

func text_at(value: String, x: float, y: float, size: int = 22, color: Color = Color.WHITE) -> void:
	draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func draw_stat_meter(stat_name: String, current: int, maximum: int, x: float, y: float, bar_color: Color) -> void:
	# Warblade-inspired compact ship status bars, adapted to our own upgrades.
	text_at("%s %d/%d" % [stat_name, current, maximum], x, y, 17, Color(0.83, 0.89, 1.0))
	draw_rect(Rect2(x + 119, y - 13, 110, 11), Color(0.16, 0.21, 0.31))
	if current > 0:
		draw_rect(Rect2(x + 119, y - 13, 110.0 * float(current) / float(maximum), 11), bar_color)

func ship_status_rows() -> Array[Dictionary]:
	# Read live levels on every draw; ROF and Extra Bullet are independent upgrades.
	return [
		{"label": "SHIP SPEED", "level": speed_level, "max": SPEED_UPGRADE_COSTS.size(), "color": Color(0.38, 0.96, 0.48)},
		{"label": "RATE OF FIRE", "level": rate_level, "max": FIRE_UPGRADE_COSTS.size(), "color": Color(1.0, 0.60, 0.22)},
		{"label": "EXTRA BULLETS", "level": extra_bullet_level, "max": EXTRA_BULLET_MAX_LEVEL, "color": Color(0.27, 0.83, 1.0)}
	]


func ship_status_gameplay_active() -> bool:
	return state in ["playing", "intermission", "boss_intro", "boss_rewards", "pre_boss_shop_wait"]


func ship_status_hud_visible() -> bool:
	return ship_status_open and ship_status_gameplay_active() and not game_paused and not debug_level_menu and not debug_weapon_menu


func draw_ship_status_hud() -> void:
	if not ship_status_hud_visible():
		return
	# Canvas-item stretching keeps this layout aligned with the rest of the 720x960 HUD.
	var panel := SHIP_STATUS_HUD_RECT
	draw_rect(panel, Color(0.025, 0.065, 0.12, 0.94))
	draw_rect(panel, Color(0.25, 0.46, 0.61, 0.9), false, 1.0)
	draw_rect(Rect2(panel.position, Vector2(3, panel.size.y)), Color(0.27, 0.83, 1.0))
	text_at("SHIP STATUS", 26, 170, 17, Color(0.91, 0.96, 1.0))
	draw_line(Vector2(26, 179), Vector2(345, 179), Color(0.18, 0.3, 0.4), 1.0)
	var rows := ship_status_rows()
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var y := 199.0 + float(i) * 27.0
		var tint: Color = row["color"]
		text_at(row["label"], 26, y, 14, tint)
		text_at("LVL %d" % int(row["level"]), 176, y, 14, Color(0.94, 0.97, 1.0))
		var maximum: int = row["max"]
		var segment_width := (108.0 - float(maximum - 1) * 3.0) / float(maximum)
		for segment in range(maximum):
			var rect := Rect2(237.0 + float(segment) * (segment_width + 3.0), y - 11.0, segment_width, 12.0)
			draw_rect(rect, tint if segment < int(row["level"]) else Color(0.11, 0.19, 0.27))
	var shortcut := "TAB" if bindings[5] == KEY_TAB else "TAB / %s" % binding_name(bindings[5])
	text_at("%s  CLOSE" % shortcut, 26, 275, 12, Color(0.63, 0.76, 0.85))


func equipped_weapon_name() -> String:
	if nm_weapon > 0: return "TESLA RESONATOR" if nm_weapon == 1 else "ABYSSAL PRISM"
	if plasma_cannon_active:
		return "PLASMA CANNON"
	if arc_lightning_owned:
		return "ARC LIGHTNING"
	if damage_level >= 6:
		return "TRIPLE"
	if damage_level >= 3:
		return "DOUBLE"
	return "SINGLE"

func shots_per_second(at_level: int = -1) -> float:
	var current_rate := rate_level if at_level < 0 else clampi(at_level,0,4)
	var interval := maxf(0.12,0.34-float(current_rate)*0.05)
	if nm_weapon == 0 and arc_lightning_owned and not plasma_cannon_active:
		interval *= ARC_LIGHTNING_COOLDOWN/0.34
	elif nm_weapon == 0 and plasma_cannon_active:
		interval /= 0.8
	return 1.0/interval

func draw_upgrade_shop() -> void:
	draw_set_transform(Vector2((W-BASE_W)*0.5,0))
	draw_rect(Rect2(42, 164, 636, 670), Color(0.045,0.10,0.19,0.98))
	draw_rect(Rect2(42, 164, 636, 4), Color(0.29,0.86,1.0))
	var title := "%s - LEVEL %d SHOP" % [city_name(),level] if nm_shop_mode == "level" else ("LEVEL 51 - RETRY SHOP" if is_survival_retry_shop() else ("PRE-BOSS SHOP - %s" % city_name() if pre_boss_shop else "%s LIBERATED!" % city_name()))
	text_at(title, 68, 205, 25, Color(0.88,0.96,1.0))
	text_at("SCRAP: %d" % scrap, 68, 242, 25, Color(0.95,0.85,0.30))
	text_at("CURRENT: %s" % equipped_weapon_name(), 68, 266, 16, Color(0.63,0.91,1.0))
	var offers := [1,2,3,4,5]
	if level >= BOSNIA_START_LEVEL: offers.append_array([6,7])
	offers.append(8)
	for i in range(offers.size()):
		var kind: int = offers[i]
		var y := 282.0+float(i)*53.0
		var status := upgrade_status(kind)
		var allowed := status == "READY"
		draw_rect(Rect2(61,y,598,49), Color(0.085,0.18,0.29) if allowed else Color(0.065,0.13,0.23))
		var tint := Color(0.65,0.91,1.0) if allowed else Color(0.63,0.72,0.81)
		text_at("%d   %s" % [kind,shop_item_name(kind)], 73,y+20,19,tint)
		text_at(shop_offer_detail(kind), 73,y+40,15,Color(0.82,0.89,0.95))
		var cost_label := "%d Scrap" % upgrade_cost(kind) if status in ["READY","NEED SCRAP"] else status
		if status == "NEED SCRAP": cost_label += "  (short %d)" % (upgrade_cost(kind)-scrap)
		var cost_width := font.get_string_size(cost_label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		text_at(cost_label,645-cost_width,y+20,16,Color(0.64,1.0,0.76) if allowed else (Color(1.0,0.68,0.43) if status == "NEED SCRAP" else Color(0.62,0.79,0.89)))
	var footer_y := 282.0+float(offers.size())*53.0+11.0
	if not shop_notice.is_empty():
		text_at(shop_notice, 68,footer_y+16,17,Color(0.63,1.0,0.72) if shop_notice_success else Color(1.0,0.69,0.45))
	else:
		text_at("PRESS ITEM NUMBER TO BUY  |  Life loss can reduce upgrades.",68,footer_y+16,16,Color(0.79,0.90,1.0))
	text_at("ENTER - BEGIN LEVEL %d" % level if nm_shop_mode == "level" else ("ENTER - RETRY LEVEL 51" if is_survival_retry_shop() else ("ENTER - FACE THE GUARDIAN" if pre_boss_shop else ("ENTER - VIEW RESULTS" if level >= MAX_LEVEL else "ENTER - NEXT MISSION"))), 68,footer_y+51,20,Color(0.4,0.9,1.0))
	text_at("M / ESC - MAIN MENU (SAVED)", 68,footer_y+76,15,Color(0.74,0.95,0.79))
	draw_set_transform(Vector2.ZERO)


func draw_final_orb_speech() -> void:
	# A readable two-part conversation anchored above the moving player ship.
	# Bubble stays within the game window when the player is near screen edges.
	if final_dialogue_stage == 0 or state != "boss_rewards" or level not in [CROATIA_FINAL_LEVEL, BOSNIA_FINAL_LEVEL]:
		return
	if final_dialogue_stage == 1:
		draw_chat_bubble("CREW",["Sir, we got another one!"] if level == BOSNIA_FINAL_LEVEL else ["Sir, we have picked up", "a strange glowing orb."])
	else:
		draw_chat_bubble("CAPTAIN",["Secure it. Back to HQ."] if level == BOSNIA_FINAL_LEVEL else ["We will take it back to HQ", "and see what the scientists", "have to say about it."],true)

func draw_chat_bubble(speaker: String, lines: Array, captain: bool = false) -> void:
	# Shared verbatim orb-dialogue presentation, including its ship anchor.
	var bubble_width := 460.0
	var bubble_height := 128.0
	var bubble_x := clampf(player_x - bubble_width * 0.5, 14.0, W - bubble_width - 14.0)
	var bubble_y := PLAYER_Y - 205.0
	var bubble_color := Color(0.05, 0.16, 0.27, 0.96)
	draw_rect(Rect2(bubble_x, bubble_y, bubble_width, bubble_height), bubble_color)
	draw_rect(Rect2(bubble_x, bubble_y, bubble_width, 4.0), Color(0.38, 0.85, 1.0))
	var pointer := PackedVector2Array([
		Vector2(clampf(player_x, bubble_x + 22.0, bubble_x + bubble_width - 22.0) - 13.0, bubble_y + bubble_height),
		Vector2(clampf(player_x, bubble_x + 22.0, bubble_x + bubble_width - 22.0) + 13.0, bubble_y + bubble_height),
		Vector2(player_x, bubble_y + bubble_height + 18.0)
	])
	draw_colored_polygon(pointer, bubble_color)
	text_at(speaker+":",bubble_x+18.0,bubble_y+28.0,20,Color(1.0,0.83,0.43) if captain else Color(0.46,0.9,1.0))
	if lines.size() == 1:
		text_at(lines[0],bubble_x+18.0,bubble_y+65.0,20)
	else:
		for line in range(lines.size()):
			text_at(lines[line],bubble_x+18.0,bubble_y+58.0+27.0*line,19)

func sync_level_intro() -> void:
	if not is_instance_valid(level_intro_view): return
	if game_paused or debug_level_menu or debug_weapon_menu:
		level_intro_view.hide()
		return
	if state == "intermission" and level_transition_time <= LEVEL_INTRO.DURATION:
		var detail := ""
		if in_serbia(): detail = SERBIA.TITLES[SERBIA.city(level,sr_route)][clampi(city_mission()-1,0,6)]
		elif in_macedonia(): detail = MACEDONIA.SCENERY.title(MACEDONIA.city(level,nm_route),city_mission())
		level_intro_view.present(Vector2(W,H),city_name(),level,detail,LEVEL_INTRO.DURATION-level_transition_time,LEVEL_INTRO.DURATION,font)
	elif state == "podgorica_intro" and (podgorica_intro_stage < 0 or podgorica_intro_stage >= BRIMSTONE.OPENING_LINES.size()):
		level_intro_view.present(Vector2(W,H),"OPERATION BRIMSTONE",51,"PODGORICA" if podgorica_intro_stage < 0 else BRIMSTONE.OPENING_OBJECTIVE,LEVEL_TITLE_SECONDS-podgorica_intro_time,LEVEL_TITLE_SECONDS,font)
	else: level_intro_view.hide()

func draw_podgorica_intro() -> void:
	if state != "podgorica_intro":
		return
	if podgorica_intro_stage < 0:
		pass # Shared LevelIntro component, synchronized by _draw.
	elif podgorica_intro_stage < BRIMSTONE.OPENING_LINES.size():
		var speaker: String = BRIMSTONE.OPENING_SPEAKERS[podgorica_intro_stage]
		draw_chat_bubble(speaker,BRIMSTONE.OPENING_BUBBLE_LINES[podgorica_intro_stage],speaker == "CAPTAIN")
	else:
		pass # Shared LevelIntro component.


func draw_hq_flight_map() -> void:
	# The existing HQ return timing and progression are unchanged.
	# Use the atlas only when the established base has real geographic coordinates.
	draw_balkan_relief()
	var zagreb: Vector2 = CITY_POINTS[city_route.back()] if level == BOSNIA_FINAL_LEVEL and city_route.size() == 10 else CITY_POINTS[4]
	var hq := GEOGRAPHY.hq_position()
	if not GEOGRAPHY.has_hq_position():
		draw_legacy_hq_relief()
		hq = CAMPAIGN_BASE
		zagreb = LEGACY_CITY_POINTS[city_route.back()] if level == BOSNIA_FINAL_LEVEL and city_route.size() == 10 else LEGACY_CITY_POINTS[4]
		text_at("SCHEMATIC FLIGHT - HQ COORDINATES UNDEFINED",65,900,17,Color(1.0,0.78,0.48))
	var progress: float = clampf(shop_arrival_elapsed / hq_flight_seconds(), 0.0, 1.0)
	# Ease into a faster flight, then decelerate before arrival.
	var eased: float = smoothstep(0.0, 1.0, progress)
	var ship_pos: Vector2 = zagreb.lerp(hq, eased)
	draw_rect(Rect2(18.0, 27.0, 684.0, 148.0), Color(0.025, 0.065, 0.14, 0.95))
	text_at("ADRIATIC UPRISING", 134.0, 78.0, 34, Color(0.95, 0.97, 1.0))
	text_at("RETURNING TO HEADQUARTERS", 148.0, 121.0, 23, Color(0.63, 0.94, 1.0))
	text_at("BOSNIA LIBERATED" if level == BOSNIA_FINAL_LEVEL else "CROATIA LIBERATED", 239.0, 154.0, 18, Color(0.50, 1.0, 0.72))
	# Show the five freed Croatian cities without unlocking Bosnia.
	for i in range(10 if level == BOSNIA_FINAL_LEVEL else 5):
		var city: Vector2 = CITY_POINTS[i] if GEOGRAPHY.has_hq_position() else LEGACY_CITY_POINTS[i]
		draw_circle(city, 8.0, Color(0.32, 0.92, 0.54))
		draw_arc(city, 14.0, 0.0, TAU, 24, Color(0.55, 1.0, 0.72), 2.0, true)
	text_at(city_name() if level == BOSNIA_FINAL_LEVEL else "ZAGREB", zagreb.x - 82.0, zagreb.y - 25.0, 17, Color(0.75, 1.0, 0.83))
	draw_line(zagreb, hq, Color(0.13, 0.38, 0.51, 0.8), 3.0, true)
	draw_line(zagreb, ship_pos, Color(0.47, 0.94, 1.0, 0.95), 5.0, true)
	# The same command-vessel artwork, fitted to the existing small map marker.
	var heading: Vector2 = (hq - zagreb).normalized()
	PLAYER_SHIP.draw(self,ship_pos,1.0 if progress>.01 and progress<.99 else 0.0,30.0/72.0,heading.angle()+PI*.5)
	text_at("FLIGHT TO HQ  %d%%" % int(progress * 100.0), 229.0, 865.0, 20, Color(0.76, 0.92, 1.0))


func draw_hq_debriefing(opacity: float = 1.0) -> void:
	draw_set_transform(Vector2((W-BASE_W)*0.5,0))
	GEOGRAPHY.draw_hq_scene(self,hq_elapsed,opacity,false)
	draw_rect(Rect2(35,90,650,775),Color(0.025,0.07,0.13,0.91*opacity))
	draw_rect(Rect2(35,90,650,5),Color(0.27,0.82,1.0,opacity))
	text_at(GEOGRAPHY.HQ_NAME,110,141,28,Color(0.67,0.92,1.0,opacity))
	text_at("HEADQUARTERS - DEBRIEFING",165,174,21,Color(0.67,0.92,1.0,opacity))
	text_at(GEOGRAPHY.HQ_REGION,148,207,16,Color(.66,.83,.78,opacity))
	GEOGRAPHY.draw_hq_interior(self,opacity)
	# Small command-center ship-status display; dialogue and progression untouched.
	draw_rect(Rect2(490,709,140,33),Color(.025,.075,.10,.92*opacity))
	text_at("COMMAND VESSEL",497,730,11,Color(.6,.8,.85,opacity))
	PLAYER_SHIP.draw_icon(self,Vector2(608,726),.40,0,opacity)
	var speaker: String = String(current_hq_speakers()[hq_dialogue_index])
	var line: String = String(current_hq_lines()[hq_dialogue_index])
	if speaker == "ONE WEEK LATER":
		text_at("ONE WEEK LATER",185,444,38,Color(0.93,0.87,0.59,opacity))
	else:
		text_at(speaker+":",85,286,28,Color(1.0,0.82,0.48,opacity) if speaker == "CAPTAIN" else Color(0.48,0.88,1.0,opacity))
		var current := ""
		var y := 346.0
		for word in line.split(" "):
			var candidate: String = current+" "+word if not current.is_empty() else word
			if font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x > 530.0 and not current.is_empty():
				text_at(current,86,y,21,Color(1,1,1,opacity))
				y += 39.0
				current = word
			else:
				current = candidate
		if not current.is_empty():
			text_at(current,86,y,21,Color(1,1,1,opacity))
	text_at("ENTER / SPACE - NEXT    AUTO ADVANCE",143,807,18,Color(0.56,0.98,0.79,opacity))
	text_at("%d / %d" % [hq_dialogue_index+1,current_hq_lines().size()],315,752,16,Color(0.66,0.8,0.95,opacity))
	draw_set_transform(Vector2.ZERO)

func draw_montenegro_travel() -> void:
	var time := montenegro_travel_elapsed
	var hq := GEOGRAPHY.hq_position() if GEOGRAPHY.has_hq_position() else CAMPAIGN_BASE
	var destination: Vector2 = GEOGRAPHY.PODGORICA if GEOGRAPHY.has_hq_position() else BRIMSTONE.PODGORICA_MAP_POSITION
	var pose := BRIMSTONE.travel_pose(time,hq,Vector2(player_x,PLAYER_Y),destination)
	var zoom: float = pose["zoom"]
	var offset: Vector2 = pose["offset"]
	var route_pos: Vector2 = pose["route_position"]
	var direction := (destination-hq).normalized()
	var side := Vector2(-direction.y,direction.x)
	draw_set_transform(offset,0.0,Vector2.ONE*zoom)
	if GEOGRAPHY.has_hq_position():
		draw_balkan_relief(true,false,zoom)
	else:
		draw_legacy_hq_relief(false)
	# Runway and route are anchored to the established HQ, never a new location.
	draw_line(hq-direction*24,hq+direction*24,Color(0.10,0.19,0.24),22,true)
	draw_line(hq-direction*19,hq+direction*19,Color(0.63,0.81,0.84),1.5,true)
	for mark in [-1.0,1.0]:
		draw_circle(hq+side*14+direction*mark*20,2.0,Color(0.36,0.98,0.72))
		draw_circle(hq-side*14+direction*mark*20,2.0,Color(0.36,0.98,0.72))
	draw_line(hq,destination,Color(0.27,0.58,0.69,0.30),1.0,true)
	# Static chevrons make the southeast heading legible before the ship moves.
	for fraction in [0.36,0.68]:
		var tip: Vector2 = hq.lerp(destination,fraction)
		draw_polyline(PackedVector2Array([tip-direction*6+side*3,tip,tip-direction*6-side*3]),Color(0.61,0.91,1.0,0.65),1.0,true)
	if route_pos.distance_squared_to(hq) > 0.01:
		draw_line(hq,route_pos,Color(0.29,0.86,1.0,0.13),7.0,true)
		draw_line(hq,route_pos,Color(0.52,0.94,1.0,0.65),2.0,true)
	draw_circle(destination,7,Color(1.0,0.69,0.26))
	draw_arc(destination,13,0,TAU,24,Color(1.0,0.79,0.44,0.6),1.5,true)
	draw_set_transform(Vector2.ZERO)
	var hq_screen := hq*zoom+offset
	var destination_screen := destination*zoom+offset
	text_at(GEOGRAPHY.HQ_NAME,clampf(hq_screen.x-135,24,430),clampf(hq_screen.y-22,145,865),17,Color(0.64,0.97,0.84))
	text_at("PODGORICA",destination_screen.x-95,destination_screen.y+30,17,Color(1.0,0.84,0.55))
	if float(pose["arrival_blend"]) > 0.0:
		BRIMSTONE.draw_background(self,0.0,float(pose["arrival_blend"]))
	# One ship is drawn through all phases; its final pose equals live gameplay.
	draw_set_transform(pose["position"],float(pose["rotation"]),Vector2.ONE*float(pose["scale"]))
	draw_player_ship_25d(Vector2.ZERO,float(pose["engine"]))
	draw_set_transform(Vector2.ZERO)
	var title_fade := 1.0-smoothstep(11.2,BRIMSTONE.TRAVEL_SECONDS,time)
	draw_rect(Rect2(0,0,W,26),Color(0.0,0.02,0.04,0.9*title_fade))
	draw_rect(Rect2(0,H-26,W,26),Color(0.0,0.02,0.04,0.9*title_fade))
	draw_rect(Rect2(18,38,684,77),Color(0.02,0.06,0.12,0.9*title_fade))
	var title: String = "PODGORICA — OPERATION BRIMSTONE" if pose["phase"] == "PODGORICA ARRIVAL" else pose["phase"]
	text_at(title,32,71,24,Color(0.81,0.96,1.0,title_fade))
	text_at("NEW MISSION: OPERATION BRIMSTONE",32,99,16,Color(1.0,0.78,0.4,title_fade))
	if not GEOGRAPHY.has_hq_position():
		text_at("SCHEMATIC ROUTE - HQ POSITION UNDEFINED",32,141,16,Color(1.0,0.78,0.48,title_fade))
	text_at("P / ESC - PAUSE TRAVEL",26,913,14,Color(0.72,0.87,0.95,title_fade))
	if time < 0.45:
		draw_hq_debriefing(1.0-smoothstep(0.0,0.45,time))
	if game_paused:
		draw_rect(Rect2(0,0,W,H),Color(0.0,0.02,0.05,0.6))
		text_at("TRAVEL PAUSED",235,450,30,Color(0.8,0.95,1.0))
		text_at("P / ESC - RESUME     M - MAIN MENU",161,500,18)

func draw_combat_status_hud() -> void:
	if level == BRIMSTONE.LEVEL:
		text_at("PODGORICA LVL 51 SURVIVAL  SCORE %d" % score,20,35,18)
	else:
		var wave_label := "PREPARING" if state == "intermission" else "WAVE %d/%d" % [waves_spawned,waves_for_level()]
		text_at("%s LVL %d/%d %s SCORE %d" % [city_name(), level, MAX_LEVEL, wave_label, score], 20, 35, 18)
	PLAYER_SHIP.draw_icon(self,Vector2(36,56))
	text_at("x%d     SCRAP %d" % [lives, scrap], 61, 66, 21, Color(0.8, 0.95, 0.7))
	text_at("BEST %d" % maxi(score, int(high_scores[0]["score"]) if not high_scores.is_empty() else 0), W-190, 66, 19, Color(1.0, 0.88, 0.5))
	if debug_run:
		text_at("DEBUG RUN", W-130, 177 if level == BRIMSTONE.LEVEL else 132, 16, Color(1.0, 0.65, 0.35))
	if god_mode:
		text_at("GOD MODE / ONE SHOT [O]", W-280, 101, 17, Color(0.35, 1.0, 0.68))
	for orb_i in range(4):
		var orb_color: Color = ORB_COLORS[orb_i]
		draw_circle(Vector2(W*0.5-36.0 + float(orb_i) * 24.0, 59.0), 8.0, orb_color if (collected_orb_mask & (1 << orb_i)) != 0 else Color(0.2, 0.25, 0.34))
	if boss_active and not boss.is_empty():
		# Boss bars stay centered even when the desktop viewport expands sideways.
		if ability_time > 0.0:
			text_at("R ACTIVE %.1fs" % ability_time, 20, 96, 12, Color(0.3, 1.0, 1.0))
		elif ability_cooldown > 0.0:
			text_at("R CD %.1fs" % ability_cooldown, 20, 96, 12, Color(0.9, 0.75, 0.5))
		else:
			text_at("R READY Lv.%d" % ability_level, 20, 96, 12, Color(0.4, 1.0, 0.7))
	elif ability_time > 0.0:
		text_at("R SHIELD: %.1fs" % ability_time, 20, 96, 19, Color(0.3, 1.0, 1.0))
	elif ability_cooldown > 0.0:
		text_at("R RECHARGE: %.1fs" % ability_cooldown, 20, 96, 19, Color(0.9, 0.75, 0.5))
	else:
		text_at("R SHIELD READY (Lv.%d)" % ability_level, 20, 96, 19, Color(0.4, 1.0, 0.7))
	draw_brimstone_skill_hud()

func draw_game_pause_overlay() -> void:
	if game_paused and (state in ["playing", "intermission", "boss_intro", "boss_rewards", "pre_boss_shop_wait", "podgorica_intro"] or state.begins_with("final_")):
		draw_rect(Rect2(0, 0, W, H), Color(0.0, 0.02, 0.06, 0.78))
		if pause_screen == "options":
			draw_options_menu(true)
		elif pause_screen == "bindings":
			draw_bindings_menu()
		elif pause_screen == "item_guide":
			draw_item_guide()
		elif pause_screen == "confirm":
			draw_set_transform(Vector2((W-BASE_W)*0.5,0))
			draw_rect(Rect2(65, 319, 590, 308), Color(0.06, 0.11, 0.23, 0.99))
			draw_rect(Rect2(65, 319, 590, 5), Color(0.97, 0.57, 0.30))
			text_at("ARE YOU SURE?", 203, 381, 34, Color(1.0, 0.85, 0.70))
			text_at("If you leave now, all unsaved", 114, 435, 22)
			text_at("progress will be lost.", 218, 468, 22)
			text_at("Your last checkpoint stays saved.", 139, 508, 18, Color(0.69, 0.89, 1.0))
			for choice in range(2):
				var selected := pause_confirm_yes == (choice == 0)
				var x := 157.0 + float(choice) * 226.0
				draw_rect(Rect2(x, 533, 185, 55), Color(0.68, 0.25, 0.25) if selected and choice == 0 else (Color(0.15, 0.50, 0.45) if selected else Color(0.12, 0.19, 0.29)))
				text_at("YES" if choice == 0 else "NO", x + 66.0, 571, 26, Color.WHITE)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_set_transform(Vector2((W-BASE_W)*0.5,0))
			draw_rect(Rect2(122, 285, 476, 374), Color(0.06, 0.12, 0.23, 0.99))
			draw_rect(Rect2(122, 285, 476, 5), Color(0.28, 0.78, 1.0))
			text_at("GAME PAUSED", 222, 358, 35, Color(0.9, 0.96, 1.0))
			for i in range(3):
				var label: String = ["RESUME", "OPTIONS", "MAIN MENU"][i]
				var y := 391.0 + float(i) * 65.0
				draw_rect(Rect2(173, y, 375, 52), Color(0.17, 0.48, 0.67) if pause_menu_selection == i else Color(0.09, 0.17, 0.29))
				text_at(label, 268 if i != 2 else 254, y + 34, 25)
			text_at("ARROWS / ENTER SELECT   ESC RESUME", 160, 623, 16, Color(0.73, 0.88, 1.0))
			draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	MINIBOSS_ART.hide(self)
	if state == "cinematic_intro":
		draw_rect(Rect2(0,0,W,H),Color.BLACK)
		return
	sync_level_intro()
	if FINAL_ART.draw(self) or ORB_PROGRESS.draw(self) or SR_FLOW.draw(self) or MAC_FLOW.draw(self): return
	if state == "montenegro_travel":
		draw_montenegro_travel()
		return
	if state == "menu_confirm_new":
		draw_new_game_confirmation()
		return
	if state == "main_menu":
		draw_main_menu()
		if show_performance_stats:
			var fps_menu := Engine.get_frames_per_second()
			var frame_ms_menu := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			draw_rect(Rect2(474.0, 236.0, 231.0, 65.0), Color(0.025, 0.06, 0.13, 0.94))
			text_at("FPS %d" % fps_menu, 492.0, 264.0, 23, Color(0.52, 1.0, 0.63) if fps_menu >= 55 else Color(1.0, 0.58, 0.43))
			text_at("CPU frame %.1f ms [F3]" % frame_ms_menu, 490.0, 288.0, 15, Color(0.84, 0.91, 1.0))
		return
	if state == "menu_options":
		draw_options_menu()
		if show_performance_stats:
			var fps_options := Engine.get_frames_per_second()
			var frame_ms_options := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			draw_rect(Rect2(474.0, 236.0, 231.0, 65.0), Color(0.025, 0.06, 0.13, 0.94))
			text_at("FPS %d" % fps_options, 492.0, 264.0, 23, Color(0.52, 1.0, 0.63) if fps_options >= 55 else Color(1.0, 0.58, 0.43))
			text_at("CPU frame %.1f ms [F3]" % frame_ms_options, 490.0, 288.0, 15, Color(0.84, 0.91, 1.0))
		return
	if state == "menu_bindings":
		draw_bindings_menu()
		return
	if state == "menu_item_guide":
		draw_item_guide()
		return
	if state == "menu_highscores":
		draw_high_scores_screen()
		if show_performance_stats:
			var fps_scores := Engine.get_frames_per_second()
			var frame_ms_scores := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			draw_rect(Rect2(474.0, 236.0, 231.0, 65.0), Color(0.025, 0.06, 0.13, 0.94))
			text_at("FPS %d" % fps_scores, 492.0, 264.0, 23, Color(0.52, 1.0, 0.63) if fps_scores >= 55 else Color(1.0, 0.58, 0.43))
			text_at("CPU frame %.1f ms [F3]" % frame_ms_scores, 490.0, 288.0, 15, Color(0.84, 0.91, 1.0))
		return
	
	var is_playfield := state in ["shop", "playing", "intermission", "boss_intro", "boss_rewards", "shop_arrival", "pre_boss_shop_wait", "brimstone_complete", "brimstone_trial", "podgorica_intro"]
	var has_animated_port := is_playfield and (in_serbia() or in_macedonia() or in_bosnia() or city_name() in ["ZADAR", "RIJEKA", "SPLIT", "OSIJEK", "ZAGREB"])
	if has_animated_port: draw_campaign_background()

	# Both animated backdrops are opaque; skip ornamental stars behind them.
	if not has_animated_port:
		for star in stars:
			draw_circle(star, 1.5, Color(0.45, 0.65, 0.9, 0.55))
	if level != BRIMSTONE.LEVEL or brimstone_trial_stage != 2:
		draw_combat_status_hud()
	if not active_multipliers.is_empty():
		draw_rect(Rect2(W-330, 168, 316, 65), Color(0.17, 0.10, 0.26, 0.90))
		text_at("SCORE x%d" % score_multiplier(), W-316, 195, 24, Color(1.0, 0.85, 0.35))
		text_at("%.1fs remaining" % multiplier_time_left(), W-315, 220, 17, Color(0.95, 0.85, 1.0))
	if state == "playing" or state == "intermission" or state == "boss_intro" or state == "boss_rewards" or state == "pre_boss_shop_wait" or state == "podgorica_intro":
		if (brimstone_trial_stage > 0 and brimstone_trial_stage != 2) or invulnerable <= 0.0 or int(float(Time.get_ticks_msec()) / 100.0) % 2 == 0 or (montenegro_just_arrived and level_time < 1.0):
			
			draw_player_ship_25d(Vector2(player_x, PLAYER_Y))

		if ability_time > 0.0:
			draw_arc(Vector2(player_x, PLAYER_Y), 43.0, 0.0, TAU, 48, Color(0.3, 0.95, 1.0, 0.95), 5.0)
	for bullet in player_bullets:
		if bullet.get("arc_pulse",false): continue
		var shot_pos: Vector2 = bullet["pos"]
		var shot_velocity: Vector2 = bullet["velocity"]
		var direction := shot_velocity.normalized()
		if bool(bullet.get("arc",false)):
			draw_arc_zap(shot_pos-direction*35,shot_pos+direction*35,1.0,shot_pos.y)
		else:
			FINAL_LOOK.projectile(self,bullet)
		if bool(bullet.get("brimstone",false)):
			FINAL_LOOK.fire_coating(self,bullet,level_time)
	for shot in enemy_bullets:
		draw_circle(shot, 8.0, Color(.04,.045,.09))
		draw_circle(shot, 6.5, Color(1.0,.30,.16))
		draw_circle(shot+Vector2(-1,-1), 2.6, Color(1,.92,.60))
	for bullet in radial_bullets:
		if bullet.get("homing",false):
			MAC_COMBAT.draw_homing(self,bullet)
			continue
		var radial_pos: Vector2 = bullet["pos"]
		if radial_pos.x < -10.0 or radial_pos.x > W + 10.0 or radial_pos.y < -10.0 or radial_pos.y > H + 10.0:
			continue
		draw_mesh(BOSS_PROJECTILE_VISUALS.mesh_for(bullet.get("color",Color(1.0,.35,.65))),null,Transform2D(0.0,radial_pos))
	for enemy in enemies:
		var pos: Vector2 = enemy["pos"]
		if enemy.get("nm_waiting",false): continue
		# Visibility check affects rendering only: off-screen enemies still fly,
		# shoot, take damage and count toward level completion as before.
		if pos.x < -58.0 or pos.x > W + 58.0 or pos.y < -58.0 or pos.y > H + 58.0:
			continue
		var enemy_kind := int(enemy["kind"])
		var enemy_visual_scale := ENEMY_VISUALS.scale_for(enemy_kind,is_croatian_tank(enemy))
		if level == BRIMSTONE.LEVEL:
			PODGORICA_ART.enemy(self,enemy,level_time)
			continue
		if int(enemy["kind"]) >= 10:
			SR_ART.draw_enemy(self,enemy)
			continue
		if int(enemy["kind"]) >= 6:
			MACEDONIA.draw_enemy(self,enemy,level_time)
			continue
		if int(enemy["kind"]) in [0,2,3,5]:
			draw_horde_light_enemy(pos,int(enemy["kind"]),enemy_visual_scale)
			continue
		if enemy_kind == 1 and is_croatian_tank(enemy) and CACHED_COMBAT_ART.tank(self,enemy,enemy_visual_scale): continue
		match int(enemy["kind"]):
			0:
				draw_jellyfish_25d(pos,NAN,NAN,enemy_visual_scale)
			1:
				if is_croatian_tank(enemy):
					draw_crab_25d(coral_colossus_draw_position(enemy), maxi(0, ceili(float(enemy["hp"]))), ceili(float(enemy.get("visual_armor_max_hp", enemy["hp"]))),enemy_visual_scale)
				else:
					draw_crab_25d(pos,-1,0,enemy_visual_scale)
			2:
				draw_eel_25d(pos,NAN,NAN,enemy_visual_scale)
			3:
				draw_atlantean_lancer(pos,enemy_visual_scale)
			4:
				draw_coral_colossus(coral_colossus_draw_position(enemy), int(enemy.get("armor_left", 3)), in_bosnia(),enemy_visual_scale)
			5:
				draw_abyssal_siren(pos,NAN,enemy_visual_scale)
	if boss_active and not boss.is_empty():
		var pos: Vector2 = boss["pos"]
		draw_boss_25d(pos)
		var boss_bar_width := minf(840.0,W*.62)
		var boss_bar_left := (W-boss_bar_width)*0.5
		if spin_countdown > 0.0:
			if MINIBOSS_ATTACKS.applies(self):
				MINIBOSS_ATTACKS.draw_warning(self)
			else:
				draw_arc(pos, boss_shield_radius()+6.0, 0.0, TAU, 64, Color(1.0, 0.25, 0.65, 0.9), 5.0)
				text_at("360 ATTACK!  R SHIELD!", 201, 230, 25, Color(1.0, 0.5, 0.65))
		if in_serbia() and boss_warning_time > 0:
			SR_COMBAT.draw_warning(self)
		elif in_macedonia() and boss_warning_time > 0.0:
			MAC_COMBAT.draw_warning(self)
		elif level != CROATIA_FINAL_LEVEL and boss_warning_time > 0.0:
			# Keep the regular lieutenants' aimed-shot telegraph; hide it for the final Guardian.
			draw_rect(Rect2(boss_warning_x - 47.0,boss_attack_origin(Vector2(0,38)).y,94.0,maxf(0,H-80.0-boss_attack_origin(Vector2(0,38)).y)), Color(1.0, 0.16, 0.1, 0.16))
			draw_line(Vector2(boss_warning_x,boss_attack_origin(Vector2(0,38)).y), Vector2(boss_warning_x, H - 80.0), Color(1.0, 0.35, 0.25, 0.7), 2.0)
		# HP remains the main red bar. Separate shield HP segments sit directly below it.
		draw_rect(Rect2(boss_bar_left, 85, boss_bar_width, 12), Color(0.25, 0.25, 0.35))
		draw_rect(Rect2(boss_bar_left, 85, boss_bar_width * clampf(float(boss["hp"]) / float(boss["max_hp"]), 0.0, 1.0), 12), Color(0.9, 0.25, 0.3))
		var shield_max := 2
		var shield_segment_width := boss_bar_width / float(shield_max)
		var shield_fraction := clampf(boss_shield_hp / maxf(1.0, boss_shield_max_hp), 0.0, 1.0)
		draw_rect(Rect2(boss_bar_left, 102, boss_bar_width, 9), Color(0.09, 0.19, 0.31))
		for shield_segment in range(shield_max):
			var segment_left := boss_bar_left + float(shield_segment) * shield_segment_width
			var segment_fill := clampf(shield_fraction * float(shield_max) - float(shield_segment), 0.0, 1.0)
			draw_rect(Rect2(segment_left + 2.0, 103.0, shield_segment_width - 4.0, 7.0), Color(0.12, 0.24, 0.36))
			if segment_fill > 0.0:
				draw_rect(Rect2(segment_left + 2.0, 103.0, (shield_segment_width - 4.0) * segment_fill, 7.0), Color(0.27, 0.83, 1.0))
		var shield_hp_text := "%d/%d" % [ceili(boss_shield_hp), ceili(boss_shield_max_hp)]
		var boss_status := "ZONE GUARDIAN | SHIELD: %s HP" % shield_hp_text if level == CROATIA_FINAL_LEVEL else ("DROWNED KING | SHIELD: %s HP" % shield_hp_text if level == BOSNIA_FINAL_LEVEL else "CITY GUARDIAN | SHIELD: %s HP" % shield_hp_text)
		if in_serbia(): boss_status = SERBIA.BOSSES[SERBIA.city(level,sr_route)]+" | SHIELD: "+shield_hp_text
		if in_macedonia(): boss_status = MACEDONIA.BOSSES[MACEDONIA.city(level,nm_route)]+" | SHIELD: "+shield_hp_text
		text_at(boss_status, boss_bar_left+24.0, 135, 16 if in_macedonia() else 18)
		if in_macedonia():
			var phase_label: String = ["ORICHALC BARRAGE","TWIN SPIRAL","RIFT SIEGE"][clampi(boss_phase,1,3)-1] if level == MACEDONIA.LAST else ("ARMORED" if boss_phase == 1 else "EXPOSED CORE")
			text_at("PHASE %d — %s" % [boss_phase,phase_label],185,158,13,Color(1,.79,.4))
	for drop in drops:
		var pos: Vector2 = drop["pos"]
		if drop.get("kind", "scrap") == "multiplier":
			draw_texture_rect_region(CACHED_COMBAT_ART.EFFECT_ATLAS,Rect2(pos-Vector2.ONE*(80.0/3),Vector2.ONE*(160.0/3)),CACHED_COMBAT_ART.tile_rect(87))
			text_at("x%d" % int(drop["factor"]), pos.x - 15.0, pos.y + 7.0, 22, Color.WHITE)
		elif drop.get("kind", "scrap") == "white_orb":
			draw_circle(pos, 23.0, Color(0.5, 0.78, 1.0, 0.55))
			draw_circle(pos, 17.0, Color(1.0, 1.0, 1.0))
			draw_circle(pos + Vector2(-5.0, -6.0), 6.0, Color(0.77, 0.93, 1.0))
		elif drop.get("kind", "scrap") == "life_orb":
			var orb_color: Color = ORB_COLORS[int(drop["orb_index"])]
			draw_circle(pos, 19.0, orb_color.darkened(0.45))
			draw_circle(pos, 13.0, orb_color)
			draw_circle(pos + Vector2(-4.0, -5.0), 4.0, Color(1.0, 1.0, 1.0, 0.9))
		elif drop.get("kind", "scrap") == "single_shot":
			draw_weapon_pickup_ship(pos, 1, Color(0.21, 0.57, 0.83))
		elif drop.get("kind", "scrap") == "extra_speed" or drop.get("kind", "scrap") == "extra_bullet":
			var is_speed: bool = String(drop.get("kind", "")) == "extra_speed"
			draw_rect(Rect2(pos.x - 14.0, pos.y - 14.0, 28.0, 28.0), Color(0.06, 0.22, 0.41) if is_speed else Color(0.35, 0.16, 0.08))
			draw_rect(Rect2(pos.x - 11.0, pos.y - 11.0, 22.0, 22.0), Color(0.20, 0.57, 0.95) if is_speed else Color(0.95, 0.55, 0.17))
			text_at("S" if is_speed else "B", pos.x - 7.0, pos.y + 7.0, 20, Color.WHITE)
		elif drop.get("kind", "scrap") == "double_shot":
			draw_weapon_pickup_ship(pos, 2, Color(0.14, 0.42, 0.81))
		elif drop.get("kind", "scrap") == "triple_shot":
			draw_weapon_pickup_ship(pos, 3, Color(0.56, 0.26, 0.79))
		else:
			CACHED_COMBAT_ART.circle(self,pos, 9.0, Color(0.95, 0.82, 0.25))
			CACHED_COMBAT_ART.circle(self,pos, 4.0, Color(0.45, 0.3, 0.08))
	for arc_fx in arc_lightning_effects:
		var from_pos: Vector2 = arc_fx["from"]
		var to_pos: Vector2 = arc_fx["to"]
		var alpha: float = clampf(float(arc_fx["time"]) / float(arc_fx.get("duration",.23)), 0.0, 1.0)
		if bool(arc_fx.get("impact", false)):
			draw_arc_burst(to_pos, alpha)
		else:
			draw_arc_zap(from_pos, to_pos, alpha, float(arc_fx.get("seed",from_pos.x+from_pos.y)),bool(arc_fx.get("brimstone",false)))
			if arc_fx.get("brimstone", false):
				draw_arc_zap(from_pos+Vector2(2,1),to_pos+Vector2(2,1),alpha*.25,float(arc_fx.get("seed",0))+19)
				draw_circle(to_pos,7,Color(1,.4,.03,alpha*.65))
			draw_arc_burst(to_pos, alpha * 0.85)
	draw_armor_fragments()
	draw_coral_armor_feedback()
	draw_enemy_destructions()
	for impact in brimstone_impacts:
		BRIMSTONE.draw_impact(self, impact["pos"], float(impact["time"]))
	for effect in explosions:
		var pos: Vector2 = effect["pos"]
		if effect.get("plasma",false):
			var fade := clampf(float(effect["time"])/.24,0,1)
			var radius := 8+(1-fade)*34
			draw_circle(pos,radius,Color(.1,1,.65,fade*.2))
			draw_arc(pos,radius,0,TAU,20,Color(.3,1,.72,fade),3,true)
			draw_circle(pos,6*fade,Color(.9,1,.94,fade))
			for ray in range(8):
				var direction := Vector2.from_angle(ray*TAU/8)
				draw_line(pos+direction*radius*.6,pos+direction*radius*1.3,Color(.4,1,.78,fade),2,true)
			continue
		draw_arc(pos, 30.0 * float(effect["time"]) / 0.3 + 8.0, 0, TAU, 20, Color(1.0, 0.68, 0.2), 4.0)
	for bonus in bonus_popups:
		var label_pos: Vector2 = bonus["pos"]
		var opacity: float = clampf(float(bonus["time"]) / 0.65, 0.0, 1.0)
		var bonus_text: String = String(bonus.get("label", "+10,000"))
		var label_width: float = font.get_string_size(bonus_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
		var label_x: float = clampf(label_pos.x - label_width * 0.5 + 37.0, 8.0, W - label_width - 8.0)
		var popup_color: Color = bonus.get("color", Color(1.0, 0.88, 0.25))
		text_at(bonus_text, label_x, label_pos.y, 27, Color(popup_color.r, popup_color.g, popup_color.b, opacity))
	if in_macedonia() and not boss_active: text_at(MACEDONIA.SCENERY.title(MACEDONIA.city(level,nm_route),city_mission()),20,158,14,Color(.72,.85,.86))
	if level == BRIMSTONE.LEVEL and brimstone_trial_stage == 2:
		# Entering enemies fly behind the status strip instead of hiding its labels.
		draw_rect(Rect2(0,0,W,180),Color(.025,.065,.11,.98))
		draw_combat_status_hud()
	draw_ship_status_hud()
	draw_brimstone_mission_hud()
	draw_survival_wave_warning()
	draw_podgorica_intro()
	COMBAT_PROGRESS.draw_completion(self)
	if in_macedonia() and state == "boss_rewards":
		draw_set_transform(Vector2((W-BASE_W)*0.5,0))
		text_at(city_name()+" LIBERATED",150,213,27,Color(.52,1,.78))
		text_at("COLLECT THE WHITE ORB" if level == 71 and not macedonia_white_orb_secured else "COLLECT REWARDS",215 if level == 71 else 245,244,18,Color(.74,.9,1))
		draw_set_transform(Vector2.ZERO)
	if state in ["brimstone_briefing", "brimstone_complete"]:
		draw_set_transform(Vector2((W-BASE_W)*0.5,0))
		draw_rect(Rect2(35,325,650,275),Color(0.035,0.07,0.13,0.98))
		draw_rect(Rect2(35,325,650,5),Color(1.0,0.42,0.08))
		text_at("NEW MISSION: OPERATION BRIMSTONE" if state == "brimstone_briefing" else "OPERATION BRIMSTONE COMPLETE",65,390,23,Color(1.0,0.75,0.28))
		text_at("PODGORICA, MONTENEGRO - LEVEL 51",77,438,22)
		text_at("Survive 10 minutes while the Cannon is completed." if state == "brimstone_briefing" else "BRIMSTONE skill unlocked. Podgorica is safe.",66,480,19)
		text_at("ENTER - BEGIN OPERATION" if state == "brimstone_briefing" else "RETURNING TO VELEBIT HQ   ENTER / N - CONTINUE",65,554,18,Color(0.5,0.9,1.0))
		draw_set_transform(Vector2.ZERO)
	if state == "boss_intro":
		draw_set_transform(Vector2((W-BASE_W)*0.5,0))
		# Separate lieutenant announcement instead of an abrupt boss spawn.
		draw_rect(Rect2(42, 338, 636, 190), Color(0.08, 0.07, 0.17, 0.94))
		draw_rect(Rect2(42, 338, 636, 5), Color(0.8, 0.36, 0.94))
		if in_serbia():
			text_at(SERBIA.BOSSES[SERBIA.city(level,sr_route)],130,421,27,Color(1,.8,.3))
			text_at("PREPARE FOR BATTLE",200,478,26)
		elif in_macedonia():
			text_at(MACEDONIA.BOSSES[MACEDONIA.city(level,nm_route)],95,421,24,Color(1,.8,.3))
			text_at("PREPARE FOR BATTLE",200,478,26)
		elif level == CROATIA_FINAL_LEVEL:
			text_at("THE GUARDIAN HAS COME", 136, 405, 29, Color(1.0, 0.91, 0.9))
			text_at("TO DEAL WITH YOU", 198, 448, 29, Color(1.0, 0.74, 0.77))
			text_at("PERSONALLY", 259, 492, 33, Color(1.0, 0.53, 0.62))
		else:
			text_at("THE GUARDIAN OF THIS ZONE", 85, 403, 29, Color(0.95, 0.85, 1.0))
			text_at("HAS SENT HIS LIEUTENANT", 103, 445, 28, Color(0.95, 0.85, 1.0))
			text_at("TO DEAL WITH YOU", 207, 487, 29, Color(1.0, 0.65, 0.75))
		draw_set_transform(Vector2.ZERO)
	if state == "boss_rewards" and level in [CROATIA_FINAL_LEVEL, BOSNIA_FINAL_LEVEL]:
		draw_set_transform(Vector2((W-BASE_W)*0.5,0))
		# Keep this message visible even before the white orb is collected.
		draw_rect(Rect2(156.0, 205.0, 408.0, 63.0), Color(0.06, 0.16, 0.23, 0.88))
		if level == BOSNIA_FINAL_LEVEL:
			text_at("BOSNIA LIBERATED",180,249,30,Color(0.61,1.0,0.74))
		else:
			text_at("ZONE LIBERATED",195,249,33,Color(0.61,1.0,0.74))
		draw_set_transform(Vector2.ZERO)
		draw_final_orb_speech()
	if state == "shop":
		draw_upgrade_shop()
	elif state == "gameover" or state == "victory":
		draw_set_transform(Vector2((W-BASE_W)*0.5,0))
		if state == "victory" and not awaiting_score_name and not victory_show_scores:
			draw_campaign_finale()
		else:
			draw_leaderboard()
			if state == "victory":
				text_at("BOSNIA LIBERATED!" if in_bosnia() else "CROATIA LIBERATED!", 186, 174, 29, Color(0.45, 1.0, 0.7))
			else:
				text_at("GAME OVER", 258, 174, 29, Color(1.0, 0.35, 0.4))
		draw_set_transform(Vector2.ZERO)
	if state == "hq_dialogue":
		draw_hq_debriefing()
	if state == "shop_arrival":
		if departure_destination == "hq":
			draw_hq_flight_map()
		else:
			# Fluid six-second departure. Begin EXACTLY at the player's current
			# position: no snap to center and no full-screen cut at t=0.
			var duration: float = hq_flight_seconds() if departure_destination == "hq" else SHOP_ARRIVAL_SECONDS
			var flight_t: float = clampf(shop_arrival_elapsed / duration, 0.0, 1.0)
			var boost_t: float = clampf(shop_arrival_elapsed / (duration * 0.75), 0.0, 1.0)
			# Smooth throttle rise and strong late acceleration, continuous velocity.
			var boost: float = smoothstep(0.0, 0.70, boost_t)
			var distance: float = 1200.0 * boost_t * boost_t * boost_t
			var ship_pos := Vector2(player_x, PLAYER_Y - distance)
			# No separately drawn streaks or persistent exhaust trails. The ship
			# and its built-in animated engine flame are drawn once per frame.
			if ship_pos.y > -100.0:
				draw_player_ship_25d(ship_pos, 1.0 + boost * 3.3)
			# Fade into the map (or final shop) near the end, no message overlay.
			var fade_amount: float = smoothstep(0.80, 1.0, flight_t)
			draw_rect(Rect2(0.0, 0.0, W, H), Color(0.015, 0.04, 0.08, fade_amount))
	if state in ["playing", "intermission", "boss_intro", "boss_rewards", "pre_boss_shop_wait", "shop"]:
		text_at("M music %s [%d%%]  [ ] volume   , . SFX [%d%%]" % ["ON" if music_enabled else "OFF", int(music_volume * 100.0), int(sfx_volume * 100.0)], 19, H - 42, 15, Color(0.74, 0.90, 1.0))
	draw_game_pause_overlay()
	if nm_weapons_unlocked and state == "playing": text_at("8 TESLA   9 PRISM   0 PREVIOUS PRIMARY",160,H-63,15,Color(.8,.7,1))
	text_at("MOVE %s/%s  FIRE %s  SHIELD %s  PAUSE %s" % [binding_name(bindings[0]), binding_name(bindings[1]), binding_name(bindings[2]), binding_name(bindings[3]), binding_name(bindings[4])], 14, H - 22, 16, Color(0.65, 0.8, 0.95))
	if state == "city_select":
		draw_city_map()
	elif state == "mission_briefing":
		draw_mission_briefing()
	elif state == "city_flight":
		draw_city_flight()
	if debug_level_menu:
		draw_debug_level_menu()
	if debug_weapon_menu:
		draw_debug_weapon_menu()
	if show_performance_stats:
		var fps := Engine.get_frames_per_second()
		var frame_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		draw_rect(Rect2(474.0, 236.0, 231.0, 65.0), Color(0.025, 0.06, 0.13, 0.94))
		text_at("FPS %d" % fps, 492.0, 264.0, 23, Color(0.52, 1.0, 0.63) if fps >= 55 else Color(1.0, 0.58, 0.43))
		text_at("CPU frame %.1f ms [F3]" % frame_ms, 490.0, 288.0, 15, Color(0.84, 0.91, 1.0))
