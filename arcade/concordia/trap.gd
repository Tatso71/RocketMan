extends RefCounted

# A site is the bottom middle air cell. World Y increases upwards.
const Widow = preload("res://arcade/concordia/widow.gd")
var mother: Widow
var hit_index := -1
const MAX_HEIGHT := 5
const TUGS := 10
var area: Rect2i
var hub: Vector2
var effort := 0.
var last := 0
var idle := 0.
var tug := 0.
var held := false
var rays := PackedVector2Array()

static func fit(w, cell: Vector2i) -> Rect2i:
	if w.planet!="Concordia" or w.cells.has(cell):
		return Rect2i()
	var bottom := cell.y
	var top := bottom+1
	while cell.y-bottom<MAX_HEIGHT and not w.cells.has(Vector2i(cell.x,bottom-1)):
		bottom -= 1
	while top-bottom<=MAX_HEIGHT and not w.cells.has(Vector2i(cell.x,top)):
		top += 1
	if top-bottom<2 or top-bottom>MAX_HEIGHT:
		return Rect2i()
	for x in range(cell.x-1,cell.x+2):
		if not w.cells.has(Vector2i(x,bottom-1)) or not w.cells.has(Vector2i(x,top)):
			return Rect2i()
		for y in range(bottom,top):
			var c := Vector2i(x,y)
			if w.cells.has(c) or w.rung(c):
				return Rect2i()
	return Rect2i(cell.x-1,bottom,3,top-bottom)

static func place(w,cell: Vector2i) -> bool:
	var box := fit(w,cell)
	if not box.has_area():
		return false
	for other: Rect2i in w.webs.values():
		if box.intersects(other):
			return false
	w.webs[Vector2i(cell.x,box.position.y)] = box
	return true

func _init(box: Rect2i) -> void:
	area = box
	mother = Widow.new(box)
	var p := Vector2(area.position)
	var h := float(area.size.y)
	hub = p+Vector2(1.43,h*.46)
	# Four diagonal ties, plus attachment points for the brood.
	for pt in [Vector2(2.84,h),Vector2(2.26,h),Vector2(.96,h),Vector2(.21,h),
			Vector2(.3,h*.68),Vector2(.24,h*.42),Vector2(.15,0),Vector2(.79,0),
			Vector2(1.93,0),Vector2(2.78,0),Vector2(2.7,h*.32),Vector2(2.72,h*.55)]:
		rays.append(p+pt)

func struggle(x: float,dt: float) -> void:
	idle += dt
	tug *= exp(-dt*12.)
	var side := int(signf(x)) if absf(x)>.45 else 0
	if side and side!=last:
		last = side
		tug = side*.24
		idle = 0.
		effort = minf(1.,effort+1./TUGS)
		if effort>=.999:
			held = false
	elif idle>.45:
		effort = maxf(0.,effort-dt*.17)

func bundle_offset() -> Vector2:
	return mother.grip_offset+Vector2(tug*.45,0.)

func bundle_rotation() -> float:
	return mother.grip_roll+mother.lean+tug*.7425

func center(t: float) -> Vector2:
	return hub+Vector2(tug+.033*sin(t*2.7+hub.x),.036*sin(t*3.5))

# Keep the woven disc round even when the four anchors are far apart.
func rim(i: int,mid: Vector2) -> Vector2:
	var radius := minf(1.34,area.size.y*.403)
	var spoke := PI*.25*(i+1)+.035*sin(4.3*i)
	var edge := hub+Vector2.from_angle(spoke)*radius*(1.+.037*sin(2.4*i))
	return edge+(mid-hub)*.24

# Only the two horizontal threads fade into the background.
func _lateral(canvas: CanvasItem,tip: Vector2,end: Vector2,ink: Color,width: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for n in 13:
		var u := n/12.
		points.append(tip.lerp(end,u)+Vector2(0.,width*sin(PI*u)))
		colors.append(Color(ink,ink.a*.87*(1.-smoothstep(.42,1.,u))))
	canvas.draw_polyline_colors(points,colors,width*.82,true)

func ray_hit(a: Vector2,b: Vector2,t: float) -> Vector2:
	var point := Vector2.INF
	var targets: Array[Vector2] = []
	if mother.hp>0:
		var center := mother.pos+mother.body_offset(t)
		targets.append(center+Vector2(.19*mother.facing*mother.SIZE,0).rotated(mother.angle))
		targets.append(center+mother.abdomen(t).rotated(mother.angle))
	else:
		targets.append_array([Vector2.INF,Vector2.INF])
	targets.append_array(mother.brood)
	for i in targets.size():
		if not targets[i].is_finite():
			continue
		var hit := Geometry2D.get_closest_point_to_segment(targets[i],a,b)
		if hit.distance_to(targets[i])<(.43*mother.SIZE if i<2 else .18) and a.distance_squared_to(hit)<a.distance_squared_to(point):
			point = hit
			hit_index = i
	return point

func silk_color() -> Color:
	var ink := Color("e9a43e").lerp(Color("ffcf83"),effort if held else 0.)
	if mother.hp==0:
		var factor := 1.-.5*smoothstep(0.,20.,mother.age)
		ink = Color.from_hsv(ink.h,ink.s*factor,ink.v*factor)
	return ink

func draw(canvas: CanvasItem,origin: Vector2,scale_px: float,t: float,ink := silk_color()) -> void:
	var scale := Vector2(scale_px,-scale_px)
	var knot := center(t)
	var mid := origin+(knot-hub)*scale
	ink.a = .86
	var width := clampf(scale_px*.021,1.,2.8)
	var tips := PackedVector2Array()
	for i in 8:
		var tip := origin+(rim(i,knot)-hub)*scale
		tips.append(tip)
		canvas.draw_line(mid,tip,ink,width,true)
		if i==3 or i==7:
			_lateral(canvas,tip,origin+Vector2(-2.12 if i==3 else 2.12,0)*scale,ink,width)
		elif i==1 or i==5:
			var anchor_y := area.end.y if i==1 else area.position.y
			var anchor := Vector2(rim(i,hub).x,anchor_y)
			canvas.draw_line(tip,origin+(anchor-hub)*scale,ink,width*.85,true)
		else:
			var x := 2.12 if i==0 or i==6 else -2.12
			var y := (area.end.y if i<3 else area.position.y)-hub.y
			var end := origin+Vector2(x,y)*scale
			var arc := PackedVector2Array()
			for n in 13:
				var u := n/12.
				arc.append(tip.lerp(end,u)+Vector2(0.,scale_px*.064*sin(PI*u)))
			canvas.draw_polyline(arc,ink,width*.89,true)
	for j in 6:
		var ring := PackedVector2Array()
		for i in tips.size():
			var r := .105+j*.179
			var a := mid.lerp(tips[i-1],r)
			var b := mid.lerp(tips[i],r)
			ring.append(a)
			var control := mid.lerp((a+b)*.5,.87+.035*sin(i*7.+t))
			for part in [.2,.4,.6,.8]:
				ring.append(a.lerp(control,part).lerp(control.lerp(b,part),part))
		ring.append(ring[0])
		canvas.draw_polyline(ring,ink,width*.8,true)
