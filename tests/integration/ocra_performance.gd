extends SceneTree
## Standalone Arcade benchmark. Does not read saves or change game settings.
## See docs/technical/arcade-performance.md for the two launch modes.
const SCENE = preload("res://arcade/ocra.tscn")
const Rush = preload("res://arcade/rush.gd")

# All live measurements use the game HUD unless --reference is requested.
# Keep the old box submission only here as a timing and pixel reference.
class TimedHud extends "res://arcade/instruments.gd":
	var variant := ""
	var rounded := StyleBoxFlat.new()
	var draw_us := 0
	var boxes_us := 0
	var boxes := 0

	func _draw() -> void:
		var start := Time.get_ticks_usec()
		super()
		draw_us += Time.get_ticks_usec()-start

	func reference_box(rect: Rect2, radius: float, color: Color) -> void:
		var a := radius
		var b := rect.size.x-a
		var c := rect.size.y-a
		var vertices := PackedVector2Array()
		var corners := [Vector2(b,a),Vector2(b,c),Vector2(a,c),Vector2(a,a)]
		for i in 4:
			for j in 9:
				vertices.append(rect.position+corners[i]+Vector2.from_angle(PI*.5*(i-1+j/8.0))*radius)
		fill_shape(vertices,color)
		stroke(vertices+PackedVector2Array([vertices[0]]),color,1.05)

	func box(rect: Rect2, radius: float, color: Color) -> void:
		var start := Time.get_ticks_usec()
		match variant:
			"cached_boxes":
				super(rect,radius,color)
			"plain_boxes":
				draw_rect(rect,color)
			"native_boxes":
				rounded.bg_color = color
				rounded.set_corner_radius_all(roundi(radius))
				draw_style_box(rounded,rect.grow(.5))
			_:
				reference_box(rect,radius,color)
		boxes_us += Time.get_ticks_usec()-start
		boxes += 1

const STEP := 1./60.
const SITES := {
	"Ocra":Vector2(-13.4,-4.+Rush.HALF.y),
	"Nox":Vector2(16.75,-15.+Rush.HALF.y),
	"Abisso":Vector2(-12.2,-17.35)
}
var game
var hud: TimedHud
var s: Rush
var failed := false
var quick := false
var baseline := false
var samples := 120

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message)

func report(label: String, data: Dictionary) -> void:
	print("PROFILE ",label," ",JSON.stringify(data))

# All timings are wall clock in milliseconds. Use nearest-rank percentiles.
func stats(series: Array) -> Dictionary:
	var sorted := series.duplicate()
	sorted.sort()
	var n := sorted.size()
	return {"n":n,"mean":snappedf(float(sorted.reduce(func(a,b): return a+b,0.))/n,.001),
		"p50":sorted[ceili(.5*n)-1],"p95":sorted[ceili(.95*n)-1],"max":sorted[-1]}

func tick() -> void:
	s.tick(STEP,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)

func focus(p: Vector2) -> void:
	s.pos = p
	s.buddy = p+Vector2(-1.65,.46)
	s.vel = Vector2.ZERO
	s.invulnerable = 3600.
	game.center = p+Vector2(.65,1.10)
	check(not s.world.blocked(p,s.HALF),"Invalid starting position at "+str(p))

func load_site(planet: String) -> void:
	seed(1971)
	var start := Time.get_ticks_usec()
	game = SCENE.instantiate()
	game.hud.free()
	hud = TimedHud.new()
	game.hud = hud
	hud.variant = "reference" if baseline else "cached_boxes"
	game.destination = planet
	game.input_disabled = true
	root.add_child(game)
	s = game.s
	var ready := Time.get_ticks_usec()
	await process_frame
	report(planet+"/load",{"ready_ms":(ready-start)/1000.,"blobs":s.enemies.size(),
		"water_cells":s.world.liquid.water.size(),"rocks":s.world.cells.size()})
	game.advance_passage(game.PASSAGE_SECONDS)
	game.hud.started = true
	game.hud.hint_time = 12.
	focus(Rush.START)

func release_site() -> void:
	game.queue_free()
	await process_frame
	game = null
	s = null

