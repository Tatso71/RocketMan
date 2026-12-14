extends RefCounted

# A cell is the unit square above and to the right of its key. Y points up.
const DIRT := 1
const STONE := 2
const CYAN := 3
const GOLD := 4
const CORE := 5
const COMPACT := 6
const BRECCIA := 7
enum Tool { RAY, DASH, BOMB }
const LEFT := -48
const RIGHT := 48
const BOTTOM := -48
const SHAFT := -6.5
const SITES := {"Ocra":"Collina calma","Viridia":"Foresta di micelio","Nox":"Cratere d’ombra"}
const SEEDS := {"Ocra":71,"Viridia":1531,"Nox":4803}
var planet: String
const RUNG := 1.0/3
const Liquid = preload("res://arcade/liquid.gd")
var liquid: Liquid
var cells := {}
var wear := {}
var resisted := {}
var ladders := {}
# Room coordinates use metres with the origin at the bottom left.
# Only the initial shape of each reservoir is fixed.
var falls: Array[Rect2] = [
	Rect2(7.25,-9,1.4,4), Rect2(-20.1,-15,1.4,3), Rect2(9.2,-16,1.4,3),
	Rect2(-6.2,-21,1.4,4), Rect2(24.6,-29,1.4,3), Rect2(-19.1,-34,1.4,3),
	Rect2(3.2,-38,1.4,3), Rect2(34.1,-42,1.4,4), Rect2(-37.1,-41,1.4,3)
]
# A 1.4 m curtain crosses two or three columns. Heights above its lowest
# impact point are shared by the wash volume and both waterfall shaders.
var fall_offsets: Array[Vector3] = []
var pools: Array[Rect2] = [
	Rect2(-13,-10,5,2.4), Rect2(14,-23,6,2.65), Rect2(27,-17,5,2.5),
	Rect2(-29,-25,6,2.5), Rect2(-5,-33,6,2.5), Rect2(17,-42,5,2.5),
	Rect2(-7,-15,5,2.12), Rect2(22,-17,4,2.25)
]
var pool_kinds: Array[int] = [0,0,1,2,0,1,1,2]
var gas_zones: Array[Rect2] = [
	Rect2(5.18,-3.98,3.35,2.58), Rect2(-5.65,-8.98,3.18,2.3),
	Rect2(-17.7,-7.95,3.18,2.5), Rect2(16.1,-9.98,3.8,2.75),
	Rect2(5.25,-15.99,3.0,2.34), Rect2(-13.7,-21,3.6,2.48),
	Rect2(9.23,-22.95,3.4,2.46), Rect2(-21.7,-27.9,3.6,2.75),
	Rect2(18.34,-28.96,3.5,2.6), Rect2(-15.9,-34,3.8,2.54),
	Rect2(-40.5,-41,3.13,2.6), Rect2(5.25,-38,3.44,2.35),
	Rect2(30.3,-42,3.15,3.05), Rect2(-2.2,-46,3.68,2.4)
]

