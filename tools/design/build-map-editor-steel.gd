extends SceneTree
## Orthographic previews of the same steel modules that are batched in game.
const Map = preload("res://arcade/burrow.gd")
const Deck = preload("res://arcade/rock/fulmen_deck.gd")
const Visuals = preload("res://arcade/editor/visual_catalog.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var layout := {}
	var width := 0
	for kind in Map.STEEL_WIDTH:
		layout[Vector2i(width,-1)] = kind
		width += Map.STEEL_WIDTH[kind]
	var view := SubViewport.new()
	view.size = Vector2i(width,1)*Visuals.TILE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.
	camera.position = Vector3(width*.5,-.5,6.)
	view.add_child(camera)
	camera.current = true
	var scene := Node3D.new()
	view.add_child(scene)
	Deck.build(scene,layout)
	await process_frame
	await RenderingServer.frame_post_draw
	var texture := ImageTexture.create_from_image(view.get_texture().get_image())
	texture.set_meta("widths",Map.STEEL_WIDTH)
	var result := ResourceSaver.save(texture,Visuals.STEEL_ATLAS,ResourceSaver.FLAG_COMPRESS)
	print("Editor acciaio · ",error_string(result))
	view.queue_free()
	await process_frame
	quit(int(result!=OK))
