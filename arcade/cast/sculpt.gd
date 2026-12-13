extends RefCounted

## Shared unit solids. Rounded plates, metal collars and soft forms use different
## superellipse exponents. Each animated joint owns just its transforms.
const FINISH = preload("res://arcade/cast/enamel.gdshader")
const HALO = preload("res://arcade/cast/halo.gdshader")
const OVAL = 1.0
const PUFF = 0.68
const BLOCK = 0.34
const BAND = 0.22
const CUT = 1.7
const PINCER = 3.0
const SMILE = 4.0
const STONE = 5.0
const RING = 6.0
const FLAME = 7.0
const LED = -1.0
const GLASS = 2.0

var _solids := {}
var _paints := {}
var _halo := QuadMesh.new()
var _colors := {}
var _arrays := {}
var _bundles := {}
var _finish := ShaderMaterial.new()

func _init() -> void:
	_finish.shader = FINISH
	_finish.set_shader_parameter("grouped",true)

func joint(parent: Node3D, x := 0., y := 0., z := 0.) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = Vector3(x,y,z)
	return node

func part(parent: Node3D, color: String, x: float,y: float,z: float,
		w: float,h: float,d: float, shape := OVAL, gloss := .65) -> MeshInstance3D:
	var tiny := maxf(maxf(w,h),d) < .24
	var key := shape + (10. if tiny else 0.)
	if not _solids.has(key):
		_solids[key] = _solid(shape,tiny)
		_arrays[_solids[key]] = _solids[key].surface_get_arrays(0)
	var node := MeshInstance3D.new()
	node.mesh = _solids[key]
	node.material_override = _paint(color, gloss)
	parent.add_child(node)
	node.position = Vector3(x,y,z)
	node.scale = Vector3(w,h,d)
	return node

func glow(parent: Node3D, code: String, x: float, y: float, z: float, width: float,
		height: float, opacity: float) -> void:
	var key := "halo" + code + str(opacity)
	if not _paints.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = HALO
		var c := Color(code)
		paint.set_shader_parameter("tint", Vector3(c.r,c.g,c.b))
		paint.set_shader_parameter("opacity", opacity)
		_paints[key] = paint
	var node := MeshInstance3D.new()
	node.mesh = _halo
	node.material_override = _paints[key]
	parent.add_child(node)
	node.position = Vector3(x,y,z)
	node.scale = Vector3(width,height,1.)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _paint(code: String, gloss: float) -> ShaderMaterial:
	var key := code + str(gloss)
	if not _paints.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = FINISH
		var c := Color(code)
		paint.set_shader_parameter("tint", Vector3(c.r,c.g,c.b))
		paint.set_shader_parameter("gloss", gloss)
		paint.set_shader_parameter("visor", gloss == GLASS)
		if gloss != GLASS:
			_colors[paint] = Color(c,(1.+gloss)*.25)
		_paints[key] = paint
	return _paints[key]

## Fold rigid parts of a joint into one draw call. Reuse those meshes across
## instances of the same creature. Glass and glow stay independent.
func group_parts(node: Node3D, key: String) -> void:
	var parts: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			if _colors.has(child.material_override):
				parts.append(child)
		else:
			group_parts(child,key+"/"+str(child.get_index()))
	if parts.size() < 2:
		return
	if not _bundles.has(key):
		_bundles[key] = _combine(parts)
	for piece in parts:
		piece.free()
	var bundle := MeshInstance3D.new()
	bundle.mesh = _bundles[key]
	bundle.material_override = _finish
	node.add_child(bundle)

func _combine(parts: Array[MeshInstance3D]) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var colors := PackedColorArray()
	for piece in parts:
		var source: Array = _arrays[piece.mesh]
		var offset := verts.size()
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var directions: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var faces: PackedInt32Array = source[Mesh.ARRAY_INDEX].duplicate()
		var cols := PackedColorArray()
		cols.resize(points.size())
		cols.fill(_colors[piece.material_override])
		colors.append_array(cols)
		verts.append_array(piece.transform * points)
		normals.append_array(Transform3D(piece.basis.inverse().transposed(), Vector3.ZERO) * directions)
		for i in faces.size():
			faces[i] += offset
		indices.append_array(faces)
	return _build(verts,normals,indices,colors)

func _power(v: float, expn: float) -> float:
	return signf(v) * pow(absf(v),expn)

func _solid(shape: float,tiny: bool) -> ArrayMesh:
	var count := 12 if tiny else 24
	var rings := 8 if tiny else 16
	if shape == CUT or shape == STONE:
		count = 7
		rings = 5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var exponent := shape if shape <= CUT else OVAL
	var cross_exp := OVAL if shape == BAND else exponent
	for r in range(rings + 1):
		var angle := PI * (float(r) / rings - .5)
		var ca := cos(angle)
		var sa := sin(angle)
		for i in count:
			var a := TAU*i/count
			var sx := sin(a)
			var cz := cos(a)
			var radius := _power(ca, exponent)
			var normal_r := _power(ca, 2. - exponent)
			var pos := Vector3(radius*_power(sx,cross_exp), _power(sa,exponent),
				radius*_power(cz,cross_exp))*.5
			var normal := Vector3(normal_r*_power(sx,2.-cross_exp), _power(sa,2.-exponent),
				normal_r*_power(cz,2.-cross_exp)).normalized()
			match shape:
				PINCER:
					pos.x = pos.x * (.72+pos.y*.91) - .81*pos.y*pos.y
					normal.y += 1.62*normal.x*pos.y
				SMILE:
					pos.y += pos.x*pos.x*.69
					normal.x -= 1.38*normal.y*pos.x
				RING:
					var radial := Vector3(0.,sx,cz)
					normal = Vector3.RIGHT*sin(2.*angle) + radial*cos(2.*angle)
					pos = radial*.405 + normal*.095
				FLAME:
					var width := pow(.51+pos.y,1.35)*1.61
					pos.x *= width
					pos.z *= width
			verts.append(pos)
			normals.append(normal.normalized())
			if r < rings:
				var k := r*count + i
				var j := r*count + (i+1)%count
				indices.append_array(PackedInt32Array([k,k+count,j,j,k+count,j+count]))
	if shape == STONE:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		for i in indices:
			tool.add_vertex(verts[i])
		tool.generate_normals()
		tool.index()
		return tool.commit()
	return _build(verts,normals,indices)

func _build(verts: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, colors := PackedColorArray()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
