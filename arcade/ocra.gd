extends Node3D
## Entry point of the independent arcade run. No campaign state or save access.
const Design = preload("res://arcade/editor/map_design.gd")
const Rush = preload("res://arcade/rush.gd")
const Blob = preload("res://arcade/cast/blob.gd")
const Cast = preload("res://arcade/cast/actors.gd")
const FungiModel = preload("res://arcade/cast/electric_fungi.gd")
const HazardModel = preload("res://arcade/cast/hazard_model.gd")
const Terrain = preload("res://arcade/rock/terrain.gd")
const Grass = preload("res://arcade/rock/grass.gd")
const Map = preload("res://arcade/burrow.gd")
const Facets = preload("res://arcade/vista/facets.gd")
const Waterworks = preload("res://arcade/rock/waterworks.gd")
const Vista = preload("res://arcade/vista/surface.gd")
const Instruments = preload("res://arcade/instruments.gd")
const Earcons = preload("res://arcade/earcons.gd")
const STEP := 1.0/60
const PASSAGE_SECONDS := 1.36
const HEART_GAIN := ["","+⅛ di cuore","+¼ di cuore","+⅜ di cuore","+½ cuore","+⅝ di cuore","+¾ di cuore","+⅞ di cuore","+1 cuore"]
var destination := "Ocra"
var training_requested := false
var story_route := false
@export var expedition_requested := false
var ocra_departed := false
# Keep simulation data only. Rebuild the 3D scene on each visit.
var expeditions := {}
var crew: Rush.Crew
var ship_belt: Rush.Belt
var bubble_capacity := 1
var team_capacity := 1
var depart_ocra: Callable
const OrbitalExit = preload("res://arcade/story/orbital_exit.gd")
const OrbitalArrival = preload("res://arcade/story/orbital_arrival.gd")
var arrival: OrbitalArrival
var flight: OrbitalExit
var aboard := false
var s: Rush
var camera := Camera3D.new()
var surface_mask := camera.cull_mask
var center := Rush.START+Vector2(.65,1.10)
var terrain := Terrain.new()
var grass := Grass.new()
var silk: Node3D
var vista := Vista.new()
var cast := Cast.new()
const LapilliModel = preload("res://arcade/cast/lapilli.gd")
var lapilli_models: Dictionary[Vector2,LapilliModel] = {}
var fungi: FungiModel
const WetlandModel = preload("res://arcade/cast/duna_wetland.gd")
var wetland: WetlandModel
var buds := {}
var mother_gems := preload("res://arcade/cast/mother_gem.gd").new()
var encounters: Array[HazardModel] = []
var hero: Node3D
var explorer_skulls := {} # Ladder foot -> visor and its own pulse material.
var field_pack: Node3D
var shock := preload("res://arcade/cast/shock.gd").new()
var buddy: Node3D
var visor: ColorRect
var hud := Instruments.new()
var audio := Earcons.new()
var lamp := OmniLight3D.new()
var arc_light := OmniLight3D.new()
var springs := Waterworks.new()
var ladders: MeshInstance3D
var falling_ladder: MeshInstance3D
var falling_ladder_id := -1
var pets: Array[Node3D] = []
var enemies: Array[Blob] = []
var openings: Array[Blob.Opening] = []
var queued := {}
var wait_fire_release := false
var pad_id := -1
var shake := 0.0
var frame_time := 0.0
# Last completed simulation interval. Never feed interpolated coordinates into Rush.
var previous_time := -INF
var previous_pos := Vector2.ZERO
var previous_vel := Vector2.ZERO
var previous_squash := 0.
var previous_facing := 1.
var previous_grip: Rush.Hazard
var old_aa: int
var active := true
var map_preview := false
var map_patch: Variant = null
var album_loaded := false
var album_retry_at := 0.
var input_disabled := false
const Opening := preload("res://arcade/album/opening.tscn")
var reveal: Node3D
var tutorial_pilot := preload("res://arcade/tutorial_pilot.gd").new()
var entering := false
const LANDING_SECONDS := 2.2
var landing_left := 0.
var passage_time := 0.
var passenger_starts: Array[Vector2] = []

func _ready() -> void:
	if destination=="Ocra" and not training_requested and not expedition_requested and not story_route:
		destination = "Ferrum"
	hud.ocra_departed = ocra_departed
	var training := training_requested and destination=="Ocra"
	if not s:
		s = Rush.new(destination,randi(),randi(),training,true,expedition_requested,map_patch)
	if crew:
		s.board_crew(crew)
	else:
		crew = s.crew
	if crew.aboard or ship_belt:
		s.levels.team = team_capacity
	if ship_belt and not training:
		s.levels.cargo = bubble_capacity
		s.belt = ship_belt
		s.belt.reset_effects()
	hud.preferences.load_preferences()
	if training:
		hud.tutorial = hud.Tutorial.new()
		hud.tutorial.battery = hud.chart.battery
		hud.tutorial.battery_charged = ocra_departed
		s.tutorial_guiding = not ocra_departed
	hud.tutorial_projection.pilot = tutorial_pilot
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
	lamp.omni_range = s.belt.lamp_range(0)
	lamp.light_energy = 2.7
	add_child(vista)
	vista.setup(destination,training)
	if destination=="Concordia":
		silk = preload("res://arcade/concordia/silk.gd").new()
		add_child(silk)
		silk.setup(s.world)
		silk.bind_nests(s)
	if destination=="Vulcania":
		vista._caldera.refresh(s.world)
	add_child(mother_gems)
	add_child(terrain)
	terrain.setup(s.world.cells,destination,training,s.world.plant_roots,s.world.steel)
	if destination=="Vulcania":
		vista._caldera.bind_rock(terrain._material,s,terrain.vent_junctions,terrain.thermal_seams)
	if s.sandstorm:
		vista._wind.configure(s.sandstorm,s.world.cells)
		terrain.set_sand_jets(s.sandstorm.jets)
	if destination=="Fulmen":
		_fulmen_camp()
	add_child(grass)
	if destination!="Vulcania":
		grass.setup(s)
	add_child(springs)
	springs.setup(s.world)
	if not s.world.wetland.is_empty() or (destination in ["Vulcania","Concordia"] and not s.world.marsh_grass.is_empty()):
		wetland = WetlandModel.new()
		add_child(wetland)
		wetland.setup(s.world)
	for cell: Vector2i in s.world.buds:
		var bud := HazardModel.Vine.new()
		add_child(bud)
		bud.position = Vector3(cell.x+.5,cell.y+1.,-.32)
		bud.build(cast,true)
		buds[cell] = bud
	if map_preview and destination=="Duna" and s.hazards.any(func(h): return h.bloom!=null):
		s.death_spore_gas = 1 # Provisional green only in editor playtests.
		s.gas_ammo[1] = maxi(s.gas_ammo[1],12)
	if map_preview and destination=="Ferrum" and s.hazards.any(func(h): return h.vent!=null):
		s.cirripede_gas=1
		s.gas_ammo[1]=maxi(s.gas_ammo[1],12)
	for nest in s.lapilli:
		lapilli_models[nest] = LapilliModel.new(s.lapilli[nest])
		add_child(lapilli_models[nest])
	for h in s.hazards:
		var model := HazardModel.new()
		add_child(model)
		model.setup(h,cast)
		if destination=="Vulcania" and model.melt:
			model.melt.set_shader_parameter("luminance_scale",.94)
			model.droplets.set_shader_parameter("luminance_scale",.94)
		if model.flower:
			model.flower.refresh_pearls(s.world)
		encounters.append(model)
	if s.fungi:
		fungi = FungiModel.new()
		add_child(fungi)
		fungi.setup(s.fungi)
	audio.planet = "Cenere" if training else destination
	add_child(audio)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.s = s
	if destination=="Fulmen":
		visor = ColorRect.new()
		visor.visible = false
		visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visor.material = ShaderMaterial.new()
		visor.material.shader = preload("res://arcade/miopia_visor.gdshader")
		layer.add_child(visor)
		visor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	if s.world.darkness>0 or not s.world.crystals.is_empty():
		if not hud.torch:
			hud.torch = Instruments.HelmetLight.new()
		hud.torch.setup(self,s.world)
		if hud.torch.enabled:
			lamp.visible = false
			hud.pointer = Vector2(920,405)
	hero = actor("hero")
	hero.add_child(shock)
	hero.scale = Vector3.ONE*Rush.HERO_SCALE
	buddy = actor("robbie")
	var portrait := preload("res://arcade/cast/portrait.gd").new()
	hud.add_child(portrait)
	var model = cast.make("robbie")
	model.body.rotation = Vector3.ZERO
	model.head.scale.y = 1.
	portrait.portrait_ready.connect(func(texture: Texture2D):
		hud.comms.portraits[&"ROBBIE"] = texture
		hud.queue_redraw()
	)
	portrait.setup(model)
	for f in s.friends:
		pets.append(actor(f.kind))
	for i in s.blobs.slot_count:
		var node := Blob.new()
		node.hide()
		add_child(node)
		enemies.append(node)
	var outcrops := Facets.new()
	for f in s.blobs.fissures:
		if f.origin.y>=0. and destination=="Ferrum":
			var rock_sprite := Sprite3D.new()
			rock_sprite.texture = preload("res://arcade/rock/ferrum_outcrop.png")
			# Align the solid face (53% across, 43% above the base) with the shader.
			rock_sprite.pixel_size = maxf(.98, (f.origin.y+.08)/.43) / rock_sprite.texture.get_height()
			rock_sprite.offset = Vector2(-.03,.47) * rock_sprite.texture.get_size()
			rock_sprite.position = Vector3(f.origin.x,-.08,-3.96)
			rock_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(rock_sprite)
		elif f.origin.y>=0. and destination!="Viridia":
			terrain.outcrop(outcrops,f.origin)
		var opening := Blob.Opening.new(f,terrain.fissure_material(f.origin),destination=="Viridia" and f.origin.y>=0.)
		add_child(opening)
		openings.append(opening)
	if not outcrops.points.is_empty():
		var rock := StandardMaterial3D.new()
		rock.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rock.vertex_color_use_as_albedo = true
		rock.cull_mode = BaseMaterial3D.CULL_DISABLED
		outcrops.finish(self,"Surface rock",rock)
	if training or not s.world.ladders.is_empty():
		draw_ladders()
	_start_passage(false)

