extends SceneTree
## Disposable editor-format patch. No level, inventory or journal writes.
const Map = preload("res://arcade/burrow.gd")

func _initialize() -> void:
	start.call_deferred()

static func chamber() -> Dictionary:
	var patch := {"terrain":[],"hazards":[],"nests":[],"electric_caps":[],
		"diamonds":[[18.5,-16.3],[19.5,-16.3],[20.5,-16.3]],"colored_diamonds":[],
		"ladders":[[11,-22],[11,-21],[11,-20]]}
	var floor_y := [-20,-20,-20,-20,-22,-22,-22,-23,-24,-24,-24,-22,-23,-23,-23,-24,-24,-24,-23,-22,-20,-19]
	for x in range(-2,24):
		for y in range(-25,-11):
			var solid: bool = x<0 or x>=floor_y.size() or y<floor_y[x] or y>=-13-int(x in [3,8,9,10,16,19])
			patch.terrain.append([x,y,Map.DIRT if solid else 0])
	for ledge: Vector3i in [Vector3i(6,-20,2),Vector3i(9,-19,2),Vector3i(12,-20,2),Vector3i(14,-22,2),Vector3i(15,-19,2),Vector3i(17,-18,5)]:
		for i in ledge.z:
			patch.terrain.append([ledge.x+i,ledge.y,Map.STONE])
	for at: Vector2i in [Vector2i(5,-18),Vector2i(8,-23),Vector2i(13,-16),Vector2i(18,-21)]:
		patch.hazards.append([Map.Hazard.Spore.NAME,at.x+.5,at.y+.5])
	return patch

func start() -> void:
	var game = preload("res://arcade/ocra.tscn").instantiate()
	game.destination = "Fulmen"
	game.map_preview = true
	game.map_patch = chamber()
	root.add_child(game)
	current_scene = game
	game._finish_passage()
	var s = game.s
	s.pos = Vector2(2.5,-20.+s.HALF.y+.001)
	s.facing = 1.
	s.aim = Vector2.RIGHT
	s.fulmen_descended = true
	s.belt.discover("jetpack")
	s.buddy = s.pos+Vector2(-1.4,.4)
	s.reset_tail()
	game.center = s.pos+Vector2(.65,1.10)
	game.pause_run(false)
	game.hud.started = false
	game.render_run(0.)
