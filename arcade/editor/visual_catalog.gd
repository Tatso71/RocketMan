extends RefCounted
## Editor visuals derive from the same registered icons and model families used in the game.
const Flora = preload("res://arcade/duna_wetland.gd")
const GRASS = Flora.GRASS
const Album = preload("res://arcade/encounter_album.gd")
const Icons = preload("res://scripts/data/item_icon_catalog.gd")
const Blobs = preload("res://arcade/blobs.gd")
const Lapilli = preload("res://arcade/lapilli.gd")
const Hazard = preload("res://arcade/hazard.gd")
const BUD := "flora:bud"
const TILE := 192
const ROCK_TILE := 96
const STEEL_ATLAS := "res://arcade/editor/steel_sprites.res"
const BRECCIA_ATLAS := "res://arcade/editor/breccia_sprites.res"
const BRECCIA_BIOMES := ["Ocra","Cenere","Nox","Abisso"]
const MODEL_ATLAS := "res://arcade/editor/model_sprites.res"
const ELECTRIC_FUNGUS := "hazard:electric_fungus"
static var _atlas: Texture2D
static var _textures: Dictionary = {}
static var _breccia_atlas: Texture2D
static var _breccia_tiles: Dictionary = {}
static var _steel_tiles := {}

static func steel_texture(finish: int) -> Texture2D:
	if not _steel_tiles.has(finish):
		var sheet: Texture2D = load(STEEL_ATLAS)
		var x := 0
		for kind in sheet.get_meta("widths"):
			var width: int = sheet.get_meta("widths")[kind]*TILE
			var tile := AtlasTexture.new()
			tile.atlas = sheet
			tile.region = Rect2(x,0,width,TILE)
			tile.filter_clip = true
			_steel_tiles[kind] = tile
			x += width
	return _steel_tiles[finish]

static func model_ids() -> Array[String]:
	var ids: Array[String] = []
	for kind in Album.PETS:
		ids.append("pet:"+kind)
	for kind in Blobs.NAMES:
		ids.append("enemy:"+kind)
	for kind in Hazard.DELAY:
		ids.append("hazard:"+kind)
	ids.append(BUD)
	ids.append(ELECTRIC_FUNGUS)
	ids.sort()
	return ids

static func item_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(Icons.catalog().icons.keys())
	ids.sort()
	return ids

