extends RefCounted

const PATROL := 2.45
const PATROL_RATE := 2.24
const ACCEL_TIME := .15
const BRAKE_TIME := .14
const STRAIGHT := "Saldatore · Dritto"
const DOUBLE := "Saldatore · Doppio"
const HEAVY := "Saldatore · Pesante"
const TYPES := [STRAIGHT,DOUBLE,HEAVY]
const RADIUS := 2
const SHOT := .52
const CHARGE := .5
const HEAVY_CHARGE := .8
const RANGE := 8.
var home: Vector2
var x: float
var kind: String
var travel := 0.
var direction := 1.
var move_left := PATROL
var reverse_pending := false
var hit_wait := 0.
var restart_time := ACCEL_TIME
var age := -1.
var charge: float
var width: float
var starts := PackedVector2Array()
var ends := PackedVector2Array()
var directions := PackedVector2Array()
var hit_mask := 0
var bursts := 0

func _init(type: String, anchor: Vector2):
	home = anchor
	x = home.x
	kind = type
	move_left -= .34*TYPES.find(type)
	width = .43 if type==HEAVY else .055
	charge = HEAVY_CHARGE if type==HEAVY else CHARGE
	if type==DOUBLE:
		directions.append(Vector2(-.58,-1).normalized())
		directions.append(Vector2(.58,-1).normalized())
	else:
		directions.append(Vector2.UP) # World Y points up.
	starts.resize(directions.size())
	ends.resize(directions.size())

static func covers(world, c: Vector2i) -> bool:
	for type in TYPES:
		for p: Vector2 in world.hazard_positions.get(type,[]):
			if c.y==int(p.y)-1 and absi(c.x-floori(p.x))<=RADIUS:
				return true
	return false

func _trace(world) -> void:
	for i in directions.size():
		var d := directions[i]
		var tip := Vector2(x+signf(d.x)*.22,home.y-(.90 if kind==HEAVY else .805))
		starts[i] = tip
		ends[i] = tip+d*world.reach(tip,d,RANGE)

func intersects(i: int, center: Vector2, half: Vector2) -> bool:
	# Separating axes of the beam rectangle and Elio's hit box.
	var beam := ends[i]-starts[i]
	var d := directions[i]
	var n := d.orthogonal()
	var gap := center-starts[i]-beam*.5
	var extent := beam.abs()*.5+n.abs()*width*.5+half
	return beam.length_squared()>.0001 and absf(gap.x)<=extent.x and absf(gap.y)<=extent.y \
		and absf(gap.dot(n))<=width*.5+half.dot(n.abs()) \
		and absf(gap.dot(d))<=beam.length()*.5+half.dot(d.abs())

func hit() -> void:
	# A sustained ray generates multiple pulses. Only its first contact turns us.
	var ready := hit_wait<=0.
	hit_wait = .36
	if not ready:
		return
	if age>=0.:
		reverse_pending = true
	else:
		direction *= -1.
		restart_time = 0.

func step(s, dt: float) -> void:
	hit_wait = maxf(0.,hit_wait-dt)
	if age<0.:
		restart_time += dt
		move_left -= dt
		travel += direction*dt*smoothstep(0.,ACCEL_TIME,restart_time)*smoothstep(0.,BRAKE_TIME,move_left)
		x = home.x+RADIUS*sin(travel*PATROL_RATE)
		if move_left>0.:
			return
		age = 0.
		hit_mask = 0
		bursts = 0
		s.emit("welder_charge",Vector2(x,home.y-.5),kind)
	else:
		age += dt
	if age>=charge+SHOT:
		if reverse_pending:
			direction *= -1.
			reverse_pending = false
		move_left = PATROL
		restart_time = 0.
		age = -1.
		return
	_trace(s.world)
	if age<charge:
		return
	if bursts==0:
		s.emit("welder_fire",Vector2(x,home.y-.5),kind)
	if age-charge>=bursts*.115:
		bursts += 1
		for i in directions.size():
			var p := ends[i]
			if p.distance_to(starts[i])>=RANGE-.001 or s.pos.distance_squared_to(p)>196.:
				continue
			var cell := Vector2i((p+directions[i]*.005).floor())
			var axis := Vector2.DOWN if absf(p.y-roundf(p.y))<.001 else Vector2(-signf(directions[i].x),0)
			s.emit("weld_debris",p,{"normal":axis,"heavy":kind==HEAVY,"steel":s.world.cells.get(cell)==s.Burrow.LANDING_PAD})
	if s.hearts<=0. or (s.invulnerable>0. and hit_mask==0):
		return
	var damage := 0.
	for i in directions.size():
		if not (hit_mask & (1<<i)) and intersects(i,s.pos,s.HALF):
			hit_mask |= 1<<i
			damage += 1. if kind==HEAVY else .5
	if damage>0.:
		s.album.record("welder",s.world.planet)
		# A second nozzle in the same volley can hit despite the first one's recoil.
		s._hurt(damage,Vector2(2.*signf(s.pos.x-x),1.),"Saldatore Pazzo",s.invulnerable>0.)
