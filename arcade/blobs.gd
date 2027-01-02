extends RefCounted
## Generic threats, including Egg and its spider. Spawn weights vary by planet.

const Burrow = preload("res://arcade/burrow.gd")
const Spider = preload("res://arcade/spider.gd")
const Thief = preload("res://arcade/thief.gd")
const NAMES := {"thief":"Ladro","egg":"Egg","red":"Rosso","green":"Verde","violet":"Viola","coral":"Corallo","electric":"Elettrico"}
const COLORS := {"thief":Color("ff519e"),"egg":Color("35edda"),"red":Color("ff3052"),"violet":Color("c057ff"),"green":Color("9cef26"),"coral":Color("ff792f"),"electric":Color("fff239")}
const HALF := {"thief":Thief.HALF,"egg":Vector2(.44,.53),"red":Vector2(.44,.53),"violet":Vector2(.39,.45),"green":Vector2(.48,.39),"coral":Vector2(.48,.53),"electric":Vector2(.44,.53)}
const ELECTRIC_RANGE := 3.5
const WINDUP := .7
const LOCK := .3
const RECOVERY := 1.5
const FLASH_TIME := .14
const SPLITS := {"Concordia":1,"Vulcania":1,"Duna":1,"Fulmen":1,"Viridia":1,"Ocra":1,"Nox":2,"Abisso":2}
const SIZES := [1.,.70,.49]
const SPEEDS := [1.,1.3,1.69]
const SPLIT_GRACE := .4
const MIST_RADIUS := .58
const BEAD_RADIUS := .15
# Relative weights per new family, with a rest range in seconds.
const PROFILES := {
	"Concordia":{"rest":[12,16],"weights":{"egg":0,"red":0,"green":0,"violet":0,"coral":0,"electric":0}},
	"Vulcania":{"rest":[12,16],"weights":{"egg":0,"red":0,"green":0,"violet":0,"coral":0,"electric":0}},
	"Duna":{"rest":[12,16],"weights":{"egg":0,"red":0,"green":0,"violet":0,"coral":0,"electric":0}},
	"Fulmen":{"rest":[12,16],"weights":{"egg":0,"red":0,"green":0,"violet":0,"coral":0,"electric":0}},
	"Viridia":{"rest":[12,16],"weights":{"egg":10,"red":45,"green":10,"violet":15,"coral":20,"electric":0}},
	"Ocra":{"rest":[12,16],"weights":{"egg":5,"red":45,"green":25,"violet":15,"coral":10,"electric":0}},
	"Nox":{"rest":[10,14],"weights":{"egg":10,"red":20,"green":35,"violet":15,"coral":15,"electric":5}},
	"Abisso":{"rest":[8,12],"weights":{"egg":15,"red":10,"green":20,"violet":20,"coral":15,"electric":20}},
}
const FORM_SECONDS := 1.5
const FIRST_VISIBLE := .09
const POINTS := 75

# A hole owns enough slots for one whole family, including its fragments.
class Fissure:
	var kind: String
	var origin: Vector2
	var home: Vector2
	var suspended: bool
	var index: int
	var cooldown := -1.
	var forming := 0.

	func _init(species: String, at: Vector2, first_slot: int) -> void:
		kind = species
		suspended = species=="violet"
		home = at
		origin = at
		index = first_slot

	# Keep the wall opening fixed while placing different feet on the same ledge.
	func centre() -> Vector2:
		if suspended:
			return origin
		return Vector2(origin.x,floorf(origin.y)+HALF[kind].y)

var spawn_rng := RandomNumberGenerator.new()

func roll_kind(planet: String, flying_only := false) -> String:
	var weights: Dictionary = PROFILES[Burrow.biome(planet)].weights
	if flying_only:
		return "violet" if weights.violet>0 else ""
	var total := 0
	for weight in weights.values():
		total += weight
	if total==0:
		return ""
	var ticket := spawn_rng.randi_range(1,total)
	for kind in weights:
		ticket -= weights[kind]
		if ticket<=0:
			return kind
	return ""

# Suspended mouths can drop walkers onto dry ledges, never straight into a pool.
func needs_flyer(world: Burrow, mouth: Vector2) -> bool:
	for i in 4:
		var point := mouth-Vector2(0,i)
		if world.solid(point):
			return false
		if world.wet(point) or world.shower(point):
			return true
	return true

func rest(f: Fissure, world: Burrow) -> void:
	var interval: Array = PROFILES[Burrow.biome(world.planet)].rest
	f.kind = roll_kind(world.planet,f.suspended and needs_flyer(world,f.origin))
	f.cooldown = spawn_rng.randf_range(interval[0],interval[1]) if f.kind!="" else -1.

