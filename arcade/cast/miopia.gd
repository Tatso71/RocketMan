extends Node3D
const Plant = preload("res://arcade/miopia.gd")
var plant: Plant
var bulb := ShaderMaterial.new()
var roots := ShaderMaterial.new()
var mist := ShaderMaterial.new()
var cloud := MeshInstance3D.new()
var pearls := MeshInstance3D.new()

func setup(p: Plant) -> void:
	plant = p
	position = Vector3(p.center.x,p.center.y,-1.62)
	var mesh := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for branch in p.branches:
		_ribbon(st,branch,-1)
	for i in p.roots.size():
		_ribbon(st,p.roots[i],i)
	mesh.mesh = st.commit()
	roots.shader = preload("res://arcade/cast/miopia_roots.gdshader")
	mesh.material_override = roots
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	pearls.material_override = roots
	pearls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pearls)
	var flower := MeshInstance3D.new()
	var face := QuadMesh.new()
	face.size = Vector2.ONE*Plant.SIZE
	flower.mesh = face
	flower.position.z = .12
	bulb.shader = preload("res://arcade/cast/miopia_bulb.gdshader")
	bulb.set_shader_parameter("skin",preload("res://arcade/cast/miopia.png"))
	flower.material_override = bulb
	flower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flower)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*Plant.RANGE*2.
	cloud.mesh = quad
	cloud.position.z = .33
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.shader = preload("res://arcade/cast/miopia_cloud.gdshader")
	mist.set_shader_parameter("outline",p.outline)
	cloud.material_override = mist
	cloud.visible = false
	add_child(cloud)

func _vertex(st: SurfaceTool, p: Vector2, uv: Vector2, shade: float, z: float) -> void:
	st.set_uv(uv)
	st.set_color(Color(shade/3.,0.,0.))
	st.add_vertex(Vector3(p.x-plant.center.x,p.y-plant.center.y,z))

func _ribbon(st: SurfaceTool, path: PackedVector2Array, index: int) -> void:
	var decor := index<0
	var last := path.size()-1
	var prev := PackedVector2Array()
	const TONES := [.08,.95,.43,.04]
	const EDGES := [-1.,-.36,.36,1.]
	var z := -.04 if decor else .01*index
	for i in path.size():
		var u := float(i)/last
		var n := path[maxi(0,i-1)].direction_to(path[mini(last,i+1)]).orthogonal()
		var width := .043*(1.-u) if decor else (.093-.061*u)*(1.+.14*sin(16.*u+index))
		var row := PackedVector2Array()
		for offset: float in EDGES:
			row.append(path[i]+n*width*offset)
		if i>0:
			for k in 3:
				for v in [0,1,2,2,1,3]:
					var col: int = k+(v%2)
					var old: bool = v<2
					_vertex(st,prev[col] if old else row[col],Vector2(float(i-int(old))/last,index),TONES[col],z)
		prev = row

func refresh_pearls(world) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_visible := false
	for i in plant.roots.size():
		for k in plant.beads[i].size():
			var j := plant.beads[i][k]
			if plant.exposed(world,plant.roots[i][j]):
				_pearl(st,plant.roots[i],plant.bead_offsets[i]+k,j)
				any_visible = true
	pearls.mesh = st.commit() if any_visible else null

func _pearl(st: SurfaceTool, path: PackedVector2Array, id: int, j: int) -> void:
	# One quad per flower, sharing a single mesh with all the other sensors.
	var uv := Vector2(-1.-Plant.radial_phase(j),id)
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,-1),Vector2(1,1),Vector2(-1,1)]:
		st.set_uv2(corner)
		_vertex(st,path[j]+corner*.16,uv,1.,.07)

func sync(t: float) -> void:
	var age := plant.age
	var charge := smoothstep(.0,Plant.WARNING,age)
	var elapsed := age-Plant.WARNING
	# The cloud and the single outward stroke start on the same simulation tick.
	var squeeze := smoothstep(0.,Plant.WARNING-.22,age)
	var tremor := smoothstep(-.24,-.17,elapsed)*(1.-smoothstep(-.05,0.,elapsed))
	var release := smoothstep(0.,.105,elapsed)
	var relax := smoothstep(.105,.78,elapsed)
	var breath := .5+.5*sin(2.35*t+position.x)
	var idle := 1.-squeeze+smoothstep(.85,1.55,elapsed)
	var swell := -.20*squeeze*(1.-release)+.32*release*(1.-relax)+.095*(breath-.5)*idle
	var unfurl := smoothstep(-.02,.16,elapsed)*(1.-smoothstep(.16,.91,elapsed))
	bulb.set_shader_parameter("leaves",unfurl-.075*squeeze*(1.-release))
	bulb.set_shader_parameter("shake",Vector2(sin(age*119.),sin(age*87.))*.015*tremor)
	bulb.set_shader_parameter("burst",release*(1.-smoothstep(.105,.48,elapsed)))
	bulb.set_shader_parameter("swell",swell)
	bulb.set_shader_parameter("pulse",breath*idle)
	bulb.set_shader_parameter("heat",charge-release)
	roots.set_shader_parameter("touched_mask",plant.touched_mask)
	roots.set_shader_parameter("closed_mask",plant.closed_mask)
	roots.set_shader_parameter("age",age)
	roots.set_shader_parameter("waking",plant.wave_time>=0.)
	if plant.wave_time>=0. or (age>=0. and age<.5):
		roots.set_shader_parameter("bounce",plant.bounce)
	roots.set_shader_parameter("touch",Vector2(plant.contact,clampf(age/.52,0.,1.)))
	roots.set_shader_parameter("signal_data",Vector3(plant.source,plant.contact*(1.-charge),1.-release if age>=0. else 0.))
	cloud.visible = elapsed>0. and elapsed<Plant.MIST_TIME and not plant.limits.is_empty()
	if cloud.visible:
		mist.set_shader_parameter("limits",plant.limits)
		mist.set_shader_parameter("growth",plant.radius()/Plant.RANGE)
		mist.set_shader_parameter("radius",Plant.RANGE)
		mist.set_shader_parameter("age",elapsed/Plant.MIST_TIME)
		mist.set_shader_parameter("seconds",elapsed)
