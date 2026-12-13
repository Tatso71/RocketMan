extends RefCounted

# A cell is the unit square above and to the right of its key. Y points up.
const DIRT := 1
const STONE := 2
const CYAN := 3
const GOLD := 4
const CORE := 5
const LEFT := -48
const RIGHT := 48
const BOTTOM := -48
const SHAFT := -6.5
const RUNG := 1.0/3
const Liquid = preload("res://arcade/liquid.gd")
var liquid: Liquid
var cells := {}
var ladders := {}
# Room coordinates use metres with the origin at the bottom left.
# Only the initial shape of each reservoir is fixed.
var falls: Array[Rect2] = [
	Rect2(7.25,-9,1.4,4), Rect2(-20.1,-15,1.4,3), Rect2(9.2,-16,1.4,3),
	Rect2(-6.2,-21,1.4,4), Rect2(24.6,-29,1.4,3), Rect2(-19.1,-34,1.4,3),
	Rect2(3.2,-38,1.4,3), Rect2(34.1,-42,1.4,4), Rect2(-37.1,-41,1.4,3)
]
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

func _init(seed_value := 71) -> void:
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
	for r: Rect2i in [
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
	]:
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				cells.erase(Vector2i(x, y))
	for cell: Vector2i in [Vector2i(3,-3),Vector2i(4,-4),Vector2i(-1,-5),Vector2i(0,-6),Vector2i(-10,-5),Vector2i(-8,-10),Vector2i(9,-10),Vector2i(4,-7)]:
		if cells.has(cell):
			cells[cell] = CYAN
	cells[Vector2i(3,-4)] = GOLD
	liquid = Liquid.new(cells,pools,pool_kinds)

func wet(p: Vector2) -> bool:
	return liquid.sample(p)>=0

func shower(p: Vector2) -> bool:
	for fall in falls:
		if fall.has_point(p):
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

func reach(p: Vector2, dir: Vector2, distance: float) -> float:
	var d := 0.0
	while d < distance:
		if solid(p + dir * d):
			return d
		d += 0.075
	return distance

func clear_path(a: Vector2, b: Vector2) -> bool:
	return reach(a, a.direction_to(b), a.distance_to(b)) >= a.distance_to(b)

func carve(at: Vector2, radius: float, forward := Vector2.ZERO) -> Dictionary:
	var removed := {}
	var corner := Vector2i(at.floor())
	var n := ceili(radius + 1.0)
	for x in range(corner.x-n, corner.x+n+1):
		for y in range(corner.y-n, corner.y+n+1):
			var c := Vector2i(x,y)
			var kind: int = cells.get(c,0)
			if not kind or kind == CORE:
				continue
			var offset := Vector2(c) + Vector2(0.5,0.5) - at
			if forward == Vector2.ZERO:
				if offset.length() > radius:
					continue
			else:
				# Sweep a broad corridor, leaving a flat traversable floor.
				var side := absf(offset.cross(forward))
				if offset.dot(forward) < -0.75 or offset.dot(forward) > radius or side > 1.04:
					continue
			removed[c] = kind
			cells.erase(c)
	if not removed.is_empty():
		liquid.wake()
	return removed
