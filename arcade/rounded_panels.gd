extends RefCounted
## Rounded HUD boxes share a silhouette. Color and position belong to each draw.
var _current: Dictionary[Vector3, ArrayMesh] = {}
var _previous: Dictionary[Vector3, ArrayMesh] = {}

# Canvas commands need live meshes until the next redraw. Rotate the two sets
# together so a changing meter cannot accumulate every width it ever displayed.
func begin_draw() -> void:
	var expired := _previous
	_previous = _current
	_current = expired
	_current.clear()

func mesh_for(size: Vector2, radius: float) -> ArrayMesh:
	var key := Vector3(size.x,size.y,radius)
	if not _current.has(key):
		_current[key] = _previous[key] if _previous.has(key) else _build(size,radius)
	return _current[key]

func _build(size: Vector2, radius: float) -> ArrayMesh:
	var ring := PackedVector2Array()
	var right := size.x-radius
	var bottom := size.y-radius
	var centers := [Vector2(right,radius),Vector2(right,bottom),Vector2(radius,bottom),Vector2(radius,radius)]
	for corner in 4:
		for i in 9:
			var angle := PI*.5*(corner-1+i/8.)
			ring.append(centers[corner]+Vector2.from_angle(angle)*radius)

	# Preserve the order of the fill and 1.05 px stroke for translucent panels.
	var vertices := PackedVector2Array()
	for i in ring.size():
		vertices.append_array([size*.5,ring[i-1],ring[i]])
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i+1)%ring.size()]
		var n := p.direction_to(q).orthogonal()*(1.05*.5)
		vertices.append_array([p+n,q+n,q-n,p+n,q-n,p-n])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
