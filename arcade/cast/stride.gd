extends RefCounted

## Each pair of footprints repeats after two steps. The horizontal path is
## expressed in world metres. Torso movement and facing never move a footprint.
const STEP := .84
const SUPPORT := .178
const SWING := 2.*(STEP-SUPPORT)
const REST := .115

var boot_offset := .042
var feet := [Vector3.ZERO,Vector3.ZERO] # world x, lift above ground, boot pitch
var bounce := 0.
var squeeze := 0.
var counter := 0.
var lean := 0.
var _last_x := 0.
var _last_t := -1.
var _side := 1.
var _active := false
var _origin := 0.
var _start := 0.
var _travel := 0.
var _stop := -1.
var _release := [Vector3.ZERO,Vector3.ZERO]
var _last_pose := Vector4.ZERO

func reset() -> void:
	_active = false
	_last_t = -1.

func _neutral(i: int, x: float, side: float, unit: float) -> Vector3:
	return Vector3(x+(boot_offset+.173*(2*i-1))*unit*side,0.,0.)

func advance(t: float, x: float, side: float, unit: float, velocity: float) -> bool:
	var dx := x-_last_x
	if _last_t<0. or absf(dx)>1.5 or t<_last_t or (t==_last_t and not is_zero_approx(dx)):
		_last_t = t
		_last_x = x
		_side = side
		_active = false
		return false
	if t==_last_t and is_zero_approx(dx):
		return _active
	_last_t = t
	if absf(dx)>.00001:
		if not _active or _stop>=0.:
			# Start the push on the leading sole, wherever it was at rest.
			_start = _last_x
			for i in 2:
				_release[i] = feet[i] if _active else _neutral(i,_start,_side,unit)
			var lead := 1 if dx*_side>=0. else 0
			_origin = _release[lead].x-STEP*lead
			_active = true
			_stop = -1.
			_travel = 0.
		_travel += absf(dx)
		_run(x,side,unit,velocity)
	elif _active:
		_settle(t,x,side,unit)
	_side = side
	_last_x = x
	return _active

func _run(x: float, side: float, unit: float, velocity: float) -> void:
	var push := smoothstep(.0,.27,_travel)
	var energy := push*clampf(absf(velocity)/6.8,.0,1.)
	var phase := (x-_origin)/STEP
	var pulse := cos(phase*TAU)
	# Compress through support, then rebound between the contacts.
	bounce = energy*(.037-.055*pulse)
	squeeze = energy*(.009+.035*cos(phase*TAU-.35))
	counter = .68*energy*side*sin(phase*PI)
	lean = energy*side*signf(velocity)
	for i in 2:
		var offset := fposmod(x-_origin-i*STEP+SUPPORT,2.*STEP)-SUPPORT
		var u := clampf((offset-SUPPORT)/SWING,0.,1.)
		var arc := sin(u*PI)
		# Stationary through toe-off. A smooth sweep brings the same boot
		# down two steps ahead, with zero horizontal velocity at touchdown.
		var target := x-offset+2.*STEP*smoothstep(0.,1.,u)
		var pitch := arc*(-.19-.47*side*cos(PI*u))
		var lift := unit*(.123+.078*energy)*arc*arc
		var foot := Vector3(target,lift,pitch)
		feet[i] = _release[i].lerp(foot,push)

func _settle(t: float, x: float, side: float, unit: float) -> void:
	if _stop<0.:
		_stop = t
		_last_pose = Vector4(bounce,squeeze,counter,lean)
		for i in 2:
			_release[i] = feet[i]
	var u := minf(1.,(t-_stop)/REST)
	var rest := smoothstep(.0,1.,u)
	var pose := _last_pose*(1.-rest)
	bounce = pose.x
	squeeze = pose.y
	counter = pose.z
	lean = pose.w
	for i in 2:
		var neutral := _neutral(i,x,side,unit)
		feet[i] = _release[i].lerp(neutral,rest)
		# Pick up the boot before returning it to the idle stance.
		feet[i].y += sin(PI*u)*minf(.084,absf(neutral.x-_release[i].x)*.58)
	_active = u<1.
