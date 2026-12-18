extends "res://arcade/sparks.gd"
## Shared transition from the landing pad into the interactive chart.
const Cabin = preload("res://arcade/vista/cabin.gd")
const Chart = preload("res://arcade/story/chart.gd")
const DURATION := 3.0
const BRAKE := 2.58
const MAP_IN := 2.15
const REVEAL := 2.74
const LIFTOFF := .12
const TURN := .81
const JOIN := 1.4
const VIEW_SIZE := 768
var chart: Chart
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
	var stage := SubViewport.new()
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
	seek(0.)

# Two arcs share the same upward velocity at the left limb. The second
# matches both position and velocity of the chart orbit on the far side.
func _path(t: float) -> Vector2:
	if t>=JOIN:
		return chart.orbit_point(Vector2.ZERO,1.,_phase(t))
	var extent := chart.orbit_point(Vector2.ZERO,1.,0.).length()
	var left := Vector2(-maxf(1.54,extent*.94),.04)
	var climb := Vector2.UP*(3.25 if chart.start in Chart.RINGED else 2.65)
	if t<TURN:
		var start := Vector2(.602,.554)
		var span := TURN-LIFTOFF
		var launch := Vector2(-.65,.43)
		if t<LIFTOFF:
			return start+launch*3.*(t-LIFTOFF)/span
		return start.bezier_interpolate(start+launch,left-climb*span/3.,left,(t-LIFTOFF)/span)
	var end := chart.orbit_point(Vector2.ZERO,1.,_phase(JOIN))
	var velocity := (chart.orbit_point(Vector2.ZERO,1.,_phase(JOIN+.001))-end)/.001
	var span := JOIN-TURN
	return left.bezier_interpolate(left+climb*span/3.,end-velocity*span/3.,end,(t-TURN)/span)

func _phase(t: float) -> float:
	return 2.55+Chart.ORBIT_SPEED*(t-.16)+2.05*smoothstep(.16,REVEAL,t)

# Constant acceleration from a small initial speed. Brake over the final
# 160 ms with matching velocity so the map takes over without a snap.
func _pullback(t: float) -> float:
	var u := minf(t/BRAKE,1.)
	var travel := .22*u+.78*u*u
	var tail := (REVEAL-BRAKE)/BRAKE*1.78*.5
	var stop := clampf((t-BRAKE)/(REVEAL-BRAKE),0.,1.)
	return (travel+tail*stop*(2.-stop))/(1.+tail)

func seek(seconds: float) -> void:
	clock = clampf(seconds,0.,DURATION)
	var zoom_out := _pullback(clock)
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
	angle = _phase(clock)
	var behind := clock>=TURN and sin(angle)<0.
	var window := .13 if i in Chart.RINGED else .22
	icon = smoothstep(1.5*PI-window,1.5*PI+window,angle)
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
	ship.position = planet_center+_path(clock)*radius
	var tangent := _path(clock+.002)-_path(clock-.002)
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
