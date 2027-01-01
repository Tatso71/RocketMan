extends Node3D
const Bomber = preload("res://arcade/bombardino.gd")
const SHEET = preload("res://arcade/cast/bombardino.png")
const SAC := Rect2(95,139,366,312)
const FRONT := Rect2(578,83,393,381)
const BACK := Rect2(1050,124,418,352)
const HEAD := Rect2(48,657,422,204)
const LEG := Rect2(632,626,297,273)
# Joint centres in atlas pixels, relative to the HEAD and LEG crops.
const SOCKETS := [Vector2(169,165),Vector2(264,177),Vector2(388,164)]
const HIP := Vector2(44,49)
const ROCK := Rect2(1168,656,204,190)
var rig := Node3D.new()
var wings: Array[Sprite3D] = []
var legs: Array[Sprite3D] = []
var shards: Array[Sprite3D] = []
var sparks: Array[Sprite3D] = []
var sac: Sprite3D
var front: Sprite3D
var back: Sprite3D
var head: Sprite3D
var shots: Array[Sprite3D] = []
var glow: Sprite3D
var halos: Array[Sprite3D] = []

func part(parent: Node3D,rect: Rect2,z: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = SHEET
	sprite.region_enabled = true
	sprite.region_rect = rect
	sprite.pixel_size = 1./rect.size.x
	sprite.position.z = z
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(sprite)
	return sprite

func light(parent: Node3D) -> Sprite3D:
	var sprite := Sprite3D.new()
	var texture := GradientTexture2D.new()
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color("ffb428ba"),Color("fa501c47"),Color("ee400000")])
	texture.gradient.offsets = PackedFloat32Array([0.,.44,1.])
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1.,.5)
	sprite.texture = texture
	sprite.pixel_size = 1./texture.width
	sprite.position.z = -.04
	parent.add_child(sprite)
	return sprite

func _init() -> void:
	add_child(rig)
	glow = light(rig)
	for i in 2:
		var wing := part(rig,Rect2(90,680,657,334),-.05-i*.01)
		wing.texture = preload("res://arcade/cast/gemmivoro.png")
		wing.modulate = Color(1.,.79,.58,.78)
		wing.flip_h = i==0
		wings.append(wing)
	sac = part(rig,SAC,.01)
	head = part(rig,HEAD,.04)
	front = part(rig,FRONT,.06)
	back = part(rig,BACK,.08)
	for i in 6:
		legs.append(part(rig,LEG,-.1 if i<3 else .11+i*.003))
	for n in Bomber.SALVO:
		halos.append(light(self))
		shots.append(part(self,ROCK,.26))
		for i in 10:
			sparks.append(part(self,SAC,.24))
	for i in 14:
		shards.append(part(self,[FRONT,ROCK,BACK,SAC][i%4],.3+i*.001))

func pose(sprite: Sprite3D,p: Vector2,width: float,height: float,angle := 0.) -> void:
	sprite.position.x = p.x
	sprite.position.y = p.y
	sprite.rotation.z = angle
	sprite.scale = Vector3(width,height*sprite.texture.get_size().aspect() if not sprite.region_enabled else height*sprite.region_rect.size.aspect(),1.)

func sync(b: Bomber,t: float) -> void:
	rig.visible = b.hp>0
	if rig.visible:
		_body(b,t)
	for n in shots.size():
		var rock: Bomber.Lapillus = b.shots[n] if n<b.shots.size() else null
		shots[n].visible = rock!=null
		halos[n].visible = rock!=null
		if rock:
			pose(shots[n],rock.pos,.32,.30,rock.age*10.)
			pose(halos[n],rock.pos,.96,.96)
		for i in 10:
			var spark := sparks[n*10+i]
			var lag := .015*(i+1)
			spark.visible = rock!=null and lag<rock.age
			if spark.visible:
				var p := rock.pos-rock.velocity*lag-Vector2(0.,Bomber.GRAVITY*.5*lag*lag)
				p.y += sin(i*8.+t*19.)*lag*.6
				var w := .155*(1.-lag*5.7)
				pose(spark,p,w*1.6,w,rock.velocity.angle())
				spark.modulate = Color(1.35,1.15,.85,1.-lag*5.)
	for i in shards.size():
		var shard := shards[i]
		var u := b.burst_age/(.35+.04*(i%6))
		if u>=1. and rig.visible and b.buried>0.:
			# Chips displaced by each foot stay banked against the shell.
			var dir := -1. if i%2 else 1.
			var amount := smoothstep(.08+.043*i,.41+.043*i,b.depth())
			var offset := dir*(.19+.078*(i%5)+.07*amount)
			var rock := b.center+Vector2(offset,-Bomber.HALF.y+.024+.021*(i%3))
			var size := (.065+.034*(i%4))*amount
			shard.visible = i%4!=3 and size>.001
			shard.modulate = Color("937f85")
			pose(shard,rock,size,size*.74,i+dir*amount*.8)
			continue
		shard.modulate = Color.WHITE
		shard.visible = u<1.
		if shard.visible:
			var v := Vector2.from_angle(.15+i*2.4)*(.2+.17*(i%4))
			var p := b.burst+v*u*(2.-u)+Vector2(0.,u*(.65-u*1.35))
			var w := (.07+.026*(i%5))*(1.-smoothstep(.42,1.,u))
			if not rig.visible:
				w *= 1.65
			pose(shard,p,w,w*.8,i+u*7.)
			shard.modulate.a = 1.-smoothstep(.5,1.,u)

