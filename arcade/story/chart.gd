extends RefCounted
## Shared stellar map. Each stop recharges the ship, so only leg length matters.
const Text = preload("res://arcade/story/text.gd")
const PLANETS := ["Ocra","Viridia","Nox"]
const DAYS := [[0,3,5],[3,0,4],[5,4,0]]
const CAPACITY := [3,4,5]
const CENTRES := [Vector2(170,457),Vector2(386,169),Vector2(770,457)]
const TINT := [Color("ffb348"),Color("7cf4bb"),Color("6cbcff")]
const BACK := 0
const LEVEL := 4
const RESET := 5
const VIEW := Rect2(0,78,895,520)
const FOCUS := Vector2(448,338)
const OUTER := [Vector2(70,174),Vector2(739,157),Vector2(1070,352),Vector2(-164,380),Vector2(360,705)]
var centres := CENTRES.duplicate()
var zoom := 1.
var offset := Vector2.ZERO
var dragging := false
var start := 0
var level := 1
var path: Array[int] = [0]
var completion: Dictionary = {}

func begin(planet: String) -> void:
	zoom = 1.
	offset = Vector2.ZERO
	dragging = false
	start = PLANETS.find(planet)
	level = 1
	path.assign([start])

func project(p: Vector2) -> Vector2:
	return FOCUS+offset+(p-FOCUS)*zoom

func magnify(factor: float, anchor: Vector2) -> void:
	var next := clampf(zoom*factor,.6,2.4)
	offset = anchor-FOCUS-(anchor-FOCUS-offset)*(next/zoom)
	zoom = next
	_limit()

func _limit() -> void:
	var bound := Vector2(655,397)*zoom
	offset = offset.clamp(-bound,bound)

func handle(event: InputEvent, route_selection := false) -> bool:
	if event is InputEventMouseMotion and dragging:
		dragging = bool(event.button_mask&MOUSE_BUTTON_MASK_LEFT)
		offset += event.relative
		_limit()
		return true
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging = false
		return false
	if not (event is InputEventMouseButton or event is InputEventGesture):
		return false
	var p: Vector2 = event.position
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 2:
			if zoom_button(i).has_point(p):
				var anchor := FOCUS if route_selection else project(centres[path.back()])
				magnify(1.25 if i else .8,anchor)
				return true
	if not VIEW.has_point(p):
		return false
	if event is InputEventMagnifyGesture:
		magnify(event.factor,p)
	elif event is InputEventPanGesture:
		offset -= event.delta*12.
		_limit()
	elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		magnify(1.15 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.15,p)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		if not route_selection:
			for i in range(1,4):
				if button(i).has_point(p):
					return false
		dragging = true
	return true

func zoom_button(i: int) -> Rect2:
	return Rect2(752+i*66,19,55,47)

func cost(to: int) -> int:
	return DAYS[path.back()][to]

func allowed(to: int) -> bool:
	return cost(to)>0 and cost(to)<=CAPACITY[level-1]

func choose(index: int) -> void:
	if index==LEVEL:
		level = level%CAPACITY.size()+1
		path.assign([start])
	elif index==RESET:
		path.assign([start])
	elif index in [1,2,3] and allowed(index-1):
		path.append(index-1)

func labels() -> Array:
	return [Text.line("MAP_BACK")]+PLANETS+[Text.line("MAP_LEVEL"),Text.line("MAP_RESET")]

func button(index: int) -> Rect2:
	match index:
		BACK: return Rect2(48,615,184,54)
		LEVEL: return Rect2(940,207,250,47)
		RESET: return Rect2(940,559,250,47)
		_: return Rect2(project(centres[index-1])-Vector2(87,87)*zoom,Vector2(174,199)*zoom).intersection(VIEW)

func _shadow(h, p: Vector2, r: float, ring: bool) -> void:
	h.disc(p,r+2.,Color("596e99"))
	h.disc(p,r,Color("182445"))
	h.disc(p+Vector2(.08,.08)*r,r*.91,Color("0a122d"))
	h.stroke_arc(p,r,3.54,4.92,36,Color("90add9"),3.)
	if ring:
		var points := PackedVector2Array()
		for j in 49:
			var a := PI*j/48.
			points.append(p+Vector2(cos(a)*1.44,sin(a)*.3).rotated(-.36)*r)
		h.draw_polyline(points,Color("485987"),7.,true)

