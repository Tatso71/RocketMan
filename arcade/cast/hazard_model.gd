extends Node3D

const Hazard = preload("res://arcade/hazard.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")
var hazard: Hazard
var body: Node3D
var signal_light: Node3D
var flow: MeshInstance3D
var melt: ShaderMaterial
var drops: MeshInstance3D
var droplets: ShaderMaterial
var splash: Node3D
var embers: Array[Node3D] = []

func setup(h: Hazard, art: Sculpt) -> void:
	hazard = h
	position = Vector3(h.origin.x,h.origin.y,-.32)
	body = art.joint(self)
	signal_light = art.joint(self)
	match h.kind:
		Hazard.FUNGUS: _mushroom(art)
		Hazard.SPIKE: _spike(art)
		Hazard.QUARTZ: _quartz(art)
		Hazard.LAVA: _lava(art)
	art.group_parts(self,"hazard/"+h.kind)
	sync(0.)

func _lava(a: Sculpt) -> void:
	var vent := a.joint(self,0.,-.13,-2.85)
	a.part(vent,"30152b",0.,.08,0.,1.94,.48,.38,a.STONE)
	a.part(vent,"ee4916",0.,.015,.19,1.43,.2,.24,a.OVAL,a.LED)
	a.part(vent,"ffdf58",0.,.01,.31,.81,.09,.04,a.OVAL,a.LED)
	for side in [-1,1]:
		for i in 3:
			a.part(vent,"572135",side*(.57+i*.2),.12+i*.045,.24,.31,.42-.09*i,.4,a.STONE).rotation.z = side*.37
	a.glow(vent,"ff4111",0.,-.07,.42,2.7,1.7,.74)
	a.glow(signal_light,"ff7520",0.,0.,0.,3.7,2.9,.98)
	for i in 3:
		a.part(signal_light,"ffcc32",(i-1)*.25,-.11-.08*(i%2),0.,.11,.32,.1,a.OVAL,a.LED)
	splash = a.joint(self)
	a.glow(splash,"ff4d06",0.,.16,0.,3.2,2.,.92)
	a.part(splash,"ff6910",0.,.04,.13,1.3,.16,.3,a.OVAL,a.LED)
	a.part(splash,"fff379",0.,.088,.28,.97,.135,.14,a.OVAL,a.LED)
	for i in 14:
		var mote := a.joint(splash)
		a.part(mote,"ff8623" if i%2 else "fff495",0.,0.,.4,.046,.09,.05,a.OVAL,a.LED)
		embers.append(mote)
	flow = MeshInstance3D.new()
	flow.mesh = QuadMesh.new()
	melt = ShaderMaterial.new()
	melt.shader = preload("res://arcade/cast/lava.gdshader")
	melt.set_shader_parameter("half_width",Hazard.HALF_STREAM)
	flow.material_override = melt
	flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flow)
	drops = MeshInstance3D.new()
	drops.mesh = preload("res://arcade/rock/waterworks.gd").spray_mesh()
	droplets = ShaderMaterial.new()
	droplets.shader = preload("res://arcade/cast/lava_drops.gdshader")
	droplets.set_shader_parameter("pour",Hazard.POUR)
	drops.material_override = droplets
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)
	melt.set_shader_parameter("pour",Hazard.POUR)

func _sync_lava(t: float, u: float) -> void:
	var h := hazard
	var length := h.stream_bottom-h.stream_top
	flow.visible = length>.001
	signal_light.position.y = -.13
	signal_light.scale = Vector3.ONE*(.53+.52*u+.17*sin(19.*t))
	splash.visible = flow.visible and h.stream_bottom>=h.floor_depth
	var fall_time := sqrt(h.floor_depth/12.)
	var elapsed := h.age
	if h.warning():
		elapsed -= Hazard.DELAY[Hazard.LAVA]
	elif h.phase==Hazard.Phase.REST:
		elapsed += Hazard.POUR+fall_time
	drops.visible = h.phase!=Hazard.Phase.IDLE and elapsed>-.18 and elapsed<Hazard.POUR+fall_time+.26
	if drops.visible:
		drops.custom_aabb = AABB(Vector3(-1.,-h.floor_depth,-.1),Vector3(2.,h.floor_depth,.8))
		droplets.set_shader_parameter("elapsed",elapsed)
		droplets.set_shader_parameter("depth",h.floor_depth)
	if not flow.visible:
		return
	flow.scale = Vector3(2.6,length,1.)
	flow.position.y = -h.stream_top-length*.5
	melt.set_shader_parameter("clock",t)
	melt.set_shader_parameter("height",length)
	melt.set_shader_parameter("offset",h.stream_top)
	melt.set_shader_parameter("elapsed",elapsed)
	melt.set_shader_parameter("fall_time",fall_time)
	if splash.visible:
		splash.position.y = -h.floor_depth
		var strength := smoothstep(0.,.11,elapsed-fall_time)*smoothstep(0.,.18,Hazard.POUR+fall_time-elapsed)
		splash.scale = Vector3.ONE*maxf(.01,strength)
		for i in embers.size():
			var age := fposmod(t*(1.9+.15*(i%4))+i*.381,1.)
			var side := 1. if i%2 else -1.
			embers[i].position = Vector3(side*(.21+age*(.32+.1*(i%5))),.06+age*(1.-age)*(1.12+.32*(i%6)),0.)
			embers[i].rotation.z = side*(age-.5)*2.
			embers[i].scale = Vector3.ONE*(1.-age*.73)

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

func _quartz(a: Sculpt) -> void:
	a.part(self,"703144",0,.055,0,.96,.19,.64,a.STONE)
	for side in [-1,1]:
		a.part(self,"d27436",side*.31,.1,.14,.33,.23,.44,a.STONE)
		var shard := a.part(body,"ff8537",side*.23,.32,.04,.24,.63,.36,a.CUT)
		shard.rotation.z = -side*.29
		a.part(signal_light,"fff4ae",side*.09,.36,.4,.24,.054,.06,a.BLOCK,a.LED).rotation.z = -side*.56
	a.part(body,"ed4230",0,.5,0,.48,1.,.51,a.CUT)
	a.part(body,"ffbd43",0,.55,.13,.32,.85,.32,a.CUT,a.LED)
	a.part(body,"fff6b8",-.04,.58,.21,.12,.65,.14,a.CUT,a.LED)
	a.glow(signal_light,"ff5814",0,.28,.33,1.08,.7,.76)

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
		Hazard.LAVA: _sync_lava(t,u)
		Hazard.FUNGUS:
			var size := 1.+.04*sin(4.*t)
			if h.phase==Hazard.Phase.REST:
				size = .33+.67*smoothstep(2.56,3.,h.age)
			body.scale = Vector3(1.+.26*u,size+.42*u,1.)
			body.rotation.z = sin(t*35.)*.08*u
			signal_light.scale = Vector3.ONE*(1.+.47*u)
		Hazard.QUARTZ:
			body.scale.y = .22+.78*h.extension()
			body.position.x = .055*u*sin(t*65.)
			signal_light.position.y = .12*u+.04*sin(t*23.)
		Hazard.SPIKE:
			body.scale.y = .27+.73*h.extension()
			signal_light.scale = Vector3(1.12-.49*u,1.43-u,1.)
