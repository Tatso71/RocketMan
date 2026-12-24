extends SceneTree

const Rush = preload("res://arcade/rush.gd")
const Map = preload("res://arcade/burrow.gd")
const Expedition = preload("res://arcade/ocra_expedition.gd")
const Throw = preload("res://arcade/throw_arc.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var mixed := Rush.new("Ocra",1,2,false,false,true,{})
	var initial := mixed.loot.size()
	mixed.pending_gems = {"blue":5,"green":2}
	mixed.pending_spent = 2
	mixed.gem_counts["blue"] = 5
	mixed.gem_counts["green"] = 2
	mixed.blue_available = 3
	mixed.diamond_balance = mixed.risk_value()
	mixed.gems = Rush.Gems.value(mixed.pending_gems)
	mixed._lose_cargo()
	var returned := mixed.loot.slice(initial)
	check(returned.size()==5 and returned.filter(func(item):return item.kind=="blue").size()==3 and returned.filter(func(item):return item.kind=="green").size()==2,"Restituisce solo i diamanti non spesi, mantenendo i colori")
	mixed._lose_cargo()
	check(mixed.loot.size()==initial+5,"Una seconda morte non duplica i diamanti")

	# This route asserts the generator's fixed rooms, ore and shaft coordinates.
	# Authored maps have their own geometry and are covered by the ladder alignment test.
	var s := Rush.new("Ocra",1,2,false,false,true,{})
	check(s.expedition_enabled and not s.jetpack_available,"Expedition has no jetpack")
	check(s.order==[Rush.RAY,Rush.NORMAL] and s.levels.ray==1,"Only basic tools")
	check(s.world.gas_zones.is_empty() and s.friends.size()==1 and s.friends[0].kind=="luccivola","Ocra senza gas con una Luccivola")
	check(not s.build_cube(Vector2i(-6,0)),"No cube construction")
	check(not s.convert_gas(1),"No gas conversion")
	check(s.loot.size()==Expedition.LOOSE_BLUE.size(),"Loose diamonds are available on arrival")
	var tap := Throw.launch(s.world,Rush.START,Vector2.RIGHT,.01,Rush.NORMAL)
	check(tap.p.x>Rush.START.x+.5 and tap.v.x>0.,"A light throw starts ahead of the player")
	for cell: Vector2i in Expedition.ORE_COVERS:
		check(s.world.cells.has(cell),"Buried ore has a layer to dig through")
	s.select_mode(Rush.SUCTION)
	check(s.mode==Rush.RAY,"No suction tool")
	for cell: Vector2i in Expedition.POCKET_ORE:
		check(s.world.cells.get(cell)==Map.CYAN and not s.world.cells.has(cell+Vector2i.DOWN),
			"Pocket ore is exposed to its chamber")
	s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,true,false,false,true)
	check(s.boost==0. and not s.thrust,"No boost or jetpack")
	for shaft: Rect2i in Expedition.SHAFTS:
		s.invulnerable = 10000.
		s.ended = false
		s.hearts = Rush.MAX_HEARTS
		s.pos = Vector2(shaft.position.x+.5,shaft.position.y+Rush.HALF.y+.01)
		s.vel = Vector2.ZERO
		s.grounded = true
		for i in shaft.size.y+4:
			s.build_ladder()
			for j in 45:
				s._step_ladder_drop(1./60.)
		for y in range(shaft.position.y,shaft.end.y-1):
			check(s.world.rung(Vector2i(shaft.position.x,y)),"Shaft ladder is complete")
		for i in 650:
			s.tick(1./60.,Vector2(0,1),Vector2(0,1),false,false,false,false,false)
		check(s.pos.y-Rush.HALF.y>=shaft.end.y-1.1,"Can climb back up without jetpack %s at %s"%[shaft,s.pos])
	for base: Vector2i in Expedition.BREACHES:
		for y in 3:
			check(s.world.required_hits(base+Vector2i(0,y),Map.Tool.RAY,1)==0,"Breccia resists basic ray")
		s.shatter(Vector2(base)+Vector2(.5,1.5),3.18)
		for y in 3:
			check(not s.world.cells.has(base+Vector2i(0,y)),"Bomb opens breccia")
	for cell: Vector2i in Expedition.ORE:
		s.shatter(Vector2(cell)+Vector2(.5,.5),.1)
	check(s.loot.size()+s.blue_available==60+Expedition.LOOSE_BLUE.size(),"Main galleries have the expected diamonds")
	check(s.world.cells.values().count(Map.CYAN)*Rush.Gems.TIERS.blue.pieces+s.loot.size()+s.blue_available>=Expedition.GOAL,"Enough blue diamonds without random blob rewards")
	s.blue_available = Expedition.GOAL
	s.pending_gems["blue"] = Expedition.GOAL
	s.gem_counts["blue"] = Expedition.GOAL
	s.gems = Expedition.GOAL
	s.diamond_balance = Expedition.GOAL
	s.loot.clear()
	s._lose_cargo()
	check(s.blue_available==0 and s.loot.size()==Expedition.GOAL,"Lost blues return to the level")
	var locations := {}
	for item in s.loot:
		check(item.p.distance_to(Rush.START)>=5. and not s.world.solid(item.p) and not s.world.wet(item.p),"Safe recovery site away from ship")
		locations[item.p] = true
	check(locations.size()==Expedition.GOAL,"One recovery site per diamond")
	for i in Expedition.GOAL:
		if s.loot.is_empty():
			break
		s.pos = s.loot.back().p
		s.update_loot(1./60.)
	check(s.blue_available==Expedition.GOAL and s.loot.is_empty(),"Lost blues can be collected again")
	s.pos = Rush.START
	s.blue_available = Expedition.GOAL-1
	check(s.dock() and not s.expedition_returned,"99 blue diamonds do not recharge the ship")
	s.blue_available = Expedition.GOAL
	check(s.dock() and s.expedition_returned,"Returning with the quota recharges the ship")
	print("EXPEDITION: ","FAIL" if failures else "PASS")
	quit(1 if failures else 0)
