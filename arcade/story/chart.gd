extends RefCounted
## Shared stellar map. Each stop recharges the ship, so only leg length matters.
const Text = preload("res://arcade/story/text.gd")
const Atlas = preload("res://arcade/story/stellar_atlas.gd")
const PLANETS := Atlas.PLANETS
const Levels = preload("res://arcade/story/chart_test_launch.gd")
const Audio = preload("res://arcade/earcons.gd")
const Battery = preload("res://arcade/ship_battery.gd")
const CENTRES := Atlas.CENTRES
const TINT := Atlas.TINT
const RADIUS := [29.,32.,26.,22.,25.,23.,31.,37.,28.,46.,24.,34.,49.,22.]
const RINGED := [2,8,6]
const BACK := 0
const LEVEL := 15
const RESET := 16
const VIEW := Rect2(0,62,1280,598)
const POPUP_SIZE := Vector2(310,222)
const FOCUS := Vector2(640,350)
const WORLD_FOCUS := Vector2(448,338)
const OUTER := [Vector2(70,174),Vector2(739,157),Vector2(1070,352),Vector2(-164,380),Vector2(360,705)]
var centres := CENTRES.duplicate()
var zoom := .65
var offset := Vector2.ZERO
var dragging := false
var _dragged := false
var _press := Vector2.ZERO
var _press_offset := Vector2.ZERO
var _pressed_planet := -1
var _clicked := -1
var inspected := -1
var travel_targets: Array = []
var requested_travel := -1
var orbit_only := false
var local_action_enabled := false
var landed := false
var start := 0
var battery := Battery.new()
var level: int:
	get: return battery.level
	set(value): battery.level = value
var path: Array[int] = [0]
var completion: Dictionary = {}
var label_hits: Dictionary = {}
var test_notice_until := 0
var preview_coordinates := false
const ORBIT_SPEED := .75
var flight_phase := NAN
var transfer_ship := Vector2.INF
var transfer_heading := 0.
var transfer_radius := 8.
var transfer_behind := false

func orbit_angle() -> float:
	if not is_nan(flight_phase):
		return flight_phase
	return Time.get_ticks_msec()*.001*ORBIT_SPEED

func advance_orbit(dt: float) -> void:
	if not is_nan(flight_phase):
		flight_phase = wrapf(flight_phase+dt*ORBIT_SPEED,0.,TAU)

func test_click(event: InputEvent, tree: SceneTree) -> bool:
	if not (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and event.shift_pressed):
		return false
	var planet := planet_at(event.position)
	if planet < 0:
		return false
	if not Levels.launch(tree,PLANETS[planet]):
		test_notice_until = Time.get_ticks_msec()+3500
	return true

func begin(planet: String) -> void:
	flight_phase = NAN
	inspected = -1
	travel_targets.clear()
	requested_travel = -1
	orbit_only = false
	local_action_enabled = false
	landed = false
	zoom = .65
	offset = Vector2.ZERO
	dragging = false
	start = maxi(0,PLANETS.find(planet))
	path.assign([start])

# Project a tilted orbital plane. Screen-space spheres retain their round silhouettes.
func _depth(p: Vector2) -> float:
	return 1./clampf(1.-(p.y-WORLD_FOCUS.y)*1.8*.0011,.64,1.5)

func project(p: Vector2) -> Vector2:
	var v := (p-WORLD_FOCUS)*1.8
	return FOCUS+offset+Vector2(v.x*1.04,v.y*1.04)*_depth(p)*zoom

func _scale(p: Vector2) -> float:
	return zoom*_depth(p)

func magnify(factor: float, anchor: Vector2) -> void:
	var next := clampf(zoom*factor,.45,3.2)
	offset = anchor-FOCUS-(anchor-FOCUS-offset)*(next/zoom)
	zoom = next
	_limit()

func _limit() -> void:
	var bound := Vector2(1050,720)*zoom
	offset = offset.clamp(-bound,bound)

func take_click() -> int:
	var result := _clicked
	_clicked = -1
	return result

func planet_at(p: Vector2) -> int:
	if not VIEW.has_point(p):
		return -1
	for i in PLANETS.size():
		if label_hits.has(i) and label_hits[i].has_point(p):
			return i
		if p.distance_to(project(centres[i])) <= planet_radius(i)+4.:
			return i
	return -1