var fissures: Array[Fissure] = []
const BEAD_FADE := .2
var fading_beads: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var slot_count := 0

static func half_size(e: Dictionary) -> Vector2:
	if e.has("stage"):
		return Spider.HALF
	if e.has("birth"):
		return e.birth.half
	var base_half: Vector2 = e.get("spawn_half",HALF[e.kind])
	return base_half*SIZES[e.generation]

# Resolve an authored grid position against the actual collision shape.
static func placement(world: Burrow, point: Vector2, kind: String, half_override := Vector2.ZERO) -> Vector2:
	if world.solid(point):
		return Vector2.INF
	var cell := Vector2i(point.floor())
	var half: Vector2 = HALF[kind] if half_override==Vector2.ZERO else half_override
	var preferred := point
	if kind!="violet":
		preferred.x = clampf(point.x,cell.x+half.x,cell.x+1.-half.x)
		if world.cells.has(cell+Vector2i(0,-1)):
			preferred.y = cell.y+half.y
	if not world.blocked(preferred,half):
		return preferred
	var nearest := INF
	var result := Vector2.INF
	for x in [preferred.x,cell.x+.5,cell.x+half.x,cell.x+1.-half.x]:
		for y in [preferred.y,cell.y+.5,cell.y+half.y,cell.y+1.-half.y]:
			var candidate := Vector2(x,y)
			var distance := candidate.distance_squared_to(preferred)
			if distance<nearest and not world.blocked(candidate,half):
				nearest = distance
				result = candidate
	return result

# Each branch gets a contiguous slice of the family's mesh slots.
# A split only activates the second half. No new nodes during combat.
func reserve(depth: int) -> int:
	var index := slot_count
	slot_count += 1 << depth
	return index

func divide(e: Dictionary, world: Burrow, carrier: int) -> Array[Dictionary]:
	var children: Array[Dictionary] = []
	for i in 2:
		var child := e.duplicate()
		child.erase("birth")
		child.erase("spawn_half")
		child.splits -= 1
		child.generation += 1
		child.index += i*(1 << child.splits)
		child.gem = e.gem if i==carrier else ""
		child.grace = SPLIT_GRACE
		child.charge = 0.
		child.role = "dash" if i==0 else "jump"
		child.wait = SPLIT_GRACE+.45*i+(.2 if e.index!=e.family else 0.)
		child.dir = -1. if i==0 else 1.
		child.phase += child.dir
		child.erase("push")
		var half := half_size(child)
		child.p = world.slide(e.p,Vector2(child.dir*half.x,0),half)
		# Land just inside the 3.15 m fork range before the next pounce.
		child.v = Vector2(child.dir*2.7,4.6)
		children.append(child)
	return children

# Give way only to the same family. A wall or a ledge takes precedence.
func separate(e: Dictionary, enemies: Array, world: Burrow, dt: float) -> void:
	var half := half_size(e)
	for other in enemies:
		if e.family!=other.family or e.index==other.index:
			continue
		var gap: Vector2 = e.p-other.p
		var size := half+half_size(other)
		if absf(gap.y)>=size.y or absf(gap.x)>=size.x:
			continue
		var side := signf(gap.x) if absf(gap.x)>.001 else signf(e.index-other.index)
		var offset := side*minf(4.*dt,size.x-absf(gap.x))
		var next := world.slide(e.p,Vector2(offset,0),half)
		if e.v.y!=0. or world.solid(next-Vector2(0,half.y+.04)):
			e.p = next

func _can_open(f: Fissure, s) -> bool:
	var delta: Vector2 = s.pos-f.origin
	var d2 := delta.length_squared()
	if d2<9. or d2>64. or absf(delta.y)>4.5:
		return false
	var world: Burrow = s.world
	if s.at_ship() or world.fixed_ladder(Vector2i(s.pos.floor())) or world.shower(s.pos):
		return false
	var half: Vector2 = HALF[f.kind]
	var centre := f.centre()
	var foot := centre-Vector2(0,half.y-.02)
	if world.blocked(centre,half) or world.wet(foot) or world.shower(f.origin):
		return false
	if f.suspended and f.kind!="violet" and needs_flyer(world,f.origin):
		return false
	if not f.suspended and not world.solid(foot-Vector2(0,.04)):
		return false
	if not world.clear_path(f.origin,s.pos):
		return false
	for e in s.enemies:
		var gap: Vector2 = (e.p-centre).abs()
		var size := half+half_size(e)
		if gap.x<size.x and gap.y<size.y:
			return false
	return true

