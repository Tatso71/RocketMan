extends Node3D
const Beetle = preload("res://arcade/gemmivoro.gd")
const ATLAS = preload("res://arcade/cast/gemmivoro.png")
const SHELL := Rect2(87,12,658,305)
var legs: Array[Node3D] = []
var wings: Array[Node3D] = []
var jaws: Array[Node3D] = []
var shell: Node3D
var belly: Node3D

# Each pivot is in metres relative to the centre of its cutout.
func _part(region: Rect2,width: float,z: float,pivot: Vector2) -> Node3D:
	var joint := Node3D.new()
	add_child(joint)
	joint.position.z = z
	var sprite := Sprite3D.new()
	sprite.texture = ATLAS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.pixel_size = width/region.size.x
	sprite.position = Vector3(-pivot.x,-pivot.y,0)
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	joint.add_child(sprite)
	return joint

func _init() -> void:
	for i in 6:
		var leg := _part(Rect2(957,337,420,337),.47,-.15 if i<3 else .07,Vector2(.16,.12))
		leg.position.x = -.24+.32*(i%3)+(.10 if i<3 else 0.)
		leg.get_child(0).modulate = Color("a99abb") if i<3 else Color.WHITE
		legs.append(leg)
	belly = _part(Rect2(915,703,504,274),.95,0.,Vector2.ZERO)
	shell = _part(SHELL,1.39,.12,Vector2(-.34,-.14))
	shell.position.x = -.34
	for i in 2:
		var jaw := _part(Rect2(162,378,436,278),.54,.06-.16*i,Vector2(.195,.1))
		jaw.position.x = -.55+.058*i
		jaws.append(jaw)
	for i in 4:
		var small := i>=2
		var wing := _part(Rect2(90,680,657,334),1.54,.09-.28*(i%2)+(.02 if small else 0.),Vector2(-.72,-.34))
		wing.position.x = .14 if small else -.09
		var membrane: Sprite3D = wing.get_child(0)
		membrane.modulate = Color("ffce93") if i%2 else Color.WHITE
		if small:
			membrane.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			membrane.modulate.a = .53
		wings.append(wing)

func sync(b: Beetle,t: float) -> void:
	position = Vector3(b.center.x,b.center.y,.1)
	basis = Basis(Vector3.BACK,b.facing*b.roll()).scaled_local(Vector3(-b.facing,1.,1.))
	var open := b.wing_open()
	var walking := b.state==Beetle.State.WALK
	var kicking := 0.
	if b.state==Beetle.State.STUN:
		var flip := smoothstep(b.FLIP_START,b.STUN_TIME,b.age)
		kicking = smoothstep(0.,.07,b.age)*(1.-smoothstep(.77,.90,b.age))
		position.y += .36*sin(PI*flip)-.035*(1.-flip)
	elif b.stunned and b.state==Beetle.State.FALL:
		position.y += .21*sin(b.roll())
	var lift := sin(PI*b.age/b.MOUNT) if b.state==Beetle.State.COLLECT else 0.
	var bob := .015*sin(5.*t)+(.023*cos(2.*b.stride) if walking else 0.)
	belly.position.y = -.045+bob
	belly.scale.y = .79+.21*open
	shell.position.y = -.056+bob+.07*open+.06*lift
	shell.rotation.z = .14*open-.15*lift
	for i in 6:
		var pair := i%3
		var phase := b.stride+pair*2.68+(PI+.27 if i<3 else 0.)
		var swing := cos(phase) if walking else 0.
		legs[i].position.x = -.24+.32*pair+(.10 if i<3 else 0.)+.055*swing
		legs[i].position.y = -.118+((.078-.009*pair)*maxf(0.,sin(phase)) if walking else 0.)
		legs[i].rotation.z = (.34*cos(phase+.32) if walking else .05*sin(t*7.+i))-.48*open
		if kicking>0.:
			var kick := (42.+2.7*i)*b.age+2.42*i+.44*sin(17.*b.age+pair)
			legs[i].position.x += .048*kicking*cos(kick)
			legs[i].position.y -= kicking*(.074+.046*sin(kick))
			legs[i].rotation.z += kicking*(.62*sin(kick+.5)+.12*(pair-1))
	for i in 4:
		var small := i>=2
		var spread := smoothstep(.3,1.,open) if small else open
		var length := spread*(.66 if small else 1.)
		wings[i].visible = spread>.01
		wings[i].position.y = (.215 if small else .27)+bob
		var angle := (-.64+.24*(i%2)) if small else (-.06+.45*i)
		wings[i].rotation.z = angle+spread*.23*sin(49.*t+.63*i)
		wings[i].scale = Vector3(length,length,1.)
	for i in 2:
		jaws[i].position.y = -.03+bob+.13*lift-.064*i
		jaws[i].rotation.z = -.05-.32*lift+(.26-.53*i)*(.6+open+.22*sin(t*9.))
	shell.get_child(0).modulate = Color.WHITE.lerp(Color(2.,1.85,1.55),smoothstep(0.,.14,b.flash))