func _planet(h, i: int, selected: bool, training := false, location := Vector2.INF, percent := -1) -> void:
	var p: Vector2 = location if location.is_finite() else centres[i]
	var r: float = [71.,64.,71.][i]
	var ink := Color("080f2b")
	var c: Color = Color("d6dedf") if training else TINT[i]
	h.halo(p,r*2.35,Color(c,.35))
	if selected:
		h.stroke_arc(p,r+14.,0.,TAU,92,h.YELLOW,3.)
	if i!=path.back() and not allowed(i):
		_shadow(h,p,r,i==2)
		h.title(PLANETS[i],p+Vector2(0,101),24,Color("93a8cb"),4)
		_mission_badge(h,p,completion.get(PLANETS[i],0))
		return
	h.disc(p,r+5.,ink)
	h.disc(p,r+2.,c.lightened(.37))
	h.disc(p,r,Color("828e9b") if training else [Color("bd452c"),Color("14606b"),Color("3645a3")][i])
	# Curved bands clipped to the silhouette of each planet.
	for line in range(-int(r)+1,int(r)):
		var y := float(line)
		var dx := sqrt(r*r-y*y)
		var phase := y/r
		var shade: Color = Color("b9c3c4") if training else [Color("f57632"),Color("20b291"),Color("387de0")][i]
		if sin(phase*11.+i*2.)>.34:
			shade = shade.lightened(.14)
		h.draw_line(p+Vector2(-dx,y),p+Vector2(dx*.74,y),shade,1.3)
	for j in 8:
		var a := j*2.4+i
		var z := p+Vector2(cos(a)*.69,sin(a)*.63)*r*(.5+.45*absf(sin(a*2.)))
		if training:
			h.disc(z+Vector2(0,2),5.+j*.72,Color("d9d9cf"))
			h.disc(z,5.+j*.72,Color("778592"))
			h.disc(z+Vector2(0,2),3.+j*.72,Color("a9b0b3"))
		elif i==0:
			h.disc(z+Vector2(0,2),5.+j*.72,Color("ffb354"))
			h.disc(z,5.+j*.72,Color("bd482b"))
			h.disc(z+Vector2(0,2),3.+j*.72,Color("dc5c27"))
		elif i==1:
			h.disc(z,13.,Color("105470"))
			h.disc(z-Vector2(3,3),12.,Color("90e882"))
			h.disc(z-Vector2(9,8),5.,Color("dbffa7"))
		else:
			h.box(Rect2(z-Vector2(16,3),Vector2(32,6)),3,Color("8ee6ff"))
	# Ice ring on Nox and crescent highlight on all three.
	if i==2:
		var ring := PackedVector2Array()
		for j in 49:
			var a := float(j)/48.*PI
			ring.append(p+Vector2(cos(a)*97.,sin(a)*21.).rotated(-.36))
		h.draw_polyline(ring,Color("182451"),13.,true)
		h.draw_polyline(ring,Color("aea8ff"),9.,true)
		h.draw_polyline(ring,Color("faf4ff"),3.,true)
	h.stroke_arc(p,r-5.,3.55,4.59,26,Color(1.,1.,1.,.72),4.)
	h.title(Text.line("TRAINING_MOON") if training else PLANETS[i],p+Vector2(0,101),24,h.YELLOW if selected else h.CREAM,4)
	var progress: int = percent if percent>=0 else completion.get("Luna" if training else PLANETS[i],0)
	_mission_badge(h,p,progress)

func _mission_badge(h, p: Vector2, percent: int) -> void:
	var badge := p+Vector2(0,132)
	h.box(Rect2(badge-Vector2(62,13),Vector2(124,26)),13,Color("080f2b"))
	h.title("%s %d%%"%[Text.line("MAP_MISSION"),clampi(percent,0,100)],badge,14,
		h.MINT if percent==100 else h.CREAM,0,false)

