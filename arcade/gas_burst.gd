extends RefCounted
## Prepared gas expires. Scorpion gas persists. Only natural pockets
## contain the samples that an intake can remove.

const YELLOW := 3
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
	return (color==YELLOW or age<LIFETIME) and center.distance_squared_to(point)<=radius*radius and world.clear_path(center,point)
