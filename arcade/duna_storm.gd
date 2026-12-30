extends RefCounted

const PERIOD := 14.
const WARNING := 9.
const GUST := 11.
const TUNNEL := Rect2(3.,-8.,10.,2.)
const COLUMN := Rect2(10.5,-13.,TUNNEL.size.y,4.)
const JET_INSET := .42
const COLUMN_INSET := .18
const JET_MOUTH := Vector2(TUNNEL.end.x-JET_INSET,TUNNEL.position.y+TUNNEL.size.y*.5)
const COLUMN_MOUTH := COLUMN.position+Vector2(COLUMN.size.x*.5,COLUMN_INSET)
const DAMAGE := .5

var last_hit := -1
var roll_start := -10.
var roll_duration := .5
var turns := 1

static func front(t: float) -> float:
	var age := fposmod(t,PERIOD)-GUST
	return 1.-pow(1.-clampf(age/.52,0.,1.),1.55)

func roll_progress(t: float) -> float:
	return clampf((t-roll_start)/roll_duration,0.,1.)

func _tumble(s, distance: float) -> void:
	roll_start = s.time
	turns = clampi(roundi(distance/3.3),1,3)
	roll_duration = maxf(.48,distance*.10+.19)
	var blues := maxi(0,int(s.pending_gems.get("blue",0))-s.pending_spent)
	var count := mini(blues,s.rng.randi_range(1,3))
	for i in count:
		var speed := Vector2(-1.6-1.4*i,s.rng.randf_range(3.2,5.6))
		s.drop_carried_gem("blue",speed,roll_duration+.65)


static func warning(t: float) -> float:
	var p := fposmod(t,PERIOD)
	return smoothstep(WARNING,GUST,p)*(1.-smoothstep(GUST,GUST+.25,p))

static func force(t: float) -> float:
	var p := fposmod(t,PERIOD)
	return smoothstep(GUST,GUST+.32,p)*(1.-smoothstep(PERIOD-.58,PERIOD,p))

func step(s, dt: float) -> void:
	var wind := force(s.time)
	if wind<.06:
		return
	var feet: float = s.pos.y-s.HALF.y
	var head: float = s.pos.y+s.HALF.y
	var in_tunnel: bool = head>TUNNEL.position.y and feet<TUNNEL.end.y and s.pos.x>=TUNNEL.position.x and s.pos.x<TUNNEL.end.x
	var in_column: bool = COLUMN.intersects(Rect2(s.pos-s.HALF,s.HALF*2.))
	var reach := front(s.time)
	if in_tunnel and TUNNEL.end.x-s.pos.x>reach*TUNNEL.size.x:
		return
	if in_column and feet-COLUMN.position.y>reach*COLUMN.size.y:
		return
	if not in_tunnel and not in_column:
		return
	var cycle := floori(s.time/PERIOD)
	if cycle!=last_hit:
		last_hit = cycle
		_tumble(s,s.pos.x-TUNNEL.position.x if in_tunnel else 1.8)
		s._hurt(DAMAGE,Vector2.ZERO,"Tempesta di sabbia")
	s.climbing = false
	s.boost = 0.
	s.thrust = false
	if in_tunnel:
		# Lift exposed boots out of the shaft before sliding across the opening.
		var lift: float = TUNNEL.position.y-feet
		if lift>.001:
			s.vel = Vector2(0.,minf(8.,lift/dt))
		else:
			s.vel = Vector2(-minf(10.*wind,(s.pos.x-TUNNEL.position.x+.01)/dt),0.)
	else:
		s.vel = Vector2(-7.*wind,4.*wind)
