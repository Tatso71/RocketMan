extends RefCounted
## Avvio di prova diretto delle destinazioni con una mappa giocabile.

const AVAILABLE := preload("res://arcade/editor/map_design.gd").PLAYABLE

static func launch(tree: SceneTree, planet: String) -> bool:
	if not planet in AVAILABLE:
		return false
	var game = load("res://arcade/ocra.tscn").instantiate()
	game.destination = "Ocra" if planet == "Cenere" else planet
	game.training_requested = planet == "Cenere"
	game.story_route = planet in ["Cenere","Ocra"]
	game.expedition_requested = planet == "Ocra"
	tree.call_deferred("change_scene_to_node",game)
	return true
