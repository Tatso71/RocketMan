extends "res://arcade/sparks.gd"
## Shared transition from the landing pad into the interactive chart.
const Cabin = preload("res://arcade/vista/cabin.gd")
const Chart = preload("res://arcade/story/chart.gd")
const DURATION := 3.0
const BRAKE := 2.58
const MAP_IN := 2.15
const REVEAL := 2.74
const LIFTOFF := .12
const TURN := .84
const JOIN := 1.4
const VIEW_SIZE := 768
var chart: Chart
var arriving := false
var clock := 0.
var closeup: ColorRect
var cabin := Cabin.new()
var ship := Sprite2D.new()
var pivot := Node3D.new()
var neighbors := preload("res://arcade/sparks.gd").new()
var world := preload("res://arcade/sparks.gd").new()
var symbol := preload("res://arcade/sparks.gd").new()
var heading := 0.
var jets: Array[MeshInstance3D] = []
var planet_center := CENTER
var radius := 0.
var angle := 0.
var stage: SubViewport
var icon := 0.

func _ready() -> void:
	super()
	add_child(neighbors)
	neighbors.draw.connect(func(): chart.draw_neighbors(neighbors))
	add_child(symbol)
	symbol.draw.connect(func(): chart.draw_orbiter(symbol,planet_center,radius,angle))
	add_child(world)
	world.draw.connect(func(): chart.draw_world(world,chart.start,planet_center,radius,false))
	if Chart.PLANETS[chart.start]=="Cenere":
		closeup = ColorRect.new()
		closeup.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = preload("res://arcade/story/space.gdshader")
		material.set_shader_parameter("training_planet",true)
		material.set_shader_parameter("isolated_disc",true)
		closeup.material = material
		add_child(closeup)
	stage = SubViewport.new()
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.size = Vector2i.ONE*VIEW_SIZE
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 42.
	camera.position.z = 12.
	stage.add_child(camera)
	stage.add_child(pivot)
	cabin.build(pivot,false)
	cabin.lander.position = Vector3.DOWN*Cabin.HULL_CENTER
	cabin.set_space_light(Vector3(.73,.7,.42).normalized(),0.,1.)
	jets = Cabin.attach_plumes(cabin.lander)
	ship.texture = stage.get_texture()
	add_child(ship)
	move_child(symbol,-1)
	seek(DURATION if arriving else 0.)

# Quintic Bezier handles in planet radii. Sharing velocity and acceleration
# at the limb keeps the hull's angular speed continuous through the turn.
func _arc(u: float, dt: float, start: Vector2, v0: Vector2, a0: Vector2,
		end: Vector2, v1: Vector2, a1: Vector2) -> Vector2:
	var h := dt/5.
	var k := dt*dt/20.
	var p1 := start+h*v0
	var p2 := start+2.*h*v0+k*a0
	var p3 := end-2.*h*v1+k*a1
	var p4 := end-h*v1
	var l := 1.-u
	return (start*l*l*l*l*l+5.*p1*u*l*l*l*l+10.*p2*u*u*l*l*l+
		10.*p3*u*u*u*l*l+5.*p4*u*u*u*u*l+end*u*u*u*u*u)

func _path(t: float) -> Vector2:
	if t>=JOIN:
		return chart.orbit_point(Vector2.ZERO,1.,_phase(t))
	var rings := chart.start in Chart.RINGED
	var left := Vector2(-2.36,.43) if rings else Vector2(-1.46,.29)
	var climb := Vector2.UP*(2.45 if rings else 2.4)
	var bend := Vector2(15.,5.) if rings else Vector2(12.3,3.)
	if t<TURN:
		var start := Vector2(.602,.554)
		var launch := Vector2(-4.55,1.3) if rings else Vector2(-3.35,1.25)
		var acceleration := Vector2(6.,-7.) if rings else Vector2(6.,-2.)
		if t<LIFTOFF:
			return start+launch*(t-LIFTOFF)
		var span := TURN-LIFTOFF
		return _arc((t-LIFTOFF)/span,span,start,launch,acceleration,left,climb,bend)
	# Differentiate the chart ellipse with its actual, varying phase speed.
	var a := _phase(JOIN)
	var end := chart.orbit_point(Vector2.ZERO,1.,a)
	var tangent := chart.orbit_point(Vector2.ZERO,1.,a+PI*.5)
	var step := .005
	var speed := (_phase(JOIN+step)-_phase(JOIN-step))/(2.*step)
	var accel := (_phase(JOIN+step)+_phase(JOIN-step)-2.*a)/(step*step)
	var span := JOIN-TURN
	return _arc((t-TURN)/span,span,left,climb,bend,end,tangent*speed,tangent*accel-end*speed*speed)

