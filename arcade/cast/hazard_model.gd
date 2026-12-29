extends Node3D

const Hazard = preload("res://arcade/hazard.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")
const Vine = preload("res://arcade/cast/liana.gd")
const Hopper = preload("res://arcade/cast/saltabaccello.gd")
const RumbleModel = preload("res://arcade/cast/rimbombo.gd")
const VentModel = preload("res://arcade/cast/cirripede.gd")
const SwarmModel = preload("res://arcade/cast/pippittrico.gd")
const WelderModel = preload("res://arcade/cast/welder.gd")
const ArmadilloModel = preload("res://arcade/cast/corazzap.gd")
const Flower = preload("res://arcade/cast/miopia.gd")
var flower: Flower
var armadillo: ArmadilloModel
var welder: WelderModel
var swarm: SwarmModel
var vent: VentModel
var rumble: RumbleModel
var hopper: Hopper
var vine: Vine
var leaves: Array[Node3D] = []
var rubble: Array[MeshInstance3D] = []
static var pod_meshes: Array[ArrayMesh] = []
var pods: Array[Node3D] = []
var needles: Array[Node3D] = []
var shots: Array[Node3D] = []
var tail: Node3D
var segments: Array[Node3D] = []
var barb: Node3D
var legs: Array[Node3D] = []
var claws: Array[Node3D] = []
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
	if h.spore:
		flower = Flower.new()
		add_child(flower)
		flower.setup(h.spore)
		return
	if h.armadillo:
		armadillo = ArmadilloModel.new()
		add_child(armadillo)
		armadillo.build(art)
		armadillo.sync(h.armadillo,0.)
		return
	if h.welder:
		welder = WelderModel.new()
		add_child(welder)
		welder.setup(h.welder,art)
		return
	if h.swarm:
		swarm = SwarmModel.new()
		add_child(swarm)
		swarm.sync(h.swarm,0.)
		return
	position = Vector3(h.origin.x,h.origin.y,-.32)
	if h.vent:
		position.z=.05
		vent=VentModel.new(h.vent)
		add_child(vent)
		return
	body = art.joint(self)
	signal_light = art.joint(self)
	match h.kind:
		Hazard.AGAVE: _agave(art)
		Hazard.CACTUS: _cactus(art)
		Hazard.SCORPION: _scorpion(art)
		Hazard.FUNGUS: _mushroom(art)
		Hazard.SPIKE: _spike(art)
		Hazard.QUARTZ: _quartz(art)
		Hazard.LAVA: _lava(art)
	art.group_parts(self,"hazard/"+h.kind)
	if h.rumble:
		rumble = RumbleModel.new()
		add_child(rumble)
	if h.seedling:
		hopper = Hopper.new()
		add_child(hopper)
		hopper.build(art)
	if h.kind==Hazard.LIANA:
		vine = Vine.new()
		add_child(vine)
		vine.build(art)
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
	visible = (not h.gone or h.severed) and (not h.hidden or not h.darts.is_empty())
	if not visible:
		return
	if flower:
		flower.sync(t)
		return
	if armadillo:
		armadillo.sync(h.armadillo,t)
		return
	if welder:
		welder.sync(h.welder,t)
		return
	if swarm:
		swarm.sync(h.swarm,t)
		return
	if vent:
		vent.sync(h.vent)
		return
	if rumble:
		position = Vector3(h.rumble.center.x,h.rumble.center.y,.08)
		rumble.sync(h.rumble,t)
		return
	if hopper:
		position = Vector3(h.origin.x,h.origin.y,.08)
		hopper.sync(h.seedling,t)
		return
	var u := h.progress()
	signal_light.visible = h.warning()
	if vine:
		vine.sync(h,t)
	match h.kind:
		Hazard.AGAVE:
			var grip := 0.
			if h.phase==Hazard.Phase.ACTIVE:
				grip = smoothstep(0.,.14,h.age)
			elif h.phase==Hazard.Phase.REST:
				grip = 1.-smoothstep(0.,.105,h.age)
			for i in leaves.size():
				var side := -1. if i%2==0 else 1.
				var rank := floori(i*.5)
				var open := .17+.45*rank+.022*sin(t*3.+i)
				var closed := -.54 if rank==2 else .035+.22*rank
				var leaf := leaves[i]
				leaf.rotation.z = -side*lerpf(open,closed,grip)-h.struggle().x*(1.+rank*.18)
				leaf.position.x = side*lerpf(.035,.18+.034*rank,grip)
				leaf.position.z = -.16+rank*.052+grip*(1.34 if rank>=2 else .03)
				leaf.scale.y = lerpf(1.12-.13*rank,1.07 if rank==2 else 1.49,grip)
				leaf.scale.x = side*(1.15+.2*grip)
		Hazard.CACTUS:
			_sync_cactus(h,u)
			for i in shots.size():
				shots[i].visible = i<h.darts.size()
				if shots[i].visible:
					var d: Dictionary = h.darts[i]
					var local: Vector2 = d.p-h.origin
					shots[i].position = Vector3(local.x,local.y,.55)
					shots[i].rotation.z = d.dir.angle()+PI/2
		Hazard.SCORPION:
			_sync_scorpion(h,t)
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

