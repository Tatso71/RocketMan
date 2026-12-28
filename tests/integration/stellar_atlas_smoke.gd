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
	var inner := {3:true}
	for pass_index in Atlas.PLANETS.size():
		for edge: Array in Atlas.ROUTES:
			if 4 in [edge[0],edge[1]]:
				continue
			if inner.has(edge[0]) or inner.has(edge[1]):
				inner[edge[0]] = true
				inner[edge[1]] = true
	check(inner.size()==4 and inner.has_all([3,0,1,7]),"Fulmen separa i quattro pianeti iniziali dal resto della rete")
	var visited := {3:true}
	for pass_index in Atlas.PLANETS.size():
		for edge: Array in Atlas.ROUTES:
			check(edge[2]>0 and edge[2]<=6,"Every route fits a battery upgrade")
			if visited.has(edge[0]) or visited.has(edge[1]):
				visited[edge[0]] = true
				visited[edge[1]] = true
	check(visited.size()==Atlas.PLANETS.size(),"Every world is connected to Cenere")
	for planet in Atlas.PLANETS:
		var expected := "!!"
		if planet in ["Cenere","Ocra","Ferrum","Viridia"]:
			expected = ""
		elif planet=="Fulmen":
			expected = "!"
		elif planet=="Nox":
			expected = "music"
		check(Chart.missing_content(planet)==expected,"Incorrect status for "+planet)
	var forest := Rush.new("Nox")
	check(forest.world.SEEDS.Nox==1531 and forest.friends.size()==1 and forest.friends[0].kind=="sporello","Nox uses the mycelium forest")
	var chart := Chart.new()
	chart.begin("Cenere")
	check(chart.allowed(0) and not chart.allowed(2),"The first jump reaches Ocra")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	check(chart.neighbours()==[0],"Da Cenere si propone solo Ocra")
	click.position = chart.project(chart.centres[0])
	check(chart.handle(click),"Seleziona Ocra")
	click.pressed = false
	chart.handle(click)
	check(chart.take_click()==0 and chart.inspected==0 and chart.path==[3],"La selezione apre il popup senza partire")
	click.position = chart.go_rect().get_center()
	click.pressed = true
	chart.handle(click,true)
	check(chart.path==[3],"Il decollo mantiene la propria conferma")
	chart.handle(click)
	check(chart.path==[3,0],"Conferma del salto simulato")
	check(chart.neighbours()==[1,3,7],"Da Ocra compaiono solo i vicini diretti")
	click.position = chart.project(chart.centres[7])
	chart.handle(click)
	click.pressed = false
	chart.handle(click)
	check(chart.take_click()==7 and chart.inspected==7,"Ferrum si può ispezionare")
	click.position = chart.go_rect().get_center()
	click.pressed = true
	chart.handle(click)
	check(chart.path==[3,0],"Ferrum resta bloccato al livello uno")
	check(chart.path.back()==0 and chart.cost(1)==3,"Route planning continues from Ocra")
	check(chart.VIEW.encloses(chart.popup_rect()),"Popup stays on the map")
	click.position = Vector2(30,90)
	click.pressed = true
	chart.handle(click)
	click.pressed = false
	chart.handle(click)
	check(chart.inspected==-1,"Clicking outside dismisses the popup")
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
