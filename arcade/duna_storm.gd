extends RefCounted

const PERIOD := 14.
const WARNING := 9.
const GUST := 11.
const DAMAGE := .5
const Jet = preload("res://arcade/sand_jet.gd")
var period := PERIOD
var jets: Array[Jet] = []

func configure(world) -> void:
	period = world.event_interval
	jets.clear()
	for anchor in world.sand_jets:
		jets.append(Jet.new(anchor,world.sand_jets[anchor]))

var last_hit := -1
var roll_start := -10.
var roll_duration := .5
var turns := 1

# Only the quiet part changes. Keep the two-second warning and three-second gust.
static func phase(t: float, interval := PERIOD) -> float:
	return maxf(0.,fposmod(t,interval)+(PERIOD-interval))

static func front(t: float, interval := PERIOD) -> float:
	var age := phase(t,interval)-GUST
	return 1.-pow(1.-clampf(age/.52,0.,1.),1.55)

func roll_progress(t: float) -> float:
	return clampf((t-roll_start)/roll_duration,0.,1.)

func _tumble(s, distance: float, rightward: bool) -> void:
	roll_start = s.time
	turns = clampi(roundi(distance/3.3),1,3)
	if rightward:
		turns = -turns
	roll_duration = maxf(.48,distance*.10+.19)
	var blues := maxi(0,int(s.pending_gems.get("blue",0))-s.pending_spent)
	var count := mini(blues,s.rng.randi_range(1,3))
	for i in count:
		var speed := Vector2(-1.6-1.4*i,s.rng.randf_range(3.2,5.6))
		if rightward:
			speed.x *= -1.
		s.drop_carried_gem("blue",speed,roll_duration+.65)


static func warning(t: float, interval := PERIOD) -> float:
	var p := phase(t,interval)
	return smoothstep(WARNING,GUST,p)*(1.-smoothstep(GUST,GUST+.25,p))

static func force(t: float, interval := PERIOD) -> float:
	var p := phase(t,interval)
	return smoothstep(GUST,GUST+.32,p)*(1.-smoothstep(PERIOD-.58,PERIOD,p))

func step(s, dt: float) -> void:
	var wind := force(s.time,period)
	if wind<=0.:
		return
	var body := Rect2(s.pos-s.HALF,s.HALF*2.)
	for jet in jets:
		jet.trace(s.world.cells)
	if wind<.06:
		return
	for jet in jets:
		if not body.intersects(jet.area):
			continue
		for i in ceili(jet.width+jet.offset):
			var zone := jet.strip(i,front(s.time,period))
			if zone.has_area() and body.intersects(zone):
				_push(s,jet,wind,dt)
				return

func _push(s, jet: Jet, wind: float, dt: float) -> void:
	var distance := absf(s.pos.x-(jet.area.end.x if jet.axis.x>0 else jet.area.position.x))
	var cycle := floori(s.time/period)
	if cycle!=last_hit:
		last_hit = cycle
		_tumble(s,distance if jet.axis.x else 1.8,jet.axis.x>0)
		s._hurt(DAMAGE,Vector2.ZERO,"Tempesta di sabbia")
	s.climbing = false
	s.boost = 0.
	s.thrust = false
	if jet.axis.x:
		var lift: float = jet.area.position.y-(s.pos.y-s.HALF.y)
		if lift>.001 and not s.world.blocked(s.pos+Vector2(0.,lift),s.HALF):
			s.vel = Vector2(0.,minf(8.,lift/dt))
		else:
			s.vel = Vector2(jet.axis.x*10.*wind,0.)
	else:
		s.vel = Vector2(-7.*wind,jet.axis.y*4.*wind)
