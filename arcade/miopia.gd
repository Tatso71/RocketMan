extends RefCounted
## The editor and simulation rebuild identical wall roots from the planted cell.
const NAME := "Miopia Blu"
const WARNING := .76
const GAS_TIME := 1.65
const MIST_TIME := GAS_TIME+1.35
const REARM_WAVE := 1.05
const BOUNCE := .34
const LIVE_AT := .32 # fraction of bounce when a pearl reaches full size
const RECOVERY := 3.2
const FOG := 5.
const RANGE := 3.65
const SIZE := 1.65
const BEAD_RADIUS := .095
const STEPS := 42
const RAYS := 96
var center: Vector2
var roots: Array[PackedVector2Array] = []
var beads: Array[PackedInt32Array] = []
var bead_offsets := PackedInt32Array()
var bounce := PackedFloat32Array()
var wave_time := -1.
var branches: Array[PackedVector2Array] = []
var age := -1.
var touched_mask := 0
var closed_mask := 0
var source := -1
var contact := 0.
var spent := false
var limits := PackedFloat32Array()
var outline := PackedFloat32Array()
var next_pop := 0.

func _init(at: Vector2) -> void:
	center = at
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(at.floor()))
	var phase := rng.randf_range(0.,TAU)
	# The renderer and the hit test sample the same irregular front.
	for i in RAYS:
		var a := TAU*i/RAYS
		var lobes := .14*sin(5.*a+.4*sin(3.*a+phase))+.086*sin(8.*a+phase)+.055*cos(13.*a-phase)
		outline.append(clampf(.82+lobes,.55,1.))
	var count := rng.randi_range(4,5)
	for i in count:
		var angle := phase + TAU*i/count + rng.randf_range(-.29,.29)
		var axis := Vector2.from_angle(angle)
		var length := rng.randf_range(2.35,3.55)
		var points := _curve(at,axis,length,STEPS,rng)
		roots.append(points)
		var nodes := PackedInt32Array()
		var k := rng.randi_range(12,16)
		while k<STEPS-1:
			nodes.append(k)
			k += rng.randi_range(6,11)
		bead_offsets.append(bounce.size())
		for node in nodes:
			bounce.append(1.)
		beads.append(nodes)
		for j in 3:
			var start := points[rng.randi_range(6+j*10,13+j*10)]
			var dir := axis.rotated(rng.randf_range(.52,1.35)*(-1 if j%2 else 1))
			var twig := _curve(start,dir,rng.randf_range(.6,1.31),16,rng)
			branches.append(twig)
			branches.append(_curve(twig[8],dir.rotated(-.92),.48,9,rng))

func _curve(at: Vector2, axis: Vector2, length: float, steps: int, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var phase := rng.randf_range(0.,TAU)
	var bend := rng.randf_range(-.24,.24)
	for j in steps+1:
		var u := float(j)/steps
		var sway := .064*sin(u*8.+phase)+.022*sin(u*17.-phase)+bend*u
		pts.append(at+length*(axis*u+axis.orthogonal()*sway*smoothstep(0.,.26,u)))
	return pts

func radius() -> float:
	return RANGE*(1.-pow(1.-clampf((age-WARNING)/.64,0.,1.),2.))

func reach_at(direction: Vector2) -> float:
	var ray := fposmod(direction.angle()/TAU,1.)*RAYS
	var i := floori(ray)%RAYS
	return radius()*lerpf(outline[i],outline[(i+1)%RAYS],ray-floorf(ray))

func _trace(world) -> void:
	limits.resize(RAYS)
	for i in RAYS:
		limits[i] = world.reach(center,Vector2.from_angle(TAU*i/RAYS),RANGE)

func exposed(world, point: Vector2) -> bool:
	# Rock relief extends beyond the logical grid, especially at ledge corners.
	for offset in [Vector2(-.12,-.12),Vector2(.12,-.12),Vector2(-.12,.12),Vector2(.12,.12)]:
		if world.solid(point+offset):
			return false
	return true

static func radial_phase(j: int) -> float:
	return inverse_lerp(12.,float(STEPS),float(j))

func _touching_bead(s, dt := 0.) -> Vector2i:
	var waking := wave_time>=0. and age<0.
	if waking:
		wave_time += dt
	var pending := false
	var first := Vector2i(-1,-1)
	var contacts := 0
	if not waking and (center.distance_squared_to(s.pos)>25. or s.world.solid(center)):
		return Vector2i(-1,-1)
	# Rounded suit silhouette. The stem itself is harmless.
	var half_size: Vector2 = s.HALF-Vector2(.035,.025)
	var corner := .14
	var inner := half_size-Vector2.ONE*corner
	for i in roots.size():
		for k in beads[i].size():
			var j := beads[i][k]
			var point := roots[i][j]
			var d: Vector2 = (point-s.pos).abs()-inner
			var touching: bool = d.max(Vector2.ZERO).length_squared()<=pow(corner+BEAD_RADIUS,2) and exposed(s.world,point) and s.world.clear_path(s.pos,point)
			if waking:
				var id := bead_offsets[i]+k
				var delay := REARM_WAVE*radial_phase(j)
				# A pearl underneath Elio must wait for him to leave before lighting.
				if touching and bounce[id]<LIVE_AT:
					bounce[id] = 0.
					pending = true
					continue
				if wave_time>=delay:
					var was_dark := bounce[id]<LIVE_AT
					bounce[id] = minf(1.,bounce[id]+dt/BOUNCE)
					# Simultaneous flowers share one pop to avoid stacking loud transients.
					if was_dark and bounce[id]>=LIVE_AT and wave_time>=next_pop and exposed(s.world,point):
						s.emit("miopia_bloom",point)
						next_pop = wave_time+.06
				pending = pending or bounce[id]<1.
			if touching:
				if age>=0.:
					return Vector2i(i,j)
				contacts |= 1 << (bead_offsets[i]+k)
				if first.x<0:
					first = Vector2i(i,j)
	if contacts:
		touched_mask = contacts
		# A second hit during the wave must not reopen flowers still waiting.
		for id in bounce.size():
			if bounce[id]>=LIVE_AT:
				closed_mask &= ~(1 << id)
		closed_mask |= contacts
		return first
	if waking and not pending:
		wave_time = -1.
	return Vector2i(-1,-1)

func step(s, dt: float) -> void:
	if age<0.:
		var hit := _touching_bead(s,dt)
		if hit.x>=0:
			source = hit.x
			contact = float(hit.y)/STEPS
			age = 0.
			wave_time = -1.
			spent = false
			s.emit("miopia_touch",roots[source][hit.y])
			s.album.record("miopia",s.world.planet)
		return
	var previous := age
	age += dt
	if previous<WARNING and age>=WARNING:
		s.emit("miopia_spit",center)
	if age>=WARNING+GAS_TIME+RECOVERY:
		# Stay dark while the suit overlaps any sensor. Require a fresh contact.
		if _touching_bead(s).x<0:
			age = -1.
			wave_time = 0.
			next_pop = 0.
			bounce.fill(0.)
			limits.clear()
	elif age>=WARNING and age<WARNING+GAS_TIME:
		if limits.is_empty() or not s.changed.is_empty():
			_trace(s.world)
		if spent or s.hearts<=0. or s.invulnerable>0. or s.world.solid(center):
			return
		var point := center.clamp(s.pos-s.HALF,s.pos+s.HALF)
		if center.distance_to(point)<reach_at(point-center) and s.world.clear_path(center,point):
			spent = true
			s.lose_hearts(.25,NAME)
			s.add_miopia()
