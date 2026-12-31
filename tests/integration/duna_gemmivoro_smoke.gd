extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Design = preload("res://arcade/editor/map_design.gd")
const Beetle = Rush.Hazard.Beetle
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	run.call_deferred()

func advance(s,frames: int) -> void:
	for i in frames:
		s.time += 1./60.
		s.hazards[0].step(s,1./60.)
		s.update_loot(1./60.)

func trial():
	var s := Rush.new("Duna",1,2,false,false,false,{"hazards":[[Beetle.NAME,-15.5,-13.]]})
	s.pos = Vector2(-25.5,-13.+s.HALF.y)
	s.buddy = s.pos+Vector2(-1.6,.4)
	s.enemies.clear()
	s.loot.clear()
	for i in 3:
		s.loot.append({"kind":["blue","green","red"][i],"p":Vector2(-16.75-i*1.65,-12.4),"age":0.,"v":Vector2.ZERO})
	advance(s,235)
	return s

func wait_landing(h,s) -> void:
	for i in 800:
		s.invulnerable = maxf(0.,s.invulnerable-1./60.)
		h.step(s,1./60.)
		if h.beetle.state==Beetle.State.WALK and h.beetle.bites_left==0 and h.beetle.flash<=0.:
			return
	check(false,"Escape never landed")

func check_sequence(gems: int, count: int) -> void:
	var s: Rush = trial()
	var h := s.hazards[0]
	var b := h.beetle
	s.pos.x = b.center.x-2.
	b.cargo.resize(gems)
	b.cargo.fill("blue")
	var dives := 0
	var last_hit := -1000
	for frame in 600:
		s.invulnerable = maxf(0.,s.invulnerable-1./60.)
		var previous := b.state
		var health := s.hearts
		h.step(s,1./60.)
		if b.state==Beetle.State.DIVE and previous!=b.state:
			dives += 1
		if s.hearts<health:
			check(frame-last_hit>=114,"Defensive window between bites")
			last_hit = frame
		if b.state==Beetle.State.FLEE:
			break
	check(dives==count and s.hearts==3.-count,"Each telegraphed dive bites once")
	check(b.state==Beetle.State.FLEE and b.bites_left==0,"Flee after final bite")

