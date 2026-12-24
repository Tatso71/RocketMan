extends RefCounted

# Each stop automatically restores the installed capacity after Cenere.
const CAPACITIES := [3,4,5,6]
var level := 1:
	set(value):
		level = clampi(value,1,CAPACITIES.size())
var charged := true
var capacity: int:
	get: return CAPACITIES[level-1]
var charge: int:
	get: return capacity if charged else 0

func _init(ready := true) -> void:
	charged = ready

func permits(cost: int) -> bool:
	return cost>0 and cost<=charge

func gauge() -> String:
	return "%d/%d"%[charge,capacity]