func _init(seed_value := 71, destination := "Ocra") -> void:
	planet = destination
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for x in range(LEFT, RIGHT):
		for y in range(BOTTOM, 0):
			var roll := rng.randf()
			var block := DIRT
			if roll < 0.045:
				block = GOLD
			elif roll < 0.17:
				block = CYAN
			elif roll < 0.41 - y * 0.009:
				block = STONE
			if y == -1:
				block = DIRT
			if x == LEFT or x == RIGHT - 1 or y == BOTTOM:
				block = CORE
			cells[Vector2i(x, y)] = block
	# Cave floors + left and right limits (right, ceiling exclusive).
	_open([
		Rect2i(-8,-4,11,3), Rect2i(-7,-1,1,1), Rect2i(5,-4,6,3),
		Rect2i(-6,-9,8,3), Rect2i(5,-9,5,4), Rect2i(-13,-10,5,4),
		Rect2i(-18,-8,4,3), Rect2i(16,-10,6,4), Rect2i(19,-6,2,1),
		Rect2i(-22,-15,5,3), Rect2i(-16,-15,3,2), Rect2i(-7,-15,5,3),
		Rect2i(5,-16,7,3), Rect2i(22,-17,4,3), Rect2i(27,-17,5,4),
		Rect2i(-29,-25,6,4), Rect2i(-14,-21,6,3), Rect2i(-8,-21,7,4),
		Rect2i(9,-23,4,3), Rect2i(14,-23,6,5), Rect2i(-22,-28,6,3),
		Rect2i(2,-29,4,2), Rect2i(18,-29,5,3), Rect2i(24,-29,4,3),
		Rect2i(-32,-7,4,3), Rect2i(29,-9,4,3), Rect2i(-39,-17,5,3),
		Rect2i(37,-16,4,3), Rect2i(-20,-34,8,3),
		Rect2i(-5,-33,6,4), Rect2i(2,-38,7,3), Rect2i(-41,-41,6,3),
		Rect2i(17,-42,5,4), Rect2i(30,-42,6,4), Rect2i(-3,-46,6,3)
	])
	for cell: Vector2i in [Vector2i(3,-3),Vector2i(4,-4),Vector2i(-1,-5),Vector2i(0,-6),Vector2i(-10,-5),Vector2i(-8,-10),Vector2i(9,-10),Vector2i(4,-7)]:
		if cells.has(cell):
			cells[cell] = CYAN
	cells[Vector2i(3,-4)] = GOLD
	if planet=="Viridia":
		# Mushroom galleries connected by short vertical chimneys.
		_open([Rect2i(-15,-4,8,2),Rect2i(-15,-6,2,4),Rect2i(1,-9,5,3),
			Rect2i(10,-8,6,2),Rect2i(3,-15,3,7),Rect2i(-16,-15,10,2),
			Rect2i(-14,-21,2,6),Rect2i(12,-24,2,8)])
		gas_zones.append(Rect2(-13,-3.98,3,1.94))
		gas_zones.append(Rect2(10.3,-7.98,3.2,1.94))
	elif planet=="Nox":
		# Narrow fissures leading to wider chambers deep in the crater.
		_open([Rect2i(-6,-8,2,4),Rect2i(9,-7,2,4),Rect2i(-6,-13,2,5),
			Rect2i(12,-16,3,9),Rect2i(-11,-22,3,10),Rect2i(-18,-31,10,3),
			Rect2i(3,-29,3,10),Rect2i(18,-36,3,12),Rect2i(-12,-38,15,3)])
	_strata(seed_value)
	liquid = Liquid.new(cells,pools,pool_kinds)
	fall_offsets.resize(falls.size())
	_update_falls()

func _open(rooms: Array[Rect2i]) -> void:
	for r in rooms:
		for x in range(r.position.x,r.end.x):
			for y in range(r.position.y,r.end.y):
				cells.erase(Vector2i(x,y))

# Short seams outside the introductory route. Leave all reservoirs, ladders,
# crystal deposits and the permanent perimeter intact.
func _strata(seed_value: int) -> void:
	var strata := RandomNumberGenerator.new()
	strata.seed = seed_value+917
	for y in range(-9,BOTTOM+2,-5):
		for x in range(LEFT+3,RIGHT-5,8):
			var start := Vector2i(x+strata.randi_range(0,3),y-strata.randi_range(0,2))
			var material := BRECCIA
			if y<=-14 and strata.randf()<.58:
				material = COMPACT
			if y<=-19 and strata.randf()<.24:
				material = CORE
			for i in strata.randi_range(2,4):
				var c := start+Vector2i(i,0)
				if c.x>=-3 and c.x<=20 and c.y>=-24:
					continue
				# Keep the introductory diving basin drainable with a star bomb.
				if pools[1].grow(5.).has_point(Vector2(c)):
					continue
				if cells.get(c) in [DIRT,STONE]:
					cells[c] = material
	# Two optional side passages demonstrate each tool near the landing site.
	for c: Vector2i in [Vector2i(-9,-4),Vector2i(-9,-3),Vector2i(11,-3),Vector2i(11,-4)]:
		if cells.get(c) in [DIRT,STONE]:
			cells[c] = BRECCIA if c.x<0 else COMPACT

