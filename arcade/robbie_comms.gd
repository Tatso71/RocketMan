extends RefCounted
## The robot's voice has the same face and ink in the HUD and the story.
const TEXT_COLOR := Color("9eeeff")
const LINE_COLOR := Color("43c9ff")
const GLASS := Color("081a2ed9")
const SUCCESS := Color("80f4a8")
const PORTRAIT_SIZE := 76.
const TEXT_LEFT := 108.
const TASK_SCALE := .75
const TASK_HEIGHT := 110.*TASK_SCALE
const SIZE := Vector2(1280,720)
var face := typeface()
var previous := ""
var bounds := Rect2()
var portraits: Dictionary[StringName,Texture2D] = {}

static func typeface(weight := 400,tracking := 0) -> FontVariation:
	var base := SystemFont.new()
	base.font_names = PackedStringArray(["Avenir Next","Century Gothic","DejaVu Sans"])
	base.font_weight = weight
	var result := FontVariation.new()
	result.base_font = base
	result.spacing_glyph = tracking
	result.variation_transform = Transform2D(Vector2(1.09,0),Vector2.DOWN,Vector2.ZERO)
	return result

func dismiss() -> void:
	previous = ""

func draw(h, s, lines: Array, completion := -1., entrance := -1.,
		fixed_left := false, speaker := &"ROBBIE") -> void:
	var hero: Vector2 = h.screen(s.pos)
	var message := String(speaker)+"\n"+"\n".join(PackedStringArray(lines))
	if previous!=message:
		previous = message
		var width := 365.
		for i in lines.size():
			width = maxf(width,face.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,20 if i==0 else 17).x+TEXT_LEFT+22.)
		var y: float = h.task_top()
		bounds = Rect2(18.,y,ceilf(width*TASK_SCALE),TASK_HEIGHT)
		if not fixed_left and bounds.grow(62.).has_point(hero):
			bounds.position.x = SIZE.x-bounds.size.x-18.
	bounds.position.y = h.task_top()
	var shift := 0.
	if completion>=0.:
		shift = completion_shift(completion)
	elif entrance>=0.:
		shift = -(bounds.end.x+28.)*(1.-smoothstep(0.,1.,entrance))
	draw_task(h,lines,completion,speaker,shift)

func completion_shift(progress: float) -> float:
	return -(bounds.end.x+28.)*pow(smoothstep(.64,1.,progress),1.2)

func draw_task(h, lines: Array, completion: float, speaker: StringName, shift := 0., gem := "") -> void:
	# Use one uniform scale for the portrait, typography and holographic frame.
	var actual := bounds
	h.draw_set_transform(actual.position+Vector2(shift,0.),0.,Vector2.ONE*TASK_SCALE)
	bounds = Rect2(Vector2.ZERO,actual.size/TASK_SCALE)
	_panel(h,lines,completion,speaker,gem)
	bounds = actual
	h.draw_set_transform(Vector2.ZERO)

func _panel(h, lines: Array, completion: float, speaker: StringName, gem := "") -> void:
	var a := bounds.position
	var b := bounds.end
	var corners := PackedVector2Array([
		a+Vector2(12,0),Vector2(b.x-12,a.y),Vector2(b.x,a.y+12),
		b-Vector2(0,12),b-Vector2(12,0),Vector2(a.x+12,b.y),
		Vector2(a.x,b.y-12),a+Vector2(0,12)
	])
	var border := corners.duplicate()
	border.append(corners[0])
	h.draw_colored_polygon(corners,GLASS)
	var accent := LINE_COLOR.lerp(SUCCESS,smoothstep(.10,.23,completion)) if completion>=0. else LINE_COLOR
	h.draw_polyline(border,Color("061221e8"),5.,true)
	h.draw_polyline(border,Color(accent,.78),1.25,true)
	# Bright corner traces and a restrained scan pattern along the rim.
	for side: int in [-1,1]:
		var x := a.x+1. if side<0 else b.x-1.
		var inward := -side
		for row in 2:
			var y := a.y+13. if row==0 else b.y-13.
			var dy := -1. if row==0 else 1.
			h.draw_polyline(PackedVector2Array([
				Vector2(x,y-dy*12.),Vector2(x,y),Vector2(x+inward*12.,y+dy*12.),
				Vector2(x+inward*38.,y+dy*12.)
			]),accent,2.1,true)
		for y in range(int(a.y)+39,int(b.y)-14,6):
			h.draw_line(Vector2(x+inward*3.,y),Vector2(x+inward*9.,y),Color(LINE_COLOR,.18),1.,true)
	var photo := Rect2(a+Vector2(17,17),Vector2.ONE*PORTRAIT_SIZE)
	h.box(photo.grow(2.),8.,Color(LINE_COLOR,.70))
	h.box(photo,6.,Color("112b40"))
	var portrait: Texture2D = portraits.get(speaker)
	if portrait:
		h.draw_texture_rect(portrait,photo.grow(-2.),false)
		# Fine scan lines on the portrait glass, at screen-pixel spacing.
		for y in range(int(photo.position.y)+3,int(photo.end.y)-2,4):
			h.draw_line(Vector2(photo.position.x+3,y),Vector2(photo.end.x-3,y),Color("07192b55"),1.)
	_text(h,String(speaker),a+Vector2(TEXT_LEFT,17),14)
	h.draw_line(a+Vector2(TEXT_LEFT,30),Vector2(b.x-18,a.y+30),Color(LINE_COLOR,.28),1.,true)
	for i in lines.size():
		var position := a+Vector2(TEXT_LEFT,70 if lines.size()==1 else 46+i*22)
		var font_size := 20 if i==0 else 17
		_text(h,lines[i],position,font_size)
		if i==0 and not gem.is_empty():
			var width := face.get_string_size(lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
			h.jewel(position+Vector2(width+19.,0.),13.,1.1,gem)

func check_mark(h, point: Vector2, progress: float, size: float) -> void:
	var pop := 1.+.17*sin(PI*clampf(progress/.36,0.,1.))
	var r := size*pop
	h.draw_circle(point,r+2.,Color("082c2a"),true,-1.,true)
	h.draw_circle(point,r,SUCCESS,true,-1.,true)
	h.draw_polyline(PackedVector2Array([point+Vector2(-.49,-.02)*r,point+Vector2(-.12,.36)*r,
		point+Vector2(.54,-.38)*r]),Color("093a35"),maxf(2.,r*.23),true)

func _text(h, text: String, p: Vector2, px: int) -> void:
	var baseline := p+Vector2(0.,(face.get_ascent(px)-face.get_descent(px))*.5)
	h.draw_string(face,baseline,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,TEXT_COLOR)
