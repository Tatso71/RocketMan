extends SceneTree
## Central route unarmed. On either outer route the swarm can now follow
## down the ladders. Defend with the starting ray after the first bite.
## No flight, excavation, healing or clock manipulation.
const Rush = preload("res://arcade/rush.gd")
const Mine = Rush.Burrow.Mine
const DT := 1./60.
const DEPTHS := [4,8,12,16,20,24,28,32,36,40,43,47]
const WEST := [-2,-7,-15,-23,-34,-31,-21,-12,-16,-26,-4,-1]
const EAST := [-2,2,11,18,16,26,36,32,18,1,-4,-1]
const CENTRAL := [-2,-7,-15,-12,-5,0,4,8,6,1,-4,-1]
var s: Rush
var bites := 0

func step(move := Vector2.ZERO) -> void:
	s.events.clear()
	var aim := Vector2.ZERO
	if bites>0 and s.pulse_wait<=DT:
		for h in s.hazards:
			if not h.swarm or h.swarm.mode!=h.swarm.Mode.HUNT:
				continue
			for b in h.swarm.bats:
				if not b.dead and b.p.distance_to(s.pos)<Rush.ARC_RANGE and s.world.clear_path(s.pos,b.p):
					aim = b.p-s.pos
					break
	s.tick(DT,move,aim,false,false,aim.length()>.1,false,false)
	for e in s.events:
		if e.kind=="bat_bite":
			bites += 1

# Wait outside a telegraphed beam if we cannot clear it before firing.
func blocked_by_welder(goal: float) -> bool:
	var direction := signf(goal-s.pos.x)
	for hazard in s.hazards:
		var w := hazard.welder
		if not w or w.age<0.:
			continue
		for i in w.starts.size():
			var d := (w.ends[i].x-s.pos.x)*direction
			if d<Rush.HALF.x+w.width*.5 or d>absf(goal-s.pos.x)+.45 or absf(w.ends[i].y-s.pos.y)>.9:
				continue
			if w.charge-w.age<(d+1.)/6.8 and w.charge+w.SHOT-w.age>(d-1.)/6.8:
				return true
	return false

func walk_to(x: float) -> void:
	for i in 420:
		var remaining := x-s.pos.x
		if absf(remaining)<.23 and absf(s.vel.x)<.001:
			return
		var braking := s.vel.x*s.vel.x/104.
		step(Vector2.ZERO if absf(remaining)<=braking+.08 or blocked_by_welder(x) else Vector2.RIGHT*signf(remaining))
	assert(false,"Failed to reach %s from %s" % [x,s.pos])

func traverse(route: Array, ascending: bool) -> void:
	for i in route.size():
		var index := route.size()-1-i if ascending else i
		var depth: int = DEPTHS[index]
		var foot := Vector2i(route[index],-depth)
		assert(foot in Mine.FEET)
		var rise := Mine.height(foot)
		walk_to(foot.x+.5)
		var top := depth-rise
		for j in 1200:
			if Rush.Storm.descent_window(s.time-top/Rush.Storm.SPEED,rise,Rush.CLIMB_SPEED)>=0.:
				break
			step()
		for j in ceili(rise/Rush.CLIMB_SPEED/DT)+2:
			step(Vector2.DOWN if ascending else Vector2.UP)
		var floor_y := -top if ascending else -depth
		assert(absf(s.pos.y-Rush.HALF.y-floor_y)<.01,"Wrong landing at %s, expected %s" % [s.pos,floor_y])
		assert(s.hearts==3.-bites*.25 and s.hearts>0. and not s.jetpack_available)
		# Step off before the next wave. The foot of a ladder is still live.
		if not ascending:
			var side := 1. if index==route.size()-1 or route[index+1]>foot.x else -1.
			walk_to(foot.x+.5+side)

func _initialize():
	for route in [WEST,EAST,CENTRAL]:
		bites = 0
		s = Rush.new("Fulmen",71,71,false,true)
		traverse(route,false)
		assert(s.sees_jetpack())
		traverse(route,true)
		walk_to(Rush.START.x)
		assert(s.at_ship() and not s.jetpack_available and s.hearts==3.-bites*.25)
		assert(bites==0 if route==CENTRAL else bites>0)
	print("Fulmen routes OK")
	quit()
