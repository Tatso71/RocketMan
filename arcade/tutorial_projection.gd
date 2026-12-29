extends RefCounted
## Robbie's visual demonstration. The projected shapes never create game objects.
const Guide = preload("res://arcade/ocra_tutorial.gd")
const Rush = preload("res://arcade/rush.gd")
const Map = preload("res://arcade/burrow.gd")
const Pilot = preload("res://arcade/tutorial_pilot.gd")
const INK := Color("58ccff")
var pilot
var throw_origin := Vector2.INF
var throw_path := PackedVector2Array()

func draw_descent(h, s: Rush) -> void:
	if not pilot or not pilot.ready or not s.tutorial_guiding or not s.ladder_lesson_active():
		return
	var elapsed := s.descent_window()
	if elapsed<0.:
		return
	_projector(h,s,Pilot.ENTRANCE,pilot.age)
	for y in range(Map.Mine.ENTRY.y,0):
		_ladder(h,Vector2(Pilot.ENTRANCE.x,y),.6*smoothstep(0.,.15,elapsed))
	_arrows(h,s,Vector2(Pilot.ENTRANCE.x,-.35),Vector2.UP,elapsed)

func draw(h, s: Rush, guide: Guide, available: bool) -> void:
	var lesson := guide.lesson(s)
	if available and lesson==Guide.Lesson.DIG:
		_dig_markers(h,s)
	if not available or not pilot or not pilot.ready or pilot.order!=lesson:
		return
	if not s.ladder_drop.is_empty() or s.winding>0. or s.pulse_wait>0.:
		return
	var target := guide.target(s)
	if lesson==Guide.Lesson.DETONATE and not s.placed.is_empty():
		target = s.placed[0]
	if not target.is_finite():
		return
	var age: float = pilot.age
	if lesson in [Guide.Lesson.DESCEND,Guide.Lesson.DIG,Guide.Lesson.LADDER,Guide.Lesson.THROW,Guide.Lesson.DETONATE,Guide.Lesson.DOCK]:
		_projector(h,s,target,age)
	match lesson:
		Guide.Lesson.DESCEND:
			_arrows(h,s,Vector2(Map.SIDE_LADDER_X+.5,-.35),Vector2(0,-1),age)
		Guide.Lesson.DIG:
			_aim(h,s,target,age)
		Guide.Lesson.LADDER:
			_ladders(h,s,age)
		Guide.Lesson.BLOB:
			_arrows(h,s,s.buddy,s.buddy.direction_to(target),age)
		Guide.Lesson.FIRE, Guide.Lesson.BLUE:
			_aim(h,s,target,age)
		Guide.Lesson.THROW:
			if s.bombs>0:
				_throw_demo(h,s,target,age)
		Guide.Lesson.DETONATE:
			if s.pos.distance_to(target)>s.bomb_radius()+.5:
				_blast_demo(h,s,target,age)
			else:
				var retreat := Vector2(signf(s.pos.x-target.x),0)
				if retreat==Vector2.ZERO:
					retreat = Vector2.LEFT
				_arrows(h,s,s.pos+retreat*.65,retreat,age)
		Guide.Lesson.DOCK:
			if s.pos.y<-.4:
				_arrows(h,s,Vector2(Map.SIDE_LADDER_X+.5,-2.8),Vector2(0,1),age)

func _dig_markers(h, s: Rush) -> void:
	if s.pos.distance_to(Map.PRACTICE_WALL)>6.:
		return
	for cell: Vector2i in Map.PRACTICE_DIG_CELLS:
		var center := Vector2(cell)+Vector2(.5,.5)
		var p: Vector2 = h.screen(center)
		var half: float = absf(h.screen(center+Vector2(.41,0)).x-p.x)
		if s.world.cells.has(cell):
			var corners := PackedVector2Array([
				p+Vector2(-half,-half),p+Vector2(half,-half),
				p+Vector2(half,half),p+Vector2(-half,half),p+Vector2(-half,-half)])
			h.draw_polyline(corners,Color(INK,.78),2.,true)
			h.disc(p,3.,Color(INK,.85))
		else:
			h.comms.check_mark(h,p,.5,10.)

func _projector(h, s: Rush, target: Vector2, age: float) -> void:
	if s.buddy.distance_to(target)>5. or not s.world.clear_path(s.buddy,target,Vector2i(target.floor())):
		return
	var origin: Vector2 = h.screen(s.buddy+Vector2(0,.12))
	var p: Vector2 = h.screen(target)
	var direction := origin.direction_to(p)
	var flicker := .68+.18*sin(age*12.)
	var source := origin+direction*14.
	var side := direction.orthogonal()*11.
	var beam := Color(INK,.09*flicker)
	h.draw_colored_polygon(PackedVector2Array([source,p-side,p+side]),beam)
	h.draw_line(source,p,Color(INK,.25*flicker),2.,true)
	h.disc(origin+direction*15.,4.,Color(INK,.40*flicker))

func _arrows(h, s: Rush, origin: Vector2, direction: Vector2, age: float) -> void:
	var phase := fposmod(age,2.1)
	var forward := Vector2(direction.x,-direction.y)*13.
	var wing := forward.orthogonal().normalized()*16.
	for i in 3:
		var t := phase-i*.28
		if t<0. or t>1.3:
			continue
		var opacity := smoothstep(0.,.16,t)*(1.-smoothstep(.85,1.3,t))
		var point := origin+direction*t*1.9
		if s.world.solid(point):
			continue
		var p: Vector2 = h.screen(point)
		h.draw_polyline(PackedVector2Array([p-forward+wing,p+forward,p-forward-wing]),
			Color(INK,opacity*.72),4.,true)

