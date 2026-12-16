extends SceneTree
const ART = preload("res://croatia_environment.gd")
const CAPTURE = preload("res://tests/croatia_art_capture.gd")
func _initialize() -> void:
	var checks := 0
	for city in ART.CITIES:
		var img: Image = ART.CITIES[city].get_image()
		assert(img.get_size()==Vector2i(768,1024) and img.has_mipmaps())
		for x in range(768):
			assert(img.get_pixel(x,0).is_equal_approx(img.get_pixel(x,1023)))
			checks += 1
		for width in [540.0,720.0,900.0,1280.0]:
			var period := ART.tile_period(width)
			assert(is_equal_approx(period/width,1024.0/768.0))
			for frame in range(601):
				var offset := fposmod(ART.scroll(city,frame*.1),period)
				for tile in range(-1,3):
					var origin := Vector2(0,tile*period+offset)
					for anchor in ART.FIRE_ANCHORS[city]:
						assert(anchor.y > .125 and Rect2(0,0,1,1).has_point(anchor))
						var pos: Vector2 = ART.PIPELINE.fire_position(origin,Vector2(width,period),anchor)
						assert(((pos-origin)/Vector2(width,period)).is_equal_approx(anchor))
						checks += 1
	var g := CAPTURE.Shot.new()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	for lv in range(1,101):
		g.level = lv
		if lv <= 25: assert(ART.CITIES.has(g.city_name()))
		else: assert(not ART.CITIES.has(g.city_name()))
		checks += 1
	g.free()
	print("CROATIA ART QA PASS checks=",checks," 100 level boundaries, seamless edges, uniform aspect, terrain-local fire anchors")
	quit()
