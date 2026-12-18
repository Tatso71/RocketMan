extends SceneTree

const Lab = preload("res://arcade/cast/showroom.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var lab := Lab.instantiate()
	root.add_child(lab)
	lab.set_process(false)
	var names := {}
	for index in range(21):
		lab._pair(index)
		var title: String = lab.Looks.SETS[index][0]
		assert(not names.has(title))
		names[title] = true
		for motion in lab.MOVES.size():
			lab.move = motion
			for side in [-1,1]:
				lab.facing = side
				for frame in 6:
					lab._process(.03)
				assert(lab.pilot.grips.visible == (motion==3))
				assert(lab.pilot.fins[0].visible == (motion==4))
				assert(lab.pilot.jets[0].visible == (motion==2))
				assert(lab.drone.wings.size()==2)
				assert(lab.pilot.tip.global_transform.is_finite())
		lab.pilot.set_stain(Color.RED)
		lab.pilot.set_cloak(true)
		lab.pilot.set_cloak(false)
		lab.pilot.hatch_pose(1.,1.,true,.8,.2,0.)
		lab.pilot.pose(1.,Vector2.ZERO,1.,true,false,Vector2.RIGHT,0.,0.,1.)
		lab.pilot.pose(1.,Vector2.ZERO,1.,true,false,Vector2.RIGHT,0.,0.,0.)
		for mesh in lab.drone.find_children("*","MeshInstance3D",true,false):
			if mesh.material_override.shader == lab.cast.FINISH:
				assert(mesh.material_override.get_shader_parameter("stain") in [null,Vector4.ZERO])
		for mesh in lab.pilot.find_children("*","MeshInstance3D",true,false):
			assert(mesh.material_overlay == null)
		await process_frame
	current_scene = lab
	lab._select(3,0)
	lab._play()
	await scene_changed
	assert(get_meta("look_hero")==3 and get_meta("look_robbie")==20)
	assert(current_scene.hero and current_scene.buddy)
	current_scene.queue_free()
	await create_timer(.25).timeout
	await process_frame
	await process_frame
	print("Arcade wardrobe OK")
	quit()