# Folded blades with a narrow lit midrib and serrated amber edges.
func _agave(a: Sculpt) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := ["592033","832035","b52c32","e65433","ffab51","f37336","d13927","8a202c","ffb445"]
	var columns := [-1.,-.91,-.56,-.1,0.,.09,.57,.94,1.]
	var rows: Array[PackedVector3Array] = []
	for j in 17:
		var u := j/16.
		var width := (.095+.155*sin(PI*pow(u,.8)))*(1.-pow(u,3.))
		var row := PackedVector3Array()
		for x: float in columns:
			var tooth := .025 if absf(x)==1. and j%2==1 and j>3 and j<14 else 0.
			row.append(Vector3(.145*sin(u*PI)-.07*u+x*(width+tooth),u+tooth,(1.-absf(x))*.38*width))
		rows.append(row)
		if j==0:
			continue
		for k in range(8):
			var color := Color(colors[k+1]).lerp(Color("ffbe51"),smoothstep(.75,1.,u)*.67)
			color = color.lerp(Color("683135"),.58*(1.-smoothstep(.03,.46,u)))
			for n in [0,1,2,2,1,3]:
				surface.set_color(color.lightened(.045 if n==2 else 0.))
				surface.add_vertex(rows[j-1+(n>>1)][k+(n%2)])
	var mesh := surface.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	for i in 6:
		var leaf := MeshInstance3D.new()
		leaf.mesh = mesh
		body.add_child(leaf)
		leaves.append(leaf)
	for i in 7:
		var sep := a.part(body,"919323" if i%2 else "617329",(i-3)*.092,.075,.28,.11,.39,.09,a.FLAME)
		sep.rotation.z = PI-(i-3)*.31

# Each entry locates a seed pod and gives its outward lean in degrees.
# Back row first, then the lower pods that overlap it.
const PODS := [
	Vector3(-.37,.67,32), Vector3(.04,.91,-4), Vector3(.39,.73,-36),
	Vector3(-.59,.41,69), Vector3(.61,.45,-68), Vector3(-.13,.66,10),
	Vector3(.23,.53,-24), Vector3(-.36,.37,45), Vector3(.47,.27,-64),
	Vector3(-.48,.21,73), Vector3(.18,.26,-21), Vector3(-.12,.29,14)
]

func _sync_cactus(h: Hazard,u: float) -> void:
	body.visible = not h.hidden
	var tension := smoothstep(0.,.86,u)
	var tremor := sin(56.*u+53.*u*u)*tension
	var released := h.phase==Hazard.Phase.REST
	if released:
		tension = 1.-smoothstep(0.,.065,h.age)
	for i in rubble.size():
		rubble[i].visible = not h.hidden and (i==0 or (i==1 and h.left_lip) or (i==2 and h.right_lip))
	body.scale = Vector3(.8*(1.-.29*tension),.8*(1.-.45*tension),1.)
	body.position = Vector3(.055*tremor,-.215+.145*tension,0.)
	body.rotation.z = .04*tremor
	for i in pods.size():
		var length := h.spine_growth(i)
		var pod := pods[i]
		var seat: Vector3 = PODS[i]
		var delay := h.pod_stagger(i)
		var angle := deg_to_rad(seat.z)
		var sway := tension*sin(83.*u+delay*TAU+36.*u*u)*.12 if not released else 0.
		var flat := 0.
		var kick := 0.
		var stretch := 0.
		if released:
			# The stems spring back at different speeds, then refill one by one.
			var elapsed := maxf(0.,h.age-.066*delay)
			kick = sin(elapsed*(27.+delay*16.))*exp(-elapsed*8.)
			var rise := h.pod_rise(i)
			flat = smoothstep(.035,.21,elapsed)*(1.-rise)
			var pulse := sin(PI*rise)
			sway = .27*kick+.22*pulse*sin(TAU*(rise+delay))
			stretch = pulse*(.09-.13*sin(TAU*rise))
		var offset := Vector2(seat.x*(1.-.12*flat),seat.y*(1.-.24*flat)-.156*flat)
		offset += Vector2.UP.rotated(angle)*(.15*kick-.14*stretch)
		offset.x -= .27*sway
		pod.position = Vector3(offset.x,offset.y,.02+i*.035)
		pod.rotation.z = angle*(1.+.17*flat)+sway
		pod.scale = Vector3(1.07-.11*flat+.09*kick-.36*stretch,1.-.39*flat-.18*kick+stretch,1.)
		needles[i].visible = length>0.
		needles[i].scale = Vector3(.45+.55*length,maxf(.001,length),1.)

