extends Node3D
const Jelly = preload("res://arcade/scaldino.gd")
const SHEET = preload("res://arcade/cast/scaldino.png")
var bell := ShaderMaterial.new()
var aura := ShaderMaterial.new()
var hood := MeshInstance3D.new()
var shimmer := MeshInstance3D.new()
var strands := ImmediateMesh.new()
var ribbon := MeshInstance3D.new()
var glow := Sprite3D.new()
var drops: Array[Sprite3D] = []

func _quad(node: MeshInstance3D,mat: ShaderMaterial,z: float) -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	node.mesh = mesh
	node.material_override = mat
	node.position.z = z
	add_child(node)

func _init() -> void:
	bell.shader = preload("res://arcade/cast/scaldino.gdshader")
	bell.set_shader_parameter("bell",SHEET)
	bell.render_priority = 3
	_quad(hood,bell,.06)
	aura.shader = preload("res://arcade/cast/scaldino_heat.gdshader")
	aura.render_priority = -4
	_quad(shimmer,aura,-.12)
	shimmer.scale = Vector3.ONE*Jelly.RADIUS*2.2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 2
	ribbon.mesh = strands
	ribbon.material_override = mat
	add_child(ribbon)
	var tex := GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color("ffb637ad"),Color("fa55053b"),Color("ff6d0000")])
	tex.gradient.offsets = PackedFloat32Array([0.,.42,1.])
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(1.,.5)
	glow.texture = tex
	glow.pixel_size = 1./tex.width
	glow.position.z = -.02
	add_child(glow)
	var ember := GradientTexture2D.new()
	ember.gradient = Gradient.new()
	ember.gradient.colors = PackedColorArray([Color("fffad8"),Color("ffba36"),Color("ed5910bb"),Color("de300000")])
	ember.gradient.offsets = PackedFloat32Array([0.,.39,.66,1.])
	ember.fill = GradientTexture2D.FILL_RADIAL
	ember.fill_from = Vector2(.5,.5)
	ember.fill_to = Vector2(1.,.5)
	for i in 18:
		var dot := Sprite3D.new()
		dot.texture = ember
		dot.pixel_size = 1./ember.width
		add_child(dot)
		drops.append(dot)

# Reconstruct each filament from a travelling bend and delayed swim direction.
func _tentacles(b: Jelly,t: float,pulse: float) -> void:
	strands.clear_surfaces()
	var drift := b.trailing.limit_length(3.)/3. + Vector2(.42*sin(t*1.8),0.)
	var stretch := .83+.38*b.heat+.22*drift.length()
	for n in 4:
		var spread := (n-1.5)*.51
		var point := Vector2(spread*.12,-.14+.047*pulse)
		strands.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 25:
			var u := j/24.
			var angle := spread*(1.-u*.6)+.46*sin(t*4.-u*6.+n*.54)+.15*sin(t*2.-u*11.)
			var tangent := (Vector2(sin(angle),-cos(angle))*(1.-.45*drift.length())-drift*u*1.35).normalized()
			if j>0:
				point += tangent*stretch*(.87+.12*sin(n*3.4+1.))/24.
			var half := tangent.orthogonal()*(.043+.012*b.heat)*pow(1.-u,.75)
			var color := Color("ea590c").lerp(Color("ffdb62"),.17+.54*b.heat+.22*sin(t*6.-u*9.+n))
			for sign_side in [-1,1]:
				var p: Vector2 = point+half*sign_side
				strands.surface_set_color(color.lightened(.42) if sign_side==1 else color.darkened(.24))
				strands.surface_add_vertex(Vector3(p.x,p.y,.003*n))
		strands.surface_end()

func sync(b: Jelly,time: float) -> void:
	position = Vector3(b.center.x,b.center.y,.48)
	var t := time+b.seed_phase
	var pulse := .5+.5*sin(t*4.2+.65*sin(t*4.2))
	var alive := b.hp>0
	hood.visible = alive
	ribbon.visible = alive
	shimmer.visible = alive and b.heat>.01
	glow.scale = Vector3.ONE*(1.46+.76*b.heat+.26*pulse)
	glow.modulate.a = .53+.42*b.heat if alive else 1.-smoothstep(0.,.45,b.age)
	if alive:
		hood.scale = Vector3(1.13+.28*pulse+.39*b.heat,1.53-.31*pulse+.10*b.heat,1.)
		hood.position.y = .07+.05*pulse
		hood.rotation.z = -.09*b.velocity.x
		bell.set_shader_parameter("flash",smoothstep(0.,.22,b.flash))
		for mat in [bell,aura]:
			mat.set_shader_parameter("clock",t)
			mat.set_shader_parameter("heat",b.heat)
		_tentacles(b,t,pulse)
	for i in drops.size():
		var dot := drops[i]
		var phase := i*2.4
		if alive:
			var u := fposmod(t*.83+i*.618,1.)
			dot.position = Vector3(sin(phase+u)*(.44+.6*u),u*u*1.25-.36,.09)
			dot.modulate.a = b.heat*sin(u*PI)
			dot.scale = Vector3(.018,.034,.02)
		else:
			var u := b.age
			dot.position = Vector3(cos(phase),sin(phase),.1)*(2.2+float(i%5)*.66)*u-Vector3.UP*6.*u*u
			dot.rotation.z = phase
			dot.scale = Vector3(1.45,.82,1.)*(.09+.041*(i%4))
			dot.modulate.a = 1.-smoothstep(.17,.62,u)
