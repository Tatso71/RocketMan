extends Node3D
## Electricity follows the split junctions of the actual chipped rock mesh.
## Only keep rows within the moving glow, including overlapping strikes.
const Map = preload("res://arcade/burrow.gd")
const Storm = preload("res://arcade/fulmen_storm.gd")
const CURRENT = preload("res://arcade/rock/seam_current.gdshader")
const QUAD := [Vector2(0,-1),Vector2(1,-1),Vector2(1,1),Vector2(0,-1),Vector2(1,1),Vector2(0,1)]
const PAD := .19

var _outlines: Dictionary[Vector2i,PackedVector3Array] = {}
var _rows: Dictionary[Vector2i,MeshInstance3D] = {}
var _materials: Array[ShaderMaterial] = []
var _ladders: Dictionary[int,Array] = {}
var _lanes := RandomNumberGenerator.new()
var _rng := RandomNumberGenerator.new()
var _vertices := PackedVector3Array()
var _uv := PackedVector2Array()
var _style := PackedVector2Array()
var _weights := PackedColorArray()

func _init() -> void:
	for i in 3:
		var mat := ShaderMaterial.new()
		mat.shader = CURRENT
		_materials.append(mat)

func set_ladders(ladders: Dictionary) -> void:
	_ladders.clear()
	for c: Vector2i in ladders:
		if not _ladders.has(c.y):
			_ladders[c.y] = []
		_ladders[c.y].append(c)
	for row in _rows.values():
		row.mesh = null

func update_cell(cell: Vector2i, outline := PackedVector3Array()) -> void:
	if _outlines.get(cell,PackedVector3Array())==outline:
		return
	if outline.is_empty():
		_outlines.erase(cell)
	else:
		_outlines[cell] = outline
	for key in _rows:
		if abs(key.y-cell.y)<=1:
			_rows[key].mesh = null

func sync(t: float, fronts: Vector3) -> void:
	for key in _rows.keys():
		var depth: float = fronts[key.x]+key.y
		if depth < -2. or depth > 5.:
			_rows[key].queue_free()
			_rows.erase(key)
	for i in 3:
		var front := fronts[i]
		var first := maxi(Map.BOTTOM,ceili(-front-2.))
		var last := mini(-1,floori(5.-front))
		if first>last:
			continue
		_materials[i].set_shader_parameter("front",front)
		var strike := roundi((t-Storm.DELAY-front/Storm.SPEED)*100.)
		for y in range(first,last+1):
			var key := Vector2i(i,y)
			if not _rows.has(key):
				var strip := MeshInstance3D.new()
				strip.material_override = _materials[i]
				strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(strip)
				_rows[key] = strip
			var row := _rows[key]
			if row.mesh==null or row.get_meta("strike")!=strike:
				row.mesh = _trace(y,strike)
				row.set_meta("strike",strike)

# Two points per corner in Terrain._junction. Either side owns the same seam.
func _edge(c: Vector2i, vertical: bool) -> PackedVector3Array:
	var neighbour := c+(Vector2i.LEFT if vertical else Vector2i.UP)
	if _outlines.has(c):
		var p := _outlines[c]
		return PackedVector3Array([p[7],p[0]] if vertical else [p[1],p[2]])
	if _outlines.has(neighbour):
		var p := _outlines[neighbour]
		return PackedVector3Array([p[4],p[3]] if vertical else [p[6],p[5]])
	return PackedVector3Array()

# Deterministic sideways steps allow consecutive rows to meet even after digging.
func _column(origin: int, y: int, seed: int) -> int:
	var phase := float(posmod(hash(Vector2i(origin,seed)),999))*.01
	return origin+roundi(1.14*sin(phase+y*.63)+.27*sin(phase*3.+y*.91))

