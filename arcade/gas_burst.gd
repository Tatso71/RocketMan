extends RefCounted
## Prepared gas has a lifetime and line of sight. Only natural pockets
## contain the samples that an intake can remove.

const LIFETIME := 4.
var center: Vector2
var color: int
var radius: float
var age := 0.

func _init(at: Vector2, kind: int, reach: float) -> void:
	center = at
	color = kind
	radius = reach

func covers(world, point: Vector2) -> bool:
	return age<LIFETIME and center.distance_squared_to(point)<=radius*radius and world.clear_path(center,point)
