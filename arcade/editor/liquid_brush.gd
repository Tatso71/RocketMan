extends RefCounted

const Liquid = preload("res://arcade/liquid.gd")
const Catalog = Liquid.Catalog
const FIRST := 130
const ERASE := FIRST - 3
const FILL := FIRST - 2
const DRAIN := FIRST - 1

static func entries() -> Array:
	var rows: Array=[]
	for i in Catalog.TYPES.size():
		rows.append([FIRST+i,Catalog.TYPES[i].label])
	return rows+[[ERASE,"Gomma liquidi"],[FILL,"Riempi cavità"],[DRAIN,"Svuota cavità"]]

static func paintable(world, cell: Vector2i, protected: Dictionary) -> bool:
	return world.liquid.can_hold(cell) and not protected.has(cell) and not world.vents.has(cell) and not world.hazard_positions.get(world.Hazard.RUMBLE,[]).has(Vector2(cell)+Vector2(.5,.5))

# Fill uses the clicked waterline. Draining follows only connected wet cells,
# even above the click. Both preview and application use the very same region.
static func region(world, start: Vector2i, protected: Dictionary, drain: bool) -> Array[Vector2i]:
	var cells: Array[Vector2i]=[]
	var seen: Dictionary={}
	var queue: Array[Vector2i]=[start]
	while not queue.is_empty():
		var c:Vector2i=queue.pop_back()
		if seen.has(c):
			continue
		seen[c]=true
		if drain and not world.liquid.water.has(c):
			continue
		if not drain and c.y>start.y:
			continue
		if not paintable(world,c,protected):
			continue
		cells.append(c)
		for offset:Vector2i in Liquid.NEIGHBORS:
			queue.append(c+offset)
	return cells
