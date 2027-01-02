extends Node3D
const Crystals = preload("res://arcade/cast/vulcania_crystals.gd")
const ROOTS = preload("res://arcade/cast/plant_roots.gdshader")
const SHEET = preload("res://arcade/cast/duna_wetland.png")
const Wetland = preload("res://arcade/duna_wetland.gd")
const Concordia = preload("res://arcade/concordia/botany.gd")
const PLANTS = Wetland.PLANTS
const DRIP = Wetland.DRIP
const RECTS := [Rect2(10,6,456,459),Rect2(486,164,525,294),Rect2(1032,29,493,422),
	Rect2(29,508,469,455),Rect2(506,547,497,416),Rect2(1119,516,337,402)]
const WIDTH := [1.06,1.32,1.31,1.16,1.15,.36]
static func height_factor(kind: String) -> float:
	return 1.35 if kind in [PLANTS[0],PLANTS[2]] else 1.

var plants := {}
var drips := {}
var water: Texture2D

const GRAVEL = preload("res://arcade/cast/vulcania_gravel.png")
const BOULDERS := [
	Rect2(33,58,397,324),Rect2(440,67,379,316),Rect2(831,100,403,283),
	Rect2(25,579,394,201),Rect2(446,426,363,354),Rect2(836,478,388,302),
	Rect2(24,924,388,251),Rect2(436,886,375,289),Rect2(824,916,409,259)]
var rubble := {}
static var strips := {}
static func gravel(at: Vector2) -> AtlasTexture:
	var i := posmod(hash(at),15)
	if not strips.has(i):
		var tex := AtlasTexture.new()
		tex.atlas = GRAVEL
		tex.region = Rect2(16+428*(i%5),[140,376,600][i/5],428,68)
		strips[i] = tex
	return strips[i]

const SHEETS := {
	"Vulcania":preload("res://arcade/cast/vulcania_geodes.png"),
	"Ocra":preload("res://arcade/rock/ocra_plants.png"),
	"Viridia":preload("res://arcade/rock/viridia_plants.png"),
	"Ferrum":preload("res://arcade/rock/ferrum_plants.png"),
	"Nox":preload("res://arcade/rock/nox_plants.png")
}
static var foliage := {}

static func width_for(kind: String) -> float:
	if kind in Concordia.SPECIES:
		return Concordia.WIDTHS[Concordia.SPECIES.find(kind)]
	if kind==DRIP:
		return WIDTH[5]
	return WIDTH[PLANTS.find(kind)] if kind in PLANTS else 1.38


# Remove the pale matte in leaf gaps before downsampling. Alpha alone cannot
# distinguish it from the fronds. Keep the ceiling fixture on the original sheet.
static func _foliage(planet: String) -> Texture2D:
	if planet in foliage:
		return foliage[planet]
	if planet=="Concordia":
		foliage[planet] = Concordia.atlas()
		return foliage[planet]
	if planet not in ["Duna","Ferrum"]:
		return SHEETS[planet]
	var source: Image = (SHEET if planet=="Duna" else SHEETS[planet]).get_image()
	if source.is_compressed():
		source.decompress()
	source.clear_mipmaps()
	source.convert(Image.FORMAT_RGBA8)
	var pixels := source.get_data()
	for i in range(0,pixels.size(),4):
		if pixels[i+3]==0:
			continue
		var blue := pixels[i+2]
		var coverage := 1.-smoothstep(74.,143.,blue) if planet=="Duna" else 1.-smoothstep(130.,219.,blue)
		pixels[i+3] = roundi(pixels[i+3]*coverage)
	var masked := Image.create_from_data(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8,pixels)
	masked.fix_alpha_edges()
	masked.generate_mipmaps()
	foliage[planet] = ImageTexture.create_from_image(masked)
	return foliage[planet]

static func icon(kind: String) -> AtlasTexture:
	if kind in Concordia.SPECIES:
		return Concordia.crop(Concordia.ART[Concordia.SPECIES.find(kind)])
	var texture := AtlasTexture.new()
	if kind==DRIP:
		texture.atlas = SHEET
		texture.region = RECTS[5]
		return texture
	var planet := Wetland.origin(kind)
	texture.atlas = _foliage(planet)
	if planet=="Vulcania":
		texture.region = BOULDERS[Wetland.GEODES.find(kind)]
	elif planet=="Duna":
		texture.region = RECTS[PLANTS.find(kind)]
	else:
		var w := texture.atlas.get_width()/3.
		texture.region = Rect2(w*Wetland.LOCAL[planet].find(kind),0,w,texture.atlas.get_height())
	return texture