func _aim(h, s: Rush, target: Vector2, age: float) -> void:
	var phase := fposmod(age,1.8)
	var p: Vector2 = h.screen(target)
	var origin: Vector2 = h.screen(s.buddy+Vector2(0.,.12))
	var radius := 20.+6.*sin(phase*TAU/1.8)
	var opacity := smoothstep(0.,.16,phase)*(1.-smoothstep(1.3,1.8,phase))
	var direction := origin.direction_to(p)
	var start := origin.lerp(p,smoothstep(0.,.75,phase))
	h.draw_line(start-direction*22.,start+direction*4.,Color(INK,opacity*.66),5.,true)
	h.stroke_arc(p,radius,0.,TAU,32,Color(INK,opacity*.75),2.5)
	h.draw_line(p-Vector2(9,0),p+Vector2(9,0),Color(INK,opacity*.65),2.,true)
	h.draw_line(p-Vector2(0,9),p+Vector2(0,9),Color(INK,opacity*.65),2.,true)

func _ladders(h, s, age: float) -> void:
	var missing: Array[Vector2i] = []
	for cell: Vector2i in Map.PRACTICE_RUNG_CELLS:
		if not s.world.rung(cell):
			missing.append(cell)
	var cadence := .55
	var period := cadence*missing.size()+1.35
	var phase := fposmod(age,period)
	var fade := 1.-smoothstep(period-.6,period,phase)
	for i in missing.size():
		var elapsed := phase-i*cadence
		if elapsed<0.:
			continue
		var movement := clampf(elapsed/.4,0.,1.)
		var y := lerpf(-7.,float(missing[i].y),movement*movement)
		_ladder(h,Vector2(-1.5,y),fade*smoothstep(0.,.12,elapsed))
	if missing.is_empty():
		_arrows(h,s,Vector2(-1.5,-6.5),Vector2(0,1),age)

func _ladder(h, base: Vector2, opacity: float) -> void:
	var bottom: Vector2 = h.screen(base)
	var top: Vector2 = h.screen(base+Vector2(0,1))
	var width: float = absf(h.screen(base+Vector2(.34,0.)).x-bottom.x)
	var fill := Color(INK,.12*opacity)
	var edge := Color(INK,.58*opacity)
	h.draw_rect(Rect2(top-Vector2(width,0),Vector2(width*2.,bottom.y-top.y)),fill)
	for side in [-1.,1.]:
		var offset := Vector2(width*side,0)
		h.draw_line(top+offset,bottom+offset,edge,5.,true)
		for j in 4:
			var p := top.lerp(bottom,(j+.18)/4.)+offset
			h.draw_line(p,p+Vector2(0.,5.),Color(Color("c4eeff"),.85*opacity),1.5,true)
	for j in 3:
		var p := bottom.lerp(top,(j+.5)/3.)
		h.draw_line(p-Vector2(width,0.),p+Vector2(width,0.),edge,4.,true)

func _throw_demo(h, s: Rush, target: Vector2, age: float) -> void:
	# Use the same collision and gravity model as a real throw. Pick a
	# charge that lands near the marked breccia from the player's location.
	if s.pos.distance_squared_to(throw_origin)>.0225:
		throw_origin = s.pos
		throw_path.clear()
		var best_distance := s.bomb_radius()
		var aim := Vector2(signf(target.x-s.pos.x),.08).normalized()
		for power in [.23,.4,.58,.76,.95]:
			var ball := Rush.Throw.launch(s.world,s.pos,aim,power,Rush.NORMAL)
			var points := PackedVector2Array([s.pos])
			for step in 120:
				var landed := Rush.Throw.step(s.world,ball,1./60.)
				if step%4==0 or landed:
					points.append(ball.p)
				if landed:
					var d: float = ball.p.distance_to(target)
					if d<best_distance:
						best_distance = d
						throw_path = points
					break
	if throw_path.size()<2:
		return
	var phase := fposmod(age,2.4)
	var opacity := smoothstep(0.,.2,phase)*(1.-smoothstep(1.7,2.4,phase))
	for i in throw_path.size():
		if i%2==0:
			h.disc(h.screen(throw_path[i]),2.3,Color(INK,.42*opacity))
	var progress := clampf(phase/1.1,0.,1.)*(throw_path.size()-1)
	var index := mini(floori(progress),throw_path.size()-2)
	var point: Vector2 = h.screen(throw_path[index].lerp(throw_path[index+1],progress-index))
	h.disc(point,9.,Color(INK,.38*opacity))
	h.stroke_arc(point,9.,0.,TAU,24,Color(INK,.8*opacity),1.8)
	h.draw_line(point+Vector2(3,-7),point+Vector2(7,-12),Color(INK,.82*opacity),2.,true)

func _blast_demo(h, s: Rush, target: Vector2, age: float) -> void:
	var phase := fposmod(age,1.8)
	var p: Vector2 = h.screen(target)
	var reach: float = s.bomb_radius()*h.SCALE
	var opacity := smoothstep(0.,.15,phase)*(1.-smoothstep(.72,1.5,phase))
	var radius := lerpf(11.,reach,smoothstep(0.,.9,phase))
	h.stroke_arc(p,radius,0.,TAU,48,Color(INK,.48*opacity),2.5)
	h.disc(p,9.,Color(INK,.36*opacity))
