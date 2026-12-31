extends Node3D
const Geode = preload("res://arcade/falso_geode.gd")
const Flora = preload("res://arcade/cast/duna_wetland.gd")
const JAWS = preload("res://arcade/cast/geode_jaws.png")
var swallow := 0.
var draft: Array[Sprite3D] = []
var shell: Sprite3D
var lid: Sprite3D
var basin: Sprite3D

func _piece(tex: Texture2D,width: float,z: float) -> Sprite3D:
	var part := Sprite3D.new()
	part.texture = tex
	part.pixel_size = width/tex.get_width()
	part.position.z = z
	add_child(part)
	return part

func _jaw(rect: Rect2,width: float,z: float) -> Sprite3D:
	var tex := AtlasTexture.new()
	tex.atlas = JAWS
	tex.region = rect
	return _piece(tex,width,z)

func _init() -> void:
	# Only the moving jaws pass in front of Elio.
	shell = _piece(Flora.icon(Flora.Wetland.GEODES[0]),1.38,Flora.Wetland.BOULDER_Z+.27)
	shell.position.y = .46
	basin = _jaw(Rect2(130,720,990,510),1.38,3.21)
	basin.position.y = .31
	lid = _jaw(Rect2(240,0,782,540),1.24,3.22)

	var gradient := GradientTexture2D.new()
	gradient.width = 64
	gradient.height = 12
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(.5,.5)
	gradient.fill_to = Vector2(1.,.5)
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color(1.,.87,.63),Color(1.,.78,.5,0.)])
	for i in 16:
		var wisp := _piece(gradient,.46,3.18)
		wisp.visible = false
		draft.append(wisp)

func _air(elapsed: float) -> void:
	for i in draft.size():
		var wisp := draft[i]
		var u := (elapsed-.024*(i%8)-.014*floorf(i/8.))/.27
		wisp.visible = u>0. and u<1.
		if not wisp.visible:
			continue
		var side := -1. if i<8 else 1.
		var radius := 1.65+.32*sin(i*7.7)
		var dy := .63*sin(i*4.2)
		var r := 1.-u*u
		wisp.position.x = side*(.12+radius*r)
		wisp.position.y = .68+dy*r*r
		wisp.rotation.z = atan2(2.*side*dy*r,radius)
		wisp.scale = Vector3(.3+u,.36,1.)
		wisp.modulate.a = .78*sin(PI*u)

func sync(g: Geode,t: float) -> void:
	_air(g.age if g.state==Geode.State.WARN else (Geode.WARNING+g.age if g.state==Geode.State.SNAP_SHUT else -1.))
	swallow = 0.
	var lift := 0.
	var shake := 0.
	var heat := 0.
	match g.state:
		Geode.State.WARN:
			heat = smoothstep(0.,.26,g.age)
			shake = .025*heat
			lift = smoothstep(.16,Geode.WARNING,g.age)
		Geode.State.SNAP_SHUT:
			swallow = smoothstep(0.,Geode.SNAP*.81,g.age)
			lift = 1.-smoothstep(.40,1.,g.age/Geode.SNAP)
		Geode.State.HOLD:
			swallow = 1.
			shake = .013+.052*(1.-smoothstep(.02,.16,g.idle))
			heat = .25+.16*sin(g.age*11.)
		Geode.State.SPIT:
			swallow = 1.-smoothstep(.015,Geode.SPIT*.48,g.age)
			lift = smoothstep(0.,.07,g.age)*(1.-smoothstep(.12,Geode.SPIT,g.age))
		Geode.State.REST:
			lift = (1.-smoothstep(0.,.18,g.age)) if g.missed else 0.
	position = Vector3(g.origin.x+shake*sin(t*92.),g.origin.y+shake*.45*absf(sin(t*73.)),0.)
	# Keep the jaws opaque until the suit is inside, then return to the background shell.
	var reveal := smoothstep(.0,.32,lift)
	if g.state==Geode.State.SNAP_SHUT:
		reveal = 1.-smoothstep(.82,1.,g.age/Geode.SNAP)
	shell.modulate = Color(1.,1.-heat*.32,1.-heat*.65,1.-reveal)
	lid.modulate.a = reveal
	basin.modulate.a = reveal
	lid.position.y = .67+.83*lift
	lid.rotation.z = -.16*g.side*lift
