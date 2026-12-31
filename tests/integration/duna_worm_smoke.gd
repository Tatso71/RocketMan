extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Worm = Rush.Hazard.Worm
var failed := false

func check(ok: bool, label_text: String) -> void:
	if not ok:
		failed = true
		push_error(label_text)

func _initialize() -> void:
	run.call_deferred()

func advance(s, frames: int) -> void:
	for i in frames:
		s.time += 1./60.
		s.hazards[0].step(s,1./60.)

func until_surface(s, seconds: float) -> void:
	var worm = s.hazards[0].worm
	for i in 180:
		if worm.phase==Worm.Phase.SURFACE and worm.age>=seconds:
			return
		advance(s,1)
	check(false,"Timed out waiting for emergence")

func navigation() -> void:
	var s := Rush.new("Duna",1,2)
	var w = s.world
	var h = s.hazards[0]
	var worm = h.worm
	w.cells.clear()
	var route: Array[Vector2i] = [Vector2i(1,-5),Vector2i(1,-6),Vector2i(1,-7),
		Vector2i(0,-7),Vector2i(-1,-7),Vector2i(-2,-7),Vector2i(-2,-6),Vector2i(-2,-5)]
	for i in route.size():
		w.cells[route[i]] = [w.CYAN,w.COMPACT,w.GREEN,w.BRECCIA,w.BLUE_CUBE,w.STONE,w.DIRT][i%7]
	w.cells[Vector2i(0,-5)] = w.CORE
	w.cells[Vector2i(-1,-5)] = w.LANDING_PAD
	s.pos = Vector2(-1.5,-4.+s.HALF.y)
	var index := 0
	for frame in 180:
		advance(s,1)
		if worm.trail[0]!=route[index]:
			index += 1
			check(worm.trail[0]==route[index],"Follow U around steel and void")
		check(worm.trail.size()==mini(index+1,5),"Trail length")
		for i in worm.trail.size():
			check(worm.trail[i]==route[index-i],"Tail follows actual corners")
		if worm.phase==Worm.Phase.WINDUP:
			break
	check(s.time<1.3,"Seven steps with corners in under 1.3 seconds")
	check(index==7 and worm.bumps.size()==5,"Reach the far bank")
	h.worm = Worm.new(h.origin)
	advance(s,10)
	w.cells.erase(route[1])
	advance(s,40)
	check(h.worm.trail==[route[0]] and h.worm.bumps.is_empty(),"Cannot cross dug gap or diagonal")
	w.cells[Vector2i(0,-6)] = w.STONE
	w.cells[Vector2i(0,-5)] = w.DIRT
	advance(s,48)
	check(h.worm.trail.has(Vector2i(0,-5)),"Replan around newly dug void")
	for d: Vector2i in Worm.DIRS:
		s = Rush.new("Duna",1,2)
		s.world.cells.clear()
		s.world.cells[route[0]] = s.world.STONE
		s.pos = Vector2(route[0])+Vector2.ONE*.5+Vector2(d)*1.3
		advance(s,54)
		check(s.hazards[0].worm.normal==Vector2(d) and s.hearts==2.5,"Bite from "+str(d))

func blast() -> void:
	var s := Rush.new("Duna",1,2)
	var h := s.hazards[0]
	s.pos = Vector2(-.65,-4.+s.HALF.y)
	until_surface(s,.15)
	s.smash(h.worm.center,1.,true)
	check(h.worm.health==2,"Three damage on a direct bomb")
	s = Rush.new("Duna",1,2)
	h = s.hazards[0]
	var p := Vector2(1.5,-4.5)
	s.world.cells[Vector2i(1,-5)] = s.world.DIRT
	s.world.cells[Vector2i(0,-5)] = s.world.DIRT
	h.worm.trail.append(Vector2i(0,-5))
	s.smash(p,2.,true)
	s.shatter(p,1.1)
	check(h.worm.health==5 and not h.hidden and h.worm.exposed.size()==5,"Bomb uncovers without damage")
	s.pos = Vector2(.5,-3.)
	s.aim = Vector2(0,-1)
	s.lightning()
	check(h.worm.health==4 and h.hidden,"Laser hits uncovered tail")
	for i in 180:
		advance(s,1)
		if h.worm.phase==Worm.Phase.FLEE:
			break
	check(h.worm.phase==Worm.Phase.FLEE and Worm.can_burrow(s.world,h.worm.trail[0]),"Return to intact stone")

