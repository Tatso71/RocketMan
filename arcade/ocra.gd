extends Node3D
## Entry point of the independent arcade run. No campaign state or save access.
const Rush = preload("res://arcade/rush.gd")
const Cast = preload("res://arcade/cast/actors.gd")
const Terrain = preload("res://arcade/rock/terrain.gd")
const Map = preload("res://arcade/burrow.gd")
const Facets = preload("res://arcade/vista/facets.gd")
const Waterworks = preload("res://arcade/rock/waterworks.gd")
const Vista = preload("res://arcade/vista/surface.gd")
const Instruments = preload("res://arcade/instruments.gd")
const Earcons = preload("res://arcade/earcons.gd")
const CLASSIC := "res://scenes/app/game_root.tscn"
const STEP := 1.0/60
var s := Rush.new()
var camera := Camera3D.new()
var center := Vector2(0,-2.25)
var terrain := Terrain.new()
var vista := Vista.new()
var cast := Cast.new()
var hero: Node3D
var buddy: Node3D
var hud := Instruments.new()
var audio := Earcons.new()
var lamp := OmniLight3D.new()
var arc_light := OmniLight3D.new()
var springs := Waterworks.new()
var ladders: MeshInstance3D
var pets: Array[Node3D] = []
var enemies: Array[Node3D] = []
var removed: Array[Dictionary] = []
var queued := {}
var pad_id := -1
var shake := 0.0
var frame_time := 0.0
var old_aa: int
var active := true
var input_disabled := false

func _ready() -> void:
	old_aa = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12.6
	camera.far = 105
	camera.current = true
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-38,-31,0)
	sun.light_energy = 1.1
	sun.light_color = Color("fff3db")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("231833")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe6eb")
	env.ambient_light_energy = 0.68
	camera.environment = env
	add_child(arc_light)
	arc_light.light_color = Color("38eaff")
	arc_light.omni_range = 4.4
	add_child(lamp)
	lamp.light_color = Color("ffac51")
	lamp.omni_range = 5.2
	lamp.light_energy = 2.7
	add_child(vista)
	vista.setup()
	add_child(terrain)
	terrain.setup(s.world.cells)
	add_child(springs)
	springs.setup(s.world.falls,s.world.liquid.water,s.world.gas_zones,s.world.liquid.kinds)
	add_child(audio)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.s = s
	layer.add_child(hud)
	hero = actor("hero")
	hero.scale = Vector3.ONE*Rush.HERO_SCALE
	buddy = actor("robbie")
	for f in s.friends:
		pets.append(actor(f.kind))
	for e in s.enemies:
		var node := actor(e.kind)
		e.index = enemies.size()
		enemies.append(node)
	render_run(0)

func draw_ladders() -> void:
	if is_instance_valid(ladders):
		ladders.queue_free()
	if s.world.ladders.is_empty():
		return
	var g := Facets.new()
	for cell: Vector2i in s.world.ladders:
		g.origin = Vector3(cell.x+.5,cell.y,-.89)
		for side in [-.34,.34]:
			g.tube(Vector3(side,0,0),Vector3(side,1,0),.044,.044,Color("ff993a"),7)
			g.box(side,.03,.01,.124,.135,.11,Color("525572"))
			g.box(side,.04,.067,.07,.045,.02,Color("78f4ff"),.005)
		for j in 3:
			var y := (j+.5)*Map.RUNG
			g.tube(Vector3(-.34,y,.01),Vector3(.34,y,.01),.035,.035,Color("ffd66c"),7)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	ladders = g.finish(self,"Scale",material)

func actor(kind: String) -> Node3D:
	var node := cast.make(kind)
	add_child(node)
	return node

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if get_viewport():
		get_viewport().msaa_3d = old_aa as Viewport.MSAA

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready() and hud.started and not s.ended and not input_disabled:
		pause_run(true)

func pause_run(value: bool) -> void:
	hud.paused = value
	audio.pause_music(value)
	hud.selected = 0
	queued.clear()
	hud.pointing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()

func select(index: int) -> void:
	var action := index+1 if s.ended else index
	if s.ended and index==1:
		action = 3
	match action:
		0: pause_run(false)
		1: restart()
		2: toggle_audio()
		3:
			active = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file(CLASSIC)

func restart() -> void:
	var hi := maxi(s.score,hud.hi_score)
	var mute := audio.muted
	var pad := hud.pad
	active = false
	var next = load("res://arcade/ocra.tscn").instantiate()
	next.hud.hi_score = hi
	next.hud.pad = pad
	next.audio.muted = mute
	next.hud.muted = mute
	var tree := get_tree()
	var parent := get_parent()
	var was_current := self == tree.current_scene
	parent.remove_child(self)
	parent.add_child(next)
	if was_current:
		tree.current_scene = next
	queue_free()

func toggle_audio() -> void:
	audio.muted = not audio.muted
	hud.muted = audio.muted
	hud.toast = "Audio disattivato" if audio.muted else "Audio attivato"
	hud.toast_time = 1.25
	hud.queue_redraw()

