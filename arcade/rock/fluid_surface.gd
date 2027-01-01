extends Node3D
## Both transparent layers share one batch of vertical strips. No
## per-cell objects or material allocations when the liquid moves.
const STRIDE := 16 # Transform3D rows and four shader parameters
const ABOVE := Vector2i(0,1)
const BELOW := Vector2i(0,-1)
const Burrow = preload("res://arcade/burrow.gd")
# INSTANCE_CUSTOM.x in lagoon.gdshader. Bits above STREAM describe either
# the stream's attachment points or the pool's contact with surrounding water.
const STREAM := 4
const COVERED := 8
const FADE_LEFT := 16
const FADE_RIGHT := 32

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
	# Flags occupy the lower seven bits. The palette index is independent.
	var palette:=PackedVector4Array()
	assert(Burrow.Liquid.Catalog.TYPES.size()<=16)
	for kind in Burrow.Liquid.Catalog.TYPES:
		for key in ["surface","deep","foam"]:
			var rgb:Vector3=kind[key]
			palette.append(Vector4(rgb.x,rgb.y,rgb.z,float(kind.contact>0)))
	palette.resize(48)
	_material.set_shader_parameter("palette",palette)
	_material.set_shader_parameter("lava_index",Burrow.Liquid.Catalog.LAVA)
	for z in [-1.32,1.15]:
		var layer := MultiMeshInstance3D.new()
		layer.position.z = z
		layer.multimesh = _columns
		layer.material_override = _material
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(layer)
	sync(0.,0)


func terrain_changed() -> void:
	# Digging a ceiling can expose a surface without moving any liquid.
	_revision = -1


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
	var count := 0
	for top: Vector2i in _water:
		if _kinds[top]==Burrow.Liquid.Catalog.LAVA:
			if not _water.has(top+BELOW):
				count = _lava_strips(top,count)
			continue
		if _water.has(top+ABOVE):
			continue
		var floor_cell := top
		while floor_cell.y>Burrow.BOTTOM+1 and not _rock.has(floor_cell+BELOW):
			floor_cell += BELOW
		_tops[floor_cell] = maxi(top.y,_tops.get(floor_cell,top.y))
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
			var params := _pool_surface(cell,fill,_kinds[bottom])
			var ceiling := params.y+.135+maxf(0.,maxf(params.z,params.w))
			if int(params.x)&COVERED:
				ceiling = cell.y+1.
			_strip(count,cell.x,base,ceiling,params)
			count += 1
			base = params.y-.06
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
		var flags: int = (_kinds[mouth]<<7)|STREAM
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


func _lava_strips(bottom: Vector2i, count: int) -> int:
	var profile := Burrow.Liquid.lava_profile(bottom,_water,_rock)
	var pool := profile[0]
	var stream := profile[1]
	var flags := Burrow.Liquid.Catalog.LAVA<<7
	if pool.has_area():
		var covered := _rock.has(Vector2i(bottom.x,floori(pool.end.y+.001)))
		var params := Vector4(flags|COVERED if covered else flags,pool.end.y,0.,0.)
		if not covered:
			# Meet the adjacent surface at the same height on both sides of a seam.
			for i in 2:
				var peer := Vector2i(bottom.x+2*i-1,ceili(pool.end.y)-1)
				if not _water.has(peer):
					peer += BELOW
				if not _water.has(peer):
					continue
				while _water.has(peer+BELOW):
					peer += BELOW
				var adjacent := Burrow.Liquid.lava_profile(peer,_water,_rock)[0]
				if adjacent.has_area() and adjacent.end.y>pool.position.y and pool.end.y>adjacent.position.y and absf(adjacent.end.y-pool.end.y)<1.:
					var seam := (adjacent.end.y+pool.end.y)*.5
					if _rock.has(Vector2i(peer.x,floori(seam))) or _rock.has(Vector2i(bottom.x,floori(seam))):
						seam = floorf(seam)
					params[2+i] = seam-pool.end.y
		var margin := .13+maxf(0.,maxf(params.z,params.w))
		_strip(count,bottom.x,pool.position.y,pool.end.y+(.0 if covered else margin),params)
		count += 1
	if stream.has_area():
		_strip(count,bottom.x,stream.position.y-.025,stream.end.y,Vector4(
			flags|STREAM,stream.end.y,stream.get_center().x-bottom.x,stream.size.x*.5))
		count += 1
	return count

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


func _covered(cell: Vector2i, fill: float) -> bool:
	return fill>=Burrow.Liquid.NEAR_FULL and _rock.has(cell+ABOVE)


func _pool_surface(cell: Vector2i, fill: float, kind: int) -> Vector4:
	var level := cell.y+fill
	if _covered(cell,fill):
		return Vector4((kind<<7)|COVERED,level,0.,0.)
	var slope := Vector2.ZERO
	var flags := kind<<7
	for i in 2:
		var adjacent := cell+(Vector2i.LEFT if i==0 else Vector2i.RIGHT)
		var height: float = _water.get(adjacent,0.)
		var covered := _covered(adjacent,height)
		if height>=1.:
			height += float(_water.get(adjacent+ABOVE,0.))
		elif height==0.:
			# The open surface can sit a few centimetres above a full tunnel.
			var lower: float = _water.get(adjacent+BELOW,0.)
			covered = _covered(adjacent+BELOW,lower) and fill<.52
			height = lower-1.
		# Fade a low wave into a submerged passage or a much taller column.
		# Gentle inclines still meet halfway across the shared edge.
		if covered or height-fill>=.78:
			flags |= FADE_LEFT if i==0 else FADE_RIGHT
		elif absf(height-fill)<.78:
			slope[i] = (height-fill)*.5
	return Vector4(flags,level,slope.x,slope.y)
