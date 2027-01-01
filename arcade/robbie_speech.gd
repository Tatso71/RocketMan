extends RefCounted
## Two comic balloon treatments, drawn in the same HUD coordinates as Robbie.
const Comms = preload("res://arcade/robbie_comms.gd")
enum Style { CLASSIC, ROUNDED }
const PAPER := Color("fffefa")
const INK := Color("172437")
const SAFE := Rect2(18,136,1244,444)
const SCALE := .6
const TEXT_SIZE := int(20*SCALE)
const LINE_HEIGHT := 25.*SCALE
var style := Style.ROUNDED
var _topic := ""
var _anchor := Vector2.ZERO
var _tracked := Vector2.ZERO
var face := Comms.typeface(500)

func _init() -> void:
	if "--robbie-balloon=classic" in OS.get_cmdline_user_args():
		style = Style.CLASSIC

func follow(topic: String, anchor: Vector2, dt: float) -> void:
	# The tip follows the antenna directly. Filter only the body, once per frame.
	_anchor = anchor
	if topic!=_topic or topic.is_empty():
		_tracked = anchor
	else:
		_tracked = anchor+((_tracked-anchor)*exp(-24.*dt)).limit_length(18.)
	_topic = topic

func _size(lines: Array) -> Vector2:
	var widest := 0.
	for line: String in lines:
		widest = maxf(widest,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE).x)
	var classic := style==Style.CLASSIC
	return Vector2(maxf(156.*SCALE,widest+(78. if classic else 42.)*SCALE),
		maxf(66.*SCALE,lines.size()*LINE_HEIGHT+(34. if classic else 24.)*SCALE))

func draw(h, s, lines: Array, avoid := Rect2()) -> void:
	var classic := style==Style.CLASSIC
	var bounds := _bounds(h.screen(s.pos),_size(lines),h.planet_tasks.hits.values() if not h.tutorial else [])
	if avoid.has_area() and bounds.intersects(avoid.grow(6.)):
		bounds.position.y = avoid.position.y-8.-bounds.size.y
		if bounds.position.y<SAFE.position.y:
			bounds.position.y = avoid.end.y+8.
	var contour := _oval(bounds) if classic else _rounded(bounds,9.*SCALE)
	var target := _anchor.clamp(Vector2(12,104),Vector2(1268,632))
	if bounds.grow(275.*SCALE).has_point(target):
		contour = _tail(contour,bounds.get_center(),target)
	var shadow := PackedVector2Array()
	for p in contour:
		shadow.append(p+Vector2(2,3)*SCALE)
	h.draw_colored_polygon(shadow,Color(INK,.24))
	h.draw_colored_polygon(contour,PAPER)
	var outline := contour.duplicate()
	outline.append(contour[0])
	h.draw_polyline(outline,INK,(2.4 if classic else 3.2)*SCALE,true)
	for i in lines.size():
		var width := face.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE).x
		var p := bounds.get_center()+Vector2(-width*.5,(i-(lines.size()-1)*.5)*LINE_HEIGHT)
		p.y += (face.get_ascent(TEXT_SIZE)-face.get_descent(TEXT_SIZE))*.5
		h.draw_string(face,p.round(),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE,INK)

func _bounds(hero: Vector2, size: Vector2, tasks: Array) -> Rect2:
	var edge := absf(_tracked.x-hero.x)-size.x*.5
	var bottom := _tracked.y-32.
	# Leave room for Elio's helmet as Robbie crosses over him.
	bottom = lerpf(minf(bottom,hero.y-76.),bottom,smoothstep(42.,96.,edge))
	var origin := Vector2(_tracked.x-size.x*.5,bottom-size.y).clamp(SAFE.position,SAFE.end-size)
	for card: Rect2 in tasks:
		if Rect2(origin,size).intersects(card.grow(12.)):
			origin.x = card.end.x+12.
	return Rect2(origin.round(),size)

func _oval(bounds: Rect2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 48:
		points.append(bounds.get_center()+Vector2.from_angle(TAU*i/48.)*bounds.size*.5)
	return points

func _rounded(bounds: Rect2, radius: float) -> PackedVector2Array:
	var corners := [bounds.position+Vector2.ONE*radius,
		Vector2(bounds.end.x-radius,bounds.position.y+radius),bounds.end-Vector2.ONE*radius,
		Vector2(bounds.position.x+radius,bounds.end.y-radius)]
	var points := PackedVector2Array()
	for i in 4:
		for j in 9:
			points.append(corners[i]+Vector2.from_angle(PI+i*PI*.5+j*PI/16.)*radius)
	return points

func _tail(points: PackedVector2Array, center: Vector2, anchor: Vector2) -> PackedVector2Array:
	for i in points.size():
		var a := points[i]
		var b := points[(i+1)%points.size()]
		var joint = Geometry2D.segment_intersects_segment(center,anchor,a,b)
		if not joint is Vector2:
			continue
		var direction := a.direction_to(b)
		var width := minf(12.*SCALE,a.distance_to(b)*.45)
		var middle := a+direction*clampf((joint-a).dot(direction),width,a.distance_to(b)-width)
		var tip: Vector2 = joint+(anchor-joint).limit_length(64.*SCALE)
		var contour := PackedVector2Array()
		for j in points.size():
			contour.append(points[j])
			if j==i:
				contour.append(middle-direction*width)
				contour.append(tip)
				contour.append(middle+direction*width)
		return contour
	return points