func _sprite(tex: Texture2D,width: float,z: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = tex
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.pixel_size = width/tex.get_width()
	sprite.position.z = z
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	add_child(sprite)
	return sprite

func setup(world) -> void:
	var image := Image.new()
	image.load_svg_from_string('<svg width="48" height="72" xmlns="http://www.w3.org/2000/svg"><path d="M24 4 Q18 18 7 39 A19 19 0 1 0 41 39 Z" fill="#61c9f4" fill-opacity=".54" stroke="#abecff" stroke-width="3"/><path d="M12 47 Q12 42 17 35 M19 62 Q29 67 36 56" stroke="white" fill="none" stroke-width="4" stroke-linecap="round"/></svg>')
	water = ImageTexture.create_from_image(image)
	# Stable depth order, independent of camera motion and insertion order.
	# Reuse slots only beyond the reach of two fully bent fronds.
	var materials := {}
	if world.planet in ["Vulcania","Concordia"]:
		var meadow: bool = world.planet=="Concordia"
		var gravel_mat := ShaderMaterial.new()
		gravel_mat.shader = ROOTS
		gravel_mat.set_shader_parameter("foliage",Concordia.GRASS if meadow else GRAVEL)
		var anchors: Array = world.marsh_grass.keys()
		anchors.sort()
		for j in anchors.size():
			var at: Vector2 = anchors[j]
			var gravel_sprite := _sprite(Concordia.crop(Concordia.GRASS) if meadow else gravel(at),Concordia.TUFT_WIDTH if meadow else 1.,Wetland.GRASS_Z+.08*j/anchors.size())
			gravel_sprite.offset.y = gravel_sprite.texture.get_height()*.44
			gravel_sprite.position.x = at.x
			gravel_sprite.position.y = at.y
			gravel_sprite.material_override = gravel_mat
			rubble[at] = gravel_sprite
	var minerals := Crystals.new() if world.planet=="Vulcania" else null
	var roots: Array = world.wetland.keys()
	roots.sort()
	var first := 0
	var slots := 1
	for i in roots.size():
		while roots[i].x-roots[first].x>4.:
			first += 1
		slots = maxi(slots,i-first+1)
	var step := (Wetland.GRASS_Z-Wetland.PLANT_Z-.10)/(slots+1)
	var layer := Wetland.BOULDER_Z if world.planet=="Vulcania" else Wetland.PLANT_Z
	for i in roots.size():
		var c: Vector2 = roots[i]
		var kind: String = world.wetland[c]
		var variant := Wetland.CRYSTALS.find(kind)
		if variant>=0:
			plants[c] = minerals.place(self,c,variant,world.plant_scales.get(c,1.))
			continue
		var drip := kind==DRIP
		var width := width_for(kind)*float(world.plant_scales.get(c,1.))
		var z := layer+step*(1+i%slots)
		var plant := _sprite(icon(kind),width,z if not drip else -.16)
		# With distinct depths, blend fine leaf edges once instead of switching
		# between an opaque prepass and transparency as the texture moves.
		if not drip:
			plant.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
			var sheet: Texture2D = plant.texture.atlas
			if not materials.has(sheet):
				var leaves := ShaderMaterial.new()
				leaves.shader = ROOTS
				leaves.set_shader_parameter("foliage",sheet)
				materials[sheet] = leaves
			plant.material_override = materials[sheet]
		plant.offset.y = plant.texture.get_height()*(-.39 if drip else (.44 if kind in PLANTS or kind in Concordia.SPECIES else .40))
		plant.position.x = c.x
		plant.position.y = c.y+1. if drip else c.y
		plant.scale.y = height_factor(kind)
		plant.flip_h = hash(c)%2==0 and not drip
		plants[c] = plant
		if drip:
			var sprites: Array[Sprite3D] = []
			for j in 6:
				sprites.append(_sprite(water,.092,.13))
			drips[c] = sprites

func sync(s,dt: float) -> void:
	for at: Vector2 in rubble:
		rubble[at].visible = Wetland.supported(s.world,Vector2i(at.floor()),Wetland.GRASS) and absf(s.pos.x-at.x)<24. and absf(s.pos.y-at.y)<16.
	for c: Vector2 in plants:
		var node: Node3D = plants[c]
		node.visible = Wetland.supported(s.world,Vector2i(c.floor()),s.world.wetland[c]) and absf(s.pos.x-c.x)<24. and absf(s.pos.y-c.y)<16.
		if s.world.planet=="Vulcania":
			continue
		var sprite: Sprite3D = node
		var drip := drips.has(c)
		var t: float = s.time+float(hash(c)%997)*.017
		if drip:
			_water(s.world,drips[c],sprite.position,t,sprite.visible)
		elif sprite.visible:
			var bend := 0.
			for h in s.hazards:
				if not h.frog or h.gone:
					continue
				var offset: Vector2 = h.frog.center-c-Vector2(0,.4)
				if absf(offset.y)<1.2 and absf(offset.x)<1.:
					var f = h.frog
					var push := 0.
					if f.state==f.State.INFLATE:
						push = smoothstep(.02,.26,f.age)
					elif f.state in [f.State.STRIKE,f.State.PULL]:
						push = 1.
					bend = maxf(bend,(1.-smoothstep(.42,1.,absf(offset.x)))*maxf(push,smoothstep(.04,.44,offset.y)))
			var height := height_factor(s.world.wetland[c])
			sprite.scale.y = lerpf(sprite.scale.y,height*(1.-.6*bend),1.-exp(-14.*dt))
			sprite.rotation.z = .034*sin(t*1.6)+(.55 if sprite.flip_h else -.55)*(1.-sprite.scale.y/height)

func _water(world, sprites: Array, anchor: Vector3,t: float,active: bool) -> void:
	for part in sprites:
		part.visible = false
	if not active:
		return
	var start := Vector2(anchor.x,anchor.y-.34)
	var depth: float = world.reach(start,Vector2.UP,start.y-world.BOTTOM)
	var fall := sqrt(depth/7.)
	var age := fposmod(t,fall+1.82)-.85
	var drop: Sprite3D = sprites[0]
	if age<fall:
		drop.visible = true
		drop.position = Vector3(start.x,start.y-7.*pow(maxf(0.,age),2.),.13)
		drop.scale = Vector3.ONE*maxf(.001,smoothstep(-.85,0.,age))
		drop.scale.y *= 1.+.45*smoothstep(-.12,.06,age)
	elif age<fall+.32:
		var u := (age-fall)/.32
		for i in range(1,6):
			var part: Sprite3D = sprites[i]
			part.visible = true
			part.position = Vector3(start.x+.17*(i-3)*u,start.y-depth+.02+(.58+.32*sin(4.*i))*u*(1.-u),.74)
			part.scale = Vector3.ONE*.5*(1.-smoothstep(.18,1.,u))
			part.rotation.z = (3-i)*.54
