extends SceneTree
## Standalone playtest. Do not write to the saved level or encounter album.
func _initialize() -> void:
	start.call_deferred()

func start() -> void:
	var game = preload("res://arcade/ocra.tscn").instantiate()
	game.destination = "Fulmen"
	game.map_preview = true
	var patch: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arcade/maps/fulmen.json"))
	for x in range(-9,-6):
		patch.terrain.append([x,-17,preload("res://arcade/burrow.gd").LANDING_PAD])
	patch.hazards.append(["Pippittrico",-7.5,-17.,5,1])
	patch.hazards.append(["Corazzap",4.5,-20.])
	game.map_patch = patch
	root.add_child(game)
	current_scene = game
	game._finish_passage()
	var s = game.s
	s.corazzap_gas = 1
	s.gas_ammo[1] = 12
	s.pos = Vector2(1.6,-20.+s.HALF.y+.001)
	s.facing = 1.
	s.aim = Vector2.RIGHT
	s.fulmen_descended = true
	s.buddy = s.pos+Vector2(-1.4,.4)
	s.reset_tail()
	game.center = s.pos+Vector2(.65,1.10)
	game.pause_run(false)
	game.hud.started = false
	game.render_run(0.)
