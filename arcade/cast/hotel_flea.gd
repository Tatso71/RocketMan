extends Node3D
const Flea = preload("res://arcade/hotel_flea.gd")
const State = Flea.State
const Sculpt = preload("res://arcade/cast/sculpt.gd")
const SHELL = preload("res://arcade/cast/flea_shell.gdshader")
const CHITIN = preload("res://arcade/cast/flea_chitin.gdshader")
const WING = preload("res://arcade/cast/flea_wing.gdshader")
var legs: Array[Node3D] = []
var caps: Array[Node3D] = []
var wings: Array[Node3D] = []
var paints: Array[ShaderMaterial] = []
var surfaces: Array[ShaderMaterial] = []
var rig := Node3D.new()

func setup(a: Sculpt,f: Flea) -> void:
	add_child(rig)
	var body := a.joint(rig,0.,-.018)
	body.scale.y = .75
	var membrane := ShaderMaterial.new()
	membrane.shader = WING
	a.part(body,"30132b",-.024,-.048,0,.39,.148,.31,Sculpt.OVAL,.1)
	a.part(body,"381735",.134,-.012,0,.187,.178,.238)
	var leg_paint := ShaderMaterial.new()
	leg_paint.shader = CHITIN
	leg_paint.set_shader_parameter("leg",true)
	var spike := CylinderMesh.new()
	spike.top_radius = .023
	spike.bottom_radius = 0.
	spike.height = .113
	spike.radial_segments = 8
	for side in [-1,1]:
		for i in 3:
			var leg := a.joint(rig,-.129+i*.112,-.071,side*.115)
			var tip := a.part(leg,"643348",0.,-.056,0.,1.,1.,1.)
			tip.mesh = spike
			tip.material_override = leg_paint
			legs.append(leg)
		var joint := a.joint(rig,.103,-.00675,0.)
		joint.scale.y = .75
		caps.append(joint)
		var cap := a.part(joint,"ff2712",-.151,-.047,0.,.397,.394,.364)
		var paint := ShaderMaterial.new()
		paint.shader = SHELL
		var c := Color(Flea.COLORS[f.color])
		paint.set_shader_parameter("ink",Vector3(c.r,c.g,c.b))
		paint.set_shader_parameter("side",float(side))
		paint.set_shader_parameter("common",f.color==0)
		cap.material_override = paint
		paints.append(paint)
		var hinge := a.joint(rig,.057,.006,side*.08)
		wings.append(hinge)
		var wing := a.part(hinge,"ffe5ad",-.195,0.,0.,.39,.021,.153)
		wing.material_override = membrane
	a.group_parts(body,"hotel_flea")
	var chitin := ShaderMaterial.new()
	chitin.shader = CHITIN
	surfaces.assign([chitin,leg_paint,membrane])
	body.get_child(0).material_override = chitin
	sync(f,0.)

func sync(f: Flea,t: float) -> void:
	var walking := f.state==State.WALK
	var flight := f.state in [State.APPROACH,State.FLY,State.RETURN,State.ROAM,State.FLUSH]
	var dorsal := 1.-f.depth
	# Depth already follows the eased flight, including the return to cover.
	for surface in surfaces:
		surface.set_shader_parameter("depth",f.depth)
	var dir := f.heading
	var up := f.normal if walking or f.state in [State.READY,State.RETURN] else Vector2.ZERO
	if up==Vector2.ZERO:
		up = Vector2.DOWN
	var facing := -1. if dir.dot(Vector2(up.y,-up.x))<0. else 1.
	var angle := lerp_angle(up.angle()-PI*.5,dir.angle()-(PI if facing<0. else 0.),dorsal)
	if walking and f.depth==0.:
		angle += deg_to_rad(3.)*sin(f.stride)*smoothstep(0.,.12,f.age)
	var squash := .29*smoothstep(0.,.16,f.age) if f.state==State.READY else 0.
	var roll := lerpf(.17,PI*.5,dorsal)
	position = Vector3(f.center.x,f.center.y,lerpf(-1.22,.16,f.depth))
	if f.depth==1. and (walking or f.state==State.READY):
		# Tuck the toes under the irregular rim along the local ground normal.
		position -= Vector3(up.x,up.y,0.)*.048
		position.z = -.36
	basis = Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,roll)
	rig.basis = Basis.from_scale(Vector3(facing*(1.+squash*.38),1.-squash,1.)*f.plane_scale())
	var bob := .0105*absf(sin(f.stride)) if walking and f.depth==1. else 0.
	rig.position.y = -.14*squash+bob
	for i in 6:
		var beat := f.stride+i*PI
		var step := sin(beat) if walking else 0.
		legs[i].rotation.x = (1. if i<3 else -1.)*(.72+.21*maxf(0.,step) if walking else 1.15)
		legs[i].rotation.z = (i%3-1)*.39+(.37*cos(beat) if walking else -.29)
		legs[i].position.y = -.071-bob+.021*maxf(0.,step)
	var open := smoothstep(0.,.1,f.age) if flight else 0.
	if f.state in [State.RETURN,State.APPROACH]:
		open *= 1.-smoothstep(.21,Flea.SHIFT,f.age)
	if f.state==State.ROAM:
		open *= 1.-smoothstep(f.travel_time-.16,f.travel_time,f.age)
	var wake := smoothstep(0.,.26,f.alert)*(.78+.22*sin(t*18.))
	if f.state==State.FLUSH and f.counter:
		var warning := f.age-Flea.SHIFT-f.delay
		wake = .15 if warning<0. else .62-.38*cos(TAU*warning*3./Flea.WARNING)
	for i in 2:
		var side := 2.*i-1.
		caps[i].rotation.z = -open*.86
		caps[i].rotation.y = open*side*.66
		wings[i].visible = open>.05
		wings[i].rotation.y = side*open*.83
		wings[i].rotation.z = -open*(.25+.64*sin(t*76.+i*.75))
		paints[i].set_shader_parameter("wake",wake)
		paints[i].set_shader_parameter("depth",f.depth)
