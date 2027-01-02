extends RefCounted
## Paid supplies stay separate from the cargo still at risk on this trip.
const SIZE := 3
const KEYS := ["Z","X","C"]
const PAD := ["X","Y","B"]
const SLOT_COST := [0,5,10]
const UPGRADE_COST := [5,10]
var unlocked := [true,false,false]
var levels := {"cloak":1,"recall":1,"heal":1,"magnet":1,"sonar":1,"lamp":1,"jetpack":1,"builder":1}
const CLOAK_SECONDS := 8.
const MAX_CHARGES := 3
var charges := 0
var found := {}
const JETPACK_REFILL := [3.2,2.6,2.1,1.7]
const JETPACK_COSTS := [5,10,15]
const RECALL_SECONDS := 2.5
const RECIPES := {
	"jetpack":{"permanent":true,"name":"Jetpack","cost":0,"icon":"jetpack","short":"Jetpack",
		"effect":"Tieni premuto il salto in aria per volare. Rilascia per ricaricare."},
	"cloak":{"name":"Mimetismo","cost":4,"icon":"belt_cloak","short":"Mimetismo",
		"effect":"I blob ti perdono di vista per 8 s. Restano pericolosi al contatto."},
	"recall":{"name":"Teletrasporto nave","cost":7,"icon":"belt_recall","short":"Nave",
		"effect":"Fermo all’asciutto per 2,5 s. Rientri con tutto il carico."},
	"heal":{"name":"Ricarica totale","cost":8,"icon":"belt_heal","short":"Ricarica",
		"effect":"Ripristina tutti e tre i cuori. Usala quando sei ferito."},
	"magnet":{"name":"Magnete","cost":0,"icon":"arcade_magnet","short":"Magnete",
		"effect":"Passivo. Estende di 0,60 m il raggio di raccolta mentre è equipaggiato."},
	"sonar":{"name":"Radar","cost":0,"icon":"radar","short":"Radar",
		"effect":"Mostra le distanze. Usa il tasto dello slot per cambiare bersaglio fra le scoperte dell’album."},
	"lamp":{"name":"Luce sul fucile","cost":0,"icon":"helmet_cell","short":"Luce",
		"effect":"Passiva. Aumenta il raggio della luce del fucile senza consumare cariche."},
	"builder":{"name":"Crea blocchi","cost":0,"icon":"blue_cube","short":"Blocchi",
		"effect":"Maiusc + clic o LT + X per posare un blocco al costo di un diamante blu."},
}
var slots: Array[String] = ["","",""]
var stock := {"cloak":0,"recall":0,"heal":0,"magnet":0,"sonar":0,"lamp":0,"jetpack":0,"builder":0}
var cloak := 0.
var recall := 0.
var arriving := false

func count() -> int:
	return SIZE-slots.count("")

func available(s, kind: String) -> bool:
	return RECIPES.has(kind) and not s.practice_enabled and (not s.expedition_enabled or kind in ["recall","magnet","sonar","lamp","jetpack"])

func unlock(s, slot: int) -> bool:
	if slot<0 or slot>=SIZE or unlocked[slot] or s.practice_enabled or s.ended or not s.at_ship():
		return false
	if s.diamond_balance<SLOT_COST[slot]:
		return false
	s._pay_lab(SLOT_COST[slot])
	unlocked[slot] = true
	return true

static func upgrade_prices(kind: String) -> Array:
	if kind=="builder":
		return []
	return JETPACK_COSTS if kind=="jetpack" else UPGRADE_COST

func price(kind: String) -> int:
	var level: int = levels[kind]
	var costs := upgrade_prices(kind)
	return costs[level-1] if level<=costs.size() else 0

func upgrade(s, kind: String) -> bool:
	if not found.has(kind) or not available(s,kind) or s.ended or not s.at_ship():
		return false
	var cost := price(kind)
	if cost==0 or s.diamond_balance<cost:
		return false
	s._pay_lab(cost)
	levels[kind] += 1
	return true

func cloak_seconds(level: int) -> float:
	return CLOAK_SECONDS+2.*(level-1)

func recall_seconds(level: int) -> float:
	return RECALL_SECONDS-.5*(level-1)

func lamp_range(level: int) -> float:
	return 5.2+1.5*level

func description(kind: String, level: int) -> String:
	match kind:
		"builder": return "1 blu per blocco · Maiusc + clic"
		"jetpack": return "Ricarica in %.1f s"%JETPACK_REFILL[level-1]
		"cloak": return "Invisibile ai Blob per %d s"%int(cloak_seconds(level))
		"recall": return "Rientro in %.1f s da fermo"%recall_seconds(level)
		"heal": return "Ripristina tutti i cuori" if level==1 else "Cura e scudo per %d s"%(level-1)
		"sonar": return ["Distanze e bersagli","+ nome specie e ricerca box","Tutte le creature"][level-1]
		"lamp": return "Luce a %.1f m"%lamp_range(level)
		"magnet": return "Raccolta a +%.2f m"%(.6*level)
	return ""

static func pickup_icon(kind: String) -> String:
	return RECIPES[kind].icon

static func pickup_name(kind: String) -> String:
	return RECIPES[kind].name

static func permanent(kind: String) -> bool:
	return RECIPES.get(kind,{}).get("permanent",false)

func discover(kind: String) -> bool:
	if not RECIPES.has(kind) or found.has(kind):
		return false
	found[kind] = true
	if permanent(kind):
		return true
	stock[kind] = 1
	if kind=="recall":
		charges = MAX_CHARGES
	return true

