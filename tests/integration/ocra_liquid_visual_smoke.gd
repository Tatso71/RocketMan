extends SceneTree
## Run with a graphics driver. Compare the same water at a fixed time with
## a deep shaft, a flooded side tunnel and a freshly excavated air pocket.
const Surface = preload("res://arcade/rock/fluid_surface.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func pixels(view: SubViewport) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return view.get_texture().get_image()

func difference(a: Image, b: Image, area: Rect2i) -> float:
	var total := 0.
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var diff := a.get_pixel(x,y)-b.get_pixel(x,y)
			total += maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))
	return total/area.get_area()

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("SKIP liquid pixels require a rendering device")
		quit()
		return
	var view := SubViewport.new()
	view.size = Vector2i(320,320)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 5.
	camera.position = Vector3(0,-3.5,10)
	view.add_child(camera)
	# 64 pixels/metre. The junction is at x=160, the tunnel roof at y=192.
	for kind in 3:
		var water := {}
		var kinds := {}
		var rock := {}
		for x in range(-2,2):
			rock[Vector2i(x,-7)] = 1
			for y in range(-6,-2):
				water[Vector2i(x,y)] = 1.
				kinds[Vector2i(x,y)] = kind
		var surface := Surface.new()
		view.add_child(surface)
		surface.setup(water,kinds,rock)
		var shaft := await pixels(view)
		for x in 2:
			for y in [-4,-3]:
				water.erase(Vector2i(x,y))
				kinds.erase(Vector2i(x,y))
			rock[Vector2i(x,-4)] = 1
		surface.sync(0.,1)
		var tunnel := await pixels(view)
		check(difference(shaft,tunnel,Rect2i(161,193,124,122))<.01,"no colour seam or foam under rock, kind %d"%kind)
		for x in 2:
			rock.erase(Vector2i(x,-4))
		surface.terrain_changed()
		surface.sync(0.,1)
		var open := await pixels(view)
		check(difference(tunnel,open,Rect2i(195,190,88,10))>.1,"a crest appears in open air, kind %d"%kind)
		check(difference(shaft,open,Rect2i(161,235,124,80))<.01,"no gradient restart below the crest, kind %d"%kind)
		surface.free()
	view.free()
	print("OCRA LIQUID VISUAL: %d failures"%failures)
	quit(1 if failures else 0)