func _ship_in_orbit(h, p: Vector2, radius: float) -> void:
	var angle := -.70
	var ship := p+Vector2.RIGHT.rotated(angle)*(radius+23.)
	var heading := angle+PI*.5
	h.stroke_arc(p,radius+23.,angle-.48,angle-.10,20,Color("73efe1aa"),2.)
	h.disc(ship,17.,Color("080f2b"))
	h.disc(ship,14.,Color("e8e8d9"))
	var stripe := PackedVector2Array()
	for v: Vector2 in [Vector2(-12,-4),Vector2(11,-4),Vector2(12,1),Vector2(-12,1)]:
		stripe.append(ship+v.rotated(heading))
	h.draw_colored_polygon(stripe,Color("f38a32"))
	h.disc(ship+Vector2(4,4).rotated(heading),4.,Color("195b78"))

func _route(h, i: int, j: int) -> void:
	var a: Vector2 = centres[i]
	var b: Vector2 = centres[j]
	var distance: int = DAYS[i][j]
	var open: bool = distance<=CAPACITY[level-1]
	var color: Color = h.MINT if open else Color("f4949c")
	var steps := int(a.distance_to(b)/16.)
	for k in steps:
		var p := a.lerp(b,float(k)/steps)
		h.draw_line(p,p+a.direction_to(b)*(11. if open else 5.),color,3.,true)
	var mid := a.lerp(b,.5)
	h.box(Rect2(mid-Vector2(46,17),Vector2(92,34)),15,Color("0c1634"))
	h.title(Text.line("MAP_SHORT")%distance,mid,16,color,0,false)

func _draw_atlas(h, destination: int, selected: int) -> void:
	h.draw_rect(Rect2(0,0,1280,720),Color("080e27"))
	for i in 380:
		var p := Vector2(fposmod(i*873.87,1280.),fposmod(sin(i*42.)*2048.,720.))
		h.disc(p,.6+absf(sin(i))*.7,Color(.64,.82,1.,.18+.45*absf(sin(i*3.))))
		if i%19==0:
			h.sparkle(p,3.8,Color("bdd9ff"))
	h.halo(Vector2(400,337),490.,Color("38358a77"))
	h.draw_set_transform(project(Vector2.ZERO),0.,Vector2.ONE*zoom)
	if destination>=0:
		_route(h,start,destination)
		for i in [start,destination]:
			_planet(h,i,selected==i)
	else:
		for i in OUTER.size():
			var p: Vector2 = OUTER[i]
			var radius := 34.+i*8.
			_shadow(h,p,radius,i%2==1)
			h.title("?",p,25,Color("a2b9db"))
		for i in 3:
			for j in i:
				_route(h,i,j)
		for i in 3:
			_planet(h,i,selected==i)
	_ship_in_orbit(h,centres[start],[71.,64.,71.][start])
	h.draw_set_transform(Vector2.ZERO)
	for mask in [Rect2(0,0,895,78),Rect2(895,0,385,720),Rect2(0,598,895,122)]:
		h.draw_rect(mask,Color("080e27"))
	h.title(Text.line("MAP_TITLE"),Vector2(172,44),27,h.CREAM)
	h.title("%d%%"%roundi(zoom*100.),Vector2(688,44),19,h.MINT)
	for i in 2:
		var control := zoom_button(i)
		h.box(control,12,Color("263f64"))
		h.title("+" if i else "−",control.get_center(),28,h.CREAM)

