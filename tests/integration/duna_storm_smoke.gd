extends SceneTree

const Rush = preload("res://arcade/rush.gd")
const Mine = preload("res://arcade/duna_mine.gd")
const Storm = Rush.Sandstorm
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failed = true

func advance(s: Rush, frames: int, move := Vector2.ZERO) -> void:
	for i in frames:
		s.tick(.01,move,Vector2.RIGHT,false,false,false,false,false)

func _initialize() -> void:
	var s := Rush.new("Duna")
	# Isolate traversal from damage and forced movement over the full circuit.
	s.hazards.clear()
	s.enemies.clear()
	for shaft in Mine.SHAFTS:
		s.time = 0.
		s.pos = Vector2(shaft.position.x+.5,shaft.end.y+Rush.HALF.y)
		s.vel = Vector2.ZERO
		check(s.at_ladder_top(),"Missing ladder at %s"%shaft)
		advance(s,maxi(200,shaft.size.y*40),Vector2(0,-1))
		check(absf(s.pos.y-Rush.HALF.y-shaft.position.y)<.002,"Descent %s"%shaft)
		advance(s,maxi(200,shaft.size.y*40),Vector2(0,1))
		check(absf(s.pos.y-Rush.HALF.y-shaft.end.y)<.002,"Ascent %s"%shaft)
	for x in range(3,13):
		for y in [-9,-6]:
			if x==8 and y==-9:
				continue
			for tool in Rush.Burrow.Tool.values():
				check(s.world.required_hits(Vector2i(x,y),tool,3)==0,"Breakable corridor")
	for feet in [Vector2(12.,-8.),Vector2(8.5,-8.7),Vector2(8.5,-9.4),Vector2(11.5,-13.),Vector2(10.6,-13.),Vector2(10.1,-13.),Vector2(14.5,-8.),Vector2(-1.5,0.)]:
		s = Rush.new("Duna")
		s.pos = feet+Vector2(0.,Rush.HALF.y)
		s.time = Storm.WARNING
		s.climbing = feet.x==8.5
		var initial := s.hearts
		advance(s,199)
		check(s.hearts==initial,"Damage during warning")
		advance(s,301)
		if feet.y==-13. and feet.x>10.5:
			check(s.pos.x<feet.x and initial-s.hearts==Storm.DAMAGE,"Column %s"%feet)
		elif feet.x==12. or is_equal_approx(feet.y,-8.7):
			check(s.pos.x<3. and initial-s.hearts==Storm.DAMAGE,"Return to entrance %s"%feet)
		else:
			check(s.hearts==initial and absf(s.pos.x-feet.x)<.01,"Shelter %s"%feet)
	for carried in [0,1,6]:
		s = Rush.new("Duna")
		s.loot.clear()
		s.time = 12.
		s.pos = Vector2(10.2,-8.+Rush.HALF.y)
		s.gem_counts.blue = 30+carried
		s.blue_available = 30+carried
		s.pending_gems.blue = carried+1
		s.pending_spent = 1
		s.pending_gems.green = 2
		s.gems = 30+carried
		s.diamond_balance = 30+carried
		advance(s,1)
		var lost := s.loot.size()
		check(lost>=mini(1,carried) and lost<=mini(3,carried),"Spill size")
		advance(s,180)
		check(s.sandstorm.roll_progress(s.time)==1.,"Tumble ends")
		check(s.loot.size()==lost and s.blue_available==30+carried-lost,"One spill per storm")
		check(s.pending_gems.green==2 and s.pending_gems.blue==carried+1-lost,"Only carried blues")
		for gem in s.loot.duplicate():
			s.pos = gem.p
			s.update_loot(.01)
		check(s.loot.is_empty() and s.blue_available==30+carried and s.diamond_balance==30+carried,"Recovered blues")
	print("Duna storm: ","FAIL" if failed else "OK")
	quit(int(failed))
