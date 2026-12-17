extends RefCounted
## Paid supplies stay separate from the cargo still at risk on this trip.
const SIZE := 3
const KEYS := ["Z","X","C"]
const PAD := ["X","Y","B"]
const CLOAK_SECONDS := 8.
const RECALL_SECONDS := 2.5
const RECIPES := {
	"cloak":{"name":"Mimetismo","cost":4,"icon":"belt_cloak","short":"Mimetismo",
		"effect":"I blob ti perdono di vista per 8 s. Restano pericolosi al contatto."},
	"recall":{"name":"Richiamo","cost":7,"icon":"belt_recall","short":"Richiamo",
		"effect":"Resta fermo a terra all’asciutto per 2,5 s. Torni alla nave con il carico."},
	"heal":{"name":"Ricarica totale","cost":8,"icon":"belt_heal","short":"Ricarica",
		"effect":"Ripristina tutti e tre i cuori. Usala quando sei ferito."},
}
var slots: Array[String] = ["","",""]
var stock := {"cloak":0,"recall":0,"heal":0}
var cloak := 0.
var recall := 0.
var arriving := false

func count() -> int:
	return SIZE-slots.count("")

func issue(s, kind: String) -> String:
	if not s.at_ship() or s.ended or not RECIPES.has(kind):
		return "Serve il laboratorio della nave"
	if kind=="recall" and slots.has(kind):
		return "Puoi portare un solo Richiamo"
	if count()==SIZE:
		return "Cintura piena. Seleziona un oggetto per riporlo a bordo."
	if stock[kind]==0 and s.diamond_balance<RECIPES[kind].cost:
		return s.Gems.missing(RECIPES[kind].cost-s.diamond_balance)
	return ""

func equip(s, kind: String) -> bool:
	if not issue(s,kind).is_empty():
		return false
	if stock[kind]>0:
		stock[kind] -= 1
	else:
		s._pay_lab(RECIPES[kind].cost)
	slots[slots.find("")] = kind
	return true

func store(s, slot: int) -> bool:
	if s.ended or not s.at_ship() or slot<0 or slot>=SIZE or slots[slot].is_empty():
		return false
	stock[slots[slot]] += 1
	slots[slot] = ""
	return true

func reset_effects() -> void:
	cloak = 0.
	recall = 0.
	arriving = false

func _can_recall(s) -> bool:
	return s.grounded and not s.swimming and not s.at_ship() and not s.world.shower(s.pos) \
		and not s.world.wet(s.pos-Vector2(0,s.HALF.y-.035)) and s.vel.length_squared()<.01

func use(s, slot: int) -> void:
	if s.ended or arriving or slot<0 or slot>=SIZE:
		return
	if recall>0.:
		cancel_recall(s)
		return
	match slots[slot]:
		"cloak":
			if cloak>0.:
				s.emit("belt",s.pos,"Mimetismo già attivo")
				return
			cloak = CLOAK_SECONDS
			s.emit("cloak",s.pos)
		"heal":
			if s.hearts>=s.MAX_HEARTS:
				s.emit("belt",s.pos,"Hai già tutti i cuori")
				return
			var restored: float = s.MAX_HEARTS-s.hearts
			s.hearts = s.MAX_HEARTS
			s.emit("heal",s.pos,restored)
		"recall":
			if not _can_recall(s):
				s.emit("belt",s.pos,"Sei già alla nave" if s.at_ship() else "Fermati a terra, all’asciutto")
				return
			recall = RECALL_SECONDS
			s.emit("calling",s.pos)
			return # Spend only after the last damage check of the final tick.
		_:
			s.emit("belt",s.pos,"Posto libero   ·   Crea un oggetto a bordo")
			return
	slots[slot] = ""

func cancel_recall(s) -> void:
	if recall>0.:
		recall = 0.
		s.emit("belt",s.pos,"Richiamo interrotto   ·   Oggetto conservato")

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
	slots[slots.find("recall")] = ""
	arriving = true
	s.pos = s.START
	s.buddy = s.pos+Vector2(-1.65*s.facing,.46)
	for f in s.friends:
		if s.transporting(f.kind) or f.kind in s.squad:
			f.p = s.buddy
	s.emit("arrive",s.pos)
