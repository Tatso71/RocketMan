extends RefCounted

const HEAL_DELAY := .85
const HEAL_TIME := 1.15
static func wound(e: Dictionary,capacity: int) -> bool:
	e.wounds = remaining_damage(e)+1.
	e.heal = 0.
	return e.wounds>=capacity

static func recover(e: Dictionary,dt: float) -> void:
	if e.wounds>0.:
		e.heal += dt
		if e.heal>=HEAL_DELAY+HEAL_TIME:
			e.wounds = 0.

static func remaining_damage(e: Dictionary) -> float:
	return e.wounds*(1.-clampf((e.heal-HEAL_DELAY)/HEAL_TIME,0.,1.))
