extends RefCounted
## Only shared mesh edges conduct. Vertices are real triple junctions,
## including the short diagonal between two halves of a split corner.
const Mine = preload("res://arcade/vulcania_mine.gd")
const SIDES := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const QUAD := [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(0,1)]

var graph := {}
var owners := {}
var widths := {}
var arrival := {}
var parent := {}
var selected := {}
var cells := {}

func _collect(world,window: Rect2i,outlines: Dictionary) -> void:
	for y in range(window.position.y,window.end.y):
		for x in range(window.position.x,window.end.x):
			var rock := Vector2i(x,y-1)
			if not outlines.has(rock):
				continue
			var pts: PackedVector3Array = outlines[rock]
			for i in 8:
				var p := pts[i]
				var q := pts[(i+1)%8]
				var a := Vector2(p.x,p.y)
				var b := Vector2(q.x,q.y)
				if a==b:
					continue
				var key := Vector4(a.x,a.y,b.x,b.y) if a<b else Vector4(b.x,b.y,a.x,a.y)
				if not owners.has(key):
					owners[key] = []
				owners[key].append(rock)
				if i%2==1:
					var neighbor: Vector2i = rock+SIDES[i/2]
					if world.cells.get(neighbor)==world.CORE:
						owners[key].append(neighbor)
				widths[key] = clampf(widths.get(key,0.)+2.6*(p.z+q.z),.14,1.)
	for edge: Vector4 in owners:
		if owners[edge].size()!=2:
			continue
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		if not graph.has(a):
			graph[a] = {}
		if not graph.has(b):
			graph[b] = {}
		graph[a][b] = edge
		graph[b][a] = edge
		for rock in owners[edge]:
			if not cells.has(rock):
				cells[rock] = []
			cells[rock].append(edge)

func _travel(anchor: Vector2,cycle: int) -> void:
	var queue := graph.keys()
	var earliest := {}
	var rng := RandomNumberGenerator.new()
	for p: Vector2 in queue:
		var near := clampf(1.-p.distance_to(anchor)/9.,0.,1.)
		earliest[p] = near*1.84
		rng.seed = hash(Vector3(p.x,p.y,cycle))
		var source := near<.48 and rng.randf()<.065
		arrival[p] = earliest[p]+rng.randf_range(.02,.17) if source else 1.05+.85*near
	# Start a pocket at a local minimum on shelves cut off from the outer
	# network. This avoids igniting all joints on an isolated ledge at once.
	for p: Vector2 in queue:
		var low := true
		for q: Vector2 in graph[p]:
			if earliest[q]<earliest[p] or (earliest[q]==earliest[p] and hash(q)<hash(p)):
				low = false
				break
		if low and earliest[p]>0.:
			arrival[p] = minf(arrival[p],earliest[p]+.05)
	var i := 0
	while i<queue.size():
		var p: Vector2 = queue[i]
		i += 1
		for q: Vector2 in graph[p]:
			var width: float = widths[graph[p][q]]
			var cost := p.distance_to(q)*(.34-.18*width)
			var next := maxf(earliest[q],arrival[p]+cost)
			if next<arrival[q]:
				arrival[q] = next
				parent[q] = p
				queue.append(q)

func _trace(edge: Vector4) -> void:
	var a := Vector2(edge.x,edge.y)
	var b := Vector2(edge.z,edge.w)
	var p := a if arrival[a]<arrival[b] else b
	selected[edge] = true
	while parent.has(p):
		var key: Vector4 = graph[p][parent[p]]
		if selected.has(key):
			break
		selected[key] = true
		p = parent[p]

