extends Node3D
const Seed = preload("res://arcade/saltabaccello.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")
var ball: Node3D
var pulse: Node3D
var coat: ShaderMaterial
var body: Node3D
var shell: Node3D
var core: Node3D
var hooks: Array[Node3D] = []
var lights: Array[Node3D] = []


func build(a: Sculpt) -> void:
	body = a.joint(self)
	shell = a.joint(self,0,.37)
	core = a.joint(self,0,.39)
	a.part(core,"ffed36",0,0,0,.78,.19,.61,a.OVAL,a.LED)
	a.glow(core,"ffad00",0,0,.32,1.15,.42,.55)
	a.part(body,"552510",0,.276,0,.84,.29,.62)
	a.part(body,"ec590c",0,.33,0,.92,.16,.68)
	# A broad rim under a curved orange cap, with raised seeds on the near side.
	var dome := a.part(shell,"f46108",0,0,0,.94,.79,.7)
	var cap := SphereMesh.new()
	cap.is_hemisphere = true
	cap.height = .5
	cap.radial_segments = 24
	cap.rings = 10
	dome.mesh = cap
	ball = a.joint(self,0,Seed.RADIUS)
	var diameter := Seed.RADIUS*2.
	var sphere := a.part(ball,"f46108",0,0,0,diameter,diameter,diameter)
	var orb := SphereMesh.new()
	orb.radius = .5
	orb.height = 1.
	sphere.mesh = orb
	coat = sphere.material_override.duplicate()
	sphere.material_override = coat
	for i in 7:
		var theta := TAU*i/7.
		var seed := a.part(ball,"ffeb47",.30*cos(theta),.30*sin(theta),.29,.127,.067,.067)
		seed.rotation.z = theta+PI*.5
	a.part(ball,"ffeb47",.055,.065,.406,.148,.082,.056)
	pulse = a.joint(self,0,Seed.RADIUS,.44)
	a.glow(pulse,"ffdf12",0,0,0,1.55,1.55,.72)
	a.part(shell,"ff8d13",0,.018,0,.96,.095,.72)
	for pt: Vector3 in [Vector3(-.31,.19,.2),Vector3(-.12,.33,.15),Vector3(.04,.21,.3),Vector3(.21,.29,.17),Vector3(.33,.145,.218)]:
		var dot := a.joint(shell,pt.x,pt.y,pt.z)
		dot.rotation.z = -.95*pt.x
		a.part(dot,"ffdd25",0,0,0,.152,.081,.109,a.OVAL,.91)
		var light := a.joint(dot)
		a.glow(light,"fff846",0,0,.06,.36,.33,.98)
		lights.append(light)
	var claw := _hook_mesh()
	for i in 4:
		var side := -1. if i%2==0 else 1.
		var leg := a.joint(self,side*(.29 if i<2 else .19),.24,.23 if i<2 else -.23)
		hooks.append(leg)
		var talon := a.part(leg,"f57211",0,0,0,side,1.,1.)
		talon.mesh = claw

# Curved, tapering cross-sections form a single pointed claw per limb.
func _hook_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var u := i/12.
		var center := Vector3(.26*sin(u*2.18),.035-.275*u*u,0)
		var tangent := Vector3(.567*cos(u*2.18),-.55*u,0).normalized()
		var normal := Vector3(-tangent.y,tangent.x,0)
		var radius := .127*(1.-pow(u,1.65))
		for j in 12:
			var theta := TAU*j/12.
			surface.add_vertex(center+radius*(normal*cos(theta)+Vector3.BACK*sin(theta)))
			if i>0:
				var k := (i-1)*12+j
				var n := (i-1)*12+(j+1)%12
				for index in [k,k+12,n,n,k+12,n+12]:
					surface.add_index(index)
	surface.generate_normals()
	return surface.commit()

func sync(p: Seed,t: float) -> void:
	var opening := p.opening()
	var air := p.state==Seed.State.STRIKE
	var charge := smoothstep(.08,.25,p.age) if air else 0.
	var stretch := sin(PI*p.age/Seed.AIR_TIME) if air else 0.
	var landing := sin(PI*minf(1.,p.age/.19)) if p.state==Seed.State.LAND else 0.
	var settle := 0.
	if p.state==Seed.State.LAND and p.hesitation>0.:
		var u := clampf((p.age-.19)/(Seed.LAND_TIME+p.hesitation-.19),0.,1.)
		settle = sin(PI*u)*sin(PI*u)
	var squash := .058*settle-.13*stretch*opening+.23*landing
	scale = Vector3(1.+squash*.36,1.-squash,1.)
	body.visible = opening>0.
	body.scale = Vector3.ONE*maxf(.001,opening)
	core.visible = p.exposed()
	for hook in hooks:
		hook.visible = opening>0.
	shell.visible = opening>0.
	ball.visible = opening<1.
	pulse.visible = ball.visible and p.state!=Seed.State.HIDDEN
	if ball.visible:
		var sink := p.sink()
		ball.scale = Vector3(1.-.15*sink,1.-.22*sink,1.-.15*sink)*(1.-.6*opening)
		ball.position.y = Seed.RADIUS-.24*sink
		ball.position.x = p.dig_offset()
		ball.rotation.z = p.angle-ball.position.x/Seed.RADIUS
		var intensity := pow(.5-.5*cos(p.age*25.),2.) if pulse.visible else 0.
		coat.set_shader_parameter("tint",Vector3(.97,.32,.018).lerp(Vector3(1.,.94,.075),intensity))
		pulse.scale = Vector3.ONE*(.36+.7*intensity)*(1.-opening)
	if opening<=0.:
		return
	shell.position.y = lerpf(.40,.47,opening) if air else (.47 if core.visible else .37)
	shell.rotation.z = -.17*p.direction if core.visible else 0.
	for i in hooks.size():
		var side := -1. if i%2==0 else 1.
		var leg := hooks[i]
		leg.rotation.z = side*(.17*settle+.52*(1.-opening)+.22*landing)+stretch*(side*.84-.31*p.direction)
		leg.position.y = .24+.053*stretch
		leg.scale = Vector3(1.,1.+stretch*.29,1.)*opening
	for i in lights.size():
		lights[i].visible = charge>.05+i*.17 or p.flash>0.
