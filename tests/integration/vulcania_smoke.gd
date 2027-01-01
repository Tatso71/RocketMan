extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Mine = preload("res://arcade/vulcania_mine.gd")

func _initialize() -> void:
	_test_lava_pool()
	_test_paths()
	_test_wave()
	_test_local_flame()
	var s := Rush.new("Vulcania",1,2)
	var w = s.world
	assert(w.ladders.size()==20)
	for x in range(-4,17):
		assert(not w.blocked(Vector2(x+.5,-5.+s.HALF.y+.01),s.HALF))
		assert(not w.blocked(Vector2(x+.5,-10.+s.HALF.y+.01),s.HALF))
	for plate: Vector4 in Mine.PLATES:
		s.pos = Vector2(plate.x+.5,plate.y+s.HALF.y)
		s.time = Mine.HOT-plate.w-.2
		s.invulnerable = 0.
		var hp := s.hearts
		Mine.contact(s)
		assert(s.hearts==hp)
		s.time += .3
		s.pos.y += .4
		Mine.contact(s)
		assert(s.hearts==hp)
		s.pos.y -= .4
		Mine.contact(s)
		assert(s.hearts==hp-.5)
	s = Rush.new("Vulcania",1,2)
	# Isolate lava contact from the gallery Bombardino, in range of the safe ledge.
	for h in s.hazards:
		if h.bomber:
			h.gone = true
	s.pos = Vector2(10.5,-5.+s.HALF.y+.01)
	var flow := false
	for i in 420:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		flow = flow or s.hazards[0].stream_bottom>=3.99
	assert(flow and s.hearts==s.MAX_HEARTS)
	s.pos.x = 12.5
	for i in 420:
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		if s.ended:
			break
	assert(s.hearts==0.)
	print("Vulcania OK")
	quit()

func _test_wave() -> void:
	var s := Rush.new("Vulcania",1,2)
	var w = s.world
	assert(Mine.tremor(4.2)==0. and Mine.tremor(20.2)==1. and Mine.tremor(50.2)==1.)
	assert(not Mine.wave_floor(w,Vector2i(1,-5)))
	assert(not Mine.wave_floor(w,Vector2i(-7,0)))
	for cycle in 5:
		assert(Mine.refuge(w,Vector2i(4,-5),cycle)!=Mine.refuge(w,Vector2i(5,-5),cycle))
	# Upper floor, first wave. A refuge becomes hot on the next pass.
	s.pos = Vector2(.5,s.HALF.y)
	s.time = Mine.warmup(s.world.event_interval)+Mine.IGNITION+.1
	Mine.contact(s)
	assert(s.hearts==s.MAX_HEARTS)
	s.time += Mine.WAVE_PERIOD
	Mine.contact(s)
	assert(s.hearts==s.MAX_HEARTS-.5)
	w.cells.erase(Vector2i(22,-1))
	assert(not Mine.wave_floor(w,Vector2i(22,0)))
	assert(Mine.wave_floor(w,Vector2i(22,-1)))
	# Depth never advances the damage window. Even at -10 m, warning is safe.
	s = Rush.new("Vulcania",1,2)
	for x in range(-4,0):
		var top := Vector2i(x,-10)
		if Mine.refuge(s.world,top,0):
			continue
		s.pos = Vector2(x+.5,-10.+s.HALF.y)
		s.time = Mine.warmup(s.world.event_interval)+Mine.IGNITION-.1
		Mine.contact(s)
		assert(s.hearts==s.MAX_HEARTS)
		s.time += .2
		Mine.contact(s)
		break
	assert(s.hearts==s.MAX_HEARTS-.5)
	# Crossing the ladder is harmless. Taking hold or waiting on it is not.
	for attached in [true,false]:
		s = Rush.new("Vulcania",1,2)
		s.pos = Vector2(-1.5,-4.)
		s.time = Mine.warmup(s.world.event_interval)+Mine.IGNITION+.1
		s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
		assert(s.hearts==s.MAX_HEARTS)
		s.climbing = attached
		s.tick(1./60.,Vector2.ZERO if attached else Vector2.UP,Vector2.RIGHT,false,false,false,false,false)
		assert(s.hearts==s.MAX_HEARTS-.5 and not s.climbing and s.vel.y>0. and s.grip_lock>0.)
		s.tick(1./60.,Vector2.UP,Vector2.RIGHT,false,false,false,false,false)
		assert(not s.climbing and s.hearts==s.MAX_HEARTS-.5)

