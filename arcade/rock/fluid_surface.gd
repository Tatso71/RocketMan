extends Node3D
## Both transparent layers share one batch of vertical strips. No
## per-cell objects or material allocations when the liquid moves.
const STRIDE := 16 # Transform3D rows and four shader parameters
const ABOVE := Vector2i(0,1)
const BELOW := Vector2i(0,-1)

var _water: Dictionary
var _kinds: Dictionary
var _revision := -1
var _columns := MultiMesh.new()
var _material := ShaderMaterial.new()
var _data := PackedFloat32Array()


func setup(water: Dictionary, kinds: Dictionary) -> void:
	_water = water
	_kinds = kinds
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
	var count := 0
	for top: Vector2i in _water:
		var fill: float = _water[top]
		if fill >= 1. and _water.has(top + ABOVE):
			continue
		var level := top.y + fill
		var left := _slope(top + Vector2i.LEFT,fill)
		var right := _slope(top + Vector2i.RIGHT,fill)
		var kind: int = _kinds.get(top,0)
		# Extend only the top strip for the crest. Prevent two separated
		# layers from drawing over each other in a partially filled shaft.
		var ceiling := level + .135 + maxf(0.,maxf(left,right))
		var flow := 0
		if _water.has(top + ABOVE):
			# Consecutive partially filled parcels move down a shaft.
			# Show a jet in the gap and a splash where it enters the pool.
			ceiling = top.y + 1.
			var under_water: bool = _water.get(top + BELOW,0.) >= 1.
			var side_pool: bool = _water.has(top+Vector2i.LEFT) or _water.has(top+Vector2i.RIGHT)
			flow = 2 if under_water or side_pool else 1
		var p := top
		# A partial cell below a gap starts its own free surface. A change
		# of chemistry splits the mesh only, preserving depth and waves.
		while true:
			var under := p + BELOW
			var next: int = _kinds.get(under,0)
			var end: bool = _water.get(under,0.) < 1.
			if end or next != kind:
				var i := count * STRIDE
				_data[i] = 1.
				_data[i+3] = p.x + .5
				_data[i+5] = ceiling - p.y
				_data[i+7] = .5 * (ceiling + p.y)
				_data[i+10] = 1.
				_data[i+12] = kind + 4*flow
				_data[i+13] = level
				_data[i+14] = left
				_data[i+15] = right
				count += 1
				ceiling = p.y
				kind = next
			if end:
				break
			p = under
	_columns.buffer = _data
	_columns.visible_instance_count = count


func _slope(adjacent: Vector2i, fill: float) -> float:
	# Meet the neighbour halfway on gentle inclines, including when a
	# difference of a few centimetres crosses an integer row boundary.
	var height: float = _water.get(adjacent,0.)
	if height >= 1.:
		height += float(_water.get(adjacent+ABOVE,0.))
	elif height == 0.:
		height = float(_water.get(adjacent+BELOW,0.)) - 1.
	return (height-fill)*.5 if absf(height-fill) < .3 else 0.
