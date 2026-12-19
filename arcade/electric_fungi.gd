extends RefCounted
## Positions are the conducting centres of caps anchored to the rear wall.
const CAVE_CAPS := [Vector2(25.2,-19.28),Vector2(26.42,-17.83),Vector2(28.9,-18.96)]
const VAULT_OFFSETS := [
	Vector2(1.13,1.63),Vector2(3.08,.81),Vector2(4.16,4.14),Vector2(5.93,2.52),
	Vector2(13.26,.68),Vector2(11.43,4.08),Vector2(9.96,2.26),Vector2(10.87,1.04),
	Vector2(15.06,1.63),Vector2(12.61,2.93)]
const VAULTS := {
	"Ocra":[],
	"Viridia":[Rect2i(-37,-45,16,5),Rect2i(17,-38,9,4),Rect2i(38,-23,6,3)],
	"Nox":[],
}
# Usable height in each column, including the two entrance tunnels.
const VAULT_PROFILE := {
	16:[2,3,3,4,5,5,5,4,3,3,4,5,5,5,5,5,3,2],
	9:[2,3,4,4,3,4,4,4,4,3,2],
	6:[2,3,3,3,3,3,3,2],
}
const SMALL_LAYOUT := [Vector2(1.05,.86),Vector2(2.56,2.24),Vector2(4.84,1.31)]
# Dry bridges above the flooded shafts, clear of the gas vents.
const OCRA_CAPS := [
	Vector2(33.07,-21.82),Vector2(35.58,-20.96),Vector2(38.45,-22.19),
	Vector2(-8.57,-34.85),Vector2(-5.41,-33.95),Vector2(-2.51,-34.98)]
const NOX_CAPS := [
	Vector2(-19.52,-25.34),Vector2(-17.7,-24.68),Vector2(-15.45,-25.17),
	Vector2(2.15,-30.23),Vector2(5.2,-29.68),Vector2(7.46,-30.34),
	Vector2(39.1,-13.21),Vector2(40.57,-12.67),Vector2(42.8,-13.14)]
const MEDIUM_LAYOUT := [Vector2(1.2,.86),Vector2(2.37,3.05),Vector2(4.35,1.45),
	Vector2(6.39,3.17),Vector2(7.46,.79)]
const YIELD_PER_CAP := 3
const RANGE := 4.5
const SEGMENTS := 16
const FLICKER := 22.
const PULSE := .48
const PULSES := 3
const ON := 3.
const REST := 3.
const INTERVAL := .35
# Neither existing gas is effective. The dedicated gas is still undecided.
const ANTIDOTE: Variant = null
enum Phase { IDLE, WARNING, ACTIVE, COOLING }
class Circuit:
	var phase := Phase.IDLE
	var age := 0.
	var edges: Array[Vector2i] = []

	func enter(next: Phase) -> void:
		phase = next
		age = 0.

var cooldown := 0.
var _shock_lock := 0.
var _flashes: Array[PackedByteArray] = []
var caps: Array[Vector2] = []
var alive: Array[bool] = []
var exposed: Array[bool] = []
var links: Array[Vector2i] = []
var candidates: Array[Vector2i] = []
var offsets: Dictionary[Vector2i,PackedFloat32Array] = {}
var _frames: Dictionary[Vector2i,int] = {}
var circuits: Array[Circuit] = []
var circuit_at: Array[Circuit] = []

static func positions(planet: String) -> Array[Vector2]:
	var points: Array[Vector2] = []
	if planet=="Viridia":
		points.assign(CAVE_CAPS)
	elif planet=="Ocra":
		points.assign(OCRA_CAPS)
	elif planet=="Nox":
		points.assign(NOX_CAPS)
	for room: Rect2i in VAULTS[planet]:
		var layout: Array = VAULT_OFFSETS
		if room.size.x==6:
			layout = SMALL_LAYOUT
		elif room.size.x==9:
			layout = MEDIUM_LAYOUT
		for offset: Vector2 in layout:
			points.append(Vector2(room.position)+offset)
	return points

func _init(points: Array) -> void:
	caps.assign(points)
	alive.resize(caps.size())
	alive.fill(true)
	exposed.resize(caps.size())
	circuit_at.resize(caps.size())
	for p in caps:
		_flashes.append(_flash_pattern(p))

# Independent, repeatable rhythms without touching the gameplay RNG.
func _flash_pattern(p: Vector2) -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p)
	var pattern := PackedByteArray()
	pattern.resize(ceili(ON*FLICKER))
	var frame := rng.randi_range(0,4)
	while frame<pattern.size():
		var length := rng.randi_range(1,3)
		for j in range(frame,mini(frame+length,pattern.size())):
			pattern[j] = 1
		frame += length+rng.randi_range(1,4)
	return pattern

