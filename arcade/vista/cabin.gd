extends RefCounted

const Facets = preload("res://arcade/vista/facets.gd")
const WARM := Color("ffac14")
const CERAMIC := Color("ffead5")
const IRON := Color("635060")
const METAL := Color("bba397")
const ORANGE := Color("ff680e")
const DARK := Color("332234")
const BULB := Color("fff7a4")
const CYAN := Color("19ffff")
const Map = preload("res://arcade/burrow.gd")
const SHIP := Vector3(Map.SHAFT,0,-2.62)
const HATCH_HEIGHT := 1.78
const HULL_RADIUS := 1.65
const HULL_CENTER := 1.65
const PORTHOLE_ORIGIN := Vector3(0.,1.28,1.84)

var lander := Node3D.new()
var gear := Node3D.new()
var hatch: MeshInstance3D
var porthole: MeshInstance3D
var g := Facets.new()
var _halo := StandardMaterial3D.new()
var _beacon: Node3D
var _host: Node3D
var _shell_material: ShaderMaterial
var _fittings_material: ShaderMaterial


func build(host: Node3D, grounded := true, training := false, side_access := false) -> void:
	lander.name = "Single deck lander"
	lander.position = SHIP
	host.add_child(lander)
	_host = lander
	_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var radial := GradientTexture2D.new()
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5,0.5)
	radial.fill_to = Vector2(1.0,0.5)
	radial.gradient = Gradient.new()
	radial.gradient.offsets = PackedFloat32Array([0.0,0.19,0.47,1.0])
	radial.gradient.colors = PackedColorArray([
		Color("ffd44def"),Color("ff911887"),Color("ec670a3b"),Color("c6370000")])
	_halo.albedo_texture = radial
	_shell()

	var material := ShaderMaterial.new()
	material.shader = preload("res://arcade/vista/cabin.gdshader")
	_fittings_material = material
	g.finish(lander,"Hull",material)
	lander.add_child(gear)
	_legs()
	g.finish(gear,"Landing gear",material)
	deploy(1. if grounded else 0.)
	_hatch()
	hatch = g.finish(lander,"Hatch",material.duplicate())
	_build_porthole()
	if not grounded or side_access:
		return
	# The ladder and its lamp belong to the shaft, independent of the suspension.
	_host = host
	_ladder(7 if training else 4)
	var rail_material := material.duplicate() as ShaderMaterial
	rail_material.set_shader_parameter("center",SHIP)
	g.finish(host,"Boarding ladder",rail_material)


func set_space_light(key: Vector3,portal: float,planet: float) -> void:
	for material: ShaderMaterial in [_shell_material,_fittings_material,hatch.material_override,porthole.material_override]:
		material.set_shader_parameter("cinematic_light",true)
		material.set_shader_parameter("cinematic_sun",key)
		material.set_shader_parameter("portal_fill",portal)
		material.set_shader_parameter("planet_fill",planet)

func passage(open: float, lean: float, squeeze: float) -> void:
	# Sway around the feet, keeping all four pads on the ground.
	lander.basis = Basis(Vector3.RIGHT,Vector3(lean,1.-squeeze,0.),Vector3.BACK)
	hatch.position.y = open*HATCH_HEIGHT
	hatch.material_override.set_shader_parameter("lift",hatch.position.y)
	porthole.material_override.set_shader_parameter("lift",hatch.position.y)


func animate(t: float) -> void:
	_beacon.scale = Vector3.ONE*(0.6+0.65*pow(maxf(0.0,cos(t*3.0)),4))


func _glow(p: Vector3,size: float) -> MeshInstance3D:
	var sprite := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*size
	sprite.mesh = quad
	sprite.material_override = _halo
	sprite.position = p if _host==lander else SHIP+p
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_host.add_child(sprite)
	return sprite


func deploy(amount: float, suspension_travel := 0.) -> void:
	gear.visible = amount>0.
	gear.position.y = .96*(1.-amount)-suspension_travel
	gear.scale = Vector3(.69+.31*amount,maxf(.001,amount)+suspension_travel/1.13,1.)


