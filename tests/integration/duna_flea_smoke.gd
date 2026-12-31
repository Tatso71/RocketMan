extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Flea = Rush.Hazard.Flea
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://fleas-"+str(Time.get_ticks_usec())
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	editor._select_section(4)
	for b in editor.palette.get_children():
		if b.text==Flea.NAME:
			b.pressed.emit()
	check(editor.tool==editor.FLEA and editor.flea_color.visible,"Duna brush and palette")
	for i in 6:
		editor.flea_color.select(i)
		editor._paint(Vector2i(-25+i,-13),true)
		editor._finish_stroke()
	var patch: Dictionary = JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world)))
	var s := Rush.new("Duna",1,2,false,false,false,patch)
	var fleas := s.hazards.filter(func(h): return h.flea!=null)
	check(fleas.size()==6,"Six placements survive save/load")
	check(not Design.native_allowed(Rush.new("Ocra").world,Flea.NAME),"Only Duna")
	editor.queue_free()
	s.loot.clear()
	s.enemies.clear()
	s.pos = Vector2(-26.5,-13.+Rush.HALF.y)
	s.aim = Vector2.RIGHT
	for i in fleas.size():
		var h = fleas[i]
		s.pos.x = h.flea.center.x-1.5
		check(h.flea.color==i and h.flea.depth==1.,"Reward and ground")
		s.pulse_wait = 0.
		s.lightning()
		check(h.gone,"One shot")
		h.flea.kill(h,s)
		check(s.loot.size()==i and (i==0 or s.loot.back().kind==Flea.GEMS[i]),"Single matching drop")
	for attack in [false,true]:
		var h := Rush.Hazard.new(Flea.NAME,Vector2(-24.5,-11.5))
		var f := h.flea
		f.settle(s.world)
		f.gas_next = attack
		s.next_flea_attack = 0.
		s.hearts = 3.
		s.pos = Vector2(-23.5,-12.35)
		check(f.depth==0. and f.alert==0.,"Dorsal view on rear wall")
		f.hear(s.pos,6.)
		var transition := false
		for i in 240:
			s.time += 1./60.
			h.step(s,1./60.)
			if f.state==Flea.State.APPROACH and f.depth>0. and f.depth<1.:
				transition = true
				check(s.hearts==3.,"Safe approach")
			check(f.depth==0. or not s.world.blocked(f.center,Flea.HALF),"Only rear wall can pass behind rock")
		check(transition and f.alert==0.,"Approach and calm")
		check(s.hearts==(2.875 if attack else 2.75),"One damage event per attack")
	var group := Rush.new("Duna",1,2,false,false,false,patch)
	group.emit("zap",Vector2(-23.,-12.))
	var starts := 0
	for h in group.hazards:
		if h.flea:
			h.flea.wait = 0.
			group.pos = Vector2(-23.5,-12.35)
			h.step(group,1./60.)
			if h.flea.state==Flea.State.READY:
				starts += 1
	check(starts==1,"Stagger attacks after gunfire")
	var flights := 0
	for i in 600:
		group.time += 1./60.
		for h in group.hazards:
			if not h.flea:
				continue
			var prev := h.flea.state
			h.step(group,1./60.)
			if h.flea.state==Flea.State.ROAM and prev!=Flea.State.ROAM:
				flights += 1
			if h.flea.state==Flea.State.READY and prev==Flea.State.WALK:
				starts += 1
			if h.flea.state==Flea.State.APPROACH and prev==Flea.State.WALK:
				starts += 1
			check(h.flea.depth==0. or not group.world.blocked(h.flea.center,Flea.HALF),"No wall clipping in flight")
	check(starts==1 and flights>=6,"One attack per noise, independent flights in silence")
	check(group.hearts>=2.75,"Roaming does not damage Elio")
	var edge := Vector2i(-23,-12)
	s.world.cells[edge] = s.world.STONE
	var walker := Flea.new(Vector2(-22.5,-10.84))
	walker.settle(s.world)
	walker.turn = 10.
	walker.heading = Vector2.RIGHT
	for i in 45:
		walker._walk(s.world,1./60.)
	check(walker.normal==Vector2.RIGHT and walker.heading==Vector2.UP,"Walk around exposed edge")
	s.world.cells.erase(edge)
	walker._walk(s.world,1./60.)
	check(walker.state==Flea.State.RETURN,"Lost support returns to rear wall")
	_test_rear_shot()
	_test_territory()
	_test_cover()
	print("Pulci: ",failures," failures")
	quit(1 if failures else 0)

