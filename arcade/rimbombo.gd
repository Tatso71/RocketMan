extends RefCounted

enum State { HIDDEN, WARN, LEAP, SCREAM, STUN, SEARCH, RUN, BURROW }
const HALF := Vector2(.42,.43)
const RANGE := 4.
const WAVE_TIME := .72
const STUN_TIME := .4
var state := State.HIDDEN
var center: Vector2
var home: Vector2i
var goal: Vector2i
var surface_rest := false
var surface_goal := false
var start: Vector2
const BREATH := 3.
const STRIDE := .098
const QUIET := 3.
const DECAY := 1.2
const PING := .32
var plates := 0
var quiet_left := 0.
var last_breath := -1
var pings: Array[float] = []
var age := 0.
var shake := 0.
var facing := 1.
var struck := false
var landing_x := 0.
var fall_speed := 0.
var cry_origin: Vector2

func _init(p: Vector2) -> void:
	center = p
	home = Vector2i(p.floor())

func _enter(next: State) -> void:
	state = next
	age = 0.
	start = center

func noise(s,p: Vector2) -> void:
	if state!=State.HIDDEN or center.distance_to(p)>5.5:
		return
	plates += 1
	quiet_left = QUIET
	pings.append(0.)
	shake = .23
	s.emit("rumble_alert",center,plates)
	if plates==3:
		_enter(State.WARN)

func hit(h,s) -> void:
	if h.gone:
		return
	if state!=State.STUN:
		s.emit("rumble_armor",center)
		return
	h.gone = true
	s.emit("chips",center,s.Burrow.STONE)
	s.emit("rumble_death",center)
	s.album.record("rimbombo",s.world.planet)
	s.drop(center,1,"scream_drop")

func radius(t: float) -> float:
	var u := clampf(t/WAVE_TIME,0.,1.)
	return RANGE*u*(1.3-.3*u)

func _free(s,c: Vector2i) -> bool:
	if s.world.cube_obstacle(c)!="" or not s.world.cells.has(c+Vector2i.UP):
		return false
	if s.world.hidden_kind(c)!="" or s._overlaps_cell(c,s.pos,s.HALF):
		return false
	for piece in s.loot:
		if s._overlaps_cell(c,piece.p,s.GEM_HALF):
			return false
	for p in s.placed:
		if s._overlaps_cell(c,p,Vector2(.18,.18)):
			return false
	for p in s.world.gadget_positions.values():
		if Vector2i(p.floor())==c:
			return false
	for enemy in s.enemies:
		if s._overlaps_cell(c,enemy.p,s.Blobs.half_size(enemy)):
			return false
	for friend in s.friends:
		if Vector2i(friend.p.floor())==c:
			return false
	for other in s.hazards:
		if not other.gone and other.rumble!=self and Vector2i(other.origin.floor())==c:
			return false
	return true

func _seek(s) -> void:
	surface_goal = false
	# A one-cell recess with an open top and a clear route along the ledge.
	var from := Vector2i(floori(center.x),floori(center.y)-1)
	for n in range(1,8):
		for side in [1,-1]:
			var c := from+Vector2i(side*n,0)
			if s.world.blocked(Vector2(c)+Vector2(.5,1.45),HALF):
				continue
			if c==home or not _free(s,c):
				continue
			if not s.world.cells.has(c+Vector2i.LEFT) or not s.world.cells.has(c+Vector2i.RIGHT):
				continue
			if not s.world.clear_path(center,Vector2(c)+Vector2(.5,1.45)):
				continue
			goal = c
			facing = side
			plates = 3
			_enter(State.RUN)
			return
	if from.y==home.y and _free(s,home) and s.world.clear_path(center,Vector2(home)+Vector2(.5,1.47)):
		goal = home
		plates = 3
		facing = 1. if home.x+.5>=center.x else -1.
		_enter(State.RUN)
		return
	# A dug-out room may no longer have a recessed slot. Fold up on the
	# floor without placing a solid tile in the player's escape route.
	for n in range(0,8):
		for side in [1,-1]:
			var cell := from+Vector2i(n*side,1)
			var at := Vector2(cell)+Vector2(.5,.5)
			if not _free(s,cell) or not s.world.clear_path(center,at):
				continue
			goal = cell
			surface_goal = true
			facing = side
			_enter(State.BURROW if n==0 else State.RUN)
			return
	_enter(State.SEARCH)

func _grounded(s) -> bool:
	return s.world.blocked(center-Vector2(0,.055),HALF)

func _crossing_gap(s) -> bool:
	if state!=State.RUN:
		return false
	var below := Vector2i(floori(center.x),floori(center.y)-1)
	if below==goal:
		return true
	# A running stride can cross a single missing tile between solid banks.
	return s.world.occupied(below+Vector2i.LEFT) and s.world.occupied(below+Vector2i.RIGHT)

