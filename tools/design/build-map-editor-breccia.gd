extends SceneTree
## Capture four adjacent interior cells from the actual terrain renderer for each biome.
const Terrain = preload("res://arcade/rock/terrain.gd")
const Map = preload("res://arcade/burrow.gd")
const Visuals = preload("res://arcade/editor/visual_catalog.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var tile := Visuals.ROCK_TILE
	var view := SubViewport.new()
	view.size = Vector2i.ONE*tile*2
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.
	camera.position = Vector3(1.,-5.,6.)
	view.add_child(camera)
	camera.current = true
	var cells := {}
	for x in range(-2,4):
		for y in range(-8,-2):
			cells[Vector2i(x,y)] = Map.BRECCIA
	var sheet := Image.create_empty(tile*4,tile*Visuals.BRECCIA_BIOMES.size(),false,Image.FORMAT_RGBA8)
	for row in Visuals.BRECCIA_BIOMES.size():
		var biome: String = Visuals.BRECCIA_BIOMES[row]
		var terrain := Terrain.new()
		view.add_child(terrain)
		terrain.setup(cells,"Ocra" if biome=="Cenere" else biome,biome=="Cenere")
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		frame.convert(Image.FORMAT_RGBA8)
		for i in 4:
			var start := Vector2i(i%2,i/2)*tile
			sheet.blit_rect(frame,Rect2i(start,Vector2i.ONE*tile),Vector2i(i,row)*tile)
		terrain.queue_free()
		await process_frame
	var texture := ImageTexture.create_from_image(sheet)
	var result := ResourceSaver.save(texture,Visuals.BRECCIA_ATLAS,ResourceSaver.FLAG_COMPRESS)
	print("Editor Breccia: ",error_string(result)," · ",Visuals.BRECCIA_BIOMES.size()," biomes")
	view.queue_free()
	await process_frame
	quit(int(result!=OK))
