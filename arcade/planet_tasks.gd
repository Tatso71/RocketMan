extends RefCounted
## Independent task cards. Each card opens for five seconds on a new phase or click.
const OPEN_SECONDS := 5.
const CHECK_SECONDS := 1.4
const TAB_HEIGHT := 30.
const CARD_HEIGHT := 82.5
const GAP := 7.
const WIDTH := 264.
const Comms = preload("res://arcade/robbie_comms.gd")
var entries := {}
var order: Array = []
var hits := {}

func update(tasks: Array, now: float) -> void:
	order.clear()
	for task: Dictionary in tasks:
		var id: String = task.id
		order.append(id)
		if not entries.has(id) or entries[id].phase!=task.phase:
			var complete: bool = entries.has(id) and task.phase>entries[id].phase
			entries[id] = {"phase":task.phase,"pinned":task.get("pinned",false),
				"until":now+OPEN_SECONDS,"celebrate_until":now+CHECK_SECONDS if complete else -1.}
	for id in entries.keys():
		if not order.has(id):
			entries.erase(id)

func expanded(id: String, now: float) -> bool:
	return entries.has(id) and (entries[id].pinned or now<entries[id].until)

func completion(id: String, now: float) -> float:
	if not entries.has(id) or entries[id].celebrate_until<=now:
		return -1.
	return maxf(0.,1.-(entries[id].celebrate_until-now)/CHECK_SECONDS)

func at(point: Vector2) -> String:
	for id: String in hits:
		if entries.has(id) and not entries[id].pinned and hits[id].has_point(point):
			return id
	return ""

func toggle(id: String, now: float) -> void:
	if entries.has(id) and not entries[id].pinned:
		entries[id].until = now if expanded(id,now) else now+OPEN_SECONDS

func draw(h, tasks: Array, now: float, y: float, comms: Comms) -> void:
	hits.clear()
	for task: Dictionary in tasks:
		var id: String = task.id
		var opened := expanded(id,now)
		var gem: String = task.get("gem","")
		var width := WIDTH if opened else 170.
		var bounds := Rect2(18.,y,width,CARD_HEIGHT if opened else TAB_HEIGHT)
		hits[id] = bounds
		if opened:
			comms.bounds = bounds
			var progress := completion(id,now)
			var shift := comms.completion_shift(progress) if task.get("pinned",false) else 0.
			comms.draw_task(h,task.lines,progress,&"ROBBIE",shift,gem)
			if progress>=0.:
				comms.check_mark(h,bounds.end+Vector2(shift-12.,-12.),progress,8.)
		else:
			h.box(bounds,8.,Comms.GLASS)
			h.box(bounds.grow(-1.5),7.,Color("15364b"))
			h.draw_line(bounds.position+Vector2(5.,6.),Vector2(bounds.position.x+5.,bounds.end.y-6.),Comms.LINE_COLOR,2.,true)
			var label_position := bounds.position+Vector2(14.,TAB_HEIGHT*.5)
			if not gem.is_empty():
				h.jewel(label_position+Vector2(9.,0.),9.,1.1,gem)
				label_position.x += 24.
			comms._text(h,task.short,label_position,14)
		if not task.get("pinned",false):
			var arrow := Vector2(bounds.end.x-17.,bounds.position.y+15. if opened else bounds.get_center().y)
			var dy := 3. if opened else -3.
			h.draw_polyline(PackedVector2Array([arrow+Vector2(-5.,dy),arrow-Vector2(0.,dy),arrow+Vector2(5.,dy)]),Comms.TEXT_COLOR,1.8,true)
		y = bounds.end.y+GAP
