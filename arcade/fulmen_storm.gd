extends RefCounted
## Seconds since each strike, in sky order (left, centre, right).
const PERIOD := 19.4
const HITS := [Vector2(.68,0),Vector2(5.34,1),Vector2(8.2,2),Vector2(12.24,0),Vector2(15.84,1),Vector2(16.32,2)]

# Keep the introductory flash and the double strike intact. Only stretch pauses.
static func strike(at: float, period: float) -> float:
	var last: float = HITS[-2].x
	return at+(period-PERIOD)*(minf(at,last)-HITS[0].x)/(PERIOD-.48)

static func ages(time: float, period := PERIOD) -> Vector3:
	var result := Vector3.ONE*period
	var phase := fposmod(time,period)
	for hit: Vector2 in HITS:
		var channel := int(hit.y)
		result[channel] = minf(result[channel],fposmod(phase-strike(hit.x,period),period))
	return result

# Robbie waits for the sky flash and its echo.
const FLASH_END := .38

# Send the same moving fronts to rock and ladder materials.
const SPEED := 7.0
const DELAY := .65
const TRAIL := 4.2 # Last lit metre in storm_envelope().

# No down arrows in a gap too short for the whole climb. Check every
# scheduled hit, including the double strike and the wrap to the next cycle.
static func descent_window(time: float, depth: float, climb_speed: float, period := PERIOD) -> float:
	var elapsed := period
	for hit: Vector2 in HITS:
		var since := fposmod(time-strike(hit.x,period)-DELAY,period)
		if period-since<depth/climb_speed+.45:
			return -1.
		elapsed = minf(elapsed,since)
	return elapsed-(depth+TRAIL)/SPEED

static func fronts(time: float, period := PERIOD) -> Vector3:
	return (ages(time,period)-Vector3.ONE*DELAY)*SPEED

# Each visor responds only as the live front passes its own ladder.
static func ladder_pulse(waves: Vector3, ladders: Dictionary, foot: Vector2i) -> float:
	var pulse := 0.
	var top := -foot.y-preload("res://arcade/fulmen_mine.gd").height(foot)
	for channel in 3:
		var depth := waves[channel]
		if depth<top or depth>=-foot.y:
			continue
		var rung := Vector2i(foot.x,-floori(depth)-1)
		if not ladders.has(rung):
			continue
		var fade := smoothstep(0.,.42,depth-top)*smoothstep(0.,.55,-foot.y-depth)
		pulse = maxf(pulse,fade*(.81+.17*sin(depth*4.4)))
	return pulse

# Only the leading edge is live. Compare both positions to account for climbing.
static func crosses(time: float, dt: float, previous_y: float, y: float, period := PERIOD) -> bool:
	var waves := fronts(time,period)
	for channel in 3:
		if waves[channel] >= maxf(0.,-y) and waves[channel]-SPEED*dt < maxf(0.,-previous_y):
			return true
	return false
