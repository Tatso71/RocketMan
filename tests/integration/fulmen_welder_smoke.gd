extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const W = Rush.Hazard.Welder
const Design = preload("res://arcade/editor/map_design.gd")
const DT := 1./60.

func _initialize():
	run.call_deferred()

func run():
	# Use the three reference rails here. The route test loads the authored layout.
	var s := Rush.new("Fulmen",71,71,false,true,false,{})
	var audio := preload("res://arcade/earcons.gd").new()
	audio.planet="Fulmen"
	root.add_child(audio)
	var count := 0
	for h in s.hazards:
		if not h.welder:
			continue
		s.events.clear()
		count += 1
		var w := h.welder
		s.pos = w.home+Vector2(0,-2.3)
		# The cart has its own clock even when Elio is elsewhere.
		s.time = 0.
		s.pos = Rush.START
		var peak_speed := 0.
		var turned := false
		for i in 160:
			var prev_x := w.x
			w.step(s,DT)
			peak_speed = maxf(peak_speed,absf(w.x-prev_x)/DT)
			turned = turned or w.x<prev_x
			assert(absf(w.x-w.home.x)<=W.RADIUS)
			if w.age>=0.:
				break
		s.pos = Vector2(w.x,w.home.y-2.3)
		s.hearts = 3.
		s.invulnerable = 0.
		assert(w.age==0. and turned and peak_speed>4.)
		var x := w.x
		var forward := w.direction
		s.aim = Vector2.DOWN
		s.pulse_wait = 0.
		s.lightning()
		assert(w.reverse_pending and not h.gone)
		assert(s.endpoint.is_equal_approx(h.target_center()))
		for i in ceili(w.charge/DT)-1:
			w.step(s,DT)
		assert(w.x==x and s.hearts==3.)
		while w.age<w.charge:
			w.step(s,DT)
		assert(s.events.filter(func(e): return e.kind=="welder_charge").size()==1)
		assert(s.events.filter(func(e): return e.kind=="welder_fire").size()==1)
		assert(s.events.filter(func(e): return e.kind=="weld_debris").size()==w.starts.size())
		for key in ["welder_charge","welder_fire"]:
			var slot := audio.slot
			audio.welder(key,w.kind,2.)
			assert(audio.voices[slot].stream==audio.bank[key])
			if key=="welder_charge":
				assert(is_equal_approx(audio.bank[key].get_length()/audio.voices[slot].pitch_scale,w.charge))
		assert(absf(w.ends[0].y-w.home.y+3.)<.01)
		if w.kind==W.DOUBLE:
			assert(s.hearts==3.)
			s.pos = w.starts[0].lerp(w.ends[0],.6)
			w.step(s,DT)
			assert(s.hearts==2.5)
			w.step(s,DT)
			assert(s.hearts==2.5)
			s.pos = w.starts[1].lerp(w.ends[1],.6)
			w.step(s,DT)
			assert(s.hearts==2.)
		else:
			assert(s.hearts==(2. if w.kind==W.HEAVY else 2.5))
			var block := Vector2i(floori(w.x),int(w.home.y)-2)
			s.world.cells[block] = Rush.Burrow.STONE
			w.step(s,DT)
			assert(w.ends[0].y==w.home.y-1.)
			assert(not w.intersects(0,w.home+Vector2(0,-2.4),s.HALF))
		for i in 45:
			s.time += DT
			w.step(s,DT)
		assert(w.age<0. and w.x!=x and w.direction==-forward)
		if w.kind!=W.DOUBLE:
			s.world.cells.erase(Vector2i(floori(x),int(w.home.y)-2))
		var turn_x := w.x
		var incoming := signf(turn_x-x)
		s.pos = Vector2(turn_x,w.home.y-2.3)
		s.aim = Vector2.DOWN
		s.pulse_wait = 0.
		s.lightning()
		assert(w.direction==forward)
		for i in 15:
			w.step(s,DT)
			w.hit()
			assert(w.direction==forward)
		assert(signf(w.x-turn_x)==-incoming)
		s.smash(h.target_center(),2.,true)
		assert(not h.gone)
	assert(count==3)
	audio.free()
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	root.add_child(editor)
	current_scene = editor
	await process_frame
	editor._load_planet(Design.WORLDS.find("Fulmen"))
	editor._restore({})
	editor._select_section(4)
	for i in 3:
		var at: Vector2 = Rush.Burrow.Mine.RAILS[i]
		var below := Vector2i(at.floor())+Vector2i.UP
		editor.tool = editor.NO_HAZARD
		editor._paint(below+Vector2i.RIGHT*2,true)
		editor._finish_stroke()
		assert(not W.covers(editor.world,below))
		editor.tool = editor.ENCOUNTER_TOOLS.find_key(W.TYPES[(i+1)%3])
		assert(editor.canvas.sprite(editor._tool_icon(editor.tool))!=null)
		editor.canvas.hover = below
		editor._refresh()
		assert(editor.canvas.rail_errors.is_empty())
		assert(not editor.radius_row.visible)
		editor._cursor(below+Vector2i.DOWN)
		assert(not editor.canvas.rail_errors.is_empty())
		editor._cursor(below)
		await process_frame
		editor._paint(below,true)
		editor._finish_stroke()
		assert(W.covers(editor.world,below))
		assert(editor.canvas.rail_errors.has(below))
		editor._undo()
		assert(not W.covers(editor.world,below))
		editor._redo()
		assert(W.covers(editor.world,below))
		var copy = Rush.Burrow.new(71,"Fulmen")
		Design.apply(copy,JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world))))
		assert(copy.hazard_positions[W.TYPES[(i+1)%3]].has(at))
	# A freestanding rail in the middle of the gallery survives a terrain edit above it.
	var mid := Vector2i(-7,-15)
	var anchor := Vector2(mid)+Vector2(.5,1.)
	for dx in range(-2,3):
		assert(not editor.world.occupied(mid+Vector2i(dx,1)))
	editor.tool = editor.ENCOUNTER_TOOLS.find_key(W.DOUBLE)
	editor._paint(mid,true)
	editor._finish_stroke()
	assert(W.covers(editor.world,mid))
	editor.tool = Rush.Burrow.STONE
	editor._paint(mid+Vector2i.DOWN,true)
	editor._finish_stroke()
	assert(editor.world.occupied(mid+Vector2i.DOWN))
	editor.tool = 0
	editor._paint(mid+Vector2i.DOWN,true)
	editor._finish_stroke()
	assert(not editor.world.occupied(mid+Vector2i.DOWN))
	var patch := Design.build_patch(editor.base,editor.world)
	var game := Rush.new("Fulmen",71,71,false,true,false,JSON.parse_string(JSON.stringify(patch)))
	assert(game.hazards.any(func(h): return h.kind==W.DOUBLE and h.origin==anchor))
	assert(not game.world.solid(Vector2(mid)+Vector2(.5,.5)))
	print("Fulmen welders OK")
	quit()