static func texture(id: String) -> Texture2D:
	var type := id.trim_prefix("hazard:")
	const Wetland = preload("res://arcade/cast/duna_wetland.gd")
	if type==GRASS:
		return preload("res://arcade/editor/marsh_grass.svg")
	if type in Flora.CRYSTALS:
		if not _textures.has(id):
			_textures[id] = _formation_icon(Flora.CRYSTALS.find(type))
		return _textures[id]
	if type==Wetland.DRIP or Flora.origin(type)!="":
		if not _textures.has(id):
			_textures[id] = Wetland.icon(type)
		return _textures[id]
	if type==Hazard.Flea.NAME:
		return preload("res://arcade/editor/hotel_flea.svg")
	if type==Lapilli.NAME:
		return Icons.texture(Lapilli.ITEM)
	if type==Hazard.Jelly.NAME:
		return preload("res://arcade/editor/scaldino.png")
	if type==Hazard.Bomber.NAME:
		return preload("res://arcade/editor/bombardino.png")
	if type==Hazard.Geode.NAME:
		return Wetland.icon(Flora.GEODES[0])
	if type==Hazard.Frog.NAME:
		return preload("res://arcade/cast/lingualunga_icon.png")
	if type==Hazard.Beetle.NAME:
		if not _textures.has(id):
			var icon := AtlasTexture.new()
			icon.atlas = preload("res://arcade/cast/gemmivoro.png")
			icon.region = preload("res://arcade/cast/gemmivoro.gd").SHELL
			_textures[id] = icon
		return _textures[id]
	if type==Hazard.Worm.NAME:
		if not _textures.has(id):
			var icon := AtlasTexture.new()
			icon.atlas = preload("res://arcade/duna_worm.png")
			icon.region = Rect2(0,0,724,724)
			_textures[id] = icon
		return _textures[id]
	if type==Hazard.Spore.NAME:
		return preload("res://arcade/cast/miopia.png")
	if type==Hazard.Armadillo.NAME:
		return preload("res://arcade/cast/corazzap.png")
	if type in Hazard.Welder.TYPES:
		if not _textures.has(id):
			_textures[id] = preload("res://arcade/cast/welder.gd").icon(type)
		return _textures[id]
	if id=="hazard:"+Hazard.BAT:
		if not _textures.has(id):
			var sprite := AtlasTexture.new()
			sprite.atlas = preload("res://arcade/cast/pippittrico.gd").ATLAS
			sprite.region = preload("res://arcade/cast/pippittrico.gd").FOLDED
			sprite.filter_clip = true
			_textures[id] = sprite
		return _textures[id]
	if id.begins_with("vent:"):
		return preload("res://arcade/cast/cirripede.gd").ART[int(id.get_slice(":",1))]
	if id=="hazard:"+Hazard.RUMBLE:
		if not _textures.has(id):
			var sprite:=AtlasTexture.new()
			sprite.atlas=preload("res://arcade/cast/rimbombo.gd").SHEET
			sprite.region=Rect2(188,311,156,141)
			_textures[id]=sprite
		return _textures[id]
	if id=="hazard:"+Hazard.MOTH:
		return Icons.texture("moth_wings")
	if id=="hazard:"+Hazard.SEED:
		return Icons.texture("pod_shell")
	if id!=BUD and not id.begins_with("pet:") and not id.begins_with("enemy:") and not id.begins_with("hazard:"):
		return Icons.texture(id)
	if _textures.has(id):
		return _textures[id]
	if not ResourceLoader.exists(MODEL_ATLAS):
		return Icons.texture("blob_"+id.trim_prefix("enemy:")) if id.begins_with("enemy:") else null
	if _atlas==null:
		_atlas = load(MODEL_ATLAS)
	var captured: Array = _atlas.get_meta("model_ids",[])
	var index := captured.find(id)
	if index<0:
		return Icons.texture("blob_"+id.trim_prefix("enemy:")) if id.begins_with("enemy:") else null
	var tile := AtlasTexture.new()
	tile.atlas = _atlas
	tile.region = Rect2(index*TILE,0,TILE,TILE)
	_textures[id] = tile
	return tile

static func breccia_texture(planet: String, training: bool, variant: int) -> Texture2D:
	var biome := "Cenere" if training else ("Ocra" if planet=="Ferrum" else planet)
	var row := BRECCIA_BIOMES.find(biome)
	if row<0:
		row = 0
	var key := Vector2i(variant,row)
	if _breccia_tiles.has(key):
		return _breccia_tiles[key]
	if _breccia_atlas==null:
		if not ResourceLoader.exists(BRECCIA_ATLAS):
			return null
		_breccia_atlas = load(BRECCIA_ATLAS)
	var texture := AtlasTexture.new()
	texture.atlas = _breccia_atlas
	texture.region = Rect2(Vector2(key)*ROCK_TILE,Vector2.ONE*ROCK_TILE)
	texture.filter_clip = true
	_breccia_tiles[key] = texture
	return texture

# Project the actual prism faces once per brush, without a 3D viewport in the editor.
static func _formation_icon(variant: int) -> Texture2D:
	const Crystals = preload("res://arcade/cast/vulcania_crystals.gd")
	var g := Crystals.geometry(variant,Vector2i.UP)
	var svg := PackedStringArray(['<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192">'])
	for i in range(0,g.points.size(),3):
		var a := g.points[i]
		var b := g.points[i+1]
		var c := g.points[i+2]
		if (b-a).cross(c-a).z>=0.:
			continue
		var tint := g.colors[i].lightened(.12).to_html(false)
		svg.append('<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#%s" stroke="#%s" stroke-width=".6"/>'%[
			96.+80.*a.x,153.6-80.*a.y,96.+80.*b.x,153.6-80.*b.y,96.+80.*c.x,153.6-80.*c.y,tint,tint])
	svg.append("</svg>")
	var image := Image.new()
	image.load_svg_from_string("".join(svg))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
