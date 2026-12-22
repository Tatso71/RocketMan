extends "res://arcade/ocra.gd"
## Isolated test range. Use Nox's art and sound, never load a planet patch.
func _ready() -> void:
	destination = "Nox"
	map_preview = true
	s = Rush.new(destination,71,71,false,true,false,null,_build_cave)
	s.belt.discover("builder")
	s.belt.equip(s,"builder",0)
	s.blue_available = 24
	s.diamond_balance = 24
	s.gem_counts["blue"] = 24
	hud.torch = Instruments.HelmetLight.new()
	hud.torch.trial = true
	s.world.darkness = 95
	hud.torch.sources = [Vector2(-2.78,.32),Vector2(-5.4,-4.65),Vector2(4.95,-4.62),Vector2(-2.7,-9.6)]
	hud.torch.mimics[2] = true
	super()

func _build_cave(w: Map) -> void:
	for collection in [w.cells,w.ladders,w.pools,w.pool_kinds,w.falls,w.fall_offsets,
			w.gas_zones,w.pockets,w.gates,w.gadget_positions,w.creature_positions,
			w.fissure_positions,w.electric_caps,w.hazard_positions,w.site.nests,
			w.site.diamonds,w.site.colored_diamonds]:
		collection.clear()
	w.site.lake = Rect2i(-200,-200,0,0)
	w.site.heart = Vector2(9.5,-9.4)
	for x in range(-14,14):
		for y in range(-12,Map.CEILING):
			var cell := Vector2i(x,y)
			if x in [-14,13] or y==-12:
				w.cells[cell] = Map.CORE
			elif y==-1 and x>=-10 and x<=-4:
				w.cells[cell] = Map.LANDING_PAD
			elif (x==-2 and y>=-5 and y<0) or (x==6 and y>=-10 and y< -5):
				w.ladders[cell] = true
			elif y<0:
				if y>=-5 and y<=-2 and x>=-10 and x<=10 and x!=2:
					continue
				if y>=-10 and y<=-7 and x>=-4 and x<=11 and (x!=1 or y<=-9):
					continue
				w.cells[cell] = Map.CORE if y in [-6,-11] else Map.DIRT
	w.site.diamonds.append(Vector2(3.65,-4.5))
	w.site.nests.append({"kind":"red","p":Vector2(8.5,-9.5),"respawn":false})
	w.liquid = Map.Liquid.new(w.cells,[],[])
