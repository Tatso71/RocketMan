extends SceneTree
## Capture the real arcade Blob meshes for the detailed level editor.
const Blob = preload("res://arcade/cast/blob.gd")
const SPECIES := ["red","green","violet","coral","egg","electric"]
const TILE := 192
const OUTPUT := "res://arcade/editor/blob_sprites.res"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(TILE,TILE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.55
	camera.position.z = 4.
	view.add_child(camera)
	var blob := Blob.new()
	view.add_child(blob)
	var sheet := Image.create_empty(TILE*SPECIES.size(),TILE,false,Image.FORMAT_RGBA8)
	for i in SPECIES.size():
		var kind: String = SPECIES[i]
		blob.pose(.24,{"kind":kind,"p":Vector2.ZERO,"v":Vector2.ZERO,"generation":0,
			"phase":.1,"gem":"","charge":0.,"grace":0.,"splits":1 if kind=="coral" else 0})
		await process_frame
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		frame.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,view.size),Vector2i(i*TILE,0))
	var texture := ImageTexture.create_from_image(sheet)
	var result := ResourceSaver.save(texture,OUTPUT,ResourceSaver.FLAG_COMPRESS)
	print("Editor Blob sprite atlas: ",error_string(result))
	view.queue_free()
	await process_frame
	quit(int(result!=OK))