func _update_falls() -> void:
	for i in falls.size():
		var area := falls[i]
		var top := floori(area.end.y)
		var left := floori(area.position.x)
		var width := ceili(area.end.x)-left
		var stops := Vector3.ZERO
		var lowest := top
		for j in width:
			var y := top
			while y>BOTTOM+1 and not cells.has(Vector2i(left+j,y-1)):
				y -= 1
			stops[j] = y
			lowest = mini(lowest,y)
		if width==2:
			stops.z = stops.y
		fall_offsets[i] = stops-Vector3.ONE*lowest
		falls[i] = Rect2(area.position.x,lowest,area.size.x,top-lowest)

func wet(p: Vector2) -> bool:
	return liquid.sample(p)>=0

func shower(p: Vector2) -> bool:
	for i in falls.size():
		var fall := falls[i]
		if fall.has_point(p) and p.y>=fall.position.y+fall_offsets[i][floori(p.x)-floori(fall.position.x)]:
			return true
	return false

func cloud(p: Vector2) -> int:
	for i in gas_zones.size():
		var area := gas_zones[i]
		var radial := (p-area.get_center())*2.0/area.size
		if radial.length_squared() <= 1.0:
			return i%2+1
	return 0

func fixed_ladder(c: Vector2i) -> bool:
	return c.x == floori(SHAFT) and c.y>=-4 and c.y<0

func rung(c: Vector2i) -> bool:
	return fixed_ladder(c) or ladders.has(c)

func ladder_cell(c: Vector2i) -> bool:
	return c.x>LEFT and c.x<RIGHT-1 and c.y<0 and c.y>BOTTOM and not cells.has(c) and not wet(Vector2(c)+Vector2(.5,.5))

# Fill a single connected shaft for free. A second press recovers the
# player-built rungs, never the ladder attached to the ship.
func toggle_ladder(p: Vector2) -> int:
	var c := Vector2i(p.floor())
	if c.y>=0 and p.y<1.1:
		c.y = -1
	if not ladder_cell(c):
		return 0
	var bottom := c
	while ladder_cell(bottom+Vector2i.UP):
		bottom += Vector2i.UP
	var span: Array[Vector2i] = []
	var complete := true
	while ladder_cell(bottom):
		if not fixed_ladder(bottom):
			span.append(bottom)
			complete = complete and ladders.has(bottom)
		bottom += Vector2i.DOWN
	for key in span:
		if complete:
			ladders.erase(key)
		else:
			ladders[key] = true
	return -span.size() if complete else span.size()

func solid(p: Vector2) -> bool:
	return cells.has(Vector2i(p.floor()))