func _fulmen_camp() -> void:
	for foot: Vector2i in [Map.Mine.ENTRY,Map.Mine.HATCH]:
		var prone := foot==Map.Mine.ENTRY
		var cell := Map.Mine.FIRST_SUIT if prone else Map.Mine.SECOND_SUIT
		if s.world.cells.has(cell) or not s.world.cells.has(cell+Vector2i.UP):
			continue
		var suit := cast.lost_explorer(prone)
		add_child(suit)
		suit.position = Vector3(cell.x+(.10 if prone else .42),cell.y,-.5)
		suit.scale = Vector3.ONE*Rush.HERO_SCALE*1.14
		var skull := shock.make_skull(cast,suit.face_window)
		skull.position = Vector3(.117,-.038,.081)
		skull.scale = Vector3.ONE*.79
		cast.group_parts(skull,"explorer_skull")
		var signal_material := ShaderMaterial.new()
		signal_material.shader = preload("res://arcade/cast/visor_skull.gdshader")
		signal_material.render_priority = -1
		for piece: MeshInstance3D in skull.get_children():
			piece.material_override = signal_material
		cast.glow(skull,"51eaff",0,0,.12,1.33,1.18,.25)
		skull.hide()
		explorer_skulls[foot] = {"skull":skull,"material":signal_material}
	if s.world.gadget_positions.has("jetpack") and s.gadget_visible("jetpack"):
		field_pack = cast.jetpack(self)
		field_pack.rotation.z = -.16
		cast.glow(field_pack,"69eeff",-.09,0,-.26,1.65,1.65,.69)
		cast.group_parts(field_pack,"field_pack")

func _sync_fulmen(t: float) -> void:
	var fronts := terrain.sync_storm(t,s.world.event_interval)
	for foot: Vector2i in explorer_skulls:
		var visor: Dictionary = explorer_skulls[foot]
		var pulse := Rush.Storm.ladder_pulse(fronts,s.world.ladders,foot)
		visor.skull.visible = pulse>0.
		if pulse>0.:
			visor.material.set_shader_parameter("opacity",pulse)
	if field_pack:
		field_pack.visible = s.gadget_visible("jetpack")
		var p := s.jetpack_display_position()
		field_pack.position = Vector3(p.x,p.y,.04)

func _ladder_segment(g,origin: Vector3) -> void:
	g.origin = origin
	var rail := Color("7092ac") if destination=="Vulcania" else Color("ff993a")
	var rung := Color("bdd5e2") if destination=="Vulcania" else Color("ffd66c")
	for side in [-.34,.34]:
		g.tube(Vector3(side,0,0),Vector3(side,1,0),.044,.044,rail,7)
		g.box(side,.03,.01,.124,.135,.11,Color("525572"))
		g.box(side,.04,.067,.07,.045,.02,Color("78f4ff"),.005)
	for j in 3:
		var y := (j+.5)*Map.RUNG
		g.tube(Vector3(-.34,y,.01),Vector3(.34,y,.01),.035,.035,rung,7)

func _ladder_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func draw_ladders() -> void:
	if destination=="Vulcania":
		vista._caldera.invalidate_ladders()
	if destination=="Fulmen":
		terrain.connect_ladders(s.world.ladders)
	if is_instance_valid(ladders):
		ladders.queue_free()
	if s.world.ladders.is_empty() and not s.world.practice_world:
		return
	var g := Facets.new()
	if s.world.practice_world:
		for y in range(-7,0):
			_ladder_segment(g,Vector3(Map.SIDE_LADDER_X+.5,y,-.89))
	for cell: Vector2i in s.world.ladders:
		_ladder_segment(g,Vector3(cell.x+.5,cell.y,-.89))
	ladders = g.finish(self,"Scale",_ladder_material())

func _draw_ladder_drop() -> void:
	var drop := s.ladder_drop
	if drop.is_empty():
		if is_instance_valid(falling_ladder):
			falling_ladder.queue_free()
			falling_ladder = null
		return
	if not is_instance_valid(falling_ladder) or falling_ladder_id!=drop.id:
		if is_instance_valid(falling_ladder):
			falling_ladder.queue_free()
		falling_ladder_id = drop.id
		var g := Facets.new()
		for i in drop.count:
			_ladder_segment(g,Vector3(0.,-i,-.89))
		falling_ladder = g.finish(self,"Tratti di scala in discesa",_ladder_material())
	var progress := clampf(drop.elapsed/drop.duration,0.,1.)
	falling_ladder.position = Vector3(drop.entry.x+.5,lerpf(drop.start,drop.top,progress*progress),0.)

func actor(kind: String) -> Node3D:
	var node := cast.make(kind)
	add_child(node)
	return node

func _exit_tree() -> void:
	if is_instance_valid(reveal):
		reveal.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if get_viewport():
		get_viewport().msaa_3d = old_aa as Viewport.MSAA

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready() and hud.started and not s.ended and not input_disabled and not hud.paused and not hud.in_transit:
		pause_run(true)

func pause_run(value: bool) -> void:
	s.winding = 0.
	s.intake.stop()
	audio.intake(false,0.)
	wait_fire_release = true
	hud.page = ""
	hud.paused = value
	audio.pause_music(value)
	hud.selected = 0
	queued.clear()
	hud.building = false
	hud.pointing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.queue_redraw()

func board() -> void:
	if not hud.in_transit and not hud.paused and not s.ended and not s.captor and s.at_ship():
		_start_passage(true)

func _start_passage(inward: bool) -> void:
	camera.cull_mask = surface_mask
	s.belt.reset_effects()
	aboard = false
	entering = inward
	passage_time = 0.
	passenger_starts.clear()
	for bubble in s.parcels():
		bubble.start = bubble.p
	for f in s.friends:
		passenger_starts.append(f.p)
	pause_run(false)
	if inward:
		hud.started = true
		hud.advice.reset_trip()
	hud.in_transit = true
	hud.toast_time = 0.
	hud.trail.clear()
	shake = 0.
	previous_time = -INF
	frame_time = 0.
	s.charge = 0.
	s.fork_time = 0.
	s.thrust = false
	s.boost = 0.
	s.buffer = 0.
	s.climbing = false
	s.vel = Vector2.ZERO
	s.squash = 0.
	s.aim = Vector2(s.facing,0)
	hero.show()
	render_run(0.)
	advance_passage(0.)