func in_range(i: int, j: int) -> bool:
	return caps[i].distance_squared_to(caps[j])<=RANGE*RANGE

func nearby(pos: Vector2, live_only := false) -> bool:
	for i in caps.size():
		if exposed[i] and pos.distance_squared_to(caps[i])<=100. and (not live_only or discharging(i)):
			return true
	return false

# Capture the timing at release. The landing point determines reach and cover.
func live_targets() -> PackedInt32Array:
	var targets := PackedInt32Array()
	for i in caps.size():
		if alive[i] and exposed[i] and discharging(i):
			targets.append(i)
	return targets

func overload(world, p: Vector2, radius: float, targets: PackedInt32Array) -> Array[Vector2]:
	var popped: Array[Vector2] = []
	for i in targets:
		var point := caps[i]
		if alive[i] and p.distance_to(point)<=radius and not world.solid(point) and world.clear_path(p,point):
			alive[i] = false
			exposed[i] = false
			popped.append(point)
	return popped

func discharging(i: int) -> bool:
	return circuit_at[i]!=null and circuit_at[i].phase==Phase.ACTIVE

# Gate only the cap colour on bolt frames. The room light and live wires
# stay on throughout the discharge, even between the brief icy flashes.
func cap_brightness(i: int) -> float:
	if not discharging(i):
		return 0.
	var frame := floori(circuit_at[i].age*FLICKER)
	return 1. if _flashes[i][frame]!=0 else .76

func charge(i: int) -> float:
	var c := circuit_at[i]
	if discharging(i):
		return .8+.1*sin(c.age*TAU*1.6)
	if c and c.phase==Phase.WARNING:
		return pow(sin(PI*c.age/PULSE),2.)
	return 0.

# Rebuild only when a beam changes. Splitting a circuit preserves its clock.
# A new connection always goes through the warning before it can hurt.
func _reconnect(edges: Array[Vector2i]) -> void:
	var previous := circuit_at.duplicate()
	circuit_at.fill(null)
	circuits.clear()
	var pending := edges.duplicate()
	while not pending.is_empty():
		var c := Circuit.new()
		circuits.append(c)
		var start: int = pending.back().x
		circuit_at[start] = c
		var grew := true
		var added := false
		while grew:
			grew = false
			for i in range(pending.size()-1,-1,-1):
				var edge: Vector2i = pending[i]
				if circuit_at[edge.x]!=c and circuit_at[edge.y]!=c:
					continue
				circuit_at[edge.x] = c
				circuit_at[edge.y] = c
				c.edges.append(edge)
				added = added or not links.has(edge)
				pending.remove_at(i)
				grew = true
		if not added and previous[start]:
			c.phase = previous[start].phase
			c.age = previous[start].age
	links = edges

# Relative neighbourhood graph. Only remove a line if both shorter
# alternatives are visible. A bridge between chambers always survives.
func _redundant(edge: Vector2i) -> bool:
	var a := caps[edge.x]
	var b := caps[edge.y]
	var limit := a.distance_squared_to(b)
	for k in caps.size():
		if not exposed[k] or k==edge.x or k==edge.y:
			continue
		if maxf(a.distance_squared_to(caps[k]),b.distance_squared_to(caps[k]))>=limit:
			continue
		if candidates.has(Vector2i(mini(k,edge.x),maxi(k,edge.x))) and candidates.has(Vector2i(mini(k,edge.y),maxi(k,edge.y))):
			return true
	return false

# The shader interpolates the same transverse offsets as the damage check.
func _bolt(edge: Vector2i, frame: int, world) -> void:
	var a := caps[edge.x]
	var b := caps[edge.y]
	var normal := a.direction_to(b).orthogonal()
	var amplitude := minf(.39,a.distance_to(b)*.142)
	var samples := PackedFloat32Array()
	samples.resize(SEGMENTS+1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(edge.x,edge.y,frame))
	# Bias fine bends against the previous peak, without a regular sawtooth.
	var stride := SEGMENTS
	while stride>1:
		var half := stride>>1
		for i in range(half,SEGMENTS,stride):
			var bend := rng.randf_range(.53,1.)*amplitude
			var shift := (samples[i-half]+samples[i+half])*.5
			var side := 1. if rng.randf()<.5 else -1.
			if stride<=4 and rng.randf()<.68:
				side = -signf(samples[i-half]-samples[i+half]) if samples[i-half]!=samples[i+half] else side
			var taper := smoothstep(0.,3.,float(mini(i,SEGMENTS-i)))
			samples[i] = clampf((shift*.72+side*bend)*taper,-.43,.43)
		stride = half
		amplitude *= .79
	# Retreat towards the clear centre line when a bend meets rock.
	for attempt in 4:
		var prev := a
		var clear := true
		for i in range(1,SEGMENTS+1):
			var point := a.lerp(b,float(i)/SEGMENTS)+normal*samples[i]
			if not world.clear_path(prev,point):
				clear = false
				break
			prev = point
		if clear:
			break
		for i in samples.size():
			samples[i] *= .5 if attempt<3 else 0.
	offsets[edge] = samples
	_frames[edge] = frame