func _trace(y: int, strike: int) -> ArrayMesh:
	# Each origin drifts by at most one rock per row. Keep its stream of
	# random numbers separate so excavation never moves unrelated paths.
	_lanes.seed = strike
	var origin := Map.LEFT+_lanes.randi_range(0,2)
	while origin<Map.RIGHT:
		var x := _column(origin,y,strike)
		var next := _column(origin,y-1,strike)
		_rng.seed = hash(Vector3i(origin,y,strike))
		_path(Vector2i(x,y),next-x)
		origin += _lanes.randi_range(3,5)
	for c: Vector2i in _ladders.get(y,[]):
		_rng.seed = hash(Vector3i(c.x,c.y,strike))
		_contacts(c)
	var mesh := ArrayMesh.new()
	if not _vertices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _vertices
		arrays[Mesh.ARRAY_TEX_UV] = _uv
		arrays[Mesh.ARRAY_TEX_UV2] = _style
		arrays[Mesh.ARRAY_COLOR] = _weights
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		_vertices = PackedVector3Array()
		_uv = PackedVector2Array()
		_style = PackedVector2Array()
		_weights = PackedColorArray()
	return mesh

func _path(c: Vector2i, step: int) -> void:
	var vein := _edge(c,true)
	if vein.is_empty():
		return
	var below := _edge(c+Vector2i(step,-1),true)
	var joint := vein[1]
	var side := PackedVector3Array()
	if step!=0:
		side = _edge(c if step>0 else c+Vector2i.LEFT,false)
		if step<0:
			side.reverse()
	_segment(vein[0],joint,1.,.12 if below.is_empty() and side.is_empty() else 1.)
	if not side.is_empty():
		_segment(joint,side[0],1.,1.)
		_segment(side[0],side[1],1.,.0 if below.is_empty() else 1.)
		joint = side[1]
	if not below.is_empty() and (step==0 or not side.is_empty()):
		_segment(joint,below[0],1.,1.)
	if _rng.randf()<.88:
		_fork(c,vein[1],-step if step!=0 else (1 if _rng.randf()<.5 else -1))

# Contact points run from the metal to the actual edge of the adjacent rock.
func _contacts(c: Vector2i) -> void:
	for direction in [-1,1]:
		var rock := c+Vector2i(direction,0)
		var rail := Vector3(c.x+.5+direction*.34,c.y+.5,.18)
		if _outlines.has(rock):
			var seam := _edge(rock if direction>0 else c,true)
			var tap := seam[0].lerp(seam[1],_rng.randf_range(.35,.65))
			_segment(rail,tap,.9,.83)
			_segment(tap,seam[1],.83,.72)
			_fork(rock if direction>0 else c,seam[1],direction)
		if _outlines.has(c+Vector2i.UP):
			var foot := _edge(c,false)
			rail.y = c.y
			_segment(rail,foot[1 if direction>0 else 0],1.,.85)

func _fork(c: Vector2i, root: Vector3, direction: int) -> void:
	var cell := c if direction>0 else c+Vector2i.LEFT
	var side := _edge(cell,false)
	if side.is_empty():
		return
	if direction<0:
		side.reverse()
	_segment(root,side[0],.78,.74)
	var tip := _edge(c+Vector2i(direction,-1),true)
	var tail := 0. if tip.is_empty() else .55
	# Split at an actual endpoint so a hairline can't detach when the seam bends.
	if _outlines.has(cell):
		var split := side[0].lerp(side[1],_rng.randf_range(.29,.71))
		_segment(side[0],split,.74,.62)
		_segment(split,side[1],.62,tail)
		var end := Vector3(cell.x+_rng.randf_range(.29,.71),cell.y+_rng.randf_range(.35,.69),.18)
		var elbow := split.lerp(end,.48)+Vector3(direction*.12,0.,0.)
		_segment(split,elbow,.62,.44)
		_segment(elbow,end,.44,0.)
	else:
		_segment(side[0],side[1],.74,tail)
	if not tip.is_empty():
		_segment(side[1],tip[0],.55,.47)
		_segment(tip[0],tip[0].lerp(tip[1],_rng.randf_range(.27,.9)),.47,0.)

func _segment(a: Vector3, b: Vector3, start: float, end: float) -> void:
	var length := a.distance_to(b)
	if length<.002:
		return
	var along := a.direction_to(b)
	var across := Vector3(-along.y,along.x,0.)
	var style := Vector2(length,_rng.randf()*153.)
	for q: Vector2 in QUAD:
		var uv := Vector2(lerpf(-PAD,length+PAD,q.x),q.y*PAD)
		var point := a+along*uv.x+across*uv.y
		point.z = .76
		_vertices.append(point)
		_uv.append(uv)
		_style.append(style)
		_weights.append(Color(start,end,0.))
