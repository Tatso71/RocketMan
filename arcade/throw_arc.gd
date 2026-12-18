extends RefCounted
## One fixed-step simulation for both the aiming dots and the flying capsules.
const HALF := Vector2(.17,.17)
const CHARGE_TIME := .86

static func launch(world, pos: Vector2, aim: Vector2, power: float, mode: int) -> Dictionary:
	var p := pos
	var direction := aim.normalized() if not aim.is_zero_approx() else Vector2.RIGHT
	var offset := direction*.82
	# Keep the muzzle offset even for a tap, while respecting nearby walls.
	for i in range(1,6):
		var next := pos+offset*(i/5.)
		if world.blocked(next,HALF):
			break
		p = next
	var charge := clampf(power,0.,1.)
	var v := direction*(1.+11.*charge)+Vector2(0.,.35+5.25*charge)
	return {"p":p,"v":v,"mode":mode,"bounces":0}

static func step(world, ball: Dictionary, dt: float) -> bool:
	var p: Vector2 = ball.p
	var v: Vector2 = ball.v
	var wet: bool = world.wet(p)
	if wet:
		v *= exp(-dt*2.)
	v.y = maxf(-16.,v.y-dt*(11. if wet else 22.))
	var next: Vector2 = world.slide(p,Vector2(v.x*dt,0),HALF)
	if absf(next.x-p.x-v.x*dt)>.0001:
		v.x *= -.56
	p = next
	next = world.slide(p,Vector2(0,v.y*dt),HALF)
	ball.p = next
	if absf(next.y-p.y-v.y*dt)>.0001:
		if v.y<0.:
			if ball.bounces>=2 or (absf(v.y)<4. and absf(v.x)<2.) or wet:
				ball.v = Vector2.ZERO
				return true
			ball.bounces += 1
			v.x *= .59
		v.y *= -.38
	ball.v = v
	return false
