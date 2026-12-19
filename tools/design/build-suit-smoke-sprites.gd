extends SceneTree
## Bake four reusable, neutral smoke sprites for the suit's coloured vapour.
const TILE := 128
const OUTPUT := "res://arcade/cast/suit_smoke_sprites.res"
const LOBES := [Vector3(-.25,.18,.58),Vector3(.28,.11,.49),Vector3(-.20,-.26,.45),Vector3(.22,-.37,.46),Vector3(-.38,-.1,.30)]

func _initialize() -> void:
	var sheet := Image.create_empty(TILE*4,TILE,false,Image.FORMAT_RGBA8)
	for variant in 4:
		var noise := FastNoiseLite.new()
		noise.seed = 111+variant*43
		noise.frequency = .039
		noise.fractal_octaves = 3
		var grit := FastNoiseLite.new()
		grit.seed = noise.seed+17
		grit.frequency = .10
		grit.fractal_octaves = 2
		var lobes := PackedVector2Array()
		for lobe: Vector3 in LOBES:
			lobes.append(Vector2(lobe.x,lobe.y).rotated(variant*.65))
		for y in TILE:
			for x in TILE:
				var p := Vector2(x,y)/(TILE*.5-.5)-Vector2.ONE
				var field := 0.
				for i in LOBES.size():
					field = maxf(field,1.-p.distance_to(lobes[i])/LOBES[i].z)
				var coarse := noise.get_noise_2d(x,y)
				var fine := grit.get_noise_2d(x,y)
				field += .22*coarse+.055*fine
				var edge := smoothstep(-.20,.40,field)
				var margin := 1.-smoothstep(.69,1.04,p.length())
				var interior := smoothstep(-.02,.55,field)
				var value := clampf(.66+.23*coarse+.045*fine+.27*interior-.10*p.y,.45,1.)
				var alpha := margin*edge*(.46+.33*interior)
				sheet.set_pixel(x+variant*TILE,y,Color(value,value,value,alpha))
	var texture := ImageTexture.create_from_image(sheet)
	var result := ResourceSaver.save(texture,OUTPUT,ResourceSaver.FLAG_COMPRESS)
	print("Suit smoke sprites: ",error_string(result))
	quit(int(result!=OK))