# A separate clock keeps the mission, including hazards and timed effects,
# still until the player has control again. Both directions start closed.
func advance_passage(dt: float) -> void:
	if not hud.in_transit:
		return
	if landing_left>0.:
		landing_left = maxf(0.,landing_left-dt)
		var descent := 1.-landing_left/LANDING_SECONDS
		var height := 9.*(1.-descent)*(1.-descent)
		vista.cabin.lander.position.y = height
		# Once the pads touch, the body uses the remaining travel to settle.
		var deployed := smoothstep(.27,.84,descent)
		vista.cabin.deploy(deployed,minf(height,.22)*deployed)
		hero.visible = landing_left==0.
		buddy.visible = hero.visible
		if landing_left>0.:
			return
		dt = 0.
	var last := passage_time/PASSAGE_SECONDS
	passage_time = minf(passage_time+dt,PASSAGE_SECONDS)
	var u := passage_time/PASSAGE_SECONDS
	var open := smoothstep(.035,.29,u)-smoothstep(.72,.93,u)
	var bump := maxf(0.,u-(.55 if entering else .32))
	var spring := sin(bump*34.)*exp(-8.*bump)*(1.-smoothstep(.85,1.,u))
	var click := maxf(0.,u-.93)
	vista.cabin.passage(open,.043*spring*s.facing,.057*spring+.018*sin(PI*click/.07))
	if entering and s.hearts<ceilf(s.hearts):
		hud.healing_progress = u
		if last<.76 and u>=.76:
			audio.play("heal")
	if entering and s.stain>0. and last<.48 and u>=.48:
		hud.spray(Vector2(Map.SHAFT,1.18),18,Color("cafff9"),2.6,7.,false)
		audio.play("clean")
	if last<.035 and u>=.035:
		audio.play("ship_open",1.,-9.)
	if last<.72 and u>=.72:
		audio.play("ship_close",1.,-10.)
	if last<.93 and u>=.93:
		audio.play("ship_lock",1.,-13.)
	var t := s.time+passage_time
	# On exit, lead into the frozen mission clock without replaying a strike.
	var sky_time := t-PASSAGE_SECONDS if destination=="Fulmen" and not entering else t
	vista.follow(center,sky_time,s.world.event_interval)
	if destination=="Fulmen":
		_sync_fulmen(sky_time)
	hud.update_frame(dt,center,false)
	_cross_sill(t,u)
	_passengers(t,u)
	if u>=1.:
		_finish_passage()

func _cross_sill(t: float, u: float) -> void:
	var phase := u if entering else 1.-u
	var align := smoothstep(.03,.38,phase)
	var depth := smoothstep(.30,.66,phase)
	var turn := smoothstep(.06,.27,phase)
	var walk := clampf((u-(.05 if entering else .30))/.62,0.,1.)
	var sole := (s.pos.y-Rush.HALF.y)*(1.-align)
	var size := Rush.HERO_SCALE*(1.-.08*depth)
	var x := lerpf(s.pos.x,Map.SHAFT,align)
	hero.position = Vector3(x,sole+.87*size,(vista.cabin.SHIP.z-.67)*depth)
	hero.scale = Vector3.ONE*size
	var impact := maxf(0.,u-(.49 if entering else .83))
	var landing := .12*sin(impact*39.)*exp(-19.*impact)
	hero.hatch_pose(t,s.facing,entering,turn,walk,landing)
	hud.healing_origin = Vector2(hero.position.x,hero.position.y)
	if entering and s.stain>0.:
		var tint := s.suit_tint()
		tint.a *= 1.-smoothstep(.48,.72,u)
		hero.set_stain(tint)
	lamp.position = hero.position+Vector3(0,.44,1.3)

func _passengers(t: float, u: float) -> void:
	var doorway := Vector2(Map.SHAFT,1.71)
	var parked := Rush.START+Vector2(-1.65*s.facing,.46)
	set_position_xy(buddy,s.buddy.lerp(parked,smoothstep(0.,.56,u)))
	buddy.pose(t,Vector2.ZERO,s.facing,false,false,s.aim,0.,0.,0.)
	hud.bubble_scale = 1.-smoothstep(.53,.71,u) if entering else 1.
	if entering:
		for bubble in s.parcels():
			var progress := smoothstep(.18,.71,u)
			bubble.p = bubble.start.lerp(doorway,progress)+Vector2.UP*.44*sin(PI*progress)
	for i in pets.size():
		var f := s.friends[i]
		var index := s.squad.find(f.kind)
		var cargo := s.transporting(f.kind)
		if not cargo and index<0:
			continue
		var stagger := .04*i
		var travel := smoothstep(.18+stagger,.71,u) if entering else smoothstep(.31+stagger,.89+stagger,u)
		var end := doorway if entering else Rush.START+s.squad_offset(index)
		f.p = (passenger_starts[i] if entering else doorway).lerp(end,travel)
		f.p.y += (.44+.09*i)*sin(PI*travel)
		var size := hud.bubble_scale if entering else smoothstep(.31+stagger,.51+stagger,u)
		var pet := pets[i]
		pet.visible = size>.05
		if pet.visible:
			set_position_xy(pet,f.p)
			pet.scale = Vector3.ONE*size*(.37 if cargo else .57)
			pet.pose(t+f.phase,Vector2.ZERO,s.facing,false,false,Vector2.ZERO,0.,0.,0.)

func _finish_passage() -> void:
	hud.in_transit = false
	hud.healing_progress = -1.
	hud.bubble_scale = 1.
	hero.scale = Vector3.ONE*Rush.HERO_SCALE
	s.pos = Rush.START
	s.reset_tail()
	s.buddy = Vector2(buddy.position.x,buddy.position.y)
	s.grounded = true
	aboard = entering
	if entering:
		var cargo := s.cargo_used()
		var value := s.risk_value()
		var ingredients := s.ingredient_count(s.pending_ingredients)
		var washed := s.stain>0.
		var before := s.hearts
		s.dock()
		if hud.tutorial:
			hud.tutorial.boarded(before,s.hearts)
		var charged: bool = hud.tutorial!=null and hud.tutorial.dock(s)
		hero.hide()
		pause_run(true)
		surface_mask = camera.cull_mask
		camera.cull_mask = 0 # La plancia copre tutta la scena 3D.
		hud.board.reset()
		hud.page = "training_ship" if hud.tutorial else ("expedition_ship" if s.expedition_enabled else "lab")
		var bubbles := "1 bolla" if cargo==1 else "%d bolle"%cargo
		hud.notice = "Al sicuro   ·   %s   ·   %s"%[bubbles,Rush.Gems.amount(value)] if cargo or value else ""
		if ingredients:
			hud.notice += ("   ·   " if hud.notice else "Al sicuro   ·   ")+("1 ingrediente" if ingredients==1 else "%d ingredienti"%ingredients)
		if charged:
			hud.notice = "Robbie  ·  Batteria cosmica ricaricata!"
			audio.play("upgrade")
		if washed:
			hud.notice += "   ·   Tuta pulita" if not hud.notice.is_empty() else "Tuta pulita"
		if s.hearts>before:
			var gain := HEART_GAIN[roundi((s.hearts-before)*8.)] as String
			hud.notice += ("   ·   " if not hud.notice.is_empty() else "")+gain
	elif not input_disabled and not get_window().has_focus():
		pause_run(true)
	render_run(0.)

	if aboard and s.pack_receipts:
		input_disabled = true
		hud.get_parent().hide()
		hide()
		_next_pack()

func _next_pack() -> void:
	if is_instance_valid(reveal):
		reveal.queue_free()
		reveal = null
	if s.pack_receipts:
		reveal = Opening.instantiate()
		reveal.delivery = true
		var receipt: Dictionary = s.pack_receipts.pop_front()
		reveal.selection = receipt.selection
		reveal.count = receipt.selection.size()
		reveal.rewards = receipt.rewards
		reveal.more_boxes = not s.pack_receipts.is_empty()
		reveal.finished.connect(_next_pack,CONNECT_ONE_SHOT)
		get_parent().add_child(reveal)
		return
	camera.make_current()
	show()
	hud.get_parent().show()
	hud.notice = "Figurine a bordo · %d"%s.delivered_cards.size()
	hud.queue_redraw()
	input_disabled = false

func reorder(index: int, step: int) -> void:
	if aboard and hud.page=="order" and index>0:
		s.move_mode(index-1,step)
		hud.selected = 1+posmod(index-1+step,s.order.size())
		hud.queue_redraw()

