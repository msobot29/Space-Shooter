extends "res://tests/boss_viewport_suite.gd"
const ART = preload("res://miniboss_art.gd")
const FX = preload("res://environment_motion.gd")
@export var mcp_hold := false
var before := false
var data: Array = []
func snap(stem: String) -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := playfield.get_texture().get_image()
	expect(image.save_png(output.path_join(stem+".png"))==OK,"Capture "+stem)
	return image

func run() -> void:
	output="res://build/boss-polish-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	before="--before" in OS.get_cmdline_user_args()
	var tag := "before" if before else "after"
	playfield=SubViewport.new()
	playfield.size=Vector2i(960,1280)
	playfield.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	for number in [5,10,15,20,30,35,40,45]:
		var g := traced(1)
		debug_start(g,number)
		g.reparent(playfield)
		g.scale=Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.W=900
		g.H=1200
		g.PLAYER_Y=960
		g.player_x=450
		g.enemies.clear()
		g.begin_boss_intro()
		g.step(g.BOSS_INTRO_SECONDS+.01)
		g.boss.pos=Vector2(450,340)
		g.boss.prev_pos=g.boss.pos
		g.level_time=12
		g.scenery_time=7
		g.invulnerable=0
		g.boss_shield_hp=0
		g.boss_shields=0
		g.boss_fire_clock=.8
		var id: String=g.city_name().to_lower().replace(" ","_")
		var boss_snapshot: Dictionary=g.boss.duplicate(true)
		var scale_snapshot: float=g.boss_visual_scale()
		g.queue_redraw()
		var first := await snap(tag+"-"+id+"-idle0")
		if before:
			var water: bool=FX.settings.water_enabled
			FX.settings.water_enabled=false
			g.queue_redraw()
			await snap(tag+"-"+id+"-no-water-overlay")
			FX.settings.water_enabled=water
			var cfg=ART.settings(id)
			var rim: float=cfg.rim_intensity
			cfg.rim_intensity=0
			g.queue_redraw()
			await snap(tag+"-"+id+"-no-rim")
			cfg.rim_intensity=rim
		else:
			var changes := 0
			var fin_changes := 0
			var jaw_changes := 0
			var cfg=ART.settings(id)
			var profile: Dictionary=g.BOSS_VISUALS.profile(g)
			var pixels := Vector2(profile.width,profile.half_height*2)*g.boss_visual_scale()*g.DESIGN_TO_GAME_SCALE
			var mouth: Vector2 = Vector2(480,340*g.DESIGN_TO_GAME_SCALE)+(cfg.jaw_center-Vector2(.5,.5))*pixels
			for pose in [1,2]:
				g.level_time=12+pose*.45
				g.queue_redraw()
				var next := await snap(tag+"-"+id+"-idle"+str(pose))
				for y in range(250,480):
					for x in range(370,590):
						var delta := first.get_pixel(x,y)-next.get_pixel(x,y)
						if maxf(absf(delta.r),maxf(absf(delta.g),absf(delta.b)))>.025:
							changes+=1
							if absf(x-480)>pixels.x*.28: fin_changes+=1
							if (Vector2(x,y)-mouth).length()<pixels.x*.12: jaw_changes+=1
			expect(changes>100,"Visible organic motion "+id)
			expect(fin_changes>10,"Moving fin pixels "+id)
			expect(jaw_changes>5,"Moving jaw pixels "+id)
			expect(g.boss==boss_snapshot and g.boss_visual_scale()==scale_snapshot,"Rendering preserves boss state and dimensions "+id)
			g.boss_warning_time=.2
			g.queue_redraw()
			await snap(tag+"-"+id+"-charge")
			g.boss_warning_time=0
			g.enemy_bullets.assign([g.boss_attack_origin(Vector2(-42,38)),g.boss_attack_origin(Vector2(0,38)),g.boss_attack_origin(Vector2(42,38))])
			g.radial_bullets.assign([{"pos":g.boss.pos,"velocity":Vector2(0,350)}])
			g.queue_redraw()
			await snap(tag+"-"+id+"-projectiles")
			var art: Node2D=g.get_node("MinibossArtwork")
			expect(art.get_node("Pilot").texture!=null,"Pilot texture loaded "+id)
			var samples: Array[float]=[]
			for frame in range(30):
				var started:=Time.get_ticks_usec()
				g.level_time+=1.0/60
				g.queue_redraw()
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				if frame>=10: samples.append((Time.get_ticks_usec()-started)/1000.0)
			samples.sort()
			data.append({"city":id,"changed_pixels":changes,"fin_pixels":fin_changes,"jaw_pixels":jaw_changes,"median_ms":samples[10],"p95_ms":samples[19]})
		g.free()
	var result := {"checks":checks,"failures":failures,"device":RenderingServer.get_video_adapter_name(),"cities":data}
	FileAccess.open(output.path_join("mcp-results.json" if mcp_hold else tag+"-results.json"),FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print("BOSS POLISH QA ",JSON.stringify(result))
	if not mcp_hold: get_tree().quit(1 if failures else 0)