func update_fissures(s, dt: float) -> void:
	for f in fissures:
		if f.cooldown<0.:
			continue
		f.cooldown = maxf(0.,f.cooldown-dt)
		if f.cooldown>0.:
			continue
		# Only the dust warning can be cancelled. Once visible, the newborn
		# owns its slot and gem until the family is defeated.
		if not _can_open(f,s):
			f.forming = 0.
			continue
		if f.forming==0.:
			s.emit("stir",f.origin)
		f.forming += dt
		if f.forming>=FIRST_VISIBLE:
			f.cooldown = -1.
			var body: Dictionary = s.spawn_blob(f.kind,f.centre(),f)
			body.birth = {"seconds":0.}
			advance_birth(s,body,f.forming)
			f.forming = 0.

# Targeting and rendering use the same centre and dimensions, even at the
# apex of a bounce. Only movement and outgoing attacks wait for the landing.
func advance_birth(s, e: Dictionary, dt: float) -> void:
	var birth: Dictionary = e.birth
	var origin: Vector2 = e.fissure.centre()
	var seconds: float = birth.seconds+dt
	if birth.seconds<.33 and seconds>=.33:
		s.emit("inflate",origin)
	if seconds>=FORM_SECONDS:
		e.erase("birth")
		e.p = origin
		s.emit("emerge",origin,e.kind)
		return
	var half: Vector2 = HALF[e.kind]
	var inflate := smoothstep(.33,.51,seconds)
	var size := .12+.18*smoothstep(FIRST_VISIBLE,.22,seconds)+.70*inflate
	var elapsed := maxf(0.,seconds-.5)
	var first := elapsed<.58
	var flight := elapsed/.58 if first else (elapsed-.58)/.42
	var arc := 4.*flight*(1.-flight)*(1. if first else .44)
	var squash := .18*inflate*exp(-elapsed*15.)+.12*exp(-pow((elapsed-.58)*16.,2.))
	var width := size*(1.+squash-.07*arc)
	var height := size*(1.-squash+.10*arc)
	var lift := .115*arc if e.kind=="violet" else .28*arc+half.y*(height-1.)*inflate
	e.p = origin+Vector2(.04*arc,lift)
	birth.seconds = seconds
	birth.half = half*Vector2(width,height)
	birth.size = size
	birth.depth = -2.8*(1.-inflate)-.35*(1.-smoothstep(.8,1.,seconds/FORM_SECONDS))
	birth.tilt = .16*(1.-size)+(.11 if first else -.09)*arc
	birth.squash = squash

func step(e: Dictionary, world: Burrow, hero: Vector2, time: float, dt: float, targetable := true) -> void:
	if e.has("spawn_half"):
		var normal: Vector2 = HALF[e.kind]*SIZES[e.generation]
		var at: Vector2 = e.p
		if world.blocked(at,normal):
			at.y += normal.y-half_size(e).y
		if not world.blocked(at,normal):
			e.p = at
			e.erase("spawn_half")
	var half := half_size(e)
	e.grace = maxf(0.,e.grace-dt)
	var delta: Vector2 = hero-e.p
	var close := delta.length_squared()<15.*15.
	var flying: bool = e.kind=="violet"
	if e.kind=="electric":
		e.flash = maxf(0.,e.flash-dt)
		if not close or not targetable:
			e.charge = 0.
	if not close and (flying or (e.v.y==0. and world.blocked(e.p-Vector2(0,.01),half))):
		return
	var chase := targetable and delta.length()<6.7 and world.clear_path(e.p,hero)
	e.wait = maxf(0.,e.wait-dt)
	if flying:
		var u: float = time*2.1+e.phase
		var goal: Vector2 = hero if chase else e.home+Vector2(.9*sin(u*.8),.36*cos(u))
		e.v = e.v.move_toward((goal-e.p).limit_length(1.)*(3.05 if chase else 1.8),dt*8.)
		if chase and e.wait<=0. and e.v.length()>1.5:
			hazards.append({"kind":"violet","p":e.p,"v":Vector2.ZERO,"life":1.15})
			e.wait = .28
	else:
		var on_floor: bool = e.v.y<=0. and world.blocked(e.p-Vector2(0,.01),half)
		if on_floor:
			_ground_move(e,world,delta,chase,half,dt)
		else:
			e.charge = 0.
		e.v.y = maxf(-12.,e.v.y-24.*dt)
	e.p = world.slide(e.p,Vector2(e.v.x*dt,0),half)
	var rise: float = e.v.y*dt
	var y: float = e.p.y
	e.p = world.slide(e.p,Vector2(0,rise),half)
	if absf(e.p.y-y)<absf(rise)-.0001:
		e.v.y = 0.
		if not flying and rise<0.:
			e.v.x = 0.