func _input(event: InputEvent) -> void:
	if not active or input_disabled or not is_node_ready():
		return
	var menu := hud.paused or s.ended
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		hud.pad = false
		hud.pointer = event.position
		if menu:
			for i in hud.labels().size():
				if hud.button(i).has_point(event.position):
					hud.selected = i
					hud.queue_redraw()
					if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
						select(i)
					return
		elif event is InputEventMouseButton and event.pressed:
			hud.pointing = true
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					queued.fire = true
				MOUSE_BUTTON_RIGHT:
					queued.bomb = true
					queued.cursor = hud.center + (hud.pointer-hud.CENTER)*hud.FLIP/hud.SCALE
				MOUSE_BUTTON_MIDDLE:
					queued.pop = true
		return
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		if event is InputEventJoypadMotion and absf(event.axis_value)<.23:
			return
		hud.pad = true
		pad_id = event.device
	elif event is InputEventKey:
		hud.pad = false
	else:
		return
	if not event.is_pressed() or event.is_echo():
		return
	hud.pointing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var k: int = event.keycode if event is InputEventKey else KEY_NONE
	var b: int = event.button_index if event is InputEventJoypadButton else -1
	if k == KEY_M or (menu and b == JOY_BUTTON_Y):
		toggle_audio()
	elif k in [KEY_ESCAPE,KEY_P] or b == JOY_BUTTON_START:
		if not s.ended:
			pause_run(not hud.paused)
	elif menu:
		if k == KEY_R:
			restart()
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or b == JOY_BUTTON_A:
			select(hud.selected)
		elif k in [KEY_UP,KEY_W] or b == JOY_BUTTON_DPAD_UP:
			hud.selected = posmod(hud.selected-1,hud.labels().size())
		elif k in [KEY_DOWN,KEY_S] or b == JOY_BUTTON_DPAD_DOWN:
			hud.selected = (hud.selected+1)%hud.labels().size()
		hud.queue_redraw()
	elif k == KEY_SPACE or b == JOY_BUTTON_A:
		queued.jump = true
	elif k == KEY_F or b == JOY_BUTTON_X:
		queued.fire = true
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_Q] or b == JOY_BUTTON_LEFT_SHOULDER:
		queued.pop = true
	elif k in [KEY_B,KEY_3] or b == JOY_BUTTON_B:
		queued.bomb = true
	elif k == KEY_L or b == JOY_BUTTON_Y:
		queued.ladder = true
	elif k == KEY_SHIFT or b == JOY_BUTTON_RIGHT_SHOULDER:
		queued.dash = true

func down(key: int, alt: int, button: int) -> bool:
	return Input.is_key_pressed(key) or Input.is_key_pressed(alt) or (pad_id>=0 and Input.is_joy_button_pressed(pad_id,button))

func stick(x: int,y: int) -> Vector2:
	if pad_id<0:
		return Vector2.ZERO
	var v := Vector2(Input.get_joy_axis(pad_id,x),-Input.get_joy_axis(pad_id,y))
	return v if v.length()>0.24 else Vector2.ZERO

func controls() -> void:
	var movement := Vector2(float(down(KEY_D,KEY_RIGHT,JOY_BUTTON_DPAD_RIGHT))-float(down(KEY_A,KEY_LEFT,JOY_BUTTON_DPAD_LEFT)),
		float(down(KEY_W,KEY_UP,JOY_BUTTON_DPAD_UP))-float(down(KEY_S,KEY_DOWN,JOY_BUTTON_DPAD_DOWN)))
	if movement==Vector2.ZERO:
		movement = stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
	var click := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var fire := queued.has("fire") or click or down(KEY_F,KEY_1,JOY_BUTTON_X)
	var bomb := queued.has("bomb")
	var dash := queued.has("dash")
	var jump := down(KEY_SPACE,KEY_SPACE,JOY_BUTTON_A)
	var aim := stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	if click or (hud.pointing and (fire or bomb or dash)):
		aim = (hud.pointer-hud.screen(s.pos))*Vector2(1,-1)
	elif aim==Vector2.ZERO and (fire or bomb or dash):
		aim = movement
	if not movement.is_zero_approx() or fire or bomb or dash or jump or queued.has("ladder"):
		hud.started = true
	s.tick(STEP,movement,aim,queued.has("jump"),jump,fire,bomb,dash,queued.has("pop"),queued.get("cursor",Vector2.INF),queued.has("ladder"))
	queued.clear()

func _process(dt: float) -> void:
	if not active or hud.paused or s.ended or input_disabled:
		return
	frame_time += minf(dt,0.12)
	while frame_time>=STEP and not s.ended:
		frame_time -= STEP
		controls()
	render_run(dt)

