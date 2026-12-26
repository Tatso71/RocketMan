extends RefCounted
## Two comic balloon treatments, drawn in the same HUD coordinates as Robbie.
const Comms = preload("res://arcade/robbie_comms.gd")
enum Style { CLASSIC, ROUNDED }
const PAPER := Color("fffefa")
const INK := Color("172437")
const SAFE := Rect2(18,136,1244,444)
const TEXT_SIZE := 20
const LINE_HEIGHT := 25.
var style := Style.ROUNDED
var _topic := ""
var _center := Vector2.ZERO
var face := Comms.typeface(500)

func _init() -> void:
	if "--robbie-balloon=classic" in OS.get_cmdline_user_args():
		style = Style.CLASSIC

func draw(h, s, lines: Array) -> void:
	var anchor: Vector2 = h.screen(s.buddy+Vector2(0,.43))
	var hero: Vector2 = h.screen(s.pos)
	var widest := 0.
	for line: String in lines:
		widest = maxf(widest,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE).x)
	var classic := style==Style.CLASSIC
	var size := Vector2(maxf(156.,widest+(78. if classic else 42.)),maxf(66.,lines.size()*LINE_HEIGHT+(34. if classic else 24.)))
	var bounds := _stable_bounds(h.advice.topic,anchor,hero,size,h.planet_tasks.hits.values() if not h.tutorial else [])
	var contour := _oval(bounds) if classic else _rounded(bounds,9.)
	var target := anchor.clamp(Vector2(12,104),Vector2(1268,632))
	if bounds.grow(275.).has_point(target):
		contour = _tail(contour,bounds.get_center(),target)
	var shadow := PackedVector2Array()
	for p in contour:
		shadow.append(p+Vector2(2,3))
	h.draw_colored_polygon(shadow,Color(INK,.24))
	h.draw_colored_polygon(contour,PAPER)
	var outline := contour.duplicate()
	outline.append(contour[0])
	h.draw_polyline(outline,INK,2.4 if classic else 3.2,true)
	for i in lines.size():
		var width := face.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE).x
		var p := bounds.get_center()+Vector2(-width*.5,(i-(lines.size()-1)*.5)*LINE_HEIGHT)
		p.y += (face.get_ascent(TEXT_SIZE)-face.get_descent(TEXT_SIZE))*.5
		h.draw_string(face,p.round(),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,TEXT_SIZE,INK)

func dismiss() -> void:
	_topic = ""

func _stable_bounds(topic: String, anchor: Vector2, hero: Vector2, size: Vector2, tasks: Array) -> Rect2:
	# Keep the text still for this line, even when Robbie changes sides.
	if _topic!=topic:
		_topic = topic
		var x := lerpf(anchor.x,640.,.32)
		var y := clampf(minf(anchor.y-88.,hero.y-112.)-size.y,SAFE.position.y+24.,222.)
		var box := Rect2(Vector2(x-size.x*.5,y),size)
		for card: Rect2 in tasks:
			if box.intersects(card.grow(12.)):
				box.position.x = card.end.x+12.
		_center = box.get_center().round()
	var origin := (_center-size*.5).clamp(SAFE.position,SAFE.end-size)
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
		var width := minf(12.,a.distance_to(b)*.45)
		var middle := a+direction*clampf((joint-a).dot(direction),width,a.distance_to(b)-width)
		var tip: Vector2 = joint+(anchor-joint).limit_length(64.)
		var contour := PackedVector2Array()
		for j in points.size():
			contour.append(points[j])
			if j==i:
				contour.append(middle-direction*width)
				contour.append(tip)
				contour.append(middle+direction*width)
		return contour
	return points