func _fall(s,dt: float) -> void:
	fall_speed = minf(16.,fall_speed+26.*dt)
	center = s.world.slide(center,Vector2(0,-fall_speed*dt),HALF)
	if _grounded(s):
		fall_speed = 0.

func step(h,s,dt: float) -> void:
	if h.gone:
		return
	age += dt
	for i in range(pings.size()-1,-1,-1):
		pings[i] += dt
		if pings[i]>=PING:
			pings.remove_at(i)
	shake = maxf(0.,shake-dt)
	if state in [State.SCREAM,State.STUN,State.SEARCH,State.RUN]:
		if not _grounded(s) and not _crossing_gap(s):
			if state==State.RUN:
				_enter(State.SEARCH)
			_fall(s,dt)
		else:
			fall_speed = 0.
	match state:
		State.HIDDEN:
			if surface_rest and not _grounded(s):
				surface_rest = false
				plates = 3
				_enter(State.SEARCH)
				return
			var cycle := floori(s.time/BREATH)
			if plates==0 and cycle!=last_breath and fposmod(s.time,BREATH)<dt and s.pos.distance_to(center)<5.:
				last_breath = cycle
				s.emit("rumble_breath",center)
			if plates>0:
				quiet_left -= dt
				if quiet_left<=0.:
					plates -= 1
					s.emit("rumble_release",center,plates)
					quiet_left += DECAY
		State.WARN:
			if age>=.32 and surface_rest:
				surface_rest = false
				struck = false
				cry_origin = center
				facing = 1. if s.pos.x>=center.x else -1.
				s.emit("rumble_cry",center)
				_enter(State.SCREAM)
			elif age>=.32 and not s.world.blocked(center+Vector2(0,1.48),HALF):
				s.world.living_rocks.erase(home)
				facing = 1. if s.pos.x>=center.x else -1.
				landing_x = center.x
				for side in [facing,-facing]:
					var ledge: Vector2 = center+Vector2(side,.97)
					if s.world.solid(ledge-Vector2(0,.55)) and not s.world.blocked(ledge,HALF):
						landing_x = ledge.x
						break
				s.emit("chips",center+Vector2(0,.5),s.Burrow.STONE)
				s.emit("rumble_leap",center)
				_enter(State.LEAP)
		State.LEAP:
			var u := minf(1.,age/.43)
			center = start+Vector2(0,.97*smoothstep(0.,.6,u)+.56*sin(PI*u))
			center.x = lerpf(start.x,landing_x,smoothstep(.43,1.,u))
			if u>=1.:
				struck = false
				cry_origin = center
				s.emit("rumble_cry",center)
				_enter(State.SCREAM)
		State.SCREAM:
			var gap: float = cry_origin.distance_to(s.pos)
			if not struck and gap>=radius(age-dt)-.38 and gap<=radius(age)+.38 and s.world.clear_path(cry_origin,s.pos):
				struck = true
				s._hurt(1.,Vector2(6. if s.pos.x>=cry_origin.x else -6.,4.),"Rimbombo")
			if age>=WAVE_TIME:
				plates = 0
				s.emit("rumble_stun",center)
				_enter(State.STUN)
		State.STUN:
			if age>=STUN_TIME:
				plates = 3
				if _grounded(s):
					_seek(s)
				else:
					_enter(State.SEARCH)
		State.SEARCH:
			if age>=.3 and _grounded(s):
				_seek(s)
		State.RUN:
			var end := Vector2(goal)+Vector2(.5,.47 if surface_goal else 1.47)
			var u := smoothstep(0.,.23+absf(end.x-start.x)/6.,age)
			var next := start.lerp(end,u)
			if s.world.blocked(next,HALF) or not _free(s,goal):
				plates = 3
				_enter(State.SEARCH)
			else:
				center = next
				if floori(age/STRIDE)!=floori((age-dt)/STRIDE):
					s.emit("rumble_step",center,floori(age/STRIDE)%2)
				if u>=1.:
					_enter(State.BURROW)
		State.BURROW:
			if not _free(s,goal):
				if s.world.blocked(center,HALF) or s._overlaps_cell(goal,s.pos,s.HALF):
					center = start
				plates = 3
				_enter(State.SEARCH)
				h.origin = center
				return
			var u := smoothstep(.08,.38,age)
			center = start.lerp(Vector2(goal)+Vector2(.5,.47 if surface_goal else .5),u)
			plates = 3-mini(2,int(u*3.))
			if u>=1.:
				home = goal
				s.emit("rumble_burrow",center)
				surface_rest = surface_goal
				if not surface_rest:
					s.world.living_rocks[home] = true
				s.emit("chips",center+Vector2(0,.5),s.Burrow.STONE)
				plates = 0
				_enter(State.HIDDEN)
	h.origin = center
