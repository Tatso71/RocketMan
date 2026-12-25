extends "res://arcade/ocra.gd"
## Playtest only. Leave the published map and the encounter profile untouched.
const Opening := preload("res://arcade/album/opening.tscn")
var reveal: Node3D

func _ready() -> void:
	destination = "Viridia"
	map_preview = true
	super()
	s.pack_origin = Vector2(-.5,-.5)
	s.world.cells[Vector2i(-1,-1)] = Rush.Burrow.DIRT
	s.world.cells[Vector2i(-1,-2)] = Rush.Burrow.DIRT
	s.belt.discover("sonar")
	s.belt.levels.sonar = 2
	s.belt.slots[0] = "sonar"

func _finish_passage() -> void:
	var deliver := entering and not s.pack_bubble.is_empty()
	super()
	if deliver and aboard and not s.delivered_cards.is_empty():
		input_disabled = true
		hud.get_parent().hide()
		hide()
		reveal = Opening.instantiate()
		reveal.delivery = true
		reveal.count = s.delivered_cards.size()
		reveal.finished.connect(_return_to_ship,CONNECT_ONE_SHOT)
		get_parent().add_child(reveal)

func _return_to_ship() -> void:
	reveal.queue_free()
	reveal = null
	camera.make_current()
	show()
	hud.get_parent().show()
	hud.notice = "Figurine a bordo   ·   "+", ".join(s.delivered_cards)
	hud.queue_redraw()
	input_disabled = false

func _exit_tree() -> void:
	if is_instance_valid(reveal):
		reveal.queue_free()
	super()
