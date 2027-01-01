extends RefCounted

## A wet cell holds a finite volume between its floor and floor + water[cell].
## Coordinates are in metres, with positive Y pointing towards the surface.
const Catalog = preload("res://arcade/liquid_catalog.gd")
const BELOW := Vector2i(0,-1)
const ABOVE := Vector2i(0,1)
const SIDES := [Vector2i.LEFT,Vector2i.RIGHT]
const NEIGHBORS := [BELOW,ABOVE,Vector2i.LEFT,Vector2i.RIGHT]
const FALL_RATE := 15.0
const LAVA_RATE := 1.45
const LAVA_MIN := .006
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

# Return the same two world-space rectangles for rendering and contact.
# Start at the lowest connected cell, even if the front is still in mid-air.
static func lava_profile(bottom: Vector2i, amounts: Dictionary, rock: Dictionary) -> Array[Rect2]:
	var pool := Rect2()
	var stream := Rect2()
	var c := bottom
	if rock.has(c+BELOW):
		while amounts[c]>=NEAR_FULL and amounts.has(c+ABOVE):
			c += ABOVE
		var height: float = c.y-bottom.y+amounts[c]
		if height>=LAVA_MIN:
			# Keep the last moving film visible above the irregular rock silhouette.
			if height<.15 and (not rock.has(bottom+BELOW+Vector2i.LEFT) or not rock.has(bottom+BELOW+Vector2i.RIGHT)):
				height = .15
			pool = Rect2(bottom.x,bottom.y,1.,height)
		c += ABOVE
	if amounts.has(c):
		var base := pool.end.y if pool.has_area() else float(c.y)
		var volume := 0.
		while amounts.has(c):
			volume += amounts[c]
			c += ABOVE
		var mouth := c+BELOW
		var top: float = mouth.y+amounts[mouth]
		var feed := 0.
		var left := mouth+Vector2i.LEFT
		var right := mouth+Vector2i.RIGHT
		var inlet := 0
		for side in [left,right]:
			if amounts.get(side,0.)>=LAVA_MIN and (rock.has(side+BELOW) or amounts.get(side+BELOW,0.)>=NEAR_FULL):
				feed = maxf(feed,maxf(.15,amounts[side]))
				inlet += side.x-mouth.x
		if feed>0.:
			top = mouth.y+feed
		var density := volume/maxf(.01,top-base)
		if volume>=LAVA_MIN and top>base:
			var width := clampf(sqrt(density)*1.12,.08,1.)
			var offset := (1.-width)*.5*(1+inlet)
			stream = Rect2(bottom.x+offset,base,width,top-base)
	return [pool,stream]

func lava_surface_below(p: Vector2, reach: float) -> float:
	var cell := Vector2i(p.floor())
	while cell.y>=floori(p.y-reach) and not _rock.has(cell):
		if kinds.get(cell,-1)==Catalog.LAVA:
			while water.has(cell+BELOW):
				cell += BELOW
			var pool := lava_profile(cell,water,_rock)[0]
			if pool.has_area() and pool.end.y>=p.y-reach:
				return pool.end.y
			break
		cell += BELOW
	return -INF

func touches_lava(p: Vector2, half: Vector2) -> bool:
	if water.is_empty():
		return false
	var suit := Rect2(p-half,half*2.)
	var lo := Vector2i(suit.position.floor())
	var hi := Vector2i(suit.end.floor())
	for x in range(lo.x,hi.x+1):
		for y in range(hi.y,lo.y-2,-1):
			var cell := Vector2i(x,y)
			if kinds.get(cell,-1)!=Catalog.LAVA:
				continue
			while water.has(cell+BELOW):
				cell += BELOW
			for area in lava_profile(cell,water,_rock):
				if area.has_area() and area.intersects(suit):
					return true
			if cell.y<=lo.y:
				break
	return false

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
	# Drain lava bottom first so a parcel cannot skip multiple cells per tick.
	var lava: Array[Vector2i] = []
	for c: Vector2i in _live:
		if kinds[c]==Catalog.LAVA:
			lava.append(c)
			continue
		var lower := c+BELOW
		if can_hold(lower) and water.get(lower,0.) < 1.:
			_move(c,lower,FALL_RATE*dt)
	lava.sort_custom(func(a: Vector2i,b: Vector2i): return a.y<b.y)
	for c in lava:
		var lower := c+BELOW
		if can_hold(lower) and water.get(lower,0.)<1.:
			var amount: float = water[c]
			var flow := amount*minf(1.,dt*8.)
			_move(c,lower,amount if amount-flow<LAVA_MIN else flow)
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
		var molten: bool = kinds[c]==Catalog.LAVA
		var spill := (LAVA_RATE if molten else SPILL_RATE)*dt
		for i in 2:
			var other: Vector2i = c+SIDES[1-i if flip else i]
			if not can_hold(other):
				continue
			var difference: float = water.get(c,0.) - water.get(other,0.)
			if difference <= 0.:
				continue
			var drain := other+BELOW
			if can_hold(drain) and water.get(drain,0.) < 1.:
				# Keep a lip on the sill instead of emptying it every frame.
				if molten and water[c]>.01:
					_move(c,other,minf(spill,water[c]*dt*6.))
				else:
					_move(c,other,spill)
			elif difference > LEVEL_EPS:
				_move(c,other,minf(difference*.5,spill))
			elif not water.has(other) and _outlet(other,other-c):
				# Carry the last film towards an open drain rather than halving
				# it forever or deleting it as a numerical rounding error.
				_move(c,other,difference)
	# After lateral discharge, close the small void below the free surface
	# before computing head pressure or drawing the next frame.
	for c in lava:
		var lower := c+BELOW
		var fill: float = water.get(lower,0.)
		if fill<=.5 or fill>=1. or not water.has(c):
			continue
		var pouring := false
		for side in SIDES:
			if _rock.has(lower+side) and water.get(c+side,0.)>=LAVA_MIN:
				pouring = true
				break
		if not pouring:
			_move(c,lower,1.-fill)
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
			_move(source,target,minf((high-low)*.5,PRESSURE_RATE*dt*(.16 if kinds[source]==Catalog.LAVA else 1.)))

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
