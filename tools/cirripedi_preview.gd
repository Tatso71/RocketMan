extends SceneTree
## Ferrum sandbox only. F5 returns to the start of the gallery.
var g
var reset_down := false

func _initialize():
	run.call_deferred()

func run():
	g=load("res://arcade/ocra.tscn").instantiate()
	g.destination="Ferrum"
	g.map_preview=true
	g.s=g.Rush.new("Ferrum",71,71,false,true)
	var s=g.s
	s.enemies.clear()
	s.blobs.fissures.clear()
	s.hazards.clear()
	s.world.plant_roots.clear()
	s.loot.clear()
	s.friends.clear()
	s.world.liquid=preload("res://arcade/liquid.gd").new(s.world.cells,[],[])
	s.world.pools.clear()
	s.world.pockets.clear()
	s.world.gas_zones.clear()
	for x in range(-14,15):
		for y in range(-16,-9):
			var cell:=Vector2i(x,y)
			s.world.ladders.erase(cell)
			for content in s.world.hidden.values():
				content.erase(cell)
			if abs(x)==14 or y==-16 or y==-10:
				s.world.cells[cell]=s.Burrow.STONE
			else:
				s.world.cells.erase(cell)
	for x in [-12,-10,-6,-5,1,5,6,10]:
		vent(Vector2(x+.5,-15),Vector2(0,1))
	for x in [-11,-8,-7,-3,-2,3,4,8,9,11]:
		vent(Vector2(x+.5,-10),Vector2(0,-1))
	for side in [-1,1]:
		for y in [-14.5,-12.5,-11.5]:
			vent(Vector2(14 if side==1 else -13,y),Vector2(-side,0))
	root.add_child(g)
	g.grass.hide()
	g.advance_passage(3.)
	g.pause_run(false)
	g.hud.started=true
	restart()

func restart():
	var s=g.s
	s.pos=Vector2(-2.5,-15+s.HALF.y)
	s.vel=Vector2.ZERO
	s.grounded=true
	s.facing=1.
	s.aim=Vector2.RIGHT
	s.hearts=3.
	s.invulnerable=0.
	g.center=s.pos+Vector2(.65,1.1)
	s.reset_tail()
	g.capture_pose()
	g.render_run(0.)

func vent(base:Vector2, normal:Vector2):
	var i:int=g.s.hazards.size()
	var cell:=Vector2i((base+normal*.5).floor())
	var face:int=g.s.Hazard.Vent.NORMALS.find(Vector2i(normal))
	g.s.add_cirripede(cell,[face,i%3,1.7,2.9,fposmod(i*1.63,4.6)])

func _process(dt):
	if not g or not g.is_node_ready() or g.hud.paused or g.hud.in_transit or g.s.ended:
		return false
	var down:=Input.is_key_pressed(KEY_F5)
	if down and not reset_down:
		restart()
	reset_down=down
	return false