func _shell() -> void:
	var hull := MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = HULL_RADIUS
	globe.height = 2.*HULL_RADIUS
	globe.radial_segments = 80
	globe.rings = 44
	hull.mesh = globe
	hull.position.y = HULL_CENTER
	_shell_material = ShaderMaterial.new()
	_shell_material.shader = preload("res://arcade/vista/sphere.gdshader")
	hull.material_override = _shell_material
	hull.material_override.set_shader_parameter("hatch_top",1.92-HULL_CENTER)
	lander.add_child(hull)
	var crown := HULL_CENTER+HULL_RADIUS
	g.tube(Vector3.UP*(crown-.11),Vector3.UP*(crown+.01),.59,.39,WARM,36)
	g.tube(Vector3.UP*(crown-.013),Vector3.UP*(crown+.018),.38,.35,IRON,36)
	g.tube(Vector3.UP*(crown+.018),Vector3.UP*(crown+.05),.27,.23,METAL,32)
	for i in 12:
		var angle := TAU*i/12.
		var fastener := Vector3(.412*cos(angle),crown+.007,.412*sin(angle))
		g.tube(fastener,fastener+Vector3.UP*.021,.028,.022,IRON,6)
	_beacon = _glow(Vector3(0,crown+.05,.14),.41)
	_service_modules()
	_attitude_jets()
	# Recessed airlock extends to deck level, clear of the two lateral engines.
	g.box(0,1.,-.92,1.34,2.,.09,DARK)
	# The pressure cabin has an internal floor. The landing deck is the outside step.
	g.box(0,.016,-.36,1.12,.032,1.23,IRON)
	for side: float in [-1.,1.]:
		var jamb_start := g.points.size()
		g.box(.593*side,1.,.39,.13,2.,2.68,IRON,.05)
		g.box(.608*side,1.06,1.74,.045,1.55,.052,WARM)
		_curve_portal(jamb_start)
		var port := Vector3(side*1.29,HULL_CENTER-.05,.98)
		var axis := Vector3(side*.74,0,.67)
		g.tube(port-axis*.13,port+axis*.08,.37,.31,METAL,32)
		g.tube(port+axis*.08,port+axis*.12,.3,.26,DARK,32)
		var tangent := Vector3(.67,0,-side*.74)
		for j in 6:
			var angle := TAU*j/6.
			var bolt := port+axis*.11+.281*(cos(angle)*tangent+sin(angle)*Vector3.UP)
			g.tube(bolt,bolt+axis*.027,.028,.021,CERAMIC,6)
		for j in range(-1,2):
			var led := port+axis*.13+Vector3.UP*j*.1
			var edge := Vector3(.1,0,-side*.11)
			g.tube(led-edge,led+edge,.024,.024,CYAN)
		var base := Vector3(side*.92,.28,0)
		g.tube(base,base+Vector3.UP*.49,.25,.32,IRON,20)
		g.tube(base,base+Vector3.UP*.1,.26,.26,WARM,20)


func _attitude_jets() -> void:
	for side: float in [-1.,1.]:
		var axis := Vector3(.51*side,.52,.685).normalized()
		var right := Vector3.UP.cross(axis).normalized()
		var up := axis.cross(right)
		var center := Vector3(0,HULL_CENTER,0)+axis*(HULL_RADIUS-.009)
		g.tube(center-axis*.038,center+axis*.018,.245,.224,IRON,28)
		g.tube(center+axis*.018,center+axis*.048,.222,.193,METAL,28)
		g.tube(center+axis*.048,center+axis*.058,.186,.181,DARK,28)
		for i in 3:
			var angle := (float(i)+.25)*TAU/3.
			var nozzle := center+axis*.057+.098*(cos(angle)*right+sin(angle)*up)
			g.tube(nozzle,nozzle+axis*.033,.057,.048,WARM,12)
			g.tube(nozzle+axis*.033,nozzle+axis*.039,.035,.032,DARK,12)
		var navigation := center-up*.205+axis*.032
		g.orb(navigation,Vector3.ONE*.030,CYAN if side==1. else Color("ff6953"))