func popup_rect() -> Rect2:
	if inspected<0:
		return Rect2()
	var center := project(centres[inspected])
	var extent := planet_radius(inspected)
	if inspected in RINGED:
		extent *= 1.48
	var right := center.x+extent+48.
	var left := center.x-extent-48.-POPUP_SIZE.x
	var x := right if right+POPUP_SIZE.x<=VIEW.end.x-12. else left
	var y := center.y-POPUP_SIZE.y*.5
	var position := Vector2(x,y).clamp(VIEW.position+Vector2(12,12),VIEW.end-POPUP_SIZE-Vector2(12,12))
	return Rect2(position,POPUP_SIZE)

func split_actions() -> bool:
	return inspected>=0 and inspected!=start and can_travel(inspected) and allowed(inspected)

func orbit_rect() -> Rect2:
	return Rect2(popup_rect().position+Vector2(12,168),Vector2(137,38))

func go_rect() -> Rect2:
	if split_actions():
		return Rect2(popup_rect().position+Vector2(155,168),Vector2(143,38))
	return Rect2(popup_rect().position+Vector2(20,168),Vector2(270,36))

func handle(event: InputEvent, route_selection := false) -> bool:
	if event is InputEventMouseMotion and dragging:
		if event.position.distance_to(_press)>5.:
			_dragged = true
		if _dragged:
			offset = _press_offset+event.position-_press
			_limit()
		return true
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT and dragging:
		dragging = false
		if not _dragged:
			_clicked = _pressed_planet
			inspected = _pressed_planet
		return true
	if not (event is InputEventMouseButton or event is InputEventGesture):
		return false
	var p: Vector2 = event.position
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if inspected>=0 and popup_rect().has_point(p):
			var orbit := split_actions() and orbit_rect().has_point(p)
			if event.pressed and not route_selection and (orbit or go_rect().has_point(p)) and (allowed(inspected) or (local_action_enabled and inspected==start)):
				if (local_action_enabled and inspected==start) or can_travel(inspected):
					orbit_only = orbit
					requested_travel = inspected
				else:
					choose(inspected+1)
				inspected = -1
			return true
		if event.pressed and not VIEW.has_point(p):
			inspected = -1
		for i in 2:
			if event.pressed and zoom_button(i).has_point(p):
				magnify(1.25 if i else .8,FOCUS)
				return true
	if not VIEW.has_point(p):
		return false
	if event is InputEventMagnifyGesture:
		magnify(event.factor,p)
	elif event is InputEventPanGesture:
		offset -= event.delta*12.
		_limit()
	elif event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			magnify(1.15 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.15,p)
		elif event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			dragging = true
			_dragged = false
			_press = p
			_press_offset = offset
			_pressed_planet = planet_at(p)
		else:
			return false
	else:
		return false
	return true

func zoom_button(i: int) -> Rect2:
	return Rect2(1157+i*47,13,39,34)

func cost(to: int) -> int:
	if to==start and local_action_enabled and path.size()==1:
		return 0
	return Atlas.distance(path.back(),to)

func direct_route(origin: String, target: String) -> bool:
	var distance := Atlas.distance(PLANETS.find(origin),PLANETS.find(target))
	return battery.permits(distance)

func can_travel(to: int) -> bool:
	return PLANETS[to] in travel_targets and direct_route(PLANETS[start],PLANETS[to])

func allowed(to: int) -> bool:
	return battery.permits(cost(to))

func choose(index: int) -> void:
	if index==LEVEL:
		level = level%Battery.CAPACITIES.size()+1
		path.assign([start])
	elif index==RESET:
		path.assign([start])
	elif index>=1 and index<=PLANETS.size() and allowed(index-1):
		path.append(index-1)

func labels() -> Array:
	return [Text.line("MAP_BACK")]+PLANETS+[Text.line("MAP_LEVEL"),Text.line("MAP_RESET")]

func button(index: int) -> Rect2:
	match index:
		BACK: return Rect2(24,674,132,34)
		LEVEL: return Rect2(438,13,155,34)
		RESET: return Rect2(1072,674,184,34)
		_:
			var p := project(centres[index-1])
			var scale := _scale(centres[index-1])
			var r := (planet_radius(index-1)+5.*scale)
			return Rect2(p-Vector2(r,r),Vector2(r*2.,r*2.+38.*maxf(scale,.8))).intersection(VIEW)

const TEXTURES := [
	preload("res://arcade/story/planets/ocra.png"),
	preload("res://arcade/story/planets/viridia.png"),
	preload("res://arcade/story/planets/nox.png"),
	preload("res://arcade/story/planets/luna.png"),
	preload("res://arcade/story/planets/fulmen.png"),
	preload("res://arcade/story/planets/prismara.png"),
	preload("res://arcade/story/planets/concordia.png"),
	preload("res://arcade/story/planets/ferrum.png"),
	preload("res://arcade/story/planets/brina.png"),
	preload("res://arcade/story/planets/pelagia.png"),
	preload("res://arcade/story/planets/vulcania.png"),
	preload("res://arcade/story/planets/duna.png"),
	preload("res://arcade/story/planets/nimbo.png"),
	preload("res://arcade/story/planets/ombra.png")
]