func falling() -> void:
	var s := Rush.new("Duna",1,2)
	var h = s.hazards[0]
	var worm = h.worm
	var w = s.world
	w.cells.clear()
	for x in range(-4,6):
		w.cells[Vector2i(x,-10)] = w.CORE
	var entry := Vector2i(4,-10)
	w.cells[entry] = w.DIRT
	check(not Worm.fits_body(w,entry),"Reject isolated stone")
	for d: Vector2i in Worm.DIRS:
		w.cells[entry+d] = w.DIRT
	check(not Worm.fits_body(w,entry),"Reject cross without continuous path")
	w.cells.erase(entry+Vector2i.DOWN)
	w.cells[entry+Vector2i.LEFT] = w.CORE
	w.cells[entry+Vector2i.RIGHT] = w.CORE
	for c in [Vector2i(4,-12),Vector2i(3,-12),Vector2i(2,-12)]:
		w.cells[c] = w.DIRT
	check(Worm.fits_body(w,entry),"Accept five stones around corner")
	w.cells[Vector2i(2,-10)] = w.DIRT
	w.cells[Vector2i(1,-8)] = w.DIRT
	w.cells[Vector2i(1,-5)] = w.DIRT
	s.shatter(Vector2(1.5,-4.5),.6)
	var origin: Vector2 = worm.center
	advance(s,12)
	check(worm.center.x==origin.x and worm.center.y<origin.y and not worm.grounded,"Fall vertically before moving")
	advance(s,20)
	check(worm.grounded and is_equal_approx(worm.center.y,-7.+Worm.BELLY),"Land on first support")
	origin = worm.center
	s.shatter(Vector2(1.5,-7.5),.6)
	advance(s,8)
	check(not worm.grounded and worm.center.x==origin.x,"Fall again when support disappears")
	advance(s,18)
	check(worm.grounded and worm.phase==Worm.Phase.EXPOSED,"Land on indestructible slab")
	advance(s,42)
	check(worm.center.x>origin.x and is_equal_approx(worm.center.y,-9.+Worm.BELLY),"Crawl on slab without flying")
	for i in 80:
		advance(s,1)
		if worm.burrowing:
			break
	check(worm.burrowing and worm.refuge==entry,"Choose bend over isolated rock")
	advance(s,4)
	w.cells.erase(Vector2i(3,-12))
	advance(s,2)
	check(not worm.burrowing and not h.hidden and not w.solid(worm.center),"Digging interrupts entry")
	w.cells[Vector2i(3,-12)] = w.DIRT
	for i in 80:
		advance(s,1)
		if worm.phase==Worm.Phase.FLEE:
			break
	check(worm.phase==Worm.Phase.FLEE and worm.trail[0]==entry,"Pass isolated stone and enter the bend")
	w.cells.erase(Vector2i(3,-12))
	check(not Worm.fits_body(w,entry),"Recheck broken route")

func health_bar() -> void:
	var s := Rush.new("Duna",1,2)
	var h := s.hazards[0]
	s.pos = Vector2(-.65,-4.+s.HALF.y)
	until_surface(s,.15)
	check(h.worm.bar_left==0.,"Emergence alone never shows health")
	h.worm.hit(h,s)
	check(h.worm.bar_left==5.,"Damage shows health for five seconds")
	advance(s,60)
	h.worm.hit(h,s)
	check(h.worm.bar_left==0.,"Burrowing immediately clears the bar")
	until_surface(s,.15)
	h.worm.hit(h,s)
	check(h.worm.bar_left==5.,"Next hit resets timer")
	advance(s,299)
	check(h.worm.bar_left==0.,"No bar on subsequent emergence")
	advance(s,2)
	check(h.worm.bar_left==0.,"Health disappears after five seconds")

func poses() -> void:
	var s := Rush.new("Duna",1,2)
	var h := s.hazards[0]
	var worm = h.worm
	s.world.cells.clear()
	for x in range(-4,6):
		s.world.cells[Vector2i(x,-6)] = s.world.CORE
	worm.exposed.assign([Vector2(1.5,-4.64),Vector2(1.45,-4.64),Vector2(1.41,-4.64)])
	worm.phase = Worm.Phase.EXPOSED
	worm.crawl_dir = 1.
	h.hidden = false
	advance(s,4)
	check(worm.exposed[0].x>1.5 and worm.exposed[1].x==Vector2(1.45,0).x,"Head uncoils first")
	advance(s,4)
	check(not is_equal_approx(worm.exposed[1].x,1.45) and worm.exposed[2].x==Vector2(1.41,0).x,"Second ring moves before tail")
	advance(s,30)
	check(worm.exposed[0].x-worm.exposed[2].x>1.5,"Stretch after landing")
	worm.hit(h,s)
	advance(s,299)
	check(worm.bar_left>0.,"Keep health while exposed")
	advance(s,2)
	check(worm.bar_left==0.,"Hide after five seconds above ground")
	for dx in [-1,1]:
		s = Rush.new("Duna",1,2)
		s.world.cells.clear()
		s.world.cells[Vector2i(1,-5)] = s.world.DIRT
		s.pos = Vector2(1.5+1.9*dx,-4.5)
		until_surface(s,.15)
		worm = s.hazards[0].worm
		var start: Vector2 = worm.center
		until_surface(s,.39)
		check(is_equal_approx(worm.center.y,start.y) and (worm.center.x-start.x)*dx>.55,"Straight wall thrust")

