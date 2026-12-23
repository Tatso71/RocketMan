extends GdUnitTestSuite

const Rush = preload("res://arcade/rush.gd")
const Cast = preload("res://arcade/cast/actors.gd")

func test_free_arm_swings_behind_the_torso_in_both_directions() -> void:
	var hero = Cast.new().make("hero")
	add_child(hero)
	hero.scale = Vector3.ONE*Rush.HERO_SCALE
	var nearest := -INF
	var front := INF
	for side in [-1.,1.]:
		hero.swimming = true
		hero.pose(0.,Vector2.ZERO,side,false,false,Vector2.RIGHT*side,0.,0.,0.)
		hero.swimming = false
		for i in 32:
			hero.position.x += side*6.8/60.
			hero.pose((i+1)/60.,Vector2.RIGHT*side*6.8,side,i<30,false,Vector2.RIGHT*side,0.,0.,0.)
			for part in hero.hand.find_children("*","MeshInstance3D",true,false):
				var bounds: AABB = part.global_transform * part.get_aabb()
				nearest = maxf(nearest,bounds.end.z-hero.body.global_position.z)
			front = minf(front,hero.shoulder.global_position.z-hero.head.global_position.z)
	hero.free()
	assert_float(nearest).is_less(0.)
	assert_float(front).is_greater(0.)

func test_every_support_phase_locks_a_real_sole_to_the_ground() -> void:
	var hero = Cast.new().make("hero")
	add_child(hero)
	hero.scale = Vector3.ONE*Rush.HERO_SCALE
	var run := Rush.new()
	run.enemies.clear()
	run.pos = Vector2(-4.,Rush.HALF.y)
	var previous: Array[Vector3] = []
	var contacts := [0,0]
	var slip := 0.
	var lowest := INF
	var highest := -INF
	var floor_error := 0.
	var max_reach := 0.
	for frame in 226:
		var move := Vector2.ZERO
		if frame>=3 and frame<94:
			move = Vector2.RIGHT
		elif frame>=94 and frame<183:
			move = Vector2.LEFT
		var aim := Vector2.RIGHT if frame>=130 and frame<155 else Vector2.ZERO
		run.tick(1./60,move,aim,false,false,aim!=Vector2.ZERO,false,false)
		hero.position = Vector3(run.pos.x,run.pos.y,0.)
		hero.pose(run.time,run.vel,run.facing,run.grounded,false,run.aim,run.charge,run.squash,0.)
		if frame>=20 and frame<90:
			lowest = minf(lowest,hero.head.global_position.y)
			highest = maxf(highest,hero.head.global_position.y)
		for i in 2:
			var shoe: Node3D = hero.soles[i]
			var sole := shoe.global_position
			var edge := shoe.global_basis.x*.209
			max_reach = maxf(max_reach,absf(sole.x-run.pos.x))
			floor_error = maxf(floor_error,absf(edge.y)-sole.y)
			if not frame:
				previous.append(sole)
			elif absf(sole.y)<.0002 and absf(previous[i].y)<.0002:
				slip = maxf(slip,absf(sole.x-previous[i].x))
				if absf(run.vel.x)>2.:
					contacts[i] += 1
			previous[i] = sole
	hero.free()
	assert_float(slip).is_less(.0001)
	assert_float(floor_error).is_less(.0002)
	assert_int(contacts[0]).is_greater(20)
	assert_int(contacts[1]).is_greater(20)
	# Shorter vertical travel must still be visible without restoring the old bounce.
	assert_float(highest-lowest).is_between(.12,.145)
	assert_float(max_reach).is_less(.31)
	for sole in previous:
		assert_float(absf(sole.y)).is_less(.0002)

func test_footprints_match_at_the_same_distance_across_render_rates() -> void:
	var a = Cast.Puppet.Stride.new()
	var b = Cast.Puppet.Stride.new()
	for i in 91:
		var t := i/60.
		a.advance(t,t*6.8,1.,.75,6.8)
		if i%2==0:
			b.advance(t,t*6.8,1.,.75,6.8)
			for leg in 2:
				assert_vector(a.feet[leg]).is_equal(b.feet[leg])
