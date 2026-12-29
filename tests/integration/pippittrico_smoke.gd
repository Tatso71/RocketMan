extends SceneTree
const Rush = preload("res://arcade/rush.gd")
const Map = Rush.Burrow
const Hazard = Rush.Hazard
const Colony = Hazard.Colony
const Design = preload("res://arcade/editor/map_design.gd")
const DT := 1./60.
var s: Rush
var h: Hazard
var group: Colony
var colonies: Array

func fresh() -> void:
	s = Rush.new("Fulmen",71,71,false,true)
	colonies = s.hazards.filter(func(a): return a.swarm!=null)
	assert(colonies.size()==2)
	h = colonies[0]
	group = h.swarm
	s.pos = Vector2(-23.5,-16.+Rush.HALF.y)
	s.buddy = s.pos+Vector2.RIGHT
	for colony in colonies:
		assert(colony.swarm.alive==10 and colony.swarm.wings_left==2)
		for b in colony.swarm.bats:
			assert(not s.world.blocked(b.home,Colony.HALF))
			assert(s.world.cells[Vector2i(b.home.floor())+Vector2i.DOWN]==Map.LANDING_PAD)

func step(count: int) -> void:
	for i in count:
		s.events.clear()
		s.tick(DT,Vector2.ZERO,Vector2.RIGHT,false,false,false,false,false)

func ray() -> void:
	fresh()
	step(180)
	assert(group.mode==Colony.Mode.SLEEP)
	# No bat at the end of the ceiling. Test the actual steel impact.
	s.pos.x = -25.21
	s.aim = Vector2(0,1)
	s.lightning()
	assert(group.mode==Colony.Mode.HUNT and group.alive==10)
	assert(colonies[1].swarm.mode==Colony.Mode.SLEEP)
	fresh()
	s.aim = s.pos.direction_to(group.bats.back().home)
	s.lightning()
	assert(group.alive==9 and group.mode==Colony.Mode.HUNT)
	assert(group.bats.back().dead and s.album.found.has(Colony.ALBUM_ID))
	assert(s.album.names[Colony.ALBUM_ID]=="Pippilettrico")
	assert(group.wings_left==2 and s.loot.all(func(g): return g.kind!=Colony.WING_ITEM))
	step(70)
	s.pos = Rush.START
	step(360)
	assert(group.mode==Colony.Mode.SLEEP and group.alive==9 and group.bats.back().dead)
	for b in group.bats:
		if not b.dead:
			assert(b.phase==Colony.Phase.HANG and b.p==b.home)

func escape() -> void:
	fresh()
	s.pos = group.origin-Vector2(0,2.34)
	s.invulnerable = 1.5
	step(75)
	assert(group.mode==Colony.Mode.HUNT and s.hearts==3.)
	for i in 150:
		step(1)
		if s.hearts<3.:
			break
	assert(s.hearts==2.75 and s.invulnerable==0.)
	assert(group.bats.filter(func(b):return b.flash>0.).size()==1)
	step(50)
	assert(s.hearts==2.75)
	# The ceiling blocks sight at a distance shorter than the wake radius.
	s.pos = group.origin+Vector2(0,1.66)
	step(120)
	assert(group.mode==Colony.Mode.HUNT)
	step(180)
	assert(group.mode==Colony.Mode.SLEEP and s.hearts==2.75)
	s.pos = group.origin-Vector2(0,2.34)
	step(1)
	assert(group.mode==Colony.Mode.HUNT)

func blast() -> void:
	fresh()
	s.smash(group.origin+Vector2(0,1.1),4.)
	assert(group.mode==Colony.Mode.SLEEP and group.alive==10)
	s.placed.append(Vector2(-33.5,-15.75))
	s.chain_wait = 0.
	s.update_bombs(DT)
	assert(group.mode==Colony.Mode.HUNT and group.alive>0 and group.alive<10)
	fresh()
	s.smash(group.origin-Vector2(0,1.),s.bomb_radius()+.5)
	assert(h.gone and group.alive==0)
	step(200)
	assert(h.gone and group.alive==0 and s.hearts==3.)

func wing_count() -> int:
	return s.loot.filter(func(g): return g.kind==Colony.WING_ITEM).size()

func wing_drops() -> void:
	fresh()
	# The dash uses smash too. Only bomb kills release wings.
	s.smash(group.bats[0].p,.2)
	assert(group.alive==9 and wing_count()==0)
	for i in [1,2,3]:
		s.smash(group.bats[i].p,.2,true)
		assert(wing_count()==mini(i,2))
	assert(group.wings_left==0 and colonies[1].swarm.wings_left==2)
	for i in 200:
		s.time += DT
		s.update_loot(DT)
	for g in s.loot:
		if g.kind==Colony.WING_ITEM:
			assert(g.has("floor_y") and absf(g.p.y-g.floor_y-.5)<.2)
	for g in s.loot.duplicate():
		if g.kind==Colony.WING_ITEM:
			s.pos=g.p
			s.update_loot(DT)
	assert(s.pending_ingredients.get(Colony.WING_ITEM)==2 and s.cargo_used()==1)
	s.pos=Rush.START
	assert(s.dock() and s.stored_ingredients.get(Colony.WING_ITEM)==2)

