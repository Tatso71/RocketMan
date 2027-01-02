extends SceneTree
const Design = preload("res://arcade/editor/map_design.gd")
const Flora = Design.Wetland
const Model = preload("res://arcade/cast/duna_wetland.gd")
const Grass = preload("res://arcade/rock/grass.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.draft_directory = "user://flora-test-"+str(Time.get_ticks_usec())
	# Exercise the brush against the base terrain, independently of published placements.
	editor.published_directory = editor.draft_directory.path_join("empty")
	root.add_child(editor)
	for i in Design.WORLDS.size():
		editor._switch_planet(i)
		var world = editor.world
		world.wetland.clear()
		world.plant_scales.clear()
		var cell := Vector2i.ZERO
		for ground: Vector2i in world.cells:
			var air := ground+Vector2i.DOWN
			if Design.within(world,air) and not editor.protected.has(air) and not world.cells.has(air) and not world.liquid.water.has(air):
				cell = air
				break
		var name: String = Design.WORLDS[i]
		var at := Vector2(cell)+Vector2(.25,0)
		editor._select_section(editor.GRASS_SECTION)
		editor._paint(cell,true,at+Vector2(0,.3))
		editor._finish_stroke()
		check(world.marsh_grass.has(at) and not editor.plant_size.visible,name+" grass")
		editor._select_section(editor.PLANTS_SECTION)
		var species: Array = Flora.LOCAL.get(name,[])
		check(editor.palette.get_child_count()==species.size()+1,name+" local brushes")
		for n in species.size():
			var btn = editor.palette.get_child(n)
			check(btn.text==species[n],name+" local name")
			btn.pressed.emit()
			editor.plant_size.value = 25+15*(n%6)
			editor._paint(cell,true,at+Vector2(.03125*n,.69))
			editor._finish_stroke()
		editor.plant_size.value = 130
		check(editor.plant_size.value==100,name+" max size")
		var copy = editor._new_world()
		var patch := Design.build_patch(editor.base,world)
		Design.apply(copy,JSON.parse_string(JSON.stringify(patch)))
		check(copy.marsh_grass.has(at),name+" saved grass")
		check(copy.wetland.size()==species.size(),name+" saved plants")
		var plants := Model.new()
		plants.setup(copy)
		var depths := []
		for n in species.size():
			var pos := at+Vector2(.03125*n,0)
			if species[n] in Flora.CRYSTALS:
				var mineral: MeshInstance3D = plants.plants.get(pos)
				check(mineral!=null and mineral.position.z<0. and mineral.get_child_count()==1,"Crystal and glow behind Elio")
				check(is_equal_approx(mineral.scale.x,.25+.15*(n%6)),"Scaled mineral")
				continue
			var sprite: Sprite3D = plants.plants.get(pos)
			if not sprite:
				check(false,name+" missing sprite")
				continue
			var width := sprite.texture.get_width()*sprite.pixel_size
			check(is_equal_approx(width,Model.width_for(species[n])*(.25+.15*(n%6))),name+" scale")
			if name=="Vulcania":
				check(sprite.position.z<0.,"Boulder behind Elio")
			else:
				check(sprite.position.z>Flora.PLANT_Z and sprite.position.z<Flora.GRASS_Z-.09,name+" foreground depth")
			check(not depths.has(sprite.position.z),name+" separate overlapping foliage")
			depths.append(sprite.position.z)
		if name in ["Vulcania","Concordia"]:
			check(plants.rubble.has(at) and plants.rubble[at].position.z>Flora.PLANT_Z,name+" ground sprites in front")
			plants.free()
			continue
		plants.free()
		var grass := Grass.new()
		grass.setup(Grass.Rush.new(world.planet,1,2,world.practice_world,false,world.expedition_world,patch))
		check(grass._painted.has(at) and grass._painted[at].origin.z>Flora.PLANT_Z,name+" grass in front")
		grass.free()
	editor.free()
	print("Local flora: ",failures," failures")
	quit(1 if failures else 0)