func consume() -> void:
	if not s.changed.is_empty():
		terrain.refresh(s.changed)
		s.changed.clear()
	for e in s.events:
		hud.effect(e)
		audio.cue(e.kind,s.time,s.combo)
		match e.kind:
			"ladder":
				draw_ladders()
				hud.toast = "Scala rimossa" if e.value<0 else "Sali e scendi con ↑ e ↓"
				if e.value==0:
					hud.toast = "Costruisci la scala in un passaggio scavato"
				hud.toast_time = 1.65
			"stained":
				hud.toast = "Tuta contaminata!  Lavala sotto una cascata"
				hud.toast_time = 2.2
			"clean":
				hud.toast = "Tuta pulita!  Jetpack ripristinato"
				hud.toast_time = 1.65
			"friend":
				hud.toast = "%s si unisce a te!    +    %s" % [Rush.NAMES[e.value],Rush.GIFTS[e.value]]
				hud.toast_time = 2.6
			"occupied","empty":
				hud.toast = "Cella già occupata" if e.kind=="occupied" else "Bombe in ricarica"
				if s.placed.size() == Rush.MAGAZINE:
					hud.toast = "Hai piazzato tutte e quattro le bombe"
				hud.toast_time = 1.0
			"hurt","burst":
				shake = 0.17
			"impact","bot":
				shake = maxf(shake,0.065)
				if e.kind=="bot" and e.value>=0:
					var node := enemies[e.value]
					set_position_xy(node,e.p)
					removed.append({"node":node,"v":Vector2(5*s.facing,8),"age":0.0})
			"win","out":
				audio.pause_music(true)
				hud.selected = 0
				hud.hi_score = maxi(hud.hi_score,s.score)
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	s.events.clear()

func render_run(dt: float) -> void:
	consume()
	var target := Vector2(clampf(s.pos.x+0.65*s.facing,Map.LEFT+11.2,Map.RIGHT-11.2),clampf(s.pos.y+1.10,Map.BOTTOM+6.3,2.1))
	center = center.lerp(target,1-exp(-8*dt))
	shake = move_toward(shake,0,dt*0.88)
	var focus := center+Vector2(cos(149*s.time),sin(115*s.time))*shake
	camera.position = Vector3(focus.x,focus.y,28)
	vista.follow(focus,s.time)
	springs.sync(s.time,focus,s.world.liquid.revision)
	set_position_xy(hero,s.pos)
	hero.climbing = s.climbing and not s.at_ladder_top()
	hero.position.z = -.45 if hero.climbing else 0.
	hero.swimming = s.swimming
	hero.set_stain(Rush.GAS_TINT[s.chemical],s.stain)
	hero.pose(s.time,s.vel,s.facing,s.grounded,s.thrust,s.aim,s.charge,s.squash, 0.8 if s.invulnerable>0 and sin(31*s.time)>0 else 0.0)
	arc_light.visible = s.charge>0.0
	arc_light.position = Vector3(s.endpoint.x,s.endpoint.y,1.3)
	arc_light.light_energy = s.charge*(5.2+sin(s.time*84))
	lamp.position = hero.position+Vector3(0,0.44,1.3)
	set_position_xy(buddy,s.buddy)
	buddy.visible = not s.world.solid(s.buddy)
	buddy.position.z = -1.02 if s.climbing or s.buddy.distance_to(s.pos)<1.02 else .2
	buddy.pose(s.time,s.vel,s.facing,false,false,s.aim,0,0,0)
	for i in pets.size():
		var f := s.friends[i]
		var pet := pets[i]
		var joined := s.joined.has(f.kind)
		pet.visible = onscreen(f.p) and (not joined or not s.world.solid(f.p))
		if pet.visible:
			set_position_xy(pet,f.p)
			pet.scale = Vector3.ONE*(0.66 if joined else 1.06)
			pet.pose(s.time+f.phase,s.vel if joined else Vector2(2,0),s.facing if joined else 1.0,false,false,Vector2.ZERO,0,sin(s.time*7)*0.23,0)
	for e in s.enemies:
		var bot := enemies[e.index]
		bot.visible = onscreen(e.p)
		if bot.visible:
			set_position_xy(bot,e.p)
			bot.pose(s.time+e.phase,Vector2(e.dir*3,0),e.dir,e.kind=="crab",false,Vector2.ZERO,0,sin(s.time*8+e.phase)*.24,0)
	for r: Dictionary in removed.duplicate():
		r.age += dt
		var node: Node3D = r.node
		r.v.y -= 24*dt
		node.position += Vector3(r.v.x,r.v.y,1.0)*dt
		node.rotation.z += 11*dt
		node.scale = Vector3.ONE*maxf(.01,1-r.age*1.6)
		node.visible = r.age < 0.61
		if not node.visible:
			removed.erase(r)
	hud.toast_time = maxf(0,hud.toast_time-dt)
	if hud.started:
		hud.hint_time += dt
	hud.update_frame(dt,focus)

func onscreen(p: Vector2) -> bool:
	return absf(p.x-center.x)<12.4 and absf(p.y-center.y)<7.5

func set_position_xy(node: Node3D, p: Vector2) -> void:
	node.position = Vector3(p.x,p.y,0)