func editor_test() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	root.add_child(editor)
	current_scene = editor
	await process_frame
	editor._load_planet(Design.WORLDS.find("Fulmen"))
	editor._restore({})
	editor._select_section(4)
	assert(editor._section_entries().has([editor.BAT,"Pippilettrico ×10"]))
	assert(editor._section_entries().has([editor.BAT_SMALL,"Pippilettrico ×5"]))
	assert(editor.canvas.sprite(editor._tool_icon(editor.BAT))!=null)
	assert(not Design.native_allowed(Map.new(71,"Viridia"),Hazard.BAT))
	var at := Map.Mine.ROOSTS[0]
	var below := Vector2i(at.floor())+Vector2i.UP
	editor.tool = editor.NO_HAZARD
	editor._paint(below+Vector2i(3,0),true)
	assert(editor.world.hazard_positions[Hazard.BAT].size()==1)
	editor.tool = editor.BAT
	editor._paint(below+Vector2i.UP,true)
	assert(editor.world.hazard_positions[Hazard.BAT].size()==1)
	editor._paint(below,true)
	assert(editor.world.hazard_positions[Hazard.BAT].has(at))
	editor.tool = Map.STONE
	editor._paint(below+Vector2i(-2,0),true)
	assert(not editor.world.cells.has(below+Vector2i(-2,0)))
	var patch := Design.build_patch(editor.base,editor.world)
	var copy := Map.new(71,"Fulmen")
	Design.apply(copy,JSON.parse_string(JSON.stringify(patch)))
	assert(copy.hazard_positions[Hazard.BAT].has(at))
	for count in [5,10]:
		editor.tool = editor.BAT_SMALL if count==5 else editor.BAT
		editor._refresh()
		assert(editor.bat_wings.visible and editor.bat_wings.max_value==Colony.wing_limit(count))
		for wings in range(Colony.wing_limit(count)+1):
			var previous: Dictionary = editor.world.roost(at)
			editor.bat_wings.value = wings
			editor._paint(below,true)
			editor._finish_stroke()
			editor._undo()
			assert(editor.world.roost(at)==previous)
			editor._redo()
			patch = JSON.parse_string(JSON.stringify(Design.build_patch(editor.base,editor.world)))
			editor._restore(patch)
			assert(editor.world.roost(at)=={"count":count,"wings":wings})
			s = Rush.new("Fulmen",71,71,false,true,false,patch)
			group = null
			for hazard in s.hazards:
				if hazard.swarm and hazard.swarm.origin==at:
					group=hazard.swarm
			assert(group and group.alive==count and group.wings_left==wings)
			s.placed.append(at-Vector2(0,1.))
			s.chain_wait=0.
			s.update_bombs(DT)
			assert(group.alive==0 and wing_count()==wings)
			s.repopulate_roosts()
			assert(wing_count()==wings)
			for hazard in s.hazards:
				if hazard.swarm and hazard.origin==at:
					assert(not hazard.gone and hazard.swarm.alive==count)
					assert(hazard.swarm.wings_left==wings and hazard.swarm.mode==Colony.Mode.SLEEP)
					s.smash(at-Vector2(0,1.),5.,true)
					assert(wing_count()==2*wings)
	editor.free()

func revisit() -> void:
	var holder := Node.new()
	root.add_child(holder)
	var game = load("res://arcade/ocra.tscn").instantiate()
	game.destination = "Fulmen"
	game.map_preview = true
	holder.add_child(game)
	game.hud.chart.battery.level = 4
	s = game.s
	var roosts := s.hazards.filter(func(a): return a.swarm!=null)
	var first: Hazard = roosts[0]
	var second: Hazard = roosts[1]
	s.smash(first.origin-Vector2(0,1.),5.,true)
	s.smash(second.swarm.bats[0].p,.2,true)
	assert(first.gone and second.swarm.alive==9)
	var home: int = game.hud.chart.PLANETS.find("Fulmen")
	var away: int = game.hud.chart.PLANETS.find("Viridia")
	game._finish_chart_arrival(away,true)
	game._finish_chart_arrival(home,false)
	assert(first.gone and second.swarm.wings_left==1)
	game._finish_chart_arrival(away,false)
	var other = holder.get_child(0)
	assert(other.destination=="Viridia" and first.gone)
	other._finish_chart_arrival(home,false)
	assert(holder.get_child(0).s==s)
	for colony in roosts:
		assert(not colony.gone and colony.swarm.alive==10 and colony.swarm.wings_left==2)
		for b in colony.swarm.bats:
			assert(not b.dead and b.p==b.home)
	holder.free()

func _initialize() -> void:
	call_deferred("run")

func corner_launch() -> void:
	fresh()
	group = Colony.new(Vector2(-7.5,-17.),{"count":5,"wings":1})
	s.pos = Vector2(-1.6,-19.35)
	group.wake(s,s.pos)
	for i in 180:
		s.time += DT
		group.step(s,DT)
		for b in group.bats:
			assert(not s.world.blocked(b.p,Colony.HALF))
	for b in group.bats:
		assert(b.p.distance_to(s.pos)<3.,"Stuck near roost at %s"%b.p)

func run() -> void:
	corner_launch()
	ray()
	escape()
	blast()
	wing_drops()
	revisit()
	await editor_test()
	print("Pippilettrico OK")
	quit()
