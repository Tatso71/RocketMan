extends Node3D
const Frog = preload("res://arcade/lingualunga.gd")
const State = Frog.State
const SHEET = preload("res://arcade/cast/lingualunga.png")
const HEAD := Rect2(16,123,390,140)
var parts: Array[Sprite3D] = []
var head: Sprite3D
var jaw: Sprite3D
var belly: Sprite3D
var sac: Sprite3D
var tongue: Sprite3D
var tip: Sprite3D
var legs := []
var drops: Array[Sprite3D] = []

func part(rect: Rect2, z: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = SHEET
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.region_enabled = true
	sprite.region_rect = rect
	sprite.pixel_size = 1./rect.size.x
	sprite.position.z = z
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	add_child(sprite)
	parts.append(sprite)
	return sprite

func _init() -> void:
	head = part(HEAD,.11)
	jaw = part(Rect2(467,174,327,111),.093)
	belly = part(Rect2(861,946,357,191),0.)
	sac = part(Rect2(870,67,326,273),.045)
	tongue = part(Rect2(599,1022,98,46),.08)
	tip = part(Rect2(431,1007,169,74),.081)
	for i in 2:
		var z := -.18 if i==0 else .13
		legs.append([part(Rect2(58,482,345,303),z+.02),part(Rect2(510,468,272,327),z),part(Rect2(854,570,360,190),z+.01),part(Rect2(73,907,286,279),z+.03)])
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://arcade/cast/lingualunga_skin.gdshader")
	skin.set_shader_parameter("skin",SHEET)
	for sprite in parts:
		if sprite not in [sac,tongue,tip]:
			sprite.material_override = skin
	# Separate fragments sample the same cutouts and markings as the living frog.
	for i in 12:
		var source: Sprite3D = [head,legs[1][0],jaw,legs[0][2],sac,legs[1][3]][i%6]
		var shard := part(source.region_rect,.22+.003*i)
		shard.material_override = source.material_override
		drops.append(shard)

func _burst(age: float) -> void:
	for i in drops.size():
		var shard := drops[i]
		var u := clampf((age-.05)/(.46+.14*sin(i*3.1+.8)),0.,1.)
		shard.visible = age>=.05 and u<1.
		if not shard.visible:
			continue
		var side := 1. if i%2 else -1.
		var speed := .52+float((i*7)%11)*.105
		var x := side*(.075+speed*u*(1.4-.4*u))
		var y := .34+u*(1.32+.41*(i%5))-3.2*u*u
		var w := (.24+.045*(i%4))*(1.-smoothstep(.48,1.,u))
		pose(shard,x,y,w,w/shard.region_rect.size.aspect(),i+side*7.*u*(1.5-.5*u))
		shard.modulate = Color(1.,1.,1.,1.-smoothstep(.58,1.,u))

func pose(sprite: Sprite3D,x: float,y: float,w: float,ht: float,angle := 0.) -> void:
	sprite.position.x = x
	sprite.position.y = y
	sprite.rotation.z = angle
	sprite.scale = Vector3(maxf(.001,w),maxf(.001,ht)*sprite.region_rect.size.aspect(),1.)

# Scale the complete articulated rig around the feet. Tilt only once clear
# of the floor, with a larger extension during the long escape.
func _spring(f: Frog,load: float) -> Basis:
	var u := clampf(f.age/f.duration,0.,1.) if f.state==State.HOP else 0.
	var launch := smoothstep(0.,.21,u)*(1.-smoothstep(.21,.57,u))
	var gather := smoothstep(.34,.59,u)*(1.-smoothstep(.59,.87,u))
	var dive := smoothstep(.56,.75,u)*(1.-smoothstep(.75,1.,u))
	var impact := smoothstep(0.,.043,f.since_landing)*(1.-smoothstep(.043,.115,f.since_landing))
	var settle := smoothstep(.07,.133,f.since_landing)*(1.-smoothstep(.133,.205,f.since_landing))
	var long_leap := f.long_next if f.state==State.CROUCH else f.span>=3.25
	var power := 1.22 if f.escaping or (f.attack and long_leap) else (1. if f.attack else .76)
	var squash := .19*load*power+.215*impact-.06*settle
	var extend := power*(.24*launch-.07*gather+.095*dive)
	var x := 1.+.64*squash+extend
	var y := 1.-squash-.52*extend+.055*gather
	var angle := power*(-.265*launch+.123*dive)
	return Basis(Vector3.BACK,angle).scaled_local(Vector3(x,y,1.)).scaled(Vector3(-f.facing,1.,1.))

func sync(f: Frog,t: float) -> void:
	var age := f.age
	var dead := f.state==State.DEAD
	visible = not dead or age<.66
	if not visible:
		return
	position = Vector3(f.center.x,f.center.y-Frog.HALF.y-.325*f.buried(),.06-.30*f.buried())
	var breath := sin(t*4.2+f.center.x)*(1.-f.buried())
	var wriggle := sin(f.cover*TAU*2.5)*sin(f.cover*PI) if f.digging else 0.
	position.x += .093*wriggle
	var load := smoothstep(0.,Frog.LOAD,age) if f.state==State.CROUCH else 0.
	var flight := sin(PI*age/f.duration) if f.state==State.HOP else 0.
	var stretch := smoothstep(0.,.24,age/f.duration)*(1.-smoothstep(.45,1.,age/f.duration)) if f.state==State.HOP else 0.
	var charge := smoothstep(0.,Frog.CHARGE,age) if f.state==State.INFLATE else 0.
	var open := 0.
	if f.state==State.STRIKE:
		charge = 1.-smoothstep(0.,.046,age)
		open = smoothstep(.012,Frog.OPEN_TIME,age)
	elif f.state==State.PULL:
		open = 1.
	elif f.state==State.REEL:
		open = 1.-smoothstep(.06,Frog.REEL_TIME,age)
	var squash := smoothstep(.07,.38,age) if dead else 0.
	if f.state==State.HOP:
		load = 1.-smoothstep(0.,.19*f.duration,age)
	basis = Basis(Vector3.BACK,.096*wriggle)*_spring(f,load)
	var rise := .02*breath-.077*load+.235*charge+.06*flight-.23*squash-.047*absf(wriggle)
	var y := .42+rise
	var recoil := .075*sin(PI*f.flash/.14)
	var x := recoil+.028*breath-.055*open
	var chin := y-.075-.06*open
	pose(belly,x+.14*open,y-.055,.79-.25*open,.32-.17*squash)
	# Attach the upper edge to the lower lip in jaw-local coordinates.
	var hinge := .23*open
	var height := maxf(.025,(.205+.31*charge+.016*breath)*(1.-.56*open)-.18*squash)
	var throat := Vector2(x-.23,chin)+Vector2(.025+.055*open,-height*.5-.012).rotated(hinge)
	pose(sac,throat.x,throat.y,.53+.14*charge-.15*open,height,hinge)
	sac.modulate = Color.WHITE.lerp(Color(1.7,1.42,1.15),charge)
	pose(jaw,x-.23,chin,.78,.18,hinge)
	pose(head,x-.084,y+.084+.055*open,1.17,.399,-.12*charge-.1*flight-.21*open+.1*load)
	for i in 2:
		var d := -.105 if i==0 else .015
		var leg: Array = legs[i]
		var knee := .41+rise*.42+.04*breath-.08*stretch
		pose(leg[0],.277+d+.106*stretch,knee,.51+.16*stretch,.56-.15*load,-.7*stretch+.06*breath)
		pose(leg[1],.401+d+.192*stretch,.382+rise*.44-.103*stretch,.378,.66+rise*.76-.29*stretch,-.32*stretch)
		pose(leg[2],.46+d+.232*stretch,.087+.064*flight,.48,.166,.28*stretch)
		pose(leg[3],-.14+d-.1*flight,.226+rise*.43+.09*flight,.4,.45+rise*.86,-.42*flight)
	var length := f.tongue-.07
	tongue.visible = length>.34
	tip.visible = length>.34
	pose(tongue,-.07-length*.5,.37,length,.21)
	pose(tip,-f.tongue+.08,.37,.35,.17)
	for sprite in parts:
		if sprite!=sac:
			sprite.modulate = Color("a59b85") if sprite.position.z<0. else Color.WHITE
		sprite.modulate = sprite.modulate.lerp(Color(2.,1.65,1.4),f.flash*5.)
		sprite.modulate.a = 1.-smoothstep(.025,.105,age) if dead else 1.
	if dead:
		_burst(age)
	else:
		for shard in drops:
			shard.visible = false
