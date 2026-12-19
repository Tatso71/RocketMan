extends RefCounted
## The contaminated suit's enveloping vapour. The nine reusable billboards
## sample one baked texture atlas; there is no per-frame texture generation.
const Rush = preload("res://arcade/rush.gd")
const Atlas = preload("res://arcade/cast/suit_smoke_sprites.res")
const TILE := 128.
# Offsets and sizes in HUD pixels, in the approved Mantello arrangement.
const PUFFS := [
	[Vector2(-30,15),Vector2(51,43),-.25,.78],
	[Vector2(-28,-7),Vector2(58,50),.44,.84],
	[Vector2(-32,-29),Vector2(66,55),-.16,.78],
	[Vector2(-27,-48),Vector2(66,58),.38,.76],
	[Vector2(-12,-64),Vector2(63,59),-.3,.49],
	[Vector2(22,16),Vector2(42,30),.4,.58],
	[Vector2(27,-5),Vector2(54,39),-.23,.73],
	[Vector2(19,-27),Vector2(46,37),.55,.49],
	[Vector2(13,17),Vector2(32,26),-.1,.37],
]
var active := false
var tint := Color.TRANSPARENT
var strength := 0.
var elapsed := 0.
var facing := 1.
var drift := 0.
var space := Rect2()

func update(s: Rush, dt: float, allowed: bool, scale_px: float) -> void:
	var visible := allowed and s.stain>.02 and s.chemical>0 and not s.washing and not s.swimming and not s.ended
	if not visible:
		active = false
		elapsed = 0.
		return
	if not active:
		facing = s.facing
		drift = 0.
	active = true
	tint = Rush.GAS_TINT[s.chemical]
	strength = smoothstep(.02,.85,s.stain)
	elapsed += dt
	var blend := 1.-exp(-7.*dt)
	facing = lerpf(facing,s.facing,blend)
	drift = lerpf(drift,clampf(-s.vel.x*2.1,-18.,18.),blend)
	# Four short grid queries for the entire cloud, rather than one per sprite.
	# In the one-metre shafts the same vapour contracts to the available space.
	var reach := 2.2
	var left := s.world.reach(s.pos,Vector2.LEFT,reach)*scale_px
	var right := s.world.reach(s.pos,Vector2.RIGHT,reach)*scale_px
	var above := s.world.reach(s.pos,Vector2.DOWN,reach)*scale_px
	var below := s.world.reach(s.pos,Vector2.UP,reach)*scale_px
	space = Rect2(Vector2(-left,-above),Vector2(left+right,above+below))

func draw(h, origin: Vector2) -> void:
	if not active or space.size.x<1. or space.size.y<1.:
		return
	for i in PUFFS.size():
		var puff: Array = PUFFS[i]
		var age := fposmod(elapsed/(1.55+.24*(i%3))+.16*i+.13,1.)
		var fade := smoothstep(0.,.14,age)*(1.-smoothstep(.68,1.,age))
		var offset: Vector2 = puff[0]
		offset.x = offset.x*facing+drift*(.35+.65*age)+sin(age*TAU+i)*3.
		offset.y -= 9.*age
		var size: Vector2 = puff[1]*lerpf(.72,1.15,strength)*lerpf(.85,1.15,age)
		var angle: float = puff[2]*facing+.28*sin(age*TAU+i)
		var axis := Vector2(absf(cos(angle)),absf(sin(angle)))
		var extent := Vector2(size.dot(axis),size.dot(Vector2(axis.y,axis.x)))
		var fit := minf(1.,minf(space.size.x/extent.x,space.size.y/extent.y))
		size *= fit
		extent *= fit
		offset = offset.clamp(space.position+extent*.5,space.end-extent*.5)
		var color := tint.lerp(Color.WHITE,.16)
		color.a = float(puff[3])*.82*fade*lerpf(.16,1.,strength)*lerpf(.45,1.,fit)
		h.draw_set_transform(origin+offset,angle,Vector2.ONE)
		h.draw_texture_rect_region(Atlas,Rect2(-size*.5,size),Rect2(Vector2((i+1)%4*TILE,0),Vector2.ONE*TILE),color,false,true)
	h.draw_set_transform(Vector2.ZERO)
