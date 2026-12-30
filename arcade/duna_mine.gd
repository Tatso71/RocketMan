extends RefCounted

# Y points up. The escape shaft starts in the floor of the polished gallery.
const SHAFTS := [Rect2i(-2,-4,1,4),Rect2i(2,-8,1,4),Rect2i(8,-13,1,5),Rect2i(14,-13,1,5),
		Rect2i(-12,-13,1,9),Rect2i(-33,-13,1,9)]

# Overlapping footprints form a single slab. Leave the recesses diggable.
const SLABS := [
	# First landing, left of the ladder. A stepped foot under the ledge.
	Rect2i(-8,-6,6,2), Rect2i(-7,-7,4,1), Rect2i(-7,-8,2,1),
	# West gallery: a single stone, pillar, arch and a hollow frame.
	Rect2i(-14,-5,1,1), Rect2i(-16,-9,1,5),
	Rect2i(-23,-5,6,1), Rect2i(-23,-9,2,4), Rect2i(-18,-8,1,3),
	Rect2i(-31,-5,6,1), Rect2i(-31,-10,6,1),
	Rect2i(-31,-9,1,4), Rect2i(-26,-9,1,4),
	# L and inverted steps beneath the return path.
	Rect2i(-29,-14,5,1), Rect2i(-29,-16,2,2),
	Rect2i(-21,-14,7,1), Rect2i(-20,-15,5,1),
	# Wind tunnel ceiling and floor, with a raised shoulder on the roof.
	Rect2i(3,-6,10,1), Rect2i(6,-5,6,1), Rect2i(8,-4,4,1),
	Rect2i(3,-9,10,1),
	# Lower gallery. A two-cell pocket between the two shoulders.
	Rect2i(5,-16,6,2), Rect2i(5,-14,2,1), Rect2i(9,-14,2,1),
]

static func layout(site) -> void:
	site.rooms.assign([Rect2i(-34,-4,39,3),Rect2i(-34,-13,24,3),
			Rect2i(-21,-9,3,4),Rect2i(-30,-9,4,4),
			Rect2i(1,-8,15,2),Rect2i(4,-13,15,4)])
	site.heart = Vector2(17.5,-12.1)
	for cell in [Vector2i(-9,-4),Vector2i(-8,-4),Vector2i(-4,-4),Vector2i(1,-4),
			Vector2i(5,-8),Vector2i(7,-8),Vector2i(11,-8),Vector2i(13,-8),
			Vector2i(6,-13),Vector2i(10,-13),Vector2i(11,-13),Vector2i(12,-13)]:
		site.diamonds.append(Vector2(cell)+Vector2(.5,.8))

static func build(world, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	world.hazard_positions[world.Hazard.Worm.NAME] = [Vector2(1.5,-4.)]
	world.sand_jets[Vector2i(12,-8)] = Vector3i(0,10,2)
	world.sand_jets[Vector2i(11,-13)] = Vector3i(2,4,2)
	var cells: Dictionary = world.cells
	for x in range(world.LEFT,world.RIGHT):
		for y in range(-17,0):
			var cell := Vector2i(x,y)
			if y==-17 or x==world.LEFT or x==world.RIGHT-1:
				cells[cell] = world.CORE
			elif y==-1 and absi(x-floori(world.SHAFT))<=world.PAD_BLOCKS_PER_SIDE:
				cells[cell] = world.LANDING_PAD
			elif y < -2 and rng.randf()<.07:
				cells[cell] = world.GREEN if rng.randf()<.22 else world.CYAN
			else:
				cells[cell] = world.STONE if y < -1 and rng.randf()<.23 else world.DIRT
	for room: Rect2i in world.site.rooms:
		for x in range(room.position.x,room.end.x):
			for y in range(room.position.y,room.end.y):
				cells.erase(Vector2i(x,y))
	for slab: Rect2i in SLABS:
		for x in range(slab.position.x,slab.end.x):
			for y in range(slab.position.y,slab.end.y):
				cells[Vector2i(x,y)] = world.CORE
	for shaft in SHAFTS:
		for y in range(shaft.position.y,shaft.end.y):
			var step := Vector2i(shaft.position.x,y)
			cells.erase(step)
			world.ladders[step] = true
