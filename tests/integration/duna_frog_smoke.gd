extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Frog = Rush.Hazard.Frog
const Wetland = Design.Wetland
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func paint(editor,section: int, title: String, cell: Vector2i, at := Vector2.INF) -> void:
	editor._select_section(section)
	for b in editor.palette.get_children():
		if b.text==title:
			b.pressed.emit()
			editor._paint(cell,true,at)
			editor._finish_stroke()
			return
	check(false,"Missing brush "+title)

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://frog-test-"+str(Time.get_ticks_usec())
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	const ROOT := Vector2(-21.5,-13.)
	const HOME := Vector2i(-22,-13)
	for i in 5:
		paint(editor,10,Wetland.PLANTS[i],HOME+Vector2i(i-2,0))
	paint(editor,4,Frog.NAME,HOME)
	paint(editor,7,Wetland.DRIP,Vector2i(-21,-11))
	paint(editor,7,Wetland.DRIP,Vector2i(-21,-12))
	paint(editor,11,Wetland.GRASS,HOME)
	editor._paint(HOME+Vector2i.RIGHT,false)
	editor._finish_stroke()
	paint(editor,11,Wetland.GRASS,HOME+Vector2i.DOWN)
	var patch: Dictionary = JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world)))
	var s := Rush.new("Duna",1,2,false,false,false,patch)
	check(s.world.marsh_grass.size()==2 and s.world.marsh_grass.has(ROOT),"Grass stroke and support survive JSON")
	paint(editor,11,"Togli erba",HOME)
	check(not editor.world.marsh_grass.has(ROOT) and editor.world.wetland.has(ROOT),"Grass eraser keeps plant")
	editor._undo()
	paint(editor,4,"Togli pericolo",HOME)
	check(editor.world.marsh_grass.has(ROOT) and editor.world.wetland.has(ROOT),"Removing frog keeps both foreground layers")
	editor._undo()
	check(s.world.wetland.size()==6,"Only five plants and one ceiling drip")
	check(s.world.wetland.get(ROOT)==Wetland.PLANTS[2],"Foreground shares frog cell")
	check(not Design.native_allowed(Rush.new("Ocra").world,Frog.NAME),"Exclusive to Duna")
	paint(editor,7,"Togli gocce",Vector2i(-21,-11))
	paint(editor,10,"Togli pianta",HOME)
	check(editor.world.wetland.size()==4 and editor.world.marsh_grass.has(ROOT),"Separate erasers")
	editor._undo()
	check(editor.world.wetland.size()==5,"Undo erasure")
	# Multiple roots on the same negative-X tile remain independently editable.
	var left := Vector2(-21.83,-12.22)
	var right := Vector2(-21.24,-12.92)
	paint(editor,10,Wetland.PLANTS[0],HOME,left)
	paint(editor,11,Wetland.GRASS,HOME,right)
	var saved := Design.build_patch(editor.base,editor.world)
	var other := Rush.new("Duna",1,2,false,false,false,JSON.parse_string(JSON.stringify(saved)))
	left.y = -13.
	right.y = -13.
	check(other.world.wetland.has(left) and other.world.wetland.has(ROOT),"Two plants keep exact horizontal positions")
	check(other.world.marsh_grass.has(right) and other.world.marsh_grass.has(ROOT),"Two tufts stay grounded")
	paint(editor,10,"Togli pianta",HOME,left+Vector2(.03,.52))
	paint(editor,11,"Togli erba",HOME,right+Vector2(-.04,.21))
	check(not editor.world.wetland.has(left) and editor.world.wetland.has(ROOT),"Remove nearest plant")
	check(not editor.world.marsh_grass.has(right) and editor.world.marsh_grass.has(ROOT),"Remove nearest tuft")
	editor.queue_free()
	var frogs := s.hazards.filter(func(h): return h.frog!=null)
	check(frogs.size()==1,"Editor frog round trip")
	if frogs.is_empty():
		quit(1)
		return
	s.enemies.clear()
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	var h = frogs[0]
	var f: Frog = h.frog
	for i in 120:
		h.step(s,1./60.)
		if f.state==Frog.State.PULL:
			break
	check(s.hearts==3. and f.state==Frog.State.PULL,"No damage before reaching mouth")
	s.aim = Vector2.RIGHT
	s.lightning()
	check(f.health==5 and f.state==Frog.State.PULL,"No laser while pulled")
	s.winding = .6
	s.mode = Rush.NORMAL
	var ammo := s.bombs
	s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	check(s.bombs==ammo and s.winding==0. and s.flights.is_empty(),"Grab cancels a charged throw")
	s.mode = Rush.RAY
	for i in 90:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
		if f.state!=Frog.State.PULL:
			break
	check(f.health==5 and s.hearts==2.5 and f.state==Frog.State.REEL,"Held fire blocked until mouth")
	check(s.vel.x < -12. and s.vel.y>7.,"Launch left and up")
	check(s.events.filter(func(e): return e.get("sound","")=="frog_snap").size()==1,"Single snap on release")
	s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,true,false,false)
	check(f.health==4,"Held fire resumes on release")
	s.hearts = 3.
	s.invulnerable = 0.
	s.vel = Vector2.ZERO
	for i in 4:
		s.pulse_wait = 0.
		s.lightning()
	check(h.gone and f.health==0 and s.hearts==3.,"Five hits")
	f.hit(h,s,true)
	var tongues := s.loot.filter(func(piece): return piece.kind==Frog.ITEM)
	check(tongues.size()==1,"One tongue even after a second lethal hit")
	if tongues.size()==1:
		var prize: Dictionary = tongues[0]
		s.pos = Rush.START
		for i in 180:
			s.time += 1./60.
			s.update_loot(1./60.)
		check(prize.has("floor_y") and absf(prize.p.y-prize.floor_y-.5)<=Rush.BOB+.001,"Tongue floats")
		s.pos = prize.p
		s.update_loot(1./60.)
		check(s.pending_ingredients.get(Frog.ITEM)==1,"Tongue in cargo bubble")
		s.pos = Rush.START
		check(s.dock() and s.stored_ingredients.get(Frog.ITEM)==1,"Tongue banked")
		s.time = 0.
	h = Rush.Hazard.new(Frog.NAME,Vector2(-21.5,-13))
	s.hazards.append(h)
	f = h.frog
	s.pos = Vector2(-18.5,-13.+s.HALF.y)
	for i in 125:
		h.step(s,1./60.)
		if s.hearts<3.:
			break
	check(s.vel.x>12. and s.vel.y>7.,"Launch right and up")
	var release := s.pos
	var peak := release.y
	for i in 40:
		s.tick(1./60.,Vector2.ZERO,Vector2.ZERO,false,false,false,false,false)
		peak = maxf(peak,s.pos.y)
	check(s.pos.x-release.x>2. and peak-release.y>.8 and s.grounded,"Arc carries Elio away and lands")
	s.vel = Vector2.ZERO
	check(s.hearts==2.5 and f.facing>0.,"Right-facing capture removes half a heart")
	s.invulnerable = 0.
	s.pos = Vector2(-18.5,-11.3)
	f.enter(Frog.State.STRIKE)
	for i in 30:
		h.step(s,1./60.)
	check(s.hearts==2.5 and f.tongue==0.,"Jump clears tongue")
	s.pos.y = -13.+s.HALF.y
	s.world.cells[Vector2i(-20,-13)] = s.world.STONE
	f.enter(Frog.State.STRIKE)
	for i in 30:
		h.step(s,1./60.)
	check(s.hearts==2.5 and f.tongue==0.,"Stone blocks tongue")
	s.world.cells.erase(Vector2i(-20,-13))
	s.time = 12.
	var jet := Frog.Storm.Jet.new(Vector2i(-20,-13),Vector3i(2,2,1))
	jet.trace(s.world.cells)
	s.sandstorm.jets.append(jet)
	f.enter(Frog.State.STRIKE)
	for i in 60:
		h.step(s,1./60.)
	check(s.pos.x-s.HALF.x>=-19. and s.hearts==2.5,"Release before active jet")
	s.smash(f.center,1.,true)
	check(f.health==2. and not h.gone,"One bomb leaves two points")
	s.smash(f.center,1.,true)
	check(h.gone and f.state==Frog.State.DEAD,"Two bombs")
	# Hidden damage and escape are independent of the patrol timer.
	s.time = 0.
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	h = Rush.Hazard.new(Frog.NAME,Vector2(-21.5,-13))
	s.hazards.append(h)
	f = h.frog
	s.aim = Vector2.RIGHT
	s.pulse_wait = 0.
	s.lightning()
	check(f.bar_left==5. and f.health==4.5 and f.attack and f.state==Frog.State.CROUCH,"Hidden hit deals half and starts attack")
	for i in 9:
		h.step(s,1./60.)
	check(f.state==Frog.State.HOP and f.cover==0. and not f.escaping,"Jump out to attack")
	f.hit(h,s)
	check(f.health==3.5 and f.bar_left==5.,"Exposed hit refreshes bar and deals full damage")
	for i in 23:
		h.step(s,1./60.)
	var start: Vector2 = f.center
	s.world.cells[Vector2i(-25,-13)] = s.world.STONE
	for i in 5:
		h.step(s,1./60.)
	check(not f.escaping,"Ignore momentary loss of sight")
	for i in 20:
		h.step(s,1./60.)
	check(f.escaping and f.state==Frog.State.HOP and f.span>3.,"Long retreat on loss of sight")
	for i in 55:
		if f.cover>=1.:
			break
		check(f.health==3.5,"No healing during the leap or digging")
		h.step(s,1./60.)
	check(f.health==4.5 and f.bar_left==0.,"One point and hidden bar on burial")
	for i in 299:
		h.step(s,1./60.)
	check(f.health==4.5,"No early second heal")
	h.step(s,1./60.)
	check(f.health==5.,"Five-second heal capped at five")
	f.health = 1.
	for i in 600:
		h.step(s,1./60.)
	check(f.health==3.,"Repeated healing every five seconds")
	check(is_equal_approx(f.center.x,-19.5),"Escape lands in foliage")
	check(s.events.filter(func(e): return e.kind=="frog_soil").size()==3,"Three soil bursts")
	check(f.buried()>.99 and f.center.x>start.x+3. and f.state==Frog.State.REST,"Hide after escaping")
	h = Rush.Hazard.new(Frog.NAME,Vector2(-21.5,-13))
	s.hazards.append(h)
	s.smash(h.frog.center,1.,true)
	check(h.frog.health==3.5 and h.frog.escaping,"Hidden bomb deals half and triggers escape without sight")
	for i in 10:
		h.step(s,1./60.)
	check(h.frog.state==Frog.State.HOP and h.frog.facing>0.,"Jump out to flee")
	# A shot from beyond normal sight must trigger pursuit, not another retreat.
	s.world.cells.erase(Vector2i(-25,-13))
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	h = Rush.Hazard.new(Frog.NAME,Vector2(-19.5,-13))
	f = h.frog
	f.hit(h,s)
	for i in 90:
		h.step(s,1./60.)
		if f.state==Frog.State.INFLATE and f.age>.12:
			break
	check(f.state==Frog.State.INFLATE and f.facing<0.,"Long range counterattack")
	var windup := f.age
	f.hit(h,s)
	check(f.health==3.5 and f.state==Frog.State.INFLATE and f.age==windup,"No stun lock during windup")
	for i in 45:
		h.step(s,1./60.)
		if f.state==Frog.State.PULL:
			break
	check(f.state==Frog.State.PULL,"Retaliation grabs Elio")
	s.world.wetland.clear()
	s.world.marsh_grass.clear()
	f = Frog.new(Vector2(-22.5,-13))
	f.facing = 1.
	s.world.marsh_grass[Vector2(-20.25,-13)] = true
	check(f._shelter(s.world) and is_equal_approx(f.span,2.25),"Grass alone is a shelter")
	s.world.cells[Vector2i(-21,-13)] = s.world.STONE
	check(not f._shelter(s.world),"No shelter in solid rock")
	f = Frog.new(Vector2(-22.5,-13))
	f.cover = 0.
	f.enter(Frog.State.RECOVER)
	f.hit(h,s)
	for i in 299:
		f.step(h,s,1./60.)
	check(f.bar_left>0.,"Bar timer active just before five seconds")
	f.step(h,s,1./60.)
	check(is_zero_approx(f.bar_left),"Bar expires at five seconds")
	# Retreating fire prompts a high vault, then a short hop, then another vault.
	for x in range(-32,-12):
		s.world.cells[Vector2i(x,-14)] = s.world.STONE
		for y in range(-13,-9):
			s.world.cells.erase(Vector2i(x,y))
	f = Frog.new(Vector2(-21.5,-13))
	s.pos = Vector2(-24.5,-13.+s.HALF.y)
	s.vel.x = -2.
	for jump in 3:
		if jump!=2:
			f.hit(h,s)
		for i in 8:
			s.pos.x += s.vel.x/60.
			f.step(h,s,1./60.)
		check(f.state==Frog.State.HOP,"Take off after hit")
		if jump==1:
			check(f.span<=1.35,"Short attack between vaults")
		else:
			check(f.span>=4. and f.apex>1.4,"High vault over retreating fire")
		for i in 30:
			s.pos.x += s.vel.x/60.
			f.step(h,s,1./60.)
			if f.state!=Frog.State.HOP:
				break
		if jump==1:
			check(f.state==Frog.State.CROUCH,"Follow a retreat with a vault before charging")
			continue
		check(f.state==Frog.State.INFLATE and (s.pos.x-f.center.x)*f.facing>=0.,"Turn to face Elio after landing")
		if jump==0:
			check(f.facing>0.,"Crossed behind Elio")
		f.enter(Frog.State.RECOVER)
		s.vel.x = f.facing*2.
	for x in range(-32,-12):
		s.world.cells[Vector2i(x,-12)] = s.world.STONE
	f = Frog.new(Vector2(-21.5,-13))
	s.pos = Vector2(-24.5,-13.+s.HALF.y)
	s.vel.x = -2.
	f.hit(h,s)
	for i in 30:
		f.step(h,s,1./60.)
	check(f.state==Frog.State.INFLATE and f.span<=1.35 and f.apex<.3,"Low ceiling forces short attack without endless hopping")
	await process_frame
	print("Lingualunga: ",failures," failures")
	quit(1 if failures else 0)
