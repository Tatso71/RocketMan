extends SceneTree

const Atlas = preload("res://arcade/story/stellar_atlas.gd")
const Chart = preload("res://arcade/story/chart.gd")
const Rush = preload("res://arcade/rush.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	check(Atlas.PLANETS.size()==Atlas.CENTRES.size(),"Every world has a position")
	check(Atlas.PLANETS.size()==Atlas.TINT.size(),"Every world has a color")
	var visited := {3:true}
	for pass_index in Atlas.PLANETS.size():
		for edge: Array in Atlas.ROUTES:
			check(edge[2]>0 and edge[2]<=6,"Every route fits a battery upgrade")
			if visited.has(edge[0]) or visited.has(edge[1]):
				visited[edge[0]] = true
				visited[edge[1]] = true
	check(visited.size()==Atlas.PLANETS.size(),"Every world is connected to Cenere")
	var chart := Chart.new()
	chart.begin("Cenere")
	check(chart.allowed(0) and not chart.allowed(2),"The first jump reaches Ocra")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = chart._row_rect(0).get_center()
	check(chart.neighbours()==[0],"Da Cenere si propone solo Ocra")
	check(not chart.handle(click,true),"Il decollo mantiene i suoi comandi")
	check(chart.handle(click),"La riga seleziona la destinazione")
	chart.choose(chart.take_click()+1)
	check(chart.neighbours()==[1,3,7],"Da Ocra compaiono solo i vicini diretti")
	click.position = chart._row_rect(2).get_center()
	chart.handle(click)
	chart.choose(chart.take_click()+1)
	check(chart.path==[3,0],"Ferrum resta bloccato al livello uno")
	check(chart.path.back()==0 and chart.cost(1)==3,"Route planning continues from Ocra")
	var anchor := chart.project(chart.centres[0])
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = anchor
	chart.handle(press)
	var move := InputEventMouseMotion.new()
	move.position = anchor+Vector2(45,20)
	chart.handle(move)
	press.pressed = false
	press.position = move.position
	chart.handle(press)
	check(chart.offset.distance_to(Vector2(45,20))<.01 and chart.take_click()==-1,
		"Dragging a planet pans without selecting it")
	var ferrum := Rush.new("Ferrum",1,2)
	check(ferrum.world.planet=="Ferrum" and not ferrum.expedition_enabled,
		"Ferrum retains the old free map")
	var ocra := Rush.new("Ocra",1,2,false,false,true)
	check(ocra.expedition_enabled and ocra.world.expedition_world,
		"Ocra uses the simplified expedition")
	print("STELLAR ATLAS: ", "PASS" if failures==0 else "FAIL")
	quit(1 if failures else 0)