func build(world,window: Rect2i,cycle: int,outlines: Dictionary,anchor: Vector2,image: Image) -> ArrayMesh:
	image.fill(Color(0.,0.,-1.,0.))
	_collect(world,window,outlines)
	_travel(anchor,cycle)
	var hot := {}
	for y in range(window.position.y,window.end.y):
		for x in range(window.position.x,window.end.x):
			var top := Vector2i(x,y)
			var rock := top-Vector2i(0,1)
			if not world.cells.has(rock) or world.cells[rock]==world.LANDING_PAD:
				continue
			if not world.cells.has(top):
				if not Mine.wave_floor(world,top) or Mine.refuge(world,top,cycle):
					continue
				hot[rock] = true
			elif posmod(hash(Vector3i(x,y,cycle)),6)!=0:
				continue
			if not cells.has(rock):
				# Continuous slab with no joint: warm from below, never draw
				# an imaginary seam between its constituent grid squares.
				if hot.has(rock):
					var delay := 1.86*clampf(1.-Vector2(top).distance_to(anchor)/9.,0.,1.)
					image.set_pixelv(top-window.position,Color(.5,0.,delay,1.))
				continue
			var best := INF
			var target := Vector4.ZERO
			for edge: Vector4 in cells[rock]:
				var time := minf(arrival[Vector2(edge.x,edge.y)],arrival[Vector2(edge.z,edge.w)])
				var score: float = time-.36*widths[edge]
				if score<best:
					best = score
					target = edge
			_trace(target)
	for edge: Vector4 in selected:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		var time: float = .5*(arrival[a]+arrival[b])
		for rock: Vector2i in owners[edge]:
			var top := rock+Vector2i(0,1)
			if not window.has_point(top) or (not world.cells.has(top) and not hot.has(rock)):
				continue
			var pixel := top-window.position
			var old := image.get_pixelv(pixel).b
			if old<0. or time<old:
				var origin := (a+b)*.5-Vector2(rock)
				image.set_pixelv(pixel,Color(origin.x,origin.y,time,1.))
	return _mesh()

# Terminal tongues are visual only. Keep them out of selected and the
# thermal field so they cannot light another block or cause damage.
func _outlet(p: Vector2,from: Vector2) -> Vector2:
	var best := -INF
	var outlet := p
	for q: Vector2 in graph[p]:
		if q==from:
			continue
		var edge: Vector4 = graph[p][q]
		if selected.has(edge):
			return Vector2.INF
		var score: float = from.direction_to(p).dot(p.direction_to(q))+.32*widths[edge]
		if score>best:
			best = score
			outlet = q
	return outlet

var vertices := PackedVector3Array()
var coords := PackedVector2Array()
var timing := PackedVector2Array()
var style := PackedColorArray()

func _strip(a: Vector2,b: Vector2,t0: float,t1: float,profile: Color) -> void:
	var along := a.direction_to(b)
	var normal := along.orthogonal()
	var span := a.distance_to(b)
	for uv: Vector2 in QUAD:
		var s := lerpf(-.065,span+.065,uv.x)
		var p := a+along*s+normal*uv.y*.28
		vertices.append(Vector3(p.x,p.y,.76))
		coords.append(Vector2(s,uv.y*.28))
		timing.append(Vector2(lerpf(t0,t1,s/span),span))
		style.append(profile)

func _mesh() -> ArrayMesh:
	if selected.is_empty():
		return null
	for edge: Vector4 in selected:
		var a := Vector2(edge.x,edge.y)
		var b := Vector2(edge.z,edge.w)
		var before := _outlet(a,b)
		var after := _outlet(b,a)
		var gap: float = widths[edge]
		_strip(a,b,arrival[a],arrival[b],Color(gap,float(before==a),float(after==b),1.))
		for p: Vector2 in [a,b]:
			var q := before if p==a else after
			if q==Vector2.INF or q==p:
				continue
			# Triple the old tongue, stopping short of the next junction.
			var reach := 3.*minf(.12+.07*gap,p.distance_to(q)*.45)
			var tip := p.move_toward(q,minf(reach,p.distance_to(q)*.94))
			_strip(p,tip,arrival[p],arrival[p]+.095,Color(gap,0.,1.,0.))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = style
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_TEX_UV2] = timing
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
