extends SubViewport
## The derelict spins in its tilted plane. The light stays in chart space.
const SPIN_SECONDS := 90.
const TILT := Vector3(.13,-.37,.13)
const LOCATION := Vector2(315,275.7)
const FRAME := Rect2(-164,-36,208,104)
const PALETTE := ["282636","524957","998e81","bd6733","c3bbac"]
const BEACON := Vector3(3,8,6)
var _warning := OmniLight3D.new()
var _ring := MeshInstance3D.new()
var _debris := MultiMesh.new()
var _shards: Array[Transform3D] = []
var _axes: Array[Vector3] = []
var _batches: Array[SurfaceTool] = []
var _cube := BoxMesh.new()

static func draw(h, chart) -> void:
	var center: Vector2 = chart.project(LOCATION)
	var scale: float = chart.zoom/1.6
	var rect := Rect2(center+FRAME.position*scale,FRAME.size*scale)
	if not rect.intersects(Rect2(0,0,1280,720)):
		return
	var wreck = h.get_node_or_null("OrbitalWreck")
	if wreck == null:
		wreck = new()
		wreck.name = "OrbitalWreck"
		h.add_child(wreck)
		var toward_sun := center.direction_to(chart.project(chart.Atlas.SUN))
		wreck._light_from(Vector3(toward_sun.x,-toward_sun.y,.54))
	var t := Time.get_ticks_msec()*.001
	wreck._tumble(t)
	h.draw_texture_rect(wreck.get_texture(),rect,false)
	var lamp: Vector3 = wreck._ring.transform*BEACON
	var p := center+Vector2(lamp.x,-lamp.y)*scale
	var pulse := 1.-smoothstep(.02,.23,absf(fmod(t,2.4)-.24))
	wreck._warning.light_energy = pulse*2.7
	h.halo(p,maxf(4.,10.*scale),Color(1.,.025,.01,.68*pulse))
	h.disc(p,maxf(1.,1.65*scale),Color("60131c").lerp(Color("ff3024"),pulse))

func _init() -> void:
	size = Vector2i(640,320)
	transparent_bg = true
	msaa_3d = MSAA_2X
	own_world_3d = true
	render_target_update_mode = UPDATE_WHEN_VISIBLE
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = FRAME.size.y
	camera.position = Vector3(FRAME.get_center().x,-FRAME.get_center().y,100)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b3badb")
	env.ambient_light_energy = .29
	camera.environment = env
	add_child(camera)
	_build_ring()
	_build_debris()

func _light_from(direction: Vector3) -> void:
	# Grazing light falls off across the ring, leaving the far rim in shadow.
	var sun := OmniLight3D.new()
	sun.light_color = Color("ffe4c5")
	sun.light_energy = 3.1
	sun.position = direction*46.
	sun.omni_range = 84.
	sun.omni_attenuation = .28
	add_child(sun)

# Merge the static plates, struts and docking collars by material.
func _part(mesh: Mesh, color: int, basis3: Basis, pos: Vector3) -> void:
	_batches[color].append_from(mesh,0,Transform3D(basis3,pos))

func _box(angle: float, radius: float, z: float, dims: Vector3, color: int) -> void:
	var rot := Basis(Vector3.BACK,angle)
	_part(_cube,color,rot*Basis.from_scale(dims),rot*Vector3(radius,0,z))

func _build_ring() -> void:
	for color in PALETTE:
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches.append(batch)
	for i in 16:
		var a := -2.1+i*.30
		_box(a,25,0,Vector3(10,7.6,6),0)
		_box(a,25,1,Vector3(9,7.25,6),2)
		_box(a,25.6,4.2,Vector3(5,6.8,.65),3 if i in [1,4,5,8,12,13,15] else 1)
		_box(a,29.45,3,Vector3(.85,8.5,2.6),4)
		_box(a,21,3,Vector3(.85,6.2,2.6),1)
		_box(a+.12,25.5,4.5,Vector3(8,.6,.65),4)
		if i%3==0:
			_box(a,25,4.8,Vector3(2.5,3.8,.9),0)
		# Recessed service panels and docking clamps.
		if i%3!=0:
			_box(a,26,4.55,Vector3(1.,2.8,.4),1 if i%2 else 0)
		if i%4==0:
			_box(a,29,4.7,Vector3(1.6,3,.8),1)
	for a in [-1.4,.53,2.2]:
		_box(a,14,0,Vector3(16,3,3),0)
		for side in [-1,1]:
			_box(a+side*.08,14,2,Vector3(16,.8,1),2)
		_box(a,15,2,Vector3(3.2,4,1.5),3)
	for edge in [-2.25,2.55]:
		for i in 5:
			var length := 2.+fmod(i*3.1,7.)
			_box(edge+signf(edge)*length*.019,21+i*2,i%3,Vector3(.85,length,1),i%3)
		_box(edge+signf(edge)*.09,26,2,Vector3(3.2,5,1.3),2)
		_box(edge+signf(edge)*.22,25,1,Vector3(1.1,3.8,.7),1)
	for i in 6:
		var collar := CylinderMesh.new()
		collar.top_radius = 8.5-i*1.35
		collar.bottom_radius = collar.top_radius+.35
		collar.height = 1.6
		collar.radial_segments = 24
		_part(collar,[0,2,1,3,4,0][i],Basis(Vector3.RIGHT,PI/2),Vector3(0,0,i*1.4-1))
	_part(_cube,1,Basis.from_scale(Vector3(2,3,3)),BEACON-Vector3(0,1,1))
	var hull := ArrayMesh.new()
	for i in PALETTE.size():
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(PALETTE[i])
		mat.metallic = .25
		mat.roughness = .78
		_batches[i].set_material(mat)
		_batches[i].commit(hull)
	_batches.clear()
	_ring.mesh = hull
	_ring.rotation = TILT
	add_child(_ring)
	_warning.position = BEACON+Vector3.BACK*2
	_warning.light_color = Color("ff1c0c")
	_warning.omni_range = 13.
	_ring.add_child(_warning)

func _build_debris() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	_debris.transform_format = MultiMesh.TRANSFORM_3D
	_debris.use_colors = true
	_debris.instance_count = 28
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	_cube.material = mat
	_debris.mesh = _cube
	for i in _debris.instance_count:
		var u := rng.randf()
		var pos := Vector3(-23-u*129,-15-u*39+rng.randfn()*5,rng.randf_range(-6,6))
		var dims := Vector3(rng.randf_range(2,6),rng.randf_range(1,3),.85)*(1.-.65*u)
		_shards.append(Transform3D(Basis.from_scale(dims),pos))
		_axes.append(Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),1).normalized())
		_debris.set_instance_color(i,Color(PALETTE[2+i%3]))
	var debris := MultiMeshInstance3D.new()
	debris.multimesh = _debris
	add_child(debris)

func _tumble(t: float) -> void:
	var turn := t*TAU/SPIN_SECONDS
	_ring.basis = Basis.from_euler(TILT)*Basis(Vector3.BACK,turn+.09*sin(turn))
	for i in _shards.size():
		var pose := _shards[i]
		var phase := i*2.4+t*(.12+.031*(i%7))
		pose.basis = Basis(_axes[i],phase+.32*sin(phase))*pose.basis
		_debris.set_instance_transform(i,pose)