func _test_territory() -> void:
	var s := Rush.new("Duna",1,2,false,false,false,{"hazards":[]})
	var origin := Vector2(-24.5,-11.5)
	for i in 6:
		s.hazards.append(Rush.Hazard.new(Flea.NAME,origin+Vector2(.05*i,0.)))
	var attacker := s.hazards[0].flea
	attacker.enter(Flea.State.BITE)
	Flea.disperse(s,s.flea_crowds)
	s.time = 1.99
	Flea.disperse(s,s.flea_crowds)
	var flying := func(h): return h.flea.state==Flea.State.ROAM
	check(s.hazards.filter(flying).is_empty(),"Keep short gatherings")
	s.time = 2.01
	Flea.disperse(s,s.flea_crowds)
	s.time += .2
	Flea.disperse(s,s.flea_crowds)
	check(s.hazards.filter(flying).size()==1 and attacker.state==Flea.State.BITE,"Only one leaves and attack continues")
	var traveler := Rush.Hazard.new(Flea.NAME,origin+Vector2(11.,0.))
	traveler.flea.center = origin
	traveler.flea.heading = Vector2.LEFT
	traveler.step(s,1./60.)
	check(traveler.flea.heading.x>0.,"Distant walker heads back toward placement")

func _test_rear_shot() -> void:
	var s := Rush.new("Duna",1,2,false,false,false,{"hazards":[]})
	s.enemies.clear()
	s.pos = Vector2(-24.5,-11.5)
	s.aim = Vector2.RIGHT
	var h := Rush.Hazard.new(Flea.NAME,s.pos+Vector2(1.5,.19))
	s.hazards.append(h)
	h.flea.color = 1
	s.lightning()
	check(not h.gone and h.flea.alert>0.,"Near miss on small rear target makes noise")
	h.flea.depth = .65
	s.pulse_wait = 0.
	s.lightning()
	check(h.gone,"Growing target can be hit during approach")
	var rear := Rush.Hazard.new(Flea.NAME,s.pos+Vector2(1.5,0.))
	s.hazards.append(rear)
	s.pulse_wait = 0.
	s.lightning()
	check(rear.gone and s.events.back().kind=="flea_break" and s.events.back().value==1.,"Direct hit on rear wall sends shards forward")

func _test_cover() -> void:
	var s := Rush.new("Duna",1,2,false,false,false,{"hazards":[]})
	s.enemies.clear()
	s.pos = Vector2(-24.5,-11.5)
	var rock := Vector2i(-23,-12)
	s.world.cells[rock] = s.world.DIRT
	var h := Rush.Hazard.new(Flea.NAME,Vector2(-23.3,-11.5))
	s.hazards.append(h)
	var f := h.flea
	f.heading = Vector2.RIGHT
	f.turn = 2.
	f.roam_in = 5.
	for i in 55:
		h.step(s,1./60.)
	check(h.hidden and f.depth==0. and s.world.solid(f.center),"Rear walker enters cover")
	f.hear(s.pos,6.)
	for i in 25:
		h.step(s,1./60.)
	check(h.hidden and f.state==Flea.State.WALK and s.hearts==3.,"No attack through rock")
	s.aim = Vector2.RIGHT
	s.lightning()
	check(not h.hidden and not h.gone and f.state==Flea.State.FLUSH,"Ray reveals rather than kills")
	s.hazards.clear()
	for i in 4:
		var at := Vector2(-22.5+floori(i/2.),-11.4-i*.05)
		s.world.cells[Vector2i(at.floor())] = s.world.DIRT
		var other := Rush.Hazard.new(Flea.NAME,at)
		other.flea.rng.seed = 1
		s.hazards.append(other)
	s.smash(Vector2(-23.,-11.5),3.,true)
	s.shatter(Vector2(-23.,-11.5),2.)
	var attacks := 0
	for other in s.hazards:
		check(not other.gone and other.flea.state==Flea.State.FLUSH,"Blast flushes every sheltered flea")
		if other.flea.counter:
			check(is_equal_approx(other.flea.delay,attacks*Flea.STAGGER),"Staggered launch")
			attacks += 1
	check(attacks==2,"Only one retaliation per block")
	for i in 42:
		for other in s.hazards:
			other.step(s,1./60.)
	check(s.hearts==3. and s.hazards[0].flea.state==Flea.State.FLUSH,"Full warning before attack")
	for other in s.hazards:
		other.step(s,.04)
	check(s.hazards[0].flea.state in [Flea.State.BITE,Flea.State.FLY] and s.hazards[2].flea.state==Flea.State.FLUSH,"Second block waits")
