extends SceneTree
## Original periodic water field, baked offline: no runtime noise shader.
func _initialize() -> void:
	var image := Image.create(512,512,false,Image.FORMAT_RGBA8)
	for y in range(512):
		for x in range(512):
			var u := x*TAU/512
			var v := y*TAU/512
			var depth := clampf(.5+.24*sin(u*2+sin(v*2)*.4)+.18*cos(v+u),0,1)
			var color := Color(.025,.115,.22).lerp(Color(.035,.265,.32),depth)
			var wave := sin(v*18+sin(u*3)*1.3+cos(u*5+v*2)*.4)
			var crossing := sin(u*7+v*4+sin(v*3)*.6)
			var glint := pow(maxf(0,wave),12)*(.25+.75*maxf(0,crossing))
			var caustic := pow(maxf(0,1-absf(sin(u*5+v*3+sin(v*4)*.4))),18)
			var grain := sin(u*63+v*41)*sin(u*37-v*29)*.0018
			color += Color(.10,.31,.35,0)*glint*.16+Color(.05,.21,.24,0)*caustic*.11+Color(grain,grain,grain,0)
			color.a = 1
			image.set_pixel(x,y,color)
	var texture := ImageTexture.create_from_image(image)
	var result := ResourceSaver.save(texture,"res://adriatic_surface.res",ResourceSaver.FLAG_COMPRESS)
	image.save_png("res://build/croatia-final-art-20261123/adriatic-surface.png")
	print("ADRIATIC SURFACE: 512x512 periodic original texture, save=",result)
	quit(0 if result==OK else 1)