func _arrive_from_chart(target: int) -> void:
	if arrival!=null:
		return
	arrival = OrbitalArrival.new()
	arrival.source = hud.chart
	arrival.destination = target
	arrival.orbit_only = hud.chart.orbit_only and target!=hud.chart.start
	arrival.finished.connect(_finish_chart_arrival.bind(target,arrival.orbit_only),CONNECT_DEFERRED)
	add_child(arrival)

func _finish_chart_arrival(target: int, orbit_only: bool) -> void:
	arrival = null
	if orbit_only:
		hud.selected = target+1
		hud.queue_redraw()
		return
	if hud.chart.PLANETS[target]==_chart_planet():
		hud.orbital_origin = ""
		hud.chart_from_pause = false
		landing_left = LANDING_SECONDS
		_start_passage(false)
	else:
		restart(hud.chart.PLANETS[target],true)

func _chart_planet() -> String:
	if hud.tutorial:
		return "Cenere"
	return "Nox" if destination=="Abisso" else destination

func _chart_completion() -> int:
	if hud.tutorial:
		return 100 if hud.tutorial.battery_charged else clampi(roundi(100.*s.blue_available/Instruments.Tutorial.BLUE_GOAL),0,99)
	if s.expedition_enabled:
		return clampi(roundi(100.*s.blue_available/Rush.Expedition.GOAL),0,100)
	return clampi(roundi(100.*s.banked_progress()/Rush.GOAL),0,100)

func _launch_to_chart() -> void:
	hud.orbital_origin = hud.page
	hud.chart_from_pause = false
	var here := _chart_planet()
	hud.chart.begin(here)
	hud.chart.local_action_enabled = true
	if not hud.tutorial or hud.tutorial.battery_charged:
		hud.chart.travel_targets = Design.PLAYABLE.duplicate()
		if not ocra_departed and not hud.tutorial:
			hud.chart.travel_targets.erase("Cenere")
	# Leave room for the orbit and label above the chart footer.
	var chart_y := hud.chart.project(hud.chart.centres[hud.chart.start]).y
	hud.chart.offset.y = minf(0.,hud.chart.VIEW.end.y-84.-chart_y)
	hud.chart.completion[here] = _chart_completion()
	hud.page = "departure"
	hud.selected = 1+hud.chart.start
	hud.self_modulate.a = 0.
	hud.queue_redraw()
	flight = OrbitalExit.new()
	flight.chart = hud.chart
	hud.add_child(flight)
	flight.show_behind_parent = true

func _advance_flight(seconds: float) -> void:
	flight.seek(seconds)
	hud.self_modulate.a = smoothstep(OrbitalExit.REVEAL,OrbitalExit.DURATION,flight.clock)
	if flight.clock>=OrbitalExit.REVEAL:
		hud.page = "chart"
		hud.chart.flight_phase = flight.angle
		hud.chart.advance_orbit(seconds-flight.clock)
		hud.queue_redraw()
	if flight.clock>=OrbitalExit.DURATION:
		flight.queue_free()
		flight = null

func select(index: int) -> void:
	if flight or hud.in_transit or index<0 or index>=hud.labels().size():
		return
	if hud.page in ["lab","order","belt","expedition_ship","training_ship"] and not aboard:
		return
	if hud.page.is_empty() and not s.ended:
		if not hud.paused:
			return
		match index:
			0: pause_run(false)
			1: toggle_audio()
			2,3: _adjust_volume(index,1)
		return
	if hud.page in hud.board.HOME:
		hud.board.activate(self,index)
		return
	if hud.page=="belt":
		Instruments.Lab.activate(self,index)
		hud.queue_redraw()
		return
	if hud.page=="order":
		if index==0:
			hud.page = "expedition_ship" if s.expedition_enabled else "lab"
			hud.selected = 3
			hud.queue_redraw()
		else:
			reorder(index,-1)
		return
	if hud.page=="chart":
		if index==hud.chart.BACK and hud.board.inspecting:
			hud.board.inspecting = false
			hud.page = "training_ship" if hud.tutorial else ("expedition_ship" if s.expedition_enabled else "lab")
			hud.selected = 4
		elif index==hud.chart.BACK and not hud.orbital_origin.is_empty():
			if hud.chart.PLANETS[hud.chart.start]!=_chart_planet():
				_arrive_from_chart(hud.chart.start)
				return
			hud.page = hud.orbital_origin
			hud.orbital_origin = ""
			hud.selected = Instruments.Lab.LAUNCH if hud.page=="lab" else 1
		elif index==hud.chart.BACK:
			hud.page = "" if hud.chart_from_pause else "planets"
			hud.selected = 0 if hud.chart_from_pause else hud.destinations().size()+1
			hud.chart_from_pause = false
		elif index in [hud.chart.LEVEL,hud.chart.RESET]:
			hud.chart.choose(index)
		else:
			hud.chart.inspected = index-1
		hud.queue_redraw()
		return
	if hud.page=="planets":
		if index==hud.destinations().size()+1:
			hud.chart_from_pause = false
			hud.chart.begin(_chart_planet())
			hud.chart.local_action_enabled = true
			hud.chart.landed = true
			hud.chart.completion[_chart_planet()] = _chart_completion()
			hud.page = "chart"
			hud.selected = 1+hud.chart.start
			hud.queue_redraw()
		elif index==0:
			hud.page = ""
			hud.selected = 0
			hud.queue_redraw()
		else:
			restart(hud.destinations()[index-1])
		return
	if hud.page.is_empty() and index==hud.labels().size()-1:
		var here := _chart_planet()
		hud.chart.begin(here)
		hud.chart.local_action_enabled = true
		hud.chart.landed = true
		hud.chart.completion[here] = _chart_completion()
		hud.chart_from_pause = true
		hud.page = "chart"
		hud.selected = 1+hud.chart.start
		hud.queue_redraw()
		return
	var action := index
	if s.ended:
		if index==0:
			action = 4 if s.won and not (hud.tutorial or s.expedition_enabled) else 5
		elif index==2:
			action = 3
	match action:
		0: pause_run(false)
		1: restart()
		2: toggle_audio()
		3:
			hud.page = "planets"
			hud.selected = 0
			hud.queue_redraw()
		4:
			s.continue_exploring()
			pause_run(false)
		5:
			s.respawn()
			center = s.pos+Vector2(.65,1.10)
			_start_passage(false)

func restart(planet := destination, orbital_landing := false) -> void:
	var here := _chart_planet()
	if orbital_landing:
		if hud.tutorial and not hud.tutorial.battery_charged:
			return
		if planet not in Design.PLAYABLE or (planet=="Cenere" and not ocra_departed):
			return
		var origin := here if hud.orbital_origin.is_empty() else str(hud.chart.PLANETS[hud.chart.start])
		if origin!=planet and not hud.chart.direct_route(origin,planet):
			return
		expeditions[here] = s
		hud.chart.completion[here] = _chart_completion()
	elif (ocra_departed or hud.tutorial) and planet!=destination:
		return
	var hi := maxi(s.score,hud.hi_score)
	var mute := audio.muted
	var pad := hud.pad
	active = false
	var next = load("res://arcade/ocra.tscn").instantiate()
	next.training_requested = planet=="Cenere" if orbital_landing else training_requested
	next.destination = "Ocra" if next.training_requested else planet
	next.map_preview = map_preview
	if map_preview and not orbital_landing and planet==destination:
		next.map_patch = map_patch
	next.depart_ocra = depart_ocra
	next.ocra_departed = ocra_departed or (orbital_landing and hud.tutorial!=null)
	next.expedition_requested = planet=="Ocra" and not next.training_requested
	next.story_route = story_route or training_requested
	next.hud.chart.battery = hud.chart.battery
	next.hud.chart.completion = hud.chart.completion.duplicate()
	next.expeditions = expeditions
	next.crew = crew
	next.team_capacity = s.levels.team
	next.ship_belt = ship_belt
	if orbital_landing:
		next.ship_belt = ship_belt if hud.tutorial else s.belt
		next.bubble_capacity = bubble_capacity if hud.tutorial else s.levels.cargo
		next.s = expeditions.get(planet)
		# "here" is the last surface visited, even after orbit-only jumps.
		if next.s and here!=planet:
			next.s.repopulate_roosts()
		expeditions.erase(planet)
		next.landing_left = next.LANDING_SECONDS
	next.hud.hi_score = hi
	next.hud.pad = pad
	next.audio.muted = mute
	next.hud.muted = mute
	audio.stop_all()
	var tree := get_tree()
	var parent := get_parent()
	var was_current := self == tree.current_scene
	parent.remove_child(self)
	parent.add_child(next)
	if was_current:
		tree.current_scene = next
	queue_free()

