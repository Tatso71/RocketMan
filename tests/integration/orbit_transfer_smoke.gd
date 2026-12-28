extends SceneTree

const Chart = preload("res://arcade/story/chart.gd")
const Arrival = preload("res://arcade/story/orbital_arrival.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var chart := Chart.new()
	for edge in Chart.Atlas.ROUTES:
		for side in 2:
			chart.start = edge[side]
			for angle in [0.,1.5,3.,4.5]:
				var ship := chart.orbit_point(chart.project(chart.centres[chart.start]),chart.planet_radius(chart.start),angle)
				chart.start = edge[1-side]
				var phase := chart.tangent_phase(ship)
				var end := chart.orbit_point(chart.project(chart.centres[chart.start]),chart.planet_radius(chart.start),phase)
				var tangent := chart.orbit_point(Vector2.ZERO,1.,phase+PI*.5)
				assert(ship.direction_to(end).dot(tangent.normalized())>.9999)
				chart.start = edge[side]
	var d = load("res://arcade/story/director.tscn").instantiate()
	root.add_child(d)
	d._open_test_chart()
	var game = d.game_root.get_child(0)
	var departure = d.clip
	chart = departure.map.chart
	chart.inspected = Chart.PLANETS.find("Ocra")
	departure.map.route_selected = true
	departure._update_action()
	assert(departure.orbit_action.visible and departure.action.visible)
	assert(not departure.orbit_action.get_rect().intersects(departure.action.get_rect()))
	departure.orbit_action.pressed.emit()
	await process_frame
	await process_frame
	assert(d.arrival.orbit_only)
	d.arrival.seek(d.arrival.lead)
	await process_frame
	await process_frame
	assert(game.hud.page=="chart" and chart.PLANETS[chart.start]=="Ocra")
	assert(game.hud.chart==chart and game.hud.paused)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	chart.inspected = Chart.PLANETS.find("Viridia")
	click.position = chart.orbit_rect().get_center()
	game._input(click)
	assert(game.arrival.orbit_only)
	game.arrival.finish()
	await process_frame
	await process_frame
	assert(chart.PLANETS[chart.start]=="Viridia" and d.game_root.get_child(0)==game)
	chart.level = 2
	assert(not chart.can_travel(Chart.PLANETS.find("Nox")))
	chart.inspected = Chart.PLANETS.find("Ocra")
	click.position = chart.go_rect().get_center()
	game._input(click)
	var flight = game.arrival
	assert(not flight.orbit_only)
	var step := .001
	flight.seek(Arrival.TRANSFER_SECONDS-step)
	var before: Vector2 = flight.chart.transfer_ship
	flight.seek(Arrival.TRANSFER_SECONDS+step)
	var dest = flight.flight_chart
	var after: Vector2 = dest.orbit_point(dest.project(dest.centres[dest.start]),dest.planet_radius(dest.start),dest.flight_phase)
	var incoming: Vector2 = flight.entry_point-before
	var outgoing: Vector2 = after-flight.entry_point
	assert(incoming.normalized().dot(outgoing.normalized())>.99)
	assert(absf(incoming.length()/outgoing.length()-1.)<.08)
	flight.seek(flight.lead-.01)
	assert(not flight.map_view.overlay_only)
	var angle: float = dest.orbit_angle()
	flight.seek(flight.lead)
	var join_angle: float = flight.flight.angle
	var radius: float = flight.flight.radius
	flight.seek(flight.lead+.01)
	assert(absf(angle_difference(angle,join_angle)-angle_difference(join_angle,flight.flight.angle))<.001)
	for frame in range(1,16):
		flight.seek(flight.lead+frame/60.)
		assert(flight.map_view.overlay_only)
		assert(flight.flight.radius>radius)
		radius = flight.flight.radius
		assert(absf(flight.chart.planet_radius(dest.start)-radius)<.001)
		assert(flight.chart.project(dest.centres[dest.start]).distance_to(flight.flight.planet_center)<.001)
	flight.finish()
	await process_frame
	await process_frame
	assert(d.game_root.get_child(0).destination=="Ocra")
	d.queue_free()
	await process_frame
	print("Orbit transfer OK")
	quit()
