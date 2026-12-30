extends SceneTree

const Slabs = preload("res://arcade/rock/slab_tiles.gd")
const Map = preload("res://arcade/burrow.gd")

func _initialize() -> void:
	var masks := {}
	var p := Vector2i(-16,-16)
	for raw in 256:
		var cells := {p:Map.CORE}
		for i in 4:
			var side: Vector2i = Slabs.SIDES[i]
			cells[p+side] = Map.CORE if raw & (1<<i) else Map.DIRT
			if raw & (16<<i):
				cells[p+side+Slabs.SIDES[(i+1)%4]] = Map.CORE
		var bits := Slabs.mask(cells,p,Map.CORE)
		masks[bits] = true
		var shape := Slabs.outline(bits,p,cells)
		var ok := (bits & 15)==(raw & 15) and Geometry2D.triangulate_polygon(shape).size()==3*(shape.size()-2)
		# Replace dirt by air. Only exposed spans may leave the unit square.
		for side: Vector2i in Slabs.SIDES:
			if cells.get(p+side)==Map.DIRT:
				cells.erase(p+side)
		var exposed := Slabs.outline(bits,p,cells)
		var center := Vector2(.5,.5)
		var previous := exposed[-1]
		for point in exposed:
			ok = ok and (previous-center).cross(point-center)>0.
			previous = point
		for i in 4:
			var j := (i+1)%4
			var corner := (1<<i)|(1<<j)|(16<<i)
			ok = ok and (bool(bits & (16<<i)) == ((raw & corner)==corner))
			if bits & (1<<i):
				ok = ok and shape.has(Slabs.CORNERS[i]) and shape.has(Slabs.CORNERS[j])
			var normal := Vector2(Slabs.SIDES[i])
			var lift := 0.
			for point in exposed:
				lift = maxf(lift,(point-center).dot(normal)-.5)
			ok = ok and (lift>0.)==((bits & (1<<i))==0)
			ok = ok and lift<=(.02801 if i==2 else .08001)
		if not ok:
			push_error("Invalid slab %d -> %d"%[raw,bits])
			quit(1)
			return
	if masks.size()!=47:
		push_error("Expected 47 slab masks")
		quit(1)
		return
	var floor_region := Rect2i(-48,-17,96,17)
	var uv := Slabs.projection(floor_region,Vector2(-29,-13))
	var dx := Slabs.projection(floor_region,Vector2(-23,-13))-uv
	var dy := Slabs.projection(floor_region,Vector2(-29,-17))-uv
	if not is_equal_approx(dx.x,1.) or not is_equal_approx(dy.y,-1.):
		push_error("Facet scale stretched across the map floor")
		quit(1)
		return
	if not check_joints():
		push_error("Rock joint did not update after digging")
		quit(1)
		return
	print("Duna slabs OK (256 neighbours, 47 masks)")
	quit()

func check_joints() -> bool:
	var terrain := preload("res://arcade/rock/terrain.gd").new()
	root.add_child(terrain)
	var origin := Vector2i(0,-12)
	var cells := {origin:Map.CORE}
	terrain.setup(cells,"Duna")
	var chunk := terrain._chunks[origin]
	var clean = chunk.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ok := true
	for side: Vector2i in Slabs.SIDES:
		var neighbour := origin+side
		cells[neighbour] = Map.DIRT
		terrain.refresh([neighbour])
		ok = ok and chunk.mesh.surface_get_array_len(0)>clean.size()
		cells.erase(neighbour)
		terrain.refresh([neighbour])
		ok = ok and chunk.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==clean
	# Adding a bridge must also update the far end of the slab across chunks.
	for x in range(1,10):
		if x!=5:
			cells[origin+Vector2i(x,0)] = Map.CORE
	terrain.refresh([origin+Vector2i.RIGHT,origin+Vector2i(6,0)])
	var bridge := origin+Vector2i(5,0)
	var far := origin+Vector2i(9,0)
	ok = ok and terrain._regions[origin]!=terrain._regions[far]
	cells[bridge] = Map.CORE
	terrain.refresh([bridge])
	ok = ok and terrain._regions[far]==Rect2i(origin,Vector2i(10,1))
	cells.erase(bridge)
	terrain.refresh([bridge])
	ok = ok and terrain._regions[origin].size==Vector2i(5,1) and terrain._regions[far].size==Vector2i(4,1)
	terrain.free()
	return ok
