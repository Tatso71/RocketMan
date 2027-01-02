extends RefCounted

# Coordinates use the walking surface, measured up from the landing pad.
const SHAFTS := [Vector3i(-2,-5,0),Vector3i(-12,-10,-5),Vector3i(11,-10,0),
	Vector3i(-8,-15,-10),Vector3i(16,-15,-10)]

static func layout(site) -> void:
	# Two traversable loops share the middle gallery.
	site.room(-16,5,32,3)
	site.room(-13,5,18,4)
	site.room(7,5,6,4)
	site.room(-18,10,38,3)
	site.room(-10,10,8,4)
	site.room(9,10,5,4)
	site.room(-10,15,29,3)
	site.room(-1,15,12,4)
	site.heart = Vector2(-16.5,-9.2)
	for row in [[-5,-14,-9,-8,-7,4,5,7,8,9],[-10,-10,-5,0,1,2,7,9,13,14,18],[-15,-6,-5,-4,1,6,7,8,12,14]]:
		for x in row.slice(1):
			site.diamonds.append(Vector2(x+.5,row[0]+.8))
	site.colored_diamonds.append({"kind":"violet","p":Vector2(17.5,-14.2)})

static func build(world, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cells: Dictionary = world.cells
	for x in range(world.LEFT,world.RIGHT):
		for y in range(world.BOTTOM,0):
			var c := Vector2i(x,y)
			if y==world.BOTTOM or x==world.LEFT or x==world.RIGHT-1:
				cells[c] = world.CORE
			elif y==-1 and absi(x-floori(world.SHAFT))<=world.PAD_BLOCKS_PER_SIDE:
				cells[c] = world.LANDING_PAD
			elif y < -1 and rng.randf()<.12:
				cells[c] = world.GREEN if rng.randf()<.18 else world.CYAN
			else:
				cells[c] = world.STONE if rng.randf()<.30 else world.DIRT
	for room: Rect2i in world.site.rooms:
		for x in range(room.position.x,room.end.x):
			for y in range(room.position.y,room.end.y):
				cells.erase(Vector2i(x,y))
	for shelf in [Rect2i(1,-6,5,1),Rect2i(-7,-6,3,1),Rect2i(5,-11,5,1),
			Rect2i(-4,-12,2,2),Rect2i(0,-17,8,2),Rect2i(7,-16,5,1)]:
		for x in range(shelf.position.x,shelf.end.x):
			for y in range(shelf.position.y,shelf.end.y):
				cells[Vector2i(x,y)] = world.CORE
	for shaft in SHAFTS:
		for y in range(shaft.y,shaft.z):
			var step := Vector2i(shaft.x,y)
			cells.erase(step)
			world.ladders[step] = true
	preload("res://arcade/concordia/trap.gd").place(world,Vector2i(2,-4))
	world.silk_eggs[Vector2i(14,-3)] = true
	const Flora = preload("res://arcade/concordia/botany.gd")
	for i in range(-28,28):
		if i not in [-2,11] and absi(i-floori(world.SHAFT))>world.PAD_BLOCKS_PER_SIDE and rng.randf()<.71:
			var at := Vector2(i+rng.randf_range(.25,.75),0)
			world.wetland[at] = Flora.PLANTS[0 if rng.randf()<.62 else 1]
			world.plant_scales[at] = rng.randf_range(.46,.93)
	for row in [[-5,-15,-11,-5,-3,6,9,14],[-10,-14,-7,-4,4,10,15],[-15,-9,-3,0,9,13,17]]:
		for x in row.slice(1):
			var at := Vector2(x+.5,row[0])
			world.wetland[at] = Flora.PLANTS[2]
			world.plant_scales[at] = rng.randf_range(.45,1.)
	# Small display garden east of the first shaft, outside the landing pad.
	for i in Flora.SPECIES.size():
		var at := Vector2(.35+1.67*i,0.)
		for old: Vector2 in world.wetland.keys():
			if old.y==0. and absf(old.x-at.x)<.88:
				world.wetland.erase(old)
				world.plant_scales.erase(old)
		world.wetland[at] = Flora.SPECIES[i]
		world.plant_scales[at] = 1.
		world.marsh_grass[at+Vector2(.44,0.)] = true
		if i%2==0:
			world.marsh_grass[at-Vector2(.38,0.)] = true
	# Painted tufts stay editable, including the ones beyond the display garden.
	for x in range(world.LEFT+1,world.RIGHT-1):
		if x>=-1 and x<=9:
			continue
		if cells.get(Vector2i(x,-1)) in [world.DIRT,world.STONE] and rng.randf()<.82:
			world.marsh_grass[Vector2(x+rng.randf_range(.27,.73),0.)] = true