func _adjust_volume(index: int, step: int) -> void:
	var prefs = hud.preferences
	if index==2:
		prefs.music = clampf(snappedf(prefs.music+step*.1,.1),0.,1.)
	else:
		prefs.effects = clampf(snappedf(prefs.effects+step*.1,.1),0.,1.)
	prefs.apply()
	if prefs.save()!=OK:
		push_warning("Impossibile salvare le preferenze audio")
	hud.queue_redraw()

func toggle_audio() -> void:
	audio.muted = not audio.muted
	hud.muted = audio.muted
	hud.toast = "Audio disattivato" if audio.muted else "Audio attivato"
	hud.toast_time = 1.25
	hud.queue_redraw()

func _queue_fire(modifier: bool) -> void:
	queued.fire = true
	if (modifier or Input.is_key_pressed(KEY_SHIFT)) and not s.practice_enabled and not s.expedition_enabled:
		if not s.builder_available:
			queued.erase("fire")
			wait_fire_release = true
			hud.toast = "Monta Crea blocchi sulla cintura"
			hud.toast_time = 1.5 if s.shows_help() else 0.
			return
		queued.cube = hud.world_pointer()

func _use_slot(slot: int) -> void:
	if s.practice_enabled or aboard or hud.paused or hud.in_transit:
		return
	queued.belt = slot
	wait_fire_release = true
	queued.erase("fire")
	queued.erase("cube")

func _input(event: InputEvent) -> void:
	if arrival!=null:
		return
	if flight and not input_disabled:
		if event.is_pressed() and not event.is_echo() and (
				(event is InputEventKey and event.keycode==KEY_ESCAPE) or
				(event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START)):
			_advance_flight(OrbitalExit.DURATION)
		get_viewport().set_input_as_handled()
		return
	if not active or input_disabled or not is_node_ready() or hud.in_transit:
		return
	var menu := hud.paused or s.ended
	if hud.uses_torch() and not menu and event is InputEventKey and event.pressed and not event.echo:
		if hud.torch.command(event.keycode,s.time):
			hud.started = true
			return
	if hud.page=="belt" and Instruments.Lab.scroll_input(hud,event):
		return
	if not map_preview and menu and hud.page=="chart" and hud.chart.test_click(event,get_tree()):
		hud.queue_redraw()
		return
	if menu and hud.page=="chart" and hud.chart.handle(event):
		if hud.chart.requested_travel>=0:
			var target: int = hud.chart.requested_travel
			hud.chart.requested_travel = -1
			if hud.board.inspecting and target==hud.chart.start:
				select(hud.chart.BACK)
				select(1)
			elif not hud.orbital_origin.is_empty():
				_arrive_from_chart(target)
			return
		var clicked: int = hud.chart.take_click()
		if clicked>=0:
			hud.selected = clicked+1
			select(hud.selected)
		hud.queue_redraw()
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		hud.pad = false
		hud.pointer = event.position
		if menu:
			for i in hud.labels().size():
				var hit: bool = hud.board.hit(i,event.position,s.levels.team) if hud.page in hud.board.HOME else hud.button(i).has_point(event.position)
				if hit:
					if hud.selected!=i:
						hud.selected = i
						hud.queue_redraw()
					if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
						if hud.page.is_empty() and not s.ended and i in [2,3]:
							_adjust_volume(i,-1 if event.position.x<hud.button(i).get_center().x else 1)
						elif hud.page=="order" and i>0 and event.position.x>=850:
							reorder(i,1)
						else:
							select(i)
					return
		elif not hud.building and not hud.task_at(event.position).is_empty():
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				hud.toggle_task(hud.task_at(event.position))
				wait_fire_release = true
				queued.erase("fire")
			hud.pointing = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not hud.building and hud.belt_at(event.position)>=0:
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				_use_slot(hud.belt_at(event.position))
			hud.pointing = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not hud.building and hud.ladder_rect().has_point(event.position):
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				queued.ladder = true
				wait_fire_release = true
				queued.erase("fire")
			hud.pointing = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif not hud.building and hud.tool_at(event.position)>=0:
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				_change_mode(hud.tool_at(event.position))
			hud.pointing = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event is InputEventMouseMotion and (s.mode==Rush.SUCTION or hud.uses_torch()) and not hud.building:
			if hud.uses_torch():
				hud.started = true
			hud.pointing = true
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		elif event is InputEventMouseButton and event.pressed:
			hud.pointing = true
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					_queue_fire(event.shift_pressed)
				MOUSE_BUTTON_RIGHT:
					_change_mode()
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
		if event.keycode==KEY_SHIFT and not menu and s.builder_available:
			hud.pointer = get_viewport().get_mouse_position()
			hud.pointing = false
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if event.pressed else Input.MOUSE_MODE_VISIBLE
			return
	else:
		return
	if not event.is_pressed() or event.is_echo():
		return
	if not hud.uses_torch() or hud.pad or menu:
		hud.pointing = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var k: int = event.keycode if event is InputEventKey else KEY_NONE
	var b: int = event.button_index if event is InputEventJoypadButton else -1
	if k == KEY_M or (menu and b == JOY_BUTTON_Y):
		toggle_audio()
	elif k in [KEY_ESCAPE,KEY_P] or b == JOY_BUTTON_START:
		if not hud.page.is_empty():
			select(0)
		elif not s.ended:
			pause_run(not hud.paused)
	elif menu:
		if k == KEY_R and s.ended and hud.page.is_empty():
			restart()
		elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or b == JOY_BUTTON_A:
			select(hud.selected)
		else:
			var dx := int(k in [KEY_RIGHT,KEY_D] or b==JOY_BUTTON_DPAD_RIGHT)-int(k in [KEY_LEFT,KEY_A] or b==JOY_BUTTON_DPAD_LEFT)
			var dy := int(k in [KEY_DOWN,KEY_S] or b==JOY_BUTTON_DPAD_DOWN)-int(k in [KEY_UP,KEY_W] or b==JOY_BUTTON_DPAD_UP)
			if hud.page.is_empty() and not s.ended and hud.selected in [2,3] and dx:
				_adjust_volume(hud.selected,dx)
			elif hud.page=="chart" and (dx or dy):
				hud.selected = posmod(hud.selected+(dx if dx else dy),hud.labels().size())
			elif hud.page in hud.board.HOME and (dx or dy):
				hud.selected = hud.board.navigate(hud,Vector2(dx,dy))
			elif hud.page=="belt" and (dx or dy):
				hud.selected = Instruments.Lab.navigate(hud,dx,dy)
			elif hud.page=="order" and dx:
				reorder(hud.selected,dx)
			elif dy:
				hud.selected = posmod(hud.selected+dy,hud.labels().size())
		hud.queue_redraw()
	elif k == KEY_E or b == JOY_BUTTON_BACK:
		board()
	elif k == KEY_SPACE or b == JOY_BUTTON_A:
		queued.jump = true
	elif k>=KEY_1 and k<=KEY_6:
		_change_mode(k-KEY_1)
	elif k in [KEY_Z,KEY_X,KEY_C]:
		_use_slot([KEY_Z,KEY_X,KEY_C].find(k))
	elif b in [JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B] and Input.get_joy_axis(pad_id,JOY_AXIS_TRIGGER_RIGHT)>.5:
		_use_slot([JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B].find(b))
	elif b == JOY_BUTTON_X:
		_queue_fire(false)
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_Q] or b == JOY_BUTTON_LEFT_SHOULDER:
		queued.pop = true
	elif k == KEY_B or b == JOY_BUTTON_B:
		_change_mode()
	elif k == KEY_L or b == JOY_BUTTON_Y:
		queued.ladder = true
	elif k == KEY_CTRL or b == JOY_BUTTON_RIGHT_SHOULDER:
		if not s.expedition_enabled:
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
	if s.snare:
		queued.clear()
		hud.building = false
		s.tick(STEP,movement,s.aim,false,false,false,false,false)
		return
	if s.captor:
		# Only struggle input reaches the simulation during a swallow. Keep a
		# fresh rifle click through the 100 ms opening, never a charged throw.
		var geode := s.captor
		var retry := geode.state==Rush.Hazard.Geode.State.REOPEN and s.mode==Rush.RAY \
			and queued.has("fire") and not queued.has("cube") and not queued.has("select") \
			and not queued.has("belt") and not queued.has("cycle")
		queued.clear()
		hud.building = false
		s.tick(STEP,movement,s.aim,false,false,false,false,false)
		if not s.ended and not s.belt.arriving:
			if not s.captor and s.mode==Rush.RAY:
				wait_fire_release = false
			if retry and geode.state in [Rush.Hazard.Geode.State.REOPEN,Rush.Hazard.Geode.State.SPIT]:
				queued.fire = true
		return
	var click := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var fire := queued.has("fire") or click or (pad_id>=0 and Input.is_joy_button_pressed(pad_id,JOY_BUTTON_X))
	var dash := queued.has("dash")
	var jump := down(KEY_SPACE,KEY_SPACE,JOY_BUTTON_A)
	var aim := stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	var trigger := hud.pad and pad_id>=0 and Input.get_joy_axis(pad_id,JOY_AXIS_TRIGGER_LEFT)>.5
	# A release can be consumed by another window. Only the click itself
	# keeps a snapshot of the modifier until the next simulation tick.
	var was_building := hud.building
	hud.building = (Input.is_key_pressed(KEY_SHIFT) or trigger) and s.builder_available
	if was_building and not hud.building and not hud.pointing:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var cube := Vector2.INF
	if hud.building or queued.has("cube"):
		if trigger:
			var offset := aim*Rush.ARC_RANGE if aim!=Vector2.ZERO else Vector2(s.facing*2.,0)
			hud.pointer = hud.screen(s.pos+offset)
		elif hud.building and not input_disabled and Input.mouse_mode!=Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		cube = queued.get("cube",hud.world_pointer())
		aim = cube.floor()+Vector2(.5,.5)-s.pos
		# Each press buys one block. Releasing Shift first must never fire a mining pulse.
		wait_fire_release = fire
		fire = queued.has("fire")
	elif wait_fire_release and not queued.has("fire"):
		wait_fire_release = fire
		fire = false
	else:
		wait_fire_release = false
	if queued.has("select"):
		s.select_mode(queued.select)
		fire = false
	if queued.has("belt"):
		s.winding = 0.
		s.belt.use(s,queued.belt)
		fire = false
	if not cube.is_finite() and ((hud.uses_torch() and not hud.pad) or (click and fire) or (hud.pointing and (fire or dash or s.mode==Rush.SUCTION))):
		aim = (hud.pointer-hud.screen(s.pos))*Vector2(1,-1)
	elif aim==Vector2.ZERO and (fire or dash):
		aim = movement
	if not movement.is_zero_approx() or fire or jump or not queued.is_empty():
		hud.started = true
	if not hud.started:
		# Keep idle poses moving, but don't let a patrol hit a new arrival.
		s.time += STEP
		return
	s.tick(STEP,movement,aim,queued.has("jump"),jump,fire,queued.has("cycle"),dash,queued.has("pop"),queued.has("ladder"),cube)
	queued.clear()
	if s.belt.arriving:
		center = s.pos+Vector2(.65*s.facing,1.10)
		board()