func _service_modules() -> void:
	for side: float in [-1.,1.]:
		var normal := Vector3(side*.73,-.17,-.66).normalized()
		var tangent := normal.cross(Vector3.UP).normalized()
		var up := tangent.cross(normal)
		var center := Vector3(0,HULL_CENTER,0)+normal*(HULL_RADIUS-.02)
		g.tube(center-normal*.12,center+normal*.072,.35,.3,IRON,32)
		g.tube(center+normal*.072,center+normal*.10,.285,.255,METAL,32)
		g.tube(center+normal*.10,center+normal*.113,.244,.24,DARK,32)
		for slat in range(-2,3):
			var bar := center+normal*.124+up*(slat*.072)
			var extent := .205-absf(slat)*.021
			g.tube(bar-tangent*extent,bar+tangent*extent,.021,.021,METAL,6)
		for i in 4:
			var angle := TAU*(i+.5)/4.
			var bolt := center+normal*.113+.267*(cos(angle)*tangent+sin(angle)*up)
			g.tube(bolt,bolt+normal*.025,.026,.021,CERAMIC,6)
		var socket := Vector3(side*.92,.28,0.)
		g.tube(socket-Vector3.UP*.021,socket+Vector3.UP*.041,.201,.217,DARK,32)
		g.tube(socket-Vector3.UP*.036,socket-Vector3.UP*.021,.147,.165,DARK,24)

func _legs() -> void:
	for side: float in [-1.,1.]:
		for z: float in [-.53,.53]:
			var knee := Vector3(1.52*side,.66,z)
			var foot := Vector3(1.81*side,0,z)
			g.tube(Vector3(1.05*side,1.13,z),knee,.17,.13,IRON)
			g.tube(knee,foot+Vector3.UP*.12,.095,.085,CERAMIC)
			g.tube(knee-Vector3.BACK*.14,knee+Vector3.BACK*.14,.16,.16,WARM,18)
			g.tube(foot,foot+Vector3.UP*.07,.31,.31,DARK,20)
			g.tube(foot+Vector3.UP*.07,foot+Vector3.UP*.19,.31,.21,ORANGE,20)


func _curve_portal(first: int) -> void:
	var flat := g.points.slice(first)
	var colors := g.colors.slice(first)
	g.points.resize(first)
	g.colors.resize(first)
	for i in range(0,flat.size(),3):
		_curve_triangle(flat[i],flat[i+1],flat[i+2],colors[i])

