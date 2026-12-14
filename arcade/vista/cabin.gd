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
var hatch: MeshInstance3D
var g := Facets.new()
var _halo := StandardMaterial3D.new()
var _beacon: Node3D
var _host: Node3D


func build(host: Node3D) -> void:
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
	_fittings()
	_cockpit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://arcade/vista/cabin.gdshader")
	g.finish(lander,"Hull",material)
	_hatch()
	hatch = g.finish(lander,"Hatch",material.duplicate())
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


func _shell() -> void:
	# Front cross-section of the pressure hull, with a curved lintel.
	var shape := [Vector3(1.39,0.12,1.19),Vector3(1.61,0.29,1.24),
		Vector3(1.79,0.85,1.24),Vector3(1.79,0.91,1.24),
		Vector3(1.82,1.35,1.24),Vector3(1.81,1.39,1.24),
		Vector3(1.76,1.87,1.24),Vector3(1.63,2.13,1.24),
		Vector3(1.49,2.34,1.16),Vector3(1.36,2.44,1.03),Vector3(1.24,2.48,0.89)]
	var previous := PackedVector3Array()
	for i in shape.size():
		var row := PackedVector3Array()
		var slice: Vector3 = shape[i]
		var start := asin(slice.z/slice.x)
		var finish := PI-start
		for j in 17:
			var angle := lerpf(start,finish,j/16.0)
			row.append(Vector3(sin(angle)*slice.x,slice.y,cos(angle)*slice.x*0.79))
			if i==0 or j==0:
				continue
			var tint := CERAMIC
			if i in [3,5]:
				tint = METAL
			elif i==1:
				tint = ORANGE
			elif j==1:
				tint = WARM
			elif j==2:
				tint = CERAMIC*0.88
			for mirror in [-1,1]:
				var s := Vector3(mirror,1,1)
				g.face(s*previous[j-1],s*previous[j],s*row[j],s*row[j-1],tint)
				if j==1:
					g.face(s*previous[0],s*row[0],s*Vector3(slice.z,slice.y,-0.5),
						s*Vector3(previous[0].x,previous[0].y,-0.5),Color("92523a"))
		previous = row
	g.tube(Vector3.UP*2.44,Vector3.UP*2.5,1.29,1.31,IRON,16)
	g.tube(Vector3.UP*2.50,Vector3.UP*2.91,1.31,0.93,ORANGE,16)
	g.tube(Vector3.UP*2.91,Vector3.UP*2.96,0.93,0.90,Color("d94913"),16)
	g.tube(Vector3.UP*2.96,Vector3.UP*3.41,0.90,0.17,WARM,16)
	g.tube(Vector3.UP*3.41,Vector3.UP*3.47,0.18,0.1,IRON)
	g.orb(Vector3.UP*3.5,Vector3.ONE*0.087,BULB)
	_beacon = _glow(Vector3(0,3.5,0.24),0.73)


func _fittings() -> void:
	for side: float in [-1.0,1.0]:
		var p := Vector3(side*2.04,0,-0.24)
		g.tube(p+Vector3.UP*0.23,p+Vector3.UP*0.51,0.24,0.16,IRON)
		g.tube(p+Vector3.UP*0.45,p+Vector3.UP*0.58,0.37,0.37,ORANGE)
		g.tube(p+Vector3.UP*0.58,p+Vector3.UP*1.48,0.37,0.29,CERAMIC)
		g.tube(p+Vector3.UP*1.48,p+Vector3.UP*1.71,0.29,0.18,CERAMIC)
		g.tube(p+Vector3.UP*1.71,p+Vector3.UP*1.93,0.18,0.013,ORANGE)
		g.box(p.x*1.022,1.04,0.13,0.205,0.63,0.14,IRON,0.069)
		g.shade = 0.0
		g.box(p.x*1.022,1.04,0.21,0.107,0.517,0.02,CYAN)
		for i in 4:
			g.box(p.x*1.022,0.87+0.113*i,0.23,0.08,0.026,0.015,Color.WHITE)
		g.shade = 1.0
		# Independent rear and forward landing struts.
		for k in 2:
			var a := Vector3((1.52+k*0.57)*side,0.70-k*0.17,0.86-k*1.54)
			var b := Vector3((1.84+k*0.60)*side,0.05,a.z+0.11)
			g.tube(a-Vector3.BACK*0.29,a+Vector3.BACK*0.05,0.23,0.235,IRON)
			g.tube(a,a+Vector3.BACK*0.08,0.166,0.166,DARK)
			g.tube(a+Vector3.BACK*0.12,b,0.118,0.084,WARM)
			g.box(b.x,0.06,b.z,0.39,0.135,0.34,IRON,0.058)
			g.box(b.x,0.111,b.z+0.025,0.306,0.063,0.35,METAL)
		var port := Vector3(1.514*side,1.79,0.70)
		g.orb(port,Vector3(0.273,0.43,0.21),IRON)
		g.orb(port+Vector3.BACK*0.12,Vector3(0.262,0.406,0.215),WARM)
		g.orb(port+Vector3.BACK*0.20,Vector3(0.191,0.328,0.187),GLASS,14)
		g.orb(port+Vector3(0.052,0.115,0.36),Vector3(0.039,0.097,0.024),Color("bdffff"))
		for i in 7:
			var y := 0.34+i*0.31
			var z := 1.10-0.18*pow(y-1.28,2)
			g.orb(Vector3(1.306*side,y,z+0.029),Vector3.ONE*0.029,IRON,6)
	# One continuous pressure bulkhead and a single sill over the shaft.
	g.box(0,1.30,-1.34,2.52,2.36,.12,Color("60332f"))
	for i in range(-3,4):
		var above := absi(i)<=1
		g.box(i*.36,2.23 if above else 1.30,-.49,.348,.40 if above else 2.26,.06,Color("985140"))
	g.box(0,.098,.49,2.58,.152,1.22,METAL)
	g.box(0,.173,1.11,2.56,.034,.07,Color("ffcc80"))
	g.box(0,.036,1.09,2.52,.045,.07,IRON)
	for i in range(-4,5):
		g.box(i*.28,.1,1.115,.035,.035,.015,IRON)