func _change_mode(index := -1) -> void:
	if (hud.tutorial or s.expedition_enabled) and index>Rush.NORMAL:
		return
	queued.erase("cycle")
	queued.erase("select")
	if index<0:
		queued.cycle = true
	else:
		queued.select = index
	wait_fire_release = true
	queued.erase("fire")
	queued.erase("cube")
	hud.started = true

func _process(dt: float) -> void:
	var audible := active and not input_disabled
	var cabin := aboard and (hud.page in hud.board.HOME or hud.page in ["belt","order"])
	audio.update_ambient(audible and hud.page=="chart",audible and cabin,dt)
	if destination=="Fulmen":
		audio.sync_wings(s.hazards,s.pos,audible and not (hud.paused or hud.in_transit or s.ended or aboard),dt)
	if destination=="Duna":
		var duna_audible := audible and not (hud.paused or hud.in_transit or s.ended or aboard)
		audio.sync_worms(s.hazards,s.pos,duna_audible,dt)
		audio.sync_beetles(s.hazards,s.pos,duna_audible,dt)
	if flight and not input_disabled:
		_advance_flight(flight.clock+minf(dt,.06))
		return
	if active and hud.paused and hud.page=="chart":
		hud.chart.advance_orbit(dt)
		hud.queue_redraw()
	if active and not input_disabled and hud.paused and hud.page=="training_ship" and hud.celebration_progress()>=0.:
		hud.update_task_feedback(dt)
		buddy.celebration = hud.celebration_progress()
		buddy.pose(s.time+hud.celebration_age,Vector2.ZERO,s.facing,false,false,s.aim,0.,0.,0.)
		hud.queue_redraw()
	if not active or hud.paused or s.ended or input_disabled:
		return
	if not map_preview and not album_loaded:
		album_loaded = true
		if s.album.open_profile(Rush.Album.FILE)!=OK:
			push_warning("Album non leggibile. Il file originale resta intatto.")
	if hud.in_transit:
		advance_passage(minf(dt,.06))
		return
	frame_time += minf(dt,0.12)
	while frame_time>=STEP and not s.ended and not hud.in_transit:
		frame_time -= STEP
		capture_pose()
		controls()
		if destination=="Fulmen":
			audio.sync_storm(previous_time,s.time,previous_pos.y,s.pos.y,s.world.event_interval)
		elif s.sandstorm:
			audio.sync_sandstorm(previous_time,s.time,s.world.event_interval)
	if not map_preview and s.album.dirty and s.time>=album_retry_at and s.album.save()!=OK:
		push_warning("Impossibile salvare le scoperte dell’album.")
		album_retry_at = s.time+5.
	if not hud.in_transit:
		render_run(dt,frame_time/STEP)

func capture_pose() -> void:
	previous_time = s.time
	previous_pos = s.pos
	previous_vel = s.vel
	previous_squash = s.squash
	previous_facing = s.facing
	previous_grip = s.gripping_agave