func run() -> void:
	for gems in [0,3,4,6,7,10]:
		check_sequence(gems,3 if gems<=3 else (2 if gems<=6 else 1))
	var s: Rush = trial()
	var h := s.hazards[0]
	var b := h.beetle
	check(b.cargo==["blue","blue","blue","blue","green","red"] and s.loot.is_empty(),"Three real pickups")
	s.pos.x = b.center.x-2.7
	s.aim = Vector2.RIGHT
	s.lightning()
	check(b.cargo.size()==5 and s.loot.size()==1 and s.loot[0].kind=="red","One gem per grounded shot")
	var start := b.center
	check(b.state==Beetle.State.OPEN and b.bites_left==2,"First shot triggers counterattack")
	# Shoot between bites while Elio holds his position.
	for i in 120:
		h.step(s,1./60.)
		if b.state==Beetle.State.WALK:
			break
	check(s.hearts==2. and b.bites_left==1,"First bite before retreat")
	s.pulse_wait = 0.
	s.aim = s.pos.direction_to(b.center)
	s.lightning()
	check(b.cargo.size()==4 and b.bites_left==1 and b.state==Beetle.State.WALK,"Second shot preserves remaining bite")
	wait_landing(h,s)
	check(s.hearts==1. and b.center.x>start.x and not s.world.blocked(b.center,b.HALF),"Second bite before escape")
	# Isolate the last two grounded hits for the ingredient and acid checks.
	b.cargo.resize(1)
	s.loot.clear()
	s.hearts = 3.
	s.invulnerable = 0.
	s.vel = Vector2.ZERO
	b.hit(h,s)
	check(not h.gone and b.cargo.is_empty() and s.loot.size()==1,"Last gem protects")
	for i in 9:
		h.step(s,1./60.)
	b.hit(h,s)
	b.hit(h,s)
	check(h.gone and s.loot.size()==2 and s.loot[-1].kind==Beetle.MOTHER,"One mother gem in addition to the last diamond")
	var mother := s.loot[-1]
	s.pos = b.center+Vector2(-.35,0)
	var before := s.vel
	for i in 30:
		h.step(s,1./60.)
	check(s.events.filter(func(e): return e.kind=="beetle_acid").size()==1,"One hiss after break")
	check(s.hearts==2. and s.vel==before,"Acid damages without knockback")
	for i in 45:
		h.step(s,1./60.)
	check(s.hearts==1.,"Acid damage interval")
	s.pos = b.center+Vector2(-4.,0)
	advance(s,150)
	check(mother.has("floor_y") and absf(mother.p.y-mother.floor_y-.5)<Rush.BOB+.001,"Mother gem floats")
	s.pos = mother.p
	s.update_loot(1./60.)
	check(s.pending_ingredients.get(Beetle.MOTHER)==1 and s.cargo_used()==1,"Ingredient goes in a bubble")
	s.pos = Rush.START
	check(s.dock() and s.stored_ingredients.get(Beetle.MOTHER)==1,"Mother gem deposited")
	s = trial()
	b = s.hazards[0].beetle
	for i in 5:
		s.loot.append({"kind":"gold","p":b.center+Vector2(-.5,0),"age":0.,"v":Vector2.ZERO})
	advance(s,198)
	check(b.cargo.size()==10 and s.loot.size()==1 and s.loot[0].kind=="gold","Only ten diamonds fit")
	var grounded := Beetle.new(Vector2(-16.5,-13.))
	grounded.cargo.assign(b.cargo)
	var dummy := Rush.Hazard.new(Beetle.NAME,Vector2(-16.5,-13.))
	dummy.beetle = grounded
	var isolated: Rush = trial()
	for i in 10:
		grounded.hit(dummy,isolated)
		wait_landing(dummy,isolated)
		check(not dummy.gone and grounded.cargo.size()==9-i,"Exactly one gem per hit on the ground")
	grounded.hit(dummy,isolated)
	check(dummy.gone,"Eleventh hit is lethal")
	isolated.pos = grounded.center
	for i in 160:
		dummy.step(isolated,1./60.)
	check(isolated.hearts==0.,"Full exposure costs three hearts")
	s.pos.x = b.center.x-2.7
	advance(s,36)
	s.smash(b.center,1.,true)
	check(b.cargo.is_empty() and s.loot.size()==11,"Bomb releases all ten in flight")
	s = trial()
	h = s.hazards[0]
	b = h.beetle
	s.pos.x = b.center.x-2.7
	advance(s,36)
	check(b.state==Beetle.State.DIVE,"Charge")
	s.aim = s.pos.direction_to(b.center)
	s.lightning()
	check(b.cargo.is_empty() and s.loot.size()==6 and b.stunned and b.bites_left==0,"Aerial hit interrupts the sequence")
	s.pos.x = -26.
	advance(s,58)
	check(b.state==Beetle.State.STUN and s.loot.size()==6,"Stunned on landing")
	check(absf(b.roll()-PI)<.1,"Stunned beetle lies on its back")
	while b.state==Beetle.State.STUN and b.age<.95:
		advance(s,1)
	check(b.roll()>PI+.5 and b.roll()<TAU,"Flip before escape")
	advance(s,8)
	check(b.state==Beetle.State.FLEE and not b.stunned,"Escape after stun")
	for g in s.loot:
		check(g.has("floor_y"),"Recovered gems bounce and settle")
	s = trial()
	s.pos.x = s.hazards[0].beetle.center.x-2.7
	advance(s,80)
	check(s.hearts==2.,"One heart per bite")
	s = trial()
	h = s.hazards[0]
	b = h.beetle
	start = b.center
	s.pos.x = start.x+2.7
	b.hit(h,s)
	wait_landing(h,s)
	check(b.center.x<start.x and not s.world.blocked(b.center,b.HALF),"Escape left")
	s.pos.x = start.x+7.
	s.loot.clear()
	s.loot.append({"kind":"red","p":b.center+Vector2(2.,0),"age":0.,"v":Vector2.ZERO})
	advance(s,180)
	check(b.cargo.size()==6 and b.cargo.back()=="red","Seek diamonds after escape")
	s = trial()
	h = s.hazards[0]
	b = h.beetle
	b.cargo.resize(3)
	start = b.center
	s.pos.x = start.x-2.
	s.aim = Vector2.RIGHT
	s.lightning()
	check(b.bites_left==3,"Starting armor triggers three bites after a shot")
	advance(s,15)
	check(b.state==Beetle.State.OPEN and s.hearts==3.,"Warn before counterattack")
	advance(s,50)
	check(s.hearts==2.,"Counterattack lands")
	for count in range(11):
		b.cargo.resize(count)
		if count in [0,3,10]:
			var expected: Vector2 = {0:Vector2(8.,.5),3:Vector2(6.,.9),10:Vector2(3.,1.6)}[count]
			check(Vector2(b.attack_range(),b.attack_pause()).is_equal_approx(expected),"Attack tuning")
		var reach := b.attack_range()
		var delay := b.attack_pause()
		if count<10:
			b.cargo.append("blue")
			check(b.attack_range()<reach and b.attack_pause()>delay,"More gems calm the beetle")
	for dodge in [false,true]:
		s = trial()
		b = s.hazards[0].beetle
		b.cargo.clear()
		s.pos.x = b.center.x-8.
		advance(s,36)
		check(b.state==Beetle.State.DIVE,"Unarmored charge at eight metres")
		if dodge:
			s.pos.x -= 2.
		advance(s,36)
		check(s.hearts==(3. if dodge else 2.),"Long charge locks aim and can be dodged")
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.index = Design.WORLDS.find("Duna")
	editor.draft_directory = "user://gemmivoro-test-"+str(Time.get_ticks_usec())
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	editor._select_section(4)
	editor.palette.get_child(4).pressed.emit()
	editor._paint(Vector2i(-16,-13),true)
	editor._finish_stroke()
	var patch := Design.build_patch(editor.base,editor.world)
	var preview := Rush.new("Duna",1,2,false,false,false,patch)
	check(preview.hazards.any(func(a): return a.beetle!=null and a.origin==Vector2(-15.5,-13.) and a.beetle.cargo==["blue","blue","blue"]),"Editor round trip")
	editor.queue_free()
	await process_frame
	print("Gemmivoro: ",failures," failures")
	quit(1 if failures else 0)
