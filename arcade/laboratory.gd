extends RefCounted

const Belt = preload("res://arcade/belt.gd")
const BELT := 2
const LAUNCH := 1
const ROWS := 4
const TRACK := Rect2(1028,156,18,397)
const GREEN := Color("58f49a")
const ICE := Color("a9cee8")

static func open(h, slot: int) -> void:
	h.belt_slot = slot
	h.belt_top = 0
	h.belt_pan = 0.
	h.belt_drag = false
	h.page = "belt"
	h.notice = ""
	h.upgrade_kind = ""
	h.selected = 0

static func _close(h) -> void:
	h.page = "expedition_ship" if h.s.expedition_enabled else "lab"
	h.selected = h.board.SLOT_IDS[h.belt_slot]
	h.belt_slot = -1
	h.upgrade_kind = ""
	h.notice = ""

static func labels(h) -> Array:
	var belt: Belt = h.s.belt
	if not belt.unlocked[h.belt_slot]:
		return ["Indietro","Sblocca"]
	if h.upgrade_kind:
		return ["Indietro","Potenzia"]
	var items: Array = h.belt_items()
	return ["Indietro"]+items+items.map(func(item): return "+"+item)+(["Ricarica"] if belt.found.has("recall") else [])

static func button(h, i: int) -> Rect2:
	var n: int = h.belt_items().size()
	if not h.s.belt.unlocked[h.belt_slot] or h.upgrade_kind:
		return Rect2(360 if i==0 else 656,434,264,50)
	var y := 360.-ROWS*51.
	if i==0:
		return Rect2(740,y+ROWS*102+18,280,46)
	if i>n*2:
		return Rect2(260,y+ROWS*102+18,300,46)
	var row: int = (i-1)%n-h.belt_top
	if row<0 or row>=ROWS:
		return Rect2()
	if i>n:
		return Rect2(956,y+row*102+13,64,64)
	return Rect2(260,y+row*102,678,91)

static func _scroll(h, top: int) -> void:
	var n: int = h.belt_items().size()
	h.belt_top = clampi(top,0,maxi(0,n-ROWS))
	if h.selected>0 and h.selected<=n*2 and not button(h,h.selected).has_area():
		h.selected = 0
	h.queue_redraw()