func replenish(s, kind: String) -> bool:
	if kind not in ["cloak","heal"]:
		return false
	if not found.has(kind) or not available(s,kind) or s.ended or not s.at_ship() or stock[kind] or slots.has(kind):
		return false
	var cost: int = RECIPES[kind].cost
	if s.diamond_balance<cost:
		return false
	s._pay_lab(cost)
	stock[kind] = 1
	return true

func equip(s, kind: String, slot: int) -> bool:
	if permanent(kind):
		return false
	if not found.has(kind) or not available(s,kind) or s.ended or not s.at_ship():
		return false
	if slot<0 or slot>=SIZE or not unlocked[slot] or slots[slot]==kind:
		return false
	var source := slots.find(kind)
	if source>=0:
		slots[source] = ""
	elif stock[kind]>0:
		stock[kind] -= 1
	else:
		return false
	if slots[slot]:
		stock[slots[slot]] += 1
	slots[slot] = kind
	return true

func store(s, slot: int) -> bool:
	if s.ended or not s.at_ship() or slot<0 or slot>=SIZE or slots[slot].is_empty():
		return false
	stock[slots[slot]] += 1
	slots[slot] = ""
	return true

func charge_label() -> String:
	return "%d/%d" % [charges,MAX_CHARGES]

func recharge(s) -> String:
	if not found.has("recall") or not available(s,"recall") or not s.at_ship() or s.ended or not (slots.has("recall") or stock.recall):
		return "Serve un teletrasporto a bordo"
	if charges>0:
		return "Cariche rimaste  ·  "+charge_label()
	var cost: int = RECIPES.recall.cost
	if s.diamond_balance<cost:
		return s.Gems.missing(cost-s.diamond_balance)+" per la ricarica"
	s._pay_lab(cost)
	charges = MAX_CHARGES
	return "Teletrasporto carico  ·  "+charge_label()

func reset_effects() -> void:
	cloak = 0.
	recall = 0.
	arriving = false

func _can_recall(s) -> bool:
	return s.grounded and not s.swimming and not s.at_ship() and not s.world.shower(s.pos) \
		and not s.world.wet(s.pos-Vector2(0,s.HALF.y-.035)) and s.vel.length_squared()<.01

func use(s, slot: int) -> void:
	if s.ended or s.captor or s.snare or arriving or slot<0 or slot>=SIZE:
		return
	if not unlocked[slot]:
		s.emit("belt",s.pos,"Slot bloccato · Sbloccalo a bordo")
		return
	if slots[slot] and not available(s,slots[slot]):
		s.emit("belt",s.pos,"Gadget non disponibile qui")
		return
	if slots[slot]=="sonar":
		var targets: Array = [s.ANIMALS]+s.album.found.keys()
		if s.pack_scan_enabled():
			targets.insert(1,s.PACK_ICON)
		var target: String = targets[(targets.find(s.sonar_target)+1)%targets.size()]
		if s.set_sonar_target(target):
			s.emit("belt",s.pos,"Radar · "+("Box figurine" if target==s.PACK_ICON else str(s.album.names.get(target,"Creature conosciute"))))
		return
	if slots[slot]=="builder":
		s.emit("belt",s.pos,"Crea blocchi · Maiusc + clic o LT + X")
		return
	if slots[slot]=="lamp":
		s.emit("belt",s.pos,"Torcia potenziata · "+description("lamp",levels.lamp))
		return
	if slots[slot]=="magnet":
		s.emit("belt",s.pos,"Magnete già attivo")
		return
	if recall>0.:
		cancel_recall(s)
		return
	match slots[slot]:
		"cloak":
			if cloak>0.:
				s.emit("belt",s.pos,"Mimetismo già attivo")
				return
			cloak = cloak_seconds(levels.cloak)
			s.emit("cloak",s.pos)
		"heal":
			if s.hearts>=s.MAX_HEARTS:
				s.emit("belt",s.pos,"Hai già tutti i cuori")
				return
			var restored: float = s.MAX_HEARTS-s.hearts
			s.hearts = s.MAX_HEARTS
			s.invulnerable = maxf(s.invulnerable,levels.heal-1.)
			s.emit("heal",s.pos,restored)
		"recall":
			if charges<=0:
				s.emit("belt",s.pos,"Teletrasporto scarico  ·  Ricaricalo a bordo")
				return
			if not _can_recall(s):
				s.emit("belt",s.pos,"Sei già alla nave" if s.at_ship() else "Fermati a terra, all’asciutto")
				return
			recall = recall_seconds(levels.recall)
			s.emit("calling",s.pos)
			return # Spend only after the last damage check of the final tick.
		_:
			s.emit("belt",s.pos,"Posto libero   ·   Apri Gadgets a bordo")
			return
	slots[slot] = ""

func cancel_recall(s) -> void:
	if recall>0.:
		recall = 0.
		s.emit("belt",s.pos,"Teletrasporto interrotto   ·   Carica conservata")

func advance(s, dt: float, interrupt: bool) -> void:
	if recall<=0.:
		return
	if interrupt or not _can_recall(s) or s.ended:
		cancel_recall(s)
		return
	recall -= dt
	if recall>.00001:
		return
	recall = 0.
	charges -= 1
	arriving = true
	s.pos = s.START
	s.buddy = s.pos+Vector2(-1.65*s.buddy_travel_dir,.46)
	s.reset_tail()
	s.ingredient_flights.clear()
	for vial in s.gas_cargo:
		vial.erase("p")
		vial.erase("follow_v")
	for bubble in s.parcels():
		bubble.erase("follow_v")
		bubble.p = s.buddy
	for f in s.friends:
		if s.transporting(f.kind) or f.kind in s.squad:
			f.erase("follow_v")
			f.p = s.buddy
	s.emit("arrive",s.pos)
