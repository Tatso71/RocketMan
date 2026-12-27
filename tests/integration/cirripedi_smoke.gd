extends SceneTree
const Design=preload("res://arcade/editor/map_design.gd")
const Rush=preload("res://arcade/rush.gd")

func _initialize():
	run.call_deferred()

func run():
	var editor=load("res://arcade/editor/map_editor.tscn").instantiate()
	root.add_child(editor)
	await process_frame
	editor._load_planet(Design.WORLDS.find("Ferrum"))
	editor._restore({})
	editor._select_section(4)
	for i in 4:
		var cell:=Vector2i(-20+i*4,-12)
		editor.world.cells.erase(cell)
		editor.world.cells[cell-Rush.Hazard.Vent.NORMALS[i]]=Rush.Burrow.STONE
		editor.tool=editor.VENT+i%3
		editor.vent_times[0].value=1.2
		editor.vent_times[1].value=2.3
		editor.vent_times[2].value=i*.5
		editor._paint(cell,true,Vector2(cell)+Vector2(.5,.5)-Vector2(Rush.Hazard.Vent.NORMALS[i])*.4)
		editor._finish_stroke()
		assert(editor.world.vents.has(cell),editor.status.text)
	var patch=JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world)))
	editor._restore(patch)
	assert(editor.world.vents.size()==4)
	editor.tool=editor.NO_HAZARD
	editor._paint(Vector2i(-20,-12),true)
	editor._finish_stroke()
	assert(editor.world.vents.size()==3)
	editor._undo()
	assert(editor.world.vents.size()==4)
	var s=Rush.new("Ferrum",71,71,false,true,false,patch)
	var vents=s.hazards.filter(func(h):return h.vent!=null)
	assert(vents.size()==4)
	for i in 4:
		var v=vents[i].vent
		assert(v.variant==i%3 and v.normal==Vector2(v.NORMALS[i]))
		assert(is_equal_approx(v.duration,1.2) and is_equal_approx(v.pause,2.3) and is_equal_approx(v.delay,i*.5))
	assert(vents[1].vent.mouth.x<vents[1].origin.x)
	for hazard in vents:
		for tool in Rush.Burrow.Tool.values():
			assert(s.world.required_hits(hazard.support,tool,3)==0)
		var old_pos=s.pos
		var n=hazard.vent.normal
		var axis=n.abs().max_axis_index()
		s.pos=hazard.vent.mouth+n*2.
		var stop=hazard.vent.mouth[axis]+n[axis]*s.HALF[axis]
		assert(is_equal_approx(s._clip_shells(hazard.origin[axis],axis),stop))
		if n==Vector2.DOWN:
			var lip=hazard.vent.mouth
			s.pos=Vector2(lip.x-1.,hazard.origin.y+s.HALF.y)
			assert(s._clip_shells(lip.x+1.,0)<lip.x)
			s.pos.y=stop
			assert(s._clip_shells(lip.x+1.,0)==lip.x+1.)
		s.pos=old_pos
		var model=preload("res://arcade/cast/cirripede.gd").new(hazard.vent)
		model.sync(hazard.vent)
		assert(not model.jet.visible)
		var original=model.shell.transform
		hazard.step(s,hazard.vent.delay+.4)
		model.sync(hazard.vent)
		assert(model.jet.visible and hazard.vent.power==0.)
		assert(model.shell.transform==original)
		var tip=model.transform*(model.jet.position-Vector3.RIGHT*hazard.vent.reach*.5)
		assert((hazard.origin+Vector2(tip.x,tip.y)).is_equal_approx(hazard.vent.mouth))
		hazard.step(s,.85)
		model.sync(hazard.vent)
		assert(model.jet.visible and hazard.vent.power>.9 and model.shell.transform==original)
		hazard.step(s,1.)
		model.sync(hazard.vent)
		assert(not model.jet.visible and model.shell.transform==original)
		assert(model.plume.visible and hazard.vent.power==0.)
		hazard.step(s,.3)
		model.sync(hazard.vent)
		assert(not model.plume.visible)
		hazard.vent.clock=0.
		model.free()
	var h=vents[0]
	s.enemies.clear()
	s.loot.clear()
	s.pos=h.target_center()+Vector2.RIGHT
	s.aim=Vector2.LEFT
	for x in [-20,-19,-18]:
		for y in [-13,-12,-11]:
			s.world.cells.erase(Vector2i(x,y))
	h.step(s,h.vent.WARNING+.4)
	assert(h.vent.power>.9)
	h.step(s,1.)
	assert(h.vent.power==0.)
	s.lightning()
	assert(not h.gone)
	s._land_capsule({"mode":s.GAS,"p":s.pos})
	h.step(s,.01)
	assert(not h.vent.charred)
	s.gas_bursts.clear()
	s.cirripede_gas=1
	s._land_capsule({"mode":s.GAS+1,"p":s.pos})
	h.step(s,.01)
	assert(not h.vent.charred)
	s._land_capsule({"mode":s.GAS,"p":s.pos})
	h.step(s,.01)
	assert(h.vent.charred and not h.gone and h.vent.power==0.)
	assert(s.world.rooted(h.support))
	s.pulse_wait=0.
	s.lightning()
	assert(not s.world.rooted(h.support))
	assert(h.gone and s.loot.size() in [1,2,3])
	var count=s.loot.size()
	h.vent.hit(h,s)
	assert(s.loot.size()==count and s.loot[0].kind=="iron_ash")
	print("Cirripedi OK")
	quit()
