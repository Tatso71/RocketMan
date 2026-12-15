extends RefCounted
## Room rectangles describe routes and habitats. Cut their silhouettes on
## the collision grid before the terrain, liquids and actors are created.
const Site = preload("res://arcade/sites.gd")
const SIDES := [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

var space := {}
var submerged := {}
var _protected := {}
var _site: Site
var _planet: String

func _init(site: Site, planet: String, rock: Dictionary) -> void:
	_site = site
	_planet = planet
	for zone: Rect2 in site.pools+site.falls+site.gas_zones:
		_keep(zone)
	for nest in site.nests:
		# Allow for the projecting stone lip beside a permanent opening.
		_keep(Rect2(nest.p-Vector2(.49,.53),Vector2(.98,1.06)))
		_keep(Rect2(nest.hole-Vector2(.76,.60),Vector2(1.52,1.20)))
	for gem in site.diamonds:
		_protected[Vector2i(gem.floor())] = true
	var entry: Rect2i = site.rooms.front()
	_keep(Rect2(entry.position,Vector2(3,3)))
	# Both cells at the portals must remain accessible from either side.
	_keep(Rect2(site.lake.position.x-2,site.lake.end.y-2,site.lake.size.x+4,2))
	# Bevel the corners before joining rooms. Overlapping passages keep
	# their shared lane, and a raised step always has two cells of headroom.
	for room in site.rooms:
		var taper := posmod(room.position.x+room.position.y,3)
		var left := (room.position.x+room.size.x)%2==0
		for x in range(room.position.x,room.end.x):
			for y in range(room.position.y,room.end.y):
				var c := Vector2i(x,y)
				if room.size.y>=3 and room.size.x>=4 and not _protected.has(c):
					var edge := mini(x-room.position.x,room.end.x-1-x)
					var shoulder := (x<room.get_center().x)==left
					if y==room.position.y and edge==0 and shoulder and room!=entry:
						continue
					if y==room.end.y-1 and not shoulder and edge<=(1 if room.size.x>=7 and taper!=0 else 0):
						continue
				space[c] = true
	for room in site.rooms:
		if room==entry or room.size.y<3 or site.lake.intersects(room):
			continue
		_sculpt(room,rock)

func _keep(r: Rect2) -> void:
	for x in range(floori(r.position.x),ceili(r.end.x)):
		for y in range(floori(r.position.y),ceili(r.end.y)):
			_protected[Vector2i(x,y)] = true

func _sculpt(room: Rect2i, rock: Dictionary) -> void:
	var local := {}
	var w := room.size.x
	var h := room.size.y
	var seed := absi(room.position.x*37+room.position.y*19)
	var peak := 1+seed%maxi(1,w-2)
	# Broad shelves, paired vaults and sharp basalt chimneys respectively.
	for i in range(1,w-1):
		var top := Vector2i(room.position.x+i,room.end.y-1)
		if not space.has(top):
			continue
		var d := absi(i-peak)
		var height := int(d<=w/7)+int(d==0 and w>=7 and seed%3!=0)
		if _planet=="Viridia":
			height = int(mini(d,absi(i-(w-1-peak)))<=(1 if w>=9 else 0))
		elif _planet=="Nox":
			height = int(d==0)+int(w>8 and (i+seed)%5==0)
		for j in range(1,height+1):
			if not _cut(top+Vector2i(0,j),room,local,rock):
				break
	# Alternate the side on successive ledges. Underwater extensions
	# start full and remain part of the same pool when its wall breaks.
	var pool := -1
	for i in _site.pools.size():
		if _site.pools[i].position==Vector2(room.position):
			pool = i
			break
	# Sink a short trough into the bed without thinning a side wall.
	if pool>=0 and w>=3:
		for i in range(peak,mini(w-1,peak+1+seed%2)):
			var bottom := room.position+Vector2i(i,-1)
			if not _near_approach(bottom) and _cut(bottom,room,local,rock):
				submerged[bottom] = pool
	if room.position.y>=-4 or (h<5 and (pool>=0 or seed%3==0 or _planet=="Nox")):
		return
	for j in range(0,h-1,4):
		var side := 1 if (seed+j/4)%2==0 else -1
		var level := j+mini(h-j-2,1+(seed+j)%2)
		var span := 2 if _planet=="Viridia" or (h>5 and j%8==0) else 1
		for k in range(level,mini(level+span,h-1)):
			var wall := Vector2i(room.end.x if side>0 else room.position.x-1,room.position.y+k)
			for l in range(2 if h>5 and k==level and j%8==4 else 1):
				var c := wall+Vector2i(side*l,0)
				if (pool>=0 and _near_approach(c)) or not _cut(c,room,local,rock):
					break
				if pool>=0 and c.y<_site.pools[pool].end.y:
					submerged[c] = pool

# Preserve at least one solid cell between separate rooms, even where
# a ceiling on one side and a flooded pocket on the other almost meet.
func _cut(c: Vector2i, room: Rect2i, local: Dictionary, rock: Dictionary) -> bool:
	if c.y>=-1 or not rock.has(c) or space.has(c) or _site.lake.grow(1).has_point(c):
		return false
	for side in SIDES:
		var n: Vector2i = c+side
		if not rock.has(n) or (space.has(n) and not room.has_point(n) and not local.has(n)):
			return false
	local[c] = true
	space[c] = true
	return true

# A vertical ray cuts the centre column and both neighbours. Keep a bank
# beyond that cut on the dry approach to either lake gate.
func _near_approach(c: Vector2i) -> bool:
	if c.y<_site.lake.end.y:
		return false
	return absi(c.x-(_site.lake.end.x+2))<=2 or absi(c.x-(_site.lake.position.x-2))<=2
