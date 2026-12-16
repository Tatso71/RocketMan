extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Spider = Rush.Spider
const DT := 1./60.

func room() -> Rush:
	var s := Rush.new("Ocra",7,8)
	s.enemies.clear()
	s.loot.clear()
	s.pos = Vector2(8.,Rush.HALF.y)
	var parent := s.spawn_blob("egg",Vector2(11.,2.5))
	parent.gem = "gold"
	s.destroy(parent)
	return s

func advance(s: Rush, frames: int) -> void:
	for i in frames:
		s.invulnerable = maxf(0.,s.invulnerable-DT)
		s.update_enemies(DT)

func test_egg_falls_then_hatches_once_and_keeps_the_family_slot() -> void:
	var s := room()
	var e := s.enemies[0]
	s.destroy(e)
	advance(s,7)
	assert_str(e.stage).is_equal("egg")
	assert_float(e.p.y).is_between(2.6,2.72)
	assert_float(e.p.x).is_less(11.)
	assert_int(s.loot.size()).is_equal(1)
	advance(s,35)
	assert_str(e.stage).is_equal("crawl")
	assert_float(e.p.y).is_equal_approx(.22,.001)
	assert_int(s.popped).is_zero()
	assert_float(e.fissure.cooldown).is_less(0.)
	advance(s,35)
	s.destroy(e)
	assert_int(s.popped).is_equal(1)
	assert_int(s.loot.size()).is_equal(1)
	assert_float(e.fissure.cooldown).is_between(12.,16.)
	assert_int(s.events.filter(func(a): return a.kind=="hatch").size()).is_equal(1)

func test_bite_rebounds_waits_and_attacks_again() -> void:
	var s := room()
	advance(s,75)
	assert_float(s.hearts).is_equal(3.)
	advance(s,40)
	assert_float(s.hearts).is_equal(2.75)
	advance(s,40)
	assert_float(s.pos.distance_to(s.enemies[0].p)).is_greater(2.5)
	assert_float(s.hearts).is_equal(2.75)
	advance(s,120)
	assert_float(s.hearts).is_equal(2.5)

func test_spider_turns_onto_walls_ceiling_and_falls_when_support_is_dug() -> void:
	var s := room()
	var e := s.enemies[0]
	advance(s,45)
	e.dir = 1.
	for y in 4:
		s.world.cells[Vector2i(12,y)] = s.world.DIRT
	for x in range(8,12):
		s.world.cells[Vector2i(x,4)] = s.world.DIRT
	var normals := {}
	for i in 75:
		Spider.crawl(e,s.world,.08)
		normals[e.normal] = true
		assert_bool(s.world.blocked(e.p,Spider.HALF)).is_false()
	assert_bool(normals.has_all([Spider.UP,Vector2.LEFT,-Spider.UP])).is_true()
	for x in range(8,12):
		s.world.cells.erase(Vector2i(x,4))
	advance(s,8)
	assert_float(e.p.y).is_less(3.7)

func test_low_ceiling_stops_the_arc_without_hatching() -> void:
	var s := room()
	var e := s.enemies[0]
	e.p = Vector2(11.5,2.76)
	s.world.cells[Vector2i(11,3)] = s.world.DIRT
	advance(s,5)
	assert_str(e.stage).is_equal("egg")
	assert_float(e.p.y).is_less(2.78)
	assert_float(e.v.y).is_less(0.)
	advance(s,35)
	assert_str(e.stage).is_equal("crawl")

func test_spider_wraps_around_an_isolated_block() -> void:
	var s := room()
	var e := s.enemies[0]
	advance(s,45)
	s.world.cells[Vector2i(11,2)] = s.world.DIRT
	e.p = Vector2(11.5,3.22)
	e.dir = 1.
	var normals := {}
	for i in 80:
		Spider.crawl(e,s.world,.08)
		normals[e.normal] = true
		assert_bool(s.world.blocked(e.p,Spider.HALF)).is_false()
	assert_bool(normals.has_all([Spider.UP,Vector2.RIGHT,-Spider.UP,Vector2.LEFT])).is_true()
	assert_bool(normals.has(Vector2.ZERO)).is_false()

# One metre of rock separates Pepe from a tunnel with a shaft at either end.
func tunnel() -> Rush:
	var s := room()
	advance(s,45)
	for x in range(3,19):
		for y in range(-4,0):
			s.world.cells[Vector2i(x,y)] = s.world.DIRT
			if y<-1 and x>3 and x<18:
				s.world.cells.erase(Vector2i(x,y))
	s.pos = Vector2(11.5,-3.+Rush.HALF.y)
	var e := s.enemies[0]
	e.p = Vector2(11.5,Spider.HALF.y)
	e.grace = 0.
	return s

func test_pepe_takes_the_shorter_shaft_on_either_side_then_bites() -> void:
	for side in [-1,1]:
		var s := tunnel()
		var e := s.enemies[0]
		e.dir = -side
		s.world.cells.erase(Vector2i(11+side*3,-1))
		s.world.cells.erase(Vector2i(11-side*5,-1))
		var reached_shaft := false
		var warned := false
		for i in 180:
			advance(s,1)
			assert_bool(s.world.blocked(e.p,Spider.HALF)).is_false()
			if not reached_shaft:
				assert_float((e.p.x-s.pos.x)*side).is_greater(-.01)
				reached_shaft = e.p.y<0.
			if e.charge>0.:
				warned = true
				assert_bool(s.world.clear_path(e.p,s.pos)).is_true()
			if s.hearts<3.:
				break
		assert_bool(reached_shaft).is_true()
		assert_bool(warned).is_true()
		assert_float(s.hearts).is_equal(2.75)

func test_pepe_waits_at_a_sealed_tunnel_then_finds_a_new_opening() -> void:
	var s := tunnel()
	var e := s.enemies[0]
	var start: Vector2 = e.p
	advance(s,90)
	assert_vector(e.p).is_equal(start)
	assert_float(e.stride).is_zero()
	s.world.cells.erase(Vector2i(15,-1))
	advance(s,180)
	assert_float(s.hearts).is_equal(2.75)