# Bake the overlapping pods’ shadows once, lit from the upper left.
func _shade_pod(index: int, v: Vector3, color: Color) -> Color:
	var pod: Vector3 = PODS[index]
	var local := Vector2(v.x*1.07,v.y).rotated(deg_to_rad(pod.z))
	var point := Vector2(pod.x,pod.y)+local
	var shade := 0.
	for other in PODS.size():
		if other==index:
			continue
		var caster: Vector3 = PODS[other]
		var depth := (other-index)*.035
		var diff := point-Vector2(caster.x,caster.y)
		var offset := Vector2(.14,-.16)*(1.+depth)
		var projected := (diff-offset).rotated(-deg_to_rad(caster.z))
		var shadow := 1.-smoothstep(.68,1.22,(projected/Vector2(.23,.275)).length())
		var contact := 1.-smoothstep(.21,.325,diff.length())
		shade = maxf(shade,shadow*smoothstep(-.25,.04,depth)*.63)
		if other>index:
			shade = maxf(shade,.68*contact)
	var light := clampf(local.dot(Vector2(-.68,.74))*3.6,0.,1.)
	color = color.lerp(Color("bddeff"),.34*light)
	return color.lerp(Color("100c32"),shade)

func _pod_mesh(tone: float,index: int) -> ArrayMesh:
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	var tones := ["272058","41408f","5865be","839bea","a4b8ff","657bd9","4452ae","403c96","342975","271959","201445"]
	for j in 10:
		var row := PackedVector3Array()
		var v := j/9.
		var width := .244*pow(sin(.16+v*2.85),.68)*(1.12-.33*v)
		for k in 11:
			var u := k*.2-1.
			var jitter := .024*sin(k*8.6+j*4.4)
			var x := u*width+jitter*(1.-absf(u))
			var y := -.293+.55*v+.014*sin(3.*k+j)+.024*(1.-u*u)
			row.append(Vector3(x,y,0.))
		rows.append(row)
		if j==0:
			continue
		for k in 10:
			for n: int in [0,1,2,2,1,3]:
				var r := j-1+(n>>1)
				var col := k+n%2
				var c := Color(tones[col]).darkened(.38*pow(1.-r/9.,2.)+.07*sin(8.*k+j*3.+floori(n/2.)))
				c = c.lerp(Color("b5b1ff"),.34*pow(r/9.,3.))
				c = Color.from_hsv(fposmod(c.h+tone*.051,1.),c.s-.045*absf(tone),minf(1.,c.v*(1.+tone*.12)))
				skin.set_color(_shade_pod(index,rows[r][col],c))
				skin.add_vertex(rows[r][col])
	# Star-shaped calyx under each detachable needle.
	for i in 12:
		var ray := Vector2.from_angle(i*PI/6.)
		var next := Vector2.from_angle((i+1)*PI/6.)
		skin.set_color(Color("ffbd39" if i%2 else "ce6717"))
		for v: Vector2 in [Vector2.ZERO,ray*(.112 if i%2==0 else .066),next*(.112 if i%2 else .066)]:
			skin.add_vertex(Vector3(v.x,.218+v.y*.76,.008))
	return skin.commit()

