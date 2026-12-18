extends SceneTree
## Machine-readable terrain for render-ocra-map.py.
const Burrow = preload("res://arcade/burrow.gd")
const Expedition = preload("res://arcade/ocra_expedition.gd")

func _initialize() -> void:
	var world := Burrow.new(71,"Ocra",false,true)
	var symbols := {Burrow.DIRT:".",Burrow.STONE:"s",Burrow.CORE:"#",
		Burrow.CYAN:"*",Burrow.BRECCIA:"X",Burrow.LANDING_PAD:"P"}
	var rows: Array[String] = []
	for y in range(-1,Burrow.BOTTOM-1,-1):
		var row := ""
		for x in range(Burrow.LEFT,Burrow.RIGHT):
			var cell := Vector2i(x,y)
			var symbol: String = symbols.get(world.cells.get(cell,0)," ")
			if symbol==" ":
				if world.fixed_ladder(cell):
					symbol = ":"
				for shaft: Rect2i in Expedition.SHAFTS:
					if shaft.has_point(cell):
						symbol = ":"
						break
			row += symbol
		rows.append(row)
	var enemies := []
	for nest in world.site.nests:
		enemies.append([nest.p.x,nest.p.y])
	var loose := []
	for p: Vector2 in world.site.diamonds:
		loose.append([p.x,p.y])
	print("OCRA_MAP:"+JSON.stringify({"left":Burrow.LEFT,"bottom":Burrow.BOTTOM,
		"rows":rows,"ship_x":Burrow.SHAFT,"enemies":enemies,"loose":loose}))
	quit()
