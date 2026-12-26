extends CanvasLayer
## One transition for returning to a world or arriving from another planet.
signal finished
const Exit = preload("res://arcade/story/orbital_exit.gd")
const Chart = preload("res://arcade/story/chart.gd")
const TRANSFER_SECONDS := .9

class MapView:
	extends "res://arcade/instruments.gd"
	var story_map := false
	var overlay_only := false
	func _draw() -> void:
		_panels.begin_draw()
		if overlay_only:
			chart.draw_arrival_overlay(self,story_map)
		elif story_map:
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
var orbit_only := false
var entry_phase := 0.
var entry_speed := 0.
var entry_point := Vector2.ZERO
var entry_slope := 0.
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
	if destination==source.start:
		lead = clampf(phase_delta/3.,.02,1.35)
	else:
		_prepare_transfer()
	add_child(flight)
	if not orbit_only:
		flight.stage.render_target_update_mode = SubViewport.UPDATE_ONCE
	flight.hide()
	add_child(map_view)
	seek(0.)

func _prepare_transfer() -> void:
	entry_phase = flight_chart.tangent_phase(initial_ship)
	var radius := flight_chart.planet_radius(destination)
	entry_point = flight_chart.orbit_point(flight_chart.project(flight_chart.centres[destination]),radius,entry_phase)
	var tangent := flight_chart.orbit_point(Vector2.ZERO,radius,entry_phase+PI*.5)
	phase_delta = fposmod(target_phase-entry_phase,TAU)
	# Short arcs need enough time to ease back to orbital speed too.
	lead = TRANSFER_SECONDS+phase_delta/lerpf(Chart.ORBIT_SPEED,4.2,smoothstep(0.,1.4,phase_delta))
	# Match the linear and angular velocities on both sides of the tangent.
	var ratio := initial_ship.distance_to(entry_point)/maxf(.001,tangent.length()*TRANSFER_SECONDS)
	entry_speed = lerpf(Chart.ORBIT_SPEED,minf(6.,1.4*ratio),smoothstep(0.,.85,phase_delta))
	if orbit_only:
		# Carry cruise speed into the curve and settle along the orbit.
		entry_speed = minf(4.,ratio)
		lead = TRANSFER_SECONDS+.4
		phase_delta = .2*(entry_speed+Chart.ORBIT_SPEED)
	entry_slope = entry_speed/maxf(.001,ratio)

# Integral of a smooth velocity blend, plus a bell-shaped cruise term.
# The angular acceleration vanishes at both ends, including the zoom seam.
func _orbit_arc(t: float, span: float, speed: float) -> float:
	var blend := t*t*t*(1.-.5*t)
	var cruise := t*t*t*(10.+t*(6.*t-15.))
	return span*(speed*t+(Chart.ORBIT_SPEED-speed)*blend) \
		+(phase_delta-.5*span*(speed+Chart.ORBIT_SPEED))*cruise

func _transfer(seconds: float) -> void:
	if seconds<TRANSFER_SECONDS:
		map_view.chart = chart
		var t := seconds/TRANSFER_SECONDS
		var u := smoothstep(0.,1.,t)+entry_slope*t*t*(t-1.)
		chart.transfer_ship = initial_ship.lerp(entry_point,u)
		var r0 := chart.orbiter_radius(chart.planet_radius(chart.start),initial_phase)
		var r1 := flight_chart.orbiter_radius(flight_chart.planet_radius(destination),entry_phase)
		chart.transfer_radius = lerpf(r0,r1,u)
		chart.transfer_behind = sin(initial_phase if u<.5 else entry_phase)<0.
		var heading := initial_ship.direction_to(entry_point).angle()+PI*.5
		chart.transfer_heading = lerp_angle(chart.orbit_rotation(initial_phase),heading,smoothstep(0.,.24,t))
	else:
		map_view.chart = flight_chart
		var span := lead-TRANSFER_SECONDS
		var t := (seconds-TRANSFER_SECONDS)/span if span>0. else 0.
		flight_chart.flight_phase = entry_phase+_orbit_arc(t,span,entry_speed)

func _process(dt: float) -> void:
	seek(clock+minf(dt,1./30.))

func seek(seconds: float) -> void:
	if done:
		return
	clock = clampf(seconds,0.,lead+Exit.DURATION)
	map_view.overlay_only = clock>=lead
	if clock<lead:
		flight.hide()
		chart.zoom = flight_chart.zoom
		chart.offset = flight_chart.offset
		map_view.modulate.a = 1.
		map_view.show()
		var t := clock/lead
		if destination==source.start:
			# Equal endpoint angular speeds keep the entry into the cutscene smooth.
			chart.flight_phase = initial_phase+_orbit_arc(t,lead,Chart.ORBIT_SPEED)
		else:
			_transfer(clock)
		map_view.queue_redraw()
		return
	if orbit_only:
		finish()
		return
	map_view.chart = chart
	if chart.start!=destination:
		chart.start = destination
		chart.path.assign([destination])
	chart.transfer_ship = Vector2.INF
	flight.show()
	var reverse_time := Exit.DURATION-(clock-lead)
	flight.seek(reverse_time)
	chart.flight_phase = flight.angle
	flight_chart.flight_phase = flight.angle
	# Keep the fading map and the incoming disc registered as the zoom starts.
	var anchor := flight_chart.project(flight_chart.centres[destination])
	chart.zoom = flight_chart.zoom*flight.radius/flight_chart.planet_radius(destination)
	chart.offset = flight.planet_center-Chart.FOCUS-(anchor-Chart.FOCUS-flight_chart.offset)*(chart.zoom/flight_chart.zoom)
	map_view.modulate.a = smoothstep(Exit.REVEAL,Exit.DURATION,reverse_time)
	map_view.visible = reverse_time>Exit.REVEAL
	map_view.queue_redraw()
	if clock>=lead+Exit.DURATION:
		finish()

func finish() -> void:
	if done:
		return
	if orbit_only:
		source.start = destination
		source.path.assign([destination])
		source.flight_phase = entry_phase+phase_delta
		source.inspected = -1
		source.orbit_only = false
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
