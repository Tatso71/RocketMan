extends SceneTree

const Rush = preload("res://arcade/rush.gd")
const Advice = preload("res://arcade/robbie_advice.gd")
const Sparks = preload("res://arcade/sparks.gd")
const STEP := 1./60.
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func collect(s: Rush, kind: String, amount: int) -> void:
	for i in amount:
		s.loot.append({"p":s.pos,"v":Vector2.ZERO,"age":1.,"kind":kind})
	s.update_loot(STEP)

func blast(s: Rush, p: Vector2) -> void:
	s.placed.append(p)
	s.chain_wait = 0.
	s.update_bombs(STEP)

func _initialize() -> void:
	var s := Rush.new("Ocra",1,2,false,false,false,{})
	s.belt.discover("builder")
	s.belt.equip(s,"builder",0)
	s.enemies.clear()
	s.loot.clear()
	s.heart_bonus.clear()
	s.world.cells.clear()
	for x in range(-15,25):
		s.world.cells[Vector2i(x,-1)] = Rush.Burrow.CORE
	collect(s,"blue",5)
	check(s.dock(),"Deposit five blue diamonds")
	s.pos = Vector2(10.5,Rush.HALF.y)
	collect(s,"blue",4)
	collect(s,"green",3)
	collect(s,"red",2)
	collect(s,"gold",1)
	check(s.build_cube(Vector2i(14,1)),"Spend one carried blue in construction")
	var before := {"gems":s.gems,"balance":s.diamond_balance,"blue":s.blue_available,"score":s.score,"counts":s.gem_counts.duplicate()}
	check(s.risk_count()==9,"Only unspent physical diamonds are at risk")
	s.events.clear()
	blast(s,s.pos+Vector2(-1.,0.))
	check(is_equal_approx(s.hearts,2.25) and s.vel.x>0.,"A nearby blast damages and pushes the player away")
	check(s.loot.size()==2 and s.risk_count()==7,"Twenty percent of nine carried pieces is two recoverable diamonds")
	var value := 0
	var blues := 0
	for piece in s.loot:
		value += Rush.Gems.TIERS[piece.kind].value
		blues += int(piece.kind=="blue")
		check(piece.v.x>0. and piece.pickup_delay==Rush.BOMB_PICKUP_DELAY,"Spilled diamonds fly away from the blast")
	check(s.gems==before.gems-value and s.diamond_balance==before.balance-value and s.blue_available==before.blue-blues,"All currency counters decrease by the spilled physical value")
	check(s.banked_progress()==5 and s.pending_spent==1,"Banked diamonds and spent construction diamonds are preserved")
	check(s.score==before.score-value*10,"Spill removes pickup points to prevent repeated scoring")
	check(s.events.any(func(e): return e.kind=="self_bomb" and e.value==2),"The blast emits the Robbie feedback event")
	var advice := Advice.new()
	advice.bomb_hit()
	advice.update(s,STEP)
	check(advice.topic=="bomb_hit" and "O di fare fuori me?" in advice.lines(s,false),"Robbie delivers the requested joke")
	blast(s,s.pos+Vector2(-1.,0.))
	check(s.hearts==2.25 and s.risk_count()==7 and s.loot.size()==2,"A chained explosion respects damage immunity")
	for i in 30:
		s.pos = s.loot[0].p
		s.update_loot(STEP)
	check(s.loot.size()==2,"Spilled diamonds cannot be immediately vacuumed back")
	for piece in s.loot.duplicate():
		piece.age = Rush.BOMB_PICKUP_DELAY+STEP
		s.pos = piece.p
		s.update_loot(STEP)
	check(s.loot.is_empty() and s.gems==before.gems and s.diamond_balance==before.balance and s.blue_available==before.blue and s.gem_counts==before.counts and s.score==before.score,"Recovering the diamonds restores their exact counts, value and points")
	s.invulnerable = 0.
	s.pos = Vector2(10.5,Rush.HALF.y)
	s.world.cells[Vector2i(9,0)] = Rush.Burrow.CORE
	blast(s,Vector2(8.5,Rush.HALF.y))
	check(s.hearts==2.25 and s.loot.is_empty(),"Rock shields the player before the blast excavates")
	blast(s,s.pos+Vector2(8.,0.))
	check(s.hearts==2.25,"Distant explosions are safe")
	s.pending_gems.clear()
	s.pending_spent = 0
	var reach := s.bomb_radius()+.5
	for sample in [[.05,1.],[.5,.5],[.92,.25]]:
		s.hearts = Rush.MAX_HEARTS
		s.invulnerable = 0.
		blast(s,s.pos+Vector2(reach*sample[0],0.))
		check(is_equal_approx(s.hearts,Rush.MAX_HEARTS-sample[1]),"Blast damage diminishes from one heart to a quarter heart with distance")
	var sparks := Sparks.new()
	sparks.effect({"kind":"rare","p":s.pos,"value":"gold"})
	check(sparks.flashes.size()==1 and sparks.flashes[0].color==Sparks.HONEY,"Rare yellow diamonds have a valid pickup effect")
	sparks.free()
	var tutorial := Rush.new("Ocra",1,2,true,false,false,{})
	tutorial.enemies.clear()
	tutorial.loot.clear()
	collect(tutorial,"blue",5)
	blast(tutorial,tutorial.pos+Vector2(1.,0.))
	check(is_equal_approx(tutorial.hearts,2.75) and tutorial.risk_count()==4 and tutorial.loot.size()==1,"Tutorial blast uses a gentler penalty and keeps diamonds recoverable")
	print("BOMB DAMAGE: %d failures"%failures)
	quit(int(failures>0))
