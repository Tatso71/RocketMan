extends RefCounted
## Navigation for Robbie's tutorial demonstrations. Cell centres keep the
## robot clear of rock at corners and let it travel through open shafts.
const Map = preload("res://arcade/burrow.gd")
const Half := Vector2(.24,.23)
const REGION := Rect2i(-12,-10,21,19)
const SPEED := 4.8
var order := -1
var target_cell := Vector2i.ZERO
var route := PackedVector2Array()
var station := Vector2.INF
var ready := false
var age := 0.
var retry_in := 0.
var invalid_time := 0.
var facing := 1.

func reset() -> void:
	order = -1
	route.clear()
	station = Vector2.INF
	ready = false
	age = 0.
	retry_in = 0.
	invalid_time = 0.

func step(s, lesson: int, target: Vector2, preferred: Vector2, dt: float) -> void:
	if not target.is_finite() or not preferred.is_finite():
		reset()
		return
	var cell := Vector2i(target.floor())
	if lesson!=order:
		reset()
		order = lesson
	target_cell = cell
	var world = s.world
	if ready:
		var invalid: bool = world.blocked(s.buddy,Half) or s.buddy.distance_to(target)>4.8 \
			or not world.clear_path(s.buddy,target,cell)
		invalid_time = invalid_time+dt if invalid else 0.
		if invalid_time>=.4:
			ready = false
			station = Vector2.INF
			invalid_time = 0.
	retry_in = maxf(0.,retry_in-dt)
	if not ready and route.is_empty() and retry_in<=0.:
		_plan(world,s.buddy,target,preferred)
		retry_in = .5 if route.is_empty() else 0.
	if route.is_empty():
		if ready:
			age += dt
		return
	var distance := SPEED*dt
	while distance>.0001 and not route.is_empty():
		var next := route[0]
		var delta: Vector2 = next-s.buddy
		var length := delta.length()
		if length<.015:
			s.buddy = next
			route.remove_at(0)
			continue
		var movement := delta*minf(1.,distance/length)
		var moved: Vector2 = world.slide(s.buddy,movement,Half)
		if moved.distance_to(s.buddy+movement)>.025:
			route.clear()
			station = Vector2.INF
			return
		if absf(movement.x)>.001:
			facing = signf(movement.x)
		s.buddy = moved
		distance -= minf(length,distance)
		if s.buddy.distance_to(next)<.015:
			s.buddy = next
			route.remove_at(0)
	if route.is_empty() and station.is_finite() and s.buddy.distance_to(station)<.03:
		ready = true
		age = 0.
		if absf(target.x-s.buddy.x)>.15:
			facing = signf(target.x-s.buddy.x)

func _plan(world, from: Vector2, target: Vector2, preferred: Vector2) -> void:
	var start := Vector2i(from.floor())
	if not REGION.has_point(start):
		return
	var queue: Array[Vector2i] = [start]
	var parent := {start:start}
	var index := 0
	var best := INF
	var goal := start
	var found := false
	while index<queue.size():
		var cell := queue[index]
		index += 1
		var center := Vector2(cell)+Vector2(.5,.5)
		var score := center.distance_squared_to(preferred)
		if score<best and center.distance_to(target)<=4.5 and center.distance_to(target)>.55 and world.clear_path(center,target,Vector2i(target.floor())):
			best = score
			goal = cell
			found = true
		for direction: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var neighbor := cell+direction
			if not REGION.has_point(neighbor) or parent.has(neighbor):
				continue
			var point := Vector2(neighbor)+Vector2(.5,.5)
			if world.blocked(point,Half):
				continue
			parent[neighbor] = cell
			queue.append(neighbor)
	if not found:
		return
	station = Vector2(goal)+Vector2(.5,.5)
	var cursor := goal
	while cursor!=start:
		route.insert(0,Vector2(cursor)+Vector2(.5,.5))
		cursor = parent[cursor]
	route.insert(0,Vector2(start)+Vector2(.5,.5))
