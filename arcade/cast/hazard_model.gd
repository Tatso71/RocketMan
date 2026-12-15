extends Node3D

const Hazard = preload("res://arcade/hazard.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")
var hazard: Hazard
var body: Node3D
var signal_light: Node3D
var pebbles: Array[Node3D] = []

func setup(h: Hazard, art: Sculpt) -> void:
	hazard = h
	position = Vector3(h.origin.x,h.origin.y,-.32)
	body = art.joint(self)
	signal_light = art.joint(self)
	match h.kind:
		Hazard.SLAB: _slab(art)
		Hazard.FUNGUS: _mushroom(art)
		Hazard.SPIKE: _spike(art)
	art.group_parts(self,"hazard/"+h.kind)
	sync(0.)

func _slab(a: Sculpt) -> void:
	a.part(body,"703144",0,-.11,0,.98,.25,.64,a.BLOCK)
	for i in 3:
		var x := .319*(i-1)
		var rock := a.part(body,["c65a29","e47c33","a84028"][i],x,-.15,0,.37,.31,.74,a.STONE)
		rock.rotation.z = .13*(i-1)
		a.part(body,"ffbf54",x,-.14,.36,.19,.037,.04,a.STONE,a.LED).rotation.z = .4*(i-1)
		a.part(body,"652437",x,-.26,0,.28,.21,.54,a.STONE)
		var pebble := a.joint(self,x,0,.44)
		a.part(pebble,"ffbf60",0,0,0,.1,.116,.13,a.STONE)
		pebbles.append(pebble)
	a.part(signal_light,"321324",0,.04,.39,1.,.14,.58)
	a.part(signal_light,"ff7529",0,.071,.54,.87,.047,.42,a.OVAL,a.LED)
	a.glow(signal_light,"ff5016",0,.14,.53,1.3,.55,.72)

func _mushroom(a: Sculpt) -> void:
	for side in [-1,1]:
		var leaf := a.part(self,"48bc67",side*.2,.12,0,.22,.52,.33,a.PINCER)
		leaf.rotation.z = side*-.99
	for i in 3:
		a.part(body,"ffedb3" if i%2==0 else "ff9260",0,.135+i*.1,0,.44-.06*i,.15,.4,a.PUFF)
	a.part(body,"9a204f",0,.42,0,.77,.24,.63)
	a.part(body,"fff083",0,.463,0,.85,.14,.71,a.OVAL,a.LED)
	a.part(body,"fa5221",0,.584,0,.804,.373,.72,a.PUFF)
	for i in 5:
		var angle := (i-2)*.65
		var r := .078 if i%2 else .104
		a.part(body,"fff78a",.373*sin(angle),.61+.032*sin(i*3.),.345*cos(angle),r,r,.077,a.OVAL,a.LED)
	for side in [-1,1]:
		a.part(body,"8a2841",side*.115,.76,0,.164,.17,.19,a.PUFF).rotation.z = side*-.36
		a.part(body,"eaff59",side*.14,.83,0,.174,.075,.19,a.OVAL,a.LED)
	a.glow(signal_light,"dbff24",0,.75,.32,1.72,1.58,.64)
	for i in 7:
		var u := PI*i/6
		a.part(signal_light,"edff81",.61*cos(u),.52+.58*sin(u),.24,.056,.109,.066,a.CUT,a.LED).rotation.z = u-PI/2.

func _spike(a: Sculpt) -> void:
	a.part(self,"4a287c",0,.074,0,.91,.26,.7,a.STONE)
	for side in [-1,1]:
		a.part(self,"ab47cc",side*.29,.14,0,.29,.27,.39,a.STONE)
		var shard := a.part(body,"ff668c",side*.22,.31,.11,.25,.65,.27,a.CUT)
		shard.rotation.z = side*-.26
	a.part(body,"ee205c",0,.47,0,.51,.98,.51,a.CUT)
	a.part(body,"ffffc0",0,.52,.1,.305,.88,.289,a.CUT,a.LED)
	a.glow(body,"ff1460",0,.51,.26,.69,1.28,.65)
	for i in 3:
		var ring := a.joint(signal_light,0,.27+i*.21,.19)
		ring.scale = Vector3(.88-.12*i,.25,.68)
		ring.rotation.x = .18
		a.part(ring,"fff791" if i==0 else "ff6180",0,0,0,1.,1.,1.,a.RING,a.LED).rotation.z = PI/2.
	a.glow(signal_light,"ff3868",0,.45,.32,1.4,1.3,.51)

func sync(t: float) -> void:
	var h := hazard
	visible = not h.gone and not h.hidden
	if not visible:
		return
	var u := h.progress()
	signal_light.visible = h.warning()
	match h.kind:
		Hazard.SLAB:
			body.position.y = -h.drop
			body.rotation.z = .13*sin(t*34.)*u
			signal_light.position.y = h.floor_y-h.origin.y
			signal_light.scale.x = .8+.25*sin(t*28.)
			for i in pebbles.size():
				var p := pebbles[i]
				p.visible = h.warning()
				p.position.y = lerpf(-.33,signal_light.position.y,fposmod(u*2.+i*.33,1.))
				p.rotation.z = t*13.
		Hazard.FUNGUS:
			var size := 1.+.04*sin(4.*t)
			if h.phase==Hazard.Phase.REST:
				size = .33+.67*smoothstep(2.56,3.,h.age)
			body.scale = Vector3(1.+.26*u,size+.42*u,1.)
			body.rotation.z = sin(t*35.)*.08*u
			signal_light.scale = Vector3.ONE*(1.+.47*u)
		Hazard.SPIKE:
			body.scale.y = .27+.73*h.extension()
			signal_light.scale = Vector3(1.12-.49*u,1.43-u,1.)
