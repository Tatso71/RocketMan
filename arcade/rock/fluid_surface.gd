extends Node3D
## Both transparent layers share one batch of vertical strips. No
## per-cell objects or material allocations when the liquid moves.
const STRIDE := 16 # Transform3D rows and four shader parameters
const ABOVE := Vector2i(0,1)
const BELOW := Vector2i(0,-1)
const Burrow = preload("res://arcade/burrow.gd")

var _water: Dictionary
var _kinds: Dictionary
var _rock: Dictionary
var _revision := -1
var _columns := MultiMesh.new()
var _material := ShaderMaterial.new()
var _data := PackedFloat32Array()
var _tops := {}


func setup(water: Dictionary, kinds: Dictionary, rock: Dictionary) -> void:
	_water = water
	_kinds = kinds
	_rock = rock
	_columns.transform_format = MultiMesh.TRANSFORM_3D
	_columns.use_custom_data = true
	_columns.mesh = QuadMesh.new()
	_material.shader = preload("res://arcade/rock/lagoon.gdshader")
	for z in [-1.32,1.15]:
		var layer := MultiMeshInstance3D.new()
		layer.position.z = z
		layer.multimesh = _columns
		layer.material_override = _material
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(layer)
	sync(0.,0)


func sync(t: float, revision: int) -> void:
	if revision != _revision:
		_rebuild()
		_revision = revision
	if visible:
		_material.set_shader_parameter("clock", t)


func _rebuild() -> void:
	visible = not _water.is_empty()
	if not visible:
		return
	if _columns.instance_count < _water.size():
		_columns.instance_count = maxi(16,nearest_po2(_water.size()))
		_data.resize(_columns.instance_count * STRIDE)
	# Group by rock floor, including gaps between drops in the same drain.
	# A solid ledge is the only thing that starts a separate column.
	_tops.clear()
	for top: Vector2i in _water:
		if _water.has(top+ABOVE):
			continue
		var floor_cell := top
		while floor_cell.y>Burrow.BOTTOM+1 and not _rock.has(floor_cell+BELOW):
			floor_cell += BELOW
		_tops[floor_cell] = maxi(top.y,_tops.get(floor_cell,top.y))
	var count := 0
	for bottom: Vector2i in _tops:
		var mouth := Vector2i(bottom.x,_tops[bottom])
		var cell := bottom
		var base := float(bottom.y)
		# Only the supported pool gets a reflective free surface.
		if _water.has(cell):
			# Small cavities in a draining pool merge into its rippling surface.
			while _water[cell]>=.78 and _water.has(cell+ABOVE):
				cell += ABOVE
			var fill: float = _water[cell]
			var level := cell.y+fill
			var left := _slope(cell+Vector2i.LEFT,fill)
			var right := _slope(cell+Vector2i.RIGHT,fill)
			_strip(count,cell.x,base,level+.135+maxf(0.,maxf(left,right)),Vector4(_kinds[bottom],level,left,right))
			count += 1
			base = level-.06
			cell += ABOVE
			if cell.y>mouth.y:
				continue
		# A falling stack is one ribbon, including the leading and trailing
		# partial cells. Width follows volume, never the number of row seams.
		var volume := 0.
		var top: float = mouth.y+_water[mouth]
		while cell.y<=mouth.y:
			volume += _water.get(cell,0.)
			cell += ABOVE
		if volume<.01:
			continue
		# Join streams across wide openings. Also flare the mouth where a
		# neighbouring pool feeds a narrow drain from the side.
		var flags: int = _kinds[mouth]+4
		for side in [Vector2i.LEFT,Vector2i.RIGHT]:
			var edge: Vector2i = mouth+side
			var bed := edge
			while _water.has(bed):
				bed += BELOW
			if bed!=edge and _rock.has(bed):
				flags += 32 if side==Vector2i.LEFT else 64
				top = maxf(top,edge.y+_water[edge])
		var height := maxf(.36,top-base)
		var density := minf(1.,volume/height)
		var middle := Vector2i(bottom.x,floori(base+height*.5))
		if _water.has(middle+Vector2i.LEFT) or (_water.has(mouth+Vector2i.LEFT) and (flags & 32)==0):
			flags += 8
		if _water.has(middle+Vector2i.RIGHT) or (_water.has(mouth+Vector2i.RIGHT) and (flags & 64)==0):
			flags += 16
		_strip(count,bottom.x,base,base+height,Vector4(flags,base+height,base,density))
		count += 1
	_columns.buffer = _data
	_columns.visible_instance_count = count


func _strip(index: int, x: int, bottom: float, top: float, params: Vector4) -> void:
	var i := index*STRIDE
	_data[i] = 1.
	_data[i+3] = x+.5
	_data[i+5] = top-bottom
	_data[i+7] = .5*(top+bottom)
	_data[i+10] = 1.
	_data[i+12] = params.x
	_data[i+13] = params.y
	_data[i+14] = params.z
	_data[i+15] = params.w


func _slope(adjacent: Vector2i, fill: float) -> float:
	# Meet the neighbour halfway on gentle inclines, including when a
	# difference of a few centimetres crosses an integer row boundary.
	var height: float = _water.get(adjacent,0.)
	if height >= 1.:
		height += float(_water.get(adjacent+ABOVE,0.))
	elif height == 0.:
		height = float(_water.get(adjacent+BELOW,0.)) - 1.
	return (height-fill)*.5 if absf(height-fill) < .78 else 0.
