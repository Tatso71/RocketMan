extends SceneTree
const Design = preload("res://arcade/editor/map_design.gd")
const Rush = preload("res://arcade/rush.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error(label)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor = load("res://arcade/editor/map_editor.tscn").instantiate()
	editor.draft_directory = "user://blob-test-"+str(Time.get_ticks_usec())
	root.add_child(editor)
	for i in Design.WORLDS.size():
		editor._switch_planet(i)
		editor._select_section(2)
		var name: String = Design.WORLDS[i]
		var world = editor.world
		world.site.nests.clear()
		var entries: Array = editor._section_entries()
		var x := 0
		for j in entries.size():
			var id: int = entries[j][0]
			if not editor.BLOB_KINDS.has(id):
				continue
			var button = editor.palette.get_child(j)
			check(button.disabled==(name=="Cenere"),name+" "+button.text)
			var cell := Vector2i(x,4)
			var at := Vector2(cell)+Vector2(.5,.5)
			x += 1
			if name=="Cenere":
				editor._place_enemy(at,editor.BLOB_KINDS[id])
				continue
			button.pressed.emit()
			editor._paint(cell,true,at)
			editor._finish_stroke()
		if name=="Cenere":
			check(world.site.nests.is_empty(),"Tutorial locked")
			continue
		check(world.site.nests.size()==7,name+" placement: "+editor.status.text)
		editor._place_enemy(Vector2(8.5,4.5),"thief")
		check(world.site.nests.size()==7,name+" unique thief")
		var patch := Design.build_patch(editor.base,world)
		var s := Rush.new(name,1,2,false,false,world.expedition_world,JSON.parse_string(JSON.stringify(patch)))
		for kind in editor.BLOB_KINDS.values():
			check(s.enemies.any(func(e): return e.kind==kind and e.fissure==null),name+" standalone "+kind)
		if name in ["Duna","Fulmen","Vulcania"]:
			check(s.blobs.roll_kind(name)=="",name+" automatic spawn off")
			check(s.blobs.fissures.is_empty(),name+" no new fissures")
	editor.free()
	print("Manual blobs: ",failures," failures")
	quit(1 if failures else 0)