func _lamp(x: float,y: float) -> void:
	g.box(x,y+0.124,0.01,0.049,0.22,0.06,DARK)
	g.tube(Vector3(x,y+0.015,0.08),Vector3(x,y+0.133,0.08),0.123,0.068,WARM)
	g.shade = 0.0
	g.orb(Vector3(x,y,0.09),Vector3(0.089,0.083,0.078),BULB)
	g.shade = 1.0
	_glow(Vector3(x,y,0.985),1.27)


func _cockpit() -> void:
	# Leave the centre of the deck open for the 1.30 m astronaut.
	for side in [-1,1]:
		_lamp(.90*side,2.16)
	var hatch_y := .18 + HATCH_HEIGHT*.5
	# Recessed airlock. Leave room behind the shutter for the entire suit.
	g.box(0,hatch_y,-1.23,1.10,HATCH_HEIGHT,.08,Color("123459"))
	for side in [-1,1]:
		g.box(.554*side,hatch_y,-.37,.112,HATCH_HEIGHT+.19,.14,DARK)
		g.box(.53*side,hatch_y,-.23,.063,HATCH_HEIGHT+.09,.19,METAL)
		g.box(0,hatch_y+.935*side,-.37,1.18,.096,.14,DARK)
		g.box(0,hatch_y+.912*side,-.23,1.11,.046,.19,METAL)
		g.box(.428*side,hatch_y,-1.15,.095,1.76,.04,GLASS)
		g.shade = 0.
		g.box(.412*side,hatch_y,-1.10,.035,1.59,.04,CYAN)
		g.shade = 1.
	g.box(0,.248,-1.12,.84,.13,.06,GLASS)
	g.shade = 0.
	g.box(0,1.865,-1.12,.62,.045,.02,BULB)
	for i in 3:
		g.box((i-1)*.142,2.19,-.32,.095,.044,.08,CYAN if i==1 else WARM)
	g.shade = 1.
	# Padded seat, left of the circular window.
	g.box(-.91,.427,.08,.19,.52,.45,IRON)
	g.box(-.91,.216,.13,.54,.105,.52,DARK)
	g.box(-.92,1.073,.022,.55,1.04,.37,Color("d74818"),.128)
	g.box(-.92,1.46,.186,.47,.29,.21,ORANGE,.08)
	g.box(-.92,.687,.39,.59,.22,.59,ORANGE,.09)
	for x in [-1.176,-.67]:
		g.box(x,.80,.36,.104,.38,.49,Color("b53816"),.03)
		g.box(x,.972,.37,.132,.093,.55,WARM,.035)
	# Flight computer opposite the seat, at eye height.
	g.box(.921,.546,.118,.52,.746,.62,IRON,.09)
	g.box(.902,.936,.268,.66,.122,.79,METAL,.049)
	for i in 3:
		g.box(.909,.374+i*.141,.432,.343,.066,.023,DARK)
	g.box(.867,1.382,.05,.704,.731,.31,DARK,.083)
	g.box(.867,1.383,.215,.593,.59,.055,GLASS)
	g.shade = 0.
	for i in 5:
		var h := .102+.048*i
		g.box(.673+i*.089,1.168+h*.5,.252,.051,h,.025,CYAN)
	g.box(.88,1.574,.252,.414,.042,.024,Color("d2ffff"))
	for i in 4:
		g.box(.71+i*.134,1.02,.52,.076,.061,.099,WARM if i==3 else CYAN)
	g.shade = 1.


func _hatch() -> void:
	var hatch_y := .18 + HATCH_HEIGHT*.5
	g.box(0,hatch_y,-.11,1.01,HATCH_HEIGHT,.12,IRON,.05)
	for side in [-1,1]:
		g.box(.46*side,.99,-.025,.036,1.53,.042,Color("94746b"))
		g.box(.29*side,.85,.025,.13,.039,.079,WARM)
	var port := Vector3(0,1.435,.04)
	g.tube(port,port+Vector3.BACK*.07,.408,.407,DARK,24)
	g.tube(port,port+Vector3.BACK*.10,.376,.341,WARM,24)
	g.tube(port,port+Vector3.BACK*.13,.305,.315,Color("082c49"),24)
	g.orb(port+Vector3.BACK*.144,Vector3(.289,.289,.09),GLASS,20)
	g.shade = 0.
	g.orb(port+Vector3(-.111,.124,.25),Vector3(.057,.071,.02),Color("ddffff"))
	g.orb(port+Vector3(-.019,.194,.25),Vector3.ONE*.025,CYAN)
	g.shade = 1.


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