func _cactus(a: Sculpt) -> void:
	var matte := StandardMaterial3D.new()
	matte.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matte.vertex_color_use_as_albedo = true
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shifts := [-.85,.54,-.48,.88,.15,-.15,.96,.32,-.87,-.47,.07,-.98]
	var rocks := preload("res://arcade/cast/spine_rubble.gd").new()
	for side in [0,-1,1]:
		var piece := MeshInstance3D.new()
		piece.mesh = rocks.build(side)
		piece.material_override = matte
		add_child(piece)
		rubble.append(piece)
	var foliage := SurfaceTool.new()
	foliage.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-4,5):
		var base := Vector2(i*.069,0.)
		var tip := base+Vector2(i*.114,.34-.049*absf(i))
		var mid := base.lerp(tip,.5)
		for side in [-1,1]:
			for v: Vector2 in [base,mid+base.direction_to(tip).orthogonal()*.11*side,tip]:
				foliage.set_color(Color("d3c856") if v==tip else Color("909827" if side==1 else "405325"))
				foliage.add_vertex(Vector3(v.x,v.y,.54+.02*(4-absf(i))))
	var leaves_mesh := MeshInstance3D.new()
	leaves_mesh.mesh = foliage.commit()
	leaves_mesh.material_override = matte
	body.add_child(leaves_mesh)
	var thorn := SurfaceTool.new()
	thorn.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for v: Vector2 in [Vector2.ZERO,Vector2(.066*side,-.042),Vector2(0.,-.355)]:
			thorn.set_color(Color("fff6cc") if side==1 else Color("ce863f") if v.y>-.1 else Color("ffe6a1"))
			thorn.add_vertex(Vector3(v.x,v.y,0.))
	var barb_mesh := thorn.commit()
	barb_mesh.surface_set_material(0,matte)
	for i in Hazard.SPINES:
		var pod := MeshInstance3D.new()
		if i>=pod_meshes.size():
			pod_meshes.append(_pod_mesh(shifts[i],i))
		pod.mesh = pod_meshes[i]
		pod.material_override = matte
		body.add_child(pod)
		pods.append(pod)
		var spine := a.joint(pod,0.,.23,.016)
		spine.rotation.z = PI
		var tip := MeshInstance3D.new()
		tip.mesh = barb_mesh
		spine.add_child(tip)
		needles.append(spine)
		var shot := a.joint(self)
		var dart := MeshInstance3D.new()
		dart.mesh = barb_mesh
		dart.position.y = .185
		shot.add_child(dart)
		shots.append(shot)

func _scorpion(a: Sculpt) -> void:
	tail = a.joint(self)
	for i in 11:
		var segment := a.joint(tail)
		a.part(segment,"c06128" if i%2 else "a7491c",0.,0.,0.,.24,.23,.23,a.CUT)
		segments.append(segment)
	var tip := Hazard.STINGER
	barb = a.joint(tail)
	a.part(barb,Hazard.GasBurst.PETROL,0.,0.,0.,.22,.46,.2,a.FLAME,a.LED)
	a.part(barb,Hazard.GasBurst.AQUA,-.038,.02,.061,.056,.32,.053,a.FLAME,a.LED)
	a.part(barb,"e78a26",0.,.16,-.05,.27,.25,.24,a.CUT)
	signal_light.position = Vector3(tip.x,tip.y,.2)
	a.glow(signal_light,"50e8cc",0.,0.,0.,.78,.78,.85)
	a.part(body,"a34516",0.,.28,.2,.76,.53,.58,a.CUT)
	for side in [-1,1]:
		var claw := a.joint(body,side*.29,.31,.36)
		claws.append(claw)
		a.part(claw,"a64719",side*.075,.03,0.,.26,.14,.15,a.CUT).rotation.z = side*.34
		a.part(claw,"ed792c",side*.18,.1,.04,.26,.4,.24,a.PINCER).rotation.z = side*.76
		for i in 2:
			var leg := a.joint(body,side*(.14+i*.12),.22,.13-i*.12)
			legs.append(leg)
			var reach := .14+i*.13
			a.part(leg,"dc6b25",side*reach*.5,.035,0.,reach+.07,.11,.13,a.CUT).rotation.z = side*.24
			a.part(leg,"a4491c",side*(reach+.045),-.073,0.,.11,.31,.12,a.CUT).rotation.z = side*.31

