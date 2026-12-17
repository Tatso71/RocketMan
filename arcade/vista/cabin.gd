extends RefCounted

const Facets = preload("res://arcade/vista/facets.gd")
const WARM := Color("ffac14")
const CERAMIC := Color("ffead5")
const IRON := Color("635060")
const METAL := Color("bba397")
const ORANGE := Color("ff680e")
const GLASS := Color("047aaf")
const DARK := Color("332234")
const BULB := Color("fff7a4")
const CYAN := Color("19ffff")
const Map = preload("res://arcade/burrow.gd")
const SHIP := Vector3(Map.SHAFT,0,-2.62)
const HATCH_HEIGHT := 1.78

var lander := Node3D.new()
var gear := Node3D.new()
var hatch: MeshInstance3D
var g := Facets.new()
var _halo := StandardMaterial3D.new()
var _beacon: Node3D
var _host: Node3D


func build(host: Node3D, grounded := true) -> void:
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
	g.finish(lander,"Hull",material)
	lander.add_child(gear)
	_legs()
	g.finish(gear,"Landing gear",material)
	deploy(1. if grounded else 0.)
	_hatch()
	hatch = g.finish(lander,"Hatch",material.duplicate())
	if not grounded:
		return
	# The ladder and its lamp belong to the shaft, independent of the suspension.
	_host = host
	_ladder()
	var rail_material := material.duplicate() as ShaderMaterial
	rail_material.set_shader_parameter("center",SHIP)
	g.finish(host,"Boarding ladder",rail_material)


func passage(open: float, lean: float, squeeze: float) -> void:
	# Sway around the feet, keeping all four pads on the ground.
	lander.basis = Basis(Vector3.RIGHT,Vector3(lean,1.-squeeze,0.),Vector3.BACK)
	hatch.position.y = open*HATCH_HEIGHT
	hatch.material_override.set_shader_parameter("lift",hatch.position.y)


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


func deploy(amount: float) -> void:
	gear.visible = amount>0.
	gear.position.y = .96*(1.-amount)
	gear.scale = Vector3(.69+.31*amount,maxf(.001,amount),1.)


func _shell() -> void:
	var hull := MeshInstance3D.new()
	var globe := SphereMesh.new()
	globe.radius = 1.65
	globe.height = 3.3
	globe.radial_segments = 80
	globe.rings = 44
	hull.mesh = globe
	hull.position.y = 1.78
	hull.material_override = ShaderMaterial.new()
	hull.material_override.shader = preload("res://arcade/vista/sphere.gdshader")
	lander.add_child(hull)
	g.tube(Vector3.UP*3.32,Vector3.UP*3.44,.59,.39,WARM,36)
	_beacon = _glow(Vector3(0,3.44,.14),.41)
	# Recessed airlock extends to deck level, clear of the two lateral engines.
	g.box(0,1.,-.92,1.34,2.,.09,DARK)
	g.box(0,.035,.61,1.32,.07,2.24,IRON)
	for side: float in [-1.,1.]:
		g.box(.593*side,1.,.42,.13,2.,2.56,IRON,.05)
		g.box(.615*side,1.04,1.69,.06,1.42,.07,WARM)
		var port := Vector3(side*1.29,1.73,.98)
		var axis := Vector3(side*.74,0,.67)
		g.tube(port-axis*.13,port+axis*.08,.37,.31,METAL,32)
		g.tube(port+axis*.08,port+axis*.12,.3,.26,DARK,32)
		for j in range(-1,2):
			var led := port+axis*.13+Vector3.UP*j*.1
			var edge := Vector3(.1,0,-side*.11)
			g.tube(led-edge,led+edge,.024,.024,CYAN)
		var base := Vector3(side*.92,.28,0)
		g.tube(base,base+Vector3.UP*.49,.25,.32,IRON,20)
		g.tube(base,base+Vector3.UP*.1,.26,.26,WARM,20)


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


func _hatch() -> void:
	g.box(0,.96,1.69,1.19,1.92,.17,DARK,.08)
	g.box(0,.96,1.77,1.04,1.8,.14,METAL,.069)
	for y in [.42,1.48]:
		g.box(-.52,y,1.85,.21,.17,.13,IRON,.045)
	g.box(.4,.79,1.86,.11,.34,.11,DARK)
	g.box(.36,.79,1.94,.18,.09,.07,WARM)
	var p := Vector3(0,1.28,1.84)
	g.tube(p,p+Vector3.BACK*.06,.39,.39,DARK,40)
	g.tube(p+Vector3.BACK*.06,p+Vector3.BACK*.11,.37,.34,WARM,40)
	g.orb(p+Vector3.BACK*.1,Vector3(.289,.289,.085),GLASS,28)
	g.orb(p+Vector3(-.097,.12,.18),Vector3(.088,.046,.017),CYAN)
	for i in range(-1,2):
		g.box(i*.13,.37,1.85,.072,.036,.03,CYAN,.01)


func _ladder() -> void:
	g.origin = Vector3(Map.SHAFT,0,-0.85)
	for s in [-1,1]:
		g.tube(Vector3(s*0.354,-4.0,0),Vector3(s*0.354,0.211,0),0.046,0.046,WARM)
		for j in 5:
			g.box(0.357*s,-j*0.982,0.02,0.126,0.125,0.118,IRON)
	for i in 13:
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
