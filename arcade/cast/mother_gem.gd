extends Node3D
## A crown of hexagonal quartz points sharing one mesh and one material.
const Beetle = preload("res://arcade/gemmivoro.gd")
const SIZE := 1.45
var crystal: ArrayMesh
var light: QuadMesh

func _point(st: SurfaceTool, axis: Vector3, height: float, radius: float) -> void:
	var base := Vector3(0,-.22,0)
	var orient := Basis(Quaternion(Vector3.UP,axis.normalized()))
	var tip := base+orient.y*height
	for i in 6:
		var a := orient*Vector3(cos(i*PI/3.),0,sin(i*PI/3.))*radius
		var b := orient*Vector3(cos((i+1)*PI/3.),0,sin((i+1)*PI/3.))*radius
		var edge := base+orient.y*height*.69
		var foot := base+orient.y*height*.22
		var l := foot+a*.84
		var r := foot+b*.84
		for v in [base,r,l,l,r,edge+a,r,edge+b,edge+a,edge+a,edge+b,tip]:
			st.add_vertex(v)

func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_point(st,Vector3.UP,.54,.117)
	for i in 5:
		var a := i*TAU/5.
		_point(st,Vector3(cos(a),1.1,sin(a)),.35+.06*cos(i*2.7),.083)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/cast/mother_gem.gdshader")
	st.set_material(mat)
	return st.commit()

func sync(loot: Array,focus: Vector2,time: float) -> void:
	var count := 0
	for piece in loot:
		if piece.kind!=Beetle.MOTHER or piece.p.distance_squared_to(focus)>196.:
			continue
		if count==get_child_count():
			if crystal==null:
				crystal = _build()
				light = QuadMesh.new()
				var glow := ShaderMaterial.new()
				glow.shader = preload("res://arcade/cast/halo.gdshader")
				glow.set_shader_parameter("tint",Vector3(.84,.91,1.))
				glow.set_shader_parameter("opacity",.97)
				light.material = glow
			var holder := Node3D.new()
			add_child(holder)
			var model := MeshInstance3D.new()
			model.mesh = crystal
			holder.add_child(model)
			var aura := MeshInstance3D.new()
			aura.mesh = light
			aura.position.z = -.45
			holder.add_child(aura)
		var node := get_child(count) as Node3D
		var gem := node.get_child(0) as MeshInstance3D
		var halo := node.get_child(1) as MeshInstance3D
		count += 1
		node.show()
		var t: float = time+piece.phase
		var burst := 1.-smoothstep(0.,.48,float(piece.age))
		# Let the green cloud stay readable before the pearl brightens.
		var clear := smoothstep(Beetle.ACID_LIFE-.6,Beetle.ACID_LIFE,float(piece.age))
		halo.scale = Vector3.ONE*lerpf(1.13,1.98+.15*sin(t*3.),clear)
		node.position = Vector3(piece.p.x,piece.p.y,1.)
		gem.rotation = Vector3(.16+.09*sin(t*2.),t*1.35+.28*sin(2.*t),.1*sin(3.*t)+burst*TAU)
		gem.scale = Vector3.ONE*SIZE*(1.+.22*burst)
	for i in range(count,get_child_count()):
		get_child(i).hide()