func _sync_scorpion(h: Hazard,t: float) -> void:
	position = Vector3(h.origin.x,h.origin.y,-.32)
	var dive := .49*smoothstep(0.,.25,h.age) if h.phase==Hazard.Phase.BURROW else 0.
	var wobble := h.rock_motion()
	var rise := 1.
	if h.emerging():
		rise = smoothstep(.19,Hazard.TAIL_SEARCH,h.age)
	elif h.phase==Hazard.Phase.FLEE and h.strikes==0:
		rise = smoothstep(0.,.18,h.age)
	var pace := 1. if h.scorpion_moving else 0.
	var airborne := sin(PI*h.jump_time/Hazard.JUMP_DURATION) if h.jump_time>=0. else smoothstep(0.,3.,h.fall_speed)
	if h.hop_time>=0.:
		airborne = sin(PI*h.hop_time/Hazard.HOP_DURATION)
	var shell := h.body_offset()
	var curl := h.curl()
	var dying := h.phase==Hazard.Phase.DYING
	var rolling := h.phase==Hazard.Phase.ROLL
	var tuck := smoothstep(.025,.25,h.age) if dying else curl
	var tremble := curl*sin(h.age*108.)*.058*smoothstep(0.,.12,h.death_ground_time)
	# Roll about the shell centre, keeping the curled body above the floor.
	rotation.z = h.death_roll*curl
	if rolling:
		rotation.z = lerp_angle(h.roll_angle,0.,smoothstep(0.,Hazard.ROLL_OPEN,h.unroll_time))
	var pivot := Vector2(0.,.32)
	var shift := pivot-pivot.rotated(rotation.z)
	position += Vector3(shift.x,shift.y,0.)
	position.x += tremble
	body.rotation.y = h.facing*.42*(1.-curl)
	body.scale = Vector3(1.-.23*curl,1.+.09*curl,1.-.12*curl)
	barb.scale = Vector3.ONE*(1.-.94*curl)
	body.position.x = shell.x
	body.position.y = shell.y-.28+.032*pace*absf(sin(h.stride))
	body.rotation.z = tremble*2.+wobble*1.65+.045*pace*sin(h.stride)+h.recoil*sin(h.recoil*115.)
	for i in legs.size():
		var side := signf(legs[i].position.x)
		var beat := h.stride+(PI if i in [1,2] else 0.)
		legs[i].rotation.z = pace*.46*sin(beat)-side*(.56*(1.-rise+dive)+1.55*tuck+.87*airborne)
		legs[i].position.y = .22+.19*tuck+pace*.085*maxf(0.,cos(beat))
	for i in claws.size():
		var claw := claws[i]
		var side := -1. if i==0 else 1.
		var flick := pace*sin(h.tail_clock*56.+i*PI)
		claw.position.x = side*(.29-.18*tuck)+h.facing*(.08+.055*flick)*(1.-tuck)
		claw.position.y = .31+.07*flick-.1*tuck
		claw.rotation.z = side*(2.25*tuck+.88*airborne+.54*(1.-rise+dive)+.18*sin(t*5.)+.26*h.progress()+.56*flick)
	var snap := h.snap()
	var tip := h.stinger_offset()
	signal_light.position = Vector3(tip.x,tip.y,.2)
	var arch := Vector2(-h.facing*(.84+.15*sin(h.tail_clock*8.-.6)),1.58+.1*sin(h.tail_clock*11.))
	var bend := arch.lerp(Vector2(tip.x*.58,tip.y+.26),snap)
	var start := Vector2(.03+shell.x,.18+body.position.y)
	bend.y -= dive*1.15
	bend.x += wobble
	bend = bend.lerp(Vector2(-h.facing*.62,.8),curl)
	for i in segments.size():
		var v := float(i)/segments.size()
		var xy := start.lerp(bend,v).lerp(bend.lerp(tip,v),v)
		if dying or rolling:
			var angle := -PI*.5-h.facing*TAU*v*.94
			var wrapped := Vector2(0.,.32)+Vector2.from_angle(angle)*.245
			xy = xy.lerp(wrapped,curl if rolling else smoothstep(.04*v,.28+.1*v,h.age))
		segments[i].position = Vector3(xy.x,xy.y,.16+.32*curl)
	barb.position = Vector3(tip.x,tip.y,.24)
	barb.rotation.z = (tip-bend).angle()+PI/2
	signal_light.scale = Vector3.ONE*(1.+.14*sin(35.*t))