func consume() -> void:
	springs.sync_bursts(s.gas_bursts,s.world,not s.changed.is_empty())
	terrain.check_roots(s.changed)
	if not s.changed.is_empty():
		terrain.refresh(s.changed)
		if silk:
			silk.refresh(s.world)
		for model in encounters:
			if model.flower:
				for cell: Vector2i in s.changed:
					if (Vector2(cell)+Vector2(.5,.5)).distance_squared_to(model.hazard.origin)<25.:
						model.flower.refresh_pearls(s.world)
						break
		if hud.torch:
			hud.torch.dirty = true
		if destination=="Vulcania":
			vista._caldera.refresh(s.world)
		else:
			grass.refresh(s.world)
		springs.update_terrain(s.world)
		s.changed.clear()
	var help_enabled := s.shows_help()
	for e in s.events:
		if hero and (e.kind not in ["spine_burst","burrow_break","rattle_loud"] or s.pos.distance_to(e.p)<4.5):
			hero.react(e.kind,s.time)
		if hud.tutorial:
			hud.tutorial.record(e)
		hud.effect(e)
		if e.kind=="weld_debris":
			continue
		var cue_name: String = e.get("sound",e.kind)
		if cue_name.begins_with("bombardino_") or e.kind=="basalt_soil":
			audio.bombardino("bombardino_soil" if e.kind=="basalt_soil" else cue_name,s.pos.distance_to(e.p),e.value)
		elif e.kind in ["welder_charge","welder_fire"]:
			audio.welder(e.kind,e.value,s.pos.distance_to(e.p))
		elif e.kind.begins_with("miopia_"):
			audio.miopia(e.kind,s.pos.distance_to(e.p))
		elif e.kind in ["beetle_break","beetle_acid"]:
			audio.beetle(e.kind,s.pos.distance_to(e.p))
		elif e.kind in ["corazzap_dash","corazzap_pop"]:
			audio.corazzap(e.kind,s.pos.distance_to(e.p))
		elif e.kind.begins_with("rumble_"):
			audio.rumble(e.kind,e.value,s.pos.distance_to(e.p))
		else:
			audio.cue(e.get("sound",e.kind),s.time)
		match e.kind:
			"theft","freed","recovered":
				hud.toast = {"theft":"Bolla rubata! Colpisci il Ladro tre volte di fila","freed":"Bolla libera! Avvicinati per riprenderla","recovered":"Bolla recuperata"}[e.kind]
				if not help_enabled:
					hud.toast = {"theft":"Bolla rubata!","freed":"Bolla libera!","recovered":"Bolla recuperata"}[e.kind]
				hud.toast_time = 2.
			"mode":
				if e.value!=Rush.GAS+hud.advice.prepared-1:
					hud.advice.prepared = 0
				hud.toast = Rush.MODES[e.value]
				if not help_enabled:
					hud.toast = ""
				elif e.value==Rush.SUCTION:
					hud.toast += "   ·   Tieni premuto %s e segui la nube"%("X" if hud.pad else "il clic sinistro")
				elif e.value==Rush.NORMAL:
					hud.toast += "   ·   %s per farla esplodere"%("LB" if hud.pad else "Q")
				elif e.value==Rush.OVERLOAD:
					hud.toast = ""
				elif Rush.is_gas_bomb(e.value):
					hud.toast += "   ·   Nube all’atterraggio" if s.gas_ammo[e.value-Rush.GAS+1] else "   ·   Creala nel laboratorio"
				hud.toast_time = 0. if hud.toast.is_empty() else 2.
			"ingredient":
				hud.toast = "%s   ×%d"%[Rush.INGREDIENTS[e.value],s.pending_ingredients.get(e.value,0)]
				hud.toast_time = 1.65
			"sample":
				hud.toast = "Gas %s   ·   Bolla piena!   ·   Portala alla nave"%("verde" if e.value==1 else "viola")
				if not help_enabled:
					hud.toast = "Bolla piena!"
				hud.toast_time = 2.4
			"full":
				hud.advice.blocked()
			"self_bomb":
				hud.advice.bomb_hit()
				if e.value>0:
					hud.toast = "%d diamanti sparsi!"%e.value if e.value>1 else "Un diamante sparso!"
					hud.toast_time = 3.
			"gas_release","no_ammo":
				hud.toast = {"no_ammo":"Bombe a gas esaurite   ·   Creale a bordo","gas_release":"Nube temporanea   ·   Non si può aspirare"}[e.kind]
				if not help_enabled:
					hud.toast = "Bombe a gas esaurite" if e.kind=="no_ammo" else "Nube temporanea"
				hud.toast_time = 2.
			"pack_found":
				audio.play("upgrade")
				hud.advice.pack_found()
			"permanent_found":
				audio.play("upgrade")
				hud.toast = Rush.Belt.pickup_name(e.value)+" installato"+(" · "+Rush.Belt.RECIPES[e.value].effect if help_enabled else "")
				hud.toast_time = 4.
			"gadget_found":
				hud.toast = Rush.Belt.pickup_name(e.value)+" in bolla!"+(" Portalo alla nave." if help_enabled else "")
				hud.toast_time = 3.5
			"ladder_drop":
				hud.toast = "Sto calando la scala…"
				hud.toast_time = .65
			"ladder":
				if e.value>0:
					draw_ladders()
					hud.toast = "Scala +%d"%e.value
					if help_enabled:
						hud.toast += "   ·   %s per allungarla   ·   ↑ ↓"%("Y" if hud.pad else "L")
				else:
					hud.toast = "Scala completa" if s.has_ladder() else "Serve spazio libero"
				hud.toast_time = 1.65
			"clean":
				hud.toast = "Tuta pulita!  Jetpack ripristinato"
				hud.toast_time = 1.65
			"heal":
				hud.belt_message = "Energia al massimo   ·   3 cuori" if e.value>1. else HEART_GAIN[roundi(e.value*8.)]
				hud.belt_until = s.time+1.5
			"belt":
				hud.belt_message = e.value
				hud.belt_until = s.time+1.8
			"friend":
				hud.toast = Rush.NAMES[e.value]+" è in bolla."+(" Scopri la sua abilità a bordo" if help_enabled else "")
				hud.toast_time = 3.2
			"chase":
				hud.toast = "Sta scappando!"+(" Segui la scia luminosa" if help_enabled else "")
				hud.toast_time = 1.8
			"unseal":
				hud.toast = "Le spore si diradano!" if e.value==Map.SPORES else "Le radici si aprono alla luce!"
				hud.toast_time = 2.
			"empty":
				hud.toast = "Bombe in ricarica"
				if help_enabled and s.placed.size() == Rush.MAGAZINE:
					hud.toast = "Premi LB per farle esplodere" if hud.pad else "Premi Q per farle esplodere"
				hud.toast_time = 1.0
			"shock":
				shock.start(s.time)
				shake = .045
			"hurt","burst":
				shake = 0.17
				if e.kind=="hurt":
					hud.flash_damage(e.value)
			"vanish":
				enemies[e.value.index].hide()
			"impact","pop","split":
				shake = maxf(shake,0.065)
				if e.kind!="impact":
					enemies[e.value.index].hide()
			"win","out":
				hud.advice.reset_trip()
				audio.pause_music(true)
				hud.selected = 0
				hud.hi_score = maxi(hud.hi_score,s.score)
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	s.events.clear()

const PackModel = preload("res://arcade/album/pack_model.gd")
var floating_boxes := {}

func _sync_boxes(focus: Vector2) -> void:
	for cell in floating_boxes.keys():
		if not s.pack_drops.has(cell) or not Rect2(focus-Vector2(14,9),Vector2(28,18)).has_point(s.pack_position(cell)):
			floating_boxes[cell].queue_free()
			floating_boxes.erase(cell)
	for cell in s.pack_drops:
		var at := s.pack_position(cell)
		if not Rect2(focus-Vector2(13,8),Vector2(26,16)).has_point(at):
			continue
		if not floating_boxes.has(cell):
			var model := PackModel.new()
			model.count = s.world.sticker_packs[cell]
			model.build_pack()
			model.scale = Vector3.ONE*.29
			add_child(model)
			floating_boxes[cell] = model
		var node: Node3D = floating_boxes[cell]
		var phase: float = s.pack_drops[cell].age
		node.position = Vector3(at.x,at.y,1.)
		node.rotation = Vector3(-.12,-.3+.24*sin(phase*2.),.07*sin(phase*2.7)+.38*(1.-smoothstep(0.,.62,phase)))

