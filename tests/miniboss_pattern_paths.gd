extends RefCounted
## Time-expanded horizontal reachability, independent of pattern construction.
## Collision radius 32 is conservative relative to the actual radial radius 26.
static func reachable(shots: Array, start: float, width: float, row: float, player_speed: float, lead: float) -> bool:
	var ranges: Array=[Vector2(maxf(28,start-player_speed*lead),minf(width-28,start+player_speed*lead))]
	var step:=1.0/120.0
	var events: Array=[]
	# Only times when a shot can touch the player's row matter. Free travel
	# between events expands the reachable intervals exactly at player speed.
	for shot in shots:
		var velocity: Vector2=shot.velocity
		if velocity.y<=0: return false
		var born: float=shot.get("born",0)
		var enter:=maxf(maxf(0,born),born+(row-32-float(shot.pos.y))/velocity.y)
		var leave: float=born+(row+32-float(shot.pos.y))/velocity.y
		if leave<0: continue
		for i in range(floori(enter/step),ceili(leave/step)+1): events.append(i)
	events.sort()
	var previous:=0.0
	var last_tick:=-1
	for tick in events:
		if tick==last_tick: continue
		last_tick=tick
		var time: float=tick*step
		var expanded: Array=[]
		for span in ranges:
			var a:=maxf(28,span.x-player_speed*(time-previous))
			var b:=minf(width-28,span.y+player_speed*(time-previous))
			if not expanded.is_empty() and a<=expanded.back().y:
				var last: Vector2=expanded.back()
				expanded[expanded.size()-1]=Vector2(last.x,maxf(last.y,b))
			else: expanded.append(Vector2(a,b))
		ranges=expanded
		for shot in shots:
			var born: float=shot.get("born",0)
			if time<born: continue
			var point: Vector2=shot.pos+Vector2(shot.velocity)*(time-born)
			if point.x< -25 or point.x>width+25: continue
			var dy:=absf(point.y-row)
			if dy>=32: continue
			var half:=sqrt(32*32-dy*dy)
			var next: Array=[]
			for span in ranges:
				if point.x+half<=span.x or point.x-half>=span.y:
					next.append(span)
				else:
					if point.x-half>span.x: next.append(Vector2(span.x,point.x-half))
					if point.x+half<span.y: next.append(Vector2(point.x+half,span.y))
			ranges=next
			if ranges.is_empty(): return false
		previous=time
	return not ranges.is_empty()