func wall_height() -> void:
	for dx in [-1,1]:
		var s := Rush.new("Duna",1,2)
		s.world.cells.clear()
		s.world.cells[Vector2i(1,-5)] = s.world.DIRT
		s.pos = Vector2(1.5+1.9*dx,-5.35)
		until_surface(s,.39)
		var worm = s.hazards[0].worm
		check(worm.normal.x==dx and worm.bend==0.,"Straight wall bite at helmet height")
		advance(s,2)
		check(s.hearts==2.5,"Straight jaws reach the helmet")
		worm._track(s.pos-Vector2(0.,.45),s.HALF)
		check(worm.bend_goal!=0.,"Bend when Elio is below the jaws")

func ceiling() -> void:
	for offset in [-1.15,0.,1.15]:
		var s := Rush.new("Duna",1,2)
		s.world.cells.clear()
		s.world.cells[Vector2i(1,-5)] = s.world.DIRT
		s.pos = Vector2(1.5,-6.4)
		until_surface(s,.09)
		var worm = s.hazards[0].worm
		check(worm.normal==Vector2(0,-1) and worm.bend==0.,"Straight down when aligned")
		s.pos.x += offset
		until_surface(s,.39)
		check(absf(worm.center.x-1.5-offset*.77)<.1,"Aim through a ceiling turn")
		advance(s,2)
		check(s.hearts==2.5,"Bite in the rendered direction")

func tail_blast() -> void:
	var s := Rush.new("Duna",1,2)
	var h := s.hazards[0]
	s.world.cells.clear()
	for x in range(-5,7):
		s.world.cells[Vector2i(x,-7)] = s.world.CORE
	s.world.cells[Vector2i(1,-5)] = s.world.DIRT
	s.world.cells[Vector2i(0,-5)] = s.world.DIRT
	h.worm.trail.append(Vector2i(0,-5))
	s.shatter(Vector2(.5,-4.5),.55)
	advance(s,60)
	check(h.worm.exposed.size()==5,"Tail blast reveals full animal")
	check(h.worm.exposed[0].distance_to(h.worm.exposed[-1])>3.,"Five rings uncoil fully")
	for part in h.worm.exposed:
		check(is_equal_approx(part.y,-6.+Worm.BELLY),"Entire worm settles on floor")

func wall_pit() -> void:
	var s := Rush.new("Duna",1,2)
	var h := s.hazards[0]
	var worm = h.worm
	s.world.cells.clear()
	for x in range(1,5):
		s.world.cells[Vector2i(x,-6)] = s.world.CORE
	s.world.cells[Vector2i(0,-5)] = s.world.CORE
	for x in range(5,10):
		s.world.cells[Vector2i(x,-5)] = s.world.DIRT
	worm.exposed.assign([Vector2(1.5,-4.64),Vector2(1.9,-4.64),Vector2(2.2,-4.64),Vector2(2.2,-4.64),Vector2(2.2,-4.64)])
	worm.phase = Worm.Phase.EXPOSED
	worm.crawl_dir = -1.
	h.hidden = false
	advance(s,46)
	check(worm.exposed[-1].x-worm.center.x>3.,"Use the entire pit behind the head")
	advance(s,55)
	check(worm.center.x-worm.exposed[-1].x>3.,"Uncoil toward the exit after turning")
	advance(s,15)
	check(worm.burrowing,"Enter the wall at the other end")

