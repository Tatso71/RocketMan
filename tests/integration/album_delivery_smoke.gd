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
	var cell := Vector2i(-1,-1)
	var origin := Vector2(-.5,-.5)
	assert(s.active_target()==s.PACK_ICON and s.signals().size()==2)
	# Walk past the buried box, including the diagonal approach at one metre.
	var track := {}
	var placed: Array[Vector2] = []
	for i in 121:
		var player := Vector2(640,360)
		var target: Vector2 = player+Vector2(4.-i/15.,1.15)*g.hud.SCALE
		track = g.hud._pack_marker(player,target,placed,track,i/60.)
		var tip: Vector2 = track.p+track.dir*41.
		assert(tip.distance_to(target)>=35.-.001)
		assert(track.dir.dot(tip.direction_to(target))>.999)
		assert(track.p.distance_to(player)>60.)
	var second := Vector2i(2,-1)
	s.levels.cargo = 1
	s.world.sticker_packs.erase(second)
	s.set_sonar_target(s.ANIMALS)
	for i in 120:
		s.tick(1./60.,Vector2.RIGHT,Vector2.RIGHT,false,false,false,false,false)
		if s.pos.x>=-1.:
			break
	assert(s.world.cells.has(cell) and s.pack_bubbles.is_empty())
	s.belt.levels.sonar = 1
	assert(not s.set_sonar_target(s.PACK_ICON))
	s.belt.levels.sonar = 2
	s.belt.use(s,0)
	assert(s.signals().size()==1 and s.signals()[0].p==origin)
	for i in 6:
		s.shatter(origin,.6,Vector2.DOWN,Rush.Burrow.Tool.RAY)
		if not s.world.cells.has(cell) and not s.collected_packs.has(cell):
			break
	assert(not s.world.cells.has(cell) and not s.collected_packs.has(cell))
	for i in 90:
		s.tick(1./60.,Vector2.ZERO,Vector2.DOWN,false,false,false,false,false)
		if i==15:
			assert(s.pack_bubbles.is_empty() and s.pack_position(cell).y>origin.y+.6)
			assert(s.signals()[0].p==s.pack_position(cell) and s.signals()[0].anchor==origin)
		if s.pack_bubbles:
			break
	assert(s.signals().is_empty())
	assert(s.pack_bubbles and s.cargo_used()==1)
	s.thief._take(s,{"arrival":0.,"p":s.pack_bubbles[0].p})
	assert(s.thief.cargo.has("cards") and s.collected_packs.has(cell))
	s.thief.release(s,{"p":s.pos})
	s.thief.recover(s)
	assert(s.pack_bubbles)
	s._lose_cargo()
	assert(not s.world.cells.has(cell) and not s.collected_packs.has(cell))
	s.gas_cargo.append({"color":1,"amount":50})
	for i in 100:
		s.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
	assert(not s.world.cells.has(cell) and not s.collected_packs.has(cell) and s.pack_drops[cell].has("floor_y"))
	var stationary = s.signals()[0].distance
	var floated = s.pack_position(cell)
	for i in 20:
		s.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
	assert(absf(s.pack_position(cell).y-floated.y)>.001)
	assert(is_equal_approx(stationary,s.signals()[0].distance))
	s.gas_cargo.clear()
	s._update_pack(1./60.)
	for i in 45:
		s.tick(1./60.,Vector2.ZERO,Vector2.LEFT,false,false,false,false,false)
		if s.grounded:
			break
	s._update_pack(1./60.)
	for i in 120:
		s.tick(1./60.,Vector2.LEFT,Vector2.LEFT,i==0,true,false,false,false)
		if s.at_ship():
			break
	assert(s.at_ship())
	var port: Vector2 = s.pos
	s.world.sticker_packs[second] = 4
	s.shatter(Vector2(2.5,-.5),.6)
	s.pos = Vector2(2.5,-.35)
	for i in 100:
		s._update_pack(1./60.)
	assert(s.pack_drops.has(second) and s.pack_bubbles.size()==1)
	s.levels.cargo = 2
	s._update_pack(1./60.)
	assert(s.pack_bubbles.size()==2)
	s.pos = port
	var balance: int = s.diamond_balance
	g.board()
	g.advance_passage(3.)
	assert(g.reveal and s.delivered_cards.size()==6 and g.reveal.count==3 and s.collected_packs.has(cell))
	assert(s.diamond_balance==balance+2)
	var r = g.reveal
	r.set_process(false)
	r._process(3.1)
	assert(r.button.text=="Apri tutte")
	r.choose(0)
	r._process(.55)
	assert(r.cards[0].node.position.z>2.)
	r._process(.75)
	r.action()
	r._process(.34)
	assert(r.revealed==[0,1])
	assert(r.cards[1].node.rotation.y>r.cards[2].node.rotation.y)
	for i in 3:
		var node = r.cards[i].node
		assert(is_equal_approx(node.position.x,(i-1)*2.92) and node.position.z==0.)
		assert(is_equal_approx(node.scale.x,1.28))
	r._process(.4)
	assert(g.reveal==r and r.revealed.size()==3)
	for i in 32:
		r._process(.1)
		if g.reveal!=r:
			break
	assert(g.reveal!=r and g.reveal.count==4)
	r = g.reveal
	r.set_process(false)
	r._process(3.1)
	r.action()
	assert(r.rewards=={3:{"gem":"green","amount":1}})
	r._process(1.3)
	assert(r.revealed.size()==4 and r.effects[3].visible and r.effects[3].amount==1)
	assert(r.effects[3].position.x>r.get_viewport().get_visible_rect().size.x*.5)
	r._process(1.7)
	assert(not r.effects[3].visible and s.diamond_balance==balance+2)
	r.action()
	await process_frame
	assert(g.reveal==null and g.hud.visible and g.camera.current and s.cargo_used()==0)
	# Concealed items retain the original rock material until it breaks.
	for kind in ["diamond","reward","enemy"]:
		var item: String = {"diamond":"red","reward":"heal","enemy":"green"}[kind]
		var test_run := Rush.new("Viridia",77,1)
		var rock := Vector2i(1,-1)
		test_run.world.cells[rock] = Rush.Burrow.DIRT
		assert(test_run.world.conceal(rock,kind,item))
		assert(not test_run.world.conceal(rock,"pack",2))
		assert(test_run.world.cells[rock]==Rush.Burrow.DIRT)
		var enemies_before := test_run.enemies.size()
		test_run.shatter(Vector2(1.5,-.5),.6)
		assert(test_run.world.hidden_kind(rock)=="")
		match kind:
			"enemy": assert(test_run.enemies.size()==enemies_before+1)
			"reward": assert(test_run.world.gadget_positions.has(item))
			"diamond": assert(test_run.loot.back().kind==item)
	g.queue_free()
	await create_timer(.65).timeout
	print("Album delivery OK")
	quit()