# Shared by the simulation and the level editor's connection preview.
func _refresh_links(world) -> void:
	var edges: Array[Vector2i] = []
	for i in caps.size():
		if not exposed[i]:
			continue
		var p := caps[i]
		for j in i:
			if exposed[j] and in_range(i,j) and world.clear_path(caps[j],p):
				edges.append(Vector2i(j,i))
	if edges!=candidates:
		candidates = edges
		var kept: Array[Vector2i] = []
		for edge in candidates:
			if not _redundant(edge):
				kept.append(edge)
		if kept!=links:
			_reconnect(kept)
			_frames.clear()

func preview_links(world) -> Array[Vector2i]:
	for i in caps.size():
		exposed[i] = alive[i] and not world.solid(caps[i])
	_refresh_links(world)
	return links

func step(s, dt: float) -> void:
	_shock_lock = maxf(0.,_shock_lock-dt)
	cooldown = maxf(0.,cooldown-dt)
	for i in caps.size():
		var p: Vector2 = caps[i]
		exposed[i] = alive[i] and not s.world.solid(p)
		if not exposed[i]:
			continue
		for gas in s.gas_bursts:
			if ANTIDOTE!=null and gas.color==ANTIDOTE and gas.covers(s.world,p):
				alive[i] = false
				exposed[i] = false
				s.emit("fungus_pop",p)
				break
		if not exposed[i]:
			continue
	_refresh_links(s.world)
	for c in circuits:
		_advance(s,c,dt)
		if c.phase==Phase.ACTIVE:
			var frame := floori(c.age*FLICKER)
			for edge in c.edges:
				if _frames.get(edge,-1)!=frame or not s.changed.is_empty():
					_bolt(edge,frame,s.world)
	if cooldown>.00001 or s.invulnerable>0. or s.hearts<=0.:
		return
	var corner: Vector2 = s.pos-s.HALF
	var hitbox := AABB(Vector3(corner.x,corner.y,0.),Vector3(s.HALF.x,s.HALF.y,0.)*2.).grow(.045)
	for edge in links:
		if circuit_at[edge.x].phase!=Phase.ACTIVE:
			continue
		var a: Vector2 = caps[edge.x]
		var b: Vector2 = caps[edge.y]
		var normal := a.direction_to(b).orthogonal()
		var prev := Vector3(a.x,a.y,0.)
		var samples := offsets[edge]
		for i in range(1,SEGMENTS+1):
			var p := a.lerp(b,float(i)/SEGMENTS)+normal*samples[i]
			var point := Vector3(p.x,p.y,0.)
			if hitbox.intersects_segment(prev,point)!=null:
				s.lose_hearts(.25,"Ti ha fulminato la rete dei funghi elettrici")
				if _shock_lock<=0.:
					s.emit("shock",s.pos)
				_shock_lock = INTERVAL+.1
				cooldown = INTERVAL
				return
			prev = point

func _advance(s, c: Circuit, dt: float) -> void:
	var before := c.age
	c.age += dt
	match c.phase:
		Phase.IDLE:
			for edge in c.edges:
				var near := Geometry2D.get_closest_point_to_segment(s.pos,caps[edge.x],caps[edge.y])
				if near.distance_to(s.pos)<3. and s.world.clear_path(near,s.pos):
					c.enter(Phase.WARNING)
					s.emit("fungus_pulse",near)
					break
		Phase.WARNING:
			if c.age>=PULSES*PULSE:
				c.enter(Phase.ACTIVE)
				s.emit("zap",caps[c.edges[0].x])
			elif floori(before/PULSE)!=floori(c.age/PULSE):
				s.emit("fungus_pulse",caps[c.edges[0].x])
		Phase.ACTIVE:
			if c.age>=ON:
				c.enter(Phase.COOLING)
		Phase.COOLING:
			if c.age>=REST:
				c.enter(Phase.IDLE)