func _test_paths() -> void:
	const Paths = preload("res://arcade/vista/heat_paths.gd")
	var s := Rush.new("Vulcania",1,2)
	var terrain := preload("res://arcade/rock/terrain.gd").new()
	terrain.setup(s.world.cells,"Vulcania")
	var window := Rect2i(-12,-14,32,20)
	var image := Image.create_empty(32,20,false,Image.FORMAT_RGBAF)
	for cycle in 5:
		var paths := Paths.new()
		var mesh := paths.build(s.world,window,cycle,terrain.thermal_seams,Vector2(4.5,-4.35),image)
		assert(mesh!=null and not paths.selected.is_empty())
		var tongues := 0
		var longest := 0.
		for i in range(0,paths.coords.size(),6):
			var span: float = paths.timing[i].y
			assert(is_equal_approx(paths.coords[i+1].x-paths.coords[i].x,span+.13))
			assert(is_equal_approx(paths.vertices[i+1].distance_to(paths.vertices[i]),span+.13))
			if paths.style[i].a<.5:
				tongues += 1
				longest = maxf(longest,span)
				assert(span<=.571 and paths.style[i].b==1.)
		assert(tongues>0 and longest>.36)
		for edge in paths.selected:
			var pair: Array = paths.owners[edge]
			assert(pair.size()==2 and pair[0]!=pair[1])
			for rock in pair:
				assert(s.world.cells.has(rock))
				if s.world.cells[rock]==s.world.CORE:
					continue
				var pts: PackedVector3Array = terrain.thermal_seams[rock]
				var shared := false
				for corner in 8:
					var a := pts[corner]
					var b := pts[(corner+1)%8]
					if edge==Vector4(a.x,a.y,b.x,b.y) or edge==Vector4(b.x,b.y,a.x,a.y):
						shared = true
						break
				assert(shared)
		for y in range(window.position.y,window.end.y):
			for x in range(window.position.x,window.end.x):
				var top := Vector2i(x,y)
				var node := image.get_pixelv(top-window.position)
				if Mine.wave_floor(s.world,top):
					assert((node.b<0.)==Mine.refuge(s.world,top,cycle))
				if node.b>=0.:
					assert(node.b+.7<Mine.IGNITION-Mine.WARNING)
					assert(Mine.cooling_start(node.b)+Mine.COOLING<Mine.WAVE_PERIOD+2.)
	assert(Mine.cooling_start(.2)<Mine.cooling_start(1.7))
	assert(Mine.visual_phase(12.1,12.)>Mine.visual_phase(11.9,12.))
	var dug := Vector2i(4,-6)
	assert(terrain.thermal_seams.has(dug))
	s.world.cells.erase(dug)
	terrain.refresh([dug])
	assert(not terrain.thermal_seams.has(dug))
	var rebuilt := Paths.new()
	rebuilt.build(s.world,window,0,terrain.thermal_seams,Vector2(4.5,-4.35),image)
	assert(not rebuilt.cells.has(dug))
	assert(image.get_pixelv(dug+Vector2i(0,1)-window.position).b<0.)
	terrain.free()

func _test_local_flame() -> void:
	var s := Rush.new("Vulcania",1,2)
	var early := Vector2i(2,0)
	var late := Vector2i(3,0)
	s.heat_cycle = 0
	s.heat_arrivals[early] = .12
	s.heat_arrivals[late] = 1.8
	for phase in [Mine.IGNITION+.3,Mine.END+.3]:
		for cell in [early,late]:
			s.pos = Vector2(cell.x+.5,s.HALF.y)
			s.time = Mine.warmup(s.world.event_interval)+phase
			s.invulnerable = 0.
			var hp := s.hearts
			Mine.contact(s)
			var dangerous: bool = (cell==early)==(phase<Mine.END)
			assert(s.hearts==hp-(.5 if dangerous else 0.))

func _test_lava_pool() -> void:
	const Design = preload("res://arcade/editor/map_design.gd")
	const Catalog = Rush.Burrow.Liquid.Catalog
	var s := Rush.new("Vulcania",1,2,false,false,false,{})
	var w := s.world
	var liquid := w.liquid
	var top := Vector2i(-16,-4)
	assert(liquid.kinds[top]==Catalog.LAVA)
	var edited := Rush.Burrow.new(8209,"Vulcania")
	edited.liquid.set_cell(top,Catalog.LAVA,.5)
	var base := Rush.Burrow.new(8209,"Vulcania")
	var patch := Design.build_patch(base,edited)
	Design.apply(base,patch)
	assert(base.liquid.kinds[top]==Catalog.LAVA and base.liquid.water[top]==.5)
	liquid.step(1./60.)
	assert(not liquid.active())
	var wall := Vector2i(-14,-5)
	assert(w.carve(Vector2(wall)+Vector2(.5,.5),.1).has(wall))
	liquid.step(1./60.)
	assert(liquid.water[wall]>0. and liquid.water[wall]<liquid.SPILL_RATE/60.)
	for i in 300:
		liquid.step(1./60.)
		if i<100:
			assert(absf(liquid.water[Vector2i(-18,-4)]-liquid.water[Vector2i(-15,-4)])<.05)
		if i>15:
			assert(liquid.water.get(Vector2i(-13,-5),0.)>=liquid.LAVA_MIN)
		if i==60:
			assert(liquid.touches_lava(Vector2(-12.9,-5.45),Vector2(.025,.025)))
			assert(not liquid.touches_lava(Vector2(-12.08,-5.45),Vector2(.025,.025)))
	assert(liquid.kinds[Vector2i(-11,-7)]==Catalog.LAVA)
	var volume := 0.
	for amount: float in liquid.water.values():
		volume += amount
	assert(is_equal_approx(volume,7.2))
	for i in 900:
		liquid.step(1./60.)
	assert(not liquid.active())
	assert(not liquid.touches_lava(Vector2(-15.5,-4.5),Vector2(.25,.5)))
	assert(not liquid.water.has(Vector2i(-5,-5)))
	assert(not liquid.water.has(Vector2i(-8,-10)))
	var surface := -7.
	for y in range(-7,-4):
		surface += liquid.water.get(Vector2i(-11,y),0.)
	s.pos = Vector2(-10.5,surface+s.HALF.y+.1)
	s.update_immersion()
	assert(s.hearts==s.MAX_HEARTS)
	s.pos.y -= .2
	s.tick(1./60.,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)
	assert(s.ended and s.hearts==0. and not s.swimming and s.death_cause=="Hai toccato la lava")
