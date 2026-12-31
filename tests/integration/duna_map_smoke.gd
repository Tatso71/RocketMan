extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Mine = preload("res://arcade/duna_mine.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://duna-map-"+str(Time.get_ticks_usec())
	root.add_child(editor)
	var s := Rush.new("Duna",1,2)
	var w = s.world
	var published := Design.read(w)
	var saved := Design.build_patch(editor.base,editor.world)
	var copy := Rush.new("Duna",1,2,false,false,false,JSON.parse_string(JSON.stringify(saved)))
	check(copy.world.cells==w.cells and copy.world.ladders==w.ladders,"Editor terrain and shafts")
	check(copy.world.hazard_positions==w.hazard_positions and copy.world.flea_colors==w.flea_colors,"Editor encounters")
	check(copy.world.wetland==w.wetland and copy.world.marsh_grass==w.marsh_grass,"Editor flora")
	check(w.hazard_positions.size()==7 and s.hazards.size()==published.hazards.size(),"All five species and all spore sizes")
	check(w.wetland.size()==published.wetland.size() and w.marsh_grass.size()==published.marsh_grass.size(),"All roots supported")
	check(w.site.diamonds.size()==published.diamonds.size() and w.site.colored_diamonds.size()==published.colored_diamonds.size(),"Gem clearance")
	check(w.sticker_packs.size()==1 and w.sticker_packs.values()[0]==4,"Four-card pack")
	check(s.sandstorm.jets.size()==published.sand_jets.size(),"Sand outlets")
	for jet in s.sandstorm.jets:
		jet.trace(w.cells)
		for i in ceili(jet.width+jet.offset):
			check(jet.stops[i]==jet.reach,"Unobstructed jet "+str(jet.mouth))
	# Walk on the floor or across a ladder lip. Only climb along actual rungs.
	var todo := [Vector2i(floori(w.SHAFT),0)]
	var seen := {}
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if seen.has(c) or w.occupied(c) or w.occupied(c+Vector2i.DOWN):
			continue
		var below := c+Vector2i.UP
		if not (w.occupied(below) or w.rung(below) or w.rung(c)):
			continue
		seen[c] = true
		todo.append(c+Vector2i.LEFT)
		todo.append(c+Vector2i.RIGHT)
		if w.rung(c):
			todo.append(c+Vector2i.DOWN)
		if w.rung(below):
			todo.append(below)
	for shaft in Mine.SHAFTS:
		check(seen.has(shaft.position),"Disconnected shaft "+str(shaft.position))
	for row in Mine.GALLERIES:
		for x in range(row[1],row[2]):
			check(seen.has(Vector2i(x,-row[0])),"Disconnected gallery "+str(Vector2i(x,-row[0])))
	editor.free()
	print("Duna map: ",failures," failures")
	quit(1 if failures else 0)