func draw_moon_departure(h, selected: bool) -> void:
	h.draw_rect(Rect2(0,0,1280,720),Color("080e27"))
	for i in 380:
		var p := Vector2(fposmod(i*873.87,1280.),fposmod(sin(i*42.)*2048.,720.))
		h.disc(p,.6+absf(sin(i))*.7,Color(.64,.82,1.,.18+.45*absf(sin(i*3.))))
	h.halo(Vector2(400,337),490.,Color("38358a77"))
	h.draw_set_transform(project(Vector2.ZERO),0.,Vector2.ONE*zoom)
	var moon := Vector2(260,432)
	var ocra := Vector2(607,220)
	for i in 24:
		var p := moon.lerp(ocra,float(i)/24.)
		h.draw_line(p,p+moon.direction_to(ocra)*9.,h.MINT,3.,true)
	_planet(h,0,false,true,moon,100)
	_planet(h,0,selected,false,ocra,0)
	_ship_in_orbit(h,moon,71.)
	h.draw_set_transform(Vector2.ZERO)
	for mask in [Rect2(0,0,895,78),Rect2(895,0,385,720),Rect2(0,598,895,122)]:
		h.draw_rect(mask,Color("080e27"))
	h.title(Text.line("MAP_TITLE"),Vector2(172,44),27,h.CREAM)
	h.title("%d%%"%roundi(zoom*100.),Vector2(688,44),19,h.MINT)
	for i in 2:
		var control := zoom_button(i)
		h.box(control,12,Color("263f64"))
		h.title("+" if i else "−",control.get_center(),28,h.CREAM)
	_draw_battery(h)
	h.title(Text.line("MAP_DEPARTURE"),Vector2(1065,278),25,h.CREAM)
	h.title("%s  →  Ocra"%Text.line("TRAINING_MOON"),Vector2(1065,340),25,TINT[0])
	h.title(Text.line("MAP_ROUTE_DISTANCE")%3,Vector2(1065,388),18,h.CREAM,0,false)
	h.title(Text.line("MAP_ROUTE_SELECTED" if selected else "MAP_PICK"),Vector2(1065,472),18,h.MINT,0,false)

func draw_departure(h, destination: int, selected: bool) -> void:
	_draw_atlas(h,destination,destination if selected else -1)
	_draw_battery(h)
	h.title(Text.line("MAP_DEPARTURE"),Vector2(1065,278),25,h.CREAM)
	h.title("%s  →  %s"%[Text.line("TRAINING_MOON"),PLANETS[destination]],Vector2(1065,340),25,TINT[destination])
	h.title(Text.line("MAP_ROUTE_DISTANCE")%cost(destination),Vector2(1065,388),18,h.CREAM,0,false)
	h.title(Text.line("MAP_ROUTE_SELECTED" if selected else "MAP_PICK"),Vector2(1065,472),18,h.MINT,0,false)

func draw(h) -> void:
	_draw_atlas(h,-1,h.selected-1)
	_draw_battery(h)
	h.title(Text.line("MAP_PLAN"),Vector2(1065,298),20,h.CREAM)
	var first := maxi(0,path.size()-4)
	for i in range(first,path.size()):
		var p := Vector2(1065,337+(i-first)*36)
		var name: String = PLANETS[path[i]]
		if i>0:
			name += "   +"+Text.line("MAP_SHORT")%DAYS[path[i-1]][path[i]]
		h.title("%d.   %s"%[i+1,name],p,18,TINT[path[i]],0,false)
	var target: int = h.selected-1
	var message := Text.line("MAP_PICK")
	if target in [0,1,2] and cost(target)>0:
		message = Text.line("MAP_GO" if allowed(target) else "MAP_BLOCKED")%cost(target)
	h.title(message,Vector2(1065,509),16,h.MINT if target not in [0,1,2] or cost(target)<=CAPACITY[level-1] else Color("ff9c99"),0,false)
	h.title(Text.line("MAP_HINT"),Vector2(555,642),16,h.CREAM,0,false)
	for i in [BACK,LEVEL,RESET]:
		var rect := button(i)
		h.box(rect,16,h.YELLOW if h.selected==i else Color("263f64"))
		var text: String = labels()[i]
		h.title(text%level if i==LEVEL else text,rect.get_center(),17,h.INK if h.selected==i else h.CREAM,0,false)

func _draw_battery(h) -> void:
	h.panel(Rect2(908,47,315,620),28)
	h.title(Text.line("MAP_BATTERY"),Vector2(1065,93),22,h.CREAM)
	for i in 5:
		h.box(Rect2(950+i*47,124,41,20),6,h.MINT if i<CAPACITY[level-1] else Color("374969"))
	h.title(Text.line("MAP_RANGE")%CAPACITY[level-1],Vector2(1065,173),17,h.MINT,0,false)