# A wall-clock sample ends on the next frame, including deferred drawing
# and presentation. render_run() alone only covers scene preparation.
func frames(label: String, warmup: int, n: int, fixed_view := "") -> void:
	var wall := []
	var simulation := []
	var scene := []
	var calls := []
	var triangles := []
	var hud_time := []
	var box_time := []
	var box_count := []
	var slow := 0
	var flowing := 0
	var drawn := 0
	var ticks := 0
	var delta := STEP
	var accumulator := 0.
	var first := {}
	for i in range(-warmup,n):
		if i==0:
			drawn = Engine.get_frames_drawn()
		hud.draw_us = 0
		hud.boxes_us = 0
		hud.boxes = 0
		var revision := s.world.liquid.revision
		var start := Time.get_ticks_usec()
		if fixed_view.is_empty():
			# As in Ocra._process, cap long stalls and catch up at 60 ticks/s.
			accumulator += minf(.12,delta)
			while accumulator>=STEP:
				tick()
				accumulator -= STEP
				ticks += int(i>=0)
		var updated := Time.get_ticks_usec()
		if fixed_view.is_empty():
			game.render_run(minf(.12,delta))
		elif fixed_view!="reuse_hud":
			hud.queue_redraw()
		var prepared := Time.get_ticks_usec()
		await process_frame
		var elapsed := Time.get_ticks_usec()-start
		delta = elapsed/1e6
		if i==0:
			first = {"frame_ms":elapsed/1000.,"prepare_ms":(prepared-updated)/1000.,"tick_ms":(updated-start)/1000.}
		if i<0:
			continue
		wall.append(elapsed/1000.)
		hud_time.append(hud.draw_us/1000.)
		box_time.append(hud.boxes_us/1000.)
		box_count.append(hud.boxes)
		simulation.append((updated-start)/1000.)
		scene.append((prepared-updated)/1000.)
		slow += int(elapsed>1e6/60.)
		flowing += int(s.world.liquid.revision!=revision)
		calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		triangles.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var actual := Engine.get_frames_drawn()-drawn
	check(actual==n and calls.max()>0,label+" missing rendered frames: "+str(actual))
	if fixed_view=="reuse_hud":
		check(hud_time.max()==0. and hud.is_visible_in_tree(),"Unexpected cached HUD state")
	check(not s.ended,label+" ended during measurement")
	report(label,{"frame_ms":stats(wall),"tick_ms":stats(simulation),"prepare_ms":stats(scene),
		"hud_ms":stats(hud_time),"box_ms":stats(box_time),"boxes":stats(box_count).p50,
		"draw_calls":stats(calls).p50,"primitives":stats(triangles).p50,"frames_over_budget":slow,
		"liquid_updates":flowing,"ticks":ticks,"first":first,
		"fps":snappedf(1000./stats(wall).mean,.1)})

# Same snapshot in each comparison. Always restore the initial configuration.
func compare_view(label: String) -> void:
	var aa := root.msaa_3d
	var n := 15 if quick else 60
	for part in ["reference","reuse_hud","no_msaa","no_fluid_fx","plain_boxes","native_boxes","no_hud","cached_boxes","reference_end"]:
		root.msaa_3d = Viewport.MSAA_DISABLED if part=="no_msaa" else aa
		game.springs.visible = part!="no_fluid_fx"
		hud.variant = part
		game.hud.visible = part!="no_hud"
		await frames(label+"/"+part,12,n,part)

func breach() -> void:
	# Open the side wall of the first shaft into the eastern corridor.
	var changed := s.changed.size()
	s.shatter(Vector2(-8.,-15.),1.1)
	check(s.changed.size()>changed,"No cells removed on Abisso")

# Compare the two HUD paths on the same state and a uniform background.
# Keep readbacks out of the measured frame loop.
func compare_pixels(planet: String) -> void:
	root.disable_3d = true
	var images := []
	for style in ["reference","cached_boxes","plain_boxes"]:
		hud.variant = style
		hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		images.append(image.get_data())
		await process_frame
	root.disable_3d = false
	var pixels := 0
	var a: PackedByteArray = images[0]
	var b: PackedByteArray = images[1]
	check(not a.is_empty() and a.size()==b.size(),"Cannot compare HUD")
	check(a!=images[2],"HUD readback failed to detect square corners")
	var examples := []
	if a!=b:
		for i in range(0,mini(a.size(),b.size()),4):
			if a.decode_u32(i)==b.decode_u32(i):
				continue
			pixels += 1
			if examples.size()<4:
				examples.append({"x":i/4%root.size.x,"y":i/(4*root.size.x),
					"before":a.slice(i,i+4).hex_encode(),"after":b.slice(i,i+4).hex_encode()})
	hud.variant = "cached_boxes"
	report(planet+"/pixels",{"different":pixels,"total":a.size()/4,"examples":examples})

# Use the end of one run, outside the measured frames. Cover changing shapes,
# alarm colors and focus changes on the same laboratory buttons.
func compare_menus() -> void:
	s.washing = false
	hud.clean_time = 0.
	s.oxygen = .01
	s.fuel = .019
	s.chemical = 2
	s.stain = .012
	await compare_pixels("low_meters")
	s.time += .4
	s.oxygen = .175
	s.fuel = .46
	s.stain = .8
	await compare_pixels("alarm")
	hud.paused = true
	for page in ["","lab","belt","order","planets"]:
		hud.page = page
		hud.selected = 0
		await compare_pixels("pause" if page.is_empty() else page)
		if page=="lab":
			hud.selected = 4
			await compare_pixels("lab_focus")

