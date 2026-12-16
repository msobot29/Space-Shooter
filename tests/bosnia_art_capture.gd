extends SceneTree
## Deterministic actual renderer captures. No player saves, no normal _ready.
class Shot extends "res://main.gd":
	var mode := "city"
	func _ready() -> void: set_process(false)
	func _process(_delta: float) -> void: pass
	func _notification(_what: int) -> void: pass
	func save_campaign_checkpoint(_checkpoint: String = "playing") -> void: pass
	func save_high_scores() -> void: pass
	func _draw() -> void:
		if mode == "gameplay":
			super._draw()
			return
		draw_campaign_background()
		for row in range(3):
			for col in range(3):
				var p := Vector2(180+col*180,230+row*160)
				if col == 0: draw_atlantean_lancer(p,ENEMY_VISUALS.scale_for(3))
				elif col == 1: draw_abyssal_siren(p,0,ENEMY_VISUALS.scale_for(5))
				else: draw_coral_colossus(p,3-row,true,ENEMY_VISUALS.scale_for(4))
			FINAL_LOOK.projectile(self,{"pos":Vector2(275,310+row*160),"velocity":Vector2(0,-600)})
			var p := Vector2(460,310+row*160)
			draw_circle(p,8,Color(.04,.045,.09))
			draw_circle(p,6.5,Color(1,.30,.16))
			draw_circle(p-Vector2.ONE,2.6,Color(1,.92,.60))
		draw_player_ship_25d(Vector2(360,800))
		if mode == "sheet":
			draw_rect(Rect2(0,0,W,H),Color(.035,.045,.065))
			for col in range(4):
				var p := Vector2(100+col*170,160)
				draw_coral_colossus(p,3-col,true,.82)
				draw_coral_colossus(p+Vector2(0,180),3-col,true,2.4)
			for col in range(3):
				var p := Vector2(150+col*210,580)
				level_time = col*.45
				draw_atlantean_lancer(p,1.05)
				draw_abyssal_siren(p+Vector2(0,120),-7+col*7,.80)
				draw_atlantean_lancer(p+Vector2(-40,260),2)
				draw_abyssal_siren(p+Vector2(50,260),-7+col*7,2)

func _initialize() -> void: run.call_deferred()
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "before" if "--before" in args else "after"
	var vp := SubViewport.new()
	vp.size = Vector2i(768,1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var g := Shot.new()
	g.font = ThemeDB.fallback_font
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.reset_bindings()
	g.state = "playing"
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.level_time = 3
	g.scenery_time = 4
	g.player_x = 360
	vp.add_child(g)
	var names := ["mostar","neum","banja_luka","tuzla","sarajevo"]
	for i in range(5):
		g.level = [26,31,36,41,50][i]
		g.mode = "city"
		g.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://build/bosnia-final-qa/%s-%s.png"%[tag,names[i]])
		if "--profile" in args:
			var samples: Array[float] = []
			for frame in range(100):
				var begin := Time.get_ticks_usec()
				g.update_background(1.0/60)
				g.scenery_time += 1.0/60
				g.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				if frame >= 20: samples.append((Time.get_ticks_usec()-begin)/1000.0)
			samples.sort()
			print("PROFILE ",tag," ",names[i]," median_ms=",samples[40]," p95_ms=",samples[76])
	g.mode = "sheet"
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://build/bosnia-final-qa/%s-enemy-armor-sheet.png"%tag)
	print("BOSNIA ART CAPTURE ",tag," complete")
	if tag == "after":
		for subject in names+["enemy-armor-sheet"]:
			var before := Image.load_from_file("res://build/bosnia-final-qa/before-%s.png"%subject)
			var after := Image.load_from_file("res://build/bosnia-final-qa/after-%s.png"%subject)
			if before == null or after == null: continue
			var pair := Image.create(before.get_width()*2,before.get_height(),false,Image.FORMAT_RGBA8)
			pair.blit_rect(before,Rect2i(Vector2i.ZERO,before.get_size()),Vector2i.ZERO)
			pair.blit_rect(after,Rect2i(Vector2i.ZERO,after.get_size()),Vector2i(before.get_width(),0))
			pair.save_png("res://build/bosnia-final-qa/comparison-%s.png"%subject)
	if "--gameplay" in args:
		var previous_mode := DisplayServer.window_get_mode()
		var previous_size := DisplayServer.window_get_size()
		g.mode = "gameplay"
		for i in range(5):
			g.level = [26,31,36,41,50][i]
			g.boss_active = false
			g.boss.clear()
			g.enemies.clear()
			g.spawn_wave()
			for e in g.enemies:
				e.pos = e.target
				e.age = 4.0
			if i == 4:
				g.launch_boss()
				g.boss.pos = Vector2(360,290)
				g.state = "playing"
				g.drowned_wave_warning = 1.0
			g.enemy_bullets.assign([Vector2(160,650),Vector2(360,600),Vector2(530,690)])
			g.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var native := vp.get_texture().get_image()
			native.save_png("res://build/bosnia-final-qa/%s-gameplay-%s-native.png"%[tag,names[i]])
			for height in [720,1080]:
				for fullscreen in [false,true]:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
					if not fullscreen: DisplayServer.window_set_size(Vector2i(height*16/9,height))
					await process_frame
					var canvas := Image.create(height*16/9,height,false,Image.FORMAT_RGBA8)
					canvas.fill(Color(.009,.012,.02))
					var view := native.duplicate()
					view.resize(height*3/4,height,Image.INTERPOLATE_LANCZOS)
					canvas.blit_rect(view,Rect2i(Vector2i.ZERO,view.get_size()),Vector2i((canvas.get_width()-view.get_width())/2,0))
					canvas.save_png("res://build/bosnia-final-qa/%s-gameplay-%s-%dp-%s.png"%[tag,names[i],height,"fullscreen" if fullscreen else "windowed"])
					print("DISPLAY QA ",names[i]," export=",canvas.get_size()," requested_fullscreen=",fullscreen," actual_mode=",DisplayServer.window_get_mode()," physical_window=",DisplayServer.window_get_size())
		DisplayServer.window_set_mode(previous_mode)
		DisplayServer.window_set_size(previous_size)
	quit()
