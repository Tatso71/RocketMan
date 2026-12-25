extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = preload("res://arcade/album/opening.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	for n in [3,1,4,2]:
		var key := InputEventKey.new()
		key.keycode = KEY_1+n-1
		key.pressed = true
		scene._unhandled_input(key)
		scene._process(3.1)
		assert(scene.count==n)
		assert(scene.cards.filter(func(c): return c.node.visible).size()==n)
		if n>1:
			var point = scene.camera.unproject_position(scene.cards[n-1].node.position)
			assert(scene.pick(point)==n-1)
			scene.choose(n-1)
		scene._process(1.3)
		assert(scene.revealed==[n-1])
		if n>1:
			scene.action()
			for i in n-1:
				scene._process(1.3)
		assert(scene.revealed.size()==n and scene.active==-1)
		scene.action()
		assert(scene.revealed.is_empty())
	await create_timer(.65).timeout
	print("Album OK")
	quit()
