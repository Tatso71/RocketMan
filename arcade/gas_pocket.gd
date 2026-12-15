extends RefCounted
## Each sample accounts for one percent of a glass sphere. Moving the
## survivors changes their density, never the number of doses left.
const FULL := 100
const STANDARD_AREA := 3.8 * 2.7 # Bounding box of Ocra's small elliptical cloud.
const MIX_SECONDS := 1.6
const PIXELS_PER_METRE := 10
const GOLDEN_ANGLE := PI * (3. - sqrt(5.))

var area: Rect2
var capacity: int
var points := PackedVector2Array()
var mask: Image
var revision := 0
var _source := PackedVector2Array()
var _targets := PackedVector2Array()
var _elapsed := MIX_SECONDS
var _pull := Vector2.ZERO
var _strength := 0.
var _streaming := false

func _init(bounds: Rect2) -> void:
	area = bounds
	capacity = roundi(FULL*area.get_area()/STANDARD_AREA)
	for i in capacity:
		points.append(_rest_position(i))

func _rest_position(i: int) -> Vector2:
	# Equal-area spiral. A smaller number of samples makes a smaller ellipse.
	var radial := Vector2.from_angle(GOLDEN_ANGLE*i)*sqrt((i+.5)/capacity)
	return area.get_center()+radial*area.size*.5

func contains(p: Vector2) -> bool:
	var uv := (p-area.position)/area.size
	if (uv*2.-Vector2.ONE).length_squared()>1.:
		return false
	if not mask:
		return true
	var xy := Vector2i(uv*Vector2(mask.get_size()))
	return mask.get_pixelv(xy.clamp(Vector2i.ZERO,mask.get_size()-Vector2i.ONE)).r>.32

# Indices are in ascending order in the live density field.
func take(indices: PackedInt32Array, at: Vector2, streaming := false) -> void:
	if indices.is_empty():
		return
	_streaming = streaming
	_pull = (at-area.get_center()).normalized()
	_strength = sqrt(minf(1.,2.*indices.size()/points.size()))
	for i in range(indices.size()-1,-1,-1):
		points.remove_at(indices[i])
	_source = points.duplicate()
	_targets.clear()
	_elapsed = 0. if not points.is_empty() else MIX_SECONDS
	# Move each parcel towards a nearby unoccupied spot. A second shot
	# during the swirl samples the actual positions reached so far.
	var open := PackedVector2Array()
	for i in points.size():
		open.append(_rest_position(i))
	for p in points:
		var best := 0
		for i in range(1,open.size()):
			if p.distance_squared_to(open[i])<p.distance_squared_to(open[best]):
				best = i
		_targets.append(open[best])
		open.remove_at(best)
	_refresh_density()

func stir(kick: Vector2) -> void:
	if points.is_empty() or kick.is_zero_approx():
		return
	# Keep the current distribution and its destination, even mid-refill.
	_source = points.duplicate()
	if _targets.is_empty():
		_targets = points.duplicate()
	_streaming = false
	_pull = kick.normalized()
	_strength = minf(1.,kick.length()*.15)
	_elapsed = 0.

func step(dt: float) -> void:
	if _elapsed>=MIX_SECONDS:
		return
	_elapsed = minf(MIX_SECONDS,_elapsed+dt)
	var center := area.get_center()
	var radii := area.size*.5
	var decay := _strength*(1.-smoothstep(.32,MIX_SECONDS,_elapsed))
	for i in points.size():
		# The edge nearest the intake curls in first. The far side follows.
		var start := (_source[i]-center)/radii
		var rest := (_targets[i]-center)/radii
		var age := maxf(0.,_elapsed-.06*(1.-start.dot(_pull)))
		# A continuous draw should already pull in the edges before the next pulse.
		var blend := 1.-pow(1.-minf(1.,_elapsed/.54),3.) if _streaming else smoothstep(0.,.48,age)
		var p := start.lerp(rest,blend)
		# A fading pressure wave carries the cloud past equilibrium.
		# Cross currents roll its edges at different speeds.
		var phase := TAU*(age-.32)/.84
		var curl := Vector2(cos(phase+rest.y*4.2),sin(phase*.86-rest.x*4.1))
		p += (.14*_pull*sin(phase)+.115*curl)*decay*smoothstep(0.,.38,age)
		points[i] = center+radii*p.limit_length()
	_refresh_density()

func _refresh_density() -> void:
	# Only disturbed pockets need a mask. Both the suit and the two
	# shader layers sample this field, including during redistribution.
	var size := Vector2i((area.size*PIXELS_PER_METRE).ceil())
	var pixels := PackedByteArray()
	pixels.resize(size.x*size.y)
	for p in points:
		var center := (p-area.position)/area.size*Vector2(size)-Vector2(.5,.5)
		var x := roundi(center.x)
		var y := roundi(center.y)
		for row in range(maxi(0,y-3),mini(size.y,y+4)):
			for col in range(maxi(0,x-3),mini(size.x,x+4)):
				var weight := maxf(0.,1.-center.distance_squared_to(Vector2(col,row))/12.25)
				var index := row*size.x+col
				pixels[index] = mini(255,pixels[index]+roundi(190.*weight*weight))
	mask = Image.create_from_data(size.x,size.y,false,Image.FORMAT_L8,pixels)
	if _elapsed>=MIX_SECONDS and points.size()==capacity:
		mask.fill(Color.WHITE)
	revision += 1