func graphics() -> void:
	baseline = "--reference" in OS.get_cmdline_user_args()
	report("cache",{"enabled":not baseline})
	if "--full-hd" in OS.get_cmdline_user_args():
		root.borderless = true
		root.size = Vector2i(1920,1080)
		await process_frame
		check(root.size==Vector2i(1920,1080),"Could not obtain a 1080p viewport")
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	report("viewport",{"size":str(root.size),"adapter":RenderingServer.get_video_adapter_name(),
		"vsync":DisplayServer.window_get_vsync_mode(),"method":RenderingServer.get_current_rendering_method()})
	for planet in SITES:
		await load_site(planet)
		await frames(planet+"/surface",30,samples)
		if planet=="Ocra" and baseline:
			await compare_view("ship")
		focus(SITES[planet])
		await frames(planet+"/cave",30,samples)
		if planet=="Ocra":
			s.placed.append(Vector2(-14.5,-3.7))
			s.chain_wait = 0.
			var dug := s.dug
			await frames("Ocra/blast",0,samples)
			check(s.dug>dug,"Bomb did not break terrain")
			report("blast",{"broken":s.dug-dug,"loot":s.loot.size()})
		if planet=="Nox":
			s._land_capsule({"mode":Rush.GAS+1,"p":s.pos})
			await frames("Nox/violet",0,samples)
		if planet=="Abisso":
			if baseline:
				await compare_view("shaft")
			var revision := s.world.liquid.revision
			breach()
			await frames("Abisso/flow",0,samples)
			check(s.world.liquid.revision>revision,"Breach did not start flow")
		if not baseline:
			await compare_pixels(planet)
			if planet=="Ocra":
				await compare_menus()
		await release_site()

# CPU probes are deliberately separate from native wall-clock measurements.
class TimedRush extends "res://arcade/rush.gd":
	var enemies_us := 0
	var loot_us := 0

	func update_enemies(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		enemies_us = Time.get_ticks_usec()-start

	func update_loot(dt: float) -> void:
		var start := Time.get_ticks_usec()
		super(dt)
		loot_us = Time.get_ticks_usec()-start

func cpu() -> void:
	for planet in SITES:
		var sim := TimedRush.new(planet,1971)
		s = sim
		var terrain := preload("res://arcade/rock/terrain.gd").new()
		root.add_child(terrain)
		var start := Time.get_ticks_usec()
		terrain.setup(s.world.cells,planet)
		report(planet+"/terrain",{"setup_ms":(Time.get_ticks_usec()-start)/1000.})
		# Compare the intact map at the ship with a vertical ray excavation.
		for phase in ["stationary","dig"]:
			var total := []
			var enemy := []
			var loot := []
			var rebuilds := []
			var digging: bool = phase=="dig"
			if digging:
				s.pos = Vector2(2.5,Rush.HALF.y)
				s.invulnerable = 3600.
			for i in range(2*samples):
				start = Time.get_ticks_usec()
				s.tick(STEP,Vector2.ZERO,Vector2.UP,false,false,digging,false,false)
				total.append((Time.get_ticks_usec()-start)/1000.)
				enemy.append(sim.enemies_us/1000.)
				loot.append(sim.loot_us/1000.)
				if not s.changed.is_empty():
					start = Time.get_ticks_usec()
					terrain.refresh(s.changed)
					rebuilds.append((Time.get_ticks_usec()-start)/1000.)
					s.changed.clear()
				s.events.clear()
			check(not s.ended and (not digging or s.dug>0),"Invalid CPU scenario "+planet)
			report(planet+"/"+phase,{"tick_ms":stats(total),"enemies_ms":stats(enemy),
				"loot_ms":stats(loot),"dug":s.dug,"refresh_ms":stats(rebuilds) if rebuilds else {}})
		terrain.queue_free()
		await process_frame
	s = Rush.new("Abisso",1971)
	var liquid := s.world.liquid
	var surface := preload("res://arcade/rock/fluid_surface.gd").new()
	root.add_child(surface)
	surface.setup(liquid.water,liquid.kinds,s.world.cells)
	breach()
	var steps := []
	var updates := []
	for i in range(2*samples):
		var revision := liquid.revision
		var start := Time.get_ticks_usec()
		liquid.step(STEP)
		var ran := Time.get_ticks_usec()
		surface.sync(i*STEP,liquid.revision)
		if revision!=liquid.revision:
			steps.append((ran-start)/1000.)
			updates.append((Time.get_ticks_usec()-ran)/1000.)
	check(not steps.is_empty(),"No liquid movement")
	if steps:
		report("Abisso/water",{"step_ms":stats(steps),"mesh_ms":stats(updates)})
	surface.queue_free()
	await process_frame

func run() -> void:
	quick = "--quick" in OS.get_cmdline_user_args()
	if quick:
		samples = 30
	report("engine",{"version":Engine.get_version_info().string,"cpu":OS.get_processor_name()})
	if DisplayServer.get_name()=="headless":
		await cpu()
	else:
		await graphics()
	await create_timer(.3).timeout
	print("PROFILE DONE ", "FAIL" if failed else "OK")
	quit(1 if failed else 0)
