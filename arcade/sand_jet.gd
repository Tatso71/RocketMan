extends RefCounted
## Anchor is the lowest cell at a horizontal source or centre cell of a vertical source.
## Vector3i stores direction, maximum reach and width. World Y increases upwards.
const DIRECTIONS := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]
const LABELS := ["← Sinistra","→ Destra","↑ Alto","↓ Basso"]
const MAX_WIDTH := 4
const MAX_LENGTH := 24

var area: Rect2
var mouth: Vector2
var axis: Vector2i
var inset: float
var width: int
var reach: int
var first: Vector2i
var offset: float
var stops := PackedFloat32Array([0.,0.,0.,0.,0.])

func _init(anchor: Vector2i, settings: Vector3i) -> void:
	axis = DIRECTIONS[settings.x]
	reach = settings.y
	width = settings.z
	inset = .42 if axis.x else .18
	var start := Vector2(anchor)
	if axis.x:
		start.x -= reach-1 if axis.x<0 else 0
		area = Rect2(start,Vector2(reach,width))
	else:
		start.x -= (width-1)*.5
		start.y -= reach-1 if axis.y<0 else 0
		area = Rect2(start,Vector2(width,reach))
	mouth = area.get_center()-Vector2(axis)*(reach*.5-inset)
	first = Vector2i(start.floor())
	if axis.x:
		first.x = anchor.x
	else:
		first.y = anchor.y
		offset = start.x-first.x

func valid(world) -> bool:
	return area.position.x>=world.LEFT and area.end.x<=world.RIGHT and area.position.y>=world.BOTTOM and area.end.y<=0.

# Clip each parallel strip independently. Even-width columns have two half-cell edges.
func trace(cells: Dictionary) -> void:
	var cross_axis := Vector2i.DOWN if axis.x else Vector2i.RIGHT
	for i in ceili(width+offset):
		var cell := first+cross_axis*i
		var distance := 0
		while distance<reach and not cells.has(cell):
			distance += 1
			cell += axis
		stops[i] = distance

func strip(i: int, fraction := 1.) -> Rect2:
	var length := minf(stops[i],reach*fraction)
	var low := maxf(0.,i-offset)
	var side := minf(width,i+1.-offset)-low
	var p := area.position
	if axis.x:
		return Rect2(p+Vector2(reach-length if axis.x<0 else 0.,low),Vector2(length,side))
	return Rect2(p+Vector2(low,reach-length if axis.y<0 else 0.),Vector2(side,length))
