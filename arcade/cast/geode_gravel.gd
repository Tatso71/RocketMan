extends MultiMeshInstance3D

# Local flight paths keep every chip in sync with the mouth, including on pause.
const COUNT := 24
static var stone: ArrayMesh

func _init() -> void:
	if not stone:
		stone = _basalt()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = stone
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

static func _basalt() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector2(-.52,-.09),Vector2(-.3,.33),Vector2(.14,.41),
		Vector2(.47,.16),Vector2(.38,-.24),Vector2(-.14,-.38)]
	var faces := ["685456","d99a70","936354","433438","211e28","352a30"]
	for i in rim.size():
		st.set_color(Color(faces[i]))
		for p: Vector2 in [rim[i],rim[(i+1)%rim.size()],Vector2(.09,.12)]:
			st.add_vertex(Vector3(p.x,p.y,0.))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	st.set_material(mat)
	return st.commit()

func draw_in(reach: Vector2,phase: float) -> void:
	var count := 0
	for i in COUNT:
		var limit := reach[i%2]
		if limit==0.:
			continue
		var start := .015+.78*float(i)/COUNT+.04*sin(i*7.7)
		var duration := .67+.12*cos(i*4.3)
		var u := (phase-start)/duration
		if u<=0. or u>=1.:
			continue
		multimesh.set_instance_transform(count,flight(i,limit,u))
		count += 1
	multimesh.visible_instance_count = count
	visible = count>0

# Skid along the ground, rise into the current, then dive between the jaws.
func flight(i: int,limit: float,u: float) -> Transform3D:
	var side := -1. if i%2==0 else 1.
	var width := .11+.063*sin(i*5.2+.8)
	var radius := lerpf(.78,limit,.5+.49*cos(i*1.95))
	var arc := smoothstep(.10,.96,u)
	var height := .29+.18*sin(i*2.7)
	var x := side*lerpf(radius,.035,u*u)
	var y := lerpf(width*.33,.63,arc)+height*sin(PI*arc)
	var spin := i*1.9+side*(3.+2.6*cos(i*3.1))*u*u
	var size := width*smoothstep(0.,.1,u)*(1.-smoothstep(.82,1.,u))
	var axes := Basis(Vector3.BACK,spin).scaled_local(Vector3(size,size*(1.+.27*cos(i)),1.))
	return Transform3D(axes,Vector3(x,y,.002*i))