# Raggio orbitale, periodo in secondi, fase iniziale e raggio della luna.
const MOONS := {
	"Viridia": [Vector4(1.72,34.,3.55,.15)],
	"Pelagia": [Vector4(1.47,28.,.18,.14),Vector4(1.91,43.,3.84,.09)],
	"Ferrum": [Vector4(1.68,37.,-.58,.13)],
	"Nimbo": [Vector4(1.45,31.,2.74,.12),Vector4(1.87,46.,-.25,.08)]
}
const CLOUD_PARALLAX := .24
static var nebula: ImageTexture

static func _clouds() -> ImageTexture:
	if nebula != null:
		return nebula
	var noise := FastNoiseLite.new()
	noise.seed = 713
	noise.frequency = .028
	noise.fractal_octaves = 5
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 24.
	var img := Image.create(800,500,false,Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var n := noise.get_noise_2d(x,y)
			var v := Vector2(x-176,y-120)
			var cyan := ((v-Vector2(50,191)).rotated(.49)/Vector2(141,48)).length_squared()
			var rose := ((v-Vector2(353,41)).rotated(-.39)/Vector2(160,49)).length_squared()
			var violet := ((v-Vector2(365,225)).rotated(.65)/Vector2(117,46)).length_squared()
			var tint := Color("29c7da")*exp(-cyan)+Color("ed639e")*exp(-rose)+Color("9455ee")*exp(-violet)
			var density := smoothstep(-.48,.65,n)
			var opacity := maxf(tint.r,maxf(tint.g,tint.b))
			img.set_pixel(x,y,Color(tint/maxf(.001,opacity),density*density*.34*opacity))
	nebula = ImageTexture.create_from_image(img)
	return nebula

static var atmosphere: GradientTexture2D
static var popup_outline: StyleBoxFlat

func _atmosphere(h, p: Vector2, r: float, color: Color, dark: bool) -> void:
	if atmosphere == null:
		atmosphere = GradientTexture2D.new()
		atmosphere.width = 256
		atmosphere.height = 256
		atmosphere.fill = GradientTexture2D.FILL_RADIAL
		atmosphere.fill_from = Vector2(.5,.5)
		atmosphere.fill_to = Vector2(1.,.5)
		atmosphere.gradient = Gradient.new()
		atmosphere.gradient.offsets = PackedFloat32Array([0.,.66,.745,.775,.82,.91,1.])
		atmosphere.gradient.colors = PackedColorArray([
			Color.TRANSPARENT,Color(1,1,1,0),Color(1,1,1,.28),Color.WHITE,
			Color(1,1,1,.4),Color(1,1,1,.09),Color(1,1,1,0)])
	var extent := Vector2.ONE*r*1.27
	var tint := Color("bd76ffe6") if dark else Color(color.lerp(Color.WHITE,.28),.48)
	h.draw_texture_rect(atmosphere,Rect2(p-extent,extent*2.),false,tint)

func _draw_moons(h, i: int, p: Vector2, r: float, seconds: float, behind: bool) -> void:
	for moon: Vector4 in MOONS[PLANETS[i]]:
		var phase := moon.z+TAU*seconds/moon.y
		var depth := sin(phase)
		if (depth<0.) != behind:
			continue
		var tilt := -.3 if i in RINGED else .24*sin(moon.y)
		var orbit := Vector2(cos(phase),depth*.35).rotated(tilt)
		var centre := p+orbit*r*moon.x
		var radius := maxf(1.6,moon.w*r)*(1.+depth*.1)
		var tint := Color.WHITE.lerp(TINT[i],.32).darkened(maxf(0.,-depth)*.24)
		h.draw_texture_rect(TEXTURES[3],Rect2(centre-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint)

func _planet(h, i: int, selected: bool) -> void:
	draw_world(h,i,project(centres[i]),planet_radius(i),selected)

func draw_world(h, i: int, p: Vector2, r: float, selected: bool) -> void:
	var scale: float = r/RADIUS[i]
	var c: Color = TINT[i]
	var reachable := i==start or allowed(i)
	var dim := 1. if reachable else .76
	h.halo(p,r*1.65,Color(c,.23 if reachable else .12))
	if PLANETS[i]=="Ombra":
		h.halo(p,r*2.35,Color("9938ff99"))
	var seconds := Time.get_ticks_msec()*.001
	if MOONS.has(PLANETS[i]):
		_draw_moons(h,i,p,r,seconds,true)
	if selected:
		h.stroke_arc(p,r+5.*scale,0.,TAU,64,h.YELLOW,2.)
	var ring := PackedVector2Array()
	if i in RINGED:
		for j in 65:
			var a := TAU*j/64.
			ring.append(p+Vector2(cos(a)*(r+9.*scale),sin(a)*r*.27).rotated(-.3))
		h.draw_polyline(ring,Color(c,.46),3.*scale,true)
	if PLANETS[i]=="Cenere":
		# The isolated disc uses map fill lighting and the same 25% margin as the cinematic.
		var size := Vector2.ONE*r*2.5
		var light := dim*.8
		h.draw_texture_rect(preload("res://arcade/story/planets/cenere.res"),Rect2(p-size*.5,size),false,Color(light,light,light))
	elif r>100.:
		# A smooth limb hides the enlarged pixel edge of the atlas texture.
		var limb := PackedVector2Array()
		var uv := PackedVector2Array()
		for j in 192:
			var dir := Vector2.from_angle(TAU*j/192.)
			limb.append(p+dir*r)
			uv.append(Vector2.ONE*.5+dir*.484)
		h.draw_colored_polygon(limb,Color(dim,dim,dim),uv,TEXTURES[i])
	else:
		h.draw_texture_rect(TEXTURES[i],Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(dim,dim,dim,1.))
	if PLANETS[i]!="Cenere":
		_atmosphere(h,p,r,c,PLANETS[i]=="Ombra")
	if not ring.is_empty():
		h.draw_polyline(PackedVector2Array(ring.slice(0,33)),Color(c,.8),2.*scale,true)
	if MOONS.has(PLANETS[i]):
		_draw_moons(h,i,p,r,seconds,false)

func planet_radius(i: int) -> float:
	return RADIUS[i]*_scale(centres[i])

static func missing_content(planet: String) -> String:
	var music := Audio.PLANET_THEMES.has(planet)
	if planet not in Levels.AVAILABLE:
		return "!" if music else "!!"
	return "" if music else "music"

func _draw_status(h, at: Vector2, status: String, size: float) -> void:
	var ink := Color("ffbf53") if status!="!!" else Color("ff827d")
	h.disc(at,size,h.INK)
	if status=="music":
		h.disc(at+Vector2(-.21,.30)*size,size*.23,ink)
		h.draw_polyline(PackedVector2Array([at+Vector2(0,.3)*size,at+Vector2(0,-.52)*size,at+Vector2(.42,-.33)*size]),ink,size*.19,true)
		var d := Vector2(.53,.53)*size
		h.draw_line(at-d,at+d,h.INK,size*.38,true)
		h.draw_line(at-d,at+d,ink,size*.18,true)
	else:
		h.title(status,at,roundi(size*1.5),ink)

func _draw_labels(h, selected: int) -> void:
	label_hits.clear()
	for i in PLANETS.size():
		var p := project(centres[i])
		var r := planet_radius(i)
		var label := _name(i)
		var font_size := clampi(roundi(12.*_scale(centres[i])),9,16)
		var width: float = h.heavy.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+6.
		var top := p.y+r+3.
		var badge_font := maxi(8,roundi(font_size*.78))
		var status := missing_content(PLANETS[i])
		var size := maxf(7.,font_size*.74) if not status.is_empty() else 0.
		var badge_width := badge_font*3.1+4.
		width = maxf(width,badge_width+size*2.)
		label_hits[i] = Rect2(p.x-width*.5,top,width,font_size+badge_font+9.)
		h.title(label,Vector2(p.x,top+font_size*.6),font_size,h.YELLOW if selected==i else h.CREAM,2)
		var badge := Vector2(p.x,top+font_size+badge_font*.5+4.)
		_mission_badge(h,badge-Vector2(size,0),completion.get(PLANETS[i],0),badge_font)
		if not status.is_empty():
			_draw_status(h,badge+Vector2(badge_width*.5,0),status,size)

func _mission_badge(h, badge: Vector2, percent: int, font_size: int) -> void:
	var size := Vector2(font_size*3.1+4.,font_size+4.)
	h.box(Rect2(badge-size*.5,size),size.y*.5,Color("080f2b"))
	h.title("%d%%"%clampi(percent,0,100),badge,font_size,h.MINT if percent==100 else h.CREAM,0,false)

func orbit_point(p: Vector2, world_radius: float, angle: float) -> Vector2:
	var ringed := start in RINGED
	var radius := world_radius*(1.+(48. if ringed else 14.)/float(RADIUS[start]))
	var flattening := .27 if ringed else .48
	var tilt := -.3 if ringed else -.22
	return p+Vector2(cos(angle)*radius,sin(angle)*radius*flattening).rotated(tilt)

# Transform the origin into unit-circle coordinates and select the forward tangent.
func tangent_phase(origin: Vector2) -> float:
	var radius := planet_radius(start)
	var axis := orbit_point(Vector2.ZERO,radius,0.)
	var minor := orbit_point(Vector2.ZERO,radius,PI*.5)
	var delta := origin-project(centres[start])
	var local := Vector2(delta.dot(axis)/axis.length_squared(),delta.dot(minor)/minor.length_squared())
	return local.angle()+acos(1./maxf(1.,local.length()))

func orbit_rotation(angle: float) -> float:
	# A quarter-turn in the ellipse parameter gives the exact tangent.
	return orbit_point(Vector2.ZERO,1.,angle+PI*.5).angle()+PI*.5

func orbiter_radius(world_radius: float, angle: float) -> float:
	return 8.*clampf(world_radius/RADIUS[start],.7,1.4)*(1.+sin(angle)*.12)

func draw_orbiter(h, p: Vector2, world_radius: float, angle: float, trail_alpha := 1.) -> void:
	var trail := PackedVector2Array()
	for i in 18:
		var a := angle-.65+float(i)/17.*.65
		trail.append(orbit_point(p,world_radius,a))
	for i in range(1,trail.size()):
		var fade := float(i)/float(trail.size()-1)
		h.draw_line(trail[i-1],trail[i],Color(.45,.94,.88,.38*fade*fade*trail_alpha),1.6*fade,true)
	_ship_body(h,orbit_point(p,world_radius,angle),orbiter_radius(world_radius,angle),orbit_rotation(angle))

func _landed_ship(h) -> void:
	var p := project(centres[start])
	var r := clampf(planet_radius(start)*.45,5.,19.)
	var ship := p-Vector2(0,r*.16)
	for side in [-1.,1.]:
		var joint := ship+Vector2(.66*side,.5)*r
		var foot := ship+Vector2(1.15*side,1.12)*r
		h.draw_line(joint,foot,h.INK,r*.39,true)
		h.draw_line(joint,foot,Color("eadbc9"),r*.19,true)
		var pad := Vector2(.31*r,0.)
		h.draw_line(foot-pad,foot+pad,h.INK,r*.40,true)
		h.draw_line(foot-pad,foot+pad,Color("ff942c"),r*.22,true)
	_ship_body(h,ship,r,0.)

func _ship_body(h, ship: Vector2, r: float, heading: float) -> void:
	h.disc(ship+Vector2(1.5,2.),r+1.,Color("080f2b88"))
	h.disc(ship,r+1.,Color("111c38"))
	h.disc(ship,r,Color("a7aeb7"))
	h.disc(ship-Vector2(1.,1.)*r*.12,r*.84,Color("e8e8d9"))
	h.disc(ship-Vector2(.3,.4)*r,r*.28,Color("fff4d8"))
	# The painted belt on the 3D hull follows y = .34*x, with screen y inverted.
	var stripe := PackedVector2Array()
	for v: Vector2 in [Vector2(-.8,-.25),Vector2(.8,-.25),Vector2(.8,.1),Vector2(-.8,.1)]:
		stripe.append(ship+(v*r).rotated(heading-atan(.34)))
	h.draw_colored_polygon(stripe,Color("f38a32"))
	h.disc(ship+Vector2(0.,.23).rotated(heading)*r,r*.28,Color("195b78"))

func _route(h, i: int, j: int) -> void:
	var a := project(centres[i])
	var b := project(centres[j])
	var distance := Atlas.distance(i,j)
	if distance<=0:
		return
	var available: bool = battery.permits(distance) and (path.back()==i or path.back()==j)
	var color: Color = Color("63ef9e") if available else Color("778298")
	var direction := a.direction_to(b)
	var from := a+direction*(planet_radius(i)+4.*_scale(centres[i]))
	var to := b-direction*(planet_radius(j)+4.*_scale(centres[j]))
	if from.distance_to(to)>a.distance_to(b):
		return
	h.draw_line(from,to,Color(color,.38),.8,true)

func _route_costs(h) -> void:
	var mouse: Vector2 = h.get_local_mouse_position()
	var closest := 9.
	var hovered: Array = []
	var taken: Array = label_hits.values()
	for i in PLANETS.size():
		var extent := Vector2.ONE*(planet_radius(i)+_scale(centres[i])*(10. if i in RINGED else 5.))
		taken.append(Rect2(project(centres[i])-extent,extent*2.))
	for edge: Array in Atlas.ROUTES:
		var a := project(centres[edge[0]])
		var b := project(centres[edge[1]])
		var mid := a.lerp(b,.5)
		var dist := mouse.distance_to(Geometry2D.get_closest_point_to_segment(mouse,a,b))
		if VIEW.has_point(mouse) and dist<closest and planet_at(mouse)<0:
			closest = dist
			hovered = edge
		var ready: bool = path.back() in [edge[0],edge[1]] and battery.permits(edge[2])
		if zoom<1. and not ready:
			continue
		var rect := Rect2(mid-Vector2(22,12),Vector2(44,24))
		if not VIEW.encloses(rect) or taken.any(func(box: Rect2): return box.intersects(rect)):
			continue
		taken.append(rect)
		_battery_cost(h,mid,edge[2],Color("63ef9e") if ready else Color("bac4d6"),ready)
	if not hovered.is_empty():
		var ready: bool = path.back() in [hovered[0],hovered[1]] and battery.permits(hovered[2])
		h.title(_name(hovered[0])+"  ↔  "+_name(hovered[1]),Vector2(600,676),17,h.CREAM)
		_battery_cost(h,Vector2(765,676),hovered[2],Color("63ef9e") if ready else Color("bac4d6"),ready)

func neighbours() -> Array[int]:
	var stops: Array[int] = []
	for i in PLANETS.size():
		if cost(i)>0:
			stops.append(i)
	return stops

func _name(i: int) -> String:
	return Text.line("TRAINING_PLANET") if i==3 else PLANETS[i]

func _battery_cost(h, p: Vector2, cost_value: int, color: Color, available: bool) -> void:
	var badge := Rect2(p-Vector2(20,10),Vector2(40,20))
	h.box(badge,6,Color("102d30") if available else Color("182238"))
	var cell := Rect2(p+Vector2(-15,-4),Vector2(12,8))
	h.draw_rect(cell,color,false,1.3,true)
	h.draw_rect(Rect2(p+Vector2(-3,-2),Vector2(2,4)),color)
	h.draw_rect(Rect2(cell.position+Vector2(2,2),Vector2(6,4)),Color(color,.85))
	h.title(str(cost_value),p+Vector2(8,0),12,color,0,true)

func _draw_anomalies(h) -> void:
	var time := Time.get_ticks_msec()*.001
	for id: String in Atlas.ANOMALIES:
		var point := Atlas.anomaly_position(id)
		var p := project(point)
		var r := 17.*_scale(point)
		if not VIEW.grow(r*3.+38.).has_point(p):
			continue
		var strength := 1. if preview_coordinates else .36
		var phase := time*.38+point.x
		h.halo(p,r*2.7,Color(.35,.25,1.,strength*(.6+.1*sin(phase*3.))))
		for arm in 3:
			var arc := PackedVector2Array()
			for k in 43:
				var u := k/42.
				var a := phase+arm*TAU/3.+u*4.
				var v := Vector2(cos(a),sin(a)*.69).rotated(-.39)
				arc.append(p+v*r*(.34+u*u*1.05))
			h.draw_polyline(arc,Color(.58,.36,1.,.26*strength),r*.24,true)
			h.draw_polyline(arc,Color(.47,.91,1.,.82*strength),maxf(.7,r*.063),true)
		h.disc(p,r*.29,Color(.02,.02,.1,strength))
		if preview_coordinates:
			var coords: Vector2i = Atlas.ANOMALIES[id]
			h.title(id,p+Vector2(0,r*1.2+8.),12,Color("c4b5ff"),2)
			h.title("%+d  /  %+d"%[coords.x,coords.y],p+Vector2(0,r*1.2+23.),11,h.MINT,2,false)

func draw_space(h) -> void:
	h.draw_rect(Rect2(0,0,1280,720),Color("080e27"))
	var cloud_scale := lerpf(1.,zoom/.65,CLOUD_PARALLAX)
	var cloud_origin := FOCUS+offset*CLOUD_PARALLAX
	var cloud_size := Vector2(_clouds().get_size())*2.*cloud_scale
	h.halo(cloud_origin+Vector2(-48,17)*cloud_scale,490.*cloud_scale,Color("38358a77"))
	h.draw_texture_rect(nebula,Rect2(cloud_origin+Vector2(0,18)*cloud_scale-cloud_size*.5,cloud_size),false)
	for i in 380:
		var p := Vector2(fposmod(i*873.87,1280.),fposmod(sin(i*42.)*2048.,720.))
		h.disc(p,.6+absf(sin(i))*.7,Color(.64,.82,1.,.18+.45*absf(sin(i*3.))))

# The departure scene already owns the foreground planet and its ship.
func draw_neighbors(h) -> void:
	preload("res://arcade/story/chart_barriers.gd").draw(h,self)
	preload("res://arcade/story/chart_wreck.gd").draw(h,self)
	for edge: Array in Atlas.ROUTES:
		_route(h,edge[0],edge[1])
	for i in PLANETS.size():
		if i!=start:
			_planet(h,i,false)

func _draw_atlas(h, _destination: int, selected: int, landed := false) -> void:
	draw_space(h)
	_draw_landmarks(h)
	preload("res://arcade/story/chart_barriers.gd").draw(h,self)
	preload("res://arcade/story/chart_wreck.gd").draw(h,self)
	for edge: Array in Atlas.ROUTES:
		_route(h,edge[0],edge[1])
	var angle := orbit_angle()
	var ship_behind := sin(angle)<0.
	if transfer_ship.is_finite() and transfer_behind:
		_ship_body(h,transfer_ship,transfer_radius,transfer_heading)
	elif ship_behind and not landed and not transfer_ship.is_finite():
		draw_orbiter(h,project(centres[start]),planet_radius(start),angle)
	for i in PLANETS.size():
		_planet(h,i,selected==i)
	if landed:
		_landed_ship(h)
	elif transfer_ship.is_finite():
		if not transfer_behind:
			_ship_body(h,transfer_ship,transfer_radius,transfer_heading)
	elif not ship_behind:
		draw_orbiter(h,project(centres[start]),planet_radius(start),angle)
	_draw_overlay(h,selected)

func draw_arrival_overlay(h, story_map: bool) -> void:
	# The flight already renders space, routes, planets and the orbiting ship.
	_draw_landmarks(h)
	_draw_overlay(h,-1)
	if not story_map:
		_draw_controls(h)

func _draw_landmarks(h) -> void:
	var sun: Vector2 = Atlas.SUN
	for radius in [130.,220.,300.,380.,465.,550.,640.]:
		var orbit := PackedVector2Array()
		for k in 81:
			var a := PI+PI*float(k)/80.
			orbit.append(project(sun+Vector2(cos(a)*radius*1.15,sin(a)*radius)))
		# Galactic contours have a diffuse violet glow, separate from routes.
		h.draw_polyline(orbit,Color(.48,.27,.85,.0075),6.,true)
		h.draw_polyline(orbit,Color(.61,.39,.94,.025),2.2,true)
	preload("res://arcade/story/chart_sun.gd").draw(h,project(sun),zoom)
	h.title(Atlas.STAR_NAME,project(sun)+Vector2(0,26.*zoom+10.),14,Color("ffe8a6"),2)
	_draw_anomalies(h)

func _draw_overlay(h, selected: int) -> void:
	_draw_labels(h,selected)
	h.draw_rect(Rect2(0,0,1280,62),Color("080e27"))
	_draw_battery(h)
	h.title("%d%%"%roundi(zoom*100.),Vector2(1119,30),14,h.MINT)
	for i in 2:
		var control := zoom_button(i)
		h.box(control,12,Color("263f64"))
		h.title("+" if i else "−",control.get_center(),21,h.CREAM)
	_route_costs(h)
	if Time.get_ticks_msec()<test_notice_until:
		h.title("Mappa di prova non ancora disponibile",Vector2(640,700),15,h.YELLOW,0,false)

func draw_moon_departure(h, _selected: bool) -> void:
	_draw_atlas(h,-1,inspected)
	_draw_popup(h, inspected in [0,start], false)

func draw_departure(h, destination: int, _selected: bool) -> void:
	_draw_atlas(h,destination,inspected)
	_draw_popup(h, inspected in [destination,start], false)

func draw(h, on_surface := false) -> void:
	_draw_atlas(h,-1,inspected,on_surface)
	_draw_controls(h)
	_draw_popup(h, inspected>=0 and (allowed(inspected) or (local_action_enabled and inspected==start)), true)

func _draw_controls(h) -> void:
	for i in [BACK,LEVEL,RESET]:
		var rect := button(i)
		h.box(rect,8,Color("263f64"))
		var caption: String = labels()[i]
		h.title(caption%level if i==LEVEL else caption,rect.get_center(),13,h.CREAM,0,false)


func _draw_battery(h) -> void:
	var tint := Color("63ef9e")
	var cell := Rect2(22,21,24,16)
	h.draw_rect(cell,tint,false,2.,true)
	h.draw_rect(Rect2(47,25,4,8),tint)
	if battery.charged:
		h.draw_rect(cell.grow(-4),tint)
	h.title(Text.line("MAP_BATTERY"),Vector2(132,30),15,h.CREAM)
	var step := 138./battery.capacity
	for i in battery.capacity:
		h.box(Rect2(219+i*step,22,step-4,15),4,h.MINT if i<battery.charge else Color("374969"))
	h.title(battery.gauge(),Vector2(389,30),17,h.MINT)

func _draw_popup(h, can_go: bool, draw_go: bool) -> void:
	if inspected<0:
		return
	var rect := popup_rect()
	var p := rect.position
	var center := p.x+rect.size.x*.5
	# Attach to the middle of the edge facing the selected world.
	var planet := project(centres[inspected])
	var anchor := Vector2(rect.position.x if planet.x<rect.get_center().x else rect.end.x,rect.get_center().y)
	var rim := planet+planet.direction_to(anchor)*(planet_radius(inspected)+5.)
	var yellow := Color("ffd45c")
	h.draw_dashed_line(rim,anchor,yellow,1.3,5.,true,true)
	h.box(rect,14,Color("0c1a32bf"))
	if popup_outline==null:
		popup_outline = StyleBoxFlat.new()
		popup_outline.draw_center = false
		popup_outline.border_color = Color(yellow,.85)
		popup_outline.set_border_width_all(1)
		popup_outline.set_corner_radius_all(14)
	h.draw_style_box(popup_outline,rect)
	h.stroke_arc(p+Vector2(27,28),12,0,TAU,32,TINT[inspected],2.)
	h.disc(p+Vector2(27,28),8,TINT[inspected])
	h.title(_name(inspected),Vector2(center,p.y+28),21,h.CREAM)
	h.draw_line(p+Vector2(20,49),p+Vector2(rect.size.x-20,49),Color("385575"),1.)
	var lines := Text.line(StringName("MAP_DESC_"+PLANETS[inspected].to_upper())).split("|")
	for i in lines.size():
		h.title(lines[i],Vector2(center,p.y+70+i*19),14,Color("cadce9"),0,false)
	h.draw_line(p+Vector2(20,110),p+Vector2(rect.size.x-20,110),Color("385575"),1.)
	h.title(Text.line("MAP_COMPLETION")%completion.get(PLANETS[inspected],0),Vector2(center,p.y+130),15,h.CREAM,0,false)
	var status := missing_content(PLANETS[inspected])
	if not status.is_empty() and not (local_action_enabled and inspected==start):
		var key := "MAP_NO_LEVEL" if status=="!" else ("MAP_NO_CONTENT" if status=="!!" else "MAP_NO_MUSIC")
		h.title(Text.line(key),Vector2(center,p.y+151),13,Color("ffbf53"),0,false)
	var distance := cost(inspected)
	if can_go:
		if local_action_enabled and inspected==start:
			h.title(Text.line("MAP_FREE_ORBIT"),Vector2(center,p.y+151),13,h.MINT,0,false)
		if draw_go and split_actions():
			h.box(orbit_rect(),8,Color("28547c"))
			h.title(Text.line("MAP_ORBIT"),orbit_rect().get_center(),14,h.CREAM,0,false)
			h.box(go_rect(),8,Color("137e72"))
			h.title(Text.line("MAP_LAND"),go_rect().get_center(),14,h.CREAM,0,false)
		elif draw_go:
			h.box(go_rect(),8,Color("137e72"))
			var caption := "MAP_SIMULATE"
			if local_action_enabled and inspected==start:
				caption = "ORBIT_LAUNCH" if landed else "MAP_TRAVEL"
			elif can_travel(inspected):
				caption = "MAP_TRAVEL"
			h.title(Text.line(caption),go_rect().get_center(),17,h.CREAM)
	elif distance>battery.capacity:
		h.title(Text.line("MAP_CAPACITY_REQUIRED")%distance,Vector2(center,p.y+188),14,Color("f1b08a"),0,false)
	elif distance>battery.charge:
		h.title(Text.line("MAP_BLOCKED_BATTERY"),Vector2(center,p.y+188),14,Color("f1b08a"),0,false)
	elif inspected==path.back():
		h.title(Text.line("MAP_HERE"),Vector2(center,p.y+188),14,h.MINT,0,false)
	elif distance<=0:
		h.title(Text.line("MAP_NO_ROUTE"),Vector2(center,p.y+188),14,h.CREAM,0,false)
