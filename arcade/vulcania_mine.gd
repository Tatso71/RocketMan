extends RefCounted

# Left edge, floor Y, width in metres, phase offset.
const LAPILLI := "Lapilli disgustosi"
const PLATES := [Vector4(1,-5,3,0),Vector4(6,-5,3,4),Vector4(8,-10,4,0),Vector4(0,-10,4,4)]
const PERIOD := 8.
const HOT := 5.
const COOL := 6.75

static func layout(site) -> void:
	site.room(-6,5,25,4)
	site.room(-13,7,4,5)
	site.room(-9,5,3,3)
	site.basin(-18,5,4,preload("res://arcade/liquid_catalog.gd").LAVA,1.8,"")
	site.room(-8,10,27,3)
	site.heart = Vector2(-6.5,-9.2)
	for x in [-4,0,2,3,7,10,14,17]:
		site.diamonds.append(Vector2(x+.5,-4.2))
	for x in [-5,-3,1,3,6,9,11,14,17]:
		site.diamonds.append(Vector2(x+.5,-9.2))
	site.colored_diamonds.append({"kind":"violet","p":Vector2(18.4,-9.2)})

static func build(world, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cells: Dictionary = world.cells
	for x in range(world.LEFT,world.RIGHT):
		for y in range(world.BOTTOM,0):
			var cell := Vector2i(x,y)
			if y==world.BOTTOM or x==world.LEFT or x==world.RIGHT-1:
				cells[cell] = world.CORE
			elif y==-1 and absi(x-floori(world.SHAFT))<=world.PAD_BLOCKS_PER_SIDE:
				cells[cell] = world.LANDING_PAD
			elif y < -1 and rng.randf()<.12:
				cells[cell] = world.GREEN if rng.randf()<.18 else world.CYAN
			else:
				cells[cell] = world.STONE if rng.randf()<.31 else world.DIRT
	for room: Rect2i in world.site.rooms:
		for x in range(room.position.x,room.end.x):
			for y in range(room.position.y,room.end.y):
				cells.erase(Vector2i(x,y))
	# One drillable wall separates the pocket from the western gallery.
	for y in [-5,-4]:
		cells[Vector2i(-14,y)] = world.DIRT
	for plate: Vector4 in PLATES:
		for x in range(int(plate.x),int(plate.x+plate.z)):
			world.thermal_plates[Vector2i(x,int(plate.y))] = int(plate.w)
			cells[Vector2i(x,int(plate.y)-1)] = world.CORE
	# Floating basalt divides the flight path while keeping the floor clear.
	for x in [4,5]:
		cells[Vector2i(x,-3)] = world.STONE
	for x in range(11,14):
		cells[Vector2i(x,-1)] = world.CORE
		cells[Vector2i(x,-6)] = world.CORE
	for shaft in [Vector3i(-2,-5,0),Vector3i(16,-10,0),Vector3i(-5,-10,-5)]:
		for y in range(shaft.y,shaft.z):
			var step := Vector2i(shaft.x,y)
			cells.erase(step)
			world.ladders[step] = true
	world.hazard_positions[LAPILLI] = [Vector2(5.,-4.4)]
	world.hazard_positions[world.Hazard.LAVA] = [Vector2(12.5,-1)]
	world.hazard_positions[world.Hazard.Jelly.NAME] = [Vector2(-5.5,-3.5)]
	world.hazard_positions[world.Hazard.Bomber.NAME] = [Vector2(-15.5,0),Vector2(9.5,-5)]
	world.hazard_positions[world.Hazard.Geode.NAME] = [Vector2(2.5,0)]
	const Flora = preload("res://arcade/duna_wetland.gd")
	for i in Flora.GEODES.size():
		var at := Vector2([-.45,.85,4.35,5.45,7.65,8.65,14.4,15.4,17.1][i],0.)
		world.wetland[at] = Flora.GEODES[i]
		world.plant_scales[at] = [.98,.58,.9,.72,.68,.87,.82,1.,.55][i]
	# Authored formations share the plant layer, including its eraser and scale.
	var variant := 0
	for row in [[0,-22,-15,-11,0,4,9,13,19,24,32],[-5,-4,-1,5,10,14,18],[-10,-7,-2,5,7,13,15,18]]:
		for x in row.slice(1):
			var base := Vector2(x+.5,row[0])
			if Flora.supported(world,Vector2i(base.floor()),Flora.CRYSTALS[variant]):
				world.wetland[base] = Flora.CRYSTALS[variant]
			variant = (variant+1)%Flora.CRYSTALS.size()
	for i in 12:
		world.marsh_grass[Vector2(-.8+.86*i,0)] = true


# Heights refer to the walking surface, one metre above the rock origin.
const WAVE_PERIOD := 30.
const QUAKE := 4.
const STEAM := 4.65
const WARNING := 5.55
const IGNITION := 8.25
const END := 9.95
const COOLING := 2.
const STAGGER := .78

# Leave a quiet approach, even when the editor changes the interval.
static func warmup(period: float) -> float:
	return clampf(period-12.,0.,16.)

static func wave_time(t: float, period: float) -> float:
	return maxf(0.,t-warmup(period))

# Let the last embers cross the end of the gameplay clock.
static func visual_phase(t: float, period := WAVE_PERIOD) -> float:
	return fposmod(wave_time(t,period)-2.,period)+2.

static func cooling_start(arrival: float) -> float:
	return END+STAGGER*arrival

static func tremor(t: float, period := WAVE_PERIOD) -> float:
	var a := fposmod(wave_time(t,period),period)-QUAKE
	return smoothstep(0.,.16,a)*(1.-smoothstep(.26,.9,a))

static func burning(phase: float,arrival := 0.) -> bool:
	var delay := STAGGER*arrival
	return phase>=IGNITION+delay and phase<END+delay

static func wave_floor(world,top: Vector2i) -> bool:
	var rock := top-Vector2i(0,1)
	if world.cells.has(top) or not world.cells.has(rock) or world.cells[rock]==world.LANDING_PAD:
		return false
	return not world.thermal_plates.has(top)

# Render adjacent cells in phase as a single seamless surface.
static func spans(world) -> Array[Vector4]:
	var result: Array[Vector4] = []
	var cells: Dictionary = world.thermal_plates
	for top: Vector2i in cells:
		var offset: int = cells[top]
		if cells.get(top+Vector2i.LEFT)==offset:
			continue
		var width := 1
		while cells.get(top+Vector2i.RIGHT*width)==offset:
			width += 1
		result.append(Vector4(top.x,top.y,width,offset))
	return result

static func refuge(world,top: Vector2i,cycle: int) -> bool:
	# Two cool metres out of five. Keep at least one refuge on short ledges
	# even if mining removes the rest of the original safe strip.
	var left := 0
	var right := 0
	while left<3 and wave_floor(world,top+Vector2i(-left-1,0)):
		left += 1
	while left+right<3 and wave_floor(world,top+Vector2i(right+1,0)):
		right += 1
	var length := left+right+1
	if length<4:
		return left==posmod(top.x-left+top.y+cycle,length)
	return posmod(top.x+top.y+cycle*2,5)<2

static func _launch(s,rung: Vector2i) -> void:
	var kick := 0.
	for side in [-1,1]:
		if s.world.blocked(s.pos+Vector2(side,0),s.HALF):
			continue
		kick = side*8.5
		var landing := Vector2i(rung.x+side,roundi(s.pos.y-s.HALF.y))
		if wave_floor(s.world,landing) and refuge(s.world,landing,floori(wave_time(s.time,s.world.event_interval)/s.world.event_interval)):
			break
	s.grip_lock = .48
	s.coyote = 0.
	s.buffer = 0.
	s._hurt(.5,Vector2(kick,8.5),"Scala incandescente")
	s.emit("jump",s.pos)

static func contact(s) -> void:
	if s.invulnerable>0. or s.hearts<=0.:
		return
	var feet: float = s.pos.y-s.HALF.y
	if s.climbing and not s.at_ladder_top():
		var rung := Vector2i(s.pos.floor())
		if not s.world.rung(rung):
			rung.y = floori(feet-.04)
		if s.world.rung(rung) and burning(fposmod(wave_time(s.time,s.world.event_interval),s.world.event_interval)):
			_launch(s,rung)
			return
	var top := Vector2i(floori(s.pos.x),roundi(feet))
	if absf(feet-top.y)>.045:
		return
	if wave_floor(s.world,top):
		var cycle := floori(wave_time(s.time,s.world.event_interval)/s.world.event_interval)
		var arrival: float = s.heat_arrivals.get(top,0.) if cycle==s.heat_cycle else 0.
		if burning(fposmod(wave_time(s.time,s.world.event_interval),s.world.event_interval),arrival) and not refuge(s.world,top,cycle):
			s._hurt(.5,Vector2.ZERO,"Pressione vulcanica")
		return
	if s.world.thermal_plates.has(top):
		var phase := fposmod(s.time+s.world.thermal_plates[top],PERIOD)
		if phase>=HOT and phase<COOL:
			s._hurt(.5,Vector2.ZERO,"Il basalto era rovente")