func run() -> void:
	wall_height()
	wall_pit()
	ceiling()
	tail_blast()
	poses()
	health_bar()
	falling()
	blast()
	navigation()
	var s := Rush.new("Duna",1,2)
	var h := s.hazards[0]
	s.pos = Vector2(-.65,-4.+s.HALF.y)
	s.grounded = true
	s.aim = Vector2.RIGHT
	s.smash(s.pos,4.,true)
	check(h.hidden and h.worm.health==5,"Underground immunity")
	advance(s,15)
	check(h.worm.base.x<h.origin.x and not h.worm.bumps.is_empty(),"Rock wave")
	check(h.worm.bumps.values().max()>.07 and h.worm.bumps.values().max()<=.132 and s.events.any(func(e): return e.kind=="worm_gravel"),"Visible lift with debris")
	until_surface(s,.13)
	check(h.worm.facing<0.,"Initially aims left")
	s.pos.x = 1.8
	until_surface(s,.25)
	check(h.worm.facing>0. and h.worm.strike>.65,"Re-aim across the rock during emergence")
	check(h.worm.gape>.9 and not h.hidden and s.hearts==3.,"Open jaws before contact")
	advance(s,12)
	check(h.worm.gape<.1 and s.hearts==2.5,"Single bite on closure")
	advance(s,38)
	check(h.hidden and h.worm.phase==Worm.Phase.FLEE,"Escape after bite without waiting for damage")
	advance(s,57)
	check(h.hidden and s.hearts==2.5,"Retreat")
	s.time = 9.
	advance(s,120)
	check(h.hidden and h.worm.bumps.is_empty(),"Shelter in storm")
	s.time = 14.
	s.grounded = true
	s.pos.x = -.65
	until_surface(s,.27)
	s.pos.x = 1.8
	s.invulnerable = 0.
	advance(s,20)
	check(not h.hidden and h.worm.facing<0. and s.hearts==2.5,"Dodge the locked strike")
	s.pos.x = -1.5
	for i in Worm.HP:
		s.lightning()
		check(h.worm.health==Worm.HP-i-1,"Laser hit %d"%i)
		if h.gone:
			break
		check(h.hidden and h.worm.phase==Worm.Phase.DIVE,"Withdraw on the first hit")
		h.worm.hit(h,s)
		check(h.worm.health==Worm.HP-i-1,"No second hit while diving")
		advance(s,12)
		check(h.worm.phase==Worm.Phase.FLEE,"Escape underground")
		advance(s,24)
		check(h.worm.trail[0]!=h.worm.escape_origin,"Leave the attack rock")
		s.time = 14.
		s.pos.x = -.65
		until_surface(s,.15)
		s.pos.x = -1.5
		s.pulse_wait = 0.
	check(h.gone and s.album.found.has("verme"),"Death and discovery")
	h.worm.hit(h,s)
	var teeth := s.loot.filter(func(piece): return piece.kind==Worm.TOOTH)
	check(teeth.size()==1,"One tooth per kill")
	if teeth.size()==1:
		var tooth: Dictionary = teeth[0]
		s.pos = Rush.START
		for i in 180:
			s.time += 1./60.
			s.update_loot(1./60.)
		check(tooth.has("floor_y") and absf(tooth.p.y-tooth.floor_y-.5)<=Rush.BOB+.001,"Tooth hovers at ingredient height")
		s.pos = tooth.p
		s.update_loot(1./60.)
		check(s.pending_ingredients.get(Worm.TOOTH)==1 and s.cargo_used()==1,"Tooth bubble")
		s.pos = Rush.START
		check(s.dock() and s.stored_ingredients.get(Worm.TOOTH)==1,"Tooth deposited")
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://worm-test-"+str(Time.get_ticks_usec())
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	editor._select_section(4)
	editor.palette.get_child(3).pressed.emit()
	editor._paint(Vector2i(-5,-4),true)
	editor._finish_stroke()
	check(editor.world.hazard_positions[Worm.NAME].size()==1,"Cannot place on slab")
	editor._paint(Vector2i(16,-13),true)
	editor._finish_stroke()
	editor._paint(Vector2i(16,-15),true)
	editor._finish_stroke()
	check(editor.world.hazard_positions[Worm.NAME].has(Vector2(16.5,-14.)),"Place inside buried stone")
	editor.hearing.value = 6
	editor._paint(Vector2i(16,-14),true)
	editor._finish_stroke()
	check(editor.hearing.value==10,"Select the other worm")
	editor.hearing.value = 17
	editor._undo()
	check(editor.hearing.value==10,"Undo hearing")
	editor._redo()
	check(editor.hearing.value==17,"Redo hearing")
	var patch := Design.build_patch(editor.base,editor.world)
	var trial := Rush.new("Duna",1,2,false,false,false,patch)
	check(trial.hazards.size()==3,"Editor round trip")
	check(trial.hazards[1].worm.hearing==17 and trial.hazards[2].worm.hearing==6,"Independent hearing settings")
	trial.pos = Vector2(10.2,-13.+trial.HALF.y)
	for enemy in trial.hazards:
		enemy.step(trial,.02)
	check(trial.hazards[1].worm.speed>0. and trial.hazards[2].worm.speed==0.,"Only the worm in hearing range follows")
	editor.queue_free()
	await process_frame
	print("Duna worm: ","FAILED" if failed else "OK")
	quit(1 if failed else 0)