func blocked(p: Vector2, half: Vector2) -> bool:
	if p.x - half.x < LEFT + 1 or p.x + half.x > RIGHT - 1 or p.y + half.y > 8.0:
		return true
	var lo := Vector2i((p - half + Vector2.ONE * 0.0001).floor())
	var hi := Vector2i((p + half - Vector2.ONE * 0.0001).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			if cells.has(Vector2i(x,y)):
				return true
	return false

# Fixed simulation steps are much shorter than a cell. Snap to the nearest
# clear position, including when a freshly dug passage is just one metre wide.
func slide(p: Vector2, delta: Vector2, half: Vector2) -> Vector2:
	if not blocked(p + delta, half):
		return p + delta
	var t := 0.0
	var step := 0.5
	for i in 12:
		if not blocked(p + delta * (t + step), half):
			t += step
		step *= 0.5
	return p + t * delta

func reach(p: Vector2, dir: Vector2, distance: float, target: Variant = null) -> float:
	# Visit each crossed cell at its entry face. A fixed stride can skip a
	# corner entirely, or put the end of the beam inside the next block.
	var cell := Vector2i(p.floor())
	var step := Vector2i(dir.sign())
	var dx := absf(1./dir.x) if step.x else INF
	var dy := absf(1./dir.y) if step.y else INF
	var x := absf((cell.x+int(step.x>0)-p.x)/dir.x) if step.x else INF
	var y := absf((cell.y+int(step.y>0)-p.y)/dir.y) if step.y else INF
	var d := 0.0
	while d < distance:
		if cells.has(cell):
			# When checking exposure, the target rock itself is allowed.
			return distance if cell==target else d
		d = minf(x,y)
		if x==y and cells.has(cell+Vector2i(step.x,0)) and cells.has(cell+Vector2i(0,step.y)):
			# Two touching solid corners leave no opening for a diagonal.
			return minf(distance,d)
		if x==d:
			cell.x += step.x
			x += dx
		if y==d:
			cell.y += step.y
			y += dy
	return distance

func clear_path(a: Vector2, b: Vector2, target: Variant = null) -> bool:
	var distance := a.distance_to(b)
	return reach(a,a.direction_to(b),distance,target)>=distance

func required_hits(kind: int, tool: Tool, level: int) -> int:
	if kind==CORE:
		return 0
	if kind==BRECCIA:
		return 1 if tool==Tool.BOMB else 0
	if kind==COMPACT:
		return maxi(1,5-level) if tool==Tool.RAY and level>=2 else 0
	if kind==STONE:
		if tool==Tool.DASH:
			return 0
		return 2 if tool==Tool.RAY and level==1 else 1
	return 1

func _shielded(at: Vector2, cell: Vector2i, breaking: Dictionary) -> bool:
	var delta := Vector2(cell)+Vector2(.5,.5)-at
	var steps := ceili(delta.length()*10.)
	for i in steps:
		var sample := Vector2i((at+delta*(float(i)/steps)).floor())
		if sample==cell:
			break
		if cells.has(sample) and not breaking.has(sample):
			return true
	return false

func carve(at: Vector2, radius: float, forward := Vector2.ZERO, tool := Tool.BOMB, level := 1, source := Vector2.INF) -> Dictionary:
	resisted.clear()
	if tool==Tool.RAY and (forward==Vector2.ZERO or not source.is_finite()):
		return {}
	var targets := {}
	var breaking := {}
	var corner := Vector2i(at.floor())
	var n := ceili(radius + 1.0)
	for x in range(corner.x-n, corner.x+n+1):
		for y in range(corner.y-n, corner.y+n+1):
			var c := Vector2i(x,y)
			var kind: int = cells.get(c,0)
			if not kind:
				continue
			var offset := Vector2(c) + Vector2(0.5,0.5) - at
			if forward == Vector2.ZERO:
				if offset.length() > radius:
					continue
			else:
				# Sweep a broad corridor, leaving a flat traversable floor.
				var side := absf(offset.cross(forward))
				var along := offset.dot(forward)
				if along < -0.75 or along > radius or side > 1.04:
					continue
				if tool==Tool.RAY:
					# Keep the corridor wide, but only touch cells intersecting
					# the impact plane and exposed before this pulse broke anything.
					var half_span := .5*(absf(forward.x)+absf(forward.y))
					if along<=-half_span+.0001 or along>half_span+.0001:
						continue
					if not clear_path(source,Vector2(c)+Vector2(.5,.5),c):
						continue
			var hits := required_hits(kind,tool,level)
			targets[c] = hits
			if hits>0 and wear.get(c,0)+1>=hits:
				breaking[c] = true
	# Evaluate occlusion against one snapshot, independent of iteration order.
	var removed := {}
	for c: Vector2i in targets:
		if tool!=Tool.RAY and _shielded(at,c,breaking):
			continue
		if breaking.has(c):
			removed[c] = cells[c]
		else:
			if targets[c]>0:
				wear[c] = wear.get(c,0)+1
			resisted[c] = cells[c]
	for c in removed:
		cells.erase(c)
		wear.erase(c)
	if not removed.is_empty():
		_update_falls()
		liquid.wake()
	return removed
