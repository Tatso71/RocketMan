extends Node3D
const COLORS := [Color("00caff"),Color("18fa71"),Color("b42aff"),Color("ffab00")]
const CASE := preload("pack.gdshader")
const PACK := preload("pack.png")
const WIDTH := 2.0
const HEIGHT := 3.28
@export_range(1,4) var count := 3
var box := Node3D.new()
var lid := Node3D.new()
var digit: Label3D
var locks := []
var latch_faces := []
var mouth: MeshInstance3D
var panels := []

func part(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = .45
	mat.roughness = .33
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return node

func face(parent: Node3D, size: Vector2, pos: Vector3, shader: Shader, params: Dictionary) -> ShaderMaterial:
	var node := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	node.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key,params[key])
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return mat

func title(parent: Node3D, caption: String, pos: Vector3, pixels: float) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.pixel_size = pixels
	label.font_size = 60
	label.outline_size = 9
	label.modulate = Color("fff3d4")
	label.position = pos
	parent.add_child(label)
	return label

func build_pack():
	add_child(box)
	var depth := .68
	var metal := Color("7786a3")
	var navy := Color("192848")
	# Leave the slot hollow. The cards travel between the two walls.
	for z in [-.04,-depth+.04]:
		part(box,Vector3(1.76,2.63,.07),Vector3(0,-.17,z),navy)
	for side in [-1,1]:
		part(box,Vector3(.09,2.18,depth),Vector3(side*.93,-.21,-depth/2),metal)
		var pin := part(box,Vector3(.15,.25,.12),Vector3(side*.86,-.46,.05),navy)
		latch_faces.append(face(pin,Vector2(.18,.29),Vector3(0,0,.061),
			preload("res://arcade/album/latch.gdshader"),{}))
		locks.append(pin)
	mouth = part(box,Vector3(1.7,.054,.06),Vector3(0,1.15,-.04),Color("ffdc86"))
	mouth.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.add_child(lid)
	lid.position = Vector3(0,1.14,-depth)
	part(lid,Vector3(1.56,.32,depth),Vector3(0,.24,depth/2),navy)
	for side in [-1,1]:
		part(lid,Vector3(.09,.08,depth),Vector3(.7*side,.06,depth*.5),metal)
	part(lid,Vector3(1.26,.08,.08),Vector3(0,.06,depth*.84),metal)
	var strip := part(lid,Vector3(.95,.05,.05),Vector3(0,.04,depth*.8),Color("ffcc72"))
	strip.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Two matching UV regions keep the illustration continuous across the hinge.
	panels.append(face(lid,Vector2(WIDTH,.5),Vector3(0,.25,depth+.005),CASE,
		{"art":PACK,"region":Vector4(82,55,856,213)}))
	panels.append(face(box,Vector2(WIDTH,2.78),Vector3(0,-.25,.005),CASE,
		{"art":PACK,"region":Vector4(82,268,856,1186)}))
	digit = title(box,str(count),Vector3(-.39,-.44,.02),.008)
	mouth.hide()
	set_count(count)

func set_count(n: int) -> void:
	count = n
	digit.text = str(n)
	digit.visible = n!=3
	digit.font_size = 66
	digit.outline_size = 12
	for latch in latch_faces:
		latch.set_shader_parameter("accent",COLORS[n-1])
	for mat in panels:
		mat.set_shader_parameter("accent",COLORS[n-1])
		mat.set_shader_parameter("count",n)
		mat.set_shader_parameter("lights",n)
