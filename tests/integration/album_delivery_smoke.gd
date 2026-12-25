extends SceneTree
const Rush = preload("res://arcade/rush.gd")

func _initialize():
	run.call_deferred()

func run():
	var g = preload("res://arcade/album/viridia_trial.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.advance_passage(3.)
	var s = g.s
	for i in 120:
		s.tick(1./60.,Vector2.RIGHT,Vector2.RIGHT,false,false,false,false,false)
		if s.pos.x>=-1.:
			break
	assert(not s.pack_visible() and s.pack_bubble.is_empty())
	s.belt.levels.sonar = 1
	assert(not s.set_sonar_target(s.PACK_ICON))
	s.belt.levels.sonar = 2
	s.belt.use(s,0)
	assert(s.signals().size()==1 and s.signals()[0].p==s.pack_origin)
	for i in 6:
		s.shatter(s.pack_origin,.6,Vector2.DOWN,Rush.Burrow.Tool.RAY)
		if s.pack_visible():
			break
	assert(s.pack_visible())
	for i in 90:
		s.tick(1./60.,Vector2.ZERO,Vector2.DOWN,false,false,false,false,false)
		if i==15:
			assert(s.pack_bubble.is_empty() and s.pack_position().y>s.pack_origin.y+.6)
			assert(s.signals()[0].p==s.pack_position())
		if s.pack_bubble:
			break
	assert(s.signals().is_empty())
	assert(s.pack_bubble and s.cargo_used()==1)
	s.thief._take(s,{"arrival":0.,"p":s.pack_bubble.p})
	assert(s.thief.cargo.has("cards") and not s.pack_visible())
	s.thief.release(s,{"p":s.pos})
	s.thief.recover(s)
	assert(s.pack_bubble)
	s._lose_cargo()
	assert(s.pack_visible())
	s.gas_cargo.append({"color":1,"amount":50})
	for i in 100:
		s.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
	assert(s.pack_visible() and s.pack_drop.has("floor_y"))
	var floated = s.pack_position()
	for i in 20:
		s.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
	assert(absf(s.pack_position().y-floated.y)>.001)
	s.gas_cargo.clear()
	s.collect_pack()
	for i in 45:
		s.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
		if s.grounded:
			break
	s.collect_pack()
	for i in 120:
		s.tick(1./60.,Vector2.LEFT,Vector2.LEFT,i==0,true,false,false,false)
		if s.at_ship():
			break
	g.board()
	g.advance_passage(3.)
	assert(g.reveal and s.delivered_cards.size()==3 and not s.pack_visible())
	var r = g.reveal
	r.set_process(false)
	r._process(3.1)
	r.action()
	for i in 3:
		r._process(1.3)
	r.action()
	await process_frame
	assert(g.reveal==null and g.hud.visible and g.camera.current and s.cargo_used()==0)
	g.queue_free()
	await create_timer(.65).timeout
	print("Album delivery OK")
	quit()