func render_run(dt: float, fraction := 1.) -> void:
	if shock.visible:
		shock.restore()
	if silk:
		silk.sync_nests(s)
	consume()
	_draw_ladder_drop()
	var pos := s.pos
	var velocity := s.vel
	var pose_time := s.time
	var squash := s.squash
	var facing := s.facing
	# Snap on warps and changes of grip so the Agave never grabs an old pose.
	if fraction<1. and absf(s.time-previous_time-STEP)<.00001 and previous_pos.distance_squared_to(s.pos)<.25 and previous_grip==s.gripping_agave:
		pos = previous_pos.lerp(s.pos,fraction)
		velocity = previous_vel.lerp(s.vel,fraction)
		pose_time = lerpf(previous_time,s.time,fraction)
		squash = lerpf(previous_squash,s.squash,fraction)
		facing = lerpf(previous_facing,s.facing,fraction)
	var target := Vector2(clampf(pos.x+.65*facing,Map.LEFT+11.2,Map.RIGHT-11.2),clampf(pos.y+1.10,Map.BOTTOM+6.3,2.1))
	center = center.lerp(target,1-exp(-8*dt))
	shake = move_toward(shake,0,dt*0.88)
	var focus := center+Vector2(cos(149*s.time),sin(115*s.time))*shake
	if destination=="Vulcania":
		var quake := preload("res://arcade/vulcania_mine.gd").tremor(s.time,s.world.event_interval)
		focus += Vector2(.034*sin(68.*s.time),.048*sin(84.*s.time)+.015*cos(43.*s.time))*quake
	camera.position = Vector3(focus.x,focus.y,28)
	_sync_boxes(focus)
	mother_gems.sync(s.loot,focus,s.time)
	vista.follow(focus,s.time,s.world.event_interval)
	if visor:
		visor.visible = not s.fog_layers.is_empty() and not (s.ended or hud.in_transit or aboard)
		if visor.visible:
			visor.material.set_shader_parameter("amount",s.miopia_strength())
			visor.material.set_shader_parameter("focus",camera.unproject_position(Vector3(pos.x,pos.y,0))/get_viewport().get_visible_rect().size)
	if destination=="Fulmen":
		_sync_fulmen(s.time)
	if destination!="Vulcania":
		grass.sync(s)
	springs.sync(s.time,focus,s.world.liquid.revision)
	if fungi:
		fungi.sync(s.time)
		terrain.sync_lightning(s.fungi)
	terrain.sync_cracks(s.world.wear)
	terrain.sync_tremors(s.hazards)
	for nest in lapilli_models.keys():
		if not s.lapilli.has(nest):
			lapilli_models[nest].queue_free()
			lapilli_models.erase(nest)
		else:
			lapilli_models[nest].sync(s.lapilli[nest],s.time)
	if wetland:
		wetland.sync(s,dt)
	for cell: Vector2i in buds:
		var bud: HazardModel.Vine = buds[cell]
		bud.visible = absf(cell.x-focus.x)<16. and absf(cell.y-focus.y)<10. and s.world.bud_visible(cell)
	var swallow := 0.
	for model in encounters:
		if model.flower or (model.swarm and model.hazard.swarm.mode==Map.Hazard.Colony.Mode.SLEEP):
			var gap := (model.hazard.origin-focus).abs()
			if gap.x>16. or gap.y>(11. if model.flower else 8.):
				model.visible = false
				continue
		model.sync(s.time,s.world.event_interval)
		if model.geode and model.geode.swallow>0.:
			var spitting := model.hazard.geode.state==Rush.Hazard.Geode.State.SPIT
			if s.captor==model.hazard.geode or (spitting and not s.ended and s.pos.distance_to(model.hazard.origin)<2.):
				swallow = model.geode.swallow
	var struggle := s.gripping_agave.struggle() if s.gripping_agave else Vector2.ZERO
	if destination=="Vulcania" and not aboard and landing_left<=0.:
		hero.visible = swallow<1.
		# Fold at full size, then recede into the dust above the floor.
		var depth := smoothstep(.47,1.,swallow)
		hero.scale = Vector3.ONE*Rush.HERO_SCALE*lerpf(1.-.18*swallow,.01,depth)
		struggle.y += .12*sin(PI*swallow)+.04*swallow
	if s.snare:
		struggle += s.snare.bundle_offset()
	set_position_xy(hero,pos+struggle)
	hero.rotation.z = -s.snare.bundle_rotation() if s.snare else -1.65*struggle.x
	hero.pack.visible = s.jetpack_available
	hero.gun_light = hud.uses_torch() and hud.torch.lit
	hero.climbing = s.climbing and not s.at_ladder_top()
	# Keep the entire rear-facing rig ahead of rock relief, including the
	# rifle on the far side of the torso. Orthographic depth only.
	hero.position.z = 1.89*Rush.HERO_SCALE*hero.art_scale if hero.climbing and hero.lens else (-.45 if hero.climbing else 0.)
	hero.swimming = s.swimming and not hero.climbing
	hero.clog = s.stain
	hero.set_cloak(s.belt.cloak>0.)
	cast.sync_belt(hero,s.belt.slots,s.belt.cloak>0.)
	hero.set_stain(s.suit_tint())
	hero.arm.position.x = -.17*smoothstep(0.,Rush.LAUNCH_DELAY,s.bomb_wait)
	var tool: int = Rush.RAY if hud.building or s.charge>0. else s.mode
	hero.funnel.visible = tool==Rush.SUCTION
	var roll := s.sandstorm.roll_progress(pose_time) if s.sandstorm else 1.
	hero.pose(pose_time,velocity,s.facing,s.grounded and roll>=1.,s.thrust,s.aim,s.charge,squash, 0.8 if swallow==0. and s.damage_blink() else 0.0)
	if s.snare:
		hero.silk_struggle(s.snare.mother.wrap,s.snare.mother.age)
	elif swallow>0.:
		hero.geode_tuck(swallow)
	elif roll<1.:
		hero.sand_roll(roll,s.sandstorm.turns)
	for ring in hero.rings:
		ring.visible = tool==Rush.RAY
	hero.tip.visible = tool==Rush.RAY
	for i in hero.launchers.size():
		hero.launchers[i].visible = (tool in [Rush.NORMAL,Rush.OVERLOAD]) if i==0 else tool==Rush.GAS+i-1
	hero.intake_open = move_toward(hero.intake_open,1. if s.intake.held and not s.intake.sealed else 0.,dt*6.5)
	var span: float = .68+.38*hero.intake_open
	hero.turbine.scale = Vector3(1.,span,span)
	hero.turbine.rotation.x += dt*(1.+hero.intake_open*14.)
	if not s.ended:
		shock.sync(hero,s.time)
	audio.intake(s.intake.collecting and not s.ended and not hud.paused,float(s.intake.fill)/Rush.FULL_VIAL)
	hud.exhaust(dt,hero.jets)
	arc_light.visible = s.charge>0.0
	arc_light.position = Vector3(s.endpoint.x,s.endpoint.y,1.3)
	arc_light.light_energy = s.charge*(5.2+sin(s.time*84))
	lamp.omni_range = s.belt.lamp_range(s.belt.levels.lamp if s.belt.slots.has("lamp") else 0)
	lamp.position = hero.position+Vector3(0,0.44,1.3)
	if hero.lens and hero.arm.visible:
		lamp.position = hero.lens.global_position
	for i in pets.size():
		var f := s.friends[i]
		var pet := pets[i]
		var joined := s.joined.has(f.kind)
		var cargo := s.transporting(f.kind) or f.has("stolen")
		pet.visible = onscreen(f.p) and (cargo or s.squad.has(f.kind) or (not joined and f.seen)) and not s.world.solid(f.p)
		if pet.visible:
			set_position_xy(pet,f.p)
			if f.has("stolen"):
				pet.position.z = 1.15
			pet.scale = Vector3.ONE*(.37 if cargo else (.57 if joined else Rush.PET_SCALE))
			var walking: bool = not joined and f.kind!="luccivola" and not (f.kind=="echofin" and s.world.wet(f.p))
			var motion: Vector2 = Vector2.ZERO if cargo else (f.v if walking else (s.vel if joined else Vector2(2,0)))
			pet.pose(s.time+f.phase,motion,s.buddy_travel_dir if joined else f.dir,walking and f.v.y==0.,false,Vector2.ZERO,0,sin(s.time*7)*0.23,0)
	for e in s.enemies:
		var blob := enemies[e.index]
		blob.visible = not e.has("stage") and onscreen(e.p)
		if blob.visible:
			blob.pose(s.time,e)
	for opening in openings:
		opening.visible = onscreen(opening.source.origin)
	hud.toast_time = maxf(0,hud.toast_time-dt)
	if not hud.in_transit and not hud.paused and not s.ended:
		if hud.tutorial:
			hud.tutorial.observe(s)
		hud.advice.update(s,dt)
	hud.update_task_feedback(dt)
	if hud.tutorial and not hud.in_transit and not hud.paused and not s.ended:
		if not hud.showing_task_completion():
			var lesson: int = hud.tutorial.lesson(s)
			var guide_target: Vector2 = hud.tutorial.target(s)
			var preferred: Vector2 = hud.tutorial.guide_station(s,lesson,guide_target)
			var flight_target: Vector2 = Map.PRACTICE_BLOB if lesson in [hud.Tutorial.Lesson.BLOB,hud.Tutorial.Lesson.FIRE] else guide_target
			tutorial_pilot.step(s,lesson,flight_target,preferred,dt)
		else:
			tutorial_pilot.reset()
	elif destination=="Fulmen" and not hud.in_transit and not hud.paused and not s.ended:
		tutorial_pilot.guide_descent(s,dt)
	set_position_xy(buddy,s.buddy)
	buddy.visible = not s.world.solid(s.buddy)
	buddy.position.z = -1.02 if s.buddy_single_file or s.buddy.distance_to(s.pos)<1.02 else .2
	buddy.celebration = hud.celebration_progress() if hud.showing_task_completion() else -1.
	if destination=="Fulmen":
		buddy.celebration = hud.planet_tasks.completion("descent",s.time)
	buddy.speaking = hud.robbie_speaking()
	buddy.projecting = not buddy.speaking and not hud.robbie_message().is_empty()
	buddy.pose(s.time,s.vel,tutorial_pilot.facing if hud.tutorial or s.tutorial_guiding else s.buddy_travel_dir,false,false,s.aim,0,0,0)
	if hud.started:
		hud.hint_time += dt
	hud.update_frame(dt,focus)
	if hud.torch:
		hud.torch.sync(s,focus,dt,Vector2.INF if hud.pad or hud.in_transit else hud.world_pointer(),Vector2(lamp.position.x,lamp.position.y))

func onscreen(p: Vector2) -> bool:
	return absf(p.x-center.x)<12.4 and absf(p.y-center.y)<7.5

func set_position_xy(node: Node3D, p: Vector2) -> void:
	node.position = Vector3(p.x,p.y,0)
