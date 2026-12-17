extends Node3D
const Network = preload("res://arcade/electric_fungi.gd")
# Cap radius, dome height, skirt flare and lean.
const SHAPES := [Vector4(.58,.42,.13,-.08),Vector4(.43,.64,.34,.21),
	Vector4(.65,.32,-.05,.08),Vector4(.50,.49,.05,-.28),Vector4(.46,.54,-.22,.04)]
var network: Network
var stalks: Array[MeshInstance3D] = []
var caps: Array[MeshInstance3D] = []
var arcs: Array[MeshInstance3D] = []

func _sprite(shader: Shader) -> MeshInstance3D:
	var sprite := MeshInstance3D.new()
	sprite.mesh = QuadMesh.new()
	var material := ShaderMaterial.new()
	material.shader = shader
	sprite.material_override = material
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	return sprite

func setup(field: Network) -> void:
	network = field
	for i in field.caps.size():
		var p := field.caps[i]
		var cap := _sprite(preload("res://arcade/cast/gel_cap.gdshader"))
		cap.position = Vector3(p.x,p.y,-2.1)
		var size := 1.65+.27*sin(p.x*3.8+p.y*2.7)
		cap.scale = Vector3(size,size,1.)
		cap.rotation.z = .19*sin(p.x*2.6)
		var variant := i%SHAPES.size()
		cap.material_override.set_shader_parameter("shape",SHAPES[variant])
		cap.material_override.set_shader_parameter("seed",float(variant))
		caps.append(cap)
		var lean: float = [.44,-.38,.54,-.58,.33][variant]
		stalks.append(_stalk(cap.position,lean))
		for j in i:
			if field.in_range(i,j):
				arcs.append(_sprite(preload("res://arcade/cast/discharge.gdshader")))
	sync(0.)

# Sweep a curved stem from the underside into the actual cave wall.
# The terminal rings flare out and sink behind the rock facets.
func _stalk(at: Vector3, lean: float) -> MeshInstance3D:
	var tube := SurfaceTool.new()
	tube.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 16
	const STEPS := 14
	for row in range(STEPS+1):
		var t := float(row)/STEPS
		var point := Vector3(lean*smoothstep(.04,.8,t),-.07-.58*(1.-pow(1.-t,4.))+.065*t*t,-.1-2.14*t*t)
		var radius := .052+.025*pow(1.-t,6.)+.04*smoothstep(.44,1.,t)
		for j in SIDES:
			var angle := TAU*j/SIDES
			tube.set_uv(Vector2(t,cos(angle)))
			tube.add_vertex(point+Vector3(cos(angle),sin(angle)*t,-sin(angle)*(1.-t))*radius)
			if row>0:
				var k := row*SIDES+j
				var next := row*SIDES+(j+1)%SIDES
				for index in [k-SIDES,next-SIDES,k,k,next-SIDES,next]:
					tube.add_index(index)
	var stem := MeshInstance3D.new()
	stem.mesh = tube.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://arcade/cast/mycelium.gdshader")
	stem.material_override = mat
	stem.position = at
	stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stem)
	return stem

func sync(t: float) -> void:
	for i in caps.size():
		caps[i].visible = network.exposed[i]
		stalks[i].visible = network.exposed[i]
		caps[i].material_override.set_shader_parameter("brightness",network.cap_brightness(i))
		caps[i].material_override.set_shader_parameter("charge",network.charge(i))
		caps[i].material_override.set_shader_parameter("elapsed",t)
	for i in arcs.size():
		var arc := arcs[i]
		arc.visible = i<network.links.size() and network.discharging(network.links[i].x)
		if not arc.visible:
			continue
		var edge := network.links[i]
		var start := network.caps[edge.x]
		var span := network.caps[edge.y]-start
		var mid := start+span*.5
		arc.position = Vector3(mid.x,mid.y,-2.13)
		arc.rotation.z = span.angle()
		arc.scale = Vector3(span.length(),1.24,1.)
		arc.material_override.set_shader_parameter("offsets",network.offsets[edge])
		arc.material_override.set_shader_parameter("elapsed",network.circuit_at[edge.x].age+float(i))
