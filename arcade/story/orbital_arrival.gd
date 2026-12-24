extends CanvasLayer
## One transition for returning to a world or arriving from another planet.
signal finished
const Exit = preload("res://arcade/story/orbital_exit.gd")
const Chart = preload("res://arcade/story/chart.gd")
const TRANSFER_SECONDS := .9

class MapView:
	extends "res://arcade/instruments.gd"
	var story_map := false
	func _draw() -> void:
		_panels.begin_draw()
		if story_map:
			chart.draw_moon_departure(self,false)
		else:
			chart.draw(self)

var source: Chart
var destination: int
var story_map := false
var clock := 0.
var lead := 0.
var initial_phase := 0.
var target_phase := 0.
var phase_delta := 0.
var initial_ship := Vector2.ZERO
var map_view := MapView.new()
var chart := Chart.new()
var flight_chart := Chart.new()
var flight := Exit.new()
var done := false

func _ready() -> void:
	layer = 60
	chart.begin(Chart.PLANETS[source.start])
	chart.zoom = source.zoom
	chart.offset = source.offset
	chart.centres = source.centres.duplicate()
	chart.battery = source.battery
	chart.completion = source.completion.duplicate()
	chart.path.assign(source.path)
	initial_phase = source.orbit_angle()
	chart.flight_phase = initial_phase
	initial_ship = chart.orbit_point(chart.project(chart.centres[chart.start]),chart.planet_radius(chart.start),initial_phase)
	map_view.chart = chart
	map_view.story_map = story_map
	flight.arriving = true
	flight_chart.begin(Chart.PLANETS[destination])
	flight_chart.zoom = chart.zoom
	flight_chart.offset = chart.offset
	flight_chart.centres = chart.centres.duplicate()
	flight_chart.battery = chart.battery
	flight_chart.completion = chart.completion.duplicate()
	flight.chart = flight_chart
	target_phase = flight.arrival_phase()
	phase_delta = fposmod(target_phase-initial_phase,TAU)
	lead = clampf(phase_delta/3.,.02,1.35) if destination==source.start else TRANSFER_SECONDS
	add_child(flight)
	flight.hide()
	add_child(map_view)
	seek(0.)

func _process(dt: float) -> void:
	seek(clock+dt)

func seek(seconds: float) -> void:
	if done:
		return
	clock = clampf(seconds,0.,lead+Exit.DURATION)
	if clock<lead:
		flight.hide()
		map_view.show()
		var t := clock/lead
		if destination==source.start:
			# Equal endpoint angular speeds keep the entry into the cutscene smooth.
			var drift := Chart.ORBIT_SPEED*lead*t
			chart.flight_phase = initial_phase+drift+(phase_delta-Chart.ORBIT_SPEED*lead)*smoothstep(0.,1.,t)
		else:
			var end := flight_chart.orbit_point(flight_chart.project(flight_chart.centres[destination]),
				flight_chart.planet_radius(destination),target_phase)
			var tangent := flight_chart.orbit_point(Vector2.ZERO,1.,target_phase+PI*.5).normalized()
			var approach := initial_ship.direction_to(end)
			var first := initial_ship+approach*initial_ship.distance_to(end)*.33
			var last := end-tangent*32.
			var u := smoothstep(0.,1.,t)
			chart.transfer_ship = initial_ship.bezier_interpolate(first,last,end,u)
			var direction := initial_ship.bezier_derivative(first,last,end,u)
			var heading := direction.angle()+PI*.5
			chart.transfer_heading = lerp_angle(chart.orbit_rotation(initial_phase),heading,smoothstep(0.,.24,t))
		map_view.queue_redraw()
		return
	if chart.start!=destination:
		chart.start = destination
		chart.path.assign([destination])
	chart.transfer_ship = Vector2.INF
	flight.show()
	var reverse_time := Exit.DURATION-(clock-lead)
	flight.seek(reverse_time)
	chart.flight_phase = flight.angle
	flight_chart.flight_phase = flight.angle
	map_view.modulate.a = smoothstep(Exit.REVEAL,Exit.DURATION,reverse_time)
	map_view.visible = reverse_time>Exit.REVEAL
	map_view.queue_redraw()
	if clock>=lead+Exit.DURATION:
		finish()

func finish() -> void:
	if done:
		return
	done = true
	hide()
	finished.emit()
	queue_free()

func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (
			(event is InputEventKey and event.keycode==KEY_ESCAPE) or
			(event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START)):
		finish()
	get_viewport().set_input_as_handled()
