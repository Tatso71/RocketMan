extends RefCounted
## One local clock per cluster. No delayed callbacks survive a second approach.
const LIFT := .07
const HIDE := .20
const DELAY := .40
const BEAT := .50
const POP := .42
const ORDER := [0,2,1]
const HEIGHTS := Vector3(24,39,18)

var heights := HEIGHTS
var power := 1.
var sinking := false
var elapsed := DELAY + 2. * BEAT + POP + .1
var start := HEIGHTS
var initial_power := 1.

func advance(hide: bool, dt: float) -> void:
	if hide and not sinking:
		sinking = true
		start = heights
		initial_power = power
		elapsed = 0.
	elapsed += dt
	if sinking:
		var lift := smoothstep(0.,LIFT,elapsed)
		var drop := smoothstep(LIFT,HIDE,elapsed)
		for j in 3:
			heights[j] = (start[j]+6.*lift)*(1.-drop) if start[j]>0. else 0.
		power = initial_power*(1.-drop)
		if hide or elapsed<HIDE:
			return
		sinking = false
		elapsed -= HIDE
	power = 0.
	for j in 3:
		var age: float = elapsed-DELAY-ORDER[j]*BEAT
		if age<0.:
			heights[j] = 0.
			continue
		var rise := smoothstep(0.,POP*.65,age)
		var settle := smoothstep(POP*.65,POP,age)
		heights[j] = (HEIGHTS[j]+4.)*rise-4.*settle
		power += 1./3.

func debris(h, base: Vector2) -> void:
	if sinking:
		if initial_power>0.:
			_burst(h,base,elapsed-.13,10)
	elif elapsed<DELAY+2.*BEAT+.35:
		for j in 3:
			_burst(h,base+Vector2((j-1)*8,0),elapsed-DELAY-ORDER[j]*BEAT,4)

# Short ballistic arcs drawn only during a burst, with no particle nodes.
func _burst(h, p: Vector2, age: float, count: int) -> void:
	if age<0. or age>.35:
		return
	var t := age/.35
	h.halo(p-Vector2(0,8*t),12.+22.*t,Color(.78,.62,1.,.58*(1.-t)))
	for k in count:
		var side := 1. if k%2 else -1.
		var v := Vector2(side*(38.+k*8.),-85.-float(k*37%85))
		var at := p+v*age+Vector2(0,485.*age*age)
		if at.y>p.y:
			continue
		var a := Vector2.from_angle(k+age*side*13.)*(2.+k%3)
		var b := a.orthogonal()*.72
		h.fill_shape([at-a,at+b,at+a,at-b],Color("9985bc"))
		h.fill_shape([at-a,at+b,at+a*.4],Color("dfd0fb"))
