extends SceneTree
## Capture the actual gameplay models for the shared map-editor visual catalogue.
const Visuals = preload("res://arcade/editor/visual_catalog.gd")
const Blob = preload("res://arcade/cast/blob.gd")
const Hazard = preload("res://arcade/hazard.gd")
const HazardModel = preload("res://arcade/cast/hazard_model.gd")
const Network = preload("res://arcade/electric_fungi.gd")
const FungiModel = preload("res://arcade/cast/electric_fungi.gd")
const Sculpt = preload("res://arcade/cast/sculpt.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i.ONE*Visuals.TILE
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	var ids := Visuals.model_ids()
	var sheet := Image.create_empty(Visuals.TILE*ids.size(),Visuals.TILE,false,Image.FORMAT_RGBA8)
	for i in ids.size():
		var id := ids[i]
		print("Capture ",id)
		var model := _make_model(id,view,camera)
		await process_frame
		RenderingServer.force_draw(false)
		var frame := view.get_texture().get_image()
		frame.convert(Image.FORMAT_RGBA8)
		if frame.get_used_rect().size==Vector2i.ZERO:
			push_error("Sprite renderizzato vuoto: "+id)
			quit(1)
			return
		sheet.blit_rect(frame,Rect2i(Vector2i.ZERO,view.size),Vector2i(i*Visuals.TILE,0))
		model.queue_free()
		await process_frame
	var texture := ImageTexture.create_from_image(sheet)
	texture.set_meta("model_ids",ids)
	var result := ResourceSaver.save(texture,Visuals.MODEL_ATLAS,ResourceSaver.FLAG_COMPRESS)
	print("Editor model sprite atlas: ",error_string(result)," · ",ids.size()," models")
	view.queue_free()
	await process_frame
	quit(int(result!=OK))

func _make_model(id: String, view: SubViewport, camera: Camera3D) -> Node3D:
	camera.size = 1.65
	camera.position = Vector3(0,0,6.)
	if id==Visuals.BUD:
		var bud := HazardModel.Vine.new()
		view.add_child(bud)
		bud.build(Sculpt.new(),true)
		camera.size = 3.2
		camera.position.y = -.55
		return bud
	if id.begins_with("pet:"):
		var pet = preload("res://arcade/cast/actors.gd").new().make(id.trim_prefix("pet:"),0)
		view.add_child(pet)
		camera.size = 1.38
		camera.position.y = .07
		var light := DirectionalLight3D.new()
		pet.add_child(light)
		light.rotation_degrees = Vector3(-35,-30,0)
		light.light_energy = 1.5
		pet.pose(.35,Vector2.ZERO,1,false,false,Vector2.ZERO,0.,0.,0.)
		return pet
	if id.begins_with("enemy:"):
		var kind := id.trim_prefix("enemy:")
		var blob := Blob.new()
		view.add_child(blob)
		blob.pose(.24,{"kind":kind,"p":Vector2.ZERO,"v":Vector2.ZERO,"generation":0,
			"phase":.1,"gem":"","charge":0.,"grace":0.,"arrival":0.,"splits":1 if kind=="coral" else 0})
		return blob
	if id==Visuals.ELECTRIC_FUNGUS:
		var fungi := FungiModel.new()
		view.add_child(fungi)
		var field := Network.new([Vector2.ZERO])
		field.exposed[0] = true
		fungi.setup(field)
		camera.size = 2.2
		camera.position.y = -.25
		return fungi
	var hazard := Hazard.new(id.trim_prefix("hazard:"),Vector2.ZERO)
	hazard.hidden = false
	hazard.phase = Hazard.Phase.IDLE if hazard.kind in [Hazard.AGAVE,Hazard.CACTUS] else Hazard.Phase.ACTIVE
	hazard.age = .35
	hazard.floor_depth = 1.6
	hazard.stream_bottom = 1.6
	var model := HazardModel.new()
	view.add_child(model)
	model.setup(hazard,Sculpt.new())
	camera.position.y = .45
	if hazard.kind==Hazard.LIANA:
		camera.size = 3.2
		camera.position.y = -.55
	if hazard.kind==Hazard.LAVA:
		camera.size = 3.2
		camera.position.y = -.65
	return model
