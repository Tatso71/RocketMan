extends Node3D
## Static three-cell canopy shared by harmless buds and the concealed predator.
func build(anchor: Vector2) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/cast/canopy.gdshader")
	mat.set_shader_parameter("leaves",preload("res://arcade/cast/liana.png"))
	mat.set_shader_parameter("anchor",anchor)
	var x := sin(anchor.x*1.72+anchor.y)*12.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var h=1.13 if (x<0)==(side<0) else .83
		var base=Vector3(side*.6,-.03,-.11)
		rootlet(st,base,side,h,.074,.41)
		rootlet(st,base+Vector3(side*.48,.05,-.05),side,.68,.038,.29)
		rootlet(st,base+Vector3(side*.41*bend(.44/h),-.44,-.01),-side,.39,.026,.13)
		rootlet(st,base+Vector3(side*.41*bend(.6/h),-.60,-.04),side,.29,.025,.18)
	var roots=MeshInstance3D.new()
	roots.mesh=st.commit()
	var bark=StandardMaterial3D.new()
	bark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	bark.vertex_color_use_as_albedo=true
	bark.cull_mode=BaseMaterial3D.CULL_DISABLED
	roots.material_override=bark
	add_child(roots)
	for i in 9:
		var leaf=flower((i-4)*.269,-.43-.10*cos(i*2.7+x),-.30+i*.015,1.08+.21*sin(i*3.+x))
		leaf.material_override=mat
		leaf.rotation.z=.29*sin(i*2.+x)
		leaf.modulate=Color(.62,.85,.48) if i%2==0 else Color(.94,1.,.79)
	for i in 5:
		var leaf=flower((i-2)*.49,-.63+.07*sin(i*2.+x),-.01+.01*i,1.12)
		leaf.material_override=mat
		leaf.rotation.z=.2*(i-2)
		leaf.modulate=Color(.77,.95,.56)

func bend(u: float) -> float:
	return u+.17*sin(u*8.6+.5)*sin(u*PI)

func flower(x,y,z,w) -> Sprite3D:
	var b=Sprite3D.new()
	add_child(b)
	b.texture=preload("res://arcade/cast/liana.png")
	b.hframes=6
	b.vframes=2
	b.pixel_size=w/362.
	b.position=Vector3(x,y,z)
	return b
func rootlet(st,base,side,h,r,w):
	var colors=[Color("251526"),Color("78422a"),Color("bb8043"),Color("85512a"),Color("492523"),Color("241725")]
	for j in 28:
		for k in 5:
			for ij in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]:
				var u=(j+ij.y)/28.
				var a=(k+ij.x)/5.
				var mid=side*w*bend(u)
				var thick=r*pow(1.-u,.7)*(1.+.11*sin(u*19.))
				var point=base+Vector3(mid+(a*2.-1.)*thick,-h*u,.014*sin(PI*a))
				var light=.24+.76*smoothstep(.06,.68,-point.y)
				var c=colors[k+ij.x]
				st.set_color(Color(c.r*light,c.g*light,c.b*light))
				st.add_vertex(point)