func _body(b: Bomber,t: float) -> void:
	var gait := smoothstep(0.,1.,b.stride)*TAU*3.
	var walk := sin(PI*b.stride) if b.walking else 0.
	var bob := walk*(.018-.018*cos(gait*2.))
	var soil := b.depth()
	var phase := b.buried*TAU*1.5
	var work := sin(PI*b.buried) if b.digging else 0.
	var lean := sin(phase)*work
	var brace := sin(phase)*sin(phase)*work
	var push := sin(PI*soil) if not b.digging else 0.
	var u := b.travel if b.airborne else 0.
	var flap := smoothstep(.08,.27,u)*(1.-smoothstep(.76,1.,u))
	var crouch := sin(PI*minf(1.,u/.21))
	rig.position = Vector3(b.center.x-.165*b.side*lean,b.center.y-Bomber.HALF.y-.48*soil-.055*brace+.075*push+bob,-.34*smoothstep(0.,.26,soil))
	rig.scale.y = 1.-.17*crouch-.11*brace+.07*push
	rig.rotation.z = .21*b.side*lean-.13*b.side*flap*cos(u*PI)
	for i in wings.size():
		var wing := wings[i]
		wing.visible = flap>0.
		var dir := 1. if i==0 else -1.
		var angle := .67+.49*sin(t*58.+i*.6)
		pose(wing,Vector2(.05+dir*.42*cos(angle),.65+.42*sin(angle)),1.02*flap,.42*flap,dir*angle)
	rig.scale.x = b.side
	var curl := smoothstep(0.,1.,b.cover)
	var release := b.recoil/.32
	var reload_pulse := 1.-smoothstep(0.,Bomber.GAP*.78,b.reload_time) if b.remaining>0 else 0.
	var lift := maxf(reload_pulse,maxf(smoothstep(0.,1.,b.charge/Bomber.CHARGE),smoothstep(.22,1.,release)))
	var kick := sin(PI*release)*release
	var breath := .014*sin(t*3.)*(1.-curl)
	var rise := breath+.16*lift-.13*curl-.09*kick
	var hit_age := 1.-b.flash/Bomber.HIT_TIME
	var hit := (1.-smoothstep(.52,1.,hit_age))*(.62+.38*cos(TAU*1.65*hit_age))
	var shiver := .038*sin(t*83.)*hit
	var progress := b.charge/Bomber.CHARGE
	var pulse := (.5-.5*cos(TAU*(1.4*progress+1.1*progress*progress)))*smoothstep(0.,.32,progress)
	pulse = maxf(pulse,reload_pulse)
	var swell := .15*pulse-.1*hit
	var thorax := Vector2(-.21+shiver,.38-.04*lift-.09*curl)
	pose(head,thorax,.84,.39,.07*lift)
	pose(sac,Vector2(.14-.09*lift,.51+rise),.87+.05*lift+swell,.72+.11*lift-.14*curl+swell)
	var heat := Color.WHITE.lerp(Color(1.35,1.55,2.4),pulse)
	sac.modulate = heat.lerp(Color("83381c"),curl*.88).lerp(Color(1.4,.065,.09),hit)
	pose(glow,Vector2(.2,.48+rise),1.36+.45*lift+.55*pulse,1.2+.65*lift+.55*pulse)
	glow.modulate = Color.WHITE.lerp(Color(1.4,.12,.08),hit)
	glow.modulate.a = minf(1.,.38+.35*lift+.65*pulse+.6*hit)*(1.-curl)
	pose(front,Vector2(-.14-.09*lift+shiver,.64+rise),.72,.69-.12*curl,.04+.18*lift+.52*flap)
	pose(back,Vector2(.19-.1*lift+shiver,.65+rise-.09*curl),.87,.63-.08*curl,-.38+.61*lift-.17*curl+.74*flap)
	for plate in [front,back]:
		plate.modulate = Color.WHITE.lerp(Color(1.7,.64,.34),hit)
	for i in legs.size():
		var foot := legs[i]
		var pair := i%3
		var dir := -1. if pair==0 else 1.
		var socket: Vector2 = (SOCKETS[pair]/HEAD.size-Vector2.ONE*.5)*Vector2(.84,-.39)
		var joint := thorax+socket.rotated(head.rotation.z)
		var far := i<3
		var cycle := gait+PI*(i%2)
		var scrape := sin(phase+PI*(i%2))*work
		var reach := sin(cycle)*walk
		var raised := maxf(0.,cos(cycle))*walk
		var angle := .34*reach+.45*scrape+dir*(.28*flap-.08*curl)
		var width := (.24 if far else .30)+.035*lift
		var length := maxf(.115,joint.y+bob-.08*raised-.12*flap-.05*absf(scrape))
		# Keep the claw on the ground through the supporting half of the step.
		var height := maxf(.13,(length+.8*dir*width*sin(angle))/(.79*cos(angle)))
		foot.flip_h = dir<0.
		foot.modulate = Color("9e8275") if far else Color.WHITE
		var pivot := (HIP/LEG.size-Vector2.ONE*.5)*Vector2(dir*width,-height)
		pose(foot,joint-pivot.rotated(angle),width,height,angle)
