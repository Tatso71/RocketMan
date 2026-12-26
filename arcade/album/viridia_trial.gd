extends "res://arcade/ocra.gd"
## Playtest only. Leave the published map and the encounter profile untouched.
func _ready() -> void:
	destination = "Viridia"
	map_preview = true
	super()
	s.world.sticker_packs[Vector2i(-1,-1)] = 3
	s.world.cells[Vector2i(-1,-1)] = Rush.Burrow.DIRT
	s.world.cells[Vector2i(-1,-2)] = Rush.Burrow.DIRT
	s.world.sticker_packs[Vector2i(2,-1)] = 4
	s.world.cells[Vector2i(2,-1)] = Rush.Burrow.DIRT
	s.world.cells[Vector2i(2,-2)] = Rush.Burrow.DIRT
	s.levels.cargo = 2
	s.belt.discover("sonar")
	s.belt.levels.sonar = 2
	s.belt.slots[0] = "sonar"
	s.set_sonar_target(Rush.PACK_ICON)