func _ground_move(e: Dictionary, world: Burrow, delta: Vector2, chase: bool, half: Vector2, dt: float) -> void:
	if chase and absf(delta.x)>.06:
		e.dir = signf(delta.x)
	var leap: bool = e.kind!="green"
	var speed: float = SPEEDS[e.generation]
	if e.kind=="electric":
		chase = chase and delta.length()<=ELECTRIC_RANGE
		if e.wait<=0. and (chase or e.charge>0.):
			_charge_bolt(e,world,delta,dt)
			return
		if chase or e.flash>0.:
			e.v.x = 0.
			return
	if chase and e.wait<=0.:
		e.v.x = 0.
		if e.generation>0:
			var high: bool = e.role=="jump"
			if high and world.blocked(e.p+Vector2(0,.52),half):
				e.charge = 0.
				return
			e.charge += dt/(.32 if high else .25)
			if e.charge>=1.:
				e.charge = 0.
				e.wait = 1.4 if high else 1.
				e.v = Vector2(clampf(delta.x*1.6,-7.,7.),7.6) if high else Vector2(e.dir*6.*speed,2.2)
			return
		e.charge += dt*speed/(.28 if leap else .48)
		if e.charge>=1.:
			if e.kind=="coral":
				e.v = Vector2(e.dir*clampf(absf(delta.x)*2.1,3.,4.7)*speed,5.5-.55*e.generation)
			elif leap:
				e.v = Vector2(e.dir*clampf(absf(delta.x)*1.8,2.,5.6),6.8)
			else:
				hazards.append({"kind":"green","p":e.p,"v":delta.normalized()*5.6,"life":1.45})
			e.charge = 0.
			e.wait = .82/speed if e.kind=="coral" else (1.12 if leap else 2.2)
		return
	e.charge = 0.
	var ahead: Vector2 = e.p+Vector2(e.dir*.08,0)
	if world.blocked(ahead,half) or not world.solid(e.p+Vector2(e.dir*(half.x+.09),-half.y-.08)):
		e.dir *= -1.
		e.v.x = 0.
	else:
		e.v.x = e.dir*(1.55 if leap else .78)*speed

func _charge_bolt(e: Dictionary, world: Burrow, delta: Vector2, dt: float) -> void:
	e.v.x = 0.
	if e.charge*WINDUP<WINDUP-LOCK:
		e.axis = delta.normalized() if delta.length_squared()>.001 else Vector2(e.dir,0.)
	# Recompute the wall intersection even once aim is locked.
	e.beam_end = e.p+e.axis*world.reach(e.p,e.axis,ELECTRIC_RANGE)
	e.charge += dt/WINDUP
	if e.charge>=1.:
		e.charge = 0.
		e.flash = FLASH_TIME
		e.wait = RECOVERY

# Mist lingers behind the violet blob. An acid bead is spent on the first hit.
func _retire_hazard(i: int) -> void:
	var h := hazards[i]
	hazards.remove_at(i)
	if h.kind=="green":
		fading_beads.append({"p":h.p,"v":h.v,"remaining":BEAD_FADE})

func exposure(world: Burrow, hero: Vector2, half: Vector2, dt: float) -> Dictionary:
	for i in range(fading_beads.size()-1,-1,-1):
		var bead := fading_beads[i]
		bead.remaining -= dt
		bead.p += bead.v*dt
		if bead.remaining<=0. or world.solid(bead.p) or world.shower(bead.p):
			fading_beads.remove_at(i)
	var contact := {}
	for i in range(hazards.size()-1,-1,-1):
		var h := hazards[i]
		h.life -= dt
		h.p += h.v*dt
		if world.solid(h.p) or world.shower(h.p):
			hazards.remove_at(i)
			continue
		if h.life<=0.:
			_retire_hazard(i)
			continue
		var mist: bool = h.kind=="violet"
		var gap: float = hero.distance_to(h.p) if mist else ((hero-h.p).abs()-half).max(Vector2.ZERO).length()
		if gap >= (MIST_RADIUS if mist else BEAD_RADIUS) or not world.clear_path(h.p,hero):
			continue
		if not mist or contact.is_empty():
			contact = h
		if not mist:
			_retire_hazard(i)
	return contact