func _curve_triangle(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	if maxf(a.y,maxf(b.y,c.y))-minf(a.y,minf(b.y,c.y))>.13:
		var ab := (a+b)*.5
		var bc := (b+c)*.5
		var ca := (c+a)*.5
		_curve_triangle(a,ab,ca,color)
		_curve_triangle(ab,b,bc,color)
		_curve_triangle(ca,bc,c,color)
		_curve_triangle(ab,bc,ca,color)
		return
	for p: Vector3 in [a,b,c]:
		var height := p.y-HULL_CENTER
		var surface := sqrt(maxf(.02,HULL_RADIUS*HULL_RADIUS-height*height-p.x*p.x))
		# Preserve the interior edge and wrap the front trim onto the shell.
		p.z -= (1.69-surface)*smoothstep(-.7,1.63,p.z)
		g.points.append(p)
		g.colors.append(color)

func _hatch() -> void:
	var hatch_start := g.points.size()
	g.box(0,.96,1.69,1.19,1.92,.17,DARK,.08)
	g.box(0,.96,1.77,1.04,1.8,.14,METAL,.069)
	for side: float in [-1.,1.]:
		g.box(.46*side,.96,1.851,.039,1.44,.027,IRON,.008)
		for y in [.22,.50,1.53,1.72]:
			var bolt := Vector3(.41*side,y,1.848)
			g.tube(bolt,bolt+Vector3.BACK*.024,.027,.02,CERAMIC,6)
	for y in [.42,1.48]:
		g.box(-.52,y,1.85,.21,.17,.13,IRON,.045)
	g.box(.4,.79,1.86,.11,.34,.11,DARK)
	g.box(.36,.79,1.94,.18,.09,.07,WARM)
	g.box(-.055,.66,1.856,.42,.204,.044,IRON,.042)
	g.box(-.055,.66,1.882,.345,.141,.029,CERAMIC,.022)
	for vent in range(-1,2):
		g.box(-.055+.094*vent,.66,1.899,.027,.077,.009,DARK,.004)
	for side: float in [-1.,1.]:
		g.box(.355*side,.16,1.826,.14,.039,.018,WARM,.006)
	var p := PORTHOLE_ORIGIN
	g.tube(p,p+Vector3.BACK*.06,.39,.39,DARK,40)
	g.tube(p+Vector3.BACK*.06,p+Vector3.BACK*.11,.37,.34,WARM,40)
	for j in 8:
		var angle := TAU*j/8.
		var bolt := p + Vector3(.326*cos(angle),.326*sin(angle),.112)
		g.tube(bolt,bolt+Vector3.BACK*.024,.022,.018,IRON,6)
	for i in range(-1,2):
		g.box(i*.13,.37,1.85,.072,.036,.03,CYAN,.01)
	_curve_portal(hatch_start)


func _build_porthole() -> void:
	var lens := SphereMesh.new()
	lens.radius = .31
	lens.height = .62
	lens.radial_segments = 120
	lens.rings = 64
	porthole = MeshInstance3D.new()
	porthole.name = "Curved porthole"
	porthole.mesh = lens
	porthole.position = PORTHOLE_ORIGIN+Vector3.BACK*.128
	var material := ShaderMaterial.new()
	material.shader = preload("res://arcade/vista/porthole.gdshader")
	material.set_shader_parameter("glass_center",porthole.position)
	material.set_shader_parameter("hull_radius",HULL_RADIUS)
	material.set_shader_parameter("hull_center",HULL_CENTER)
	porthole.material_override = material
	porthole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hatch.add_child(porthole)

func _ladder(depth: int) -> void:
	g.origin = Vector3(Map.SHAFT,0,-0.85)
	for s in [-1,1]:
		g.tube(Vector3(s*0.354,-float(depth),0),Vector3(s*0.354,0.211,0),0.046,0.046,WARM)
		for j in depth+1:
			g.box(0.357*s,-j*0.982,0.02,0.126,0.125,0.118,IRON)
	for i in depth*3+1:
		var y := (.5-i)*Map.RUNG
		g.tube(Vector3(-0.364,y,0.023),Vector3(0.364,y,0.023),0.035,0.035,WARM)
	# Caged lamp attached to the rail, clear of the actual climbing path.
	g.box(0.492,-1.19,-0.06,0.361,0.052,0.09,IRON)
	g.box(0.642,-1.26,-0.06,0.035,0.145,0.058,IRON)
	g.tube(Vector3(0.642,-1.352,-0.062),Vector3(0.642,-1.265,-0.062),0.134,0.061,METAL)
	g.tube(Vector3(0.642,-1.57,-0.062),Vector3(0.642,-1.54,-0.062),0.072,0.106,METAL)
	g.shade = 0.0
	g.tube(Vector3(0.642,-1.54,-0.062),Vector3(0.642,-1.352,-0.062),0.082,0.092,BULB)
	g.shade = 1.0
	for x in [0.554,0.73]:
		g.box(x,-1.447,0.011,0.026,0.19,0.05,IRON)
	_glow(Vector3(0.642,-1.447,1.93),1.81)

static func attach_plumes(lander_node: Node3D) -> Array[MeshInstance3D]:
	var jets: Array[MeshInstance3D] = []
	for side in [-1.,1.]:
		var nozzle := Node3D.new()
		nozzle.position = Vector3(side*.92,.28,0.)
		lander_node.add_child(nozzle)
		var material := ShaderMaterial.new()
		material.shader = preload("res://arcade/story/ascent_plume.gdshader")
		material.set_shader_parameter("phase",side*1.7)
		for angle in [0.,PI*.5]:
			var plume := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(.76,1.)
			quad.center_offset = Vector3.DOWN*.5
			plume.mesh = quad
			plume.rotation.y = angle
			plume.material_override = material
			nozzle.add_child(plume)
			jets.append(plume)
	return jets
