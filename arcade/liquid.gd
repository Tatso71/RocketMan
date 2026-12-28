extends RefCounted

## A wet cell holds a finite volume between its floor and floor + water[cell].
## Coordinates are in metres, with positive Y pointing towards the surface.
const Catalog = preload("res://arcade/liquid_catalog.gd")
const BELOW := Vector2i(0,-1)
const ABOVE := Vector2i(0,1)
const SIDES := [Vector2i.LEFT,Vector2i.RIGHT]
const NEIGHBORS := [BELOW,ABOVE,Vector2i.LEFT,Vector2i.RIGHT]
const FALL_RATE := 15.0
const SPILL_RATE := 5.4
const PRESSURE_RATE := 4.2
const LEVEL_EPS := 0.000002
# Local averaging approaches a full pipe asymptotically. Complete its last
# fraction by pressure from the higher end before pushing the outlet upward.
const NEAR_FULL := .99

var water := {}
var kinds := {}
var revision := 0
var _rock: Dictionary
var _reverse := false
var _live := []
var _moved := {}

func _init(cells: Dictionary, pools: Array[Rect2], pool_kinds: Array[int]) -> void:
	_rock = cells
	for i in pools.size():
		var r := pools[i]
		for x in range(floori(r.position.x),ceili(r.end.x)):
			for y in range(floori(r.position.y),ceili(r.end.y)):
				var c := Vector2i(x,y)
				if not can_hold(c):
					continue
				var width := minf(x+1.,r.end.x) - maxf(x,r.position.x)
				var height := minf(y+1.,r.end.y) - maxf(y,r.position.y)
				if width*height > 0.:
					water[c] = minf(1.,water.get(c,0.)+width*height)
					kinds[c] = Catalog.mix_kind(kinds.get(c,pool_kinds[i]),pool_kinds[i])
	_live = _mix(water.keys())
	if not water.is_empty():
		revision = 1

func can_hold(c: Vector2i) -> bool:
	return c.x >= -47 and c.x <= 46 and c.y >= -47 and c.y < 0 and not _rock.has(c)

func sample(p: Vector2) -> int:
	var c := Vector2i(p.floor())
	return kinds[c] if p.y-c.y < water.get(c,0.) else -1

func set_cell(cell: Vector2i, kind: int, amount := 1.) -> void:
	if kind<0 or amount<=0.:
		water.erase(cell)
		kinds.erase(cell)
	elif can_hold(cell):
		water[cell]=minf(1.,amount)
		kinds[cell]=kind

func start_flow() -> void:
	_reverse=false
	var seeds:=water.keys()
	seeds.sort()
	_live=_mix(seeds)
	revision+=1

func active() -> bool:
	return not _live.is_empty()

func wake() -> void:
	_live = water.keys()

func step(dt: float) -> void:
	if _live.is_empty() or dt <= 0.:
		return
	_moved.clear()
	# Work from the last frame's wet frontier so the liquid cannot cross
	# an arbitrary number of dry tiles during a single frame.
	for c: Vector2i in _live:
		var lower := c+BELOW
		if can_hold(lower) and water.get(lower,0.) < 1.:
			_move(c,lower,FALL_RATE*dt)
	# Alternate the first side visited to avoid favouring one direction.
	_reverse = not _reverse
	for c: Vector2i in _live:
		if not water.has(c):
			continue
		var lower := c+BELOW
		if can_hold(lower) and water.get(lower,0.) < 1.:
			continue
		# A residual film follows one outlet even if drains exist on both
		# sides. Reversing it every frame would strand it between the drains.
		var flip: bool = _reverse and water[c] > LEVEL_EPS
		for i in 2:
			var other: Vector2i = c+SIDES[1-i if flip else i]
			if not can_hold(other):
				continue
			var difference: float = water.get(c,0.) - water.get(other,0.)
			if difference <= 0.:
				continue
			var drain := other+BELOW
			if can_hold(drain) and water.get(drain,0.) < 1.:
				_move(c,other,SPILL_RATE*dt)
			elif difference > LEVEL_EPS:
				_move(c,other,minf(difference*.5,SPILL_RATE*dt))
			elif not water.has(other) and _outlet(other,other-c):
				# Carry the last film towards an open drain rather than halving
				# it forever or deleting it as a numerical rounding error.
				_move(c,other,difference)
	_pressure(dt)
	if not _moved.is_empty():
		_live = _mix(_moved.keys())
		revision += 1
	else:
		_live.clear()

func _outlet(c: Vector2i, direction: Vector2i) -> bool:
	while can_hold(c) and not water.has(c):
		var lower := c+BELOW
		if can_hold(lower) and water.get(lower,0.) < 1.:
			return true
		c += direction
	return false

func _move(source: Vector2i, target: Vector2i, limit: float) -> void:
	var available: float = water[source]
	var occupied: float = water.get(target,0.)
	var amount := minf(limit,minf(available,1.-occupied))
	if amount <= 0.:
		return
	var kind := Catalog.mix_kind(kinds[source],kinds.get(target,kinds[source]))
	water[target] = occupied+amount
	kinds[target] = kind
	_moved[target] = true
	if amount == available:
		water.erase(source)
		kinds.erase(source)
		# A drained neck can leave separate active shores on either side.
		for offset: Vector2i in NEIGHBORS:
			if water.has(source+offset):
				_moved[source+offset] = true
	else:
		water[source] = available-amount
		kinds[source] = kind
		_moved[source] = true

## Transfer pressure through a full, submerged passage. Compare the free
## surfaces above its connected columns. A dry sill cannot act as a siphon.
func _pressure(dt: float) -> void:
	var seen := {}
	for start: Vector2i in _live:
		if seen.has(start) or water.get(start,0.) < NEAR_FULL:
			continue
		var queue: Array[Vector2i] = [start]
		seen[start] = true
		var high := -INF
		var low := INF
		var source := start
		var target := start
		var n := 0
		while n < queue.size():
			var c := queue[n]
			n += 1
			for offset: Vector2i in NEIGHBORS:
				var other := c+offset
				if not seen.has(other) and water.get(other,0.) >= NEAR_FULL:
					seen[other] = true
					queue.append(other)
			var above := c+ABOVE
			if water[c] < 1. and c.y+water[c] < low:
				low = c.y+water[c]
				target = c
			if not can_hold(above) or water.get(above,0.) >= NEAR_FULL:
				continue
			var height: float = c.y + water[c] + water.get(above,0.)
			if height > high:
				high = height
				source = above if water.has(above) else c
			if height < low and water[c] == 1.:
				low = height
				target = above
		if high-low > LEVEL_EPS and source != target:
			_move(source,target,minf((high-low)*.5,PRESSURE_RATE*dt))

## All face-connected liquid mixes. The winning material stays in each parcel
## after it separates. Only these components need another step until excavation.
func _mix(seeds: Array) -> Array:
	var seen := {}
	for start: Vector2i in seeds:
		if seen.has(start) or not water.has(start):
			continue
		var queue: Array[Vector2i] = [start]
		seen[start] = true
		var kind: int = kinds[start]
		var i := 0
		while i < queue.size():
			var c := queue[i]
			i += 1
			for offset: Vector2i in NEIGHBORS:
				var other := c+offset
				if water.has(other) and not seen.has(other):
					seen[other] = true
					queue.append(other)
					kind = Catalog.mix_kind(kind,kinds[other])
		for c in queue:
			kinds[c] = kind
	return seen.keys()