func _phase(t: float) -> float:
	var turn := smoothstep(.16,REVEAL,t)
	if arriving:
		var u := clampf((t-.16)/(DURATION-.16),0.,1.)
		turn = u*u*u*(10.+u*(6.*u-15.))
	return 2.55+Chart.ORBIT_SPEED*(t-.16)+2.05*turn

# Constant acceleration from a small initial speed. Brake over the final
# 160 ms with matching velocity so the map takes over without a snap.
func _pullback(t: float) -> float:
	var u := minf(t/BRAKE,1.)
	var travel := .22*u+.78*u*u
	var tail := (REVEAL-BRAKE)/BRAKE*1.78*.5
	var stop := clampf((t-BRAKE)/(REVEAL-BRAKE),0.,1.)
	return (travel+tail*stop*(2.-stop))/(1.+tail)

# Reflect across the ellipse's vertical axis in its own orbital plane.
# Reading the mirrored path backwards preserves the map's direction of orbit.
func arrival_mirror(point: Vector2) -> Vector2:
	var tilt := -.3 if chart.start in Chart.RINGED else -.22
	var local := point.rotated(-tilt)
	local.x = -local.x
	return local.rotated(tilt)

func arrival_phase() -> float:
	return PI-_phase(DURATION)

func seek(seconds: float) -> void:
	clock = clampf(seconds,0.,DURATION)
	# The outgoing shot holds on the chart. On arrival start moving at once,
	# with zero initial velocity and acceleration at the handoff.
	var zoom_out := _pullback(clock)
	if arriving:
		var u := clampf(1.-clock/DURATION,0.,1.)
		zoom_out = 1.-u*u*u*(10.+u*(6.*u-15.))
	var i := chart.start
	var extent := chart.orbit_point(Vector2.ZERO,1.,0.).length()
	var start_radius := minf(294.,540./extent)
	radius = lerpf(start_radius,chart.planet_radius(i),zoom_out)
	planet_center = CENTER.lerp(chart.project(chart.centres[i]),smoothstep(.43,1.,zoom_out))
	# Anchor the approaching routes to the moving planet. The background
	# reaches the exact chart transform before the labels and controls fade in.
	neighbors.visible = clock>MAP_IN
	if neighbors.visible:
		neighbors.modulate.a = smoothstep(MAP_IN,2.50,clock)
		neighbors.scale = Vector2.ONE*lerpf(1.,radius/chart.planet_radius(i),.12)
		neighbors.position = planet_center-chart.project(chart.centres[i])*neighbors.scale
		neighbors.queue_redraw()
	var departure_angle := _phase(clock)
	angle = PI-departure_angle if arriving else departure_angle
	var behind := clock>=TURN and sin(departure_angle)<0.
	var window := .13 if i in Chart.RINGED else .22
	icon = smoothstep(1.5*PI-window,1.5*PI+window,departure_angle)
	world.queue_redraw()
	symbol.visible = icon>0.
	symbol.modulate.a = icon
	symbol.queue_redraw()
	# Order both representations behind the same opaque disc during the fade.
	if closeup:
		closeup.size = Vector2.ONE*radius*2.5
		closeup.position = planet_center-closeup.size*.5
		closeup.modulate.a = 1.-icon
		closeup.visible = icon<1.
	if behind and ship.get_index()>world.get_index():
		move_child(ship,1)
		move_child(symbol,1)
	elif not behind and ship.get_index()<world.get_index():
		move_child(ship,-1)
		move_child(symbol,-1)
	ship.visible = clock>LIFTOFF and icon<1.
	if ship.visible:
		stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	ship.position = planet_center+_path(clock)*radius
	var tangent := _path(clock+.002)-_path(clock-.002)
	if arriving:
		ship.position = planet_center+arrival_mirror(_path(clock))*radius
		tangent = arrival_mirror(-tangent)
	heading = tangent.angle()+PI*.5 if clock<JOIN else chart.orbit_rotation(angle)
	var emergence := smoothstep(LIFTOFF,.75,clock)
	var size := lerpf(3.,43.,emergence)
	size = lerpf(size,chart.orbiter_radius(radius,angle),smoothstep(.75,1.50,clock))
	ship.scale = Vector2.ONE*size*24.*tan(deg_to_rad(21.))/(VIEW_SIZE*Cabin.HULL_RADIUS)
	ship.modulate.a = (1.-icon)*smoothstep(LIFTOFF,.27,clock)
	# Roll the actual model around the camera axis, never interpolate wrapped angles.
	var yaw := lerpf(-.38,.35,smoothstep(.18,1.5,clock))
	pivot.basis = Basis(Vector3.BACK,-heading)*Basis(Vector3.UP,yaw)
	cabin.animate(clock)
	var thrust := 1.-smoothstep(.73,1.36,clock)
	for jet in jets:
		jet.scale.y = maxf(.01,thrust*3.2)
		jet.material_override.set_shader_parameter("throttle",thrust)
	queue_redraw()

func _draw() -> void:
	chart.draw_space(self)