static func scroll_input(h, event: InputEvent) -> bool:
	if h.upgrade_kind or not h.s.belt.unlocked[h.belt_slot] or h.belt_items().size()<=ROWS:
		return false
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if not event.pressed:
				h.belt_drag = false
				return false
			h.belt_drag = TRACK.has_point(event.position)
			if h.belt_drag:
				var pos: float = (event.position.y-TRACK.position.y)/TRACK.size.y*h.belt_items().size()
				h.belt_grab = pos-h.belt_top if pos>=h.belt_top and pos<=h.belt_top+ROWS else ROWS*.5
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if event.pressed:
				_scroll(h,h.belt_top+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
			return true
	elif event is InputEventPanGesture:
		h.belt_pan += event.delta.y
		var rows := int(h.belt_pan/2.)
		if rows:
			h.belt_pan -= rows*2.
			_scroll(h,h.belt_top+rows)
		return true
	if h.belt_drag and (event is InputEventMouseMotion or event is InputEventMouseButton):
		var n: int = h.belt_items().size()
		_scroll(h,roundi((event.position.y-TRACK.position.y)/TRACK.size.y*n-h.belt_grab))
		return true
	return false

static func navigate(h, dx: int, dy: int) -> int:
	var n: int = h.belt_items().size()
	var i: int = h.selected
	if labels(h).size()==1:
		return 0
	if labels(h).size()==2:
		return 1-i
	if i==0 or i>2*n:
		if dx: return 2*n+1 if i==0 and h.s.belt.found.has("recall") else 0
		_scroll(h,n-ROWS if dy<0 else 0)
		return n if dy<0 else 1
	if dx: return i+n if i<=n else i-n
	if (i-1)%n+dy not in range(n): return 0
	var row := (i-1)%n+dy
	if row<h.belt_top or row>=h.belt_top+ROWS:
		_scroll(h,row if dy<0 else row-ROWS+1)
	return i+dy

static func activate(g, i: int) -> void:
	var h = g.hud
	var s = g.s
	var belt: Belt = s.belt
	var slot: int = h.belt_slot
	var items: Array = h.belt_items()
	h.notice = ""
	if i==0:
		if h.upgrade_kind:
			h.selected = items.find(h.upgrade_kind)+items.size()+1
			h.upgrade_kind = ""
		else:
			_close(h)
	elif not belt.unlocked[slot]:
		if belt.unlock(s,slot):
			g.audio.play("upgrade")
			open(h,slot)
		else:
			h.notice = "Saldo insufficiente"
	elif h.upgrade_kind:
		if belt.upgrade(s,h.upgrade_kind):
			g.audio.play("upgrade")
			h.selected = items.find(h.upgrade_kind)+items.size()+1
			h.upgrade_kind = ""
			h.notice = "Potenziamento installato"
		else:
			h.notice = "Saldo insufficiente"
	elif items.is_empty():
		return
	elif i>items.size()*2:
		h.notice = belt.recharge(s)
	elif i<=items.size() and belt.slots[slot]==items[i-1]:
		belt.store(s,slot)
		_close(h)
	elif not belt.available(s,items[(i-1)%items.size()]):
		h.notice = "Non disponibile su Ocra."
	elif i>items.size():
		var kind: String = items[i-items.size()-1]
		if belt.price(kind):
			h.upgrade_kind = kind
			h.selected = 0
		else:
			h.notice = "Livello massimo"
	else:
		var kind: String = items[i-1]
		if Belt.permanent(kind):
			h.notice = Belt.RECIPES[kind].effect
		elif not belt.slots.has(kind) and not belt.stock[kind]:
			if belt.replenish(s,kind):
				h.notice = "Ricaricato. Seleziona Monta per portarlo in missione."
				g.audio.play("upgrade")
			else:
				h.notice = "Saldo insufficiente"
		elif belt.equip(s,kind,slot):
			_close(h)

static func _action(h, i: int, caption: String, tint: Color) -> void:
	var r := button(h,i)
	var active: bool = h.selected==i
	h.box(r,12,h.YELLOW if active else tint)
	h.board._text(h,caption,r.get_center(),r.size.x-16,32 if caption=="+" else 17,h.INK)

static func draw_belt(h) -> void:
	var b: Belt = h.s.belt
	var slot: int = h.belt_slot
	var key: String = Belt.PAD[slot] if h.pad else Belt.KEYS[slot]
	var items: Array = h.belt_items()
	var popup: bool = not b.unlocked[slot] or not h.upgrade_kind.is_empty()
	var y: float = 240. if popup else 360.-ROWS*51.
	h.draw_rect(Rect2(0,0,1280,720),Color("000814cf"))
	h.board._frame(h,Rect2(228,y-72,824,popup_size(ROWS,popup)))
	var title := "GADGETS   /   "+key
	if popup:
		title = "SBLOCCA SLOT   /   "+key if not b.unlocked[slot] else Belt.RECIPES[h.upgrade_kind].name.to_upper()
	h.board._text(h,title,Vector2(470,y-34),420,24,h.MINT)
	h.jewel(Vector2(848,y-34),13.,1.1,"blue")
	h.board._text(h,"Saldo  %d"%h.s.diamond_balance,Vector2(937,y-34),145,18)
	if popup:
		var kind: String = h.upgrade_kind
		var cost: int = Belt.SLOT_COST[slot]
		var action := "Sblocca"
		if kind:
			cost = b.price(kind)
			action = "Potenzia"
			var level: int = b.levels[kind]
			h.draw_texture_rect(h.belt_icons[kind],Rect2(603,231,74,74),false)
			for j in 2:
				h.board._text(h,"Liv. %d    %s"%[level+j,b.description(kind,level+j)],Vector2(640,331+j*36),738,20,GREEN if j else ICE)
		else:
			h.board._text(h,"Un posto in più per le tue missioni",Vector2(640,290),700,26)
			h.board._text(h,"Spostare un gadget tra gli slot è gratuito.",Vector2(640,343),700,19,ICE)
		_action(h,1,"%s   ·   %d blu"%[action,cost],GREEN)
		h.board._text(h,h.notice if h.notice else _warning(h,cost),Vector2(640,406),730,16,h.YELLOW)
	else:
		for j in range(h.belt_top,mini(h.belt_top+ROWS,items.size())):
			_row(h,j,items[j])
		if items.is_empty():
			h.board._text(h,"Ancora nessun gadget",Vector2(640,312),700,26)
			h.board._text(h,"Trovali in missione e riporta le bolle alla nave.",Vector2(640,355),720,19,ICE)
		elif items.size()>ROWS:
			var unit := TRACK.size.y/items.size()
			h.box(TRACK.grow(-5),4,Color("284764"))
			h.box(Rect2(TRACK.position+Vector2(5,unit*h.belt_top),Vector2(8,unit*ROWS)),4,h.MINT)
			h.title("%d–%d / %d"%[h.belt_top+1,h.belt_top+ROWS,items.size()],Vector2(650,132),16,ICE,0,false)
		var text: String = "" if items.is_empty() else h.notice if h.notice else "Montaggio gratuito. I gadget sostituiti restano a bordo."
		if not h.notice and h.selected in range(1,items.size()+1):
			var kind: String = items[h.selected-1]
			if not b.available(h.s,kind) and b.slots[slot]!=kind:
				text = "Non disponibile su Ocra."
			elif not b.slots.has(kind) and not b.stock[kind]:
				text = _warning(h,Belt.RECIPES[kind].cost)
		if b.found.has("recall"):
			_action(h,2*items.size()+1,"Teletrasporto   ·   %s"%b.charge_label() if b.charges else "Ricarica teletrasporto   ·   %d blu"%Belt.RECIPES.recall.cost,ICE)
		h.board._text(h,text,Vector2(640,y+ROWS*102+89),750,16,h.YELLOW)
	_action(h,0,"Indietro",h.MINT)

static func _warning(h, cost: int) -> String:
	if h.s.diamond_balance<cost: return "Saldo insufficiente"
	if h.s.expedition_enabled and h.s.diamond_balance-cost<h.s.blue_available:
		return "Dopo la spesa resteranno %d diamanti blu per l’obiettivo."%(h.s.diamond_balance-cost)
	return "Saldo dopo la spesa   ·   %d blu"%(h.s.diamond_balance-cost)

static func popup_size(n: int, popup: bool) -> float:
	return 348. if popup else 102.*n+188.

static func _row(h, j: int, kind: String) -> void:
	var b: Belt = h.s.belt
	var recipe: Dictionary = Belt.RECIPES[kind]
	var r := button(h,j+1)
	var p := r.position
	var level: int = b.levels[kind]
	var src := b.slots.find(kind)
	var action := "Monta" if b.stock[kind] else "Ricarica · %d blu"%recipe.cost
	if Belt.permanent(kind):
		action = "Permanente · attivo"
	elif src==h.belt_slot:
		action = "Smonta"
	elif src>=0:
		action = "Sposta da "+(Belt.PAD[src] if h.pad else Belt.KEYS[src])
	if src!=h.belt_slot and not b.available(h.s,kind): action = "Bloccato su Ocra"
	h.board._frame(h,r,h.YELLOW if h.selected==j+1 else Color("367794"))
	h.draw_texture_rect(h.belt_icons[kind],Rect2(p+Vector2(13,15),Vector2(60,60)),false)
	h.board._text(h,recipe.name,p+Vector2(215,23),270,19)
	h.board._text(h,action,p+Vector2(551,23),215,17,h.MINT)
	h.segment(p+Vector2(86,42),p+Vector2(659,42),Color("24516b"),1.5)
	var current := "Liv. %d  –  %s"%[level,b.description(kind,level)]
	h.board._text(h,current,p+Vector2(216,65),264,15,ICE)
	var next := "Livello massimo"
	if b.price(kind):
		next = "Liv. %d  –  %s"%[level+1,b.description(kind,level+1)]
		var center := p+Vector2(369,65)
		h.segment(center-Vector2(11,0),center+Vector2(11,0),GREEN,2.)
		for side in [-1,1]:
			h.segment(center+Vector2(11,0),center+Vector2(4,7*side),GREEN,2.)
	h.board._text(h,next,p+Vector2(525,65),267,15,GREEN)
	var plus: int = j+1+h.belt_items().size()
	if not b.available(h.s,kind):
		h.draw_texture_rect_region(h.board.ART,button(h,plus).grow(-14),Rect2(255,169,31,35))
	else:
		_action(h,plus,"+" if b.price(kind) else "MAX",GREEN if b.price(kind) else ICE)
