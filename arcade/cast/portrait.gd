extends SubViewport
## A low-resolution, limited-palette hologram rendered once per expedition.
signal portrait_ready(texture: Texture2D)

func setup(subject: Node3D) -> void:
	size = Vector2i(32,32)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_DISABLED
	add_child(subject)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)

	var bounds := AABB()
	var first := true
	for item: MeshInstance3D in subject.find_children("*","MeshInstance3D",true,false):
		if item.mesh is QuadMesh:
			continue
		var part := item.global_transform * item.get_aabb()
		bounds = part if first else bounds.merge(part)
		first = false
	# Frame the face and body, allowing broad wing tips to reach the edge.
	camera.size = maxf(bounds.size.y*.91,bounds.size.x*.56) if not first else 1.4
	var center := bounds.get_center()
	camera.position = Vector3(center.x,center.y,4.)
	camera.current = true
	render_target_update_mode = SubViewport.UPDATE_ONCE

	# The viewport is sampled once after rendering. Nearest filtering in the HUD
	# preserves the pixels when the hologram is enlarged.
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var image := get_texture().get_image()
	if not image or image.is_empty():
		return
	image.convert(Image.FORMAT_RGBA8)
	var palette := [
		Color("102b43"), Color("175273"), Color("197da0"),
		Color("36b4d2"), Color("78e1ed"), Color("c4faff")
	]
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x,y)
			if pixel.a < .35:
				image.set_pixel(x,y,Color.TRANSPARENT)
				continue
			var light := clampf(pixel.get_luminance()*.92+.08,0.,.999)
			var index := clampi(int(light*palette.size()),0,palette.size()-1)
			image.set_pixel(x,y,palette[index])
	image.resize(144,144,Image.INTERPOLATE_NEAREST)
	portrait_ready.emit(ImageTexture.create_from_image(image))
